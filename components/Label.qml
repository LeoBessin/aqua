// Label.qml — text with the shell's font and colour defaults.
import QtQuick
import qs.config

Text {
    property bool secondary: false
    property bool tertiary: false
    property bool mono: false

    color: tertiary ? Appearance.fg3 : secondary ? Appearance.fg2 : Appearance.fg
    font.family: mono ? Appearance.fontMono : Appearance.font
    font.pixelSize: Appearance.fsBody
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
    renderType: Text.NativeRendering

    Behavior on color { ColorAnimation { duration: Appearance.durFast } }
}
