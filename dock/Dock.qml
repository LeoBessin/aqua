// Dock.qml — the macOS Dock, one per screen.
//
// Pinned apps (Settings.dock.pinned, desktop ids) then running apps that are not
// pinned (niri windows grouped by app id), a separator and Launchpad. Hover
// magnifies by distance to the cursor; the name floats above the hovered icon.
// Click: launch, focus the app's latest window, or — if it already has focus —
// cycle its windows. Middle click opens a new instance; right click the menu.
//
// Auto-hide: the dock slides off the bottom edge and a thin strip along the edge
// brings it back (see `hit` for the input region).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.config
import qs.services
import qs.components

PanelWindow {
    id: root
    required property var modelData
    screen: modelData

    readonly property int size: Settings.dock.iconSize
    readonly property real mag: Settings.dock.magnification
    readonly property int pad: 7
    readonly property int barH: size + pad * 2
    readonly property real bounceH: size * 0.45      // how high a launching icon jumps
    readonly property bool menuOpen: ShellState.isOpen("menu", screen) && ShellState.popoverData && ShellState.popoverData.fromDock
    readonly property bool revealed: !Settings.dock.autoHide || stick || menuOpen || pinTimer.running
    // Stays true for a moment after the pointer leaves, so brushing past the
    // edge doesn't flicker the dock.
    property bool stick: false
    // Pointer x in window coordinates while over the dock, -1000 otherwise.
    property real mouseX: -1000
    readonly property bool magnifying: mouseX > -500

    // Resting (unmagnified) layout, computed rather than measured: magnification
    // is driven by the distance to each icon's *resting* centre, so icons
    // growing and the dock widening can never feed back into the effect.
    readonly property int sepIndex: items.length > pinnedCount ? pinnedCount - 1 : -1
    readonly property real itemsRestW: items.length > 0 ? items.length * (size + 4) - 4 + (sepIndex >= 0 ? 9 : 0) : 0
    readonly property real launchpadRestX: Settings.dock.showLaunchpad ? itemsRestW + (items.length > 0 ? 4 : 0) + 1 + 4 : 0
    readonly property real restRowW: Settings.dock.showLaunchpad ? launchpadRestX + size : itemsRestW
    readonly property real restLeft: (width - restRowW) / 2
    function restX(i) { return i * (size + 4) + (sepIndex >= 0 && i > sepIndex ? 9 : 0) }

    anchors { bottom: true; left: true; right: true }
    implicitHeight: barH + size * (mag - 1) + bounceH + 44      // room for magnification, the launch bounce and the name label
    exclusiveZone: Settings.dock.autoHide ? 0 : barH + 8
    color: "transparent"
    surfaceFormat.opaque: false
    visible: Settings.dock.enabled
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "aqua-dock"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // One input region: a 3px strip on the edge while hidden; while shown, the
    // dock plus the gap under it plus the magnification band above it, so the
    // pointer at the very bottom edge never falls out of it (which used to
    // hide the dock, re-trigger the strip, and loop).
    mask: Region { item: hit }
    BackgroundEffect.blurRegion: Region { item: root.revealed ? bg : null; radius: Appearance.radiusXl }

    // Briefly show the dock on launch so it can be found.
    Timer { id: pinTimer; interval: 2500; running: true }

    // ── Model ─────────────────────────────────────────────────────────────
    function _entryId(appId) { var e = AppsService.entry(appId); return e ? e.id : appId }
    readonly property var items: {
        var pinned = Settings.dock.pinned || []
        var wins = CompositorService.windows
        var byId = {}
        for (var i = 0; i < wins.length; i++) {
            var id = _entryId(wins[i].app_id)
            ;(byId[id] = byId[id] || []).push(wins[i])
        }
        var out = []
        for (var p = 0; p < pinned.length; p++) {
            var e = DesktopEntries.byId(pinned[p])
            if (!e) continue
            out.push({ id: pinned[p], entry: e, windows: (byId[pinned[p]] || []).sort((a, b) => b.focus_ts - a.focus_ts), pinned: true })
            delete byId[pinned[p]]
        }
        if (Settings.dock.showRunning) {
            var rest = Object.keys(byId).sort()
            for (var r = 0; r < rest.length; r++) {
                var ws = byId[rest[r]].sort((a, b) => b.focus_ts - a.focus_ts)
                out.push({ id: rest[r], entry: AppsService.entry(ws[0].app_id), appId: ws[0].app_id, windows: ws, pinned: false })
            }
        }
        return out
    }
    readonly property int pinnedCount: items.filter(i => i.pinned).length
    // The Repeater gets only the ids, through a ScriptModel, so a window opening,
    // closing or taking focus doesn't destroy and rebuild every icon (a plain JS
    // array model recreates all delegates on any change). Each icon looks its
    // live entry up here instead.
    readonly property var itemIds: items.map(i => i.id)
    readonly property var itemMap: {
        var m = {}
        for (var i = 0; i < items.length; i++) m[items[i].id] = items[i]
        return m
    }

    function activate(it) {
        if (it.windows.length === 0) { AppsService.launch(it.entry); return true }
        var f = CompositorService.focusedWindow
        var idx = f ? it.windows.findIndex(w => w.id === f.id) : -1
        // Focused already → cycle to the least recently used of its windows.
        var target = idx >= 0 && it.windows.length > 1 ? it.windows[it.windows.length - 1] : it.windows[0]
        CompositorService.focusWindow(target.id)
        return false
    }
    function setPinned(id, on) {
        var p = (Settings.dock.pinned || []).filter(x => x !== id)
        if (on) p.push(id)
        Settings.dock.pinned = p
    }
    function movePinned(id, delta) {
        var p = (Settings.dock.pinned || []).slice()
        var i = p.indexOf(id), j = i + delta
        if (i < 0 || j < 0 || j >= p.length) return
        p.splice(j, 0, p.splice(i, 1)[0])
        Settings.dock.pinned = p
    }
    function menuFor(it, x) {
        var items = [{ label: it.entry ? it.entry.name : it.id, enabled: false }, { separator: true }]
        if (it.windows.length > 0) {
            it.windows.slice(0, 8).forEach(w => items.push({ label: w.title || "Window", icon: "select_window", action: () => CompositorService.focusWindow(w.id) }))
            items.push({ separator: true })
        }
        if (it.entry) {
            items.push({ label: "New Window", icon: "add", action: () => AppsService.launch(it.entry) })
            ;(it.entry.actions || []).forEach(a => items.push({ label: a.name, icon: "chevron_right", action: () => a.execute() }))
            items.push({ separator: true })
            items.push({ label: it.pinned ? "Remove from Dock" : "Keep in Dock", icon: it.pinned ? "keep_off" : "keep",
                         action: () => root.setPinned(it.entry.id, !it.pinned) })
            if (it.pinned) {
                items.push({ label: "Move Left", icon: "arrow_back", action: () => root.movePinned(it.id, -1) })
                items.push({ label: "Move Right", icon: "arrow_forward", action: () => root.movePinned(it.id, 1) })
            }
        }
        if (it.windows.length > 0) {
            items.push({ separator: true })
            items.push({ label: it.windows.length > 1 ? "Quit (" + it.windows.length + " windows)" : "Quit", icon: "close",
                         destructive: true, action: () => it.windows.forEach(w => CompositorService.closeWindow(w.id)) })
        }
        ShellState.openPopover("menu", root.screen, x, {
            items: items, placement: "bottom", fromDock: true,
            bottomOffset: Settings.dock.autoHide ? root.barH + 10 : 8
        })
    }

    // Full-window parent of the input area and the dock: as their parent it gets
    // hover from both, i.e. "pointer anywhere inside the input region".
    Item {
        id: zone
        anchors.fill: parent
        HoverHandler {
            id: zoneHover
            onHoveredChanged: {
                if (hovered) { unstick.stop(); root.stick = true }
                else { root.mouseX = -1000; unstick.restart() }
            }
            onPointChanged: if (hovered) root.mouseX = point.position.x
        }
    }
    Item {
        id: hit
        parent: zone
        anchors.bottom: parent.bottom
        x: root.restLeft - root.pad - root.size
        width: Math.max(300, root.restRowW + root.pad * 2 + root.size * 2)
        height: root.revealed ? root.barH + 6 + root.size * (root.mag - 1) + 12 : 3
    }
    Timer { id: unstick; interval: 450; onTriggered: root.stick = false }

    // ── Dock ──────────────────────────────────────────────────────────────
    WallpaperBackdrop {
        id: wall
        screen: root.modelData
        active: Appearance.liquidGlass && !Settings.dock.autoHide
    }
    GlassRect {
        id: bg
        parent: zone
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height - height - (root.revealed ? 6 : -height - 4)
        Behavior on y { NumberAnimation { duration: Appearance.durSlow; easing.type: Appearance.easingEmph } }
        width: row.width + root.pad * 2
        height: root.barH
        radius: Appearance.radiusXl
        color: Appearance.glassClear
        // A dock that reserves its space only ever has the wallpaper behind it:
        // refract that. An auto-hiding one floats over windows: lens over the blur.
        backdrop: Settings.dock.autoHide ? null : wall
        screenPos: Qt.point(zone.x + x, root.modelData.height - root.height + zone.y + y)
        Behavior on width { enabled: !root.magnifying; NumberAnimation { duration: Appearance.durMed; easing.type: Appearance.easing } }

        Row {
            id: row
            x: root.pad
            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.pad
            spacing: 4

            Repeater {
                model: ScriptModel { values: root.itemIds }
                delegate: DockIcon {
                    required property string modelData
                    required property int index
                    item: root.itemMap[modelData] || ({ id: modelData, windows: [], pinned: false })
                    restX: root.restX(index)
                    showSeparator: index === root.pinnedCount - 1 && root.items.length > root.pinnedCount
                }
            }
            Rectangle {
                visible: Settings.dock.showLaunchpad
                width: 1
                height: root.size * 0.8
                anchors.bottom: parent.bottom
                anchors.bottomMargin: root.size * 0.1
                color: Appearance.separator
            }
            DockIcon {
                visible: Settings.dock.showLaunchpad
                restX: root.launchpadRestX
                item: ({ id: "launchpad", launchpad: true, windows: [], pinned: true })
            }
        }
    }

    // ── One icon ──────────────────────────────────────────────────────────
    component DockIcon: Item {
        id: di
        property var item
        property bool showSeparator: false
        property real restX: 0
        readonly property real center: root.restLeft + restX + root.size / 2      // window coordinates
        readonly property real dist: Math.abs(root.mouseX - center)
        readonly property real k: !root.magnifying ? 0 : Math.max(0, 1 - dist / (root.size * 2.6))
        readonly property real scaleF: 1 + (root.mag - 1) * (1 - Math.cos(k * Math.PI)) / 2
        readonly property bool running: item && item.windows && item.windows.length > 0
        readonly property bool focused: running && CompositorService.focusedWindow && item.windows.some(w => w.id === CompositorService.focusedWindow.id)
        property real bounce: 0

        width: root.size * scaleF + (showSeparator ? 9 : 0)
        height: root.size
        Behavior on width { enabled: !root.magnifying; NumberAnimation { duration: Appearance.durMed } }

        Item {
            id: iconBox
            width: root.size * di.scaleF
            height: width
            anchors.bottom: parent.bottom
            anchors.bottomMargin: di.bounce
            Behavior on width { enabled: !root.magnifying; NumberAnimation { duration: Appearance.durMed } }

            // Rendered once at the fully magnified size and scaled on the GPU:
            // resizing an IconImage re-rasterizes its SVG, which on every
            // pointer move (WhiteSur's icons are heavy) made the dock lag.
            IconImage {
                readonly property real full: root.size * root.mag
                implicitSize: full
                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                transformOrigin: Item.Bottom
                scale: iconBox.width / full
                visible: !di.item.launchpad
                source: di.item.entry ? AppsService.iconFor(di.item.entry) : AppsService.icon(di.item.appId || di.item.id)
                mipmap: true
            }
            // Same as the app icons: drawn at full size and scaled. A font glyph
            // whose pixel size changes every frame gets a new glyph cache per
            // size, which grew the shell by gigabytes while hovering the dock.
            Rectangle {
                readonly property real full: root.size * root.mag
                visible: !!di.item.launchpad
                width: full * 0.88
                height: width
                anchors.bottom: parent.bottom
                anchors.bottomMargin: parent.width * 0.06
                anchors.horizontalCenter: parent.horizontalCenter
                transformOrigin: Item.Bottom
                scale: iconBox.width / full
                radius: width * 0.24
                gradient: Gradient {
                    GradientStop { position: 0; color: "#5e5ce6" }
                    GradientStop { position: 1; color: "#bf5af2" }
                }
                Icon { anchors.centerIn: parent; name: "apps"; fill: 1; size: Math.round(parent.full * 0.55); color: "#ffffff" }
            }
            opacity: ma.pressed ? 0.7 : 1
        }
        // running indicator
        Rectangle {
            visible: di.running
            width: 4; height: 4; radius: 2
            anchors.horizontalCenter: iconBox.horizontalCenter
            anchors.top: parent.bottom
            anchors.topMargin: 1
            color: Appearance.fg
            opacity: di.focused ? 1 : 0.55
        }
        // separator after the last pinned app
        Rectangle {
            visible: di.showSeparator
            anchors.right: parent.right
            anchors.rightMargin: 2
            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.size * 0.1
            width: 1
            height: root.size * 0.8
            color: Appearance.separator
        }
        // name tooltip
        Rectangle {
            visible: ma.containsMouse
            anchors.horizontalCenter: iconBox.horizontalCenter
            anchors.bottom: iconBox.top
            anchors.bottomMargin: 10
            width: tip.implicitWidth + 20
            height: tip.implicitHeight + 8
            radius: height / 2
            color: Appearance.glassStrong
            border.width: 1
            border.color: Appearance.separator
            Label {
                id: tip
                anchors.centerIn: parent
                text: di.item.launchpad ? "Launchpad" : di.item.entry ? di.item.entry.name : AppsService.name(di.item.appId || di.item.id)
                font.pixelSize: Appearance.fsSmall
            }
        }
        SequentialAnimation {
            id: bounceAnim
            loops: 2
            NumberAnimation { target: di; property: "bounce"; to: root.bounceH; duration: 220; easing.type: Easing.OutQuad }
            NumberAnimation { target: di; property: "bounce"; to: 0; duration: 260; easing.type: Easing.OutBounce }
        }
        MouseArea {
            id: ma
            anchors.fill: iconBox
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onClicked: (m) => {
                if (di.item.launchpad) {
                    if (m.button === Qt.LeftButton) LauncherState.open("launchpad", root.screen)
                    return
                }
                if (m.button === Qt.RightButton) root.menuFor(di.item, di.mapToItem(null, di.width / 2, 0).x)
                else if (m.button === Qt.MiddleButton) { AppsService.launch(di.item.entry); bounceAnim.restart() }
                else if (root.activate(di.item)) bounceAnim.restart()
            }
        }
    }
}
