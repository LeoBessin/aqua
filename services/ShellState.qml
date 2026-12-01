pragma Singleton
// ShellState.qml — which transient surface is open, and where.
//
// Popovers (bar menus, Control Center, Notification Center, weather, calendar…)
// are mutually exclusive, like macOS menus: opening one closes the others.
// `anchorX` is the global x centre of the bar item that opened it, used to
// position anchored popovers. Panels (AI, TOTP) and Spotlight keep their own
// state singletons but are closed through closeAll() too.
import QtQuick
import Quickshell

Singleton {
    id: root

    property string popover: ""        // "" when none
    property var popoverScreen: null
    property real anchorX: 0
    property var popoverData: null     // e.g. the tray item for a tray menu

    property bool settingsOpen: false
    property string settingsPage: "appearance"
    property bool launchpadOpen: false
    property var launchpadScreen: null

    // Lumen, the AI / Translate / Define window (lumen/LumenWindow.qml).
    property bool lumenOpen: false
    property string lumenPage: "chat"          // chat | translate | define
    function openLumen(page) {
        closeAll()
        if (page) lumenPage = page
        lumenOpen = true
    }
    // Open a page pre-filled (IPC `ai ask|translate|define <text>`): the page
    // reacts to the serial changing.
    property string lumenInput: ""
    property int lumenInputSerial: 0
    function askLumen(page, text) {
        openLumen(page)
        lumenInput = text
        lumenInputSerial++
    }
    function toggleLumen(page) {
        if (lumenOpen && (!page || page === lumenPage)) lumenOpen = false
        else openLumen(page)
    }

    // Quick wallpaper picker (wallpaper/WallpaperPicker.qml).
    property bool wallpickerOpen: false
    property var wallpickerScreen: null
    function openWallpicker(screen) {
        closeAll()
        wallpickerScreen = screen
        wallpickerOpen = true
    }
    function toggleWallpicker(screen) {
        if (wallpickerOpen) wallpickerOpen = false
        else openWallpicker(screen)
    }

    signal closeRequested              // panels with their own state listen to this

    function isOpen(name, screen) {
        return popover === name && (!screen || !popoverScreen || popoverScreen.name === screen.name)
    }
    function openPopover(name, screen, anchorX, data) {
        closeAll()
        root.popoverScreen = screen
        root.anchorX = anchorX || 0
        root.popoverData = data === undefined ? null : data
        root.popover = name
    }
    function togglePopover(name, screen, anchorX, data) {
        if (isOpen(name, screen)) closePopover()
        else openPopover(name, screen, anchorX, data)
    }
    function closePopover() { popover = ""; popoverData = null }
    function closeAll() {
        closePopover()
        launchpadOpen = false
        wallpickerOpen = false
        closeRequested()
    }
    function openSettings(page) {
        closeAll()
        if (page) settingsPage = page
        settingsOpen = true
    }
}
