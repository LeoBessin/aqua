import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components
import ".."

BarItem {
    show: NetworkService.connected
    interactive: false
    ColumnLayout {
        spacing: -2
        Label { text: "↑ " + NetworkService.formatSpeed(NetworkService.txSpeed); mono: true; font.pixelSize: 9; Layout.alignment: Qt.AlignRight }
        Label { text: "↓ " + NetworkService.formatSpeed(NetworkService.rxSpeed); mono: true; font.pixelSize: 9; Layout.alignment: Qt.AlignRight }
    }
}
