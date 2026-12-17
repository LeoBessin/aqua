pragma Singleton
// Appearance.qml — the single source of truth for every colour, size, font and
// duration in the shell. Nothing else hardcodes a visual value.
//
// Colours are derived, not stored: the generated Material scheme (Colors) is
// blended with macOS-like neutrals by `Settings.appearance.tint`, so the shell
// stays calm and grey-ish like macOS while still picking up the wallpaper's hue.
// The accent is the scheme's primary, used sparingly (toggles, selection, badges).
import QtQuick
import Quickshell

Singleton {
    id: root

    // ── Mode ──────────────────────────────────────────────────────────────
    // ThemeEngine owns the sunrise/sunset decision for "auto" and writes it here
    // (config must not import services — that would be a cyclic module import).
    property bool autoIsDark: true
    readonly property string mode: Settings.appearance.mode
    readonly property bool dark: mode === "light" ? false : mode === "dark" ? true : autoIsDark
    readonly property var scheme: dark ? Colors.dark : Colors.light

    // ── Helpers ───────────────────────────────────────────────────────────
    function alpha(c, a) { var q = Qt.color(c); return Qt.rgba(q.r, q.g, q.b, a) }
    function mix(a, b, t) {
        var x = Qt.color(a), y = Qt.color(b)
        return Qt.rgba(x.r + (y.r - x.r) * t, x.g + (y.g - x.g) * t,
                       x.b + (y.b - x.b) * t, x.a + (y.a - x.a) * t)
    }
    // Readable text colour to put on top of an arbitrary fill.
    function onColor(c) {
        var q = Qt.color(c)
        return (0.299 * q.r + 0.587 * q.g + 0.114 * q.b) > 0.6 ? "#1c1c1e" : "#ffffff"
    }
    // WCAG relative luminance and contrast ratio.
    function _lin(c) { return c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4) }
    function luminance(c) { var q = Qt.color(c); return 0.2126 * _lin(q.r) + 0.7152 * _lin(q.g) + 0.0722 * _lin(q.b) }
    function contrast(a, b) {
        var x = luminance(a), y = luminance(b)
        return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05)
    }
    // Glass over the compositor's blur can't see what is behind it (niri doesn't hand a
    // client its backdrop), and thin dark glass over a white web page turns light grey
    // under white text. This makes `base` at opacity `a` just dense enough for `fg` to keep
    // `glassContrast` over the worst case (white behind dark glass, black behind light
    // glass), and shifts its colour so the glass over the friendly case (black / white)
    // looks the same as before: the same tint, only blocking more of what is behind.
    function _legibleGlass(base, a) {
        var b = Qt.color(base)
        var F = dark ? 0 : 1, W = 1 - F
        var lift = liquidGlass ? glassLift : 0, sheen = liquidGlass ? glassSheen : 0   // as the shader adds them
        var maxA = 0.95
        function at(ap) {
            var k = a / ap
            return Qt.rgba(F + (b.r - F) * k, F + (b.g - F) * k, F + (b.b - F) * k, ap)
        }
        function reads(ap) {
            var c = at(ap), al = ap + sheen * (1 - ap)
            function ch(x) { return Math.min(1, (x * (1 - sheen) + sheen) * al + (1 - al) * W + lift) }
            return contrast(fg, Qt.rgba(ch(c.r), ch(c.g), ch(c.b), 1)) >= glassContrast
        }
        if (a >= maxA || reads(a)) return Qt.rgba(b.r, b.g, b.b, a)
        if (!reads(maxA)) return at(maxA)
        var lo = a, hi = maxA
        for (var i = 0; i < 14; i++) {
            var m = (lo + hi) / 2
            if (reads(m)) hi = m; else lo = m
        }
        return at(hi)
    }

    // ── Palette ───────────────────────────────────────────────────────────
    readonly property real tint: Settings.appearance.tint
    // Liquid glass is clearer than the flat frosted fill: the lens rim, not the
    // fill, makes the edge, so the same slider position lets more show through.
    // Light glass stays whiter (as macOS does): thinned out over dark content it
    // turns a muddy grey and dark labels on it stop reading.
    readonly property real glassAlpha: Settings.appearance.transparency
                                       * (Settings.appearance.glassStyle !== "liquid" ? 1 : dark ? 0.72 : 1.08)

    readonly property color _neutralBase:  dark ? "#1e1e20" : "#f6f6f8"
    readonly property color _neutralRaise: dark ? "#2c2c2e" : "#ffffff"

    readonly property color accent:      scheme.primary
    readonly property color onAccent:    scheme.on_primary
    readonly property color accentSoft:  alpha(scheme.primary, dark ? 0.22 : 0.16)

    // Glass: menu bar, popovers, panels. Composited over the compositor blur.
    // Glass brightness lifts the base toward Apple's systemGray (dark; still under white
    // text) or pure white (light). Lowering opacity alone can't lighten dark glass.
    readonly property color _glassBase:  mix(mix(_neutralBase, scheme.surface_container, tint),
                                             dark ? "#8e8e93" : "#ffffff", Settings.appearance.glassBrightness)
    // Panels with text on them: never clearer than `glassContrast` allows (see _legibleGlass).
    readonly property real  glassContrast: 4.5   // primary label vs. glass over a white (dark) / black (light) page
    readonly property color glass:       _legibleGlass(_glassBase, glassAlpha)
    readonly property color glassStrong: _legibleGlass(_glassBase, Math.min(0.96, glassAlpha + 0.16))
    // Glass with no text on it (the Dock): exactly the slider's opacity.
    readonly property color glassClear:  alpha(_glassBase, glassAlpha)
    readonly property color barGlass:    alpha(_glassBase,
                                               Math.max(0.0, Math.min(1.0, glassAlpha * Settings.bar.opacity - 0.12)))
    // Liquid glass (components/LiquidGlass.qml, shaders/liquidglass.frag).
    readonly property bool liquidGlass:     Settings.appearance.glassStyle === "liquid"
    readonly property real glassBezel:      Math.round(18 * rs)     // curved band along the edge, px
    readonly property real glassRefraction: 14 * Settings.appearance.glassRefraction   // edge bend, px
    readonly property real glassDispersion: Settings.appearance.glassDispersion
    readonly property real glassMagnify:    0.04                    // centre magnification
    readonly property real glassBlurPx:     7                       // backdrop blur, px (wallpaper mode)
    readonly property real glassSaturation: 1.25
    readonly property real glassTintMix:    0.45                    // share of glass colour over the backdrop
    readonly property real glassRim:        dark ? 1.0 : 0.85       // highlight strength
    readonly property real glassGrain:      0.006
    readonly property real glassShadow:     dark ? 0.22 : 0.10      // outside the slab only
    // How far that shadow reaches past the slab. A clipping parent (a ScrollArea)
    // needs this much room around its glass cards or the shadow is cut off square.
    readonly property int  glassShadowReach: 22
    readonly property real glassLift:       Settings.appearance.glassBrightness * (dark ? 0.15 : 0.12)   // capped: white text must still read
    readonly property real glassSheen:      dark ? 0.035 : 0.10     // top-lit body
    readonly property vector2d glassLight:  Qt.vector2d(0.55, 0.835) // direction the light travels (from top-left)
    // Opaque surfaces: settings window, lock fallback.
    readonly property color window:      mix(_neutralBase, scheme.surface, tint)
    // Translucent app windows (Settings, Lumen; Nautilus matches in gtk.css): niri
    // blurs what's behind them (contrib/niri/aqua.kdl). The content pane stays
    // fairly opaque for reading, the sidebar is the see-through part, as on macOS.
    readonly property color windowGlass: alpha(window, dark ? 0.78 : 0.82)
    readonly property color sidebar:     alpha(mix(dark ? "#262628" : "#e8e8ed", scheme.surface_container_high, tint), dark ? 0.55 : 0.6)
    // Cards nested inside glass (CC tiles, NC notifications, widgets).
    readonly property color card:        dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(1, 1, 1, 0.55)
    readonly property color cardHover:   dark ? Qt.rgba(1, 1, 1, 0.11) : Qt.rgba(1, 1, 1, 0.75)
    readonly property color cardSolid:   mix(_neutralRaise, scheme.surface_container_high, tint * 0.6)

    readonly property color fg:          dark ? "#f5f5f7" : "#1d1d1f"
    readonly property color fg2:         alpha(fg, 0.62)     // secondary label
    readonly property color fg3:         alpha(fg, 0.38)     // tertiary / placeholder
    readonly property color separator:   alpha(fg, dark ? 0.10 : 0.10)
    readonly property color hover:       alpha(fg, dark ? 0.08 : 0.06)
    readonly property color pressed:     alpha(fg, dark ? 0.15 : 0.12)
    readonly property color control:     alpha(fg, dark ? 0.12 : 0.08)   // track, off tile, field
    readonly property color highlight:   Qt.rgba(1, 1, 1, dark ? 0.10 : 0.55) // 1px inner rim on glass
    readonly property color border:      dark ? Qt.rgba(0, 0, 0, 0.45) : Qt.rgba(0, 0, 0, 0.10)
    readonly property color shadow:      Qt.rgba(0, 0, 0, dark ? 0.45 : 0.18)
    // Shade behind the transparent menu bar (top of screen → bottom of bar).
    readonly property color barShadeTop: dark ? Qt.rgba(0, 0, 0, 0.55) : Qt.rgba(1, 1, 1, 0.55)
    readonly property color scrim:       Qt.rgba(0, 0, 0, dark ? 0.35 : 0.18)

    // macOS system colours.
    readonly property color red:    dark ? "#ff453a" : "#ff3b30"
    readonly property color orange: dark ? "#ff9f0a" : "#ff9500"
    readonly property color yellow: dark ? "#ffd60a" : "#ffcc00"
    readonly property color green:  dark ? "#30d158" : "#34c759"
    readonly property color blue:   dark ? "#0a84ff" : "#007aff"
    readonly property color purple: dark ? "#bf5af2" : "#af52de"
    readonly property color claude: "#cc785c"

    // Dynamic Island: pure black like Apple's, or a deep scheme tone if tinted.
    readonly property color island:   Settings.island.tinted ? mix("#000000", scheme.primary_container, 0.35) : "#000000"
    readonly property color islandFg: "#ffffff"
    readonly property color islandFg2: Qt.rgba(1, 1, 1, 0.6)
    readonly property color islandControl: Qt.rgba(1, 1, 1, 0.14)

    // Weather range-bar ramp (°C stops), cold → warm.
    readonly property var weatherRamp: [
        { t: -10, c: "#5e9cff" }, { t: 0, c: "#64d2ff" }, { t: 10, c: "#63e6be" },
        { t: 18, c: "#ffd60a" }, { t: 25, c: "#ff9f0a" }, { t: 32, c: "#ff453a" }
    ]
    readonly property color weatherSun: "#ffd27f"

    // ── Geometry ──────────────────────────────────────────────────────────
    readonly property real rs: Settings.appearance.radiusScale
    // macOS 26 proportions: rounder, and concentric — a shape nested in another
    // with `inset` of padding gets `outer − inset` (see concentric()), so the
    // Control Center's cards (Md) sit exactly inside its panel (Xl, 10px margin).
    readonly property int radiusXs:    Math.round(6 * rs)
    readonly property int radiusSm:    Math.round(10 * rs)   // fields, rows, icon buttons
    readonly property int radiusMd:    Math.round(18 * rs)   // cards, tiles (= Xl − 10)
    readonly property int radiusLg:    Math.round(22 * rs)   // popovers, panels
    readonly property int radiusXl:    Math.round(28 * rs)   // dock, spotlight, sheets, Control Center
    readonly property int radiusNotif: Math.round(24 * rs)   // notification cards (banners, NC)
    // Menus: the highlighted row and the menu's own corner share a centre.
    readonly property int menuInset:      6
    readonly property int radiusMenuItem: Math.round(8 * rs)
    readonly property int radiusMenu:     radiusMenuItem + menuInset
    function concentric(outer, inset) { return Math.max(radiusXs, outer - inset) }

    readonly property int barHeight:   Settings.bar.height
    readonly property int barPad:      10
    readonly property int barSpacing:  2
    readonly property int barItemPad:  7
    readonly property int barIcon:     Math.round(barHeight * 0.52)
    readonly property int barGap:      Settings.bar.style === "floating" ? 6 : 0  // floating inset

    readonly property int gap:      8
    readonly property int gapLg:    14
    readonly property int pad:      12
    readonly property int padLg:    16

    readonly property int popoverWidth:  340
    readonly property int ccWidth:       344
    readonly property int ncWidth:       376
    readonly property int sidePanelWidth: 420
    readonly property int spotlightWidth: 680

    // ── Typography ────────────────────────────────────────────────────────
    readonly property string font:      Settings.appearance.fontFamily
    readonly property string fontMono:  "JetBrains Mono"
    readonly property string fontIcon:  "Material Symbols Rounded"
    readonly property string fontNerd:  "JetBrainsMono Nerd Font"
    readonly property string fontEmoji: "Noto Color Emoji"

    readonly property int fsCaption: 11
    readonly property int fsSmall:   12
    readonly property int fsBody:    13
    readonly property int fsTitle:   15
    readonly property int fsHeading: 20
    readonly property int fsLarge:   28
    readonly property int fsHuge:    84

    readonly property int iconSm:   16
    readonly property int iconMd:   20
    readonly property int iconLg:   26

    // ── Motion ────────────────────────────────────────────────────────────
    readonly property int durFast:   140
    readonly property int durMed:    240
    readonly property int durSlow:   380
    readonly property int easing:    Easing.OutCubic
    readonly property int easingEmph: Easing.OutQuint
}
