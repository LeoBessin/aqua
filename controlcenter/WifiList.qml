// WifiList.qml — scanned Wi-Fi networks. Clicking a secured, unknown network
// asks for its password inline; scanning runs only while the list is shown.
import QtQuick
import QtQuick.Layouts
import Quickshell.Networking
import qs.config
import qs.services
import qs.components

Item {
    id: root
    property real maxHeight: 300
    property var pending: null          // network awaiting a password
    implicitHeight: Math.min(maxHeight, col.implicitHeight)
    Component.onCompleted: NetworkService.scanRefs++
    Component.onDestruction: NetworkService.scanRefs--

    ScrollArea {
        anchors.fill: parent
        ColumnLayout {
            id: col
            width: parent.width
            spacing: 1
            Label {
                visible: NetworkService.wifiEnabled && NetworkService.networks.length === 0
                text: "Searching…"
                secondary: true
                Layout.margins: 6
            }
            Repeater {
                model: NetworkService.wifiEnabled ? NetworkService.networks : []
                delegate: ColumnLayout {
                    id: d
                    required property var modelData
                    readonly property bool asking: root.pending === modelData
                    Layout.fillWidth: true
                    spacing: 4
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 34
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
                                    name: d.modelData.signalStrength > 0.66 ? "wifi" : d.modelData.signalStrength > 0.33 ? "wifi_2_bar" : "wifi_1_bar"
                                    size: 16; fill: 1
                                    color: d.modelData.connected ? Appearance.onAccent : Appearance.fg
                                }
                            }
                            Label { text: d.modelData.name; Layout.fillWidth: true; font.weight: d.modelData.connected ? Font.DemiBold : Font.Normal }
                            Icon {
                                visible: d.modelData.stateChanging
                                name: "progress_activity"; size: 15; color: Appearance.fg2
                                RotationAnimator on rotation { running: d.modelData.stateChanging; from: 0; to: 360; duration: 900; loops: Animation.Infinite }
                            }
                            Icon { visible: NetworkService.isSecure(d.modelData); name: "lock"; size: 14; color: Appearance.fg3 }
                        }
                        MouseArea {
                            id: ma
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var n = d.modelData
                                if (n.connected) n.disconnect()
                                else if (n.known || !NetworkService.isSecure(n)) NetworkService.connect(n)
                                else root.pending = d.asking ? null : n
                            }
                        }
                    }
                    RowLayout {
                        visible: d.asking
                        Layout.fillWidth: true
                        Layout.leftMargin: 42
                        Layout.rightMargin: 6
                        TextField {
                            id: pw
                            Layout.fillWidth: true
                            placeholder: "Password"
                            password: true
                            onVisibleChanged: if (visible) forceFocus()
                            onAccepted: { NetworkService.connect(d.modelData, text); text = ""; root.pending = null }
                        }
                        Button { text: "Join"; primary: true; onClicked: pw.accepted() }
                    }
                    Connections {
                        target: d.modelData
                        function onConnectionFailed(reason) {
                            if (reason === ConnectionFailReason.NoSecrets) root.pending = d.modelData
                        }
                    }
                }
            }
        }
    }
}
