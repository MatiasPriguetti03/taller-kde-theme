import QtQuick

// Indicador hexagonal: el borde se llena en proporción al valor (0–100).
Canvas {
    id: g
    property real value: 0
    property color trackColor: "#39443E"
    property color fillColor: "#6BA77C"
    property real stroke: 5
    renderStrategy: Canvas.Cooperative
    onValueChanged: requestPaint()
    onFillColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    Behavior on value { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }

    function rgba(c, a) { return "rgba(" + Math.round(c.r*255) + "," + Math.round(c.g*255) + "," + Math.round(c.b*255) + "," + a + ")" }

    onPaint: {
        var ctx = getContext("2d")
        ctx.reset()
        var cx = width / 2, cy = height / 2
        var r = Math.min(width, height) / 2 - stroke
        var pts = []
        for (var i = 0; i < 6; i++) {           // hexágono con punta arriba, empezando en la punta
            var a = -Math.PI / 2 + i * Math.PI / 3
            pts.push([cx + r * Math.cos(a), cy + r * Math.sin(a)])
        }
        pts.push(pts[0])
        ctx.lineJoin = "miter"
        ctx.lineWidth = stroke

        // Pista
        ctx.strokeStyle = rgba(trackColor, 1)
        ctx.beginPath(); ctx.moveTo(pts[0][0], pts[0][1])
        for (i = 1; i <= 6; i++) ctx.lineTo(pts[i][0], pts[i][1])
        ctx.closePath(); ctx.stroke()

        // Relleno interior tenue
        ctx.fillStyle = rgba(fillColor, 0.06 + 0.10 * Math.min(1, value / 100))
        ctx.fill()

        // Progreso por el perímetro
        var f = Math.max(0, Math.min(1, value / 100)) * 6
        if (f <= 0) return
        ctx.strokeStyle = rgba(fillColor, 1)
        ctx.lineCap = "butt"
        ctx.beginPath(); ctx.moveTo(pts[0][0], pts[0][1])
        for (i = 0; i < 6 && f > 0; i++) {
            var t = Math.min(1, f)
            ctx.lineTo(pts[i][0] + (pts[i+1][0] - pts[i][0]) * t, pts[i][1] + (pts[i+1][1] - pts[i][1]) * t)
            f -= 1
        }
        ctx.stroke()
    }
}
