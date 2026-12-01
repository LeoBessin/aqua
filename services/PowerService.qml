pragma Singleton
// PowerService.qml — session actions. Lock goes through logind so hypridle runs
// the lock screen (the same path as the idle timeout and the keybind).
import QtQuick
import Quickshell
import qs.config

Singleton {
    function lock()     { Quickshell.execDetached(Settings.power.lockCommand && Settings.power.lockCommand.length
                                                  ? Settings.power.lockCommand : ["loginctl", "lock-session"]) }
    function logout()   { Quickshell.execDetached(["sh", "-c", "loginctl terminate-user \"$USER\""]) }
    function suspend()  { Quickshell.execDetached(["systemctl", "suspend"]) }
    function reboot()   { Quickshell.execDetached(["systemctl", "reboot"]) }
    function poweroff() { Quickshell.execDetached(["systemctl", "poweroff"]) }
    function reloadShell() { Quickshell.reload(true) }
}
