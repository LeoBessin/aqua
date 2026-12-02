// LiquidGlass.qml — a rounded glass slab drawn by shaders/liquidglass.frag
// (domed bevel, refraction + dispersion, key/back highlights, Fresnel rim, shaded edge).
//
// Two modes:
//   - no `backdrop`: overlay. The body is `color` and the compositor's blur shows through
//     it (the owning window keeps its BackgroundEffect); the shader adds the lighting.
//   - `backdrop` (a WallpaperBackdrop) + `screenPos`: the body is the refracted, blurred
//     wallpaper. Only correct where nothing but the wallpaper can be behind the glass
//     (the bar, a dock that reserves its space).
import QtQuick
import qs.config

Item {
    id: root

    property color color: Appearance.glass
    property real radius: Appearance.radiusLg
    property var backdrop: null           // WallpaperBackdrop, or null for overlay mode
    property point screenPos: Qt.point(0, 0)   // this item's top-left on the screen (backdrop mode)

    property real bezel: Appearance.glassBezel
    property real refraction: Appearance.glassRefraction
    property real dispersion: Appearance.glassDispersion
    property real rim: Appearance.glassRim
    property bool shadow: true           // drawn in the shader, outside the slab only

    readonly property bool _wall: backdrop !== null && backdrop !== undefined && backdrop.ready
    readonly property real _minor: Math.max(1, Math.min(width, height))

    // A stand-in texture for overlay mode (the sampler needs something bound).
    ShaderEffectSource {
        id: nothing
        width: 1; height: 1
        visible: false
        sourceItem: Item { width: 1; height: 1 }
    }

    ShaderEffect {
        readonly property real pad: root.shadow ? Appearance.glassShadowReach : 2
        x: -pad; y: -pad
        width: root.width + pad * 2
        height: root.height + pad * 2
        visible: root.width > 0 && root.height > 0

        property var src: root._wall ? root.backdrop : nothing
        property size itemSize: Qt.size(width, height)
        property size glassSize: Qt.size(Math.max(1, root.width), Math.max(1, root.height))
        property real radius: Math.min(root.radius, root._minor / 2)
        // Bounded by the minor axis so small pills never fold across their centre.
        property real bezel: Math.min(root.bezel, root._minor * 0.45)
        property real refraction: root._wall ? Math.min(root.refraction, root._minor * 0.36) : 0
        property real dispersion: Math.max(0, Math.min(0.5, root.dispersion))
        property real magnify: root._wall ? Appearance.glassMagnify : 0
        property real blurPx: Appearance.glassBlurPx
        property real saturation: Appearance.glassSaturation
        property color tint: root._wall ? Appearance.alpha(root.color, Appearance.glassTintMix * root.color.a) : root.color
        property real dark: Appearance.dark ? 1 : 0
        property real rim: root.rim
        property real grain: Appearance.glassGrain
        property real hasBackdrop: root._wall ? 1 : 0
        // The backdrop covers the screen; express its rect in this item's pixels.
        property vector4d srcRect: root._wall
            ? Qt.vector4d(root.backdrop.drawRect.x - root.screenPos.x + pad,
                          root.backdrop.drawRect.y - root.screenPos.y + pad,
                          root.backdrop.drawRect.width, root.backdrop.drawRect.height)
            : Qt.vector4d(0, 0, 1, 1)
        property vector2d lightDir: Appearance.glassLight
        property real shadow: root.shadow ? Appearance.glassShadow : 0
        property real sheen: Appearance.glassSheen
        property real lift: Appearance.glassLift

        // The revision busts Qt's in-process shader cache (keyed by url), so a
        // rebuilt .qsb takes effect on `shell reload`; build-shaders.sh bumps it.
        fragmentShader: Qt.resolvedUrl("../shaders/liquidglass.frag.qsb") + "?rev=742044ee"
    }
}
