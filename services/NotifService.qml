pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs.config

// NotifService.qml — the notification daemon and its history.
//
// The server advertises every capability (persistence, actions, images, markup,
// hyperlinks): browsers fall back to their own popups if any is missing.
// DND lives in Settings so it survives restarts; critical notifications still
// come through. History is saved to ~/.local/state/aqua/notifications.json and
// restored as read-only entries (their senders are gone, so no actions).
Singleton {
    id: root

    // ── Notification server ───────────────────────────────────────────────
    NotificationServer {
        id: _server
        keepOnReload: true

        persistenceSupported:     true
        actionsSupported:         true
        imageSupported:           true
        bodyMarkupSupported:      true
        bodyHyperlinksSupported:  true

        onNotification: (notif) => {
            // Demo mode shows Demo's notifications only: real ones are dropped
            // (not tracked) so nothing personal reaches the screen.
            if (Demo.enabled) return
            notif.tracked = true
            notif.closed.connect(() => root._markDismissed(notif.id))
            root._add(notif)
        }
    }

    // ── State ─────────────────────────────────────────────────────────────
    property ListModel historyModel:    _historyModel
    property ListModel appGroupsModel:  _appGroupsModel
    property var _liveRefs:     ({})
    property var _imageLocks:   ({})    // RetainableLocks keeping image data alive
    property int unreadCount:   0
    readonly property bool centerOpen: ShellState.popover === "notifications"
    readonly property bool dnd: Settings.notifications.dnd
    function setDnd(on) { Settings.notifications.dnd = on }
    function toggleDnd() { setDnd(!dnd) }
    readonly property var targetScreen: ShellState.popoverScreen
    signal toastRequested(var toastData)

    Component {
        id: _lockComponent
        RetainableLock { locked: true }
    }

    ListModel { id: _historyModel }
    ListModel { id: _appGroupsModel }

    // ── Panel control ─────────────────────────────────────────────────────
    function toggleCenter(screen) { ShellState.togglePopover("notifications", screen) }
    function closeCenter() { if (centerOpen) ShellState.closePopover() }

    // ── Group helpers ─────────────────────────────────────────────────────
    function _groupIndexOf(appName) {
        for (var i = 0; i < _appGroupsModel.count; i++) {
            if (_appGroupsModel.get(i).appName === appName) return i
        }
        return -1
    }

    // Like macOS, an app's stack only stays expanded while the Notification
    // Center is open: every group is stacked again the next time it opens.
    function setAppCollapsed(appName, collapsed) {
        var idx = _groupIndexOf(appName)
        if (idx >= 0 && _appGroupsModel.get(idx).collapsed !== collapsed)
            _appGroupsModel.setProperty(idx, "collapsed", collapsed)
    }
    function toggleAppCollapsed(appName) {
        var idx = _groupIndexOf(appName)
        if (idx >= 0) setAppCollapsed(appName, !_appGroupsModel.get(idx).collapsed)
    }
    onCenterOpenChanged: if (!centerOpen) {
        for (var i = 0; i < _appGroupsModel.count; i++)
            if (!_appGroupsModel.get(i).collapsed) _appGroupsModel.setProperty(i, "collapsed", true)
    }

    // ── Internal helpers ──────────────────────────────────────────────────
    function _add(notif) {
        _liveRefs[notif.id] = notif
        var acts = []
        var hasDefault = false
        try {
            for (var i = 0; i < notif.actions.length; i++) {
                var act = notif.actions[i]
                if (act.identifier === "default") {
                    hasDefault = true
                } else if (act.text !== "") {
                    acts.push({ id: act.identifier, text: act.text })
                }
            }
        } catch(e) {}

        var rawIcon  = notif.appIcon || ""
        // Quickshell wraps absolute path icons as image://icon/?path=/tmp/...
        // Those temp files are cleaned up by Chromium; swap to the XDG app icon instead.
        var safeIcon = rawIcon.includes("/tmp/")
                       ? (notif.appName || "").toLowerCase().replace(/ /g, "-")
                       : rawIcon

        var data = {
            notifId:     notif.id,
            timeMs:      Date.now(),
            urgency:     notif.urgency === NotificationUrgency.Critical ? 2
                       : notif.urgency === NotificationUrgency.Low ? 0 : 1,
            appName:     notif.appName  || "Unknown",
            appIcon:     safeIcon,
            image:       root._imageUrl(notif.image || ""),
            summary:     notif.summary  || "",
            body:        notif.body     || "",
            timeStr:     Qt.formatTime(new Date(), "h:mm ap"),
            actionsJson: JSON.stringify(acts),
            hasDefault:  hasDefault,
            read:        false,
            dismissed:   false
        }

        // Keep notification alive so image URL stays valid in history
        if (data.image !== "") {
            var lock = _lockComponent.createObject(root, { object: notif })
            _imageLocks[notif.id] = lock
        }

        var muted = (Settings.notifications.muted || []).indexOf(data.appName) >= 0
        if ((!dnd || data.urgency === 2) && !muted) {
            root.toastRequested(data)
        }

        _historyModel.insert(0, data)
        unreadCount++

        // Update or create the app group
        var gIdx = _groupIndexOf(data.appName)
        if (gIdx < 0) {
            _appGroupsModel.insert(0, {
                appName:     data.appName,
                appIcon:     data.appIcon,
                count:       1,
                unreadCount: 1,
                collapsed:   true
            })
        } else {
            _appGroupsModel.setProperty(gIdx, "count",       _appGroupsModel.get(gIdx).count + 1)
            _appGroupsModel.setProperty(gIdx, "unreadCount", _appGroupsModel.get(gIdx).unreadCount + 1)
            // Bubble the group to top
            if (gIdx > 0) {
                var entry = _appGroupsModel.get(gIdx)
                var snap = { appName: entry.appName, appIcon: entry.appIcon,
                             count: entry.count, unreadCount: entry.unreadCount, collapsed: entry.collapsed }
                _appGroupsModel.remove(gIdx)
                _appGroupsModel.insert(0, snap)
            }
        }
    }

    function _markDismissed(id) {
        // Keep _liveRefs[id] alive so action buttons can still invoke after
        // the sender (e.g. browser) closes the notification to suppress its own popup.
        for (var i = 0; i < _historyModel.count; i++) {
            if (_historyModel.get(i).notifId === id) {
                var wasUnread = !_historyModel.get(i).read
                var appName  = _historyModel.get(i).appName
                _historyModel.setProperty(i, "dismissed", true)
                _historyModel.setProperty(i, "read", true)
                if (wasUnread && unreadCount > 0) unreadCount--
                if (wasUnread) _decrementGroupUnread(appName)
                return
            }
        }
    }

    function _releaseImageLock(id) {
        var lock = _imageLocks[id]
        if (lock) {
            lock.locked = false
            lock.destroy()
            delete _imageLocks[id]
        }
    }

    function _decrementGroupUnread(appName) {
        var gIdx = _groupIndexOf(appName)
        if (gIdx < 0) return
        var cur = _appGroupsModel.get(gIdx).unreadCount
        if (cur > 0) _appGroupsModel.setProperty(gIdx, "unreadCount", cur - 1)
    }

    function _decrementGroupCount(appName) {
        var gIdx = _groupIndexOf(appName)
        if (gIdx < 0) return
        var cur = _appGroupsModel.get(gIdx).count
        if (cur <= 1) {
            _appGroupsModel.remove(gIdx)
        } else {
            _appGroupsModel.setProperty(gIdx, "count", cur - 1)
        }
    }

    // ── Public API ────────────────────────────────────────────────────────
    function closeNotification(notifId) {
        var ref = _liveRefs[notifId]
        try { if (ref) ref.dismiss() } catch(e) {}
        delete _liveRefs[notifId]
        _releaseImageLock(notifId)
        for (var i = 0; i < _historyModel.count; i++) {
            if (_historyModel.get(i).notifId === notifId) {
                var wasUnread = !_historyModel.get(i).read
                var appName  = _historyModel.get(i).appName
                _historyModel.remove(i)
                if (wasUnread && unreadCount > 0) unreadCount--
                _decrementGroupCount(appName)
                if (wasUnread) _decrementGroupUnread(appName)
                return
            }
        }
    }

    function markRead(notifId) {
        for (var i = 0; i < _historyModel.count; i++) {
            if (_historyModel.get(i).notifId === notifId && !_historyModel.get(i).read) {
                var appName = _historyModel.get(i).appName
                _historyModel.setProperty(i, "read", true)
                if (unreadCount > 0) unreadCount--
                _decrementGroupUnread(appName)
                return
            }
        }
    }

    function markAllRead() {
        for (var i = 0; i < _historyModel.count; i++)
            if (!_historyModel.get(i).read) _historyModel.setProperty(i, "read", true)
        for (var j = 0; j < _appGroupsModel.count; j++)
            if (_appGroupsModel.get(j).unreadCount !== 0) _appGroupsModel.setProperty(j, "unreadCount", 0)
        unreadCount = 0
    }

    function clearAll() {
        for (var k in _liveRefs) {
            try { _liveRefs[k].dismiss() } catch(e) {}
        }
        _liveRefs = {}
        for (var k2 in _imageLocks) _releaseImageLock(parseInt(k2))
        _historyModel.clear()
        _appGroupsModel.clear()
        unreadCount = 0
    }

    function clearApp(appName) {
        // Dismiss live refs for this app
        for (var i = _historyModel.count - 1; i >= 0; i--) {
            if (_historyModel.get(i).appName === appName) {
                var nid = _historyModel.get(i).notifId
                var ref = _liveRefs[nid]
                try { if (ref) ref.dismiss() } catch(e) {}
                delete _liveRefs[nid]
                _releaseImageLock(nid)
                var wasUnread = !_historyModel.get(i).read
                _historyModel.remove(i)
                if (wasUnread && unreadCount > 0) unreadCount--
            }
        }
        var gIdx = _groupIndexOf(appName)
        if (gIdx >= 0) _appGroupsModel.remove(gIdx)
    }

    // An image-path hint comes through as image://icon//abs/path, and the icon
    // provider draws Qt's pink/black "missing" checkerboard once the file is
    // gone, which Chromium-family browsers do with their /tmp copies within
    // seconds. As a plain file:// url a missing file is a load error instead,
    // and NotifIcon falls back to the app icon.
    function _imageUrl(img) {
        var m = /^image:\/\/icon\/(?:\?path=)?(\/.*)$/.exec(img)
        return m ? "file://" + m[1] : img
    }

    // ── Actions (the only sanctioned use of _liveRefs) ────────────────────
    function invokeDefault(notifId) {
        markRead(notifId)
        var ref = _liveRefs[notifId]
        try {
            if (ref) for (var i = 0; i < ref.actions.length; i++)
                if (ref.actions[i].identifier === "default") { ref.actions[i].invoke(); return true }
        } catch (e) {}
        return false
    }
    // A click on a notification, macOS style: the app's own default action
    // (its deep link: Brave opens the page, Slack the channel) and the app's
    // window brought to the front. Apps can't raise themselves under niri
    // without an activation token, so the window is focused from here; with
    // no window open (and no default action to do it) the app is launched.
    // Returns { invoked, opened } — invoked: the default action ran (the
    // notification is done), opened: something was brought up (callers
    // close the Notification Center).
    function open(notifId) {
        var row = null
        for (var i = 0; i < _historyModel.count; i++)
            if (_historyModel.get(i).notifId === notifId) { row = _historyModel.get(i); break }
        var invoked = invokeDefault(notifId)
        if (!row) return { invoked: invoked, opened: invoked }
        var e = AppsService.notifAppEntry(row.appName, row.appIcon, row.body)
        var opened = AppsService.focusApp(e, !invoked) || invoked
        return { invoked: invoked, opened: opened }
    }
    function invokeAction(notifId, actionId) {
        var ref = _liveRefs[notifId]
        try {
            if (ref) for (var i = 0; i < ref.actions.length; i++)
                if (ref.actions[i].identifier === actionId) { ref.actions[i].invoke(); break }
        } catch (e) {}
        closeNotification(notifId)
    }
    function relativeTime(ms, now) {
        var d = Math.max(0, (now || Date.now()) - ms) / 1000
        if (d < 60) return "now"
        if (d < 3600) return Math.floor(d / 60) + "m ago"
        if (d < 86400) return Math.floor(d / 3600) + "h ago"
        return Qt.formatDate(new Date(ms), "ddd d MMM")
    }
    function toggleApp(appName) { toggleAppCollapsed(appName) }

    // ── Persistence ───────────────────────────────────────────────────────
    readonly property string _storePath: Quickshell.env("HOME") + "/.local/state/aqua/notifications.json"
    property bool _restored: false

    function _snapshot() {
        var out = []
        for (var i = 0; i < Math.min(_historyModel.count, 100); i++) {
            var e = _historyModel.get(i)
            out.push({ notifId: e.notifId, timeMs: e.timeMs, urgency: e.urgency, appName: e.appName,
                       appIcon: e.appIcon, summary: e.summary, body: e.body, timeStr: e.timeStr, read: e.read })
        }
        return JSON.stringify({ history: out })
    }
    // Saved history is older than anything live, so it goes at the end. On a
    // shell reload the server re-sends notifications still open
    // (keepOnReload), and they are also in the saved file — so anything whose
    // app/summary/body is already listed is skipped, which also drops repeats
    // that earlier versions wrote into the file.
    function _key(e) { return (e.appName || "") + "\u0001" + (e.summary || "") + "\u0001" + (e.body || "") }
    function _restore(text) {
        try {
            var j = JSON.parse(text)
            var h = j.history || []
            var seen = {}, liveRow = {}
            for (var k = 0; k < _historyModel.count; k++) { var lk = _key(_historyModel.get(k)); seen[lk] = true; liveRow[lk] = k }
            for (var i = 0; i < h.length; i++) {
                var e = h[i]
                var key = _key(e)
                // A re-sent live notification keeps the time it first arrived.
                if (liveRow[key] !== undefined && e.timeMs && e.timeMs < _historyModel.get(liveRow[key]).timeMs) {
                    _historyModel.setProperty(liveRow[key], "timeMs", e.timeMs)
                    _historyModel.setProperty(liveRow[key], "timeStr", e.timeStr || "")
                    delete liveRow[key]
                }
                if (seen[key]) continue
                seen[key] = true
                var d = {
                    notifId: -1 - i, timeMs: e.timeMs || Date.now(), urgency: e.urgency || 1,
                    appName: e.appName || "Unknown", appIcon: e.appIcon || "", image: "",
                    summary: e.summary || "", body: e.body || "", timeStr: e.timeStr || "",
                    actionsJson: "[]", hasDefault: false, read: true, dismissed: true
                }
                _historyModel.append(d)
                var g = _groupIndexOf(d.appName)
                if (g < 0) _appGroupsModel.append({ appName: d.appName, appIcon: d.appIcon, count: 1, unreadCount: 0,
                                                    collapsed: true })
                else _appGroupsModel.setProperty(g, "count", _appGroupsModel.get(g).count + 1)
            }
        } catch (e) { console.warn("NotifService: could not restore history —", e) }
    }

    Process { running: true; command: ["mkdir", "-p", Quickshell.env("HOME") + "/.local/state/aqua"] }
    FileView {
        id: store
        path: Settings.notifications.persist && !Demo.enabled ? root._storePath : ""
        printErrors: false
        atomicWrites: true
        onLoaded: { if (!root._restored) { root._restored = true; root._restore(text()) } }
        onLoadFailed: root._restored = true
    }
    Timer {
        id: saveTimer
        interval: 1500
        onTriggered: if (Settings.notifications.persist && root._restored && !Demo.enabled) store.setText(root._snapshot())
    }
    Connections {
        target: _historyModel
        function onCountChanged() { saveTimer.restart() }
    }
    onUnreadCountChanged: saveTimer.restart()

    // ── Demo mode ─────────────────────────────────────────────────────────
    // History seeded from Demo; `demoPush()` (IPC `demo notify`) delivers the
    // next scripted notification as if it had just arrived: banner, island,
    // unread count. None of it is saved.
    function demoPush() {
        if (!Demo.enabled) return
        var n = Demo.nextPush()
        var data = {
            notifId: -2000 - _demoCount++, timeMs: Date.now(), urgency: 1, appName: n.app, appIcon: n.icon,
            image: "", summary: n.summary, body: n.body, timeStr: Qt.formatTime(new Date(), "h:mm ap"),
            actionsJson: "[]", hasDefault: false, read: false, dismissed: false
        }
        if (!dnd) root.toastRequested(data)
        _historyModel.insert(0, data)
        unreadCount++
        var g = _groupIndexOf(data.appName)
        if (g >= 0) _appGroupsModel.remove(g)
        var same = 0, unread = 0
        for (var i = 0; i < _historyModel.count; i++) {
            var e = _historyModel.get(i)
            if (e.appName === data.appName) { same++; if (!e.read) unread++ }
        }
        _appGroupsModel.insert(0, { appName: data.appName, appIcon: data.appIcon, count: same,
                                    unreadCount: unread, collapsed: true })
    }
    property int _demoCount: 0
    Component.onCompleted: {
        if (!Demo.enabled) return
        _restored = true
        var rows = Demo.notifications()
        for (var i = 0; i < rows.length; i++) {
            var d = rows[i]
            _historyModel.append(d)
            if (!d.read) unreadCount++
            var g = _groupIndexOf(d.appName)
            if (g < 0) _appGroupsModel.append({ appName: d.appName, appIcon: d.appIcon, count: 1,
                                                unreadCount: d.read ? 0 : 1, collapsed: true })
            else {
                _appGroupsModel.setProperty(g, "count", _appGroupsModel.get(g).count + 1)
                if (!d.read) _appGroupsModel.setProperty(g, "unreadCount", _appGroupsModel.get(g).unreadCount + 1)
            }
        }
    }

    // ── Reactive views ────────────────────────────────────────────────────
    // Bumped on any history change so JS-array views (per-app lists in the
    // Notification Center) re-evaluate: `itemsFor(app, NotifService.revision)`.
    property int revision: 0
    // Bumped once per event-loop turn, not per row: markAllRead, clearApp and
    // the history restore change dozens of rows in a row, and a bump per row
    // re-ran every group's itemsFor (and rebuilt its cards) that many times —
    // seconds of freeze opening the center with a big group expanded.
    function _bumpRevision() { Qt.callLater(root._doBumpRevision) }
    function _doBumpRevision() { root.revision++ }
    Connections {
        target: _historyModel
        function onRowsInserted() { root._bumpRevision() }
        function onRowsRemoved() { root._bumpRevision() }
        function onDataChanged() { root._bumpRevision() }
        function onModelReset() { root._bumpRevision() }
    }
    function itemsFor(appName, _rev) {
        var out = []
        for (var i = 0; i < _historyModel.count; i++) {
            var e = _historyModel.get(i)
            if (e.appName === appName) out.push({
                notifId: e.notifId, timeMs: e.timeMs, urgency: e.urgency, appName: e.appName, appIcon: e.appIcon,
                image: e.image, summary: e.summary, body: e.body, actions: JSON.parse(e.actionsJson || "[]"),
                hasDefault: e.hasDefault, read: e.read, dismissed: e.dismissed
            })
        }
        return out
    }
}
