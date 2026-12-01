// Section.qml — a System Settings group: optional title above a rounded box
// whose children (usually SettingRow) are stacked with hairline separators.
import QtQuick
import QtQuick.Layouts
import qs.config

ColumnLayout {
    id: root
    property string title: ""
    property string footer: ""
    default property alias rows: box.data
    Layout.fillWidth: true
    spacing: 6

    Label {
        visible: root.title !== ""
        text: root.title
        font.pixelSize: Appearance.fsBody
        font.weight: Font.DemiBold
        Layout.leftMargin: 4
    }
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: box.implicitHeight
        radius: Appearance.radiusMd
        color: Appearance.card
        border.width: 1
        border.color: Appearance.separator
        ColumnLayout {
            id: box
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 0
        }
    }
    Label {
        visible: root.footer !== ""
        text: root.footer
        secondary: true
        wrapMode: Text.WordWrap
        font.pixelSize: Appearance.fsSmall
        Layout.fillWidth: true
        Layout.leftMargin: 4
    }
}
