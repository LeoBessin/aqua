import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import ".."

Page {
    title: "Control Center"
    subtitle: "Choose what appears in Control Center."
    Section {
        Repeater {
            model: [
                { k: "wifi", l: "Wi-Fi", i: "wifi", t: "#0a84ff" }, { k: "bluetooth", l: "Bluetooth", i: "bluetooth", t: "#0a84ff" },
                { k: "caffeine", l: "Caffeine", i: "coffee", t: "#ff9500" }, { k: "focus", l: "Focus", i: "dark_mode", t: "#5e5ce6" },
                { k: "nightshift", l: "Night Shift", i: "nightlight", t: "#ff9f0a" }, { k: "display", l: "Display", i: "light_mode", t: "#0a84ff" },
                { k: "keyboard", l: "Keyboard Brightness", i: "keyboard", t: "#636366" }, { k: "sound", l: "Sound", i: "volume_up", t: "#ff2d55" },
                { k: "media", l: "Now Playing", i: "music_note", t: "#ff2d55" }, { k: "updates", l: "Software Update", i: "system_update_alt", t: "#0a84ff" }
            ]
            delegate: ToggleRow {
                required property var modelData
                required property int index
                label: modelData.l; icon: modelData.i; iconTint: modelData.t
                last: index === 9
                checked: Settings.controlCenter.modules.indexOf(modelData.k) >= 0
                onToggled: (c) => {
                    var m = Settings.controlCenter.modules.filter(x => x !== modelData.k)
                    if (c) m.push(modelData.k)
                    Settings.controlCenter.modules = m
                }
            }
        }
    }
}
