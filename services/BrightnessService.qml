pragma Singleton
// BrightnessService.qml — screen backlight.
//
// Read straight from sysfs and re-read every `pollMs`: sysfs sends no inotify
// events, and the hardware keys change brightness behind the shell's back
// (niri binds brightnessctl directly). The old service read once at startup
// and so drifted from reality after the first key press.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property string device: ""                 // e.g. "amdgpu_bl1", found at startup
    property int current: 0
    property int maximum: 1
    readonly property real percent: maximum > 0 ? current / maximum * 100 : 0
    readonly property bool available: device !== ""
    property int pollMs: 400

    signal adjusted

    function setPercent(pct) {
        pct = Math.max(1, Math.min(100, Math.round(pct)))
        root.current = Math.round(pct / 100 * root.maximum)
        Quickshell.execDetached(["brightnessctl", "-q", "set", pct + "%"])
        // The value is set optimistically, so the sysfs poll will see no change:
        // announce it here so the Dynamic Island shows changes made from the shell.
        root.adjusted()
    }
    function step(delta) { setPercent(percent + delta) }

    Process {
        running: true
        command: ["sh", "-c", "ls /sys/class/backlight | head -n1"]
        stdout: StdioCollector { onStreamFinished: root.device = text.trim() }
    }

    FileView {
        id: maxFile
        path: root.available ? "/sys/class/backlight/" + root.device + "/max_brightness" : ""
        blockLoading: true
        onLoaded: root.maximum = parseInt(text()) || 1
    }
    FileView {
        id: curFile
        // `brightness` (the requested level), not `actual_brightness`: amdgpu maps
        // the latter through the panel curve, so 100% read back as ~97%.
        path: root.available ? "/sys/class/backlight/" + root.device + "/brightness" : ""
        blockLoading: true
        onLoaded: {
            var v = parseInt(text())
            var force = root._forceOsd
            root._forceOsd = false
            if (isNaN(v)) return
            if (v === root.current) { if (force) root.adjusted(); return }
            var first = root._first
            root._first = false
            root.current = v
            if (!first || force) root.adjusted()
        }
    }
    property bool _first: true
    property bool _forceOsd: false
    // Called by the brightness keys (IPC `osd brightness`) after they adjust:
    // re-read now and show the OSD even if nothing changed (already at a limit).
    function showOsd() { _forceOsd = true; curFile.reload() }
    Timer {
        interval: root.pollMs
        running: root.available
        repeat: true
        onTriggered: curFile.reload()
    }
}
