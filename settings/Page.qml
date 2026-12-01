// Page.qml — a settings pane: large title, then sections in a scroll area.
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components

Item {
    id: root
    property string title: ""
    property string subtitle: ""
    default property alias content: body.data

    ScrollArea {
        anchors.fill: parent
        contentHeight: body.implicitHeight + 40
        ColumnLayout {
            id: body
            x: 28
            width: parent.width - 56
            spacing: 18
            Item { implicitHeight: 6 }
            ColumnLayout {
                spacing: 2
                Label { text: root.title; font.pixelSize: Appearance.fsLarge - 4; font.weight: Font.Bold }
                Label { visible: root.subtitle !== ""; text: root.subtitle; secondary: true; wrapMode: Text.WordWrap; Layout.fillWidth: true }
            }
        }
    }
}
