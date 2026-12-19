import QtQuick
import QtQuick.Shapes

// Tarjeta con esquinas cortadas en diagonal (superior izquierda e inferior derecha)
// y una "faceta" de acento opcional arriba a la derecha, como el panda del fondo.
Item {
    id: card
    property real cut: 14
    property color fillColor: "#E6131615"
    property color strokeColor: "#2C3330"
    property color accent: "transparent"
    property real accentSize: 0
    property real padding: 14
    default property alias content: inner.data

    Shape {
        anchors.fill: parent
        layer.enabled: true
        layer.samples: 4
        ShapePath {
            fillColor: card.fillColor
            strokeColor: card.strokeColor
            strokeWidth: 1
            startX: card.cut; startY: 0.5
            PathLine { x: card.width - 0.5; y: 0.5 }
            PathLine { x: card.width - 0.5; y: card.height - card.cut }
            PathLine { x: card.width - card.cut; y: card.height - 0.5 }
            PathLine { x: 0.5; y: card.height - 0.5 }
            PathLine { x: 0.5; y: card.cut }
            PathLine { x: card.cut; y: 0.5 }
        }
        ShapePath {
            fillColor: card.accent
            strokeColor: "transparent"
            startX: card.width - card.accentSize; startY: 0
            PathLine { x: card.width; y: 0 }
            PathLine { x: card.width; y: card.accentSize }
            PathLine { x: card.width - card.accentSize; y: 0 }
        }
    }

    Item {
        id: inner
        anchors.fill: parent
        anchors.margins: card.padding
    }
}
