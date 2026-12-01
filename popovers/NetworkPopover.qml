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
            Label { text: "Wi-Fi"; font.weight: Font.Bold; font.pixelSize: Appearance.fsTitle; Layout.fillWidth: true }
            Toggle { checked: NetworkService.wifiEnabled; onToggled: (c) => NetworkService.setWifiEnabled(c) }
        }
        RowLayout {
            visible: NetworkService.wired
            Icon { name: "lan"; size: 18; color: Appearance.accent }
            Label { text: "Ethernet connected"; Layout.fillWidth: true }
        }
        WifiList { Layout.fillWidth: true; maxHeight: 340 }
        Separator {}
        Button { Layout.fillWidth: true; text: "Network Settings…"; onClicked: ShellState.openSettings("network") }
    }
}
