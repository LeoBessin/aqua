// Icon.qml — a Material Symbols Rounded glyph, the shell's SF-Symbols stand-in.
// `name` is the ligature ("wifi", "battery_full"…).
//
// Never animate `size` or `fill`: every distinct pixel size or FILL value is a
// new font variation with its own glyph cache that Qt never frees, so a
// per-frame change leaks (the dock's Launchpad glyph grew the shell by GBs).
// Scale the item instead, and let `fill` switch instantly.
import QtQuick
import qs.config

Text {
    id: root
    property string name: ""
    property real size: Appearance.iconMd
    property real fill: 0
    property int weight: 400

    text: name
    color: Appearance.fg
    font.family: Appearance.fontIcon
    font.pixelSize: Math.round(size)
    font.variableAxes: ({ "FILL": root.fill >= 0.5 ? 1 : 0, "wght": root.weight, "opsz": Math.round(Math.max(20, Math.min(48, root.size))) })
    renderType: Text.NativeRendering
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter

    Behavior on color { ColorAnimation { duration: Appearance.durFast } }
}
