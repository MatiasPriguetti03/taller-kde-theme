import QtQuick
import QtQuick.Shapes

// Tarjeta con esquinas cortadas en diagonal (superior izquierda e inferior derecha)
// y una "faceta encendida" opcional en el bisel superior izquierdo.
Item {
    id: card
    property real cut: 14
    property color fillColor: "#E61A201D"
    property color strokeColor: "#39443E"
    property color accent: "transparent"
    property real accentSize: 0
    property color lightColor: "#6A776F"
    readonly property real facetWidth: Math.min(9, accentSize * 0.4)
    property real padding: 14
    default property alias content: inner.data

    Shape {
        anchors.fill: parent
        layer.enabled: true
        layer.samples: 4
        // cuerpo: la luz cae desde arriba
        ShapePath {
            strokeColor: "transparent"
            fillGradient: LinearGradient {
                x1: 0; y1: 0; x2: 0; y2: card.height
                GradientStop { position: 0.0; color: Qt.lighter(card.fillColor, 1.28) }
                GradientStop { position: 1.0; color: card.fillColor }
            }
            startX: card.cut; startY: 0.5
            PathLine { x: card.width - 0.5; y: 0.5 }
            PathLine { x: card.width - 0.5; y: card.height - card.cut }
            PathLine { x: card.width - card.cut; y: card.height - 0.5 }
            PathLine { x: 0.5; y: card.height - 0.5 }
            PathLine { x: 0.5; y: card.cut }
            PathLine { x: card.cut; y: 0.5 }
        }
        // cantos en sombra (derecha y abajo)
        ShapePath {
            fillColor: "transparent"
            strokeColor: card.strokeColor
            strokeWidth: 1
            startX: card.width - 0.5; startY: 0.5
            PathLine { x: card.width - 0.5; y: card.height - card.cut }
            PathLine { x: card.width - card.cut; y: card.height - 0.5 }
            PathLine { x: 0.5; y: card.height - 0.5 }
        }
        // cantos iluminados (izquierda, bisel y arriba)
        ShapePath {
            fillColor: "transparent"
            strokeColor: card.lightColor
            strokeWidth: 1
            startX: 0.5; startY: card.height - 0.5
            PathLine { x: 0.5; y: card.cut }
            PathLine { x: card.cut; y: 0.5 }
            PathLine { x: card.width - 0.5; y: 0.5 }
        }
        // faceta encendida
        ShapePath {
            fillColor: card.accent
            strokeColor: "transparent"
            startX: card.cut; startY: 0
            PathLine { x: card.cut + card.facetWidth; y: 0 }
            PathLine { x: 0; y: card.cut + card.facetWidth }
            PathLine { x: 0; y: card.cut }
            PathLine { x: card.cut; y: 0 }
        }
    }

    Item {
        id: inner
        anchors.fill: parent
        anchors.margins: card.padding
    }
}
