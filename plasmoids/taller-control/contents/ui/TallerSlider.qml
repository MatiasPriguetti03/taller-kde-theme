import QtQuick

Item {
    id: slider
    property real value: 0.5   // 0.0 .. 1.0
    property color trackColor: "#2C3330"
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

    // Thumb facetado (rombo/cuadrado fino)
    Rectangle {
        width: ma.containsMouse || ma.pressed ? 11 : 9
        height: width
        rotation: 45
        anchors.verticalCenter: parent.verticalCenter
        x: Math.max(0, Math.min(parent.width - width, parent.width * slider.clamped - width / 2))
        color: slider.muted ? "#8E968F" : slider.handleColor
        border.color: slider.muted ? "#2C3330" : slider.fillColor
        border.width: 1.5
        Behavior on width { NumberAnimation { duration: 80 } }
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
