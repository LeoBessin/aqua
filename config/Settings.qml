pragma Singleton
// Settings.qml — every user-facing option, persisted to settings.json.
//
// The FileView watches the file, so hand edits apply live, and every property
// write from QML is saved straight back (atomically). The Settings app is the
// only intended writer; services and UI only read.
//
// `var` properties (arrays/objects) do not notify on in-place mutation: always
// assign a fresh copy, e.g. `Settings.bar.right = Settings.bar.right.concat([id])`.
// Use `Settings.setOption(widgetId, key, value)` for per-widget options.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string path: Quickshell.shellDir + "/settings.json"
    readonly property bool loaded: _loaded
    property bool _loaded: false

    property alias appearance:    adapter.appearance
    property alias wallpaper:     adapter.wallpaper
    property alias bar:           adapter.bar
    property alias island:        adapter.island
    property alias dock:          adapter.dock
    property alias controlCenter: adapter.controlCenter
    property alias notifications: adapter.notifications
    property alias weather:       adapter.weather
    property alias power:         adapter.power
    property alias display:       adapter.display
    property alias tools:         adapter.tools
    property alias security:      adapter.security
    property alias lock:          adapter.lock

    // Per-widget bar options: Settings.bar.options[id][key], with a fallback.
    function option(widgetId, key, fallback) {
        var o = adapter.bar.options || {}
        if (o[widgetId] !== undefined && o[widgetId][key] !== undefined)
            return o[widgetId][key]
        return fallback
    }
    function setOption(widgetId, key, value) {
        var o = JSON.parse(JSON.stringify(adapter.bar.options || {}))
        if (!o[widgetId]) o[widgetId] = {}
        o[widgetId][key] = value
        adapter.bar.options = o
    }

    FileView {
        id: file
        path: root.path
        watchChanges: true
        atomicWrites: true
        printErrors: false
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoaded: root._loaded = true
        // First run: no file yet → write the defaults out so it can be edited.
        onLoadFailed: (err) => {
            if (err === FileViewError.FileNotFound) writeAdapter()
            root._loaded = true
        }

        JsonAdapter {
            id: adapter

            property JsonObject appearance: JsonObject {
                property string mode: "dark"              // dark | light | auto (sunrise/sunset)
                property string themeSource: "wallpaper"  // wallpaper | preset
                property string preset: "graphite"        // see ThemeEngine.presets
                property string schemeType: "scheme-tonal-spot"
                property real   transparency: 0.70        // glass alpha (0.4 – 0.95)
                property real   tint: 0.35                // how much surfaces take the scheme's hue
                property string glassStyle: "liquid"      // liquid (lens shader) | frost (flat fill)
                property real   glassRefraction: 1.0      // liquid: how strongly edges bend the backdrop (0 – 2)
                property real   glassDispersion: 0.25     // liquid: colour split at the edge (0 – 0.5)
                property real   glassBrightness: 0.5      // glass colour: 0 = near-black/off-white base, 1 = grey (dark) / white (light)
                property real   radiusScale: 1.0
                property string fontFamily: "SF Pro Display"
                property bool   applyKitty: true
                property bool   applyGtk: true
                property bool   applyQt: true
                property bool   applyNiri: true
                property int    borderWidth: 1            // niri window border, px (0 = off)
                property int    windowGap: 6              // between windows, px
                property int    edgeGap: 6                // windows to the screen edge, px
                property string cursorTheme: "default"    // icon theme dir with cursors/ ("default" = system)
                property int    cursorSize: 24            // px
            }

            property JsonObject wallpaper: JsonObject {
                property string directory: ""             // "" = ~/.local/share/wallpapers
                property string transition: "grow"        // awww transition type
                property real   transitionDuration: 1.2
                property int    rotateMinutes: 0          // 0 = off
                property bool   rotateShuffle: true
            }

            property JsonObject bar: JsonObject {
                property int    height: 32
                property string style: "transparent"      // transparent | flush | floating
                property real   opacity: 1.0              // multiplier on appearance.transparency
                property bool   allScreens: true
                property bool   autoHide: false
                property bool   showBorder: false
                property bool   shade: true                // gradient behind a transparent bar
                property var left:   ["logo", "app-name", "workspaces"]
                property var center: ["island"]
                property var right:  ["ai", "totp", "docker", "sysstats", "updates", "weather",
                                      "caffeine", "tray", "battery", "network", "bluetooth",
                                      "volume", "mic", "control-center", "clock"]
                property var options: ({})
            }

            property JsonObject island: JsonObject {
                property bool   enabled: true
                property string style: "notch"            // notch | floating
                property bool   tinted: false             // false = pure black, Apple style
                property string screens: "all"            // all | focused | primary
                property string notifications: "island"   // island | banner | both
                property int    transientMs: 2600
                property var activities: ({ media: true, caffeine: true, charging: true, ai: true,
                                            totp: true, updates: true, osd: true, network: true,
                                            bluetooth: true, dnd: true, theme: true })
            }

            property JsonObject dock: JsonObject {
                property bool   enabled: true
                property bool   autoHide: true
                property int    iconSize: 48
                property real   magnification: 1.55       // 1.0 = off
                property bool   showRunning: true
                property bool   showLaunchpad: true
                property var    pinned: ["org.gnome.Nautilus", "brave-browser", "kitty", "com.microsoft.VSCode", "md.obsidian.Obsidian", "com.anthropic.Claude", "discord", "slack"]
            }

            property JsonObject controlCenter: JsonObject {
                property var modules: ["wifi", "bluetooth", "focus", "caffeine", "nightshift",
                                       "display", "keyboard", "sound", "media", "updates"]
            }

            property JsonObject notifications: JsonObject {
                property bool dnd: false
                property int  timeoutMs: 5000
                property bool persist: true
                property var  muted: []                   // app names never shown as banners
            }

            property JsonObject weather: JsonObject {
                property var    latitude: null            // set both to skip auto-location
                property var    longitude: null
                property string locationName: ""
                property string units: "metric"           // metric | imperial
            }

            property JsonObject power: JsonObject {
                property var lockCommand: ["loginctl", "lock-session"]
                property int caffeineDefaultMinutes: -1   // bar click: -1 = indefinite
            }

            property JsonObject display: JsonObject {
                property bool nightShift: false
                property int  nightShiftTemp: 4000
                property bool nightShiftAuto: false       // follow sunset/sunrise
                property string kbdBacklightDevice: "asus::kbd_backlight"
            }

            property JsonObject tools: JsonObject {
                property string lemonadeUrl: "http://localhost:13305"
                property string aiSystemPrompt: "You are a concise assistant. Answer directly and briefly — one to three sentences unless detail is required. Use fenced code blocks (```) for all code, commands, and file paths. Skip preamble, affirmations, and restatements of the question."
                property string portainerUrl: "http://localhost:9001"
                property string terminal: "kitty"
                property string launcherStartDir: ""      // "" = $HOME
            }

            property JsonObject lock: JsonObject {
                property bool showWidgets: true
                // Order on the lock screen; ids from lock/LockWidgets.qml.
                property var  widgets: ["weather", "calendar", "batteries", "notifications"]
                property string notificationPrivacy: "count"   // count | titles | full
            }

            property JsonObject security: JsonObject {
                property int totpAutoLockMinutes: 5       // 0 = never
                property int clipboardClearSeconds: 30    // 0 = never
            }
        }
    }
}
