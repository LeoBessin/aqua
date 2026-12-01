// Glyph.qml — a Material Symbols Rounded icon (installed system-wide, so the
// sddm user can load it).
import QtQuick

Text {
    property string name: ""
    property real size: 20
    property real fill: 0
    text: name
    color: "#ffffff"
    font.family: "Material Symbols Rounded"
    font.pixelSize: size
    font.variableAxes: ({ "FILL": fill, "wght": 400, "opsz": Math.max(20, Math.min(48, size)) })
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
}
