// WallpaperPicker.qml — the quick wallpaper picker, one window per screen
// (shown on the screen it was opened from).
//
// The whole screen previews the selected picture; a frosted panel at the bottom
// holds the thumbnails. Moving the selection only previews — Enter (or a click)
// applies it, recolouring the desktop if the theme follows the wallpaper — and
// Esc leaves everything as it was.
//
// Keys: arrows move, Enter applies (or opens a folder), Esc closes, typing
// searches every wallpaper by name, Backspace on an empty search goes up a
// folder, Ctrl+R picks one at random (previewed, Enter to keep).
//
// Opened with Mod+Shift+W, the Control Center's Wallpaper tile, the system
// menu, Spotlight ("wallpaper") or `qs -c aqua ipc call wallpaper picker`.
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

    readonly property bool isOpen: ShellState.wallpickerOpen && ShellState.wallpickerScreen !== null
                                   && ShellState.wallpickerScreen.name === modelData.name
    property string query: ""
    property int sel: 0
    readonly property int cols: 5

    // Folder view, or search results across every wallpaper.
    readonly property var items: {
        if (!isOpen) return []
        var q = query.trim().toLowerCase()
        if (!q) return WallpaperService.entries
        return WallpaperService.all
            .filter(p => p.substring(p.lastIndexOf("/") + 1).toLowerCase().indexOf(q) >= 0)
            .map(p => ({ path: p, name: p.substring(p.lastIndexOf("/") + 1), isDir: false }))
    }
    readonly property var selected: items.length > 0 ? items[Math.min(sel, items.length - 1)] : null
    readonly property bool atRoot: !WallpaperService.browseDir || WallpaperService.browseDir === WallpaperService.root_

    function pretty(name) { return name.replace(/\.[^.]+$/, "").replace(/[-_]+/g, " ") }
    function close() { ShellState.wallpickerOpen = false }
    function apply(it) {
        if (!it) return
        if (it.isDir) { query = ""; WallpaperService.browse(it.path); sel = 0; return }
        close()
        WallpaperService.set(it.path, "center")
    }
    function move(d) { if (items.length) sel = Math.max(0, Math.min(items.length - 1, sel + d)) }
    function shuffle() {
        var files = items.filter(i => !i.isDir)
        if (files.length < 2) return
        var cur = selected
        var pick
        do { pick = files[Math.floor(Math.random() * files.length)] } while (pick === cur)
        sel = items.indexOf(pick)
    }

    // Open on the folder holding the current wallpaper, with it selected.
    property bool _seek: false
    // Hover only selects once the mouse has actually moved: a pointer resting
    // where a thumbnail appears must not steal the selection on open.
    property bool _pointerMoved: false
    property point _p0: Qt.point(-1, -1)
    // Wayland sends a motion event as the pointer enters the new surface, so
    // "moved" means travelled a few pixels from where it was first seen.
    function _hover(item, m, index) {
        var g = item.mapToItem(null, m.x, m.y)
        if (!_pointerMoved) {
            if (_p0.x < 0) { _p0 = g; return }
            if (Math.abs(g.x - _p0.x) + Math.abs(g.y - _p0.y) < 6) return
            _pointerMoved = true
        }
        sel = index
    }
    onIsOpenChanged: {
        if (isOpen) {
            _pointerMoved = false
            _p0 = Qt.point(-1, -1)
            visible = true
            hideTimer.stop()
            query = ""
            search.text = ""
            var cur = WallpaperService.current
            var dir = cur ? cur.substring(0, cur.lastIndexOf("/")) : ""
            _seek = true
            if (dir && dir.indexOf(WallpaperService.root_) === 0) WallpaperService.browse(dir)
            else WallpaperService.browse("")
            if (WallpaperService.all.length === 0) WallpaperService.scanAll()
            focusTimer.restart()
        } else hideTimer.restart()
    }
    onItemsChanged: {
        if (_seek) {
            var i = items.findIndex(x => x.path === WallpaperService.current)
            // Scroll after the grid has built its new delegates (a tick later).
            if (i >= 0) { sel = i; _seek = false; Qt.callLater(() => grid.positionViewAtIndex(root.sel, GridView.Center)) }
        }
        if (sel >= items.length) sel = Math.max(0, items.length - 1)
    }
    onSelChanged: Qt.callLater(() => grid.positionViewAtIndex(root.sel, GridView.Contain))

    Timer { id: hideTimer; interval: Appearance.durMed; onTriggered: root.visible = false }
    Timer { id: focusTimer; interval: 40; onTriggered: search.forceActiveFocus() }

    visible: false
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    surfaceFormat.opaque: false
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aqua-wallpicker"
    WlrLayershell.keyboardFocus: isOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    BackgroundEffect.blurRegion: Region { item: panel; radius: Appearance.radiusXl }

    // ── Live preview ──────────────────────────────────────────────────────
    // Two layers cross-fade so moving through pictures never flashes black.
    Item {
        id: preview
        anchors.fill: parent
        opacity: root.isOpen ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Appearance.durMed } }

        property string target: root.selected && !root.selected.isDir ? root.selected.path
                                : WallpaperService.current
        property bool front: true
        onTargetChanged: {
            if (!target) return
            var next = front ? b : a
            next.source = "file://" + target
            front = !front
        }
        Rectangle { anchors.fill: parent; color: "#000000" }
        Image {
            id: a
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: root.width
            opacity: preview.front && status === Image.Ready ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 260 } }
        }
        Image {
            id: b
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: root.width
            opacity: !preview.front && status === Image.Ready ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 260 } }
        }
        // Readability under the panel.
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: parent.height * 0.6
            gradient: Gradient {
                GradientStop { position: 0; color: "#00000000" }
                GradientStop { position: 1; color: "#99000000" }
            }
        }
        MouseArea { anchors.fill: parent; onClicked: root.close() }
    }

    // Name of the picture being previewed, top centre.
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 52
        visible: root.isOpen && !!root.selected && !root.selected.isDir
        width: nameRow.implicitWidth + 28
        height: 34
        radius: 17
        color: Qt.rgba(0, 0, 0, 0.45)
        RowLayout {
            id: nameRow
            anchors.centerIn: parent
            spacing: 8
            Icon { name: "wallpaper"; size: 16; color: "#ffffff" }
            Label {
                text: root.selected ? root.pretty(root.selected.name) : ""
                color: "#ffffff"
                font.weight: Font.DemiBold
            }
            Label {
                visible: root.selected && root.selected.path === WallpaperService.current
                text: "· Current"
                color: "#ccffffff"
            }
        }
    }

    // ── Picker panel ──────────────────────────────────────────────────────
    GlassRect {
        id: panel
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.isOpen ? 28 : -40
        width: Math.min(parent.width - 80, 1180)
        height: Math.min(parent.height * 0.5, 560)
        radius: Appearance.radiusXl
        color: Appearance.glassStrong
        opacity: root.isOpen ? 1 : 0
        Behavior on anchors.bottomMargin { NumberAnimation { duration: Appearance.durSlow; easing.type: Appearance.easingEmph } }
        Behavior on opacity { NumberAnimation { duration: Appearance.durFast } }
        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            // Header: folder / search / shuffle
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                IconButton {
                    visible: !root.atRoot && root.query === ""
                    icon: "arrow_back"
                    iconSize: 18
                    flat: false
                    onClicked: { WallpaperService.up(); root.sel = 0 }
                }
                Label {
                    text: root.query !== "" ? "Search"
                        : root.atRoot ? "Wallpapers"
                        : Demo.enabled ? "Collection"
                        : root.pretty(WallpaperService.browseDir.substring(WallpaperService.browseDir.lastIndexOf("/") + 1))
                    font.pixelSize: Appearance.fsHeading
                    font.weight: Font.Bold
                }
                Label {
                    text: root.items.filter(i => !i.isDir).length + " pictures"
                    secondary: true
                    Layout.fillWidth: true
                }
                Rectangle {
                    implicitWidth: 260
                    implicitHeight: 32
                    radius: Appearance.radiusSm
                    color: Appearance.control
                    border.width: search.activeFocus ? 2 : 1
                    border.color: search.activeFocus ? Appearance.alpha(Appearance.accent, 0.7) : Appearance.separator
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 6
                        Icon { name: "search"; size: 16; color: Appearance.fg2 }
                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            TextInput {
                                id: search
                                anchors.fill: parent
                                verticalAlignment: TextInput.AlignVCenter
                                color: Appearance.fg
                                font.family: Appearance.font
                                font.pixelSize: Appearance.fsBody
                                clip: true
                                onTextChanged: { root.query = text; root.sel = 0 }
                                Keys.onPressed: (e) => {
                                    switch (e.key) {
                                    case Qt.Key_Escape:
                                        if (text !== "") text = ""; else root.close()
                                        e.accepted = true; break
                                    case Qt.Key_Left: root.move(-1); e.accepted = true; break
                                    case Qt.Key_Right: root.move(1); e.accepted = true; break
                                    case Qt.Key_Up: root.move(-root.cols); e.accepted = true; break
                                    case Qt.Key_Down: root.move(root.cols); e.accepted = true; break
                                    case Qt.Key_Return:
                                    case Qt.Key_Enter: root.apply(root.selected); e.accepted = true; break
                                    case Qt.Key_Backspace:
                                        if (text === "" && !root.atRoot) { WallpaperService.up(); root.sel = 0; e.accepted = true }
                                        break
                                    case Qt.Key_R:
                                        if (e.modifiers & Qt.ControlModifier) { root.shuffle(); e.accepted = true }
                                        break
                                    }
                                }
                            }
                            Label {
                                anchors.fill: parent
                                visible: search.text === ""
                                text: "Search wallpapers"
                                tertiary: true
                            }
                        }
                    }
                }
                Button { text: "Shuffle"; icon: "shuffle"; onClicked: { root.shuffle(); search.forceActiveFocus() } }
                Button { text: "Set"; primary: true; enabled_: !!root.selected && !root.selected.isDir; onClicked: root.apply(root.selected) }
            }

            GridView {
                id: grid
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                cellWidth: width / root.cols
                cellHeight: cellWidth * 10 / 16 + 26
                boundsBehavior: Flickable.StopAtBounds
                model: root.items
                currentIndex: root.sel
                delegate: Item {
                    id: cell
                    required property var modelData
                    required property int index
                    readonly property bool isSel: index === root.sel
                    readonly property bool isCur: modelData.path === WallpaperService.current
                    width: grid.cellWidth
                    height: grid.cellHeight

                    ClippingRectangle {
                        id: thumb
                        x: 6; y: 6
                        width: parent.width - 12
                        height: width * 10 / 16
                        radius: Appearance.radiusMd
                        color: Appearance.control
                        scale: cell.isSel ? 1.0 : 0.94
                        Behavior on scale { NumberAnimation { duration: Appearance.durFast; easing.type: Appearance.easing } }
                        Image {
                            anchors.fill: parent
                            visible: !cell.modelData.isDir
                            source: cell.modelData.isDir ? "" : "file://" + cell.modelData.path
                            fillMode: Image.PreserveAspectCrop
                            sourceSize.width: 360
                            asynchronous: true
                        }
                        Icon {
                            anchors.centerIn: parent
                            visible: cell.modelData.isDir
                            name: "folder"; fill: 1; size: 44; color: Appearance.blue
                        }
                    }
                    // Selection ring (outside the clip so it isn't cut off).
                    Rectangle {
                        anchors.fill: thumb
                        anchors.margins: -3
                        scale: thumb.scale
                        radius: Appearance.radiusMd + 3
                        color: "transparent"
                        border.width: cell.isSel ? 3 : 0
                        border.color: Appearance.accent
                    }
                    // Current wallpaper badge.
                    Rectangle {
                        visible: cell.isCur
                        anchors.right: thumb.right
                        anchors.top: thumb.top
                        anchors.margins: 8
                        width: 22; height: 22; radius: 11
                        color: Appearance.accent
                        Icon { anchors.centerIn: parent; name: "check"; size: 15; color: Appearance.onAccent }
                    }
                    Label {
                        anchors.top: thumb.bottom
                        anchors.topMargin: 4
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: root.pretty(cell.modelData.name)
                        font.pixelSize: Appearance.fsCaption
                        font.weight: cell.isSel ? Font.DemiBold : Font.Normal
                        secondary: !cell.isSel
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        // Hover previews too (after a real move); a click applies.
                        onEntered: if (root._pointerMoved) root.sel = cell.index
                        onPositionChanged: (m) => root._hover(this, m, cell.index)
                        onClicked: root.apply(cell.modelData)
                    }
                }
            }
        }
    }
}
