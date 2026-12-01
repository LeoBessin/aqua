// MenuBarPage.qml — arrange the menu bar.
//
// Drag a widget chip between the Left / Center / Right zones (dropping onto a
// chip inserts before it), drag it to "Available widgets" to remove it, or drag
// from there into a zone to add it. Clicking a chip selects it and shows its
// options. Changes apply to the live bar immediately.
//
// Dragging uses a single floating ghost: chips themselves stay in their Flow
// (moving them would fight the layout), the ghost follows the pointer and is
// what the DropAreas see.
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components
import qs.bar
import ".."

Page {
    id: page
    title: "Menu Bar"
    subtitle: "Drag widgets to arrange them. Drop one on “Available widgets” to remove it."

    property string selected: ""
    readonly property var zones: ["left", "center", "right"]
    readonly property var used: Settings.bar.left.concat(Settings.bar.center, Settings.bar.right)
    readonly property var available: WidgetRegistry.widgets.filter(w => used.indexOf(w.id) < 0)

    function zoneOf(id) {
        for (var i = 0; i < zones.length; i++) if (Settings.bar[zones[i]].indexOf(id) >= 0) return zones[i]
        return ""
    }
    // Ending a drag. The ghost is hidden first and the move is applied a tick
    // later: applying it rebuilds the chip lists, which destroys the chip whose
    // DragHandler is still mid-release, and its remaining cleanup would never
    // run (that left the ghost stuck on screen).
    function endDrag() {
        ghost.Drag.active = false
        ghost.wid = ""
    }
    function finishDrop(zone, index) {
        var id = ghost.wid
        endDrag()
        if (id) Qt.callLater(() => page.place(id, zone, index))
    }
    // Move `id` into `zone` at `index` (or remove it when zone is "").
    function place(id, zone, index) {
        var from = zoneOf(id)
        var lists = {}
        zones.forEach(z => lists[z] = Settings.bar[z].slice())
        if (from) {
            var oldIdx = lists[from].indexOf(id)
            lists[from].splice(oldIdx, 1)
            if (from === zone && oldIdx < index) index--
        }
        if (zone) lists[zone].splice(Math.max(0, Math.min(index, lists[zone].length)), 0, id)
        zones.forEach(z => { if (JSON.stringify(lists[z]) !== JSON.stringify(Settings.bar[z])) Settings.bar[z] = lists[z] })
    }

    // ── Live preview strip ────────────────────────────────────────────────
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 40
        radius: Appearance.radiusMd
        color: Appearance.barGlass
        border.width: 1
        border.color: Appearance.separator
        Rectangle {
            visible: Settings.bar.center.indexOf("island") >= 0 && Settings.island.enabled
            anchors.horizontalCenter: parent.horizontalCenter
            width: 110; height: 22
            bottomLeftRadius: 9; bottomRightRadius: 9
            color: "#000"
        }
        Row {
            anchors.left: parent.left; anchors.leftMargin: 12; anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            Repeater { model: Settings.bar.left; Icon { required property string modelData; name: (WidgetRegistry.get(modelData) || { icon: "" }).icon; size: 16 } }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter; anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            Repeater { model: Settings.bar.center.filter(x => x !== "island"); Icon { required property string modelData; name: (WidgetRegistry.get(modelData) || { icon: "" }).icon; size: 16 } }
        }
        Row {
            anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            Repeater { model: Settings.bar.right; Icon { required property string modelData; name: (WidgetRegistry.get(modelData) || { icon: "" }).icon; size: 16 } }
        }
    }

    // ── Zones ─────────────────────────────────────────────────────────────
    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        Repeater {
            model: [{ z: "left", l: "Left" }, { z: "center", l: "Center" }, { z: "right", l: "Right" }]
            delegate: Zone {
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredWidth: modelData.z === "right" ? 2 : 1
                Layout.alignment: Qt.AlignTop
                zone: modelData.z
                label: modelData.l
            }
        }
    }

    Zone {
        Layout.fillWidth: true
        zone: ""
        label: "Available widgets"
    }

    // ── Options for the selected widget ───────────────────────────────────
    Section {
        id: optSec
        visible: page.selected !== ""
        readonly property var meta: WidgetRegistry.get(page.selected)
        title: meta ? meta.name : ""
        footer: meta ? meta.desc : ""
        SettingRow {
            label: "Position"
            sublabel: page.zoneOf(page.selected) || "Not in the bar"
            RowLayout {
                spacing: 4
                IconButton {
                    icon: "chevron_left"; flat: false; iconSize: 16
                    onClicked: { var z = page.zoneOf(page.selected); if (z) page.place(page.selected, z, Settings.bar[z].indexOf(page.selected) - 1) }
                }
                IconButton {
                    icon: "chevron_right"; flat: false; iconSize: 16
                    onClicked: { var z = page.zoneOf(page.selected); if (z) page.place(page.selected, z, Settings.bar[z].indexOf(page.selected) + 2) }
                }
                Button {
                    text: page.zoneOf(page.selected) ? "Remove" : "Add to Right"
                    destructive: page.zoneOf(page.selected) !== ""
                    onClicked: page.zoneOf(page.selected) ? page.place(page.selected, "", 0) : page.place(page.selected, "right", 0)
                }
            }
        }
        Repeater {
            model: optSec.meta && optSec.meta.options ? optSec.meta.options : []
            delegate: Loader {
                required property var modelData
                Layout.fillWidth: true
                sourceComponent: modelData.type === "bool" ? boolOpt : choiceOpt
                Component {
                    id: boolOpt
                    ToggleRow {
                        label: modelData.label
                        checked: Settings.option(page.selected, modelData.key, modelData.default)
                        onToggled: (c) => Settings.setOption(page.selected, modelData.key, c)
                    }
                }
                Component {
                    id: choiceOpt
                    ChoiceRow {
                        label: modelData.label
                        model: modelData.choices || []
                        current: Settings.option(page.selected, modelData.key, modelData.default)
                        onSelected: (v) => Settings.setOption(page.selected, modelData.key, v)
                    }
                }
            }
        }
    }

    // ── Bar style ─────────────────────────────────────────────────────────
    Section {
        title: "Style"
        ChoiceRow {
            label: "Shape"
            model: [{ label: "Transparent", value: "transparent" }, { label: "Full width", value: "flush" }, { label: "Floating", value: "floating" }]
            current: Settings.bar.style
            onSelected: (v) => Settings.bar.style = v
        }
        SliderRow {
            label: "Height"
            from: 24; to: 44; stepSize: 1; suffix: " px"
            value: Settings.bar.height
            onMoved: (v) => Settings.bar.height = Math.round(v)
        }
        SliderRow {
            visible: Settings.bar.style !== "transparent"
            label: "Opacity"
            from: 0.3; to: 1.4; decimals: 2; suffix: "×"
            value: Settings.bar.opacity
            onMoved: (v) => Settings.bar.opacity = v
        }
        ToggleRow { visible: Settings.bar.style === "transparent"; label: "Shade behind the bar"; checked: Settings.bar.shade; onToggled: (c) => Settings.bar.shade = c }
        ToggleRow { visible: Settings.bar.style !== "transparent"; label: "Outline"; checked: Settings.bar.showBorder; onToggled: (c) => Settings.bar.showBorder = c }
        ToggleRow { label: "Automatically hide"; checked: Settings.bar.autoHide; onToggled: (c) => Settings.bar.autoHide = c }
        ToggleRow { label: "Show on all displays"; checked: Settings.bar.allScreens; onToggled: (c) => Settings.bar.allScreens = c; last: true }
    }

    // ── Pieces ────────────────────────────────────────────────────────────
    component Zone: ColumnLayout {
        id: zoneRoot
        property string zone
        property string label
        readonly property var ids: zone ? Settings.bar[zone] : page.available.map(w => w.id)
        spacing: 6
        Label { text: zoneRoot.label; secondary: true; font.weight: Font.DemiBold; font.pixelSize: Appearance.fsSmall }
        DropArea {
            id: drop
            Layout.fillWidth: true
            implicitHeight: Math.max(52, flow.implicitHeight + 16)
            keys: ["aqua-widget"]
            Rectangle {
                anchors.fill: parent
                radius: Appearance.radiusMd
                color: drop.containsDrag ? Appearance.accentSoft : Appearance.card
                border.width: 1
                border.color: drop.containsDrag ? Appearance.accent : Appearance.separator
                Behavior on color { ColorAnimation { duration: Appearance.durFast } }
            }
            Flow {
                id: flow
                anchors.fill: parent
                anchors.margins: 8
                spacing: 6
                Repeater {
                    id: chips
                    model: zoneRoot.ids
                    delegate: Chip { required property string modelData; wid: modelData }
                }
            }
            Label {
                visible: zoneRoot.ids.length === 0
                anchors.centerIn: parent
                text: "Drop widgets here"
                tertiary: true
                font.pixelSize: Appearance.fsSmall
            }
            onDropped: (d) => {
                var idx = zoneRoot.ids.length
                if (zoneRoot.zone) {
                    // Insert before the first chip the drop point precedes.
                    for (var i = 0; i < chips.count; i++) {
                        var c = chips.itemAt(i)
                        var p = c.mapToItem(drop, 0, 0)
                        if (d.y < p.y + c.height && (d.y < p.y || d.x < p.x + c.width / 2)) { idx = i; break }
                    }
                }
                page.finishDrop(zoneRoot.zone, idx)
            }
        }
    }

    component Chip: Rectangle {
        id: chip
        property string wid
        readonly property var meta: WidgetRegistry.get(wid)
        implicitWidth: cr.implicitWidth + 18
        implicitHeight: 30
        radius: 15
        visible: meta !== null
        opacity: dh.active ? 0.35 : 1
        color: page.selected === wid ? Appearance.accent : chipMa.containsMouse ? Appearance.cardHover : Appearance.control
        border.width: 1
        border.color: Appearance.separator
        RowLayout {
            id: cr
            anchors.centerIn: parent
            spacing: 6
            Icon { name: chip.meta ? chip.meta.icon : ""; size: 16; color: page.selected === chip.wid ? Appearance.onAccent : Appearance.fg }
            Label {
                text: chip.meta ? chip.meta.name : chip.wid
                font.pixelSize: Appearance.fsSmall
                color: page.selected === chip.wid ? Appearance.onAccent : Appearance.fg
            }
        }
        MouseArea {
            id: chipMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: dh.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            onClicked: page.selected = page.selected === chip.wid ? "" : chip.wid
        }
        DragHandler {
            id: dh
            target: null
            onActiveChanged: {
                if (active) {
                    ghost.wid = chip.wid
                    var p = chip.mapToItem(page, 0, 0)
                    ghost.grab = Qt.point(centroid.pressPosition.x, centroid.pressPosition.y)
                    ghost.x = p.x
                    ghost.y = p.y
                    ghost.Drag.active = true
                } else {
                    // A DropArea may take it (finishDrop); if none does, just
                    // put the ghost away.
                    ghost.Drag.drop()
                    page.endDrag()
                }
            }
            onCentroidChanged: {
                if (!active) return
                var p = chip.mapToItem(page, centroid.position.x, centroid.position.y)
                ghost.x = p.x - ghost.grab.x
                ghost.y = p.y - ghost.grab.y
            }
        }
    }

    // The dragged chip's stand-in; DropAreas react to it.
    Rectangle {
        id: ghost
        property string wid: ""
        property point grab: Qt.point(0, 0)
        readonly property var meta: WidgetRegistry.get(wid)
        parent: page
        z: 1000
        visible: wid !== ""
        width: gr.implicitWidth + 18
        height: 30
        radius: 15
        color: Appearance.accent
        Drag.keys: ["aqua-widget"]
        Drag.hotSpot.x: grab.x
        Drag.hotSpot.y: grab.y
        layer.enabled: true
        RowLayout {
            id: gr
            anchors.centerIn: parent
            spacing: 6
            Icon { name: ghost.meta ? ghost.meta.icon : ""; size: 16; color: Appearance.onAccent }
            Label { text: ghost.meta ? ghost.meta.name : ""; font.pixelSize: Appearance.fsSmall; color: Appearance.onAccent }
        }
    }
}
