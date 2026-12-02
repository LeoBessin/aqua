// SegmentedControl.qml — macOS segmented picker. model: [{ label, value, icon? }]
import QtQuick
import QtQuick.Layouts
import qs.config

Rectangle {
    id: root
    property var model: []
    property var current
    signal selected(var value)

    implicitHeight: 28
    implicitWidth: row.implicitWidth + 4
    radius: height / 2                  // macOS 26: capsule
    color: Appearance.control

    readonly property int _idx: {
        for (var i = 0; i < model.length; i++) if (model[i].value === current) return i
        return -1
    }

    Rectangle {
        visible: root._idx >= 0 && rep.count > 0
        property Item target: root._idx >= 0 && rep.count > root._idx ? rep.itemAt(root._idx) : null
        x: target ? row.x + target.x : 0
        width: target ? target.width : 0
        y: 2
        height: parent.height - 4
        radius: height / 2
        color: Appearance.dark ? Qt.rgba(1, 1, 1, 0.18) : "#ffffff"
        Behavior on x { NumberAnimation { duration: Appearance.durMed; easing.type: Appearance.easing } }
        Behavior on width { NumberAnimation { duration: Appearance.durMed; easing.type: Appearance.easing } }
    }

    RowLayout {
        id: row
        anchors.fill: parent
        anchors.margins: 2
        spacing: 0
        Repeater {
            id: rep
            model: root.model
            delegate: Item {
                required property var modelData
                required property int index
                Layout.fillWidth: true
                Layout.fillHeight: true
                implicitWidth: seg.implicitWidth + 22
                RowLayout {
                    id: seg
                    anchors.centerIn: parent
                    spacing: 5
                    Icon { visible: !!modelData.icon; name: modelData.icon || ""; size: Appearance.iconSm }
                    Label {
                        visible: !!modelData.label
                        text: modelData.label || ""
                        font.pixelSize: Appearance.fsSmall
                        font.weight: index === root._idx ? Font.DemiBold : Font.Normal
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selected(modelData.value)
                }
            }
        }
    }
}
