import QtQuick
import Quickshell
import qs.config
import qs.services
import ".."

BarItem {
    id: root
    show: VolumeService.micAvailable && (!option("onlyMuted", false) || VolumeService.micMuted)
    onClicked: VolumeService.toggleMicMute()
    onRightClicked: Quickshell.execDetached(["pavucontrol", "-t", "4"])
    BarIcon {
        name: VolumeService.micMuted ? "mic_off" : "mic"
        fill: 1
        color: VolumeService.micMuted ? Appearance.red : Appearance.fg
    }
}
