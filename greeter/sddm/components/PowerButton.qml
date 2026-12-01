// PowerButton.qml — macOS login-window power action: a round frosted icon
// with its label under it. `confirm` actions need a second click within 3s.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property string icon: ""
    property string label: ""
    property bool confirm: false
    property bool armed: false
    signal activated
    spacing: 6

    Timer { id: disarm; interval: 3000; onTriggered: root.armed = false }

    Rectangle {
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: 44; implicitHeight: 44; radius: 22
        color: root.armed ? Qt.rgba(1, 0.27, 0.23, 0.85) : ma.containsMouse ? Qt.rgba(1, 1, 1, 0.26) : Qt.rgba(1, 1, 1, 0.14)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.18)
        Behavior on color { ColorAnimation { duration: 140 } }
        Glyph { anchors.centerIn: parent; name: root.icon; size: 22 }
        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (!root.confirm || root.armed) { root.armed = false; root.activated() }
                else { root.armed = true; disarm.restart() }
            }
        }
    }
    Txt {
        Layout.alignment: Qt.AlignHCenter
        text: root.armed ? "Click again" : root.label
        color: root.armed ? "#ffb4ab" : "#ccffffff"
        font.pixelSize: 11
        font.weight: Font.Medium
    }
}
