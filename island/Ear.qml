// Ear.qml — the concave fillet where a notch meets the top edge, so the black
// shape flows into the screen edge like the MacBook notch instead of meeting it
// at a hard corner. `flip` mirrors it for the right side.
import QtQuick
import QtQuick.Shapes

Shape {
    id: root
    property real size: 10
    property color color: "black"
    property bool flip: false
    width: size
    height: size
    preferredRendererType: Shape.CurveRenderer
    transform: Scale { xScale: root.flip ? -1 : 1; origin.x: root.size / 2 }
    ShapePath {
        fillColor: root.color
        strokeWidth: -1
        startX: 0; startY: 0
        PathLine { x: root.size; y: 0 }
        PathLine { x: root.size; y: root.size }
        PathArc { x: 0; y: 0; radiusX: root.size; radiusY: root.size; direction: PathArc.Counterclockwise }
    }
}
