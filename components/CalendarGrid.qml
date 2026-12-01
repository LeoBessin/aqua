// CalendarGrid.qml — month view, weeks start Monday, today in the accent.
// `today` follows a SystemClock, so it rolls over at midnight (the old one was
// captured once at creation and went stale).
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config

Item {
    id: root
    property bool onDark: false        // lock screen: always light text
    implicitWidth: 260
    implicitHeight: col.implicitHeight

    SystemClock { id: clock; precision: SystemClock.Hours }
    readonly property date today: clock.date
    property int monthOffset: 0
    readonly property date shown: new Date(today.getFullYear(), today.getMonth() + monthOffset, 1)
    readonly property color fgc: onDark ? "#ffffff" : Appearance.fg
    readonly property color fg2c: onDark ? "#aaffffff" : Appearance.fg2

    readonly property var cells: {
        var first = new Date(shown.getFullYear(), shown.getMonth(), 1)
        var lead = (first.getDay() + 6) % 7
        var out = []
        for (var i = 0; i < 42; i++) {
            var d = new Date(shown.getFullYear(), shown.getMonth(), 1 - lead + i)
            out.push({ day: d.getDate(), inMonth: d.getMonth() === shown.getMonth(),
                       isToday: d.toDateString() === today.toDateString() })
        }
        // Drop a trailing week that is entirely next month.
        if (!out[35].inMonth) out = out.slice(0, 35)
        return out
    }

    ColumnLayout {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            Label {
                text: Qt.formatDate(root.shown, "MMMM")
                color: Appearance.red
                font.weight: Font.Bold
                font.pixelSize: Appearance.fsBody
            }
            Label {
                text: Qt.formatDate(root.shown, "yyyy")
                color: root.fg2c
                font.pixelSize: Appearance.fsBody
                Layout.fillWidth: true
            }
            IconButton { icon: "chevron_left"; iconSize: 16; iconColor: root.fgc; onClicked: root.monthOffset-- }
            IconButton {
                visible: root.monthOffset !== 0
                icon: "radio_button_unchecked"; iconSize: 12; iconColor: root.fgc
                onClicked: root.monthOffset = 0
            }
            IconButton { icon: "chevron_right"; iconSize: 16; iconColor: root.fgc; onClicked: root.monthOffset++ }
        }
        GridLayout {
            Layout.fillWidth: true
            columns: 7
            rowSpacing: 2
            columnSpacing: 0
            Repeater {
                model: ["M", "T", "W", "T", "F", "S", "S"]
                Label {
                    required property string modelData
                    text: modelData
                    color: root.fg2c
                    font.pixelSize: Appearance.fsCaption
                    font.weight: Font.DemiBold
                    horizontalAlignment: Text.AlignHCenter
                    Layout.fillWidth: true
                }
            }
            Repeater {
                model: root.cells
                Item {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 26
                    Rectangle {
                        anchors.centerIn: parent
                        width: 24; height: 24; radius: 12
                        color: modelData.isToday ? Appearance.red : "transparent"
                    }
                    Label {
                        anchors.centerIn: parent
                        text: modelData.day
                        font.pixelSize: Appearance.fsSmall
                        font.weight: modelData.isToday ? Font.Bold : Font.Normal
                        color: modelData.isToday ? "#ffffff" : modelData.inMonth ? root.fgc : Appearance.alpha(root.fgc, 0.3)
                    }
                }
            }
        }
    }
}
