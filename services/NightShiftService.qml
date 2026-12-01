pragma Singleton
// NightShiftService.qml — warm screen via gammastep (wlr-gamma-control, which
// niri implements). Manual: a fixed temperature while on. Auto: gammastep's own
// sunrise/sunset schedule for the weather location.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Singleton {
    id: root

    readonly property bool on: Settings.display.nightShift
    function toggle() { Settings.display.nightShift = !Settings.display.nightShift }

    readonly property var _cmd: {
        var t = String(Settings.display.nightShiftTemp)
        if (Settings.display.nightShiftAuto && typeof Settings.weather.latitude === "number"
                && typeof Settings.weather.longitude === "number")
            return ["gammastep", "-l", Settings.weather.latitude + ":" + Settings.weather.longitude,
                    "-t", "6500:" + t, "-m", "wayland"]
        if (Settings.display.nightShiftAuto)
            return ["gammastep", "-l", WeatherService.latitude + ":" + WeatherService.longitude,
                    "-t", "6500:" + t, "-m", "wayland"]
        return ["gammastep", "-O", t, "-m", "wayland"]
    }

    Process {
        id: proc
        running: root.on
        command: root._cmd
        onCommandChanged: if (running) { running = false; running = root.on }
    }
}
