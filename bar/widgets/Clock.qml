// Clock.qml — "Mon 2 Nov  10:42", the macOS menu-bar clock. Click opens the
// Notification Center (where the calendar lives); a dot marks unread items.
import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.components
import ".."

BarItem {
    id: root
    popover: "notifications"
    onRightClicked: NotifService.toggleDnd()
    readonly property bool showDate: option("date", true)
    readonly property bool seconds: option("seconds", false)
    readonly property bool h24: option("h24", true)

    SystemClock {
        id: clock
        precision: root.seconds ? SystemClock.Seconds : SystemClock.Minutes
    }
    BarText {
        visible: root.showDate
        text: Qt.formatDate(clock.date, "ddd d MMM")
    }
    BarText {
        text: Qt.formatTime(clock.date, root.h24 ? (root.seconds ? "HH:mm:ss" : "HH:mm")
                                                 : (root.seconds ? "h:mm:ss AP" : "h:mm AP"))
    }
    Rectangle {
        visible: NotifService.unreadCount > 0 && !NotifService.dnd
        implicitWidth: 6; implicitHeight: 6; radius: 3
        color: Appearance.accent
    }
    Icon {
        visible: NotifService.dnd
        name: "dark_mode"
        fill: 1
        size: Appearance.barIcon - 4
        color: Appearance.purple
    }
}
