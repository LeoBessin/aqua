import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import qs.components
import "../controlcenter"

Item {
    implicitWidth: 320
    implicitHeight: col.implicitHeight + 24
    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8
        Label { text: "Sound"; font.weight: Font.Bold; font.pixelSize: Appearance.fsTitle }
        Slider {
            Layout.fillWidth: true
            icon: VolumeService.icon()
            value: VolumeService.volume / 100
            onMoved: (v) => VolumeService.setVolumePercent(v * 100)
            onIconClicked: VolumeService.toggleMute()
        }
        DeviceList { Layout.fillWidth: true; title: "Output"; nodes: VolumeService.sinks; currentNode: VolumeService.sink; onPicked: (n) => VolumeService.setDefaultSink(n) }
        DeviceList { Layout.fillWidth: true; title: "Input"; nodes: VolumeService.sources; currentNode: VolumeService.source; onPicked: (n) => VolumeService.setDefaultSource(n) }
        Separator {}
        Button {
            Layout.fillWidth: true
            text: "Sound Mixer…"
            onClicked: { ShellState.closePopover(); Quickshell.execDetached(["pavucontrol"]) }
        }
    }
}
