// AppMenu.qml — the focused app's menu: new window / desktop actions and niri
// window management for the window shown in the bar.
import QtQuick
import qs.config
import qs.services
import qs.components

Item {
    id: root
    readonly property var win: ShellState.popoverData
    readonly property var entry: win ? AppsService.entry(win.app_id) : null
    implicitWidth: 250
    implicitHeight: list.implicitHeight + 12
    property real radius: Appearance.radiusMenu

    function wa(a) { return () => CompositorService.action(a, "--id", root.win.id) }

    MenuList {
        id: list
        anchors.fill: parent
        anchors.margins: Appearance.menuInset
        items: {
            if (!root.win) return [{ label: "No window", enabled: false }]
            var out = [{ label: root.entry ? root.entry.name : AppsService.name(root.win.app_id), enabled: false }, { separator: true }]
            if (root.entry) {
                out.push({ label: "New Window", icon: "add", action: () => AppsService.launch(root.entry) })
                var acts = root.entry.actions || []
                for (var i = 0; i < acts.length; i++) {
                    let a = acts[i]
                    out.push({ label: a.name, icon: "chevron_right", action: () => a.execute() })
                }
                out.push({ separator: true })
            }
            out.push({ label: "Toggle Floating", icon: "picture_in_picture", action: () => CompositorService.action("toggle-window-floating", "--id", root.win.id) })
            out.push({ label: "Fullscreen", icon: "fullscreen", action: () => CompositorService.action("fullscreen-window", "--id", root.win.id) })
            out.push({ label: "Maximize Column", icon: "width_full", action: () => { CompositorService.focusWindow(root.win.id); CompositorService.action("maximize-column") } })
            out.push({ separator: true })
            out.push({ label: "Close Window", icon: "close", action: () => CompositorService.closeWindow(root.win.id) })
            var all = CompositorService.windowsForApp(root.win.app_id)
            if (all.length > 1)
                out.push({ label: "Quit (" + all.length + " windows)", icon: "cancel", destructive: true,
                           action: () => all.forEach(w => CompositorService.closeWindow(w.id)) })
            return out
        }
        onTriggered: ShellState.closePopover()
    }
}
