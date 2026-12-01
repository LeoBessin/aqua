import QtQuick
import qs.config
import qs.services
import ".."

BarItem {
    show: BluetoothService.available
    popover: "bluetooth"
    BarIcon {
        name: !BluetoothService.enabled ? "bluetooth_disabled"
            : BluetoothService.connected.length > 0 ? "bluetooth_connected" : "bluetooth"
        opacity: BluetoothService.enabled ? 1 : 0.55
    }
}
