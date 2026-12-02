// SystemMenu.qml — the "Apple menu".
import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.components

Item {
    id: root
    implicitWidth: 250
    implicitHeight: list.implicitHeight + 12
    property real radius: Appearance.radiusMenu
    property string confirm: ""      // action awaiting a second click

    Timer { id: confirmReset; interval: 3000; onTriggered: root.confirm = "" }
    function guarded(key, fn) {
        if (confirm === key) { ShellState.closePopover(); fn() }
        else { confirm = key; confirmReset.restart() }
    }

    MenuList {
        id: list
        anchors.fill: parent
        anchors.margins: Appearance.menuInset
        items: [
            { label: "About This Computer", icon: "info", action: () => { ShellState.openSettings("about") } },
            { separator: true },
            { label: "System Settings…", icon: "settings", action: () => ShellState.openSettings() },
            { label: "Wallpaper…", icon: "wallpaper", action: () => ShellState.openWallpicker(ShellState.popoverScreen) },
            { label: "Spotlight", icon: "search", shortcut: "⌥ Space", action: () => { ShellState.closePopover(); LauncherState.open("app", ShellState.popoverScreen) } },
            { separator: true },
            { label: NotifService.dnd ? "Turn Off Do Not Disturb" : "Do Not Disturb", icon: "do_not_disturb_on", action: () => NotifService.toggleDnd() },
            { label: "Reload Shell", icon: "refresh", action: () => PowerService.reloadShell() },
            { separator: true },
            { label: "Sleep", icon: "bedtime", action: () => { ShellState.closePopover(); PowerService.suspend() } },
            { label: root.confirm === "reboot" ? "Click again to restart" : "Restart…", icon: "restart_alt",
              destructive: root.confirm === "reboot", keep: true, action: () => root.guarded("reboot", PowerService.reboot) },
            { label: root.confirm === "poweroff" ? "Click again to shut down" : "Shut Down…", icon: "power_settings_new",
              destructive: root.confirm === "poweroff", keep: true, action: () => root.guarded("poweroff", PowerService.poweroff) },
            { separator: true },
            { label: "Lock Screen", icon: "lock", shortcut: "⌘ L", action: () => { ShellState.closePopover(); PowerService.lock() } },
            { label: root.confirm === "logout" ? "Click again to log out" : "Log Out…", icon: "logout",
              destructive: root.confirm === "logout", keep: true, action: () => root.guarded("logout", PowerService.logout) }
        ]
        onTriggered: (item) => { if (!item.keep) ShellState.closePopover() }
    }
}
