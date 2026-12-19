import QtQuick

Canvas {
    id: c
    property var points: []
    property int rev: 0
    property color lineColor: "#5E9C70"
    property color guideColor: "#F5EDDB"
    property real lineWidth: 1.6
    property bool showBaseline: false
    property bool showDot: true
    property int hoverIndex: -1
    property var fixedRange: null      // [min, max] fijo, p. ej. [0, 100] para porcentajes
    property real refValue: 0          // precio promedio de compra (0 = sin línea)
    property string refLabel: ""
    property color refColor: "#F5EDDB"
    readonly property real pad: lineWidth + 4

    renderStrategy: Canvas.Cooperative
    onPointsChanged: requestPaint()
    onRevChanged: requestPaint()
    onHoverIndexChanged: requestPaint()
    onLineColorChanged: requestPaint()
    onRefValueChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    function rgba(col, a) {
        return "rgba(" + Math.round(col.r * 255) + "," + Math.round(col.g * 255) + ","
             + Math.round(col.b * 255) + "," + a + ")"
    }

    function indexAt(x) {
        var n = points ? points.length : 0
        if (n < 2) return -1
        var i = Math.round((x - pad) / (width - 2 * pad) * (n - 1))
        return Math.max(0, Math.min(n - 1, i))
    }

    onPaint: {
        var ctx = getContext("2d")
        ctx.reset()
        var p = points
        if (!p || p.length < 2) return
        var n = p.length, W = width, H = height, P = pad
        var min = Infinity, max = -Infinity
        for (var i = 0; i < n; i++) { min = Math.min(min, p[i].v); max = Math.max(max, p[i].v) }
        if (fixedRange) { min = fixedRange[0]; max = fixedRange[1] }
        if (max === min) { max += 1; min -= 1 }
        function X(i) { return P + i * (W - 2 * P) / (n - 1) }
        // margen extra para el aviso de compra cuando queda fuera del rango
        var tA = refValue > 0 && refValue > max ? 14 : 0
        var bA = refValue > 0 && refValue < min ? 14 : 0
        function Y(v) { return P + tA + (1 - (v - min) / (max - min)) * (H - 2 * P - tA - bA) }

        // Relleno degradado
        var g = ctx.createLinearGradient(0, 0, 0, H)
        g.addColorStop(0, rgba(lineColor, 0.30))
        g.addColorStop(1, rgba(lineColor, 0))
        ctx.beginPath()
        ctx.moveTo(X(0), H)
        for (i = 0; i < n; i++) ctx.lineTo(X(i), Y(p[i].v))
        ctx.lineTo(X(n - 1), H)
        ctx.closePath()
        ctx.fillStyle = g
        ctx.fill()

        // Línea de apertura punteada
        if (showBaseline) {
            var by = Math.round(Y(p[0].v)) + 0.5
            ctx.strokeStyle = rgba(guideColor, 0.18)
            ctx.lineWidth = 1
            ctx.beginPath()
            for (var x = P; x < W - P; x += 7) { ctx.moveTo(x, by); ctx.lineTo(Math.min(x + 3, W - P), by) }
            ctx.stroke()
        }

        // Línea
        ctx.strokeStyle = rgba(lineColor, 1)
        ctx.lineWidth = lineWidth
        ctx.lineJoin = "round"
        ctx.lineCap = "round"
        ctx.beginPath()
        ctx.moveTo(X(0), Y(p[0].v))
        for (i = 1; i < n; i++) ctx.lineTo(X(i), Y(p[i].v))
        ctx.stroke()

        // Punto vivo al final
        if (showDot) {
            var lx = X(n - 1), ly = Y(p[n - 1].v)
            ctx.fillStyle = rgba(lineColor, 0.22)
            ctx.beginPath(); ctx.arc(lx, ly, 6, 0, 2 * Math.PI); ctx.fill()
            ctx.fillStyle = rgba(lineColor, 1)
            ctx.beginPath(); ctx.arc(lx, ly, 2.8, 0, 2 * Math.PI); ctx.fill()
        }

        // Precio de compra: línea punteada si entra en el rango; si no, aviso en el borde
        if (refValue > 0) {
            ctx.font = "600 10px sans-serif"
            ctx.textAlign = "right"
            ctx.lineWidth = 1
            if (refValue >= min && refValue <= max) {
                var ry = Math.round(Y(refValue)) + 0.5
                ctx.strokeStyle = rgba(refColor, 0.55)
                ctx.beginPath()
                for (var rx = P; rx < W - P; rx += 9) { ctx.moveTo(rx, ry); ctx.lineTo(Math.min(rx + 5, W - P), ry) }
                ctx.stroke()
                ctx.fillStyle = rgba(refColor, 0.75)
                var above = ry > 16
                ctx.fillText(refLabel, W - P, above ? ry - 4 : ry + 12)
            } else {
                var up = refValue > max
                ctx.fillStyle = rgba(refColor, 0.6)
                ctx.fillText((up ? "▲ " : "▼ ") + refLabel, W - P, up ? 10 : H - 3)
            }
        }

        // Cursor
        if (hoverIndex >= 0 && hoverIndex < n) {
            var hx = Math.round(X(hoverIndex)) + 0.5, hy = Y(p[hoverIndex].v)
            ctx.strokeStyle = rgba(guideColor, 0.28)
            ctx.lineWidth = 1
            ctx.beginPath(); ctx.moveTo(hx, P); ctx.lineTo(hx, H - P); ctx.stroke()
            ctx.fillStyle = rgba(guideColor, 1)
            ctx.beginPath(); ctx.arc(hx, hy, 3, 0, 2 * Math.PI); ctx.fill()
        }
    }
}
