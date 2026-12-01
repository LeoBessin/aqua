pragma Singleton
// IslandState.qml — what the Dynamic Island shows.
//
// Two kinds of content:
//   activities  persistent "Live Activities" derived from services (media,
//               screen sharing, AI, updates, caffeine, vault, low battery),
//               ordered by priority; the first is primary, the second shows
//               as a detached bubble.
//   event   one short-lived event at a time (OSD, notification, Wi-Fi,
//               Bluetooth, DND, theme…). Same-kind events replace each other
//               in place (dragging the volume just updates the bar); other
//               events queue. Hovering pauses the dismissal timer.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services

Singleton {
    id: root

    function on(kind) { var a = Settings.island.activities || {}; return a[kind] !== false }

    // ── Live activities ───────────────────────────────────────────────────
    readonly property var activities: {
        var out = []
        if (on("media") && MediaService.active && MediaService.playing)
            out.push({ kind: "media" })
        if (CompositorService.casting)
            out.push({ kind: "cast", icon: "screen_share", color: Appearance.orange, text: "Sharing",
                       title: "Screen is being shared",
                       detail: CompositorService.casts.length > 1 ? CompositorService.casts.length + " streams" : "An app is capturing the screen" })
        if (on("shelf") && shelf.length > 0)
            out.push({ kind: "shelf", icon: "inventory_2", color: Appearance.accent,
                       text: shelf.length + (shelf.length === 1 ? " item" : " items") })
        if (on("ai") && LemonadeService.streaming)
            out.push({ kind: "ai", icon: "auto_awesome", color: Appearance.purple, text: "Thinking",
                       title: "Lumen is replying", detail: LemonadeService.loadedModel || "Generating a reply…",
                       actionLabel: "Open", action: () => ShellState.openLumen("chat") })
        if (on("updates") && (UpdateService.updating || UpdateService.userChecking))
            out.push({ kind: "updates", icon: "sync", color: Appearance.blue, text: UpdateService.updating ? "Updating" : "Checking", spin: true,
                       title: UpdateService.updating ? "Installing updates" : "Checking for updates",
                       detail: UpdateService.updating ? "In the terminal window" : "Pacman, AUR and Flatpak" })
        if (on("charging") && BatteryService.hasLaptop && !BatteryService.laptopCharging && BatteryService.laptopPercent <= 10)
            out.push({ kind: "lowbat", icon: "battery_alert", color: Appearance.red, text: BatteryService.laptopPercent + "%",
                       title: "Low battery", detail: BatteryService.laptopPercent + "% · " + (BatteryService.laptopTime || "plug in soon") })
        if (on("caffeine") && CaffeineState.active)
            out.push({ kind: "caffeine", icon: "coffee", color: Appearance.orange,
                       text: CaffeineState.durationMinutes > 0 ? CaffeineState.remainingLabel : "On",
                       title: "Caffeine is on",
                       detail: CaffeineState.durationMinutes > 0 ? CaffeineState.remainingLabel + " left" : "The screen stays awake until you turn it off",
                       actionLabel: "Turn Off", action: () => CaffeineState.deactivate() })
        if (on("totp") && TotpVaultState.unlocked)
            out.push({ kind: "totp", icon: "lock_open", color: Appearance.yellow, text: "Vault",
                       title: "Authenticator unlocked",
                       detail: Settings.security.totpAutoLockMinutes > 0 ? "Locks itself " + Settings.security.totpAutoLockMinutes + " min after you close it" : "Stays unlocked until you lock it",
                       actionLabel: "Lock", action: () => TotpVaultState.lockVault() })
        if (on("media") && MediaService.active && !MediaService.playing && out.length === 0 && _recentPause)
            out.push({ kind: "media" })
        return out
    }
    readonly property var primary: activities.length > 0 ? activities[0] : null
    readonly property var secondary: activities.length > 1 ? activities[1] : null

    // A paused track stays in the island for a minute, then the island rests.
    property bool _recentPause: false
    Connections {
        target: MediaService
        function onPlayingChanged() { if (!MediaService.playing) { root._recentPause = true; pauseTimer.restart() } }
    }
    Timer { id: pauseTimer; interval: 60000; onTriggered: root._recentPause = false }

    // ── Transient events ──────────────────────────────────────────────────
    // ev: { kind, icon, color, title, subtitle, progress (0–1 or -1), notif, ms }
    property var event: null
    property var _queue: []
    // Hovered on any screen. Each screen's island reports its own state, so one
    // island's stale/missed leave can't be overwritten by (or override) another's.
    readonly property bool hovered: Object.keys(_hoverBy).some(k => _hoverBy[k])
    property var _hoverBy: ({})
    function setHovered(screenName, h) {
        var m = Object.assign({}, _hoverBy); m[screenName] = h; _hoverBy = m
    }
    property bool expanded: false        // user-expanded live activity
    property string expandedKind: ""     // which activity was opened (island or bubble)
    function expand(kind) { expandedKind = kind || ""; expanded = true }

    function show(ev) {
        if (!Settings.island.enabled) return
        ev.ms = ev.ms || (ev.notif ? Math.max(4000, Settings.notifications.timeoutMs) : Settings.island.transientMs)
        ev.shownAt = Date.now()
        if (event && event.kind === ev.kind && ev.kind !== "notification") { event = ev; timer.restart(); return }
        if (event && event.kind === "notification" && ev.kind !== "notification") {
            _queue = [event].concat(_queue)       // OSD interrupts; the banner comes back after
            event = ev; timer.restart(); return
        }
        if (event) { _queue = _queue.concat([ev]); return }
        event = ev
        timer.restart()
    }
    function dismiss() {
        timer.stop()
        if (_queue.length > 0) {
            event = _queue[0]
            event.shownAt = Date.now()
            _queue = _queue.slice(1)
            timer.restart()
        } else event = null
    }
    Timer {
        id: timer
        interval: root.event ? root.event.ms : 2500
        // Hovering holds a notification banner so it can be read (at most a
        // minute, in case a pointer leave was missed); OSD-style events always go.
        onTriggered: root.hovered && root.event && root.event.kind === "notification"
                     && Date.now() - root.event.shownAt < 60000 ? restart() : root.dismiss()
    }
    onHoveredChanged: if (!hovered && event) timer.restart()

    // ── Hooks ─────────────────────────────────────────────────────────────
    Connections {
        target: VolumeService
        enabled: root.on("osd")
        function onVolumeAdjusted() {
            // Muted still shows the real level, dimmed (like macOS), not an empty bar.
            root.show({ kind: "volume", icon: VolumeService.icon(), title: "Volume",
                        progress: VolumeService.volume / 100, muted: VolumeService.muted })
        }
        function onMicAdjusted() {
            root.show({ kind: "mic", icon: VolumeService.micMuted ? "mic_off" : "mic",
                        color: VolumeService.micMuted ? Appearance.red : "", title: VolumeService.micMuted ? "Microphone muted" : "Microphone on", progress: -1 })
        }
    }
    Connections {
        target: BrightnessService
        enabled: root.on("osd")
        function onAdjusted() { root.show({ kind: "brightness", icon: "light_mode", title: "Brightness", progress: BrightnessService.percent / 100 }) }
    }
    Connections {
        target: KeyboardBrightnessService
        enabled: root.on("osd")
        function onAdjusted() {
            root.show({ kind: "kbd", icon: "keyboard", title: "Keyboard",
                        progress: KeyboardBrightnessService.current / Math.max(1, KeyboardBrightnessService.maximum) })
        }
    }
    Connections {
        target: CapsLockService
        enabled: root.on("osd")
        function onToggled() {
            root.show({ kind: "caps", icon: "keyboard_capslock", color: CapsLockService.on ? Appearance.green : "",
                        title: CapsLockService.on ? "Caps Lock On" : "Caps Lock Off", progress: -1, ms: 1400 })
        }
    }
    Connections {
        target: NetworkService
        enabled: root.on("network")
        function onJoined(name) { root.show({ kind: "net", icon: NetworkService.icon(), color: Appearance.blue, title: "Connected", subtitle: name, progress: -1 }) }
        function onLost() { root.show({ kind: "net", icon: "wifi_off", color: Appearance.red, title: "Disconnected", subtitle: "No network", progress: -1 }) }
    }
    Connections {
        target: BluetoothService
        enabled: root.on("bluetooth")
        function onDeviceConnected(d) {
            root.show({ kind: "bt", icon: BluetoothService.icon(d), color: Appearance.blue, title: d.name || "Device",
                        subtitle: d.batteryAvailable ? Math.round(d.battery * 100) + "%" : "Connected",
                        progress: d.batteryAvailable ? d.battery : -1 })
        }
    }
    // Mains detection starts at "off" and reads sysfs a moment later, which
    // would announce "Charging" on every shell start; ignore that first flip.
    property bool _powerSettled: false
    Timer { interval: 4000; running: true; onTriggered: root._powerSettled = true }
    Connections {
        target: BatteryService
        enabled: root.on("charging") && root._powerSettled
        function onAcOnlineChanged() {
            if (!BatteryService.hasLaptop) return
            root.show({ kind: "power", icon: BatteryService.acOnline ? "bolt" : "battery_full",
                        color: BatteryService.acOnline ? Appearance.green : "",
                        title: BatteryService.acOnline ? "Charging" : "On Battery",
                        subtitle: BatteryService.laptopPercent + "%", battery: true, progress: -1 })
        }
    }
    Connections {
        target: Settings.notifications
        enabled: root.on("dnd")
        function onDndChanged() {
            root.show({ kind: "dnd", icon: Settings.notifications.dnd ? "dark_mode" : "notifications", color: Appearance.purple,
                        title: Settings.notifications.dnd ? "Do Not Disturb" : "Notifications on",
                        subtitle: Settings.notifications.dnd ? "On" : "", progress: -1 })
        }
    }
    Connections {
        target: ThemeEngine
        enabled: root.on("theme")
        function onApplied() { root.show({ kind: "theme", icon: "palette", color: Appearance.accent, title: "Theme updated", progress: -1, ms: 1600 }) }
    }
    Connections {
        target: NotifService
        enabled: Settings.island.notifications !== "banner"
        function onToastRequested(data) {
            if (NotifService.centerOpen) return
            root.show({ kind: "notification", notif: data, title: data.summary, subtitle: data.body, progress: -1 })
        }
    }

    // ── Shelf ─────────────────────────────────────────────────────────────
    // Files (and text snippets) dropped on the island, kept until removed.
    // Only references are stored — nothing is moved or copied — and the list
    // survives restarts (~/.local/state/aqua/shelf.json). Items whose file has
    // since disappeared are dropped when the shelf loads.
    //   { kind: "file" | "text", path, name, isDir, size, text }
    property var shelf: []
    property bool draggingOut: false      // a shelf item is being dragged out; don't collapse

    function addUrls(urls) {
        var have = shelf.map(i => i.path)
        var add = []
        for (var i = 0; i < urls.length; i++) {
            var u = String(urls[i])
            if (!u.startsWith("file://")) { if (/^https?:/.test(u)) addLink(u, ""); else addText(u); continue }
            var p = decodeURIComponent(u.substring(7))
            if (have.indexOf(p) >= 0) continue
            have.push(p)
            add.push({ kind: "file", path: p, name: p.substring(p.lastIndexOf("/") + 1) || p, isDir: false, size: -1, text: "" })
        }
        if (add.length === 0) return
        shelf = shelf.concat(add)
        _stat(add.map(a => a.path))
        show({ kind: "shelf-add", icon: "inventory_2", color: Appearance.accent,
               title: add.length === 1 ? add[0].name : add.length + " items",
               subtitle: "Added to the Shelf", progress: -1, ms: 1600 })
    }
    function addLink(url, title) {
        if (shelf.some(i => i.kind === "link" && i.text === url)) return
        var m = /^https?:\/\/([^\/?#]+)([^?#]*)/.exec(url)
        var name = title || (m ? m[1].replace(/^www\./, "") + (m[2] && m[2] !== "/" ? m[2] : "") : url)
        shelf = shelf.concat([{ kind: "link", path: "", name: name.substring(0, 80), isDir: false, size: -1, text: url }])
    }
    function addText(t) {
        t = String(t).trim()
        if (!t) return
        if (/^https?:\/\/\S+$/.test(t)) { addLink(t, ""); return }
        shelf = shelf.concat([{ kind: "text", path: "", name: t.split("\n")[0].substring(0, 60), isDir: false, size: t.length, text: t }])
    }
    function removeAt(i) { var s = shelf.slice(); s.splice(i, 1); shelf = s; if (s.length === 0) expanded = false }
    function clearShelf() { shelf = []; expanded = false }
    function openItem(it) {
        if (it.kind === "link") Quickshell.execDetached(["xdg-open", it.text])
        else if (it.kind === "text") Quickshell.execDetached(["wl-copy", it.text])
        else Quickshell.execDetached(["xdg-open", it.path])
    }
    function revealItem(it) {
        if (it.kind === "file") Quickshell.execDetached(["xdg-open", it.isDir ? it.path : it.path.substring(0, it.path.lastIndexOf("/")) || "/"])
    }
    // All files as a uri-list, so pasting into a file manager pastes the files.
    function copyAll() {
        var files = shelf.filter(i => i.kind === "file")
        if (files.length === 0) return
        Quickshell.execDetached(["sh", "-c", 'printf "%s\r\n" "$@" | wl-copy -t text/uri-list', "sh"].concat(files.map(f => uri(f.path))))
    }
    function uri(path) { return "file://" + path.split("/").map(encodeURIComponent).join("/") }
    function fmtSize(b) {
        if (b < 0) return ""
        if (b >= 1073741824) return (b / 1073741824).toFixed(1) + " GB"
        if (b >= 1048576) return (b / 1048576).toFixed(1) + " MB"
        if (b >= 1024) return Math.round(b / 1024) + " KB"
        return b + " B"
    }
    // Material glyph by type; images get real thumbnails in the UI instead.
    function glyph(it) {
        if (it.kind === "text") return "notes"
        if (it.kind === "link") return "link"
        if (it.isDir) return "folder"
        var ext = (it.name.split(".").pop() || "").toLowerCase()
        if (/^(png|jpe?g|gif|webp|bmp|svg|avif|heic)$/.test(ext)) return "image"
        if (/^(mp4|mkv|webm|mov|avi)$/.test(ext)) return "movie"
        if (/^(mp3|flac|ogg|wav|m4a|opus)$/.test(ext)) return "music_note"
        if (ext === "pdf") return "picture_as_pdf"
        if (/^(zip|tar|gz|xz|zst|7z|rar)$/.test(ext)) return "folder_zip"
        if (/^(js|ts|qml|py|rs|go|c|cpp|h|java|kt|sh|json|toml|yaml|yml|kdl|html|css)$/.test(ext)) return "code"
        if (/^(doc|docx|odt|txt|md|rtf)$/.test(ext)) return "description"
        if (/^(xls|xlsx|ods|csv)$/.test(ext)) return "table"
        return "draft"
    }
    function isImage(it) { return it.kind === "file" && /\.(png|jpe?g|gif|webp|bmp|svg|avif)$/i.test(it.name) }

    // Folder / size, filled in after a drop.
    function _stat(paths) {
        statProc.command = ["stat", "-c", "%F\t%s\t%n", "--"].concat(paths)
        statProc.running = true
    }
    Process {
        id: statProc
        stdout: StdioCollector {
            onStreamFinished: {
                var info = {}
                text.split("\n").forEach(l => { var p = l.split("\t"); if (p.length >= 3) info[p.slice(2).join("\t")] = { isDir: p[0] === "directory", size: parseInt(p[1]) } })
                root.shelf = root.shelf.map(i => info[i.path] ? Object.assign({}, i, { isDir: info[i.path].isDir, size: info[i.path].isDir ? -1 : info[i.path].size }) : i)
            }
        }
    }

    property bool _shelfLoaded: false
    FileView {
        id: shelfFile
        path: Demo.enabled ? "" : Quickshell.env("HOME") + "/.local/state/aqua/shelf.json"
        printErrors: false
        atomicWrites: true
        onLoaded: {
            try {
                var items = JSON.parse(text())
                root.shelf = items
                var files = items.filter(i => i.kind === "file").map(i => i.path)
                if (files.length) pruneProc.command = ["sh", "-c", 'for p in "$@"; do [ -e "$p" ] && printf "%s\n" "$p"; done', "sh"].concat(files), pruneProc.running = true
            } catch (e) {}
            root._shelfLoaded = true
        }
        onLoadFailed: root._shelfLoaded = true
    }
    Process {
        id: pruneProc
        stdout: StdioCollector {
            onStreamFinished: {
                var alive = text.split("\n")
                root.shelf = root.shelf.filter(i => i.kind !== "file" || alive.indexOf(i.path) >= 0)
            }
        }
    }
    onShelfChanged: if (_shelfLoaded && !Demo.enabled) shelfFile.setText(JSON.stringify(shelf))
    // Demo mode: Demo's Shelf, kept in memory only.
    Component.onCompleted: if (Demo.enabled) shelf = Demo.shelf()

    // ── Drops from browsers ───────────────────────────────────────────────
    // A drop is summarised by the DropArea into
    //   { urls: [string], html, text, image: { format, bytes } | null }
    // Local files are shelved as-is. An image dragged from a web page is
    // downloaded into `downloadDir` and the file is shelved (the full-size
    // source comes from the dropped HTML's <img>, which is right even when the
    // image sits inside a link); raw image bytes with no URL are written there
    // directly. Any other web link becomes a link item.
    property string downloadDir: Quickshell.env("HOME") + "/Downloads/Shelf"
    property int downloads: 0
    Process {
        running: true
        command: ["xdg-user-dir", "DOWNLOAD"]
        stdout: StdioCollector { onStreamFinished: if (text.trim()) root.downloadDir = text.trim() + "/Shelf" }
    }

    function _isImageUrl(u) { return /^data:image\//.test(u) || /\.(png|jpe?g|gif|webp|bmp|svg|avif)(\?|#|$)/i.test(u) }
    function _nameFromUrl(u) {
        if (u.startsWith("data:")) return "image-" + Qt.formatDateTime(new Date(), "yyyyMMdd-HHmmss")
        var m = /^[a-z]+:\/\/[^\/]+([^?#]*)/i.exec(u)
        var last = m ? m[1].split("/").filter(x => x).pop() : ""
        try { last = decodeURIComponent(last || "") } catch (e) {}
        return last || "image-" + Qt.formatDateTime(new Date(), "yyyyMMdd-HHmmss")
    }
    function _htmlAttr(html, tag, attr) {
        var re = new RegExp("<" + tag + "\\b[^>]*\\b" + attr + "\\s*=\\s*([\"'])(.*?)\\1", "i")
        var m = re.exec(html || "")
        return m ? m[2].replace(/&amp;/g, "&") : ""
    }

    function addDrop(d) {
        var files = d.urls.filter(u => u.startsWith("file://"))
        if (files.length > 0) { addUrls(files); return }

        var web = d.urls.filter(u => /^(https?|data):/.test(u))
        var imgSrc = _htmlAttr(d.html, "img", "src")
        var src = imgSrc && /^(https?|data):/.test(imgSrc) ? imgSrc
                : web.find(u => _isImageUrl(u)) || ""
        // The browser handed over the file itself: keep those bytes (no second
        // download, works behind logins). Otherwise fetch the image by URL.
        if (d.image) { _saveBytes(d.image, src); return }
        if (src) { download(src, ""); return }

        if (web.length > 0) {
            var title = d.html ? (d.html.replace(/<[^>]+>/g, "").trim() || "") : ""
            web.forEach(u => addLink(u, title.substring(0, 80)))
            show({ kind: "shelf-add", icon: "link", color: Appearance.accent, title: web.length === 1 ? (title || "Link") : web.length + " links",
                   subtitle: "Added to the Shelf", progress: -1, ms: 1600 })
            return
        }
        if (d.text) addText(d.text)
    }

    function download(url, nameHint) {
        downloads++
        show({ kind: "shelf-dl", icon: "downloading", color: Appearance.blue, title: "Downloading image…",
               subtitle: url.startsWith("data:") ? "From the page" : url.replace(/^https?:\/\//, "").split("/")[0], progress: -1, ms: 60000 })
        fetchComp.createObject(root, { url: url, nameHint: nameHint || _nameFromUrl(url) })
    }
    Component {
        id: fetchComp
        Process {
            id: fetch
            property string url
            property string nameHint
            property string cleanup: ""     // temp file to delete afterwards
            running: true
            command: [Quickshell.shellDir + "/scripts/shelf-fetch.sh", root.downloadDir, url, nameHint]
            stdout: StdioCollector { id: fetchOut }
            onExited: (code) => {
                root.downloads--
                if (root.event && root.event.kind === "shelf-dl") root.dismiss()
                if (fetch.cleanup) Quickshell.execDetached(["rm", "-f", fetch.cleanup])
                var path = fetchOut.text.trim()
                if (code === 0 && path) root.addUrls([root.uri(path)])
                else root.show({ kind: "shelf-err", icon: "error", color: Appearance.red,
                                 title: code === 2 ? "That wasn't an image" : "Download failed",
                                 subtitle: code === 2 ? "Nothing was saved" : "Couldn't fetch it from the page", progress: -1 })
                fetch.destroy()
            }
        }
    }

    // Image bytes from the drop: written to a temp file, then run through the
    // same script as a download (file:// URL), which checks it really is an
    // image and names it properly. The name prefers the browser's own
    // (`name=` on the format), then the image URL.
    function _saveBytes(img, srcUrl) {
        var tmp = (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/aqua-drop-" + Date.now()
        var name = img.name || (srcUrl && !srcUrl.startsWith("data:") ? _nameFromUrl(srcUrl) : "")
        if (/^download\./.test(name) && srcUrl && !srcUrl.startsWith("data:")) name = _nameFromUrl(srcUrl)
        bytesComp.createObject(root, { target: tmp, bytes: img.bytes, nameHint: name, srcUrl: srcUrl || "" })
    }
    Component {
        id: bytesComp
        Item {
            id: w
            property string target
            property var bytes
            property string nameHint
            property string srcUrl
            FileView {
                id: writer
                printErrors: false
                path: w.target
                Component.onCompleted: setData(w.bytes)
                onSaved: {
                    var f = fetchComp.createObject(root, { url: "file://" + w.target,
                                                           nameHint: w.nameHint || ("image-" + Qt.formatDateTime(new Date(), "yyyyMMdd-HHmmss")),
                                                           cleanup: w.target })
                    root.downloads++
                    w.destroy()
                }
                onSaveFailed: {
                    // Couldn't write the bytes: fall back to fetching the URL.
                    if (w.srcUrl) root.download(w.srcUrl, w.nameHint)
                    else root.show({ kind: "shelf-err", icon: "error", color: Appearance.red, title: "Couldn't save the image", progress: -1 })
                    w.destroy()
                }
            }
        }
    }
}
