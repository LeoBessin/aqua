// FrostCard.qml — a widget card in real frosted glass, the same look as the
// aqua lock screen: the wallpaper under the card, blurred, with a light veil
// and a hairline rim. Rounded by masking (no Quickshell here: SDDM themes are
// plain Qt Quick).
import QtQuick
import QtQuick.Effects

Item {
    id: root
    property Item backdrop
    property real radius: 24
    default property alias content: body.data
    implicitWidth: 172
    implicitHeight: 172

    readonly property int m: 48
    property point at: Qt.point(0, 0)
    function place() { if (backdrop) at = mapToItem(backdrop, 0, 0) }
    Component.onCompleted: Qt.callLater(place)
    Timer { interval: 250; running: true; repeat: true; onTriggered: root.place() }

    ShaderEffectSource {
        id: src
        visible: false
        width: root.width + root.m * 2
        height: root.height + root.m * 2
        sourceItem: root.backdrop
        sourceRect: Qt.rect(root.at.x - root.m, root.at.y - root.m, width, height)
    }
    // Blurred patch, cropped back to the card and rounded via a mask.
    Item {
        id: frost
        anchors.fill: parent
        visible: false
        layer.enabled: true
        MultiEffect {
            x: -root.m; y: -root.m
            width: src.width; height: src.height
            source: src
            autoPaddingEnabled: false
            blurEnabled: true
            blur: 1.0
            blurMax: 64
            saturation: 0.25
            brightness: 0.04
        }
        Rectangle { anchors.fill: parent; color: Qt.rgba(1, 1, 1, 0.10) }
    }
    Rectangle {
        id: mask
        anchors.fill: parent
        radius: root.radius
        visible: false
        layer.enabled: true
    }
    MultiEffect {
        anchors.fill: parent
        source: frost
        maskEnabled: true
        maskSource: mask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }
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
