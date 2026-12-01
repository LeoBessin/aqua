import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import qs.components
import "../../controlcenter"
import ".."

Page {
    title: "Bluetooth"
    subtitle: BluetoothService.available ? "Nearby devices appear while this page is open." : "No Bluetooth adapter found."
    Section {
        ToggleRow { label: "Bluetooth"; icon: "bluetooth"; iconTint: "#0a84ff"; checked: BluetoothService.enabled; onToggled: (c) => BluetoothService.setEnabled(c) }
        SettingRow {
            label: "Discoverable as"
            sublabel: BluetoothService.adapter ? BluetoothService.adapter.name : ""
            last: true
            Button { text: "Blueman…"; onClicked: Quickshell.execDetached(["blueman-manager"]) }
        }
    }
    Label { text: "Devices"; font.weight: Font.DemiBold; Layout.leftMargin: 4 }
    Card {
        Layout.fillWidth: true
        implicitHeight: list.implicitHeight + 12
        BluetoothList { id: list; anchors.fill: parent; anchors.margins: 6; maxHeight: 460 }
    }
}
