import QtQuick
import Quickshell
import qs.config
import qs.services
import ".."

BarItem {
    id: root
    popover: "sound"
    onMiddleClicked: VolumeService.toggleMute()
    onRightClicked: Quickshell.execDetached(["pavucontrol", "-t", "3"])
    onScrolled: (d) => VolumeService.setVolume(d)
    BarIcon { name: VolumeService.icon(); fill: 1 }
    BarText {
        visible: root.option("percent", false)
        text: VolumeService.muted ? "Muted" : VolumeService.volume + "%"
    }
}
