pragma Singleton
// SystemStatsService.qml — CPU %, RAM, CPU temperature and NPU activity.
//
// Everything is read through FileViews (no subprocess per poll). Polling only
// runs while something displays the numbers: consumers bump `refs`.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property int refs: 0
    property int pollMs: 2000

    property real cpuPercent: 0
    property real ramUsedGb: 0
    property real ramTotalGb: 0
    readonly property real ramPercent: ramTotalGb > 0 ? ramUsedGb / ramTotalGb * 100 : 0
    property real cpuTemp: 0                // °C, 0 when no sensor found
    property bool npuActive: false          // AMD XDNA accel0 in power state D0

    property var _prevStat: null
    property string _tempPath: ""

    function level(v, warn, crit) { return v >= crit ? 2 : v >= warn ? 1 : 0 }

    Timer {
        interval: root.pollMs
        running: root.refs > 0
        repeat: true
        triggeredOnStart: true
        onTriggered: { stat.reload(); mem.reload(); npu.reload(); if (root._tempPath) temp.reload() }
    }

    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: {
            // cpu  user nice system idle iowait irq softirq steal …
            var p = text().split("\n")[0].trim().split(/\s+/).map(Number)
            if (p.length < 5) return
            var idle = p[4] + (p[5] || 0)
            var busy = p[1] + p[2] + p[3] + (p[6] || 0) + (p[7] || 0) + (p[8] || 0)
            var total = idle + busy
            if (root._prevStat) {
                var dt = total - root._prevStat.total
                if (dt > 0) root.cpuPercent = Math.round((1 - (idle - root._prevStat.idle) / dt) * 100)
            }
            root._prevStat = { total: total, idle: idle }
        }
    }
    FileView {
        id: mem
        path: "/proc/meminfo"
        onLoaded: {
            var t = text()
            var tot = /MemTotal:\s+(\d+)/.exec(t)
            var av = /MemAvailable:\s+(\d+)/.exec(t)
            if (tot) root.ramTotalGb = parseInt(tot[1]) / 1048576
            if (tot && av) root.ramUsedGb = (parseInt(tot[1]) - parseInt(av[1])) / 1048576
        }
    }
    FileView {
        id: npu
        path: "/sys/class/accel/accel0/device/power_state"
        printErrors: false
        onLoaded: root.npuActive = text().trim() === "D0"
    }
    FileView {
        id: temp
        path: root._tempPath
        printErrors: false
        onLoaded: root.cpuTemp = (parseInt(text()) || 0) / 1000
    }
    Process {
        running: true
        command: ["sh", "-c", "for d in /sys/class/hwmon/hwmon*; do case $(cat $d/name) in k10temp|coretemp|zenpower) echo $d/temp1_input; exit;; esac; done"]
        stdout: StdioCollector { onStreamFinished: root._tempPath = text.trim() }
    }
}
