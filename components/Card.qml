// Card.qml — a rounded content block nested inside glass (NC widgets, CC tiles).
// `glass: true` makes the card a glass piece of its own instead (the Control
// Center's modules, lerp/macOS 26 style): it draws a GlassRect behind its
// content, and its owner must add `region` to its window's blur.
import QtQuick
import Quickshell
import qs.config

Rectangle {
    id: card
    property bool hoverable: false
    property bool hovered: false
    property bool glass: false
    readonly property Region region: Region { item: card; radius: card.radius }

    radius: Appearance.radiusMd
    color: glass ? "transparent" : hoverable && hovered ? Appearance.cardHover : Appearance.card
    border.width: glass ? 0 : 1
    border.color: Appearance.separator
    Behavior on color { ColorAnimation { duration: Appearance.durFast } }

    GlassRect {
        anchors.fill: parent
        z: -1
        visible: card.glass
        radius: card.radius
        color: card.hoverable && card.hovered ? Appearance.glassStrong : Appearance.glass
    }
}
