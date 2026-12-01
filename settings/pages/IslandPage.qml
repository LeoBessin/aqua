import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import qs.components
import qs.island
import ".."

Page {
    title: "Dynamic Island"
    subtitle: "Live activities, volume and brightness, and notifications grow out of the top of the screen."

    Section {
        ToggleRow { label: "Dynamic Island"; checked: Settings.island.enabled; onToggled: (c) => Settings.island.enabled = c }
        ChoiceRow {
            label: "Style"
            model: [{ label: "Notch", value: "notch" }, { label: "Floating pill", value: "floating" }]
            current: Settings.island.style
            onSelected: (v) => Settings.island.style = v
        }
        ToggleRow {
            label: "Tint with theme colour"
            sublabel: "Off keeps it pure black, like the real thing"
            checked: Settings.island.tinted
            onToggled: (c) => Settings.island.tinted = c
        }
        ChoiceRow {
            label: "Show on"
            model: [{ label: "All displays", value: "all" }, { label: "Focused", value: "focused" }, { label: "Primary", value: "primary" }]
            current: Settings.island.screens
            onSelected: (v) => Settings.island.screens = v
        }
        SliderRow {
            label: "Event duration"
            from: 1000; to: 6000; stepSize: 100; suffix: " ms"
            value: Settings.island.transientMs
            onMoved: (v) => Settings.island.transientMs = Math.round(v)
            last: true
        }
    }

    Section {
        title: "Activities"
        footer: "Shelf: drop files, text or links on the island to keep them. Images dragged from a web page are downloaded to ~/Downloads/Shelf."
        Repeater {
            model: [
                { k: "media", l: "Now Playing", i: "music_note", t: "#ff2d55" },
                { k: "shelf", l: "Shelf (drop files on the island)", i: "inventory_2", t: "#5e5ce6" },
                { k: "osd", l: "Volume, brightness & Caps Lock", i: "volume_up", t: "#636366" },
                { k: "charging", l: "Charging & low battery", i: "bolt", t: "#30d158" },
                { k: "caffeine", l: "Caffeine", i: "coffee", t: "#ff9500" },
                { k: "ai", l: "Lumen replies", i: "auto_awesome", t: "#bf5af2" },
                { k: "updates", l: "Software updates", i: "sync", t: "#0a84ff" },
                { k: "totp", l: "Authenticator unlocked", i: "lock_open", t: "#ffcc00" },
                { k: "network", l: "Wi-Fi changes", i: "wifi", t: "#0a84ff" },
                { k: "bluetooth", l: "Bluetooth devices", i: "bluetooth", t: "#0a84ff" },
                { k: "dnd", l: "Do Not Disturb", i: "dark_mode", t: "#5e5ce6" },
                { k: "theme", l: "Theme changes", i: "palette", t: "#ff9500" }
            ]
            delegate: ToggleRow {
                required property var modelData
                required property int index
                label: modelData.l
                icon: modelData.i
                iconTint: modelData.t
                last: index === 11
                checked: (Settings.island.activities || {})[modelData.k] !== false
                onToggled: (c) => {
                    var a = Object.assign({}, Settings.island.activities || {})
                    a[modelData.k] = c
                    Settings.island.activities = a
                }
            }
        }
    }

    Section {
        title: "Try it"
        SettingRow {
            label: "Preview"
            last: true
            RowLayout {
                spacing: 6
                Button { text: "Notification"; onClicked: Quickshell.execDetached(["notify-send", "-a", "Aqua", "Hello from the island", "This is what a notification looks like."]) }
                Button { text: "Volume"; onClicked: IslandState.show({ kind: "volume", icon: VolumeService.icon(), title: "Volume", progress: VolumeService.volume / 100 }) }
                Button { text: "Event"; onClicked: IslandState.show({ kind: "test", icon: "auto_awesome", color: Appearance.accent, title: "Looking good", subtitle: "Dynamic Island", progress: -1 }) }
            }
        }
    }
}
