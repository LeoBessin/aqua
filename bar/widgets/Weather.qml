import QtQuick
import qs.config
import qs.services
import qs.components
import ".."

BarItem {
    id: root
    popover: "weather"
    show: WeatherService.ready
    onRightClicked: WeatherService.refresh()
    onClicked: WeatherService.refreshIfStale()
    BarIcon { name: WeatherService.codeIcon(WeatherService.code, WeatherService.isDay); fill: 1 }
    BarText {
        text: Math.round(WeatherService.temp) + "°"
        opacity: WeatherService.stale ? 0.55 : 1
    }
    BarText {
        visible: root.option("label", false)
        text: WeatherService.codeLabel(WeatherService.code)
        secondary: true
    }
}
