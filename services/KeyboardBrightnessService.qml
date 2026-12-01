pragma Singleton
// KeyboardBrightnessService.qml — keyboard backlight (0…max levels), polled from
// sysfs for the same reason as BrightnessService. Device name from Settings.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Singleton {
    id: root

    readonly property string device: Settings.display.kbdBacklightDevice
    readonly property string _base: "/sys/class/leds/" + device
    property int current: 0
    property int maximum: 3
    property bool available: false

    signal adjusted

    function setLevel(level) {
        level = Math.max(0, Math.min(maximum, level))
        current = level
        Quickshell.execDetached(["brightnessctl", "-q", "-d", device, "set", String(level)])
        adjusted()      // set optimistically, so the poll won't report it
    }
    function cycle() { setLevel(current >= maximum ? 0 : current + 1) }

    FileView {
        path: root._base + "/max_brightness"
        printErrors: false
        onLoaded: { root.maximum = parseInt(text()) || 3; root.available = true }
    }
    FileView {
        id: cur
        path: root._base + "/brightness"
        printErrors: false
        property bool first: true
        onLoaded: {
            var v = parseInt(text())
            if (isNaN(v) || v === root.current) { first = false; return }
            root.current = v
            if (!first) root.adjusted()
            first = false
        }
    }
    Timer {
        interval: 600
        running: root.available
        repeat: true
        onTriggered: cur.reload()
    }
}
