// BarText.qml — menu-bar label: 13px, medium, like the macOS menu bar.
import QtQuick
import qs.config
import qs.components

Label {
    property bool bold: false
    font.pixelSize: Appearance.fsBody
    font.weight: bold ? Font.Bold : Font.Medium
    font.features: { "tnum": 1 }
}
