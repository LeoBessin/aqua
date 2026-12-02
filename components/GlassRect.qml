// GlassRect.qml — the macOS "material" look: translucent fill (the compositor
// blurs what is behind it, see BackgroundEffect in the owning window), a 1px
// light inner rim, a dark hairline outside, and a soft drop shadow.
// With Settings → Appearance → Glass "Liquid" the fill and rims are replaced by
// LiquidGlass (a lens shader); pass `backdrop` + `screenPos` for true refraction.
import QtQuick
import QtQuick.Effects
import qs.config

Item {
    id: root
    property color color: Appearance.glass
    property real radius: Appearance.radiusLg
    property bool shadow: true
    property bool rim: true
    property bool outline: true
    // Liquid only when there is a panel to draw (bare popovers pass "transparent").
    property bool liquid: Appearance.liquidGlass && root.color.a > 0
    property var backdrop: null                // WallpaperBackdrop (liquid only)
    property point screenPos: Qt.point(0, 0)   // top-left on the screen (with backdrop)
    default property alias content: inner.data

    RectangularShadow {
        anchors.fill: bg
        visible: root.shadow && !root.liquid
        radius: root.radius
        blur: 28
        spread: 0
        offset: Qt.vector2d(0, 8)
        color: Appearance.shadow
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: root.radius
        color: root.liquid ? "transparent" : root.color
        border.width: root.outline && !root.liquid ? 1 : 0
        border.color: Appearance.border
        Behavior on color { ColorAnimation { duration: Appearance.durMed } }
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: Math.max(0, root.radius - 1)
        color: "transparent"
        visible: root.rim && !root.liquid
        border.width: 1
        border.color: Appearance.highlight
    }
    Loader {
        anchors.fill: parent
        active: root.liquid
        sourceComponent: LiquidGlass {
            color: root.color
            radius: root.radius
            backdrop: root.backdrop
            screenPos: root.screenPos
            shadow: root.shadow
        }
    }
    Item {
        id: inner
        anchors.fill: parent
    }
}
