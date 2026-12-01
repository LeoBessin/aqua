// MiniCalendar.qml — macOS small Calendar widget: month in red, this month's
// grid, today circled.
import QtQuick
import QtQuick.Layouts

FrostCard {
    id: root
    property date today: new Date()
    Timer { interval: 60000; running: true; repeat: true; onTriggered: root.today = new Date() }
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
        Txt {
            text: Qt.formatDate(root.today, "MMMM").toUpperCase()
            color: "#ff453a"
            font.pixelSize: 11
            font.weight: Font.Bold
            font.letterSpacing: 0.5
        }
        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 7
            rowSpacing: 0
            columnSpacing: 0
            Repeater {
                model: ["M", "T", "W", "T", "F", "S", "S"]
                Txt {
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
                    Txt {
                        anchors.centerIn: parent
                        visible: parent.modelData > 0
                        text: parent.modelData
                        color: parent.isToday || parent.index % 7 < 5 ? "#ffffff" : "#aaffffff"
                        font.pixelSize: 10
                        font.weight: parent.isToday ? Font.Bold : Font.Medium
                    }
                }
            }
        }
    }
}
