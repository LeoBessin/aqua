pragma Singleton
// LauncherState.qml — Spotlight's data and ranking.
//
// Modes (IPC `launcher open <mode>` keeps the old names):
//   app     Spotlight: apps + open windows + calculator, ranked
//   window  open windows only            (prefix "@")
//   files   browse the filesystem        (prefix "/")
//   emoji   copy an emoji                (prefix ":")
//   icon    copy a Nerd Font glyph       (prefix ";")
//   clip    clipboard history (cliphist) (prefix ">")
//
// `results` is a plain JS array of
//   { kind, title, subtitle, icon, iconType: "image"|"glyph"|"char"|"thumb", score, run() }
// recomputed from `query`. App launches are counted (~/.local/state/aqua/launcher.json)
// so frequently used apps rank first.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Singleton {
    id: root

    property string mode: ""
    property var targetScreen: null
    property string query: ""
    readonly property bool active: mode !== ""
    readonly property string home: Demo.enabled ? Demo.home : Quickshell.env("HOME")
    property string currentDir: ""

    property var emoji: []
    property var icons: []
    property var clip: []
    property var files: []
    property bool loading: false
    property var usage: ({})

    readonly property var prefixes: ({ ":": "emoji", ";": "icon", ">": "clip", "/": "files", "@": "window" })
    readonly property var modes: [
        { id: "app", label: "Search", icon: "search" },
        { id: "window", label: "Windows", icon: "select_window" },
        { id: "files", label: "Files", icon: "folder" },
        { id: "clip", label: "Clipboard", icon: "content_paste" },
        { id: "emoji", label: "Emoji", icon: "mood" },
        { id: "icon", label: "Glyphs", icon: "glyphs" }
    ]

    function open(m, screen) {
        ShellState.closeAll()
        targetScreen = screen || Quickshell.screens[0]
        query = ""
        setMode(m || "app")
    }
    function close() { mode = "" }
    function toggle(m, screen) { if (active) close(); else open(m, screen) }

    function setMode(m) {
        mode = m
        if (m === "files") browse(currentDir || Settings.tools.launcherStartDir || home)
        if (m === "clip") _loadClip()
        if (m === "emoji" && emoji.length === 0) _loadChars(emojiProc)
        if (m === "icon" && icons.length === 0) _loadChars(iconProc)
    }
    // Typing a prefix character into an empty Spotlight switches mode.
    function setQuery(q) {
        if (mode === "app" && q.length === 1 && prefixes[q] !== undefined) {
            setMode(prefixes[q])
            query = ""
            return true
        }
        query = q
        return false
    }

    // ── Ranking ───────────────────────────────────────────────────────────
    // Word-start and prefix matches beat substrings; subsequence (fuzzy) last.
    function score(text, q) {
        if (!q) return 1
        text = (text || "").toLowerCase()
        q = q.toLowerCase()
        if (text === q) return 100
        if (text.startsWith(q)) return 80
        var wi = text.search(new RegExp("\\b" + q.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")))
        if (wi >= 0) return 60
        if (text.indexOf(q) >= 0) return 40
        var j = 0
        for (var i = 0; i < text.length && j < q.length; i++) if (text[i] === q[j]) j++
        return j === q.length ? 15 : 0
    }

    function _appResults(q) {
        var out = []
        var apps = AppsService.list
        for (var i = 0; i < apps.length; i++) {
            var e = apps[i]
            var s = Math.max(score(e.name, q), score(e.genericName, q) * 0.7,
                             score((e.keywords || []).join(" "), q) * 0.6, score(e.id, q) * 0.5)
            if (s <= 0) continue
            let entry = e
            out.push({ kind: "Applications", title: e.name, subtitle: e.genericName || e.comment || "",
                       icon: AppsService.iconFor(e), iconType: "image",
                       score: s + Math.min(30, (usage[e.id] || 0) * 3),
                       run: () => { root._count(entry.id); AppsService.launch(entry) } })
        }
        return out
    }
    function _windowResults(q) {
        var out = []
        var ws = CompositorService.windows
        for (var i = 0; i < ws.length; i++) {
            let w = ws[i]
            var s = Math.max(score(w.title, q), score(AppsService.name(w.app_id), q))
            if (s <= 0) continue
            out.push({ kind: "Windows", title: w.title, subtitle: AppsService.name(w.app_id),
                       icon: AppsService.icon(w.app_id), iconType: "image", score: s - 5,
                       run: () => CompositorService.focusWindow(w.id) })
        }
        return out
    }
    // Calculator: only for strings that are clearly arithmetic.
    function _calc(q) {
        if (!/^[\d\s.+\-*/%^()]+$/.test(q) || !/\d/.test(q) || !/[+\-*/%^]/.test(q)) return null
        try {
            var v = _arith(q)
            if (typeof v !== "number" || !isFinite(v)) return null
            let r = String(Math.round(v * 1e10) / 1e10)
            return { kind: "Calculator", title: r, subtitle: q + " =", icon: "calculate", iconType: "glyph", score: 200,
                     run: () => Quickshell.execDetached(["wl-copy", r]) }
        } catch (e) { return null }
    }

    // Recursive descent over + - * / % ^ ( ) and unary minus; throws on junk.
    function _arith(src) {
        var s = src.replace(/\s+/g, ""), i = 0
        function peek() { return s[i] }
        function num() {
            var m = /^\d*\.?\d+(e[+-]?\d+)?/i.exec(s.substring(i))
            if (!m) throw "number expected"
            i += m[0].length
            return parseFloat(m[0])
        }
        function primary() {
            if (peek() === "(") { i++; var v = expr(); if (s[i++] !== ")") throw ") expected"; return v }
            return num()
        }
        function unary() { if (peek() === "-") { i++; return -unary() } if (peek() === "+") { i++; return unary() } return primary() }
        function power() { var b = unary(); if (peek() === "^") { i++; return Math.pow(b, power()) } return b }
        function term() {
            var v = power()
            while (peek() === "*" || peek() === "/" || peek() === "%") {
                var op = s[i++], r = power()
                v = op === "*" ? v * r : op === "/" ? v / r : v % r
            }
            return v
        }
        function expr() {
            var v = term()
            while (peek() === "+" || peek() === "-") { var op = s[i++]; var r = term(); v = op === "+" ? v + r : v - r }
            return v
        }
        var out = expr()
        if (i !== s.length) throw "trailing input"
        return out
    }

    // Shell commands offered in Search alongside apps.
    readonly property var commands: [
        { title: "Change Wallpaper", subtitle: "Pick a wallpaper with a live preview", icon: "wallpaper",
          keys: "wallpaper background picture desktop", run: () => ShellState.openWallpicker(root.targetScreen) },
        { title: "System Settings", subtitle: "aqua settings", icon: "settings",
          keys: "settings preferences configure", run: () => ShellState.openSettings() }
    ]
    function _commandResults(q) {
        if (!q) return []
        return commands.map(c => ({ c: c, s: Math.max(score(c.title, q), score(c.keys, q) * 0.8) }))
            .filter(x => x.s > 0)
            .map(x => ({ kind: "Commands", title: x.c.title, subtitle: x.c.subtitle, icon: x.c.icon,
                         iconType: "glyph", score: x.s + 5, keepOpen: true, run: x.c.run }))
    }

    readonly property var results: {
        var q = query.trim()
        var out = []
        switch (mode) {
        case "app": {
            var c = _calc(q)
            if (c) out.push(c)
            out = out.concat(_appResults(q))
            if (q) out = out.concat(_windowResults(q), _commandResults(q))
            out.sort((a, b) => b.score - a.score || a.title.localeCompare(b.title))
            return out.slice(0, q ? 40 : 200)
        }
        case "launchpad":
            return _appResults(q).sort((a, b) => q ? b.score - a.score : a.title.localeCompare(b.title))
        case "window":
            return _windowResults(q).sort((a, b) => b.score - a.score)
        case "files":
            return files.filter(f => score(f.name, q) > 0).map(f => ({
                kind: "", title: f.name, subtitle: f.name === ".." ? "Parent folder" : f.path,
                icon: f.isDir ? "folder" : "draft", iconType: "glyph", score: 0,
                isDir: f.isDir, path: f.path,
                run: f.isDir ? () => root.browse(f.path) : () => Quickshell.execDetached(["xdg-open", f.path])
            }))
        case "emoji":
        case "icon": {
            var src = mode === "emoji" ? emoji : icons
            var list = q ? src.filter(x => x.name.toLowerCase().indexOf(q.toLowerCase()) >= 0) : src
            return list.slice(0, 400).map(x => ({
                kind: "", title: x.name, subtitle: "", icon: x.char, iconType: "char", score: 0,
                run: () => Quickshell.execDetached(["wl-copy", x.char])
            }))
        }
        case "clip":
            return clip.filter(x => !q || x.preview.toLowerCase().indexOf(q.toLowerCase()) >= 0).map(x => ({
                kind: "", title: x.isImage ? "Image" : x.preview, subtitle: x.isImage ? x.preview : "",
                icon: x.imgPath || "content_paste", iconType: x.imgPath ? "thumb" : "glyph", score: 0,
                run: Demo.enabled ? () => Quickshell.execDetached(["wl-copy", x.preview])
                                  : () => Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" | cliphist decode | wl-copy', "sh", x.id])
            }))
        }
        return out
    }

    function activate(r) {
        if (!r) return
        var keepOpen = mode === "files" && r.isDir
        r.run()
        if (!keepOpen) close()
    }

    // ── Files ─────────────────────────────────────────────────────────────
    function browse(path) {
        currentDir = path
        query = ""
        if (Demo.enabled) { files = Demo.files(path); return }
        fileProc.running = false
        fileProc.running = true
    }
    function up() {
        if (currentDir === "/" || !currentDir) return
        browse(currentDir.substring(0, currentDir.lastIndexOf("/")) || "/")
    }
    Process {
        id: fileProc
        command: ["sh", "-c", 'cd "$1" 2>/dev/null || exit; [ "$1" != / ] && printf "d\\t..\\t%s\\n" "$(dirname "$1")"; '
                  + 'find . -mindepth 1 -maxdepth 1 -not -name ".*" -printf "%y\\t%f\\t$1/%f\\n" | sort -t "\t" -k1,1 -k2,2f',
                  "sh", root.currentDir]
        stdout: StdioCollector {
            onStreamFinished: root.files = text.split("\n").filter(l => l).map(l => {
                var p = l.split("\t")
                return { isDir: p[0] === "d", name: p[1], path: p[2].replace("//", "/") }
            })
        }
    }

    // ── Clipboard ─────────────────────────────────────────────────────────
    // Image thumbnails are decoded to $XDG_RUNTIME_DIR/aqua-clip (wiped on each
    // load) instead of the old bar's ever-growing /tmp/qs_clip_*.
    readonly property string _clipDir: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/aqua-clip"
    function _loadClip() {
        if (Demo.enabled) { clip = Demo.clipboard(); return }
        clipProc.running = false; clipProc.running = true
    }
    Process {
        id: clipProc
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.clip = text.split("\n").filter(l => l.trim()).map(l => {
                    var t = l.indexOf("\t")
                    var pv = t >= 0 ? l.substring(t + 1) : l
                    return { id: t >= 0 ? l.substring(0, t) : l, preview: pv, isImage: /^\[\[ binary data/.test(pv), imgPath: "" }
                })
                var ids = root.clip.filter(c => c.isImage).slice(0, 30).map(c => c.id)
                if (ids.length === 0) return
                decodeProc.command = ["sh", "-c",
                    'd="$1"; shift; rm -rf "$d"; mkdir -p "$d"; for id in "$@"; do f="$d/$id"; '
                    + 'printf "%s" "$id" | cliphist decode > "$f" 2>/dev/null; '
                    + 'file --mime-type -b "$f" | grep -q "^image/" && printf "%s\\t%s\\n" "$id" "$f"; done',
                    "sh", root._clipDir].concat(ids)
                decodeProc.running = false
                decodeProc.running = true
            }
        }
    }
    Process {
        id: decodeProc
        stdout: StdioCollector {
            onStreamFinished: {
                var map = {}
                text.split("\n").forEach(l => { var p = l.split("\t"); if (p.length === 2) map[p[0]] = "file://" + p[1] })
                root.clip = root.clip.map(c => map[c.id] ? Object.assign({}, c, { imgPath: map[c.id] }) : c)
            }
        }
    }

    // ── Emoji & glyphs (rofi-picker data files, loaded once) ──────────────
    readonly property string _pickerData: "/usr/lib/python3.14/site-packages/picker/data"
    function _loadChars(proc) { root.loading = true; proc.running = true }
    function _parseChars(text, stripSmall) {
        return text.split("\n").filter(l => l.trim()).map(l => {
            var i = l.indexOf(" ")
            var name = l.substring(i + 1)
            if (stripSmall) name = name.replace(/<small>[^<]*<\/small>/g, "")
            return { char: l.substring(0, i), name: name.trim() }
        }).filter(x => x.char)
    }
    Process {
        id: emojiProc
        command: ["sh", "-c", 'cat "$1"/emojis_*.csv', "sh", root._pickerData]
        stdout: StdioCollector { onStreamFinished: { root.emoji = root._parseChars(text, true); root.loading = false } }
    }
    Process {
        id: iconProc
        command: ["cat", root._pickerData + "/nerd_font.csv"]
        stdout: StdioCollector { onStreamFinished: { root.icons = root._parseChars(text, false); root.loading = false } }
    }

    // ── Usage counts ──────────────────────────────────────────────────────
    function _count(id) {
        var u = Object.assign({}, usage)
        u[id] = (u[id] || 0) + 1
        usage = u
        if (!Demo.enabled) usageFile.setText(JSON.stringify(u))
    }
    FileView {
        id: usageFile
        path: Quickshell.env("HOME") + "/.local/state/aqua/launcher.json"
        printErrors: false
        atomicWrites: true
        onLoaded: { try { root.usage = JSON.parse(text()) } catch (e) {} }
    }

    Connections {
        target: ShellState
        function onCloseRequested() { root.close() }
    }
}
