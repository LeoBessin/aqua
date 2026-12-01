// GlassRect.qml — the macOS "material" look: translucent fill (the compositor
// blurs what is behind it, see BackgroundEffect in the owning window), a 1px
// light inner rim, a dark hairline outside, and a soft drop shadow.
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
    default property alias content: inner.data

    RectangularShadow {
        anchors.fill: bg
        visible: root.shadow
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
        color: root.color
        border.width: root.outline ? 1 : 0
        border.color: Appearance.border
        Behavior on color { ColorAnimation { duration: Appearance.durMed } }
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: Math.max(0, root.radius - 1)
        color: "transparent"
        visible: root.rim
        border.width: 1
        border.color: Appearance.highlight
    }
    Item {
        id: inner
        anchors.fill: parent
    }
}
