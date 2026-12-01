// Toggle.qml — macOS switch.
import QtQuick
import qs.config

Rectangle {
    id: root
    property bool checked: false
    property bool small: false
    signal toggled(bool checked)

    implicitWidth: small ? 32 : 40
    implicitHeight: small ? 18 : 24
    radius: height / 2
    color: checked ? Appearance.accent : Appearance.control
    Behavior on color { ColorAnimation { duration: Appearance.durMed } }

    Rectangle {
        id: knob
        width: parent.height - 4
        height: width
        radius: width / 2
        y: 2
        x: root.checked ? root.width - width - 2 : 2
        color: "#ffffff"
        Behavior on x { NumberAnimation { duration: Appearance.durMed; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
        layer.enabled: true
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}
