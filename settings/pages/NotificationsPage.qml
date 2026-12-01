import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components
import ".."

Page {
    title: "Notifications"
    readonly property var apps: {
        var seen = {}, out = []
        for (var i = 0; i < NotifService.appGroupsModel.count; i++) {
            var n = NotifService.appGroupsModel.get(i).appName
            if (!seen[n]) { seen[n] = true; out.push(n) }
        }
        ;(Settings.notifications.muted || []).forEach(m => { if (!seen[m]) out.push(m) })
        return out
    }
    Section {
        ToggleRow {
            label: "Do Not Disturb"; icon: "dark_mode"; iconTint: "#5e5ce6"
            sublabel: "Critical notifications still come through"
            checked: Settings.notifications.dnd; onToggled: (c) => Settings.notifications.dnd = c
        }
        ChoiceRow {
            label: "Show notifications as"
            model: [{ label: "Island", value: "island" }, { label: "Banners", value: "banner" }, { label: "Both", value: "both" }]
            current: Settings.island.notifications
            onSelected: (v) => Settings.island.notifications = v
        }
        SliderRow {
            label: "Banner duration"
            from: 2000; to: 15000; stepSize: 500; suffix: " ms"
            value: Settings.notifications.timeoutMs
            onMoved: (v) => Settings.notifications.timeoutMs = Math.round(v)
        }
        ToggleRow {
            label: "Keep history after restart"
            checked: Settings.notifications.persist
            onToggled: (c) => Settings.notifications.persist = c
        }
        SettingRow {
            label: NotifService.historyModel.count + " notifications in history"
            last: true
            Button { text: "Clear All"; destructive: true; onClicked: NotifService.clearAll() }
        }
    }
    Section {
        title: "Applications"
        footer: "Muted apps still land in Notification Center, silently."
        visible: parent && apps.length > 0
        Repeater {
            model: apps
            delegate: ToggleRow {
                required property string modelData
                required property int index
                label: modelData
                sublabel: (Settings.notifications.muted || []).indexOf(modelData) >= 0 ? "Muted" : "Banners on"
                checked: (Settings.notifications.muted || []).indexOf(modelData) < 0
                last: index === apps.length - 1
                onToggled: (c) => {
                    var m = (Settings.notifications.muted || []).filter(x => x !== modelData)
                    if (!c) m.push(modelData)
                    Settings.notifications.muted = m
                }
            }
        }
    }
}
