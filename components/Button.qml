// Button.qml — macOS push button. `primary` = accent filled; `destructive` = red text.
import QtQuick
import QtQuick.Layouts
import qs.config

Rectangle {
    id: root
    property string text: ""
    property string icon: ""
    property bool primary: false
    property bool destructive: false
    property bool enabled_: true
    readonly property bool hovered: ma.containsMouse
    signal clicked

    implicitHeight: 28
    implicitWidth: row.implicitWidth + 24
    radius: height / 2                  // macOS 26: capsule
    opacity: enabled_ ? 1 : 0.45
    color: primary ? (ma.pressed ? Qt.darker(Appearance.accent, 1.15) : hovered ? Qt.lighter(Appearance.accent, 1.08) : Appearance.accent)
                   : (ma.pressed ? Appearance.pressed : hovered ? Appearance.cardHover : Appearance.control)
    Behavior on color { ColorAnimation { duration: Appearance.durFast } }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Icon {
            visible: root.icon !== ""
            name: root.icon
            size: Appearance.iconSm
            color: label.color
        }
        Label {
            id: label
            text: root.text
            font.weight: Font.Medium
            color: root.primary ? Appearance.onAccent : root.destructive ? Appearance.red : Appearance.fg
        }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        enabled: root.enabled_
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
