// Pill.qml — a small floating glass button (icon and/or text) for the
// Notification Center's own controls. Carries its blur Region like the cards.
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components

GlassRect {
    id: root
    property string icon: ""
    property string text: ""
    property bool on: false
    signal clicked
    readonly property Region region: Region { item: root; radius: root.radius }

    implicitHeight: 30
    implicitWidth: row.implicitWidth + (text !== "" ? 24 : 16)
    radius: height / 2
    color: ma.containsMouse ? Appearance.glassStrong : Appearance.glass

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 5
        Icon {
            visible: root.icon !== ""
            name: root.icon
            size: 16
            fill: root.on ? 1 : 0
            color: root.on ? Appearance.accent : Appearance.fg
        }
        Label {
            visible: root.text !== ""
            text: root.text
            font.weight: Font.DemiBold
            font.pixelSize: Appearance.fsSmall
        }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
