// BluetoothList.qml — paired devices first, then nearby ones (discovery runs
// while the list is shown). Click connects/disconnects, or pairs a new device.
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components

Item {
    id: root
    property real maxHeight: 300
    implicitHeight: Math.min(maxHeight, col.implicitHeight)
    Component.onCompleted: BluetoothService.setDiscovering(true)
    Component.onDestruction: BluetoothService.setDiscovering(false)

    ScrollArea {
        anchors.fill: parent
        ColumnLayout {
            id: col
            width: parent.width
            spacing: 1
            Label {
                visible: !BluetoothService.enabled
                text: "Bluetooth is off"
                secondary: true
                Layout.margins: 6
            }
            Repeater {
                model: BluetoothService.enabled ? BluetoothService.devices.filter(d => d.name) : []
                delegate: Rectangle {
                    id: d
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 38
                    radius: Appearance.radiusSm
                    color: ma.containsMouse ? Appearance.hover : "transparent"
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 6
                        anchors.rightMargin: 8
                        spacing: 10
                        Rectangle {
                            implicitWidth: 26; implicitHeight: 26; radius: 13
                            color: d.modelData.connected ? Appearance.accent : Appearance.control
                            Icon {
                                anchors.centerIn: parent
                                name: BluetoothService.icon(d.modelData)
                                size: 15; fill: 1
                                color: d.modelData.connected ? Appearance.onAccent : Appearance.fg
                            }
                        }
                        ColumnLayout {
                            spacing: 0
                            Layout.fillWidth: true
                            Label { text: d.modelData.name; Layout.fillWidth: true }
                            Label {
                                visible: text !== ""
                                text: d.modelData.pairing ? "Pairing…"
                                    : d.modelData.connected && d.modelData.batteryAvailable ? Math.round(d.modelData.battery * 100) + "%"
                                    : !d.modelData.paired ? "Not paired" : ""
                                secondary: true
                                font.pixelSize: Appearance.fsCaption
                            }
                        }
                        IconButton {
                            visible: d.modelData.paired && ma.containsMouse
                            icon: "close"; iconSize: 14
                            onClicked: d.modelData.forget()
                        }
                    }
                    MouseArea {
                        id: ma
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        z: -1
                        onClicked: BluetoothService.activate(d.modelData)
                    }
                }
            }
        }
    }
}
