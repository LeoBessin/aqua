// shell.qml — aqua entry point. Run with `qs -c aqua`.
//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import qs.bar
import qs.popovers
import qs.island
import qs.notifications
import qs.dock
import qs.launcher
import qs.lumen
import qs.panels.totp
import qs.settings
import qs.wallpaper

ShellRoot {
    id: root

    FontLoader {
        source: "/usr/share/fonts/ttf-material-symbols-variable/MaterialSymbolsRounded[FILL,GRAD,opsz,wght].ttf"
    }

    // Instantiate services that must run even when nothing displays them.
    readonly property var _eager: [ThemeEngine, NightShiftService, NotifService, CaffeineState]

    function screenFor(name, cb) {
        for (var i = 0; i < Quickshell.screens.length; i++)
            if (Quickshell.screens[i].name === name) { cb(Quickshell.screens[i]); return }
        CompositorService.withFocusedScreen(cb)
    }

    // ── IPC (kept compatible with the old bar's targets) ──────────────────
    IpcHandler {
        target: "notifications"
        function toggle(monitor: string): void { root.screenFor(monitor, s => NotifService.toggleCenter(s)) }
        function dnd(): void { NotifService.toggleDnd() }
        function clear(): void { NotifService.clearAll() }
        function clearApp(app: string): void { NotifService.clearApp(app) }
    }
    IpcHandler {
        target: "control"
        function toggle(monitor: string): void {
            root.screenFor(monitor, s => ShellState.togglePopover("control", s, s.width - 120))
        }
    }
    IpcHandler {
        target: "launcher"
        function open(mode: string): void { CompositorService.withFocusedScreen(s => LauncherState.open(mode || "app", s)) }
    }
    IpcHandler {
        target: "totp"
        function toggle(monitor: string): void { root.screenFor(monitor, s => TotpVaultState.togglePanel(s)) }
    }
    IpcHandler {
        target: "ai"
        // Lumen (lumen/LumenWindow.qml). `monitor` is ignored: it is a normal window.
        function toggle(monitor: string): void { ShellState.toggleLumen("") }
        // page: chat | translate | define
        function open(page: string): void { ShellState.openLumen(page) }
        // Pre-filled pages, e.g. bind a key to: ai translate "$(wl-paste -p)"
        function ask(text: string): void { ShellState.askLumen("chat", text) }
        function translate(text: string): void { ShellState.askLumen("translate", text) }
        function define(word: string): void { ShellState.askLumen("define", word) }
    }
    IpcHandler {
        target: "workspaces"
        function open(): void { CompositorService.toggleOverview() }
    }
    IpcHandler {
        target: "settings"
        function open(page: string): void { ShellState.openSettings(page) }
        function close(): void { ShellState.settingsOpen = false }
    }
    IpcHandler {
        target: "wallpaper"
        function set(path: string): void { WallpaperService.set(path) }
        function next(): void { WallpaperService.next(false) }
        function random(): void { WallpaperService.next(true) }
        // The quick picker (wallpaper/WallpaperPicker.qml) on the focused screen.
        function picker(): void { CompositorService.withFocusedScreen(s => ShellState.toggleWallpicker(s)) }
    }
    IpcHandler {
        target: "theme"
        function apply(): void { ThemeEngine.regenerate() }
        function mode(m: string): void { Settings.appearance.mode = m }
        function toggleDark(): void { Settings.appearance.mode = Appearance.dark ? "light" : "dark" }
    }
    IpcHandler {
        // Hardware keys call these after adjusting, so the Dynamic Island shows
        // the level even when the key changed nothing (at 0% or 100%).
        target: "osd"
        function brightness(): void { BrightnessService.showOsd() }
        function volume(): void { VolumeService.volumeAdjusted() }
    }
    IpcHandler {
        target: "caffeine"
        // minutes ≤ 0: until turned off.
        function toggle(minutes: int): void {
            if (CaffeineState.active) CaffeineState.deactivate()
            else if (minutes > 0) CaffeineState.activateFor(minutes)
            else CaffeineState.activateIndefinite()
        }
    }
    IpcHandler {
        target: "updates"
        function check(): void { UpdateService.runCheck() }
    }
    IpcHandler {
        target: "island"
        // Open the island's expanded view for an activity kind ("" = primary).
        function expand(kind: string): void { IslandState.expand(kind) }
        function collapse(): void { IslandState.expanded = false }
    }
    IpcHandler {
        target: "shelf"
        // Put a file (absolute path) or text on the island's Shelf.
        function add(path: string): void { path.startsWith("/") ? IslandState.addUrls([IslandState.uri(path)]) : IslandState.addText(path) }
        function open(): void { if (IslandState.shelf.length) IslandState.expanded = true }
        // Download an image from the web straight onto the Shelf.
        function fetch(url: string): void { IslandState.download(url) }
        // Feed a drop description as JSON ({ urls, html, text }), exactly what the
        // island's drop target produces — for scripts and testing.
        function drop(json: string): void {
            var d = JSON.parse(json)
            IslandState.addDrop({ urls: d.urls || [], html: d.html || "", text: d.text || "", image: null })
        }
        function clear(): void { IslandState.clearShelf() }
        function copy(): void { IslandState.copyAll() }
    }
    IpcHandler {
        // Demo mode only (AQUA_DEMO=1); does nothing otherwise.
        target: "demo"
        function notify(): void { NotifService.demoPush() }
        function next(): void { if (Demo.enabled) Demo.player.next() }
    }
    IpcHandler {
        target: "shell"
        function closeAll(): void { ShellState.closeAll() }
        function reload(): void { PowerService.reloadShell() }
        // Open any bar popover by name (system, weather, battery, network, sound, …).
        function popover(name: string): void {
            CompositorService.withFocusedScreen(s => ShellState.togglePopover(name, s, s.width / 2))
        }
    }

    // ── Surfaces ──────────────────────────────────────────────────────────
    Variants {
        model: Settings.bar.allScreens ? Quickshell.screens : [CompositorService.focusedScreen || Quickshell.screens[0]]
        MenuBar {}
    }
    Variants {
        model: Quickshell.screens
        PopoverHost {}
    }
    Variants {
        model: Quickshell.screens
        DynamicIsland {}
    }
    Variants {
        model: Quickshell.screens
        Banners {}
    }
    Variants {
        model: Quickshell.screens
        Dock {}
    }
    Variants {
        model: Quickshell.screens
        Spotlight {}
    }
    Variants {
        model: Quickshell.screens
        VaultPopover {}
    }
    SettingsWindow {}
    Variants {
        model: Quickshell.screens
        WallpaperPicker {}
    }
    LumenWindow {}
}
