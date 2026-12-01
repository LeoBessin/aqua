// BatteryGlyph.qml — the macOS battery: rounded outline, fill proportional to
// charge, terminal nub, bolt overlay while charging.
import QtQuick
import qs.config

Item {
    id: root
    property real percent: 100
    property bool charging: false
    property color tint: Appearance.fg
    implicitWidth: 25
    implicitHeight: 12

    readonly property color _fill: charging ? Appearance.green : percent <= 15 ? Appearance.red : percent <= 30 ? Appearance.yellow : tint

    Rectangle {
        id: shell
        width: parent.width - 3
        height: parent.height
        radius: 3.5
        color: "transparent"
        border.width: 1
        border.color: Appearance.alpha(root.tint, 0.45)
        Rectangle {
            x: 2; y: 2
            height: parent.height - 4
            width: Math.max(1.5, (parent.width - 4) * Math.max(0, Math.min(100, root.percent)) / 100)
            radius: 1.5
            color: root._fill
            Behavior on width { NumberAnimation { duration: Appearance.durMed } }
            Behavior on color { ColorAnimation { duration: Appearance.durMed } }
        }
    }
    Rectangle {
        anchors.left: shell.right
        anchors.leftMargin: 1
        anchors.verticalCenter: parent.verticalCenter
        width: 1.5
        height: parent.height * 0.36
        radius: 1
        color: Appearance.alpha(root.tint, 0.45)
    }
    Icon {
        visible: root.charging
        anchors.centerIn: shell
        name: "bolt"
        fill: 1
        size: root.height + 2
        color: Appearance.dark ? "#ffffff" : "#1d1d1f"
        style: Text.Outline
        styleColor: Appearance.alpha("#000000", 0.35)
    }
}
