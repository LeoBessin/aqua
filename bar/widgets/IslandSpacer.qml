// IslandSpacer.qml — keeps neighbouring widgets clear of the Dynamic Island.
import QtQuick
import qs.config
import ".."

BarItem {
    show: Settings.island.enabled
    interactive: false
    Item { implicitWidth: 196; implicitHeight: 1 }
}
