import QtQuick
import "pandaData.js" as PandaData

// Panda de Panda Designs (mismo trazado que el logo). Cada bloque de foco terminado
// enciende un grupo de facetas; con 8 bloques el panda queda completo.
Canvas {
    id: p
    property int lit: 0            // grupos encendidos
    property bool active: false    // hay un bloque de foco corriendo
    property real progress: 0      // avance del bloque actual (0–1)
    property real pulse: 1
    property color sage: "#6BA77C"
    property color plum: "#C4569A"
    property color line: "#39443E"
    property color idle: "#28302C"
    renderStrategy: Canvas.Cooperative
    onLitChanged: requestPaint()
    onActiveChanged: requestPaint()
    onProgressChanged: requestPaint()
    onPulseChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    SequentialAnimation on pulse {
        running: p.active; loops: Animation.Infinite
        NumberAnimation { to: 0.45; duration: 1100; easing.type: Easing.InOutSine }
        NumberAnimation { to: 1; duration: 1100; easing.type: Easing.InOutSine }
    }

    function rgba(c, a) { return "rgba(" + Math.round(c.r*255) + "," + Math.round(c.g*255) + "," + Math.round(c.b*255) + "," + a + ")" }

    // Estado de cada faceta: 0 apagada, 1 encendida, 2 en curso
    function facetStates() {
        var st = []
        for (var i = 0; i < PandaData.facets.length; i++) st.push(0)
        var groups = PandaData.groups
        var n = Math.min(lit, groups.length)
        for (var g = 0; g < groups.length; g++)
            for (var k = 0; k < groups[g].length; k++)
                st[groups[g][k]] = g < n ? 1 : (g === n && active ? 2 : 0)
        return st
    }

    onPaint: {
        var ctx = getContext("2d")
        ctx.reset()
        var S = Math.min(width, height) * 0.96
        var ox = (width - S) / 2, oy = (height - S) / 2
        function ring(c) {
            ctx.moveTo(ox + (c[0] + 0.5) * S, oy + (0.5 - c[1]) * S)
            for (var i = 2; i < c.length; i += 2) ctx.lineTo(ox + (c[i] + 0.5) * S, oy + (0.5 - c[i + 1]) * S)
            ctx.closePath()
        }
        ctx.fillRule = Qt.OddEvenFill
        ctx.lineJoin = "round"
        ctx.lineWidth = 1

        var st = facetStates()
        var f = PandaData.facets
        for (var i = 0; i < f.length; i++) {
            ctx.beginPath()
            ring(f[i].outer)
            for (var h = 0; h < f[i].holes.length; h++) ring(f[i].holes[h])
            if (st[i] === 1) {
                ctx.fillStyle = rgba(sage, 0.92)
                ctx.strokeStyle = rgba(sage, 1)
            } else if (st[i] === 2) {
                ctx.fillStyle = rgba(plum, 0.22 + 0.6 * progress * pulse)
                ctx.strokeStyle = rgba(plum, 0.8)
            } else {
                ctx.fillStyle = rgba(idle, 1)
                ctx.strokeStyle = rgba(line, 1)
            }
            ctx.fill()
            ctx.stroke()
        }
    }
}
