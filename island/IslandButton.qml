// IslandButton.qml — round button on the island's black surface.
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.config
import qs.components

Rectangle {
    id: ib
    property string icon
    property string tip
    signal clicked
    implicitWidth: 30
    implicitHeight: 30
    radius: 15
    color: ibMa.containsMouse ? Qt.rgba(1, 1, 1, 0.22) : Appearance.islandControl
    Icon { anchors.centerIn: parent; name: ib.icon; size: 16; color: Appearance.islandFg }
    MouseArea { id: ibMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ib.clicked() }
}
