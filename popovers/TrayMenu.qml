// TrayMenu.qml — a StatusNotifier item's DBus menu, drawn natively.
// Submenus drill in with a Back row. Re-assigning the opener's menu on open
// makes the app receive AboutToShow over DBus, so menus such as nm-applet's
// repopulate fresh (kept from the old bar).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.services
import qs.components

Item {
    id: root
    readonly property var item: ShellState.popoverData
    property var stack: []
    implicitWidth: Math.max(220, col.implicitWidth + 12)
    implicitHeight: col.implicitHeight + 12
    property real radius: Appearance.radiusMenu

    QsMenuOpener { id: opener }
    QsMenuOpener { id: sub }
    Component.onCompleted: { opener.menu = null; opener.menu = item ? item.menu : null }
    onItemChanged: { stack = []; sub.menu = null; opener.menu = null; opener.menu = item ? item.menu : null }

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: Appearance.menuInset
        spacing: 0

        Rectangle {
            visible: root.stack.length > 0
            Layout.fillWidth: true
            implicitHeight: 26
            radius: Appearance.radiusMenuItem
            color: backMa.containsMouse ? Appearance.hover : "transparent"
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 6
                spacing: 6
                Icon { name: "chevron_left"; size: 16; color: Appearance.fg2 }
                Label { text: "Back"; Layout.fillWidth: true }
            }
            MouseArea {
                id: backMa
                anchors.fill: parent
                hoverEnabled: true
                onClicked: {
                    var s = root.stack.slice()
                    var prev = s.pop()
                    root.stack = s
                    sub.menu = s.length > 0 ? prev : null
                }
            }
        }

        Repeater {
            model: sub.menu ? sub.children.values : opener.children.values
            delegate: Item {
                id: row
                required property var modelData
                readonly property var e: modelData
                Layout.fillWidth: true
                implicitWidth: rl.implicitWidth + 24
                implicitHeight: e && e.isSeparator ? 9 : 26
                opacity: e && e.enabled ? 1 : 0.4

                Rectangle {
                    visible: row.e && row.e.isSeparator
                    anchors.centerIn: parent
                    width: parent.width - 16
                    height: 1
                    color: Appearance.separator
                }
                Rectangle {
                    anchors.fill: parent
                    visible: !(row.e && row.e.isSeparator)
                    radius: Appearance.radiusMenuItem
                    color: ma.containsMouse && row.e && row.e.enabled ? Appearance.accent : "transparent"
                }
                RowLayout {
                    id: rl
                    visible: !(row.e && row.e.isSeparator)
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    spacing: 8
                    readonly property color tc: ma.containsMouse ? Appearance.onAccent : Appearance.fg
                    Icon {
                        visible: row.e && row.e.buttonType !== QsMenuButtonType.None
                        name: row.e && row.e.checkState === Qt.Checked ? "check" : ""
                        size: 15
                        color: rl.tc
                        Layout.preferredWidth: 15
                    }
                    IconImage {
                        visible: !!(row.e && row.e.icon)
                        implicitSize: 16
                        source: {
                            var ic = row.e ? row.e.icon : ""
                            if (!ic) return ""
                            return ic.startsWith("image://") || ic.startsWith("/") || ic.startsWith("file://") ? ic : "image://icon/" + ic
                        }
                    }
                    Label { text: row.e ? row.e.text : ""; color: rl.tc; Layout.fillWidth: true }
                    Icon { visible: row.e && row.e.hasChildren; name: "chevron_right"; size: 15; color: rl.tc }
                }
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: row.e && row.e.enabled && !row.e.isSeparator
                    onClicked: {
                        if (row.e.hasChildren) {
                            var s = root.stack.slice()
                            s.push(sub.menu)
                            root.stack = s
                            sub.menu = row.e
                        } else {
                            row.e.triggered()
                            ShellState.closePopover()
                        }
                    }
                }
            }
        }
    }
}
