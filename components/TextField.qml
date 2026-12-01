// TextField.qml — rounded input with placeholder and optional leading icon.
import QtQuick
import QtQuick.Layouts
import qs.config

Rectangle {
    id: root
    property alias text: input.text
    property alias input: input
    property string placeholder: ""
    property string icon: ""
    property bool password: false
    property bool large: false
    signal accepted
    function forceFocus() { input.forceActiveFocus() }

    implicitHeight: large ? 40 : 30
    implicitWidth: 200
    radius: large ? Appearance.radiusMd : Appearance.radiusSm
    color: Appearance.control
    border.width: input.activeFocus ? 2 : 1
    border.color: input.activeFocus ? Appearance.alpha(Appearance.accent, 0.7) : Appearance.separator
    Behavior on border.color { ColorAnimation { duration: Appearance.durFast } }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 8
        Icon {
            visible: root.icon !== ""
            name: root.icon
            size: root.large ? Appearance.iconMd : Appearance.iconSm
            color: Appearance.fg2
        }
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            TextInput {
                id: input
                anchors.fill: parent
                verticalAlignment: TextInput.AlignVCenter
                color: Appearance.fg
                selectionColor: Appearance.alpha(Appearance.accent, 0.45)
                selectedTextColor: Appearance.fg
                font.family: Appearance.font
                font.pixelSize: root.large ? Appearance.fsTitle + 2 : Appearance.fsBody
                echoMode: root.password ? TextInput.Password : TextInput.Normal
                clip: true
                onAccepted: root.accepted()
            }
            Label {
                anchors.fill: parent
                visible: input.text.length === 0
                text: root.placeholder
                tertiary: true
                font.pixelSize: input.font.pixelSize
            }
        }
    }
}
