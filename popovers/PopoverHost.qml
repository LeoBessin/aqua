// PopoverHost.qml — one per screen; renders whichever ShellState popover is
// open on that screen.
//
// The window sits *below* the menu bar (it honours the bar's exclusive zone),
// so the bar stays clickable while a popover is open: clicking another item
// switches menus directly, like macOS. Clicking anywhere else closes it.
// Only the card is blurred (BackgroundEffect.blurRegion) — see the layer rule
// note in contrib/niri/aqua.kdl.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.components

PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    // name → component file (relative to the aqua root)
    readonly property var registry: ({
        "system":        "popovers/SystemMenu.qml",
        "app":           "popovers/AppMenu.qml",
        "menu":          "popovers/GenericMenu.qml",
        "tray":          "popovers/TrayMenu.qml",
        "media":         "popovers/MediaPopover.qml",
        "sysstats":      "popovers/StatsPopover.qml",
        "updates":       "popovers/UpdatesPopover.qml",
        "weather":       "popovers/WeatherPopover.qml",
        "battery":       "popovers/BatteryPopover.qml",
        "network":       "popovers/NetworkPopover.qml",
        "bluetooth":     "popovers/BluetoothPopover.qml",
        "sound":         "popovers/SoundPopover.qml",
        "control":       "controlcenter/ControlCenter.qml",
        "notifications": "notifications/NotificationCenter.qml"
    })

    readonly property bool isOpen: ShellState.popover !== "" && ShellState.popoverScreen !== null
                                   && ShellState.popoverScreen.name === modelData.name
    property string current: ""
    property real anchorX: 0

    onIsOpenChanged: {
        if (isOpen) { current = ShellState.popover; anchorX = ShellState.anchorX; hideTimer.stop(); visible = true }
        else hideTimer.restart()
    }
    Connections {
        target: ShellState
        function onPopoverChanged() { if (root.isOpen) { root.current = ShellState.popover; root.anchorX = ShellState.anchorX } }
        function onAnchorXChanged() { if (root.isOpen) root.anchorX = ShellState.anchorX }
    }
    // Quick, like macOS menus; the window hides once the close slide is done.
    readonly property int dropMs: 160
    Timer { id: hideTimer; interval: root.placement === "right" ? Appearance.durMed : root.dropMs + 20; onTriggered: { root.visible = false; root.current = "" } }

    visible: false
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    surfaceFormat.opaque: false
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aqua-popover"
    WlrLayershell.keyboardFocus: isOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    // A "bare" content (the Notification Center) has no panel: it floats its
    // own glass cards and lists their blur regions in `blurRegions`.
    BackgroundEffect.blurRegion: Region {
        item: root.bare ? null : card
        radius: card.radius
        regions: root.bare && root.content.blurRegions ? root.content.blurRegions : []
    }

    readonly property var content: loader.item
    readonly property string placement: content && content.placement ? content.placement : "anchor"
    readonly property bool bare: !!(content && content.bare)

    MouseArea {
        anchors.fill: parent
        onClicked: ShellState.closePopover()
    }

    Item {
        id: keys
        focus: true
        Keys.onEscapePressed: ShellState.closePopover()
    }

    GlassRect {
        id: card
        readonly property real w: root.content ? root.content.implicitWidth : 0
        readonly property real h: root.content ? Math.min(root.content.implicitHeight, root.height - 14) : 0
        radius: root.content && root.content.radius !== undefined ? root.content.radius : Appearance.radiusLg
        color: root.bare ? "transparent" : root.content && root.content.glass !== undefined ? root.content.glass : Appearance.glass
        shadow: !root.bare
        rim: !root.bare
        outline: !root.bare
        width: w
        height: h
        // "bottom": menus opened from the dock sit just above it.
        // Bar popovers drop down from behind the bar: the window starts at the
        // bar's lower edge, so whatever is above y=0 is clipped and the card
        // seems to slide out from under the bar. Dock menus rise from the
        // bottom the same way. Driven by `drop` (0 hidden → 1 shown) rather than
        // a transform, so the blur region (tied to the card's geometry) moves
        // with it, and recomputed from `h` so it stays right while content loads.
        // "right" (the Notification Center) slides in from the screen's right
        // edge on the same `drop`, a little slower, like macOS.
        property real drop: root.isOpen ? 1 : 0
        Behavior on drop { NumberAnimation { duration: root.placement === "right" ? Appearance.durMed : root.dropMs; easing.type: Easing.OutCubic } }
        readonly property real shownY: root.placement === "bottom"
            ? root.height - h - (ShellState.popoverData && ShellState.popoverData.bottomOffset || 8) : 6
        y: root.placement === "bottom" ? shownY + (1 - drop) * (h + 16)
         : root.placement === "right" ? shownY
         : shownY - (1 - drop) * (h + 16)
        x: root.placement === "right" ? root.width - w - 8 + (1 - drop) * (w + 16)
         : Math.max(8, Math.min(root.width - w - 8, root.anchorX - w / 2))
        // Glide sideways only when switching popovers while one is fully open;
        // a fresh open starts directly under its bar item.
        Behavior on x { enabled: root.isOpen && card.drop > 0.99; NumberAnimation { duration: Appearance.durMed; easing.type: Appearance.easing } }
        Behavior on height { enabled: card.opacity > 0; NumberAnimation { duration: Appearance.durMed; easing.type: Appearance.easing } }

        // Fully opaque while it moves; hidden once it is off-screen.
        opacity: drop > 0.01 ? 1 : 0
        // Bare content's per-card blur regions don't follow a parent that moves,
        // so tell them on every step of the slide.
        // (x for "right", y for the drop-down ones such as the Control Center.)
        onXChanged: _moveRegions()
        onYChanged: _moveRegions()
        function _moveRegions() { if (root.bare && root.content.blurRegions) root.content.blurRegions.forEach(r => r.changed()) }

        // Swallow clicks so they do not reach the close-backdrop.
        MouseArea { anchors.fill: parent }

        Loader {
            id: loader
            anchors.fill: parent
            source: root.current && root.registry[root.current] ? Qt.resolvedUrl("../" + root.registry[root.current]) : ""
            onLoaded: keys.forceActiveFocus()
        }
    }
}
