import QtQuick

// Ícono geométrico minimalista de taza de café para Caffeine (nunca falta por tema de íconos)
Canvas {
    id: cup
    property color color: "#F5EDDB"
    property bool active: false

    onColorChanged: requestPaint()
    onActiveChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        var ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)
        var s = Math.min(width, height) / 16.0
        ctx.save()
        ctx.scale(s, s)
        ctx.strokeStyle = cup.color
        ctx.fillStyle = cup.color
        ctx.lineWidth = 1.4
        ctx.lineCap = "square"
        ctx.lineJoin = "miter"

        // Vapor (solo cuando Caffeine está activo)
        if (cup.active) {
            ctx.beginPath()
            ctx.moveTo(5.2, 4.0); ctx.lineTo(5.2, 2.0)
            ctx.moveTo(8.0, 3.6); ctx.lineTo(8.0, 1.4)
            ctx.moveTo(10.8, 4.0); ctx.lineTo(10.8, 2.0)
            ctx.stroke()
        }

        // Cuerpo de la taza
        ctx.beginPath()
        ctx.moveTo(2.5, 6.0)
        ctx.lineTo(11.5, 6.0)
        ctx.lineTo(11.5, 11.2)
        ctx.lineTo(9.8, 13.2)
        ctx.lineTo(4.2, 13.2)
        ctx.lineTo(2.5, 11.2)
        ctx.closePath()
        if (cup.active) {
            ctx.globalAlpha = 0.25
            ctx.fill()
            ctx.globalAlpha = 1.0
        }
        ctx.stroke()

        // Asa
        ctx.beginPath()
        ctx.moveTo(11.5, 7.2)
        ctx.lineTo(14.0, 7.2)
        ctx.lineTo(14.0, 10.4)
        ctx.lineTo(11.5, 10.4)
        ctx.stroke()

        // Base
        ctx.beginPath()
        ctx.moveTo(2.0, 14.8)
        ctx.lineTo(12.2, 14.8)
        ctx.stroke()

        ctx.restore()
    }
}
