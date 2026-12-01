import QtQuick
import qs.config
import qs.services
import ".."

BarItem {
    onClicked: LauncherState.open("app", barScreen)
    BarIcon { name: "search" }
}
