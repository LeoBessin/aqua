pragma Singleton
// Demo.qml: demo mode, for screenshots and recordings.
//
//   AQUA_DEMO=1 qs -c aqua
//
// Read once at startup. When it is on, the services that show personal data
// (notifications, media, weather, Wi-Fi, Bluetooth, batteries, updates, the
// Authenticator, Lumen, the Shelf, Spotlight's clipboard and files, window
// titles, the user name) take their data from here instead of the system, and
// none of them write their state files, so a demo session never touches the
// real notification history, chats, Shelf or vault. The data itself lives in
// demo/data.js. When it is off, nothing here is created or read.
import QtQuick
import Quickshell
import Quickshell.Networking
import Quickshell.Services.Mpris
import "../demo/data.js" as Data

Singleton {
    id: root

    readonly property bool enabled: (Quickshell.env("AQUA_DEMO") || "") === "1"

    readonly property string _art: Quickshell.shellDir + "/demo/art/"

    // ── Identity ──────────────────────────────────────────────────────────
    readonly property string username: Data.user.name
    readonly property string realName: Data.user.realName
    readonly property string hostname: Data.user.host
    readonly property string home:     Data.user.home
    readonly property var    about:    Data.about

    function windowTitle(appId) {
        return Data.windowTitles[appId] || AppsService.name(appId) || appId || ""
    }

    // ── Notifications ─────────────────────────────────────────────────────
    // Rows for NotifService, oldest last, in its history shape.
    function notifications() {
        var now = Date.now()
        return Data.notifications.map((n, i) => {
            var t = now - n.ago * 60000
            return { notifId: -1000 - i, timeMs: t, urgency: 1, appName: n.app, appIcon: n.icon, image: "",
                     summary: n.summary, body: n.body, timeStr: Qt.formatTime(new Date(t), "h:mm ap"),
                     actionsJson: "[]", hasDefault: false, read: !n.unread, dismissed: true }
        })
    }
    property int _pushIndex: 0
    function nextPush() {
        var n = Data.push[_pushIndex % Data.push.length]
        _pushIndex++
        return n
    }

    // ── Media ─────────────────────────────────────────────────────────────
    // Stands in for an MprisPlayer: the properties and calls MediaService and
    // NowPlaying use. Position advances on its own while playing.
    readonly property QtObject player: QtObject {
        property int index: 0
        readonly property var track: Data.tracks[index]
        readonly property string identity: Data.player.identity
        readonly property string trackTitle: track.title
        readonly property string trackArtist: track.artist
        readonly property string trackAlbum: track.album
        readonly property string trackArtUrl: "file://" + root._art + track.art
        readonly property bool lengthSupported: true
        readonly property real length: track.length
        readonly property bool positionSupported: true
        property real position: Data.player.startAt
        property bool isPlaying: true
        readonly property bool canTogglePlaying: true
        readonly property bool canGoNext: true
        readonly property bool canGoPrevious: true
        readonly property bool canSeek: true
        readonly property bool canRaise: false
        readonly property bool loopSupported: true
        property var loopState: MprisLoopState.None
        readonly property bool shuffleSupported: true
        property bool shuffle: false

        function togglePlaying() { isPlaying = !isPlaying }
        function next()     { index = (index + 1) % Data.tracks.length; position = 0 }
        function previous() {
            if (position > 3) position = 0
            else { index = (index + Data.tracks.length - 1) % Data.tracks.length; position = 0 }
        }
        function raise() {}
    }
    Timer {
        interval: 1000
        repeat: true
        running: root.enabled && root.player.isPlaying
        onTriggered: {
            var p = root.player
            if (p.position + 1 >= p.length) p.next()
            else p.position = p.position + 1
        }
    }

    // ── Weather ───────────────────────────────────────────────────────────
    readonly property var weather: Data.weather
    // An Open-Meteo response built around the current hour, in local time, so
    // WeatherService parses it exactly like a live one.
    function weatherPayload() {
        var w = Data.weather
        var now = new Date()
        var offset = -now.getTimezoneOffset() * 60
        function pad(n) { return (n < 10 ? "0" : "") + n }
        function day(d) { return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate()) }
        function stamp(d) { return day(d) + "T" + pad(d.getHours()) + ":00" }
        var hour = new Date(now.getFullYear(), now.getMonth(), now.getDate(), now.getHours())
        var hTime = [], hTemp = [], hCode = [], hDay = []
        for (var i = 0; i < w.hourly.length; i++) {
            var h = new Date(hour.getTime() + (i + 1) * 3600000)
            hTime.push(stamp(h)); hTemp.push(w.hourly[i].t); hCode.push(w.hourly[i].c)
            var hh = h.getHours()
            hDay.push(hh >= 8 && hh < 18 ? 1 : 0)
        }
        var dTime = [], dCode = [], dMax = [], dMin = [], rise = [], set = []
        for (var j = 0; j < w.daily.length; j++) {
            var d = new Date(now.getFullYear(), now.getMonth(), now.getDate() + j)
            dTime.push(day(d)); dCode.push(w.daily[j].c); dMax.push(w.daily[j].hi); dMin.push(w.daily[j].lo)
            rise.push(day(d) + "T" + w.sunrise); set.push(day(d) + "T" + w.sunset)
        }
        var nh = now.getHours()
        return {
            utc_offset_seconds: offset,
            current: { temperature_2m: w.temp, apparent_temperature: w.feels, weather_code: w.code,
                       is_day: nh >= 8 && nh < 18 ? 1 : 0, relative_humidity_2m: w.humidity, wind_speed_10m: w.wind },
            hourly: { time: hTime, temperature_2m: hTemp, weather_code: hCode, is_day: hDay },
            daily: { time: dTime, weather_code: dCode, temperature_2m_max: dMax, temperature_2m_min: dMin,
                     sunrise: rise, sunset: set }
        }
    }

    // ── Wi-Fi ─────────────────────────────────────────────────────────────
    // Inline components cannot see `root`, so each object gets an owner.
    component DemoNetwork: QtObject {
        id: net
        property var owner
        property string name
        property real signalStrength
        property bool connected
        property bool known
        property var security
        readonly property bool stateChanging: false
        signal connectionFailed(var reason)
        function connect() { owner._joinWifi(net) }
        function connectWithPsk(psk) { known = true; owner._joinWifi(net) }
        function disconnect() { connected = false }
    }
    Component { id: netComp; DemoNetwork {} }
    property bool wifiOn: true
    property var wifiNetworks: []
    function _joinWifi(net) {
        for (var i = 0; i < wifiNetworks.length; i++) wifiNetworks[i].connected = wifiNetworks[i] === net
    }

    // ── Bluetooth ─────────────────────────────────────────────────────────
    component DemoBtDevice: QtObject {
        property string name
        property string icon
        property string address
        property bool connected
        property bool paired
        readonly property bool bonded: paired
        property bool pairing: false
        property real battery: -1
        readonly property bool batteryAvailable: battery >= 0
        function connect() { connected = true }
        function disconnect() { connected = false }
        function pair() { paired = true; connected = true }
        function forget() { connected = false; paired = false }
    }
    Component { id: btComp; DemoBtDevice {} }
    readonly property QtObject btAdapter: QtObject {
        readonly property string name: Data.bluetooth.adapter
        property bool enabled: true
        property bool discovering: false
    }
    property var btDevices: []

    // ── Batteries (peripherals; the laptop's own pack stays real) ─────────
    readonly property var batteryDevices: btDevices.filter(d => d.connected && d.batteryAvailable)

    // ── Everything else, as plain data ────────────────────────────────────
    readonly property var updates: Data.updates
    readonly property var totp: Data.totp
    readonly property var lumen: Data.lumen
    function lumenChats() {
        var now = Date.now()
        return Data.lumen.chats.map(c => ({
            id: c.id, title: c.title, model: Data.lumen.model, updated: now - c.ago * 60000,
            messages: c.messages.map(m => ({ role: m.role, content: m.content, raw: m.content }))
        }))
    }
    function shelf() {
        return Data.shelf.map(s => ({
            kind: s.kind, path: s.art ? root._art + s.art : (s.path || ""), name: s.name,
            isDir: false, size: s.size !== undefined ? s.size : (s.text || "").length, text: s.text || ""
        }))
    }
    function clipboard() {
        return Data.clipboard.map((t, i) => ({ id: "demo" + i, preview: t, isImage: false, imgPath: "" }))
    }
    function files(dir) {
        var d = dir || home
        var out = d !== "/" ? [{ isDir: true, name: "..", path: d.substring(0, d.lastIndexOf("/")) || "/" }] : []
        return out.concat(Data.files.map(f => ({ isDir: f.dir, name: f.name, path: d + "/" + f.name })))
    }
    function wallpaperName(entry, i) {
        return entry.isDir ? "Collection " + (i + 1)
                           : "Wallpaper " + (i + 1) + entry.name.substring(entry.name.lastIndexOf("."))
    }

    Component.onCompleted: {
        if (!enabled) return
        wifiNetworks = Data.wifi.map(n => netComp.createObject(root, { owner: root,
            name: n.name, signalStrength: n.signal, connected: n.connected, known: n.known,
            security: n.secure ? WifiSecurityType.Wpa2Psk : WifiSecurityType.Open }))
        btDevices = Data.bluetooth.devices.map(d => btComp.createObject(root, {
            name: d.name, icon: d.icon, address: d.address, connected: d.connected,
            paired: d.paired, battery: d.battery }))
    }
}
