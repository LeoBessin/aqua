pragma Singleton
// AppsService.qml — desktop-entry lookups: app id → name/icon/entry, launching.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Singleton {
    id: root

    readonly property var list: DesktopEntries.applications.values
        .filter(e => !e.noDisplay)
        .sort((a, b) => a.name.localeCompare(b.name))

    // Niri reports app_id; most map 1:1 to a desktop id, the rest (Electron
    // apps, flatpaks) are found by DesktopEntries' StartupWMClass heuristic.
    function entry(appId) {
        if (!appId) return null
        return DesktopEntries.byId(appId) || DesktopEntries.heuristicLookup(appId)
    }
    // Notifications name their app loosely: a display name ("Brave", "Orca"),
    // a binary name ("blueman") or an app_icon that is only sometimes a
    // desktop id. Exact ids first, then the entry's display name, then the
    // shortest id starting with the name (blueman → blueman-manager, whose
    // icon is "blueman", wins over blueman-adapters).
    function notifEntry(appName, appIcon) {
        var lower = (appName || "").toLowerCase()
        var dashed = lower.replace(/ /g, "-")
        var ids = [appIcon, dashed]
        for (var i = 0; i < ids.length; i++)
            if (ids[i] && !ids[i].startsWith("/") && ids[i].indexOf("://") < 0) {
                var e = DesktopEntries.byId(ids[i])
                if (e) return e
            }
        if (!lower) return null
        var all = root.list
        var best = null
        for (var j = 0; j < all.length; j++) {
            var a = all[j]
            if (a.name.toLowerCase() === lower) return a
            var id = a.id.toLowerCase()
            if (!id.startsWith(dashed + "-") && !id.startsWith(dashed + ".")) continue
            if (!best || (a.icon === dashed) > (best.icon === dashed)
                      || ((a.icon === dashed) === (best.icon === dashed) && a.id.length < best.id.length))
                best = a
        }
        return best
    }
    // Chromium-family browsers send web-app (PWA) notifications as the browser
    // itself; the only trace of the site is the origin link they put at the
    // top of the body. Find the installed web app (its desktop entry has a
    // crx_ StartupWMClass) whose name words all appear in that host:
    // workplace.zoho.eu → "Zoho Workplace", music.apple.com → "Apple Music".
    readonly property var browserNames: ["brave", "google chrome", "chrome", "chromium",
                                         "microsoft edge", "vivaldi", "opera"]
    function webAppFor(appName, body) {
        if (browserNames.indexOf((appName || "").toLowerCase()) < 0) return null
        var m = /href="https?:\/\/([^\/":]+)/.exec(body || "")
        if (!m) return null
        var host = m[1].toLowerCase()
        var all = root.list
        var best = null, bestScore = 0
        for (var i = 0; i < all.length; i++) {
            var a = all[i]
            if (!(a.startupClass || "").startsWith("crx_")) continue
            var words = a.name.toLowerCase().split(/[^a-z0-9]+/).filter(w => w.length > 1)
            if (words.length === 0 || !words.every(w => host.indexOf(w) >= 0)) continue
            if (words.length > bestScore) { best = a; bestScore = words.length }
        }
        return best
    }
    // The icon a notification card draws (see notifications/NotifIcon.qml):
    // the web app's or the sending app's desktop-entry icon, else the theme
    // icon named by app_icon, else "". Cached per app/icon/site: the lookups
    // scan every entry, and an expanded Notification Center asks once per
    // card (~100 cards took 3 s to open uncached). The cache is dropped when
    // the entries or the Orca live icon change.
    property var _notifIconCache: ({})
    onListChanged: _notifIconCache = {}
    onOrcaIconChanged: _notifIconCache = {}
    function notifIcon(appName, appIcon, body) {
        var hm = /href="https?:\/\/([^\/":]+)/.exec(body || "")
        var key = (appName || "") + "\u0001" + (appIcon || "") + "\u0001" + (hm ? hm[1] : "")
        var hit = _notifIconCache[key]
        if (hit !== undefined) return hit
        var src = _resolveNotifIcon(appName, appIcon, body)
        _notifIconCache[key] = src
        return src
    }
    function _resolveNotifIcon(appName, appIcon, body) {
        var e = notifAppEntry(appName, appIcon, body)
        if (e && e.icon) {
            var live = liveIcon(e.id, "")
            if (live) return live
            var p = Quickshell.iconPath(e.icon, true)
            if (p) return p
        }
        if (appIcon === "" || appIcon.startsWith("/") || appIcon.startsWith("file://")) return ""
        if (appIcon.startsWith("image://")) return appIcon
        return Quickshell.iconPath(appIcon, true)
    }
    // The desktop entry a notification belongs to (web app first, see above).
    function notifAppEntry(appName, appIcon, body) {
        appIcon = appIcon || ""
        var isUrl = appIcon.startsWith("/") || appIcon.indexOf("://") >= 0
        return webAppFor(appName, body) || notifEntry(appName, isUrl ? "" : appIcon)
    }
    // Focus the most recently used window of entry `e`, matching niri's app_id
    // against the entry id (PWAs: brave-<id>-Default), its StartupWMClass
    // (stably-orca → orca) or whatever entry the app_id resolves to. With no
    // window and `launchIfNone`, launch the app. Returns whether it did either.
    function focusApp(e, launchIfNone) {
        if (!e) return false
        var id = e.id.toLowerCase(), cls = (e.startupClass || "").toLowerCase()
        var best = null
        var wins = CompositorService.windows
        for (var i = 0; i < wins.length; i++) {
            var w = wins[i], a = (w.app_id || "").toLowerCase()
            var match = a === id || (cls !== "" && a === cls)
            if (!match) { var we = entry(w.app_id); match = !!we && we.id === e.id }
            if (match && (!best || w.focus_ts > best.focus_ts)) best = w
        }
        if (best) { CompositorService.focusWindow(best.id); return true }
        if (launchIfNone) { launch(e); return true }
        return false
    }
    function name(appId) {
        var e = entry(appId)
        if (e) return e.name
        if (!appId) return ""
        var tail = appId.split(".").pop()
        return tail.charAt(0).toUpperCase() + tail.slice(1)
    }
    function icon(appId) {
        var e = entry(appId)
        var live = liveIcon(e ? e.id : appId, appId)
        if (live) return live
        return Quickshell.iconPath(e && e.icon ? e.icon : (appId || "application-x-executable"), "application-x-executable")
    }
    function iconFor(e) {
        var live = liveIcon(e ? e.id : "", "")
        if (live) return live
        return Quickshell.iconPath(e && e.icon ? e.icon : "application-x-executable", "application-x-executable")
    }
    function launch(e) {
        if (!e) return
        if (e.runInTerminal)
            Quickshell.execDetached([Settings.tools.terminal, "-e"].concat(e.command))
        else
            e.execute()
    }
    function launchId(appId) { launch(entry(appId)) }

    // ── Live app icons ────────────────────────────────────────────────────
    // Orca swaps its own app icon from inside the app, but on Wayland that
    // only reaches its own windows (Electron's window.setIcon): the desktop
    // entry keeps naming the packaged logo, so the Dock, Spotlight and
    // Launchpad would all keep drawing the old one. The picked image is
    // stored at <userData>/app-icon/custom.png, so draw that file instead
    // whenever it is there. Orca only writes it for the "custom" choice and
    // deletes it when the icon is removed; the built-in alternatives live
    // inside app.asar and are not readable from here, so those still fall
    // back to the desktop entry.
    readonly property var orcaIds: ["stably-orca", "orca"]
    readonly property string orcaIconFile: (Quickshell.env("HOME") || "") + "/.config/orca/app-icon/custom.png"
    property bool orcaIconExists: false
    // Qt caches pixmaps by url, so a re-imported icon needs a url it has not
    // seen before; the query is dropped when the file is actually opened.
    property int orcaIconRev: 0
    readonly property string orcaIcon: orcaIconExists
        ? "file://" + orcaIconFile + "?v=" + orcaIconRev
        : ""

    // "" for everything that has no live icon, so callers fall through to
    // Quickshell.iconPath. `appId` is the compositor's id, `entryId` the
    // desktop id it resolved to (either may be empty).
    function liveIcon(entryId, appId) {
        if (orcaIcon && (orcaIds.indexOf(entryId) >= 0 || orcaIds.indexOf(appId) >= 0))
            return orcaIcon
        return ""
    }

    // Contents are never read: the FileView is only here for its watch, which
    // covers the directory too, so a first-ever import (file created) also
    // lands. `test` then tells existence from a plain modification.
    FileView {
        path: root.orcaIconFile
        watchChanges: true
        printErrors: false
        onFileChanged: orcaIconProbe.running = true
    }
    Process {
        id: orcaIconProbe
        command: ["test", "-f", root.orcaIconFile]
        onExited: (code) => {
            root.orcaIconRev++
            root.orcaIconExists = code === 0
        }
    }
    Component.onCompleted: orcaIconProbe.running = true
}
