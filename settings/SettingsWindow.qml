// SettingsWindow.qml — "System Settings": searchable sidebar + one page at a time.
// A real xdg toplevel (floated by the niri window rule matching its title).
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import qs.components

FloatingWindow {
    id: win
    title: "System Settings"
    visible: ShellState.settingsOpen
    implicitWidth: 980
    implicitHeight: 660
    // Translucent: the window itself is clear, the sidebar and this content pane
    // each paint their own glass (stacked, the sidebar would turn opaque).
    // niri blurs behind the window (contrib/niri/aqua.kdl).
    color: "transparent"
    surfaceFormat.opaque: false
    onVisibleChanged: if (!visible) ShellState.settingsOpen = false

    readonly property var pages: [
        { group: "", items: [
            { id: "appearance", name: "Appearance", icon: "palette", tint: "#636366", keys: "theme dark light accent color transparency font radius" },
            { id: "wallpaper", name: "Wallpaper", icon: "wallpaper", tint: "#32ade6", keys: "background image rotate transition" },
            { id: "menubar", name: "Menu Bar", icon: "toolbar", tint: "#5e5ce6", keys: "bar widgets layout top" },
            { id: "island", name: "Dynamic Island", icon: "top_panel_open", tint: "#1c1c1e", keys: "notch activities osd" },
            { id: "dock", name: "Dock", icon: "dock_to_bottom", tint: "#5e5ce6", keys: "apps pinned magnification" },
            { id: "controlcenter", name: "Control Center", icon: "toggle_on", tint: "#8e8e93", keys: "modules tiles" },
            { id: "notifications", name: "Notifications", icon: "notifications", tint: "#ff3b30", keys: "dnd focus banners" },
            { id: "lockscreen", name: "Lock Screen", icon: "lock", tint: "#1c1c1e", keys: "widgets privacy lock" }
        ]},
        { group: "Hardware", items: [
            { id: "network", name: "Wi-Fi", icon: "wifi", tint: "#0a84ff", keys: "network ethernet internet" },
            { id: "bluetooth", name: "Bluetooth", icon: "bluetooth", tint: "#0a84ff", keys: "devices pair" },
            { id: "sound", name: "Sound", icon: "volume_up", tint: "#ff2d55", keys: "audio output input microphone" },
            { id: "displays", name: "Displays", icon: "light_mode", tint: "#0a84ff", keys: "brightness night shift keyboard backlight" },
            { id: "power", name: "Battery", icon: "battery_full", tint: "#30d158", keys: "power caffeine lock sleep" }
        ]},
        { group: "Services", items: [
            { id: "weather", name: "Weather", icon: "partly_cloudy_day", tint: "#64d2ff", keys: "location units" },
            { id: "tools", name: "Lumen & Tools", icon: "auto_awesome", tint: "#bf5af2", keys: "lemonade prompt portainer terminal" },
            { id: "security", name: "Privacy & Security", icon: "shield_lock", tint: "#0a84ff", keys: "totp authenticator clipboard" },
            { id: "about", name: "About", icon: "info", tint: "#8e8e93", keys: "system version reload" }
        ]}
    ]
    property string query: ""
    function matches(p) {
        var q = query.toLowerCase()
        return !q || p.name.toLowerCase().indexOf(q) >= 0 || p.keys.indexOf(q) >= 0
    }

    Rectangle {
        x: sidebarPane.width
        width: win.width - x
        height: win.height
        color: Appearance.windowGlass
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // ── Sidebar ───────────────────────────────────────────────────────
        Rectangle {
            id: sidebarPane
            Layout.fillHeight: true
            Layout.preferredWidth: 236
            color: Appearance.sidebar
            Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Appearance.separator }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                anchors.topMargin: 16
                spacing: 8

                TextField {
                    Layout.fillWidth: true
                    icon: "search"
                    placeholder: "Search"
                    onTextChanged: win.query = text
                }
                // Account header, like macOS.
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    Layout.bottomMargin: 4
                    spacing: 10
                    Rectangle {
                        implicitWidth: 40; implicitHeight: 40; radius: 20
                        gradient: Gradient {
                            GradientStop { position: 0; color: Qt.lighter(Appearance.accent, 1.2) }
                            GradientStop { position: 1; color: Appearance.accent }
                        }
                        Label {
                            anchors.centerIn: parent
                            text: ((Demo.enabled ? Demo.username : Quickshell.env("USER")) || "?").charAt(0).toUpperCase()
                            color: Appearance.onAccent
                            font.pixelSize: 18
                            font.weight: Font.DemiBold
                        }
                    }
                    ColumnLayout {
                        spacing: 0
                        Label { text: (Demo.enabled ? Demo.username : Quickshell.env("USER")) || "User"; font.weight: Font.DemiBold }
                        Label { text: "aqua · niri"; secondary: true; font.pixelSize: Appearance.fsSmall }
                    }
                }

                ScrollArea {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    ColumnLayout {
                        width: parent.width
                        spacing: 1
                        Repeater {
                            model: win.pages
                            delegate: ColumnLayout {
                                id: grp
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 1
                                Item { visible: grp.modelData.group !== ""; implicitHeight: 10 }
                                Repeater {
                                    model: grp.modelData.items.filter(p => win.matches(p))
                                    delegate: Rectangle {
                                        id: navItem
                                        required property var modelData
                                        readonly property bool current: ShellState.settingsPage === modelData.id
                                        Layout.fillWidth: true
                                        implicitHeight: 30
                                        radius: Appearance.radiusSm
                                        color: current ? Appearance.accent : navMa.containsMouse ? Appearance.hover : "transparent"
                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 6
                                            spacing: 9
                                            Rectangle {
                                                implicitWidth: 21; implicitHeight: 21; radius: 6
                                                color: navItem.modelData.tint
                                                Icon { anchors.centerIn: parent; name: navItem.modelData.icon; size: 14; fill: 1; color: "#ffffff" }
                                            }
                                            Label {
                                                text: navItem.modelData.name
                                                color: navItem.current ? Appearance.onAccent : Appearance.fg
                                                Layout.fillWidth: true
                                            }
                                        }
                                        MouseArea {
                                            id: navMa
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            onClicked: ShellState.settingsPage = navItem.modelData.id
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // ── Page ──────────────────────────────────────────────────────────
        Loader {
            Layout.fillWidth: true
            Layout.fillHeight: true
            source: Qt.resolvedUrl("pages/" + {
                appearance: "AppearancePage.qml", wallpaper: "WallpaperPage.qml", menubar: "MenuBarPage.qml",
                island: "IslandPage.qml", dock: "DockPage.qml", controlcenter: "ControlCenterPage.qml",
                notifications: "NotificationsPage.qml", lockscreen: "LockScreenPage.qml", network: "NetworkPage.qml", bluetooth: "BluetoothPage.qml",
                sound: "SoundPage.qml", displays: "DisplaysPage.qml", power: "PowerPage.qml", weather: "WeatherPage.qml",
                tools: "ToolsPage.qml", security: "SecurityPage.qml", about: "AboutPage.qml"
            }[ShellState.settingsPage] || "AppearancePage.qml")
        }
    }
}
