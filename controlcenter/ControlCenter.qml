// ControlCenter.qml — macOS Big Sur Control Center. Modules are toggled from
// Settings.controlCenter.modules. Connectivity rows and Sound drill into
// detail pages (with a back chevron) inside the same popover.
// The main page is `bare` (like the Notification Center): no panel, each module
// is its own glass card (lerp / macOS 26), each listing its blur Region. The
// detail pages are one list, so they get the usual single panel.
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import qs.components

Item {
    id: root
    implicitWidth: Appearance.ccWidth
    implicitHeight: (page === "" ? main.implicitHeight : detail.implicitHeight) + 20
    property real radius: Appearance.radiusXl
    property string page: ""
    readonly property bool bare: page === ""
    // Read by PopoverHost for the window's blur. Visibility is tracked, so hidden modules drop out.
    readonly property var blurRegions: bare
        ? [connCard, focusTile, modeTile, nightTile, dispCard, sndCard, npCard, updTile, wallTile, setTile]
            .filter(c => c.visible).map(c => c.region)
        : []
    readonly property var mods: Settings.controlCenter.modules
    function has(m) { return mods.indexOf(m) >= 0 }

    // ── Main page ─────────────────────────────────────────────────────────
    ColumnLayout {
        id: main
        visible: root.page === ""
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 10
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            // Connectivity block
            Card {
                id: connCard
                glass: root.bare
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.fillHeight: true
                implicitHeight: conn.implicitHeight + 16
                visible: root.has("wifi") || root.has("bluetooth") || root.has("caffeine")
                ColumnLayout {
                    id: conn
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 8
                    ConnRow {
                        visible: root.has("wifi")
                        icon: NetworkService.wired ? "lan" : "wifi"
                        title: NetworkService.wired ? "Network" : "Wi-Fi"
                        subtitle: NetworkService.label
                        on: NetworkService.wifiEnabled || NetworkService.wired
                        onToggled: NetworkService.setWifiEnabled(!NetworkService.wifiEnabled)
                        onOpen: root.page = "wifi"
                    }
                    ConnRow {
                        visible: root.has("bluetooth") && BluetoothService.available
                        icon: "bluetooth"
                        title: "Bluetooth"
                        subtitle: !BluetoothService.enabled ? "Off" : BluetoothService.connected.length > 0
                                  ? BluetoothService.connected.map(d => d.name).join(", ") : "On"
                        on: BluetoothService.enabled
                        onToggled: BluetoothService.toggle()
                        onOpen: root.page = "bluetooth"
                    }
                    ConnRow {
                        visible: root.has("caffeine")
                        icon: "coffee"
                        title: "Caffeine"
                        subtitle: !CaffeineState.active ? "Off" : CaffeineState.durationMinutes > 0 ? CaffeineState.remainingLabel + " left" : "On"
                        on: CaffeineState.active
                        onToggled: CaffeineState.active ? CaffeineState.deactivate() : CaffeineState.activateIndefinite()
                        onOpen: root.page = "caffeine"
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: 8
                Tile {
                    id: focusTile
                    glass: root.bare
                    visible: root.has("focus")
                    Layout.fillWidth: true
                    icon: NotifService.dnd ? "dark_mode" : "do_not_disturb_on"
                    title: "Focus"
                    subtitle: NotifService.dnd ? "Do Not Disturb" : "Off"
                    on: NotifService.dnd
                    onToggled: NotifService.toggleDnd()
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Tile {
                        id: modeTile
                        glass: root.bare
                        Layout.fillWidth: true
                        compact: true
                        icon: Appearance.dark ? "dark_mode" : "light_mode"
                        title: Appearance.dark ? "Dark" : "Light"
                        on: Appearance.dark
                        onToggled: Settings.appearance.mode = Appearance.dark ? "light" : "dark"
                    }
                    Tile {
                        id: nightTile
                        glass: root.bare
                        visible: root.has("nightshift")
                        Layout.fillWidth: true
                        compact: true
                        icon: "nightlight"
                        title: "Night Shift"
                        on: NightShiftService.on
                        onToggled: NightShiftService.toggle()
                    }
                }
            }
        }

        Card {
            id: dispCard
            glass: root.bare
            visible: root.has("display") && BrightnessService.available
            Layout.fillWidth: true
            implicitHeight: disp.implicitHeight + 20
            ColumnLayout {
                id: disp
                anchors.fill: parent
                anchors.margins: 10
                spacing: 8
                Label { text: "Display"; font.weight: Font.DemiBold }
                Slider {
                    Layout.fillWidth: true
                    icon: "light_mode"
                    from: 0.01
                    value: BrightnessService.percent / 100
                    onMoved: (v) => BrightnessService.setPercent(v * 100)
                }
                RowLayout {
                    visible: root.has("keyboard") && KeyboardBrightnessService.available
                    Layout.fillWidth: true
                    Icon { name: "keyboard"; size: 16; color: Appearance.fg2 }
                    SegmentedControl {
                        Layout.fillWidth: true
                        model: {
                            var out = [{ label: "Off", value: 0 }]
                            for (var i = 1; i <= KeyboardBrightnessService.maximum; i++)
                                out.push({ label: i === KeyboardBrightnessService.maximum ? "Max" : String(i), value: i })
                            return out
                        }
                        current: KeyboardBrightnessService.current
                        onSelected: (v) => KeyboardBrightnessService.setLevel(v)
                    }
                }
            }
        }

        Card {
            id: sndCard
            glass: root.bare
            visible: root.has("sound")
            Layout.fillWidth: true
            implicitHeight: snd.implicitHeight + 20
            ColumnLayout {
                id: snd
                anchors.fill: parent
                anchors.margins: 10
                spacing: 8
                RowLayout {
                    Label { text: "Sound"; font.weight: Font.DemiBold; Layout.fillWidth: true }
                    IconButton {
                        icon: VolumeService.micMuted ? "mic_off" : "mic"
                        iconSize: 16
                        iconColor: VolumeService.micMuted ? Appearance.red : Appearance.fg
                        onClicked: VolumeService.toggleMicMute()
                    }
                    IconButton { icon: "chevron_right"; iconSize: 16; onClicked: root.page = "sound" }
                }
                Slider {
                    Layout.fillWidth: true
                    icon: VolumeService.icon()
                    value: VolumeService.volume / 100
                    onMoved: (v) => VolumeService.setVolumePercent(v * 100)
                    onIconClicked: VolumeService.toggleMute()
                }
            }
        }

        // NowPlaying draws its own (album-art) card; on the bare page it sits on glass.
        Card {
            id: npCard
            glass: root.bare
            visible: root.has("media") && MediaService.active
            Layout.fillWidth: true
            implicitHeight: np.implicitHeight
            radius: Appearance.radiusLg
            NowPlaying {
                id: np
                anchors.fill: parent
                compact: true
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Tile {
                id: updTile
                glass: root.bare
                visible: root.has("updates")
                Layout.fillWidth: true
                compact: true
                icon: "system_update_alt"
                title: UpdateService.totalCount > 0 ? UpdateService.totalCount + " updates" : "Up to date"
                on: UpdateService.totalCount > 0
                onToggled: ShellState.openPopover("updates", ShellState.popoverScreen, ShellState.anchorX)
            }
            Tile {
                id: wallTile
                glass: root.bare
                Layout.fillWidth: true
                compact: true
                icon: "wallpaper"
                title: "Wallpaper"
                onToggled: ShellState.openWallpicker(ShellState.popoverScreen)
            }
            Tile {
                id: setTile
                glass: root.bare
                Layout.fillWidth: true
                compact: true
                icon: "settings"
                title: "Settings"
                onToggled: ShellState.openSettings()
            }
        }
    }

    // ── Detail pages ──────────────────────────────────────────────────────
    ColumnLayout {
        id: detail
        visible: root.page !== ""
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 10
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            IconButton { icon: "chevron_left"; iconSize: 18; onClicked: root.page = "" }
            Label {
                text: ({ wifi: "Wi-Fi", bluetooth: "Bluetooth", sound: "Sound", caffeine: "Caffeine" })[root.page] || ""
                font.weight: Font.Bold
                font.pixelSize: Appearance.fsTitle
                Layout.fillWidth: true
            }
            Toggle {
                visible: root.page === "wifi" || root.page === "bluetooth"
                checked: root.page === "wifi" ? NetworkService.wifiEnabled : BluetoothService.enabled
                onToggled: (c) => root.page === "wifi" ? NetworkService.setWifiEnabled(c) : BluetoothService.setEnabled(c)
            }
        }
        Loader {
            Layout.fillWidth: true
            active: root.page === "wifi"
            visible: active
            sourceComponent: WifiList { maxHeight: 380 }
        }
        Loader {
            Layout.fillWidth: true
            active: root.page === "bluetooth"
            visible: active
            sourceComponent: BluetoothList { maxHeight: 380 }
        }
        ColumnLayout {
            visible: root.page === "sound"
            Layout.fillWidth: true
            Slider {
                Layout.fillWidth: true
                icon: VolumeService.icon()
                value: VolumeService.volume / 100
                onMoved: (v) => VolumeService.setVolumePercent(v * 100)
            }
            DeviceList { Layout.fillWidth: true; title: "Output"; nodes: VolumeService.sinks; currentNode: VolumeService.sink; onPicked: (n) => VolumeService.setDefaultSink(n) }
            Slider {
                Layout.fillWidth: true
                Layout.topMargin: 6
                icon: VolumeService.micMuted ? "mic_off" : "mic"
                value: VolumeService.micVolume / 100
                onMoved: (v) => VolumeService.setMicPercent(v * 100)
                onIconClicked: VolumeService.toggleMicMute()
            }
            DeviceList { Layout.fillWidth: true; title: "Input"; nodes: VolumeService.sources; currentNode: VolumeService.source; onPicked: (n) => VolumeService.setDefaultSource(n) }
        }
        MenuList {
            visible: root.page === "caffeine"
            Layout.fillWidth: true
            items: [
                { label: "Off", checked: !CaffeineState.active, action: () => CaffeineState.deactivate() },
                { label: "Indefinitely", checked: CaffeineState.active && CaffeineState.durationMinutes < 0, action: () => CaffeineState.activateIndefinite() },
                { label: "30 minutes", checked: CaffeineState.active && CaffeineState.durationMinutes === 30, action: () => CaffeineState.activateFor(30) },
                { label: "1 hour", checked: CaffeineState.active && CaffeineState.durationMinutes === 60, action: () => CaffeineState.activateFor(60) },
                { label: "2 hours", checked: CaffeineState.active && CaffeineState.durationMinutes === 120, action: () => CaffeineState.activateFor(120) }
            ]
        }
    }

    component ConnRow: RowLayout {
        id: cr
        property string icon
        property string title
        property string subtitle
        property bool on
        signal toggled
        signal open
        Layout.fillWidth: true
        spacing: 9
        Rectangle {
            implicitWidth: 30; implicitHeight: 30; radius: 15
            color: cr.on ? Appearance.accent : Appearance.control
            Behavior on color { ColorAnimation { duration: Appearance.durMed } }
            Icon { anchors.centerIn: parent; name: cr.icon; size: 17; fill: cr.on ? 1 : 0; color: cr.on ? Appearance.onAccent : Appearance.fg }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: cr.toggled() }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Label { text: cr.title; font.weight: Font.DemiBold; Layout.fillWidth: true }
            Label { text: cr.subtitle; secondary: true; font.pixelSize: Appearance.fsCaption; Layout.fillWidth: true }
            TapHandler { onTapped: cr.open() }
        }
    }
}
