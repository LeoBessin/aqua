// Ring.qml — circular progress (battery rings, timers).
import QtQuick
import QtQuick.Shapes
import qs.config

Item {
    id: root
    property real value: 0          // 0–1
    property real stroke: 5
    property color color: Appearance.green
    property color track: Appearance.control
    implicitWidth: 48
    implicitHeight: 48

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: root.track
            strokeWidth: root.stroke
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: root.width / 2; centerY: root.height / 2
                radiusX: (root.width - root.stroke) / 2; radiusY: radiusX
                startAngle: -90; sweepAngle: 360
            }
        }
        ShapePath {
            strokeColor: root.color
            strokeWidth: root.stroke
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: root.width / 2; centerY: root.height / 2
                radiusX: (root.width - root.stroke) / 2; radiusY: radiusX
                startAngle: -90
                sweepAngle: 360 * Math.max(0, Math.min(1, root.value))
                Behavior on sweepAngle { NumberAnimation { duration: Appearance.durSlow; easing.type: Appearance.easing } }
            }
        }
    }
}
