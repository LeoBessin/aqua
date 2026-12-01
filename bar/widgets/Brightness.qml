import QtQuick
import qs.config
import qs.services
import ".."

BarItem {
    show: BrightnessService.available
    onClicked: BrightnessService.setPercent(BrightnessService.percent > 50 ? 30 : 100)
    onScrolled: (d) => BrightnessService.step(d > 0 ? 5 : -5)
    BarIcon {
        name: BrightnessService.percent > 66 ? "brightness_high" : BrightnessService.percent > 33 ? "brightness_medium" : "brightness_low"
        fill: 1
    }
}
