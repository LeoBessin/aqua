// Equalizer.qml — the little animated bars of a playing track.
import QtQuick
import qs.config

Row {
    id: root
    property color color: Appearance.accent
    property bool running: true
    spacing: 2
    Repeater {
        model: 4
        Rectangle {
            id: bar
            required property int index
            width: 3
            height: 4
            radius: 1.5
            anchors.bottom: parent.bottom
            color: root.color
            SequentialAnimation on height {
                running: root.running
                loops: Animation.Infinite
                NumberAnimation { to: 6 + (bar.index * 7) % 10; duration: 260 + bar.index * 60; easing.type: Easing.InOutSine }
                NumberAnimation { to: 14 - (bar.index * 3) % 6; duration: 200 + bar.index * 45; easing.type: Easing.InOutSine }
                NumberAnimation { to: 4; duration: 240 + bar.index * 30; easing.type: Easing.InOutSine }
            }
        }
    }
}
