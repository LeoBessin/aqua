// Slider.qml — the Control Center slider: a thick rounded track that fills from
// the left, with the icon drawn inside it. Emits `moved(value)` while dragging
// (0–1); the owner writes the value to its service and binds `value` back.
import QtQuick
import qs.config

Item {
    id: root
    property real value: 0
    property string icon: ""
    property bool compact: false
    property color fillColor: Appearance.dark ? "#ffffff" : "#ffffff"
    property real from: 0
    signal moved(real value)
    signal iconClicked

    implicitHeight: compact ? 22 : 28
    implicitWidth: 200

    readonly property real _shown: ma.pressed ? ma.dragValue : value

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: Appearance.control
        border.width: 1
        border.color: Appearance.separator
        clip: true

        Rectangle {
            height: parent.height
            width: Math.max(parent.height, parent.width * Math.max(0, Math.min(1, root._shown)))
            radius: height / 2
            color: root.fillColor
            Behavior on width { enabled: !ma.pressed; NumberAnimation { duration: Appearance.durFast } }
        }
    }
    Icon {
        visible: root.icon !== ""
        x: (root.height - width) / 2
        anchors.verticalCenter: parent.verticalCenter
        name: root.icon
        size: root.height * 0.62
        fill: 1
        color: "#3a3a3c"
        MouseArea {
            anchors.fill: parent
            anchors.margins: -4
            cursorShape: Qt.PointingHandCursor
            onClicked: root.iconClicked()
        }
    }
    MouseArea {
        id: ma
        property real dragValue: 0
        anchors.fill: parent
        anchors.leftMargin: root.icon !== "" ? root.height : 0
        cursorShape: Qt.PointingHandCursor
        function _v(mx) { return Math.max(root.from, Math.min(1, (mx + anchors.leftMargin) / root.width)) }
        onPressed: (m) => { dragValue = _v(m.x); root.moved(dragValue) }
        onPositionChanged: (m) => { if (pressed) { dragValue = _v(m.x); root.moved(dragValue) } }
        onWheel: (w) => root.moved(Math.max(root.from, Math.min(1, root.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
