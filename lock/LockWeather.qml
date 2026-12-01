// LockWeather.qml — medium: place, big temperature and condition on the left,
// the next hours on the right (sunrise/sunset spliced in, like the bar card).
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components

LockCard {
    id: root
    size: "medium"
    show: WeatherService.ready

    RowLayout {
        anchors.fill: parent
        spacing: 14
        ColumnLayout {
            Layout.fillHeight: true
            Layout.preferredWidth: 128
            spacing: 0
            RowLayout {
                spacing: 4
                Icon { name: "near_me"; fill: 1; size: 12; color: "#ffffff" }
                Label {
                    text: WeatherService.locationName || "Weather"
                    color: "#ffffff"
                    font.weight: Font.DemiBold
                    font.pixelSize: Appearance.fsSmall
                    Layout.maximumWidth: 112
                }
            }
            Label {
                text: Math.round(WeatherService.temp) + "°"
                color: "#ffffff"
                font.pixelSize: 52
                font.weight: Font.Light
                Layout.topMargin: -4
            }
            Item { Layout.fillHeight: true }
            Icon {
                name: WeatherService.codeIcon(WeatherService.code, WeatherService.isDay)
                fill: 1; size: 20; color: "#ffffff"
                horizontalAlignment: Text.AlignLeft
            }
            Label {
                text: WeatherService.codeLabel(WeatherService.code)
                color: "#ffffff"
                font.weight: Font.DemiBold
                font.pixelSize: Appearance.fsSmall
                Layout.maximumWidth: 128
            }
            Label {
                text: "H:" + Math.round(WeatherService.todayMax) + "°  L:" + Math.round(WeatherService.todayMin) + "°"
                color: "#ccffffff"
                font.pixelSize: Appearance.fsSmall
            }
        }
        Rectangle { Layout.fillHeight: true; implicitWidth: 1; color: "#26ffffff" }
        Row {
            id: hours
            Layout.fillWidth: true
            Layout.fillHeight: true
            readonly property int n: Math.min(5, WeatherService.hourlyModel.count)
            Repeater {
                model: WeatherService.hourlyModel
                delegate: Column {
                    required property var model
                    required property int index
                    visible: index < hours.n
                    width: hours.width / Math.max(1, hours.n)
                    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
                    spacing: 8
                    Label {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: model.label
                        color: "#ccffffff"
                        font.pixelSize: Appearance.fsCaption
                        font.weight: Font.DemiBold
                    }
                    Icon {
                        width: parent.width
                        name: model.kind === "sun" ? WeatherService.sunIcon : WeatherService.codeIcon(model.code, model.isDay === 1)
                        fill: 1; size: 22
                        color: model.kind === "sun" ? Appearance.weatherSun : "#ffffff"
                    }
                    Label {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: Math.round(model.temp) + "°"
                        color: "#ffffff"
                        font.pixelSize: Appearance.fsBody
                        font.weight: Font.DemiBold
                    }
                }
            }
        }
    }
}
