import QtQuick
import qs.config
import qs.services
import qs.components
import ".."

BarItem {
    popover: "notifications"
    onRightClicked: NotifService.toggleDnd()
    BarIcon {
        name: NotifService.dnd ? "do_not_disturb_on" : NotifService.unreadCount > 0 ? "notifications_unread" : "notifications"
        fill: NotifService.unreadCount > 0 ? 1 : 0
        color: NotifService.dnd ? Appearance.purple : Appearance.fg
    }
}
