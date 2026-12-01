// StatsPopover.qml — Activity Monitor at a glance.
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import qs.components

Item {
    id: root
    implicitWidth: 300
    implicitHeight: col.implicitHeight + 28
    Component.onCompleted: SystemStatsService.refs++
    Component.onDestruction: SystemStatsService.refs--

    component Meter: ColumnLayout {
        id: m
        property string label
        property string value
        property real frac
        property color tint: Appearance.accent
        spacing: 5
        Layout.fillWidth: true
        RowLayout {
            Label { text: m.label; secondary: true; Layout.fillWidth: true }
            Label { text: m.value; font.weight: Font.DemiBold; font.features: { "tnum": 1 } }
        }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 6
            radius: 3
            color: Appearance.control
            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, m.frac))
                height: parent.height
                radius: 3
                color: m.tint
                Behavior on width { NumberAnimation { duration: Appearance.durMed } }
            }
        }
    }
    function levelTint(l) { return l === 2 ? Appearance.red : l === 1 ? Appearance.orange : Appearance.accent }

    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: 14
        spacing: 12
        Label { text: "Activity"; font.weight: Font.Bold; font.pixelSize: Appearance.fsTitle }
        Meter {
            label: "CPU"; value: SystemStatsService.cpuPercent + "%"
            frac: SystemStatsService.cpuPercent / 100
            tint: root.levelTint(SystemStatsService.level(SystemStatsService.cpuPercent, 50, 80))
        }
        Meter {
            label: "Memory"
            value: SystemStatsService.ramUsedGb.toFixed(1) + " / " + SystemStatsService.ramTotalGb.toFixed(0) + " GB"
            frac: SystemStatsService.ramPercent / 100
            tint: root.levelTint(SystemStatsService.level(SystemStatsService.ramPercent, 65, 85))
        }
        Meter {
            visible: SystemStatsService.cpuTemp > 0
            label: "CPU temperature"; value: Math.round(SystemStatsService.cpuTemp) + " °C"
            frac: SystemStatsService.cpuTemp / 100
            tint: root.levelTint(SystemStatsService.level(SystemStatsService.cpuTemp, 75, 90))
        }
        RowLayout {
            Icon { name: "neurology"; size: 16; fill: 1; color: SystemStatsService.npuActive ? Appearance.accent : Appearance.fg3 }
            Label { text: SystemStatsService.npuActive ? "NPU active" : "NPU idle"; secondary: true; Layout.fillWidth: true }
        }
        Button {
            Layout.fillWidth: true
            text: "Open btop"
            icon: "monitoring"
            onClicked: { ShellState.closePopover(); Quickshell.execDetached([Settings.tools.terminal, "--title", "btop", "-e", "btop"]) }
        }
    }
}
