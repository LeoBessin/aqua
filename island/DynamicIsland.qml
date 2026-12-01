// DynamicIsland.qml — one per screen. A black notch (flush with the top edge,
// MacBook-style) or floating pill that morphs between:
//   idle      resting notch, nothing in it
//   compact   a live activity: content on both flanks (art + equaliser, …)
//   event     a transient: icon, title, progress bar (OSD) or detail
//   banner    a notification: icon, app, summary, body; click opens it
//   expanded  a live activity, opened by clicking it (full media controls…)
// A second live activity shows as a detached bubble beside the island.
//
// The window is larger than the island; `mask` limits input to the island and
// the bubble so everything around them stays click-through.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.config
import qs.services
import qs.components
import qs.notifications

PanelWindow {
    id: win

    required property var modelData
    screen: modelData

    readonly property bool notch: Settings.island.style === "notch"
    readonly property real top: notch ? 0 : 6
    readonly property real restH: notch ? Appearance.barHeight : 30

    // Which screens show transients/banners.
    readonly property bool forThisScreen: {
        var m = Settings.island.screens
        if (m === "primary") return Quickshell.screens.length > 0 && Quickshell.screens[0].name === modelData.name
        if (m === "focused") return CompositorService.focusedOutput === "" || CompositorService.focusedOutput === modelData.name
        return true
    }
    readonly property var ev: forThisScreen ? IslandState.event : null
    readonly property var act: IslandState.primary
    // The activity being shown expanded: the one that was tapped (island or
    // bubble), else the primary.
    readonly property var shown: IslandState.expanded
        ? (IslandState.activities.find(a => a.kind === IslandState.expandedKind) || act) : act
    // Activities listed in the expanded status view (everything but the ones
    // with their own expanded layout), each with its own action.
    readonly property var rows: IslandState.activities.filter(a => a.kind !== "media" && a.kind !== "shelf")
    property bool dragOver: false        // something is being dragged over the island
    readonly property string mode: dragOver ? "drop" : ev ? (ev.kind === "notification" ? "banner" : "event")
                                  : IslandState.expanded && act ? "expanded"
                                  : act ? "compact" : "idle"

    readonly property real targetW: mode === "drop" ? 400
                                   : mode === "expanded" && shown && shown.kind === "shelf" ? 460
                                   : mode === "banner" ? 430
                                   : mode === "expanded" ? (shown && shown.kind === "media" ? 440 : 400)
                                   : mode === "event" ? (ev.progress >= 0 ? 360 : 320)
                                   : mode === "compact" ? 300
                                   : (notch ? 196 : 126)
    readonly property real targetH: mode === "drop" ? restH + (notch ? 70 : 62)
                                   : mode === "expanded" && shown && shown.kind === "shelf" ? restH + (notch ? 112 : 104)
                                   : mode === "banner" ? banner.implicitHeight + 24 + (notch ? restH - 8 : 0)
                                   : mode === "expanded" ? (shown && shown.kind === "media" ? media.implicitHeight + 16 + (notch ? restH - 10 : 0)
                                                            : (notch ? restH - 4 : 10) + statusList.implicitHeight + 12)
                                   : mode === "event" ? restH + (notch ? 30 : 22)
                                   : restH

    anchors.top: true
    implicitWidth: 620
    implicitHeight: 320
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    color: "transparent"
    surfaceFormat.opaque: false
    visible: Settings.island.enabled
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "aqua-island"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    mask: Region {
        item: island
        Region { item: bubble.visible ? bubble : null }
    }

    // Collapse an expanded activity once the pointer has left for a moment.
    Timer {
        id: collapse
        interval: 1400
        onTriggered: if (!IslandState.draggingOut) IslandState.expanded = false
    }
    onActChanged: if (!act) IslandState.expanded = false

    // ── The island ────────────────────────────────────────────────────────
    Item {
        id: island
        anchors.horizontalCenter: parent.horizontalCenter
        y: win.top
        width: win.targetW
        height: win.targetH
        scale: hover.hovered && (win.mode === "compact" || win.mode === "idle") ? 1.03 : 1
        transformOrigin: Item.Top

        Behavior on width { SpringAnimation { spring: 3.2; damping: 0.3; epsilon: 0.3 } }
        Behavior on height { SpringAnimation { spring: 3.2; damping: 0.32; epsilon: 0.3 } }
        Behavior on scale { NumberAnimation { duration: Appearance.durMed; easing.type: Easing.OutBack } }

        readonly property real r: win.notch ? Math.min(height / 2, win.mode === "idle" || win.mode === "compact" ? 12 : 24)
                                           : Math.min(height / 2, 26)

        Rectangle {
            id: shape
            anchors.fill: parent
            color: Appearance.island
            topLeftRadius: win.notch ? 0 : island.r
            topRightRadius: win.notch ? 0 : island.r
            bottomLeftRadius: island.r
            bottomRightRadius: island.r
            Behavior on color { ColorAnimation { duration: Appearance.durMed } }
        }
        Ear { visible: win.notch; color: shape.color; x: -size; y: 0; size: 9 }
        Ear { visible: win.notch; color: shape.color; x: parent.width; y: 0; size: 9; flip: true }

        HoverHandler {
            id: hover
            onHoveredChanged: {
                IslandState.setHovered(win.modelData.name, hovered)
                if (hovered) collapse.stop()
                else if (IslandState.expanded) collapse.restart()
            }
        }
        TapHandler {
            acceptedButtons: Qt.LeftButton
            onTapped: {
                if (win.mode === "banner") {
                    NotifService.open(win.ev.notif.notifId)
                    IslandState.dismiss()
                } else if (win.mode === "event") IslandState.dismiss()
                else if (win.mode === "compact") IslandState.expand(win.act.kind)
                // Expanded views close when the pointer leaves (see `collapse`), not on
                // tap: their buttons and shelf tiles take clicks of their own.
            }
        }
        TapHandler {
            acceptedButtons: Qt.RightButton
            onTapped: {
                if (win.act && win.act.kind === "media") MediaService.raise()
                else if (win.mode === "banner") IslandState.dismiss()
            }
        }
        // Files (or text) dragged from any app onto the island land on the Shelf.
        DropArea {
            anchors.fill: parent
            anchors.margins: -6
            enabled: Settings.island.enabled && IslandState.on("shelf") && !IslandState.draggingOut
            // Read the drag's data while it hovers. Chromium-based browsers serve it
            // during the drag, but by the time onDropped runs Qt's offer comes back
            // empty (logged: formats listed, every value ""), so the drop uses this
            // copy when its own data is empty. Nautilus drops work either way.
            property var cache: null
            function grab(d) {
                var fmts = d.formats || []
                var c = { urls: [], html: "", text: "", image: null }
                var ul = fmts.indexOf("text/uri-list") >= 0 ? d.getDataAsString("text/uri-list") : ""
                c.urls = ul.split(/\r?\n/).map(x => x.trim()).filter(x => x && !x.startsWith("#"))
                if (fmts.indexOf("text/html") >= 0) c.html = d.getDataAsString("text/html")
                if (fmts.indexOf("text/plain") >= 0) c.text = d.getDataAsString("text/plain")
                // The file itself: a real image type, or Chromium's named octet-stream.
                var f = fmts.find(x => x.startsWith("image/"))
                         || fmts.find(x => x.startsWith("application/octet-stream") && /name=/.test(x))
                if (f) {
                    var nm = /name="?([^";]+)"?/.exec(f)
                    c.image = { format: f, bytes: d.getDataAsArrayBuffer(f), name: nm ? nm[1] : "" }
                    if (!c.image.bytes || c.image.bytes.byteLength === 0) c.image = null
                }
                return c
            }
            onEntered: (d) => {
                var img = (d.formats || []).some(f => f.startsWith("image/") || f.startsWith("application/octet-stream"))
                if (!d.hasUrls && !d.hasText && !d.hasHtml && !img) { d.accepted = false; return }
                d.accept(Qt.CopyAction)
                win.dragOver = true
                cache = grab(d)
            }
            onExited: win.dragOver = false
            onDropped: (d) => {
                win.dragOver = false
                var now = grab(d)
                var empty = now.urls.length === 0 && !now.html && !now.text && !now.image
                var use = empty && cache ? cache : now
                console.info("[shelf-drop] " + (use === now ? "drop" : "hover-cached") + " data: urls=" + use.urls.length
                             + " html=" + (use.html ? "yes" : "no") + " image=" + (use.image ? use.image.format + " " + use.image.bytes.byteLength + "B" : "none"))
                IslandState.addDrop(use)
                cache = null
                d.accept(Qt.CopyAction)
            }
        }
        WheelHandler {
            enabled: win.act !== null && win.act.kind === "media" && (win.mode === "compact" || win.mode === "expanded")
            onWheel: (w) => VolumeService.setVolume(w.angleDelta.y)
        }

        // Content sits in the part below the top edge band when notched and
        // expanded, so nothing hides behind a physical camera housing.
        Item {
            id: body
            anchors.fill: parent
            anchors.topMargin: win.notch && (win.mode === "banner" || win.mode === "expanded" || win.mode === "event") ? 6 : 0
            clip: true

            // compact ─────────────────────────────────────────────────────
            Item {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                opacity: win.mode === "compact" ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: Appearance.durFast } }

                // left
                Loader {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    sourceComponent: win.act && win.act.kind === "media" ? artSmall : actIcon
                }
                // right
                Loader {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    sourceComponent: win.act && win.act.kind === "media" ? eq : actText
                }
            }

            // event ───────────────────────────────────────────────────────
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 18
                anchors.rightMargin: 18
                anchors.topMargin: win.notch ? win.restH - 12 : 4
                anchors.bottomMargin: 6
                spacing: 12
                opacity: win.mode === "event" ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: Appearance.durFast } }

                Icon {
                    name: win.ev && win.ev.icon ? win.ev.icon : ""
                    fill: 1
                    size: 20
                    color: win.ev && win.ev.color ? win.ev.color : Appearance.islandFg
                }
                ColumnLayout {
                    visible: !win.ev || win.ev.progress < 0
                    Layout.fillWidth: true
                    spacing: 0
                    Label { text: win.ev ? win.ev.title : ""; color: Appearance.islandFg; font.weight: Font.DemiBold; Layout.fillWidth: true }
                    Label {
                        visible: text !== ""
                        text: win.ev && win.ev.subtitle ? win.ev.subtitle : ""
                        color: Appearance.islandFg2
                        font.pixelSize: Appearance.fsSmall
                        Layout.fillWidth: true
                    }
                }
                Rectangle {
                    visible: win.ev && win.ev.progress >= 0
                    Layout.fillWidth: true
                    implicitHeight: 6
                    radius: 3
                    color: Appearance.islandControl
                    Rectangle {
                        width: parent.width * (win.ev && win.ev.progress >= 0 ? Math.min(1, win.ev.progress) : 0)
                        height: parent.height
                        radius: 3
                        color: win.ev && win.ev.muted ? Appearance.islandFg2 : Appearance.islandFg
                        opacity: win.ev && win.ev.muted ? 0.45 : 1
                        Behavior on width { NumberAnimation { duration: Appearance.durFast; easing.type: Appearance.easing } }
                    }
                }
                Label {
                    visible: win.ev && win.ev.progress >= 0
                    text: win.ev && win.ev.muted ? "Muted" : win.ev && win.ev.progress >= 0 ? Math.round(win.ev.progress * 100) : ""
                    color: Appearance.islandFg2
                    font.pixelSize: Appearance.fsSmall
                    font.features: { "tnum": 1 }
                    Layout.preferredWidth: win.ev && win.ev.muted ? 44 : 24
                    horizontalAlignment: Text.AlignRight
                }
                BatteryGlyph {
                    visible: !!(win.ev && win.ev.battery)
                    percent: BatteryService.laptopPercent
                    charging: BatteryService.laptopCharging
                    tint: "#ffffff"
                }
            }

            // banner ──────────────────────────────────────────────────────
            RowLayout {
                id: banner
                readonly property var n: win.ev && win.ev.notif ? win.ev.notif : ({})
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                anchors.topMargin: win.notch ? win.restH - 4 : 12
                spacing: 12
                opacity: win.mode === "banner" ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: Appearance.durFast } }

                NotifIcon {
                    Layout.alignment: Qt.AlignTop
                    size: 38
                    image: banner.n.image || ""
                    appIcon: banner.n.appIcon || ""
                    appName: banner.n.appName || ""
                    body: banner.n.body || ""
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    RowLayout {
                        Label {
                            text: banner.n.appName || ""
                            color: Appearance.islandFg2
                            font.pixelSize: Appearance.fsCaption
                            font.capitalization: Font.AllUppercase
                            Layout.fillWidth: true
                        }
                        Label { text: "now"; color: Appearance.islandFg2; font.pixelSize: Appearance.fsCaption }
                    }
                    Label { text: banner.n.summary || ""; color: Appearance.islandFg; font.weight: Font.DemiBold; Layout.fillWidth: true }
                    Label {
                        visible: text !== ""
                        text: banner.n.body || ""
                        textFormat: Text.StyledText
                        color: Appearance.islandFg2
                        wrapMode: Text.Wrap
                        maximumLineCount: hover.hovered ? 6 : 2
                        Layout.fillWidth: true
                    }
                }
            }

            // drop ────────────────────────────────────────────────────────
            Rectangle {
                anchors.fill: parent
                anchors.margins: 10
                anchors.topMargin: win.notch ? win.restH - 6 : 10
                radius: Appearance.radiusMd
                color: Appearance.alpha(Appearance.accent, 0.16)
                border.width: 1.5
                border.color: Appearance.alpha(Appearance.accent, 0.8)
                opacity: win.mode === "drop" ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: Appearance.durFast } }
                RowLayout {
                    anchors.centerIn: parent
                    spacing: 10
                    Icon { name: "move_to_inbox"; fill: 1; size: 24; color: Appearance.accent }
                    ColumnLayout {
                        spacing: 0
                        Label { text: "Drop to keep in the Shelf"; color: Appearance.islandFg; font.weight: Font.DemiBold }
                        Label {
                            text: IslandState.shelf.length > 0 ? IslandState.shelf.length + " already there" : "Drag them out again anytime"
                            color: Appearance.islandFg2
                            font.pixelSize: Appearance.fsSmall
                        }
                    }
                }
            }

            // shelf ───────────────────────────────────────────────────────
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                anchors.topMargin: win.notch ? win.restH - 8 : 8
                anchors.bottomMargin: 8
                spacing: 10
                opacity: win.mode === "expanded" && win.shown && win.shown.kind === "shelf" ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: Appearance.durMed } }

                ListView {
                    id: shelfList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    orientation: ListView.Horizontal
                    spacing: 6
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: IslandState.shelf
                    delegate: ShelfTile {}
                }
                ColumnLayout {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 6
                    IslandButton { icon: "content_copy"; tip: "Copy all"; onClicked: IslandState.copyAll() }
                    IslandButton { icon: "delete_sweep"; tip: "Clear"; onClicked: IslandState.clearShelf() }
                }
            }

            // expanded ────────────────────────────────────────────────────
            NowPlaying {
                id: media
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.topMargin: win.notch ? win.restH - 14 : 2
                onDark: true
                showBackdrop: false
                opacity: win.mode === "expanded" && win.shown && win.shown.kind === "media" ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: Appearance.durMed } }
            }
            // Status list: one row per running activity, each with its own action,
            // so every activity stays reachable however many are running.
            ColumnLayout {
                id: statusList
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.leftMargin: 16
                anchors.rightMargin: 12
                anchors.topMargin: win.notch ? win.restH - 10 : 8
                spacing: 4
                opacity: win.mode === "expanded" && win.shown && win.shown.kind !== "media" && win.shown.kind !== "shelf" ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: Appearance.durMed } }

                Repeater {
                    model: win.rows
                    delegate: Item {
                        id: row
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 44
                        Icon {
                            id: rowIcon
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            width: 28
                            name: row.modelData.icon || ""
                            fill: 1
                            size: 24
                            color: row.modelData.color || Appearance.islandFg
                        }
                        Column {
                            anchors.left: rowIcon.right
                            anchors.leftMargin: 12
                            anchors.right: act.visible ? act.left : parent.right
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 1
                            Label {
                                width: parent.width
                                text: row.modelData.title || ""
                                color: Appearance.islandFg
                                font.weight: Font.DemiBold
                            }
                            Label {
                                width: parent.width
                                visible: text !== ""
                                text: row.modelData.detail || ""
                                color: Appearance.islandFg2
                                font.pixelSize: Appearance.fsSmall
                            }
                        }
                        // Pill action, right-aligned.
                        Rectangle {
                            id: act
                            visible: !!row.modelData.action
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            implicitWidth: actLabel.implicitWidth + 24
                            implicitHeight: 28
                            radius: 14
                            color: actMa.pressed ? Qt.rgba(1, 1, 1, 0.3) : actMa.containsMouse ? Qt.rgba(1, 1, 1, 0.22) : Appearance.islandControl
                            Label {
                                id: actLabel
                                anchors.centerIn: parent
                                text: row.modelData.actionLabel || ""
                                color: Appearance.islandFg
                                font.weight: Font.DemiBold
                                font.pixelSize: Appearance.fsSmall
                            }
                            MouseArea {
                                id: actMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: row.modelData.action()
                            }
                        }
                    }
                }
            }
        }
    }

    // ── Second activity bubble ────────────────────────────────────────────
    Item {
        id: bubble
        readonly property var a: IslandState.secondary
        visible: a !== null && (win.mode === "compact" || win.mode === "idle")
        x: island.x + island.width + (win.notch ? 14 : 8)
        y: win.top
        width: win.restH
        height: win.restH
        opacity: visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Appearance.durMed } }
        Rectangle {
            anchors.fill: parent
            color: Appearance.island
            topLeftRadius: win.notch ? 0 : height / 2
            topRightRadius: win.notch ? 0 : height / 2
            bottomLeftRadius: height / 2
            bottomRightRadius: height / 2
        }
        Loader {
            anchors.centerIn: parent
            sourceComponent: bubble.a && bubble.a.kind === "media" ? artSmall : null
        }
        Icon {
            anchors.centerIn: parent
            visible: bubble.a && bubble.a.kind !== "media"
            name: bubble.a ? (bubble.a.icon || "") : ""
            fill: 1
            size: 16
            color: bubble.a && bubble.a.color ? bubble.a.color : "#fff"
        }
        TapHandler { onTapped: IslandState.expand(bubble.a ? bubble.a.kind : "") }
    }

    // ── Pieces ────────────────────────────────────────────────────────────
    Component {
        id: artSmall
        ClippingRectangle {
            implicitWidth: 20
            implicitHeight: 20
            radius: 6
            color: Appearance.islandControl
            Image { anchors.fill: parent; source: MediaService.artUrl; fillMode: Image.PreserveAspectCrop; sourceSize.width: 64; asynchronous: true }
            Icon { anchors.centerIn: parent; visible: MediaService.artUrl === ""; name: "music_note"; size: 14; color: "#fff" }
        }
    }
    Component {
        id: eq
        Equalizer {
            height: 14
            color: Appearance.accent
            running: MediaService.playing
        }
    }
    Component {
        id: actIcon
        Icon {
            id: ai
            readonly property bool spinning: !!(win.act && win.act.spin)
            name: win.act ? (win.act.icon || "") : ""
            fill: 1
            size: 17
            color: win.act && win.act.color ? win.act.color : "#fff"
            // A stopped animator leaves the glyph at whatever angle it reached,
            // and this item is reused by the next activity: snap back upright.
            onSpinningChanged: if (!spinning) rotation = 0
            RotationAnimator on rotation {
                running: ai.spinning
                from: 0; to: 360; duration: 1200; loops: Animation.Infinite
                onRunningChanged: if (!running) ai.rotation = 0
            }
        }
    }
    Component {
        id: actText
        Label {
            text: win.act ? (win.act.text || "") : ""
            color: win.act && win.act.color ? win.act.color : Appearance.islandFg
            font.pixelSize: Appearance.fsSmall
            font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
        }
    }
}
