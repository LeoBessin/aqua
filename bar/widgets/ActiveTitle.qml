import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import ".."

BarItem {
    id: root
    readonly property var win: CompositorService.windowForScreen(barScreen)
    show: !!win && win.title !== ""
    interactive: false
    BarText {
        text: root.win ? root.win.title : ""
        secondary: true
        Layout.maximumWidth: 360
    }
}
