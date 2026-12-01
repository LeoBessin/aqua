pragma Singleton
// WidgetRegistry.qml — every widget the menu bar can show.
//
//   id       key used in Settings.bar.left/center/right
//   file     component under bar/widgets/
//   options  editable per-widget options, shown in Settings → Menu Bar:
//            { key, label, type: "bool" | "choice", default, choices? }
import QtQuick
import Quickshell

Singleton {
    readonly property var widgets: [
        { id: "logo",           name: "System Menu",      icon: "deployed_code",   file: "Logo.qml",
          desc: "About, Settings, Wallpaper, Lock and power actions",
          options: [{ key: "glyph", label: "Symbol", type: "choice", default: "arch",
                      choices: [{ value: "arch", label: "Arch" }, { value: "apple", label: "Apple" }, { value: "dots", label: "Dots" }] }] },
        { id: "app-name",       name: "Active App",       icon: "web_asset",       file: "AppName.qml",
          desc: "Bold name of the focused application" },
        { id: "active-title",   name: "Window Title",     icon: "title",           file: "ActiveTitle.qml",
          desc: "Title of the focused window" },
        { id: "workspaces",     name: "Workspaces",       icon: "space_dashboard", file: "Workspaces.qml",
          desc: "Workspaces on this monitor; scroll to switch",
          options: [{ key: "style", label: "Style", type: "choice", default: "dots",
                      choices: [{ value: "dots", label: "Dots" }, { value: "numbers", label: "Numbers" }, { value: "icons", label: "App icons" }] }] },
        { id: "island",         name: "Dynamic Island",   icon: "fiber_manual_record", file: "IslandSpacer.qml",
          desc: "Reserves room for the Dynamic Island" },
        { id: "media",          name: "Now Playing",      icon: "music_note",      file: "Media.qml",
          desc: "Current track; click for controls" },
        { id: "spotlight",      name: "Spotlight",        icon: "search",          file: "Spotlight.qml",
          desc: "Open the launcher" },
        { id: "ai",             name: "Lumen",            icon: "auto_awesome",    file: "Ai.qml",
          desc: "Local AI chat, Translate and Define; right-click for shortcuts" },
        { id: "totp",           name: "Authenticator",    icon: "key",             file: "Totp.qml",
          desc: "TOTP vault" },
        { id: "docker",         name: "Docker",           icon: "deployed_code",   file: "Docker.qml",
          desc: "Open Portainer" },
        { id: "sysstats",       name: "System Stats",     icon: "memory",          file: "SysStats.qml",
          desc: "CPU, memory and NPU",
          options: [{ key: "temp", label: "Show CPU temperature", type: "bool", default: false },
                    { key: "compact", label: "Compact (icon only)", type: "bool", default: false }] },
        { id: "updates",        name: "Updates",          icon: "system_update",   file: "Updates.qml",
          desc: "Pacman, AUR and Flatpak updates" },
        { id: "weather",        name: "Weather",          icon: "partly_cloudy_day", file: "Weather.qml",
          desc: "Current conditions; click for the forecast",
          options: [{ key: "label", label: "Show condition", type: "bool", default: false }] },
        { id: "caffeine",       name: "Caffeine",         icon: "coffee",          file: "Caffeine.qml",
          desc: "Keep the screen awake" },
        { id: "tray",           name: "System Tray",      icon: "apps",            file: "Tray.qml",
          desc: "Status icons from applications" },
        { id: "battery",        name: "Battery",          icon: "battery_full",    file: "Battery.qml",
          desc: "Battery level and devices",
          options: [{ key: "percent", label: "Show percentage", type: "bool", default: true }] },
        { id: "network",        name: "Wi-Fi",            icon: "wifi",            file: "Network.qml",
          desc: "Network status; click for networks",
          options: [{ key: "name", label: "Show network name", type: "bool", default: false }] },
        { id: "net-speed",      name: "Network Speed",    icon: "swap_vert",       file: "NetSpeed.qml",
          desc: "Upload and download throughput" },
        { id: "bluetooth",      name: "Bluetooth",        icon: "bluetooth",       file: "Bluetooth.qml",
          desc: "Bluetooth devices" },
        { id: "volume",         name: "Sound",            icon: "volume_up",       file: "Volume.qml",
          desc: "Volume; scroll to change, right-click for mixer",
          options: [{ key: "percent", label: "Show percentage", type: "bool", default: false }] },
        { id: "mic",            name: "Microphone",       icon: "mic",             file: "Mic.qml",
          desc: "Mute indicator for the default input",
          options: [{ key: "onlyMuted", label: "Only when muted", type: "bool", default: false }] },
        { id: "brightness",     name: "Display",          icon: "brightness_6",    file: "Brightness.qml",
          desc: "Screen brightness; scroll to change" },
        { id: "kbd-layout",     name: "Keyboard Layout",  icon: "keyboard",        file: "KbdLayout.qml",
          desc: "Current layout; click to switch" },
        { id: "notifications",  name: "Notifications",    icon: "notifications",   file: "Notifications.qml",
          desc: "Unread count; click for Notification Center" },
        { id: "control-center", name: "Control Center",   icon: "toggle_on",       file: "ControlCenter.qml",
          desc: "Quick settings" },
        { id: "clock",          name: "Clock",            icon: "schedule",        file: "Clock.qml",
          desc: "Date and time; click for Notification Center",
          options: [{ key: "date", label: "Show date", type: "bool", default: true },
                    { key: "seconds", label: "Show seconds", type: "bool", default: false },
                    { key: "h24", label: "24-hour time", type: "bool", default: true }] }
    ]

    function get(id) { return widgets.find(w => w.id === id) || null }
}
