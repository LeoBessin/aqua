// DeviceList.qml — pick the default PipeWire sink/source.
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components

ColumnLayout {
    id: root
    property string title: ""
    property var nodes: []
    property var currentNode: null
    signal picked(var node)
    spacing: 1
    visible: nodes.length > 0

    Label { text: root.title; secondary: true; font.pixelSize: Appearance.fsSmall; font.weight: Font.DemiBold; Layout.topMargin: 4 }
    Repeater {
        model: root.nodes
        delegate: Rectangle {
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: 30
            radius: Appearance.radiusSm
            color: ma.containsMouse ? Appearance.hover : "transparent"
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 6
                anchors.rightMargin: 8
                Icon {
                    name: root.currentNode === modelData ? "check" : ""
                    size: 16; color: Appearance.accent
                    Layout.preferredWidth: 16
                }
                Label { text: modelData.description || modelData.nickname || modelData.name; Layout.fillWidth: true }
            }
            MouseArea {
                id: ma
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.picked(modelData)
            }
        }
    }
}
