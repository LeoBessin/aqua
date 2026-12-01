import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import ".."

BarItem {
    id: root
    popover: "network"
    BarIcon { name: NetworkService.icon(); fill: 1 }
    BarText {
        visible: root.option("name", false) && NetworkService.connected
        text: NetworkService.label
        Layout.maximumWidth: 120
    }
}
