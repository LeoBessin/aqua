pragma Singleton
// ThemeEngine.qml — decides the effective light/dark mode and regenerates the
// colour scheme (scripts/apply-theme.sh → matugen) whenever an input changes:
// wallpaper (when the source is "wallpaper"), preset, scheme type, mode, or the
// apply-to targets. The shell itself recolours from Colors' file watch.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Singleton {
    id: root

    // macOS accent set + Graphite. `type` is the matugen scheme used for it.
    readonly property var presets: [
        { id: "graphite", name: "Graphite", color: "#8e8e93", type: "scheme-monochrome" },
        { id: "blue",     name: "Blue",     color: "#007aff", type: "scheme-tonal-spot" },
        { id: "purple",   name: "Purple",   color: "#af52de", type: "scheme-tonal-spot" },
        { id: "pink",     name: "Pink",     color: "#ff2d55", type: "scheme-tonal-spot" },
        { id: "red",      name: "Red",      color: "#ff3b30", type: "scheme-tonal-spot" },
        { id: "orange",   name: "Orange",   color: "#ff9500", type: "scheme-tonal-spot" },
        { id: "yellow",   name: "Yellow",   color: "#ffcc00", type: "scheme-tonal-spot" },
        { id: "green",    name: "Green",    color: "#28cd41", type: "scheme-tonal-spot" }
    ]
    readonly property var schemeTypes: [
        { value: "scheme-tonal-spot", label: "Tonal" },
        { value: "scheme-content",    label: "Content" },
        { value: "scheme-vibrant",    label: "Vibrant" },
        { value: "scheme-expressive", label: "Expressive" },
        { value: "scheme-fidelity",   label: "Fidelity" },
        { value: "scheme-neutral",    label: "Neutral" },
        { value: "scheme-monochrome", label: "Mono" }
    ]
    function preset(id) { return presets.find(p => p.id === id) || presets[0] }

    property bool busy: proc.running
    signal applied

    // ── Auto light/dark ───────────────────────────────────────────────────
    // Follows the sun at the weather location (Open-Meteo's is_day); falls back
    // to 07:00–19:00 until the first forecast arrives.
    function _computeAutoDark() {
        if (WeatherService.ready) return !WeatherService.isDay
        var h = new Date().getHours()
        return h < 7 || h >= 19
    }
    Timer {
        interval: 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: Appearance.autoIsDark = root._computeAutoDark()
    }
    Connections {
        target: WeatherService
        function onIsDayChanged() { Appearance.autoIsDark = root._computeAutoDark() }
        function onReadyChanged() { Appearance.autoIsDark = root._computeAutoDark() }
    }

    // ── Generation ────────────────────────────────────────────────────────
    function regenerate() { debounce.restart() }

    function _args() {
        var a = Settings.appearance
        var args = [Quickshell.shellDir + "/scripts/apply-theme.sh"]
        var wp = WallpaperService.current
        if (a.themeSource === "wallpaper" && wp) {
            args.push("--image", wp, "--type", a.schemeType)
        } else {
            var p = preset(a.preset)
            args.push("--color", p.color, "--type", p.id === "graphite" ? p.type : a.schemeType)
        }
        args.push("--mode", Appearance.dark ? "dark" : "light",
                  "--kitty", a.applyKitty ? "1" : "0",
                  "--gtk", a.applyGtk ? "1" : "0",
                  "--qt", a.applyQt ? "1" : "0",
                  "--niri", a.applyNiri ? "1" : "0")
        return args.concat(_layoutArgs())
    }
    function _layoutArgs() {
        var a = Settings.appearance
        return ["--border", String(a.borderWidth), "--gaps", String(a.windowGap), "--edge", String(a.edgeGap),
                "--cursor", a.cursorTheme || "default", "--cursor-size", String(a.cursorSize)]
    }

    // Window layout (border width, gaps) lives in the same niri file but needs
    // no new colours: refill the last render instead of re-running matugen.
    function applyLayout() { if (Settings.appearance.applyNiri) layoutDebounce.restart() }
    Timer {
        id: layoutDebounce
        interval: 150
        onTriggered: {
            if (layoutProc.running) { layoutDebounce.restart(); return }
            layoutProc.command = [Quickshell.shellDir + "/scripts/apply-theme.sh", "--layout-only"].concat(root._layoutArgs())
            layoutProc.running = true
        }
    }
    Process {
        id: layoutProc
        stderr: StdioCollector { id: layoutErr }
        onExited: (code) => { if (code !== 0) console.warn("ThemeEngine: window layout failed (" + code + "):", layoutErr.text) }
    }

    // ── Cursor themes ─────────────────────────────────────────────────────
    // Icon themes that ship a cursors/ folder, first match per name in XDG
    // lookup order. [{ label, value }], "System default" first.
    property var cursorThemes: [{ label: "System default", value: "default" }]
    function refreshCursorThemes() { cursorScan.running = true }
    Process {
        id: cursorScan
        running: true
        command: ["sh", "-c",
            'for d in "$HOME/.local/share/icons"/* "$HOME/.icons"/* /usr/share/icons/*; do ' +
            '[ -d "$d/cursors" ] || continue; n=${d##*/}; [ "$n" = default ] && continue; ' +
            't=$(sed -n "s/^Name=//p" "$d/index.theme" 2>/dev/null | head -1); printf "%s\t%s\n" "$n" "${t:-$n}"; done']
        stdout: StdioCollector {
            onStreamFinished: {
                var list = [{ label: "System default", value: "default" }], seen = {}
                text.split("\n").forEach(l => {
                    var p = l.split("\t")
                    if (!p[0] || seen[p[0]]) return
                    seen[p[0]] = true
                    list.push({ label: p[1] || p[0], value: p[0] })
                })
                root.cursorThemes = list
            }
        }
    }

    property bool _pending: false
    Timer {
        id: debounce
        interval: 350
        onTriggered: {
            if (proc.running) { root._pending = true; return }
            proc.command = root._args()
            proc.running = true
        }
    }
    Process {
        id: proc
        stderr: StdioCollector { id: err }
        onExited: (code) => {
            if (code !== 0) console.warn("ThemeEngine: apply-theme failed (" + code + "):", err.text)
            else root.applied()
            if (root._pending) { root._pending = false; debounce.restart() }
        }
    }

    // ── Triggers ──────────────────────────────────────────────────────────
    property bool _ready: false
    Timer {
        // Let Settings and the wallpaper marker load before reacting to them,
        // and generate once if no scheme exists yet.
        interval: 1500
        running: true
        onTriggered: {
            root._ready = true
            if (Colors.generation === 0) root.regenerate()
        }
    }
    Connections {
        target: Settings.appearance
        enabled: root._ready
        function onThemeSourceChanged() { root.regenerate() }
        function onPresetChanged()      { root.regenerate() }
        function onSchemeTypeChanged()  { root.regenerate() }
        function onApplyKittyChanged()  { root.regenerate() }
        function onApplyGtkChanged()    { root.regenerate() }
        function onApplyQtChanged()     { root.regenerate() }
        function onApplyNiriChanged()   { root.regenerate() }
        function onBorderWidthChanged() { root.applyLayout() }
        function onWindowGapChanged()   { root.applyLayout() }
        function onEdgeGapChanged()     { root.applyLayout() }
        function onCursorThemeChanged() { root.applyLayout() }
        function onCursorSizeChanged()  { root.applyLayout() }
    }
    // The shell switches instantly (both schemes are in colors.json); kitty, GTK
    // and niri need a re-render in the new mode.
    Connections {
        target: Appearance
        enabled: root._ready
        function onDarkChanged() { root.regenerate() }
    }
    Connections {
        target: WallpaperService
        enabled: root._ready
        function onCurrentChanged() { if (Settings.appearance.themeSource === "wallpaper") root.regenerate() }
    }
}
