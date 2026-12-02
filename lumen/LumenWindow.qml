// LumenWindow.qml — Lumen: local AI chat, Translate and Define in one window,
// laid out like System Settings / a macOS app — a translucent sidebar (New
// Chat, Tools, Chats, the model) and the page on the right.
//
// Opened from the menu bar (✦), Mod+Shift+A, the Dynamic Island while a reply
// streams, or `qs -c aqua ipc call ai toggle` / `ai open <page>`.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC
import Quickshell
import qs.config
import qs.services
import qs.components

FloatingWindow {
    id: win
    title: "Lumen"
    visible: ShellState.lumenOpen
    implicitWidth: 1000
    implicitHeight: 700
    // Translucent: the window itself is clear, the sidebar and this content pane
    // each paint their own glass (stacked, the sidebar would turn opaque).
    // niri blurs behind the window (contrib/niri/aqua.kdl).
    color: "transparent"
    surfaceFormat.opaque: false
    onVisibleChanged: {
        if (!visible) ShellState.lumenOpen = false
        else LemonadeService.refreshStatus()
    }

    readonly property string page: ShellState.lumenPage
    function go(p) { ShellState.lumenPage = p }

    Rectangle {
        x: sidebarPane.width
        width: win.width - x
        height: win.height
        color: Appearance.windowGlass
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // ── Sidebar ───────────────────────────────────────────────────────
        Rectangle {
            id: sidebarPane
            Layout.fillHeight: true
            Layout.preferredWidth: 248
            color: Appearance.sidebar
            Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Appearance.separator }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                anchors.topMargin: 16
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.bottomMargin: 6
                    spacing: 10
                    LumenMark { size: 30 }
                    ColumnLayout {
                        spacing: -1
                        Label { text: "Lumen"; font.pixelSize: Appearance.fsTitle + 1; font.weight: Font.Bold }
                        Label { text: "Local intelligence"; secondary: true; font.pixelSize: Appearance.fsCaption }
                    }
                    Item { Layout.fillWidth: true }
                    IconButton {
                        icon: "edit_square"
                        iconSize: 18
                        onClicked: { LumenService.newChat(); win.go("chat") }
                    }
                }

                NavItem { icon: "chat_bubble"; label: "New Chat"; tint: "#8e5cff"; current: false
                          onClicked: { LumenService.newChat(); win.go("chat") } }

                SectionLabel { text: "Tools" }
                NavItem { icon: "translate"; label: "Translate"; tint: "#0a84ff"; current: win.page === "translate"; onClicked: win.go("translate") }
                NavItem { icon: "menu_book"; label: "Define"; tint: "#ff9500"; current: win.page === "define"; onClicked: win.go("define") }

                SectionLabel { text: "Chats"; visible: LumenService.chats.length > 0 }
                ListView {
                    id: chatList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 1
                    boundsBehavior: Flickable.StopAtBounds
                    model: LumenService.chats
                    QQC.ScrollBar.vertical: QQC.ScrollBar { policy: QQC.ScrollBar.AsNeeded }
                    delegate: Rectangle {
                        id: chatItem
                        required property var modelData
                        readonly property bool current: win.page === "chat" && modelData.id === LumenService.currentId
                        width: ListView.view.width
                        height: 44
                        radius: Appearance.radiusSm
                        color: current ? Appearance.accent : cma.containsMouse ? Appearance.hover : "transparent"
                        ColumnLayout {
                            anchors.left: parent.left
                            anchors.right: del.left
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: 10
                            anchors.rightMargin: 4
                            spacing: 0
                            Label {
                                Layout.fillWidth: true
                                text: chatItem.modelData.title
                                color: chatItem.current ? Appearance.onAccent : Appearance.fg
                                font.weight: Font.Medium
                            }
                            Label {
                                Layout.fillWidth: true
                                text: LumenService.relativeDay(chatItem.modelData.updated)
                                      + (LumenService.streaming && chatItem.modelData.id === LumenService.currentId ? " · Replying…" : "")
                                color: chatItem.current ? Appearance.alpha(Appearance.onAccent, 0.75) : Appearance.fg3
                                font.pixelSize: Appearance.fsCaption
                            }
                        }
                        MouseArea {
                            id: cma
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: { LumenService.select(chatItem.modelData.id); win.go("chat") }
                        }
                        IconButton {
                            id: del
                            anchors.right: parent.right
                            anchors.rightMargin: 4
                            anchors.verticalCenter: parent.verticalCenter
                            visible: cma.containsMouse || hovered
                            icon: "delete"
                            iconSize: 15
                            iconColor: chatItem.current ? Appearance.onAccent : Appearance.fg2
                            onClicked: LumenService.deleteChat(chatItem.modelData.id)
                        }
                    }
                }

                // Model / server card
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: mc.implicitHeight + 20
                    radius: Appearance.radiusMd
                    color: Appearance.card
                    border.width: 1
                    border.color: Appearance.separator
                    ColumnLayout {
                        id: mc
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 8
                        RowLayout {
                            spacing: 8
                            Rectangle {
                                implicitWidth: 8; implicitHeight: 8; radius: 4
                                color: LemonadeService.serverRunning ? Appearance.green : Appearance.fg3
                            }
                            Label {
                                Layout.fillWidth: true
                                text: LemonadeService.starting ? "Starting server…"
                                    : LemonadeService.stopping ? "Stopping server…"
                                    : LemonadeService.loadingModel ? "Loading model…"
                                    : LemonadeService.serverRunning ? "Lemonade is running" : "Lemonade is stopped"
                                font.pixelSize: Appearance.fsSmall
                                font.weight: Font.Medium
                            }
                            IconButton {
                                icon: LemonadeService.serverRunning ? "stop_circle" : "play_circle"
                                iconSize: 17
                                iconColor: LemonadeService.serverRunning ? Appearance.red : Appearance.green
                                onClicked: LemonadeService.serverRunning ? LemonadeService.stopServer() : LemonadeService.startServer()
                            }
                            IconButton { icon: "refresh"; iconSize: 16; onClicked: { LemonadeService.refreshStatus(); LemonadeService.refreshModels() } }
                        }
                        Dropdown {
                            Layout.fillWidth: true
                            searchable: true
                            placeholder: "Choose a model"
                            menuWidth: 300
                            model: {
                                var out = []
                                for (var i = 0; i < LemonadeService.models.count; i++) {
                                    var n = LemonadeService.models.get(i).name
                                    out.push({ label: n, value: n, icon: LemonadeService.isVisionModel(n) ? "image" : "" })
                                }
                                return out
                            }
                            current: LumenService.model
                            onSelected: (v) => LumenService.useModel(v)
                        }
                    }
                }
            }
        }

        // ── Page ──────────────────────────────────────────────────────────
        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: win.page === "translate" ? 1 : win.page === "define" ? 2 : 0
            ChatPage {}
            TranslatePage {}
            DefinePage {}
        }
    }

    component SectionLabel: Label {
        Layout.topMargin: 10
        Layout.leftMargin: 8
        tertiary: true
        font.pixelSize: Appearance.fsCaption
        font.weight: Font.DemiBold
    }
    component NavItem: Rectangle {
        id: ni
        property string icon
        property string label
        property color tint
        property bool current
        signal clicked
        Layout.fillWidth: true
        implicitHeight: 30
        radius: Appearance.radiusSm
        color: current ? Appearance.accent : nma.containsMouse ? Appearance.hover : "transparent"
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 6
            spacing: 9
            Rectangle {
                implicitWidth: 21; implicitHeight: 21; radius: 6
                color: ni.tint
                Icon { anchors.centerIn: parent; name: ni.icon; size: 14; fill: 1; color: "#ffffff" }
            }
            Label { text: ni.label; color: ni.current ? Appearance.onAccent : Appearance.fg; Layout.fillWidth: true }
        }
        MouseArea { id: nma; anchors.fill: parent; hoverEnabled: true; onClicked: ni.clicked() }
    }
}
