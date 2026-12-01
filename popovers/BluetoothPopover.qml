import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components
import "../controlcenter"

Item {
    implicitWidth: 320
    implicitHeight: col.implicitHeight + 24
    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8
        RowLayout {
            Label { text: "Bluetooth"; font.weight: Font.Bold; font.pixelSize: Appearance.fsTitle; Layout.fillWidth: true }
            Toggle { checked: BluetoothService.enabled; onToggled: (c) => BluetoothService.setEnabled(c) }
        }
        BluetoothList { Layout.fillWidth: true; maxHeight: 340 }
        Separator {}
        Button { Layout.fillWidth: true; text: "Bluetooth Settings…"; onClicked: ShellState.openSettings("bluetooth") }
    }
}
