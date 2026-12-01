// Updates.qml — shown only when there is something to update (or a check is
// running). Click for the breakdown and the Update button; right-click re-checks.
import QtQuick
import qs.config
import qs.services
import qs.components
import ".."

BarItem {
    id: root
    show: UpdateService.totalCount > 0 || UpdateService.userChecking
    popover: "updates"
    onRightClicked: UpdateService.runCheck()
    BarIcon {
        id: ic
        name: UpdateService.checking ? "sync" : "system_update_alt"
        RotationAnimation on rotation {
            running: UpdateService.checking
            from: 0; to: 360; duration: 1200; loops: Animation.Infinite
            onRunningChanged: if (!running) ic.rotation = 0
        }
    }
    BarText {
        visible: UpdateService.totalCount > 0
        text: UpdateService.totalCount
    }
}
