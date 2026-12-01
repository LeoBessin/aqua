import QtQuick
import qs.config
import qs.services
import qs.components
import ".."

BarItem {
    id: root
    show: BatteryService.hasLaptop
    popover: "battery"
    BarText {
        visible: root.option("percent", true)
        text: BatteryService.laptopPercent + "%"
    }
    BatteryGlyph {
        percent: BatteryService.laptopPercent
        charging: BatteryService.laptopCharging
    }
}
