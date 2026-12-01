// SysStats.qml — CPU and memory at a glance; click for details, right-click
// opens btop.
import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.components
import ".."

BarItem {
    id: root
    popover: "sysstats"
    readonly property bool compact: option("compact", false)
    readonly property bool temp: option("temp", false)
    Component.onCompleted: SystemStatsService.refs++
    Component.onDestruction: SystemStatsService.refs--
    onRightClicked: Quickshell.execDetached([Settings.tools.terminal, "--title", "btop", "-e", "btop"])

    function col(l) { return l === 2 ? Appearance.red : l === 1 ? Appearance.yellow : Appearance.fg }

    BarIcon { name: "memory"; size: Appearance.barIcon - 1 }
    BarText {
        visible: !root.compact
        text: SystemStatsService.cpuPercent + "%"
        color: root.col(SystemStatsService.level(SystemStatsService.cpuPercent, 50, 80))
    }
    BarText {
        visible: !root.compact
        text: SystemStatsService.ramUsedGb.toFixed(1) + "G"
        color: root.col(SystemStatsService.level(SystemStatsService.ramPercent, 65, 85))
    }
    BarText {
        visible: !root.compact && root.temp && SystemStatsService.cpuTemp > 0
        text: Math.round(SystemStatsService.cpuTemp) + "°"
        color: root.col(SystemStatsService.level(SystemStatsService.cpuTemp, 75, 90))
    }
    BarIcon {
        visible: SystemStatsService.npuActive
        name: "neurology"
        size: Appearance.barIcon - 3
        color: Appearance.accent
        fill: 1
    }
}
