// IconButton.qml — a round (or rounded-square) hover button around an Icon.
import QtQuick
import qs.config

Rectangle {
    id: root
    property string icon: ""
    property real iconSize: Appearance.iconMd
    property color iconColor: Appearance.fg
    property bool active: false          // accent-filled
    property bool round: true
    property bool flat: true             // no resting background
    property real fill: active ? 1 : 0
    property string tooltip: ""
    readonly property bool hovered: ma.containsMouse
    signal clicked
    signal rightClicked

    implicitWidth: iconSize + 14
    implicitHeight: iconSize + 14
    radius: round ? height / 2 : Appearance.radiusSm
    color: active ? Appearance.accent
         : ma.pressed ? Appearance.pressed
         : hovered ? Appearance.hover
         : flat ? "transparent" : Appearance.control
    Behavior on color { ColorAnimation { duration: Appearance.durFast } }

    Icon {
        anchors.centerIn: parent
        name: root.icon
        size: root.iconSize
        fill: root.fill
        color: root.active ? Appearance.onAccent : root.iconColor
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: (m) => m.button === Qt.RightButton ? root.rightClicked() : root.clicked()
    }
}
