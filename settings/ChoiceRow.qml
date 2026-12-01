import QtQuick
import qs.components

SettingRow {
    id: r
    property var model: []
    property var current
    signal selected(var value)
    SegmentedControl { model: r.model; current: r.current; onSelected: (v) => r.selected(v) }
}
