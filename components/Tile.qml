// Tile.qml — Control Center toggle tile: circular icon (accent when on), title
// and status line. Clicking the icon toggles; clicking the text area (or the
// chevron) emits `expand` so the tile can open its detail list.
import QtQuick
import QtQuick.Layouts
import qs.config

Card {
    id: root
    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool on: false
    property bool expandable: false
    property bool compact: false     // icon-only square tile
    signal toggled
    signal expand

    hoverable: true
    hovered: bodyMa.containsMouse
    implicitHeight: compact ? 64 : 58
    implicitWidth: 160

    RowLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 10
        visible: !root.compact
        Rectangle {
            implicitWidth: 34; implicitHeight: 34
            radius: 17
            color: root.on ? Appearance.accent : Appearance.control
            Behavior on color { ColorAnimation { duration: Appearance.durMed } }
            Icon {
                anchors.centerIn: parent
                name: root.icon
                size: 19
                fill: root.on ? 1 : 0
                color: root.on ? Appearance.onAccent : Appearance.fg
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.toggled()
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Label { text: root.title; font.weight: Font.DemiBold; Layout.fillWidth: true }
            Label {
                text: root.subtitle
                secondary: true
                visible: text !== ""
                font.pixelSize: Appearance.fsCaption
                Layout.fillWidth: true
            }
        }
        Icon {
            visible: root.expandable
            name: "chevron_right"
            size: Appearance.iconSm
            color: Appearance.fg3
        }
    }
    ColumnLayout {
        anchors.centerIn: parent
        visible: root.compact
        spacing: 4
        Icon {
            Layout.alignment: Qt.AlignHCenter
            name: root.icon
            size: 22
            fill: root.on ? 1 : 0
            color: root.on ? Appearance.accent : Appearance.fg
        }
        Label {
            Layout.alignment: Qt.AlignHCenter
            text: root.title
            font.pixelSize: Appearance.fsCaption
            horizontalAlignment: Text.AlignHCenter
        }
    }
    MouseArea {
        id: bodyMa
        anchors.fill: parent
        z: -1
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.compact || !root.expandable ? root.toggled() : root.expand()
    }
}
