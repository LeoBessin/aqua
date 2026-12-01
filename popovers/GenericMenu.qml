// GenericMenu.qml — a plain menu from ShellState.popoverData.items (see MenuList).
import QtQuick
import qs.config
import qs.services
import qs.components

Item {
    implicitWidth: Math.max(220, list.implicitWidth + 12)
    implicitHeight: list.implicitHeight + 12
    property real radius: Appearance.radiusMd
    property string placement: ShellState.popoverData && ShellState.popoverData.placement ? ShellState.popoverData.placement : "anchor"
    MenuList {
        id: list
        anchors.fill: parent
        anchors.margins: 6
        items: ShellState.popoverData ? ShellState.popoverData.items : []
        onTriggered: ShellState.closePopover()
    }
}
