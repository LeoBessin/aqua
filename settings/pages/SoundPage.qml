import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import qs.components
import "../../controlcenter"
import ".."

Page {
    title: "Sound"
    Section {
        title: "Output"
        SliderRow {
            label: "Volume"; icon: VolumeService.icon(); iconTint: "#ff2d55"
            from: 0; to: 100; suffix: "%"
            value: VolumeService.volume
            onMoved: (v) => VolumeService.setVolumePercent(v)
        }
        ToggleRow { label: "Mute"; checked: VolumeService.muted; onToggled: (c) => { if (c !== VolumeService.muted) VolumeService.toggleMute() }
            last: true
        }
    }
    Card {
        Layout.fillWidth: true
        implicitHeight: outs.implicitHeight + 16
        DeviceList { id: outs; anchors.fill: parent; anchors.margins: 8; title: "Output device"; nodes: VolumeService.sinks; currentNode: VolumeService.sink; onPicked: (n) => VolumeService.setDefaultSink(n) }
    }
    Section {
        title: "Input"
        SliderRow {
            label: "Input volume"; icon: "mic"; iconTint: "#ff9500"
            from: 0; to: 100; suffix: "%"
            value: VolumeService.micVolume
            onMoved: (v) => VolumeService.setMicPercent(v)
        }
        ToggleRow { label: "Mute microphone"; checked: VolumeService.micMuted; onToggled: (c) => { if (c !== VolumeService.micMuted) VolumeService.toggleMicMute() }
            last: true
        }
    }
    Card {
        Layout.fillWidth: true
        implicitHeight: ins.implicitHeight + 16
        DeviceList { id: ins; anchors.fill: parent; anchors.margins: 8; title: "Input device"; nodes: VolumeService.sources; currentNode: VolumeService.source; onPicked: (n) => VolumeService.setDefaultSource(n) }
    }
    RowLayout {
        Item { Layout.fillWidth: true }
        Button { text: "Open Mixer…"; onClicked: Quickshell.execDetached(["pavucontrol"]) }
    }
}
