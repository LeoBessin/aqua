// Tray.qml — StatusNotifier items. Left click activates (or opens the menu for
// menu-only items), middle click is the secondary action, right click opens
// the item's menu as a popover.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.config
import qs.services
import ".."

BarItem {
    id: root
    // Hidden in demo mode: tray items are real apps with real tooltips and menus.
    show: SystemTray.items.values.length > 0 && !Demo.enabled
    interactive: false
    spacing: 0
    Repeater {
        model: SystemTray.items
        delegate: BarItem {
            id: ti
            required property var modelData
            barScreen: root.barScreen
            highlighted: ShellState.isOpen("tray", barScreen) && ShellState.popoverData === modelData
            onClicked: modelData.onlyMenu && modelData.hasMenu ? togglePopover("tray", modelData) : modelData.activate()
            onMiddleClicked: modelData.secondaryActivate()
            onRightClicked: if (modelData.hasMenu) togglePopover("tray", modelData)
            onScrolled: (d) => modelData.scroll(d, false)
            IconImage {
                implicitSize: Appearance.barIcon
                source: ti.modelData.icon
            }
        }
    }
}
