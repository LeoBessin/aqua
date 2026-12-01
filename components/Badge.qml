import QtQuick
import qs.config

Rectangle {
    property alias text: t.text
    property color tint: Appearance.red
    implicitHeight: 16
    implicitWidth: Math.max(16, t.implicitWidth + 9)
    radius: 8
    color: tint
    Label {
        id: t
        anchors.centerIn: parent
        color: Appearance.onColor(parent.tint)
        font.pixelSize: 10
        font.weight: Font.Bold
    }
}
