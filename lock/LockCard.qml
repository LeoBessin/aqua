// LockCard.qml — a lock-screen widget card in real frosted glass: the
// wallpaper behind the card, blurred (the lock surface draws the wallpaper
// itself, so it can sample exactly what is under the card), a light veil and
// a hairline rim. Two sizes, like macOS widgets: "small" (square) and
// "medium" (double width).
import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import qs.config

ClippingRectangle {
    id: root
    property string size: "small"
    property Item backdrop                 // the wallpaper Image to frost
    // Widgets with nothing to show set `show: false` (not `visible`: the
    // Loader follows this, and binding it to `visible` would loop).
    property bool show: true
    default property alias content: body.data

    readonly property int unit: 172
    readonly property int gap: 16
    implicitWidth: size === "medium" ? unit * 2 + gap : unit
    implicitHeight: unit
    radius: 24
    color: Qt.rgba(0, 0, 0, 0.25)          // until the backdrop is ready

    // Where this card sits on the backdrop, plus a margin so the blur has real
    // pixels to pull from at the edges (no dark fringe).
    readonly property int m: 48
    // mapToItem() isn't reactive: refresh once laid out, and periodically so the
    // frost follows the card when the clock area moves.
    property point at: Qt.point(0, 0)
    function _place() { if (backdrop) at = mapToItem(backdrop, 0, 0) }
    Component.onCompleted: Qt.callLater(_place)
    Timer { interval: 250; running: true; repeat: true; onTriggered: root._place() }

    ShaderEffectSource {
        id: src
        x: -root.m; y: -root.m
        width: root.width + root.m * 2
        height: root.height + root.m * 2
        visible: false
        sourceItem: root.backdrop
        sourceRect: Qt.rect(root.at.x - root.m, root.at.y - root.m, width, height)
    }
    MultiEffect {
        anchors.fill: src
        source: src
        visible: !!root.backdrop
        autoPaddingEnabled: false
        blurEnabled: true
        blur: 1.0
        blurMax: 64
        saturation: 0.25
        brightness: 0.04
    }
    Rectangle { anchors.fill: parent; color: Qt.rgba(1, 1, 1, 0.10) }
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.16)
    }
    Item {
        id: body
        anchors.fill: parent
        anchors.margins: 16
    }
}
