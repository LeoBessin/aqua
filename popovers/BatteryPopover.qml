import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components

Item {
    implicitWidth: 300
    implicitHeight: col.implicitHeight + 28
    ColumnLayout {
        id: col
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10
        RowLayout {
            Label { text: "Battery"; font.weight: Font.Bold; font.pixelSize: Appearance.fsTitle; Layout.fillWidth: true }
            Label { text: BatteryService.laptopPercent + "%"; font.weight: Font.DemiBold }
        }
        Label {
            text: (BatteryService.acOnline ? "Power Source: Power Adapter" : "Power Source: Battery")
                  + (BatteryService.laptopTime ? "\n" + BatteryService.laptopTime + (BatteryService.laptopCharging ? " until full" : " remaining") : "")
            secondary: true
            font.pixelSize: Appearance.fsSmall
        }
        Separator {}
        BatteryRings { Layout.fillWidth: true; ring: 48 }
        Separator {}
        Button {
            Layout.fillWidth: true
            text: "Battery Settings…"
            onClicked: ShellState.openSettings("power")
        }
    }
}
