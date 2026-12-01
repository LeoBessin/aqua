import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components
import ".."

Page {
    title: "Weather"
    readonly property bool fixed: typeof Settings.weather.latitude === "number" && typeof Settings.weather.longitude === "number"
    WeatherCard { Layout.fillWidth: true; Layout.maximumWidth: 420 }
    Section {
        ChoiceRow {
            label: "Units"
            model: [{ label: "°C, km/h", value: "metric" }, { label: "°F, mph", value: "imperial" }]
            current: Settings.weather.units
            onSelected: (v) => Settings.weather.units = v
        }
        ChoiceRow {
            label: "Location"
            sublabel: fixed ? "Fixed coordinates" : "Automatic: nearby Wi-Fi (BeaconDB), then IP — currently " + (WeatherService.locationName || "unknown")
            model: [{ label: "Automatic", value: false }, { label: "Fixed", value: true }]
            current: fixed
            onSelected: (v) => {
                if (v) { Settings.weather.latitude = Math.round(WeatherService.latitude * 1e4) / 1e4; Settings.weather.longitude = Math.round(WeatherService.longitude * 1e4) / 1e4
                         Settings.weather.locationName = WeatherService.locationName }
                else { Settings.weather.latitude = null; Settings.weather.longitude = null }
            }
        }
        FieldRow {
            visible: fixed
            label: "Latitude"
            value: fixed ? String(Settings.weather.latitude) : ""
            onCommitted: (v) => { var n = parseFloat(v); if (!isNaN(n)) Settings.weather.latitude = n }
        }
        FieldRow {
            visible: fixed
            label: "Longitude"
            value: fixed ? String(Settings.weather.longitude) : ""
            onCommitted: (v) => { var n = parseFloat(v); if (!isNaN(n)) Settings.weather.longitude = n }
        }
        FieldRow {
            visible: fixed
            label: "Place name"
            value: Settings.weather.locationName
            onCommitted: (v) => Settings.weather.locationName = v
        }
        SettingRow {
            label: WeatherService.loading ? "Updating…" : WeatherService.stale ? "Out of date" : "Up to date"
            last: true
            Button { text: "Refresh"; onClicked: WeatherService.refresh() }
        }
    }
}
