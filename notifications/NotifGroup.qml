// NotifGroup.qml — one app's notifications, macOS style. Collapsed: the newest
// card with up to two cards peeking out below it; a click expands the group,
// the card's ✕ clears it. Expanded: a glass header with the app name,
// "Show Less" and clear, then every card. Expanding fans the cards out from
// under the stack, Show Less folds them back first. The service re-stacks
// every group when the Notification Center closes.
//
// Every glass piece floats on its own, so the group lists their blur regions
// in `regions` for the Notification Center to hand to the window.
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import qs.components

ColumnLayout {
    id: root
    property string appName
    property bool collapsed: true
    readonly property var items: NotifService.itemsFor(appName, NotifService.revision)
    readonly property bool stacked: collapsed || items.length === 1
    spacing: 8

    // Cards created while this is set start folded into the stack and slide out.
    property bool _fanOut: false
    property bool folding: false
    function expand() {
        _fanOut = true
        fanOutEnd.restart()
        NotifService.setAppCollapsed(appName, false)
    }
    function collapse() {
        if (folding) return
        folding = true
        foldEnd.restart()
    }
    Timer { id: fanOutEnd; interval: Appearance.durMed + 60; onTriggered: root._fanOut = false }
    Timer {
        id: foldEnd
        interval: Appearance.durMed
        onTriggered: { root.folding = false; NotifService.setAppCollapsed(root.appName, true) }
    }
    visible: items.length > 0

    property var regions: []
    function _update() {
        var out = []
        if (!root.visible) { regions = out; return }
        if (header.visible) out.push(header.region)
        if (root.stacked) {
            out.push(topRegion)
            for (var i = 0; i < peeks.count; i++) { var p = peeks.itemAt(i); if (p) out.push(p.region) }
        } else {
            for (var j = 0; j < list.count; j++) { var c = list.itemAt(j); if (c) out.push(c.region) }
        }
        regions = out
    }
    onVisibleChanged: Qt.callLater(_update)
    onStackedChanged: Qt.callLater(_update)
    Component.onCompleted: Qt.callLater(_update)

    // ── Expanded header ───────────────────────────────────────────────────
    GlassRect {
        id: header
        readonly property Region region: Region { item: header; radius: header.radius }
        visible: !root.stacked
        // fades in when the group expands and out when it folds back
        property bool shown: false
        onVisibleChanged: {
            Qt.callLater(root._update)
            if (visible) Qt.callLater(() => header.shown = true)
            else shown = false
        }
        opacity: shown && !root.folding ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Appearance.durMed; easing.type: Easing.OutCubic } }
        Layout.fillWidth: true
        implicitHeight: 38
        radius: height / 2
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 5
            spacing: 6
            Label {
                text: root.appName
                font.weight: Font.Bold
                font.pixelSize: Appearance.fsTitle
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Button { text: "Show Less"; onClicked: root.collapse() }
            IconButton { icon: "close"; iconSize: 14; flat: false; onClicked: NotifService.clearApp(root.appName) }
        }
    }

    // ── Collapsed stack ───────────────────────────────────────────────────
    Item {
        visible: root.stacked
        Layout.fillWidth: true
        implicitHeight: topCard.implicitHeight + (root.items.length > 1 ? Math.min(2, root.items.length - 1) * 8 : 0)
        // Under the card: the peeking cards expand the stack too. The top card
        // handles its own clicks (stackTop), so its ✕ stays reachable.
        MouseArea {
            visible: root.items.length > 1
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.expand()
        }
        // The cards behind, peeking out below — each drawn only inside its own
        // band under the top card: the cards are translucent glass, so anything
        // placed *behind* the top card would show through it.
        Repeater {
            id: peeks
            model: root.stacked ? Math.min(2, Math.max(0, root.items.length - 1)) : 0
            onItemAdded: Qt.callLater(root._update)
            onItemRemoved: Qt.callLater(root._update)
            Item {
                id: band
                required property int index
                readonly property Region region: Region { item: band; radius: 6 }
                x: (index + 1) * 12
                width: parent.width - (index + 1) * 24
                y: topCard.implicitHeight + index * 8
                height: 8
                clip: true
                GlassRect {
                    width: parent.width
                    height: 40
                    y: parent.height - height
                    radius: Appearance.radiusNotif
                    shadow: false
                    opacity: 0.9 - band.index * 0.3
                }
            }
        }
        NotifCard {
            id: topCard
            width: parent.width
            n: root.items.length > 0 ? root.items[0] : ({})
            stackTop: root.items.length > 1
            onActivated: ShellState.closePopover()
            onStackClicked: root.expand()
            onStackCleared: NotifService.clearApp(root.appName)
        }
        Region { id: topRegion; item: topCard; radius: Appearance.radiusNotif }
    }

    // ── Expanded list ─────────────────────────────────────────────────────
    Repeater {
        id: list
        // Keyed by notifId: a revision (one notification marked read, one
        // arriving) updates the cards in place instead of rebuilding them all.
        model: ScriptModel { values: root.stacked ? [] : root.items; objectProp: "notifId" }
        onItemAdded: Qt.callLater(root._update)
        onItemRemoved: Qt.callLater(root._update)
        NotifCard {
            id: card
            required property var modelData
            required property int index
            readonly property Region region: Region { item: card; radius: Appearance.radiusNotif }
            Layout.fillWidth: true
            n: modelData
            onActivated: ShellState.closePopover()

            // 0 = in its place in the list, 1 = folded under the stack's top
            // card (the group's top edge), the first two peeking a little
            // smaller like the collapsed stack, the rest hidden beneath it.
            property real fold: root._fanOut ? 1 : 0
            Component.onCompleted: if (fold > 0) Qt.callLater(() => card.fold = 0)
            Connections {
                target: root
                function onFoldingChanged() { if (root.folding) card.fold = 1 }
            }
            Behavior on fold { NumberAnimation { duration: Appearance.durMed; easing.type: Easing.OutCubic } }
            z: -index
            transformOrigin: Item.Top
            transform: Translate { y: -card.y * card.fold }
            scale: 1 - card.fold * Math.min(card.index, 2) * 0.04
            opacity: card.index < 3 ? 1 : 1 - card.fold
            onFoldChanged: region.changed()
        }
    }
}
