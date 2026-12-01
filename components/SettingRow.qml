// SettingRow.qml — "Label ............ [control]" row for Section.
import QtQuick
import QtQuick.Layouts
import qs.config

Item {
    id: root
    property string label: ""
    property string sublabel: ""
    property string icon: ""
    property color iconTint: Appearance.accent
    property bool last: false
    property bool clickable: false
    default property alias control: slot.data
    signal clicked
    Layout.fillWidth: true
    implicitHeight: Math.max(44, col.implicitHeight + 18, slot.childrenRect.height + 14)

    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: Appearance.radiusMd - 1
        color: root.clickable && ma.containsMouse ? Appearance.hover : "transparent"
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 10
        Rectangle {
            visible: root.icon !== ""
            implicitWidth: 24; implicitHeight: 24
            radius: 6
            color: root.iconTint
            Icon { anchors.centerIn: parent; name: root.icon; size: 16; fill: 1; color: "#ffffff" }
        }
        ColumnLayout {
            id: col
            Layout.fillWidth: true
            spacing: 1
            Label { text: root.label; Layout.fillWidth: true }
            Label {
                visible: root.sublabel !== ""
                text: root.sublabel
                secondary: true
                font.pixelSize: Appearance.fsSmall
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }
        Item {
            id: slot
            implicitWidth: childrenRect.width
            implicitHeight: childrenRect.height
        }
    }
    Rectangle {
        visible: !root.last
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: root.icon !== "" ? 46 : 12
        height: 1
        color: Appearance.separator
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        enabled: root.clickable
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
        z: -1
    }
}
