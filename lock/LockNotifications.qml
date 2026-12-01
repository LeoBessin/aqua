// LockNotifications.qml — medium: what arrived while you were away, grouped by
// app. The lock screen runs in its own process (so a shell crash can never
// unlock the session), so it reads the history the shell saves to disk rather
// than opening a second notification server. Only unread items count.
//
// Privacy (Settings → Lock Screen): "count" shows app + count only; "titles"
// adds the latest title; "full" adds its text too.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.config
import qs.components
import qs.notifications
import qs.services

LockCard {
    id: root
    size: "medium"
    // Demo mode: Demo's notifications instead of the saved history.
    property var history: Demo.enabled ? Demo.notifications() : []
    readonly property string privacy: Settings.lock.notificationPrivacy

    // [{ app, icon, count, latest: { summary, body } }], most recent app first
    readonly property var groups: {
        var by = {}, order = []
        for (var i = 0; i < history.length; i++) {
            var n = history[i]
            if (n.read) continue
            if (!by[n.appName]) { by[n.appName] = { app: n.appName, icon: n.appIcon, count: 0, latest: n }; order.push(n.appName) }
            by[n.appName].count++
        }
        return order.map(a => by[a])
    }
    readonly property int total: groups.reduce((s, g) => s + g.count, 0)

    FileView {
        path: Demo.enabled ? "" : Quickshell.env("HOME") + "/.local/state/aqua/notifications.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { try { root.history = JSON.parse(text()).history || [] } catch (e) { root.history = [] } }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 8
        RowLayout {
            Layout.fillWidth: true
            Icon { name: "notifications"; fill: 1; size: 16; color: "#ffffff" }
            Label {
                text: root.total > 0 ? root.total + (root.total === 1 ? " Notification" : " Notifications") : "Notifications"
                color: "#ffffff"
                font.weight: Font.DemiBold
                Layout.fillWidth: true
            }
        }
        // Empty state
        ColumnLayout {
            visible: root.total === 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 4
            Item { Layout.fillHeight: true }
            Icon { Layout.alignment: Qt.AlignHCenter; name: "check_circle"; size: 28; color: "#88ffffff" }
            Label { Layout.alignment: Qt.AlignHCenter; text: "You're all caught up"; color: "#aaffffff"; font.pixelSize: Appearance.fsSmall }
            Item { Layout.fillHeight: true }
        }
        Repeater {
            model: root.groups.slice(0, 3)
            delegate: RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 10
                NotifIcon { size: 26; appIcon: modelData.icon || ""; appName: modelData.app || "" }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    RowLayout {
                        Label {
                            text: modelData.app
                            color: "#ffffff"
                            font.weight: Font.DemiBold
                            font.pixelSize: Appearance.fsSmall
                            Layout.fillWidth: true
                        }
                        Label {
                            text: modelData.count
                            color: "#ccffffff"
                            font.pixelSize: Appearance.fsSmall
                            font.features: { "tnum": 1 }
                        }
                    }
                    Label {
                        Layout.fillWidth: true
                        visible: root.privacy !== "count"
                        text: root.privacy === "full" && modelData.latest.body
                              ? modelData.latest.summary + " — " + modelData.latest.body.replace(/<[^>]+>/g, "")
                              : modelData.latest.summary
                        color: "#aaffffff"
                        font.pixelSize: Appearance.fsCaption
                    }
                }
            }
        }
        Label {
            visible: root.groups.length > 3
            text: "+ " + (root.groups.length - 3) + " more apps"
            color: "#88ffffff"
            font.pixelSize: Appearance.fsCaption
        }
        Item { Layout.fillHeight: true }
    }
}
