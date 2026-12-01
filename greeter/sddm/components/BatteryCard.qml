// BatteryCard.qml — small: a ring with the charge, read from sysfs with
// XMLHttpRequest (needs QML_XHR_ALLOW_FILE_READ=1). Hidden on machines
// without that battery.
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes

FrostCard {
    id: root
    property string path: "/sys/class/power_supply/BAT0"
    property int percent: -1
    property string status: ""
    readonly property bool charging: status === "Charging" || status === "Full"
    readonly property color tint: charging ? "#30d158" : percent <= 15 ? "#ff453a" : percent <= 30 ? "#ffd60a" : "#ffffff"
    visible: percent >= 0

    function read(file, cb) {
        var x = new XMLHttpRequest()
        x.onreadystatechange = function () { if (x.readyState === XMLHttpRequest.DONE) cb(x.responseText.trim()) }
        x.open("GET", "file://" + file)
        x.send()
    }
    function refresh() {
        read(path + "/capacity", t => { var n = parseInt(t); root.percent = isNaN(n) ? -1 : n })
        read(path + "/status", t => root.status = t)
    }
    Component.onCompleted: refresh()
    Timer { interval: 30000; running: true; repeat: true; onTriggered: root.refresh() }

    ColumnLayout {
        anchors.fill: parent
        spacing: 6
        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 86; implicitHeight: 86
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: "#26ffffff"; strokeWidth: 8; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 43; centerY: 43; radiusX: 39; radiusY: 39; startAngle: -90; sweepAngle: 360 }
                }
                ShapePath {
                    strokeColor: root.tint; strokeWidth: 8; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 43; centerY: 43; radiusX: 39; radiusY: 39; startAngle: -90; sweepAngle: 3.6 * Math.max(0, root.percent) }
                }
            }
            Txt {
                anchors.centerIn: parent
                text: root.percent + "%"
                font.pixelSize: 20
                font.weight: Font.DemiBold
            }
        }
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 3
            Glyph { visible: root.charging; name: "bolt"; fill: 1; size: 14; color: "#30d158" }
            Txt {
                text: root.status === "Full" ? "Charged" : root.charging ? "Charging" : "Battery"
                color: "#ccffffff"
                font.pixelSize: 12
            }
        }
    }
}
