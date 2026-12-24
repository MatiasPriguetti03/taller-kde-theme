import QtQuick
import QtQuick.Shapes

// Barra con las puntas cortadas a 45°
Shape {
    id: bar
    property color color: "#eef0ec"
    height: 3
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeWidth: -1
        fillColor: bar.color
        startX: Math.min(bar.height, bar.width / 2); startY: 0
        PathLine { x: bar.width; y: 0 }
        PathLine { x: Math.max(bar.width / 2, bar.width - bar.height); y: bar.height }
        PathLine { x: 0; y: bar.height }
    }
}
