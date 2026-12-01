// Chip.qml — a small frosted pill (icon + label) that opens a list to pick
// from (user, session, keyboard layout). Only interactive with 2+ items.
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property string icon: ""
    property string text: ""
    property var items: []
    property int currentIndex: -1
    property color accent: "#0a84ff"
    readonly property bool interactive: items.length > 1
    property bool open: false
    signal picked(int index)
    signal closed()

    implicitWidth: row.implicitWidth + 22
    implicitHeight: 28

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.open ? Qt.rgba(1, 1, 1, 0.28) : ma.containsMouse && root.interactive ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(1, 1, 1, 0.14)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.18)
        Behavior on color { ColorAnimation { duration: 120 } }
    }
    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Glyph { name: root.icon; size: 15 }
        Txt { text: root.text; font.pixelSize: 12; font.weight: Font.Medium; Layout.maximumWidth: 180 }
        Glyph { visible: root.interactive; name: root.open ? "expand_more" : "expand_less"; size: 15; color: "#ccffffff" }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.interactive
        cursorShape: Qt.PointingHandCursor
        onClicked: root.open = !root.open
    }

    // The list opens upwards (chips sit low on the screen).
    Rectangle {
        visible: root.open
        z: 100
        anchors.bottom: parent.top
        anchors.bottomMargin: 8
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.max(200, list.implicitWidth + 12)
        height: list.implicitHeight + 12
        radius: 14
        color: Qt.rgba(0.1, 0.1, 0.12, 0.92)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)
        ColumnLayout {
            id: list
            anchors.fill: parent
            anchors.margins: 6
            spacing: 0
            Repeater {
                model: root.items
                Rectangle {
                    required property string modelData
                    required property int index
                    Layout.fillWidth: true
                    implicitWidth: it.implicitWidth + 40
                    implicitHeight: 28
                    radius: 7
                    color: itMa.containsMouse ? root.accent : "transparent"
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 10
                        spacing: 6
                        Glyph { name: index === root.currentIndex ? "check" : ""; size: 15; Layout.preferredWidth: 15 }
                        Txt { id: it; text: modelData; Layout.fillWidth: true }
                    }
                    MouseArea {
                        id: itMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { root.picked(index); root.open = false; root.closed() }
                    }
                }
            }
        }
    }
}
