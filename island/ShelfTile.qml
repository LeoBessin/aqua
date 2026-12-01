// ShelfTile.qml — one Shelf item: thumbnail or glyph + name. Drag it out to drop the file into another app (uri-list); click opens, middle-click reveals the folder, the corner × removes it from the shelf.
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.config
import qs.components

Item {
    id: tile
    required property var modelData
    required property int index
    width: 70
    height: ListView.view ? ListView.view.height : 80

    Rectangle {
        anchors.fill: parent
        radius: Appearance.radiusSm
        color: tileMa.containsMouse ? Appearance.islandControl : "transparent"
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 4
        spacing: 3
        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 44
            implicitHeight: 44
            ClippingRectangle {
                anchors.fill: parent
                visible: IslandState.isImage(tile.modelData)
                radius: 8
                color: Appearance.islandControl
                Image {
                    anchors.fill: parent
                    source: IslandState.isImage(tile.modelData) ? IslandState.uri(tile.modelData.path) : ""
                    sourceSize.width: 96
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }
            Icon {
                anchors.centerIn: parent
                visible: !IslandState.isImage(tile.modelData)
                name: IslandState.glyph(tile.modelData)
                fill: 1
                size: 34
                color: tile.modelData.isDir ? Appearance.blue : Appearance.islandFg
            }
        }
        Label {
            Layout.fillWidth: true
            text: tile.modelData.name
            color: Appearance.islandFg
            font.pixelSize: 10
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideMiddle
        }
        Label {
            Layout.fillWidth: true
            visible: text !== ""
            text: tile.modelData.kind === "text" ? "Text" : tile.modelData.kind === "link" ? "Link" : IslandState.fmtSize(tile.modelData.size)
            color: Appearance.islandFg2
            font.pixelSize: 9
            horizontalAlignment: Text.AlignHCenter
        }
    }
    // Click opens (middle-click reveals the folder); moving 8px with the
    // button held starts a drag out instead. Detection lives here rather than in
    // a DragHandler on the tile, because this MouseArea takes the press first.
    MouseArea {
        id: tileMa
        property point pressPos
        property bool dragged: false
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onPressed: (m) => { pressPos = Qt.point(m.x, m.y); dragged = false }
        onPositionChanged: (m) => {
            if (!pressed || dragged || !(pressedButtons & Qt.LeftButton)) return
            if (Math.hypot(m.x - pressPos.x, m.y - pressPos.y) > 8) { dragged = true; tile.beginDrag() }
        }
        onClicked: (m) => {
            if (dragged) return
            m.button === Qt.MiddleButton ? IslandState.revealItem(tile.modelData) : IslandState.openItem(tile.modelData)
        }
    }
    Rectangle {
        visible: tileMa.containsMouse
        anchors.top: parent.top
        anchors.right: parent.right
        width: 16; height: 16; radius: 8
        color: "#3a3a3c"
        Icon { anchors.centerIn: parent; name: "close"; size: 11; color: "#ffffff" }
        MouseArea { anchors.fill: parent; onClicked: IslandState.removeAt(tile.index) }
    }

    // Drag out: a native (Wayland data-device) drag, so any app can take the drop.
    // It is launched with startDrag(), not by binding Drag.active to a handler:
    // on Wayland the compositor takes the pointer as soon as the drag starts,
    // the handler deactivates, and Drag.active going false aborts the transfer.
    // startDrag() runs it to completion. A snapshot of the tile is the drag icon.
    Drag.dragType: Drag.None
    Drag.supportedActions: Qt.CopyAction
    Drag.hotSpot.x: width / 2
    Drag.hotSpot.y: height / 2
    Drag.mimeData: tile.modelData.kind === "text" ? { "text/plain": tile.modelData.text }
        : tile.modelData.kind === "link" ? { "text/uri-list": tile.modelData.text + "\r\n", "text/plain": tile.modelData.text }
        : { "text/uri-list": IslandState.uri(tile.modelData.path) + "\r\n", "text/plain": tile.modelData.path }
    function beginDrag() {
        if (IslandState.draggingOut) return
        IslandState.draggingOut = true
        tile.grabToImage(function (shot) {
            tile.Drag.imageSource = shot.url
            // startDrag() refuses unless the drag is already active. Activated by
            // hand (not bound to the pointer), so nothing deactivates it mid-drag;
            // startDrag() returns once the drop is done.
            tile.Drag.active = true
            tile.Drag.startDrag(Qt.CopyAction)
            tile.Drag.active = false
            IslandState.draggingOut = false
        }, Qt.size(tile.width, tile.height))
    }
}
