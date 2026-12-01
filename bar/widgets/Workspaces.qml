// Workspaces.qml — this monitor's niri workspaces. Click to switch, scroll to
// step, right-click for the overview.
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.config
import qs.services
import qs.components
import ".."

BarItem {
    id: root
    readonly property string style: option("style", "dots")
    readonly property var list: CompositorService.workspacesForScreen(barScreen)
    spacing: style === "dots" ? 5 : 2
    onRightClicked: CompositorService.toggleOverview()
    onScrolled: (d) => CompositorService.focusWorkspaceRelative(barScreen, d > 0 ? -1 : 1)

    Repeater {
        model: root.list
        delegate: Item {
            id: ws
            required property var modelData
            readonly property bool active: modelData.is_active
            readonly property var wins: CompositorService.windowsOnWorkspace(modelData.id)
            implicitHeight: Appearance.barHeight
            implicitWidth: root.style === "dots" ? (active ? 18 : 7)
                         : root.style === "numbers" ? Math.max(20, num.implicitWidth + 12)
                         : Math.max(22, icons.implicitWidth + 10)
            Behavior on implicitWidth { NumberAnimation { duration: Appearance.durMed; easing.type: Appearance.easing } }

            // Dots: macOS page-indicator look; the active one stretches.
            Rectangle {
                visible: root.style === "dots"
                anchors.centerIn: parent
                width: parent.implicitWidth
                height: 7
                radius: 3.5
                color: ws.active ? Appearance.fg
                     : ws.modelData.is_urgent ? Appearance.red
                     : ws.wins.length > 0 ? Appearance.fg2 : Appearance.fg3
                Behavior on color { ColorAnimation { duration: Appearance.durMed } }
            }
            Rectangle {
                visible: root.style !== "dots"
                anchors.centerIn: parent
                width: parent.implicitWidth
                height: 22
                radius: Appearance.radiusXs
                color: ws.active ? Appearance.pressed : hov.hovered ? Appearance.hover : "transparent"
            }
            BarText {
                id: num
                visible: root.style === "numbers"
                anchors.centerIn: parent
                text: ws.modelData.name || ws.modelData.idx
                color: ws.active ? Appearance.fg : Appearance.fg2
                bold: ws.active
            }
            Row {
                id: icons
                visible: root.style === "icons"
                anchors.centerIn: parent
                spacing: 3
                opacity: ws.active ? 1 : 0.55
                Repeater {
                    model: ws.wins.slice(0, 4)
                    IconImage {
                        required property var modelData
                        implicitSize: 15
                        source: AppsService.icon(modelData.app_id)
                    }
                }
                Label {
                    visible: ws.wins.length === 0
                    text: ws.modelData.idx
                    font.pixelSize: Appearance.fsSmall
                    secondary: true
                }
            }
            MouseArea {
                id: hov
                readonly property bool hovered: containsMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: CompositorService.focusWorkspace(ws.modelData)
                onWheel: (w) => root.scrolled(w.angleDelta.y)
            }
        }
    }
}
