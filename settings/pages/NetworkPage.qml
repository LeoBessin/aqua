import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import qs.components
import "../../controlcenter"
import ".."

Page {
    title: "Wi-Fi"
    Section {
        ToggleRow { label: "Wi-Fi"; icon: "wifi"; iconTint: "#0a84ff"; checked: NetworkService.wifiEnabled; onToggled: (c) => NetworkService.setWifiEnabled(c) }
        SettingRow { visible: NetworkService.wired; label: "Ethernet"; sublabel: "Connected"; icon: "lan"; iconTint: "#30d158" }
        SettingRow {
            label: NetworkService.connected ? NetworkService.label : "Not connected"
            sublabel: NetworkService.connected ? "↑ " + NetworkService.formatSpeed(NetworkService.txSpeed) + "   ↓ " + NetworkService.formatSpeed(NetworkService.rxSpeed) : ""
            last: true
            Button { text: "Advanced…"; onClicked: Quickshell.execDetached(["nm-connection-editor"]) }
        }
    }
    Label { text: "Networks"; font.weight: Font.DemiBold; Layout.leftMargin: 4 }
    Card {
        Layout.fillWidth: true
        implicitHeight: list.implicitHeight + 12
        WifiList { id: list; anchors.fill: parent; anchors.margins: 6; maxHeight: 420 }
    }
}
