import QtQuick
import Quickshell
import qs.config
import qs.components
import ".."

BarItem {
    onClicked: Quickshell.execDetached([Quickshell.shellDir + "/scripts/open_portainer.sh", Settings.tools.portainerUrl])
    Label {
        text: ""
        font.family: Appearance.fontNerd
        font.pixelSize: Appearance.barIcon
    }
}
