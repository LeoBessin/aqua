// LockScreenPage.qml — which widgets the lock screen shows, in what order, and
// how much a notification may reveal there.
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components
import ".."

Page {
    id: page
    title: "Lock Screen"
    subtitle: "Widgets under the clock while the screen is locked. They disappear when you start typing your password."

    readonly property var catalog: [
        { id: "weather", name: "Weather", size: "Medium", icon: "partly_cloudy_day", tint: "#32ade6" },
        { id: "calendar", name: "Calendar", size: "Small", icon: "calendar_month", tint: "#ff3b30" },
        { id: "batteries", name: "Batteries", size: "Small", icon: "battery_full", tint: "#30d158" },
        { id: "notifications", name: "Notifications", size: "Medium", icon: "notifications", tint: "#ff9500" }
    ]
    readonly property var enabled: Settings.lock.widgets || []
    // Enabled widgets in their lock-screen order, then the disabled ones.
    readonly property var ordered: enabled.map(id => catalog.find(c => c.id === id)).filter(c => c)
                                   .concat(catalog.filter(c => enabled.indexOf(c.id) < 0))
    function setOn(id, on) {
        var w = enabled.filter(x => x !== id)
        if (on) w.push(id)
        Settings.lock.widgets = w
    }
    function move(id, d) {
        var w = enabled.slice(), i = w.indexOf(id), j = i + d
        if (i < 0 || j < 0 || j >= w.length) return
        w.splice(j, 0, w.splice(i, 1)[0])
        Settings.lock.widgets = w
    }

    Section {
        ToggleRow {
            label: "Show widgets"
            checked: Settings.lock.showWidgets
            onToggled: (c) => Settings.lock.showWidgets = c
        }
        SettingRow {
            label: "Preview"
            sublabel: "Shows the lock screen for a few seconds without locking"
            last: true
            Button {
                text: "Preview"
                icon: "visibility"
                onClicked: Quickshell.execDetached(["env", "QS_PREVIEW_ONCE=1", "qs", "-p", Quickshell.shellDir + "/lock-preview.qml"])
            }
        }
    }

    Section {
        title: "Widgets"
        footer: "Widgets fill rows under the clock in this order; a row holds a medium widget and two small ones."
        visible: Settings.lock.showWidgets
        Repeater {
            model: page.ordered
            delegate: SettingRow {
                required property var modelData
                required property int index
                readonly property bool on: page.enabled.indexOf(modelData.id) >= 0
                readonly property int pos: page.enabled.indexOf(modelData.id)
                label: modelData.name
                sublabel: modelData.size
                icon: modelData.icon
                iconTint: modelData.tint
                last: index === page.ordered.length - 1
                RowLayout {
                    spacing: 2
                    IconButton {
                        visible: on
                        enabled: pos > 0
                        opacity: enabled ? 1 : 0.3
                        icon: "arrow_upward"; iconSize: 15
                        onClicked: page.move(modelData.id, -1)
                    }
                    IconButton {
                        visible: on
                        enabled: pos < page.enabled.length - 1
                        opacity: enabled ? 1 : 0.3
                        icon: "arrow_downward"; iconSize: 15
                        onClicked: page.move(modelData.id, 1)
                    }
                    Toggle { checked: on; onToggled: (c) => page.setOn(modelData.id, c) }
                }
            }
        }
    }

    Section {
        title: "Notifications"
        visible: Settings.lock.showWidgets && page.enabled.indexOf("notifications") >= 0
        footer: "Only notifications you haven't read are listed. Anyone at your screen can see what this allows."
        ChoiceRow {
            label: "Show on the lock screen"
            model: [{ label: "App and count", value: "count" }, { label: "Titles", value: "titles" }, { label: "Full content", value: "full" }]
            current: Settings.lock.notificationPrivacy
            onSelected: (v) => Settings.lock.notificationPrivacy = v
            last: true
        }
    }
}
