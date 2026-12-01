pragma Singleton
// CapsLockService.qml — Caps Lock state from the keyboard LED in sysfs (there is
// no Wayland protocol for it outside a focused surface). Any input*::capslock
// LED that is lit counts.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property bool on: false
    property var _paths: []
    signal toggled

    Process {
        running: true
        command: ["sh", "-c", "ls -d /sys/class/leds/*::capslock 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: root._paths = text.trim().split("\n").filter(p => p) }
    }
    Process {
        id: probe
        command: ["sh", "-c", "cat \"$@\" 2>/dev/null", "sh"].concat(root._paths.map(p => p + "/brightness"))
        stdout: StdioCollector {
            onStreamFinished: {
                var lit = text.split("\n").some(l => parseInt(l) > 0)
                if (lit !== root.on) { root.on = lit; root.toggled() }
            }
        }
    }
    Timer {
        interval: 350
        running: root._paths.length > 0
        repeat: true
        onTriggered: if (!probe.running) probe.running = true
    }
}
