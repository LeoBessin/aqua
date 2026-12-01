pragma Singleton
// CompositorService.qml — niri state, live, from `niri msg -j event-stream`.
//
// One long-lived subscription replaces all polling: niri sends the full state
// (workspaces, windows, keyboard layouts, overview, casts) as the first events of
// every stream, then incremental updates. Everything here is plain JS data, so
// consumers bind to `windows` / `workspaces` and re-evaluate on every change.
//
// Actions go through `niri msg action …` (one short-lived process each).
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property bool isNiri: Quickshell.env("NIRI_SOCKET") !== ""

    property var windows: []          // [{ id, title, app_id, pid, workspace_id, is_focused, is_floating, is_urgent, focus_ts }]
    property var workspaces: []       // [{ id, idx, name, output, is_active, is_focused, is_urgent, active_window_id }]
    property var keyboardLayouts: []  // ["English (US)", …]
    property int keyboardLayoutIdx: 0
    property bool overviewOpen: false
    property var casts: []            // active screencasts / screen shares

    readonly property var focusedWindow: {
        for (var i = 0; i < windows.length; i++) if (windows[i].is_focused) return windows[i]
        return null
    }
    readonly property string focusedOutput: {
        for (var i = 0; i < workspaces.length; i++) if (workspaces[i].is_focused) return workspaces[i].output || ""
        return ""
    }
    readonly property var focusedScreen: _screenByName(focusedOutput)
    readonly property string keyboardLayout: keyboardLayouts[keyboardLayoutIdx] || ""
    readonly property bool casting: casts.length > 0

    // Remembered per output, so a bar keeps showing its monitor's last app while
    // focus is on another monitor (same behaviour as the old ActiveWindow).
    property var lastWindowByOutput: ({})

    // Default lock command; Settings.power.lockCommand overrides (see PowerService).
    readonly property var lockCommand: ["loginctl", "lock-session"]

    // ── Queries ───────────────────────────────────────────────────────────
    function workspacesForScreen(screen) {
        if (!screen) return []
        var out = workspaces.filter(w => w.output === screen.name)
        out.sort((a, b) => a.idx - b.idx)
        return out
    }
    function workspaceById(id) {
        for (var i = 0; i < workspaces.length; i++) if (workspaces[i].id === id) return workspaces[i]
        return null
    }
    function windowsOnWorkspace(wsId) {
        return windows.filter(w => w.workspace_id === wsId)
    }
    function windowsForApp(appId) {
        if (!appId) return []
        var lc = appId.toLowerCase()
        return windows.filter(w => (w.app_id || "").toLowerCase() === lc)
                      .sort((a, b) => b.focus_ts - a.focus_ts)
    }
    function outputOfWindow(w) {
        var ws = w ? workspaceById(w.workspace_id) : null
        return ws ? ws.output : ""
    }
    // The focused window if it is on `screen`, else that output's last one.
    function windowForScreen(screen) {
        if (!screen) return null
        var f = focusedWindow
        if (f && outputOfWindow(f) === screen.name) return f
        var last = lastWindowByOutput[screen.name]
        if (last === undefined) return null
        for (var i = 0; i < windows.length; i++) if (windows[i].id === last) return windows[i]
        return null
    }

    // Kept for parity with the old API: resolves synchronously now.
    function withFocusedScreen(cb) {
        cb(focusedScreen || (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null))
    }

    // ── Actions ───────────────────────────────────────────────────────────
    function action() {
        var args = ["niri", "msg", "action"]
        for (var i = 0; i < arguments.length; i++) args.push(String(arguments[i]))
        Quickshell.execDetached(args)
    }
    function focusWindow(id)   { action("focus-window", "--id", id) }
    function closeWindow(id)   { action("close-window", "--id", id) }
    function toggleOverview()  { action("toggle-overview") }
    function switchLayout(dir) { action("switch-layout", dir || "next") }
    function focusWorkspace(ws) {
        if (!ws) return
        if (ws.output && ws.output !== focusedOutput)
            Quickshell.execDetached(["sh", "-c", 'niri msg action focus-monitor "$1" && niri msg action focus-workspace "$2"',
                                     "sh", ws.output, String(ws.idx)])
        else
            action("focus-workspace", ws.idx)
    }
    function focusWorkspaceRelative(screen, delta) {
        var list = workspacesForScreen(screen)
        for (var i = 0; i < list.length; i++) {
            if (list[i].is_active) {
                var t = list[i + delta]
                if (t) focusWorkspace(t)
                return
            }
        }
    }

    // ── Event stream ──────────────────────────────────────────────────────
    function _screenByName(name) {
        var s = Quickshell.screens
        for (var i = 0; i < s.length; i++) if (s[i].name === name) return s[i]
        return null
    }
    function _norm(w) {
        var ts = w.focus_timestamp
        return {
            id: w.id, title: Demo.enabled ? Demo.windowTitle(w.app_id || "") : (w.title || ""), app_id: w.app_id || "", pid: w.pid || 0,
            workspace_id: w.workspace_id, is_focused: !!w.is_focused, is_floating: !!w.is_floating,
            is_urgent: !!w.is_urgent, focus_ts: ts ? ts.secs * 1e3 + ts.nanos / 1e6 : 0
        }
    }
    function _remember() {
        var f = focusedWindow
        if (!f) return
        var out = outputOfWindow(f)
        if (!out || lastWindowByOutput[out] === f.id) return
        var m = Object.assign({}, lastWindowByOutput)
        m[out] = f.id
        lastWindowByOutput = m
    }

    function _handle(ev) {
        var k = Object.keys(ev)[0]
        var d = ev[k]
        switch (k) {
        case "WorkspacesChanged":
            workspaces = d.workspaces.map(w => ({
                id: w.id, idx: w.idx, name: w.name || "", output: w.output || "",
                is_active: w.is_active, is_focused: w.is_focused, is_urgent: !!w.is_urgent,
                active_window_id: w.active_window_id
            }))
            break
        case "WorkspaceActivated": {
            var target = workspaceById(d.id)
            if (!target) break
            workspaces = workspaces.map(w => {
                var c = Object.assign({}, w)
                if (w.output === target.output) c.is_active = (w.id === d.id)
                if (d.focused) c.is_focused = (w.id === d.id)
                return c
            })
            break
        }
        case "WorkspaceActiveWindowChanged":
            workspaces = workspaces.map(w => w.id === d.workspace_id
                ? Object.assign({}, w, { active_window_id: d.active_window_id }) : w)
            break
        case "WorkspaceUrgencyChanged":
            workspaces = workspaces.map(w => w.id === d.id ? Object.assign({}, w, { is_urgent: d.urgent }) : w)
            break
        case "WindowsChanged":
            windows = d.windows.map(_norm)
            _remember()
            break
        case "WindowOpenedOrChanged": {
            var nw = _norm(d.window)
            var found = false
            var list = windows.map(w => {
                if (w.id === nw.id) { found = true; return nw }
                return nw.is_focused ? Object.assign({}, w, { is_focused: false }) : w
            })
            if (!found) list.push(nw)
            windows = list
            _remember()
            break
        }
        case "WindowClosed":
            windows = windows.filter(w => w.id !== d.id)
            break
        case "WindowFocusChanged":
            windows = windows.map(w => {
                var f = (w.id === d.id)
                if (f === w.is_focused) return w
                var c = Object.assign({}, w, { is_focused: f })
                if (f) c.focus_ts = Date.now()
                return c
            })
            _remember()
            break
        case "WindowFocusTimestampChanged":
            windows = windows.map(w => w.id === d.id && d.focus_timestamp
                ? Object.assign({}, w, { focus_ts: d.focus_timestamp.secs * 1e3 + d.focus_timestamp.nanos / 1e6 }) : w)
            break
        case "WindowUrgencyChanged":
            windows = windows.map(w => w.id === d.id ? Object.assign({}, w, { is_urgent: d.urgent }) : w)
            break
        case "KeyboardLayoutsChanged":
            keyboardLayouts = d.keyboard_layouts.names || []
            keyboardLayoutIdx = d.keyboard_layouts.current_idx || 0
            break
        case "KeyboardLayoutSwitched":
            keyboardLayoutIdx = d.idx
            break
        case "OverviewOpenedOrClosed":
            overviewOpen = d.is_open
            break
        case "CastsChanged":
            casts = d.casts || []
            break
        case "CastStartedOrChanged": {
            var cs = casts.filter(c => c.stream_id !== d.cast.stream_id)
            cs.push(d.cast)
            casts = cs
            break
        }
        case "CastStopped":
            casts = casts.filter(c => c.stream_id !== d.stream_id)
            break
        }
    }

    Process {
        id: stream
        running: root.isNiri
        command: ["niri", "msg", "-j", "event-stream"]
        stdout: SplitParser {
            onRead: (line) => {
                if (!line) return
                try { root._handle(JSON.parse(line)) }
                catch (e) { console.warn("CompositorService: bad event —", e) }
            }
        }
        // niri restarts or the socket hiccups: resubscribe (the new stream
        // starts with full state, so nothing goes stale).
        onExited: restart.start()
    }
    Timer {
        id: restart
        interval: 1000
        onTriggered: stream.running = true
    }
}
