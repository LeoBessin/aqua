// AppName.qml — bold name of the focused app; click for its app menu.
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import ".."

BarItem {
    id: root
    readonly property var win: CompositorService.windowForScreen(barScreen)
    popover: "app"
    popoverData: win
    BarText {
        bold: true
        text: root.win ? AppsService.name(root.win.app_id) : "Desktop"
        Layout.maximumWidth: 220
    }
}
