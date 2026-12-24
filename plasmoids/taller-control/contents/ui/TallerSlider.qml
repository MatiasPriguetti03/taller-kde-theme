import QtQuick
import QtQuick.Shapes

Item {
    id: slider
    property real value: 0.5   // 0.0 .. 1.0
    property color trackColor: "#0E1211"
    property color fillColor: "#C4569A"
    property color handleColor: "#F5EDDB"
    property bool muted: false
    signal moved(real newValue)

    implicitHeight: 20
    implicitWidth: 160

    readonly property real clamped: Math.max(0, Math.min(1, value))

    // Track
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 4
        color: slider.trackColor

        Rectangle {
            width: parent.width * slider.clamped
            height: parent.height
            color: slider.muted ? "#636B66" : slider.fillColor
        }
    }

    // Perilla: rombo de dos caras, siempre por encima del surco
    Shape {
        id: thumb
        z: 2
        width: ma.containsMouse || ma.pressed ? 18 : 16
        height: width
        anchors.verticalCenter: parent.verticalCenter
        x: Math.max(0, Math.min(parent.width - width, parent.width * slider.clamped - width / 2))
        layer.enabled: true
        layer.samples: 4
        Behavior on width { NumberAnimation { duration: 80 } }
        ShapePath {
            strokeColor: "transparent"
            fillColor: slider.muted ? "#A3ADA6" : slider.handleColor
            startX: thumb.width / 2; startY: 0
            PathLine { x: thumb.width; y: thumb.height / 2 }
            PathLine { x: thumb.width / 2; y: thumb.height }
            PathLine { x: 0; y: thumb.height / 2 }
        }
        ShapePath {
            strokeColor: "transparent"
            fillColor: slider.muted ? "#7B8980" : "#C3C7BE"
            startX: thumb.width / 2; startY: 0
            PathLine { x: thumb.width; y: thumb.height / 2 }
            PathLine { x: thumb.width / 2; y: thumb.height }
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        function emitAt(mx) {
            var v = Math.max(0, Math.min(1, mx / Math.max(1, width)))
            slider.moved(v)
        }
        onPressed: function (m) { emitAt(m.x) }
        onPositionChanged: function (m) { if (pressed) emitAt(m.x) }
        onWheel: function (w) {
            var delta = w.angleDelta.y > 0 ? 0.05 : -0.05
            slider.moved(Math.max(0, Math.min(1, slider.clamped + delta)))
        }
    }
}
