// NotificationCenter.qml — macOS (Sonoma and later) Notification Center: no
// panel, just glass cards floating down the right edge. Notifications are
// grouped by app (stacked), the Calendar widget sits under them.
//
// `bare` tells PopoverHost to draw no card of its own; every glass piece here
// lists its blur Region in `blurRegions` instead (see Banners for the same
// pattern). Scrolling moves items without changing their own geometry, so the
// regions are told to refresh then.
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import qs.components

Item {
    id: root
    property string placement: "right"
    property bool bare: true
    implicitWidth: Appearance.ncWidth
    implicitHeight: 10000           // clamped by the host to the screen height

    property var blurRegions: []
    function _update() {
        var out = []
        if (dndPill.visible) out.push(dndPill.region)
        if (clearPill.visible) out.push(clearPill.region)
        for (var i = 0; i < groups.count; i++) {
            var g = groups.itemAt(i)
            if (g && g.visible) out = out.concat(g.regions)
        }
        out.push(calCard.region)
        blurRegions = out
    }
    function _refresh() { for (var i = 0; i < blurRegions.length; i++) blurRegions[i].changed() }
    Component.onCompleted: Qt.callLater(_update)

    // Opening marks everything read after a moment, like the old center.
    Timer { interval: 800; running: true; onTriggered: NotifService.markAllRead() }

    ScrollArea {
        id: scroll
        // The scroll area clips, so it reaches `sp` past the cards on each side
        // and the content is inset by as much: the cards stay put, their glass
        // shadows fit inside the clip instead of being cut off square.
        readonly property int sp: Appearance.glassShadowReach
        anchors.fill: parent
        anchors.margins: 6
        anchors.leftMargin: 6 - sp
        anchors.rightMargin: 6 - sp
        barInset: sp
        onContentYChanged: root._refresh()
        onContentHeightChanged: Qt.callLater(root._refresh)

        // Also inset 8px on the left so each card's hover close button (6px
        // outside its top-left corner) isn't clipped.
        ColumnLayout {
            x: 8 + scroll.sp
            y: 8
            width: parent.width - 8 - scroll.sp * 2
            spacing: 10

            // Small glass pills, right-aligned like macOS's "Show Less" / clear.
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 2
                spacing: 6
                Item { Layout.fillWidth: true }
                Pill {
                    id: dndPill
                    icon: NotifService.dnd ? "do_not_disturb_on" : "do_not_disturb_off"
                    text: NotifService.dnd ? "Do Not Disturb" : ""
                    on: NotifService.dnd
                    onClicked: NotifService.toggleDnd()
                }
                Pill {
                    id: clearPill
                    visible: NotifService.historyModel.count > 0
                    onVisibleChanged: Qt.callLater(root._update)
                    text: "Clear All"
                    onClicked: NotifService.clearAll()
                }
            }

            Repeater {
                id: groups
                model: NotifService.appGroupsModel
                onItemAdded: Qt.callLater(root._update)
                onItemRemoved: Qt.callLater(root._update)
                delegate: NotifGroup {
                    required property var model
                    Layout.fillWidth: true
                    appName: model.appName
                    collapsed: model.collapsed
                    onRegionsChanged: Qt.callLater(root._update)
                }
            }

            // ── Widgets ───────────────────────────────────────────────────
            GlassRect {
                id: calCard
                readonly property Region region: Region { item: calCard; radius: calCard.radius }
                Layout.fillWidth: true
                Layout.topMargin: 6
                implicitHeight: cal.implicitHeight + Appearance.padLg * 2
                radius: Appearance.radiusXl
                CalendarGrid {
                    id: cal
                    anchors.fill: parent
                    anchors.margins: Appearance.padLg
                }
            }
            Item { implicitHeight: scroll.sp }   // room for the last card's shadow
        }
    }
}
