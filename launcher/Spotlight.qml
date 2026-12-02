// Spotlight.qml — the launcher, one window per screen (shown on the target one).
//
// Spotlight modes: a centred glass bar that grows into a result list (apps,
// windows, calculator, files, clipboard) or a character grid (emoji, glyphs).
// Launchpad: a full-screen, blurred app grid.
//
// Keys: ↑↓ (and ←→ in grids) move, Enter runs, Tab cycles modes, Esc closes
// (or clears the query first). Backspace on an empty query goes up a folder in
// Files, or back to Search from any other mode. Typing ":" ";" ">" "/" "@" into
// an empty Search switches to emoji / glyphs / clipboard / files / windows.
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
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

    readonly property bool isOpen: LauncherState.active && LauncherState.targetScreen !== null
                                   && LauncherState.targetScreen.name === modelData.name
    readonly property string mode: LauncherState.mode
    readonly property bool launchpad: mode === "launchpad"
    readonly property bool grid: mode === "emoji" || mode === "icon" || launchpad
    readonly property int cols: launchpad ? 7 : 9
    readonly property var results: isOpen ? LauncherState.results : []
    property int sel: 0

    onResultsChanged: sel = Math.min(sel, Math.max(0, results.length - 1))
    onModeChanged: sel = 0
    onIsOpenChanged: {
        if (isOpen) { visible = true; hideTimer.stop(); sel = 0; field.text = ""; focusTimer.restart() }
        else hideTimer.restart()
    }
    Timer { id: hideTimer; interval: Appearance.durMed; onTriggered: root.visible = false }
    Timer { id: focusTimer; interval: 40; onTriggered: field.forceFocus() }

    visible: false
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    surfaceFormat.opaque: false
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aqua-spotlight"
    WlrLayershell.keyboardFocus: isOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // A Region follows its item's geometry but not its scale: the card's open
    // animation (0.96 → 1) is replayed into it below, or the blur stays 4% small
    // (unblurred strips down both sides of the card).
    BackgroundEffect.blurRegion: Region { id: blurArea; item: root.launchpad ? backdrop : card; radius: root.launchpad ? 0 : Appearance.radiusXl }

    function run(i) { if (i >= 0 && i < results.length) LauncherState.activate(results[i]) }
    function move(d) { if (results.length) sel = Math.max(0, Math.min(results.length - 1, sel + d)) }
    function cycleMode(d) {
        var ms = LauncherState.modes.map(m => m.id)
        var i = ms.indexOf(mode)
        LauncherState.setMode(ms[(i + d + ms.length) % ms.length])
        field.text = ""
    }

    // Launchpad backdrop (also catches outside clicks in Spotlight).
    Rectangle {
        id: backdrop
        anchors.fill: parent
        color: root.launchpad ? Appearance.alpha(Appearance.dark ? "#000000" : "#ffffff", 0.35) : "transparent"
        opacity: root.isOpen ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Appearance.durMed } }
        MouseArea { anchors.fill: parent; onClicked: LauncherState.close() }
    }

    // ── Spotlight card ────────────────────────────────────────────────────
    GlassRect {
        id: card
        visible: !root.launchpad
        width: Appearance.spotlightWidth
        height: col.implicitHeight
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.2
        radius: Appearance.radiusXl
        color: Appearance.glassStrong
        opacity: root.isOpen ? 1 : 0
        scale: root.isOpen ? 1 : 0.96
        Behavior on opacity { NumberAnimation { duration: Appearance.durFast } }
        Behavior on scale { NumberAnimation { duration: Appearance.durMed; easing.type: Easing.OutBack } }
        Behavior on height { NumberAnimation { duration: Appearance.durMed; easing.type: Appearance.easing } }
        onScaleChanged: blurArea.changed()
        MouseArea { anchors.fill: parent }

        ColumnLayout {
            id: col
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 0

            // Search field
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 58
                Layout.leftMargin: 18
                Layout.rightMargin: 14
                spacing: 12
                Icon {
                    name: (LauncherState.modes.find(m => m.id === root.mode) || { icon: "search" }).icon
                    size: 24
                    color: Appearance.fg2
                }
                Label {
                    visible: root.mode === "files"
                    text: LauncherState.currentDir.replace(LauncherState.home, "~") + "/"
                    secondary: true
                    font.pixelSize: Appearance.fsHeading
                    Layout.maximumWidth: 260
                    elide: Text.ElideLeft
                }
                SearchInput { id: field; Layout.fillWidth: true }
                Rectangle {
                    visible: root.mode !== "app"
                    implicitWidth: chip.implicitWidth + 16
                    implicitHeight: 22
                    radius: 11
                    color: Appearance.accentSoft
                    Label {
                        id: chip
                        anchors.centerIn: parent
                        text: (LauncherState.modes.find(m => m.id === root.mode) || { label: "" }).label
                        color: Appearance.accent
                        font.pixelSize: Appearance.fsSmall
                        font.weight: Font.DemiBold
                    }
                }
            }

            Separator { visible: resultsArea.visible; Layout.fillWidth: true }

            // Results
            Item {
                id: resultsArea
                visible: root.results.length > 0 && (field.text.length > 0 || root.mode !== "app")
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(root.grid ? 360 : 420, root.grid ? gridView.contentHeight + 16 : list.contentHeight + 12)

                ListView {
                    id: list
                    visible: !root.grid
                    anchors.fill: parent
                    anchors.margins: 6
                    clip: true
                    // Empty in Launchpad mode: the card is hidden there, so its layout
                    // collapses to 0 px and every row would still be built, rendering
                    // each app icon at ~1 px (filtered SVGs then warn "buffer too big").
                    model: root.launchpad ? [] : root.results
                    currentIndex: root.sel
                    highlightMoveDuration: 0
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: Item {
                        id: rowD
                        required property var modelData
                        required property int index
                        readonly property bool on: index === root.sel
                        // Section header when the kind changes (Search mode only).
                        readonly property bool header: root.mode === "app" && !!modelData.kind
                            && (index === 0 || root.results[index - 1].kind !== modelData.kind)
                        width: ListView.view.width
                        height: 44 + (header ? 24 : 0)
                        Label {
                            visible: rowD.header
                            text: rowD.modelData.kind || ""
                            x: 12
                            height: 24
                            tertiary: true
                            font.pixelSize: Appearance.fsCaption
                            font.weight: Font.DemiBold
                        }
                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: parent.width
                            height: 44
                            radius: Appearance.radiusSm
                            color: rowD.on ? Appearance.accent : "transparent"
                        }
                        RowLayout {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 44
                            anchors.leftMargin: 10
                            anchors.rightMargin: 12
                            spacing: 12
                            ResultIcon { r: rowD.modelData; size: 30; onAccent: rowD.on }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                Label {
                                    text: rowD.modelData.title
                                    color: rowD.on ? Appearance.onAccent : Appearance.fg
                                    font.pixelSize: Appearance.fsTitle - 1
                                    font.weight: root.mode === "app" && rowD.modelData.kind === "Calculator" ? Font.Bold : Font.Normal
                                    Layout.fillWidth: true
                                    maximumLineCount: 1
                                }
                                Label {
                                    visible: text !== ""
                                    text: rowD.modelData.subtitle || ""
                                    color: rowD.on ? Appearance.alpha(Appearance.onAccent, 0.75) : Appearance.fg2
                                    font.pixelSize: Appearance.fsSmall
                                    Layout.fillWidth: true
                                }
                            }
                            Label {
                                visible: rowD.on
                                text: root.mode === "files" && rowD.modelData.isDir ? "Open ›" : "↵"
                                color: Appearance.alpha(Appearance.onAccent, 0.8)
                            }
                        }
                        MouseArea {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 44
                            hoverEnabled: true
                            onEntered: root.sel = rowD.index
                            onClicked: root.run(rowD.index)
                        }
                    }
                }

                GridView {
                    id: gridView
                    visible: root.grid && !root.launchpad
                    anchors.fill: parent
                    anchors.margins: 8
                    clip: true
                    cellWidth: width / root.cols
                    cellHeight: cellWidth
                    model: root.grid && !root.launchpad ? root.results : []
                    currentIndex: root.sel
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: Rectangle {
                        id: cell
                        required property var modelData
                        required property int index
                        width: GridView.view.cellWidth
                        height: GridView.view.cellHeight
                        radius: Appearance.radiusSm
                        color: index === root.sel ? Appearance.accentSoft : cellMa.containsMouse ? Appearance.hover : "transparent"
                        Label {
                            anchors.centerIn: parent
                            text: cell.modelData.icon
                            font.family: root.mode === "emoji" ? Appearance.fontEmoji : Appearance.fontNerd
                            font.pixelSize: parent.width * 0.48
                            color: Appearance.fg
                        }
                        MouseArea {
                            id: cellMa
                            anchors.fill: parent
                            hoverEnabled: true
                            onEntered: root.sel = cell.index
                            onClicked: root.run(cell.index)
                        }
                    }
                }
            }

            // Footer: selected glyph name / mode chips
            Separator { Layout.fillWidth: true }
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 34
                Layout.leftMargin: 10
                Layout.rightMargin: 12
                spacing: 4
                Repeater {
                    model: LauncherState.modes
                    Rectangle {
                        required property var modelData
                        implicitHeight: 24
                        implicitWidth: mrow.implicitWidth + 14
                        radius: 12
                        color: root.mode === modelData.id ? Appearance.accentSoft : mma.containsMouse ? Appearance.hover : "transparent"
                        RowLayout {
                            id: mrow
                            anchors.centerIn: parent
                            spacing: 4
                            Icon { name: modelData.icon; size: 14; color: root.mode === modelData.id ? Appearance.accent : Appearance.fg2 }
                            Label {
                                text: modelData.label
                                font.pixelSize: Appearance.fsCaption
                                color: root.mode === modelData.id ? Appearance.accent : Appearance.fg2
                            }
                        }
                        MouseArea {
                            id: mma
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { LauncherState.setMode(modelData.id); field.text = ""; field.forceFocus() }
                        }
                    }
                }
                Item { Layout.fillWidth: true }
                Label {
                    text: root.grid && root.results[root.sel] ? root.results[root.sel].title
                        : LauncherState.loading ? "Loading…" : root.results.length + " results"
                    tertiary: true
                    font.pixelSize: Appearance.fsCaption
                    Layout.maximumWidth: 220
                }
            }
        }
    }

    // ── Launchpad ─────────────────────────────────────────────────────────
    Item {
        id: pad
        visible: root.launchpad
        anchors.fill: parent
        opacity: root.isOpen ? 1 : 0
        scale: root.isOpen ? 1 : 1.06
        Behavior on opacity { NumberAnimation { duration: Appearance.durMed } }
        Behavior on scale { NumberAnimation { duration: Appearance.durSlow; easing.type: Appearance.easingEmph } }

        Rectangle {
            id: padSearch
            anchors.horizontalCenter: parent.horizontalCenter
            y: 70
            width: 260
            height: 32
            radius: Appearance.radiusSm
            color: Appearance.control
            border.width: 1
            border.color: Appearance.separator
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                spacing: 6
                Icon { name: "search"; size: 16; color: Appearance.fg2 }
                Label { visible: field.text === ""; text: "Search"; tertiary: true; Layout.fillWidth: true }
                Label { visible: field.text !== ""; text: field.text; Layout.fillWidth: true }
            }
        }
        GridView {
            id: padGrid
            anchors.top: padSearch.bottom
            anchors.topMargin: 40
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 40
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(parent.width - 160, root.cols * 150)
            cellWidth: width / root.cols
            cellHeight: 140
            clip: true
            model: root.launchpad ? root.results : []
            currentIndex: root.sel
            boundsBehavior: Flickable.StopAtBounds
            delegate: Item {
                id: app
                required property var modelData
                required property int index
                width: GridView.view.cellWidth
                height: GridView.view.cellHeight
                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 8
                    IconImage {
                        Layout.alignment: Qt.AlignHCenter
                        implicitSize: 76
                        source: app.modelData.icon
                        mipmap: true
                        scale: appMa.pressed ? 0.92 : appMa.containsMouse || app.index === root.sel ? 1.06 : 1
                        Behavior on scale { NumberAnimation { duration: Appearance.durFast } }
                    }
                    Label {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.maximumWidth: app.width - 16
                        text: app.modelData.title
                        horizontalAlignment: Text.AlignHCenter
                        font.pixelSize: Appearance.fsSmall
                        color: Appearance.fg
                        style: Text.Raised
                        styleColor: Appearance.alpha("#000000", Appearance.dark ? 0.4 : 0)
                    }
                }
                MouseArea {
                    id: appMa
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: root.run(app.index)
                }
            }
        }
    }

    // ── Pieces ────────────────────────────────────────────────────────────
    component SearchInput: Item {
        id: si
        property alias text: input.text
        function forceFocus() { input.forceActiveFocus() }
        implicitHeight: 40
        TextInput {
            id: input
            anchors.fill: parent
            verticalAlignment: TextInput.AlignVCenter
            color: Appearance.fg
            selectionColor: Appearance.alpha(Appearance.accent, 0.4)
            font.family: Appearance.font
            font.pixelSize: Appearance.fsHeading + 2
            clip: true
            onTextChanged: {
                if (LauncherState.setQuery(text)) { text = ""; return }
                root.sel = 0
            }
            Keys.onPressed: (e) => {
                switch (e.key) {
                case Qt.Key_Escape:
                    if (text !== "") text = ""
                    else LauncherState.close()
                    e.accepted = true; break
                case Qt.Key_Down: root.move(root.grid ? root.cols : 1); e.accepted = true; break
                case Qt.Key_Up: root.move(root.grid ? -root.cols : -1); e.accepted = true; break
                case Qt.Key_Right: if (root.grid) { root.move(1); e.accepted = true } break
                case Qt.Key_Left: if (root.grid) { root.move(-1); e.accepted = true } break
                case Qt.Key_Tab: root.cycleMode(1); e.accepted = true; break
                case Qt.Key_Backtab: root.cycleMode(-1); e.accepted = true; break
                case Qt.Key_Return:
                case Qt.Key_Enter: root.run(root.sel); e.accepted = true; break
                case Qt.Key_Backspace:
                    if (text === "") {
                        if (root.mode === "files") LauncherState.up()
                        else if (root.mode !== "app") LauncherState.setMode("app")
                        e.accepted = true
                    }
                    break
                }
            }
        }
        Label {
            anchors.fill: parent
            visible: input.text === "" && !root.launchpad
            text: root.mode === "app" ? "Spotlight Search" : "Search"
            tertiary: true
            font.pixelSize: Appearance.fsHeading + 2
        }
    }

    component ResultIcon: Item {
        id: ri
        property var r
        property real size: 30
        property bool onAccent: false
        implicitWidth: size
        implicitHeight: size
        Layout.minimumWidth: size
        Layout.minimumHeight: size
        IconImage {
            anchors.fill: parent
            visible: ri.r.iconType === "image"
            source: ri.r.iconType === "image" ? ri.r.icon : ""
            mipmap: true
        }
        ClippingRectangle {
            anchors.fill: parent
            visible: ri.r.iconType === "thumb"
            radius: 5
            color: "transparent"
            Image { anchors.fill: parent; source: ri.r.iconType === "thumb" ? ri.r.icon : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 96 }
        }
        Icon {
            anchors.centerIn: parent
            visible: ri.r.iconType === "glyph"
            name: ri.r.iconType === "glyph" ? ri.r.icon : ""
            size: ri.size * 0.75
            fill: 1
            color: ri.onAccent ? Appearance.onAccent : ri.r.isDir ? Appearance.blue : Appearance.fg2
        }
    }
}
