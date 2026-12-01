// LockBatteries.qml — small. One device: a big ring with the percentage and
// time left. Several: up to four rings in a 2×2 grid, device glyph inside.
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components

LockCard {
    id: root
    show: BatteryService.count > 0
    readonly property var devs: BatteryService.devices.slice(0, 4)

    function tint(d) {
        if (d.charging || d.full) return "#30d158"
        if (d.percent <= 15) return "#ff453a"
        if (d.percent <= 30) return "#ffd60a"
        return "#ffffff"
    }

    // Single device
    ColumnLayout {
        anchors.fill: parent
        visible: root.devs.length === 1
        spacing: 6
        Ring {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 86; implicitHeight: 86
            stroke: 8
            value: root.devs.length ? root.devs[0].percent / 100 : 0
            color: root.devs.length ? root.tint(root.devs[0]) : "#ffffff"
            track: "#26ffffff"
            Label {
                anchors.centerIn: parent
                text: root.devs.length ? root.devs[0].percent + "%" : ""
                color: "#ffffff"
                font.pixelSize: 20
                font.weight: Font.DemiBold
            }
        }
        Label {
            Layout.alignment: Qt.AlignHCenter
            text: BatteryService.laptopCharging ? (BatteryService.laptopTime ? BatteryService.laptopTime + " to full" : "Charging")
                : BatteryService.laptopTime ? BatteryService.laptopTime + " left" : (root.devs.length ? root.devs[0].name : "")
            color: "#ccffffff"
            font.pixelSize: Appearance.fsSmall
        }
    }

    // Several devices
    GridLayout {
        anchors.centerIn: parent
        visible: root.devs.length > 1
        columns: 2
        rowSpacing: 6
        columnSpacing: 6
        Repeater {
            model: root.devs.length > 1 ? root.devs : []
            ColumnLayout {
                required property var modelData
                Layout.preferredWidth: 64
                spacing: 2
                Ring {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 46; implicitHeight: 46
                    stroke: 5
                    value: modelData.percent / 100
                    color: root.tint(modelData)
                    track: "#26ffffff"
                    Icon {
                        anchors.centerIn: parent
                        name: modelData.charging ? "bolt" : modelData.icon
                        fill: 1; size: 18
                        color: modelData.charging ? "#30d158" : "#ffffff"
                    }
                }
                Label {
                    Layout.alignment: Qt.AlignHCenter
                    text: modelData.percent + "%"
                    color: "#ffffff"
                    font.pixelSize: Appearance.fsCaption
                    font.weight: Font.DemiBold
                }
            }
        }
    }
}
