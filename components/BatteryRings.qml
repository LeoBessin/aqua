// BatteryRings.qml — Apple's Batteries widget: one ring per device (laptop
// first, then peripherals from UPower and BlueZ), device glyph in the middle.
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

Item {
    id: root
    property var devices: BatteryService.devices
    property int ring: 52
    property bool onDark: false
    implicitWidth: flow.implicitWidth
    implicitHeight: devices.length > 0 ? flow.implicitHeight : 0
    visible: devices.length > 0

    function tint(d) {
        if (d.charging || d.full) return Appearance.green
        if (d.percent <= 15) return Appearance.red
        if (d.percent <= 30) return Appearance.yellow
        return onDark ? "#ffffff" : Appearance.fg
    }

    RowLayout {
        id: flow
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 14
        Repeater {
            model: root.devices.slice(0, 4)
            delegate: ColumnLayout {
                required property var modelData
                spacing: 4
                Ring {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: root.ring
                    implicitHeight: root.ring
                    stroke: root.ring * 0.1
                    value: modelData.percent / 100
                    color: root.tint(modelData)
                    track: root.onDark ? "#26ffffff" : Appearance.control
                    Icon {
                        anchors.centerIn: parent
                        name: modelData.charging ? "bolt" : modelData.icon
                        fill: 1
                        size: root.ring * 0.38
                        color: modelData.charging ? Appearance.green : (root.onDark ? "#ffffff" : Appearance.fg)
                    }
                }
                Label {
                    Layout.alignment: Qt.AlignHCenter
                    text: modelData.percent + "%"
                    font.pixelSize: Appearance.fsSmall
                    font.weight: Font.DemiBold
                    color: root.onDark ? "#ffffff" : Appearance.fg
                }
            }
        }
    }
}
