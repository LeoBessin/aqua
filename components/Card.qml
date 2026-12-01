// Card.qml — a rounded content block nested inside glass (NC widgets, CC tiles).
import QtQuick
import qs.config

Rectangle {
    property bool hoverable: false
    property bool hovered: false
    radius: Appearance.radiusMd
    color: hoverable && hovered ? Appearance.cardHover : Appearance.card
    border.width: 1
    border.color: Appearance.separator
    Behavior on color { ColorAnimation { duration: Appearance.durFast } }
}
