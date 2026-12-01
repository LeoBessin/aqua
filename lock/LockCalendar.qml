// LockCalendar.qml — small: weekday in red, then this month's grid with today
// circled, sized to fit the square card (macOS's small Calendar widget).
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components

LockCard {
    id: root
    SystemClock { id: clock; precision: SystemClock.Hours }
    readonly property date today: clock.date
    readonly property var cells: {
        var first = new Date(today.getFullYear(), today.getMonth(), 1)
        var lead = (first.getDay() + 6) % 7
        var days = new Date(today.getFullYear(), today.getMonth() + 1, 0).getDate()
        var out = []
        for (var i = 0; i < lead; i++) out.push(0)
        for (var d = 1; d <= days; d++) out.push(d)
        while (out.length % 7) out.push(0)
        return out
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 4
        RowLayout {
            Label {
                text: Qt.formatDate(root.today, "MMMM").toUpperCase()
                color: "#ff453a"
                font.pixelSize: Appearance.fsCaption
                font.weight: Font.Bold
                font.letterSpacing: 0.5
                Layout.fillWidth: true
            }
        }
        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 7
            rowSpacing: 0
            columnSpacing: 0
            Repeater {
                model: ["M", "T", "W", "T", "F", "S", "S"]
                Label {
                    required property string modelData
                    required property int index
                    text: modelData
                    color: index >= 5 ? "#88ffffff" : "#ccffffff"
                    font.pixelSize: 9
                    font.weight: Font.Bold
                    horizontalAlignment: Text.AlignHCenter
                    Layout.fillWidth: true
                }
            }
            Repeater {
                model: root.cells
                Item {
                    required property int modelData
                    required property int index
                    readonly property bool isToday: modelData === root.today.getDate()
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    implicitHeight: 17
                    Rectangle {
                        anchors.centerIn: parent
                        visible: parent.isToday
                        width: 18; height: 18; radius: 9
                        color: "#ff453a"
                    }
                    Label {
                        anchors.centerIn: parent
                        visible: parent.modelData > 0
                        text: parent.modelData
                        color: parent.isToday ? "#ffffff" : (parent.index % 7 >= 5 ? "#aaffffff" : "#ffffff")
                        font.pixelSize: 10
                        font.weight: parent.isToday ? Font.Bold : Font.Medium
                    }
                }
            }
        }
    }
}
