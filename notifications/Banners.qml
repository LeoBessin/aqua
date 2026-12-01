// Banners.qml — macOS-style notification banners, top-right, newest on top,
// up to 4. Used when Settings.island.notifications is "banner" or "both".
// Hover pauses the timeout; each card gets its own blur region.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

PanelWindow {
    id: root
    required property var modelData
    screen: modelData

    readonly property bool enabled_: Settings.island.notifications !== "island"
    readonly property bool forThisScreen: CompositorService.focusedOutput === "" || CompositorService.focusedOutput === modelData.name

    anchors { top: true; right: true }
    // The card column is inset 8px top-left so each card's hover close button,
    // 6px outside its corner, stays inside the window.
    margins.top: 0
    margins.right: 8
    implicitWidth: 368
    implicitHeight: Math.max(1, col.implicitHeight + 8)
    color: "transparent"
    surfaceFormat.opaque: false
    visible: enabled_ && model.count > 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aqua-banners"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    BackgroundEffect.blurRegion: Region { regions: root._regions }
    property var _regions: []
    function _updateRegions() {
        var out = []
        for (var i = 0; i < rep.count; i++) { var it = rep.itemAt(i); if (it) out.push(it.region) }
        _regions = out
    }

    ListModel { id: model }
    Connections {
        target: NotifService
        enabled: root.enabled_ && root.forThisScreen
        function onToastRequested(data) {
            if (NotifService.centerOpen) return
            model.insert(0, { d: data, t: Date.now() })
            while (model.count > 4) model.remove(model.count - 1)
        }
    }

    ColumnLayout {
        id: col
        x: 8
        y: 8
        width: parent.width - 8
        spacing: 8
        Repeater {
            id: rep
            model: model
            onItemAdded: root._updateRegions()
            onItemRemoved: root._updateRegions()
            delegate: NotifCard {
                id: card
                required property var d
                required property int index
                readonly property Region region: Region { item: card; radius: Appearance.radiusNotif }
                Layout.fillWidth: true
                n: d
                banner: true
                onDismissed: model.remove(index)
                onActivated: if (index >= 0 && index < model.count) model.remove(index)
                opacity: 0
                Component.onCompleted: opacity = 1
                Behavior on opacity { NumberAnimation { duration: Appearance.durMed } }
                HoverHandler { id: h }
                Timer {
                    interval: Settings.notifications.timeoutMs
                    running: !h.hovered
                    onTriggered: if (card.index >= 0 && card.index < model.count) model.remove(card.index)
                }
            }
        }
    }
}
