import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import qs.components
import ".."

Page {
    title: "Displays"
    Section {
        SliderRow {
            visible: BrightnessService.available
            label: "Brightness"; icon: "light_mode"; iconTint: "#0a84ff"
            from: 1; to: 100; suffix: "%"
            value: BrightnessService.percent
            onMoved: (v) => BrightnessService.setPercent(v)
        }
        SettingRow {
            visible: KeyboardBrightnessService.available
            label: "Keyboard backlight"; icon: "keyboard"; iconTint: "#636366"
            last: true
            SegmentedControl {
                model: {
                    var out = [{ label: "Off", value: 0 }]
                    for (var i = 1; i <= KeyboardBrightnessService.maximum; i++) out.push({ label: String(i), value: i })
                    return out
                }
                current: KeyboardBrightnessService.current
                onSelected: (v) => KeyboardBrightnessService.setLevel(v)
            }
        }
    }
    Section {
        title: "Night Shift"
        footer: "Warms the screen with gammastep. On a schedule it follows sunset and sunrise at your weather location."
        ToggleRow { label: "Night Shift"; icon: "nightlight"; iconTint: "#ff9f0a"; checked: Settings.display.nightShift; onToggled: (c) => Settings.display.nightShift = c }
        ToggleRow { label: "Sunset to sunrise"; checked: Settings.display.nightShiftAuto; onToggled: (c) => Settings.display.nightShiftAuto = c }
        SliderRow {
            label: "Colour temperature"
            from: 2500; to: 6000; stepSize: 100; suffix: " K"
            value: Settings.display.nightShiftTemp
            onMoved: (v) => Settings.display.nightShiftTemp = Math.round(v)
            last: true
        }
    }
    Section {
        title: "Advanced"
        FieldRow {
            label: "Keyboard backlight device"
            value: Settings.display.kbdBacklightDevice
            onCommitted: (v) => Settings.display.kbdBacklightDevice = v
        }
        SettingRow {
            label: "Arrange displays"
            last: true
            Button { text: "nwg-displays…"; onClicked: Quickshell.execDetached(["nwg-displays"]) }
        }
    }
}
