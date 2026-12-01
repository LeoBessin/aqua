// SliderRow.qml — label, slider, live value. Maps the 0–1 slider to [from, to].
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components

SettingRow {
    id: r
    property real from: 0
    property real to: 1
    property real value: 0
    property real stepSize: 0
    property string suffix: ""
    property int decimals: 0
    signal moved(real value)
    RowLayout {
        spacing: 10
        Slider {
            implicitWidth: 220
            compact: true
            fillColor: Appearance.accent
            value: (r.value - r.from) / (r.to - r.from)
            onMoved: (v) => {
                var x = r.from + v * (r.to - r.from)
                if (r.stepSize > 0) x = Math.round(x / r.stepSize) * r.stepSize
                r.moved(x)
            }
        }
        Label {
            text: r.value.toFixed(r.decimals) + r.suffix
            secondary: true
            font.features: { "tnum": 1 }
            Layout.preferredWidth: 52
            horizontalAlignment: Text.AlignRight
        }
    }
}
