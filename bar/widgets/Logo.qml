// Logo.qml — the "Apple menu": system actions.
import QtQuick
import qs.config
import qs.services
import qs.components
import ".."

BarItem {
    id: root
    popover: "system"
    readonly property string glyph: option("glyph", "arch")
    Label {
        visible: root.glyph !== "dots"
        text: root.glyph === "apple" ? "" : ""
        font.family: Appearance.fontNerd
        font.pixelSize: Appearance.barIcon + 1
    }
    BarIcon {
        visible: root.glyph === "dots"
        name: "apps"
        fill: 1
    }
}
