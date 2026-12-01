// LumenMark.qml — Lumen's icon: a white sparkle on a soft purple→pink→orange→
// blue gradient tile (in the spirit of Apple Intelligence).
import QtQuick
import qs.components

Rectangle {
    id: root
    property real size: 28
    width: size
    height: size
    radius: size * 0.28
    gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0.0; color: "#8e5cff" }
        GradientStop { position: 0.38; color: "#ff5c9a" }
        GradientStop { position: 0.68; color: "#ff9f45" }
        GradientStop { position: 1.0; color: "#3db4ff" }
    }
    Icon {
        anchors.centerIn: parent
        name: "auto_awesome"
        fill: 1
        size: root.size * 0.62
        color: "#ffffff"
    }
}
