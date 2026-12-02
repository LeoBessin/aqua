// MenuList.qml — a macOS menu body: rows of { label, icon?, shortcut?, action,
// separator?, destructive?, enabled?, checked?, submenu? }. Hover highlight is
// the accent, like a real NSMenu.
import QtQuick
import QtQuick.Layouts
import qs.config

ColumnLayout {
    id: root
    property var items: []
    signal triggered(var item)
    spacing: 0

    Repeater {
        model: root.items
        delegate: Loader {
            required property var modelData
            Layout.fillWidth: true
            sourceComponent: modelData.separator ? sepC : rowC

            Component {
                id: sepC
                Item {
                    implicitHeight: 9
                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width - 20
                        height: 1
                        color: Appearance.separator
                    }
                }
            }
            Component {
                id: rowC
                Rectangle {
                    id: row
                    readonly property bool en: modelData.enabled !== false
                    implicitHeight: 26
                    implicitWidth: rl.implicitWidth + 28
                    radius: Appearance.radiusMenuItem
                    color: en && ma.containsMouse ? Appearance.accent : "transparent"
                    readonly property color tc: !en ? Appearance.fg3
                                              : ma.containsMouse ? Appearance.onAccent
                                              : modelData.destructive ? Appearance.red : Appearance.fg
                    RowLayout {
                        id: rl
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 10
                        spacing: 8
                        Icon {
                            visible: !!modelData.icon || modelData.checked !== undefined
                            name: modelData.checked !== undefined ? (modelData.checked ? "check" : "") : (modelData.icon || "")
                            size: Appearance.iconSm
                            color: row.tc
                            Layout.preferredWidth: Appearance.iconSm
                        }
                        Label {
                            text: modelData.label || ""
                            color: row.tc
                            Layout.fillWidth: true
                        }
                        Label {
                            visible: !!modelData.shortcut
                            text: modelData.shortcut || ""
                            color: ma.containsMouse ? Appearance.onAccent : Appearance.fg3
                        }
                        Icon {
                            visible: !!modelData.submenu
                            name: "chevron_right"
                            size: Appearance.iconSm
                            color: row.tc
                        }
                    }
                    MouseArea {
                        id: ma
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: row.en
                        onClicked: {
                            if (modelData.action) modelData.action()
                            root.triggered(modelData)
                        }
                    }
                }
            }
        }
    }
}
