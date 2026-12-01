import QtQuick
import qs.config
import qs.components

Item {
    implicitWidth: 340
    implicitHeight: wc.implicitHeight + 12
    property real radius: Appearance.radiusXl
    WeatherCard { id: wc; anchors.fill: parent; anchors.margins: 6 }
}
