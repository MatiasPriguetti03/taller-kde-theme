import QtQuick
import QtQuick.Layouts
import QtWebSockets
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    // ── Paleta Taller ───────────────────────────────────────────
    readonly property color cBg: "#E6131615"
    readonly property color cInset: "#B30F1211"
    readonly property color cLine: "#2C3330"
    readonly property color cText: "#F5EDDB"
    readonly property color cDim: "#8E968F"
    readonly property color cPlum: "#C4569A"
    readonly property color cSage: "#6BA77C"
    readonly property string fontFamily: Kirigami.Theme.defaultFont.family

    // ── Configuración ───────────────────────────────────────────
    readonly property var cryptoList: parseList(Plasmoid.configuration.cryptoSymbols)
    readonly property var etfList: parseList(Plasmoid.configuration.etfSymbols)
    readonly property var holdings: parseHoldings(Plasmoid.configuration.holdings, false)
    readonly property var costs: parseHoldings(Plasmoid.configuration.holdings, true)   // US$ invertidos

    // ── Estado ──────────────────────────────────────────────────
    property var series: ({})       // "SYM|1D" -> [{t, v}]
    property int dataRev: 0         // sube cuando cambian datos (redibuja)
    property int modelRev: 0
    property bool dirty: false
    property int selected: 0
    property string range: "1M"
    property int reqId: 0
    property var pending: ({})
    property string updatedAt: "—"
    readonly property bool live: ws.status === WebSocket.Open

    readonly property var sel: {
        dataRev; modelRev;
        if (assetModel.count === 0) return null
        var o = assetModel.get(Math.min(selected, assetModel.count - 1))
        return { sym: o.sym, kind: o.kind, price: o.price, pct: o.pct }
    }

    readonly property var portfolio: {
        dataRev; modelRev;
        var tot = 0, chg = 0, any = false, cost = 0, valCost = 0
        for (var i = 0; i < assetModel.count; i++) {
            var o = assetModel.get(i)
            if (o.qty > 0 && o.price > 0) {
                any = true
                tot += o.qty * o.price
                chg += o.qty * (o.price - o.price / (1 + o.pct / 100))
                var c = costs[o.sym]
                if (c > 0) { cost += c; valCost += o.qty * o.price }
            }
        }
        return { any: any, tot: tot, chg: chg, pct: tot - chg !== 0 ? chg / (tot - chg) * 100 : 0,
                 cost: cost, gain: valCost - cost, gainPct: cost > 0 ? (valCost - cost) / cost * 100 : 0 }
    }

    readonly property bool dayUp: portfolio.any ? portfolio.chg >= 0 : (sel ? sel.pct >= 0 : true)

    // ── Utilidades ──────────────────────────────────────────────
    function parseList(s) {
        return (s || "").toUpperCase().split(/[\s,;]+/)
            .map(x => x.replace(/[^A-Z0-9.^=\-]/g, ""))
            .filter(x => x.length > 0)
    }

    // Formato: "BTC=0.05@2400; ETH=0.5@900"  (cantidad y, opcional, US$ invertidos)
    function parseHoldings(s, wantCost) {
        var h = {}
        ;(s || "").split(/[;\n]+|,\s+(?=[A-Za-z])/).forEach(function (part) {
            var m = part.trim().match(/^([A-Za-z0-9.^=\-]+)\s*[=:]\s*([0-9.,]+)\s*(?:@\s*([0-9.,]+))?$/)
            if (!m) return
            var v = wantCost ? m[3] : m[2]
            if (v) h[m[1].toUpperCase()] = parseFloat(v.replace(",", "."))
        })
        return h
    }

    function fmt(v) {
        if (!v) return "—"
        var dec = v >= 1000 ? 0 : (v >= 1 ? 2 : 4)
        return Number(v).toLocaleString(Qt.locale(), "f", dec)
    }

    function fmtPct(p) {
        return (p >= 0 ? "▲ " : "▼ ") + Number(Math.abs(p)).toLocaleString(Qt.locale(), "f", 2) + " %"
    }

    function findRow(sym, kind) {
        for (var i = 0; i < assetModel.count; i++) {
            var o = assetModel.get(i)
            if (o.sym === sym && o.kind === kind) return i
        }
        return -1
    }

    function setSeries(key, pts) {
        var s = Object.assign({}, series)   // objeto nuevo para que se reevalúen los bindings
        s[key] = pts
        series = s
        dataRev++
        updatedAt = Qt.formatTime(new Date(), "HH:mm:ss")
    }

    // ── Red ─────────────────────────────────────────────────────
    function fetchJson(url, cb) {
        reqId++
        // el comentario final hace única cada orden sin tocar la URL (Binance rechaza parámetros extra)
        var cmd = "curl -s -m 12 -A 'Mozilla/5.0 (X11; Linux x86_64)' '" + url + "' # " + reqId
        pending[cmd] = cb
        exec.connectSource(cmd)
    }

    function fetchSeries(sym, kind, rng) {
        var url
        if (kind === "crypto") {
            var p = ({ "1D": ["15m", 96], "1S": ["2h", 84], "1M": ["12h", 60], "6M": ["1d", 183], "1A": ["3d", 122] })[rng]
            url = "https://api.binance.com/api/v3/klines?symbol=" + sym + "USDT&interval=" + p[0] + "&limit=" + p[1]
        } else {
            var q = ({ "1D": ["1d", "5m"], "1S": ["5d", "30m"], "1M": ["1mo", "1d"], "6M": ["6mo", "1d"], "1A": ["1y", "1d"] })[rng]
            url = "https://query2.finance.yahoo.com/v8/finance/chart/" + encodeURIComponent(sym)
                + "?range=" + q[0] + "&interval=" + q[1]
        }
        fetchJson(url, function (obj) {
            var row = findRow(sym, kind)
            if (kind === "crypto") {
                if (!Array.isArray(obj)) return
                var pts = obj.map(k => ({ t: k[0], v: parseFloat(k[4]) }))
                setSeries(sym + "|" + rng, pts)
                if (rng === "1D" && row >= 0 && assetModel.get(row).price === 0 && pts.length > 1) {
                    var last = pts[pts.length - 1].v, first = pts[0].v
                    assetModel.setProperty(row, "price", last)
                    assetModel.setProperty(row, "pct", (last - first) / first * 100)
                }
            } else {
                var r = obj && obj.chart && obj.chart.result && obj.chart.result[0]
                if (!r) return
                var ts = r.timestamp || []
                var closes = (r.indicators.quote[0] || {}).close || []
                var out = []
                for (var i = 0; i < ts.length; i++)
                    if (closes[i] !== null && closes[i] !== undefined) out.push({ t: ts[i] * 1000, v: closes[i] })
                setSeries(sym + "|" + rng, out)
                if (rng === "1D" && row >= 0) {
                    var m = r.meta
                    var price = m.regularMarketPrice
                    var prev = m.chartPreviousClose || m.previousClose
                    var pct = m.regularMarketChangePercent !== undefined ? m.regularMarketChangePercent
                                                                         : (prev ? (price - prev) / prev * 100 : 0)
                    assetModel.setProperty(row, "price", price)
                    assetModel.setProperty(row, "pct", pct)
                }
            }
        })
    }

    function refreshKind(kind) {
        for (var i = 0; i < assetModel.count; i++) {
            var o = assetModel.get(i)
            if (o.kind === kind) fetchSeries(o.sym, o.kind, "1D")
        }
        if (sel && sel.kind === kind && range !== "1D") fetchSeries(sel.sym, sel.kind, range)
    }

    function rebuild() {
        assetModel.clear()
        cryptoList.forEach(s => assetModel.append({ sym: s, kind: "crypto", price: 0, pct: 0, qty: holdings[s] || 0 }))
        etfList.forEach(s => assetModel.append({ sym: s, kind: "etf", price: 0, pct: 0, qty: holdings[s] || 0 }))
        if (selected >= assetModel.count) selected = 0
        modelRev++
        refreshKind("crypto")
        refreshKind("etf")
        ws.active = false     // el temporizador reconecta con los nuevos pares
    }

    function onTick(d) {
        if (!d || !d.s) return
        var sym = d.s.replace(/USDT$/, "")
        var row = findRow(sym, "crypto")
        if (row < 0) return
        var c = parseFloat(d.c), o = parseFloat(d.o)
        assetModel.setProperty(row, "price", c)
        assetModel.setProperty(row, "pct", o ? (c - o) / o * 100 : 0)
        ;["1D", "1S", "1M", "6M", "1A"].forEach(function (rg) {
            var s = series[sym + "|" + rg]
            if (s && s.length) s[s.length - 1] = { t: s[s.length - 1].t, v: c }
        })
        dirty = true
    }

    onCryptoListChanged: Qt.callLater(rebuild)
    onEtfListChanged: Qt.callLater(rebuild)
    onHoldingsChanged: {
        for (var i = 0; i < assetModel.count; i++)
            assetModel.setProperty(i, "qty", holdings[assetModel.get(i).sym] || 0)
        modelRev++
    }
    onRangeChanged: if (sel) fetchSeries(sel.sym, sel.kind, range)
    // Leer del modelo, no de `sel`: al ejecutarse este manejador el binding de `sel`
    // todavía apunta al activo anterior, y se pedía la serie equivocada.
    onSelectedChanged: {
        if (range === "1D" || assetModel.count === 0) return
        var o = assetModel.get(Math.min(selected, assetModel.count - 1))
        fetchSeries(o.sym, o.kind, range)
    }
    Component.onCompleted: Qt.callLater(rebuild)

    ListModel { id: assetModel }

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: function (source, data) {
            var cb = root.pending[source]
            delete root.pending[source]
            disconnectSource(source)
            if (!cb) return
            try { cb(JSON.parse(data["stdout"])) } catch (e) { console.warn("taller-mercados:", e) }
        }
    }

    WebSocket {
        id: ws
        active: false
        url: root.cryptoList.length
             ? "wss://stream.binance.com:9443/stream?streams="
               + root.cryptoList.map(s => s.toLowerCase() + "usdt@miniTicker").join("/")
             : ""
        onTextMessageReceived: function (message) {
            try { root.onTick(JSON.parse(message).data) } catch (e) {}
        }
    }

    Timer {   // reconexión del stream en vivo
        interval: 4000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: if (root.cryptoList.length && ws.status !== WebSocket.Open
                         && ws.status !== WebSocket.Connecting) { ws.active = false; ws.active = true }
    }
    Timer {   // redibujo agrupado de los ticks (1 por segundo)
        interval: 1000; running: true; repeat: true
        onTriggered: if (root.dirty) { root.dirty = false; root.dataRev++; root.updatedAt = Qt.formatTime(new Date(), "HH:mm:ss") }
    }
    Timer { interval: 60000; running: true; repeat: true; onTriggered: root.refreshKind("crypto") }
    Timer {
        interval: Math.max(15, Plasmoid.configuration.etfInterval) * 1000
        running: true; repeat: true
        onTriggered: root.refreshKind("etf")
    }

    // ── Interfaz ────────────────────────────────────────────────
    fullRepresentation: FacetCard {
        Layout.preferredWidth: Kirigami.Units.gridUnit * 22
        Layout.preferredHeight: Kirigami.Units.gridUnit * 33
        Layout.minimumWidth: Kirigami.Units.gridUnit * 16
        Layout.minimumHeight: Kirigami.Units.gridUnit * 22
        cut: 20
        padding: 18
        fillColor: root.cBg
        strokeColor: root.cLine
        accent: root.dayUp ? root.cSage : root.cPlum
        accentSize: 30

        ColumnLayout {
            anchors.fill: parent
            spacing: 14

            // Encabezado
            RowLayout {
                Layout.fillWidth: true
                Layout.rightMargin: 18
                Text {
                    text: "MERCADOS"
                    color: root.cDim
                    font.family: root.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    font.letterSpacing: 3
                }
                Item { Layout.fillWidth: true }
                Rectangle {
                    width: 7; height: 7; rotation: 45
                    color: root.live ? root.cSage : root.cPlum
                    SequentialAnimation on opacity {
                        running: root.live; loops: Animation.Infinite
                        NumberAnimation { to: 0.3; duration: 900; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1; duration: 900; easing.type: Easing.InOutSine }
                    }
                }
                Text {
                    text: root.live ? "EN VIVO" : "CONECTANDO"
                    color: root.cDim
                    font.family: root.fontFamily
                    font.pixelSize: 10
                    font.letterSpacing: 2
                }
            }

            // Valor de la cartera (solo si hay tenencias)
            ColumnLayout {
                visible: root.portfolio.any
                spacing: 2
                Text {
                    text: "US$ " + root.fmt(root.portfolio.tot)
                    color: root.cText
                    font.family: root.fontFamily
                    font.pixelSize: 28
                    font.weight: Font.Light
                    font.features: ({ "tnum": 1 })
                }
                Text {
                    text: (root.portfolio.chg >= 0 ? "+" : "−") + "US$ " + root.fmt(Math.abs(root.portfolio.chg))
                          + "   " + root.fmtPct(root.portfolio.pct) + "  hoy"
                    color: root.portfolio.chg >= 0 ? root.cSage : root.cPlum
                    font.family: root.fontFamily
                    font.pixelSize: 12
                    font.features: ({ "tnum": 1 })
                }
                Text {
                    visible: root.portfolio.cost > 0
                    text: "Invertido US$ " + root.fmt(root.portfolio.cost) + "   ·   "
                          + (root.portfolio.gain >= 0 ? "+" : "−") + "US$ " + root.fmt(Math.abs(root.portfolio.gain))
                          + "  " + root.fmtPct(root.portfolio.gainPct) + " total"
                    color: root.cDim
                    font.family: root.fontFamily
                    font.pixelSize: 11
                    font.features: ({ "tnum": 1 })
                }
            }

            // Gráfica principal
            FacetCard {
                Layout.fillWidth: true
                Layout.preferredHeight: Kirigami.Units.gridUnit * 13
                cut: 12
                padding: 14
                fillColor: root.cInset
                strokeColor: root.cLine

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        ColumnLayout {
                            spacing: 0
                            Text {
                                text: root.sel ? root.sel.sym : "—"
                                color: root.cText
                                font.family: root.fontFamily
                                font.pixelSize: 17
                                font.weight: Font.DemiBold
                            }
                            Text {
                                text: root.sel ? (root.sel.kind === "crypto" ? "CRIPTO · USDT" : "ETF · USD") : ""
                                color: root.cDim
                                font.family: root.fontFamily
                                font.pixelSize: 9
                                font.letterSpacing: 1.5
                            }
                        }
                        Item { Layout.fillWidth: true }
                        ColumnLayout {
                            spacing: 0
                            Text {
                                Layout.alignment: Qt.AlignRight
                                text: root.sel ? root.fmt(root.sel.price) : "—"
                                color: root.cText
                                font.family: root.fontFamily
                                font.pixelSize: 20
                                font.features: ({ "tnum": 1 })
                            }
                            Text {
                                Layout.alignment: Qt.AlignRight
                                text: root.sel && root.sel.price ? root.fmtPct(root.sel.pct) : ""
                                color: root.sel && root.sel.pct >= 0 ? root.cSage : root.cPlum
                                font.family: root.fontFamily
                                font.pixelSize: 11
                                font.features: ({ "tnum": 1 })
                            }
                        }
                    }

                    LineChart {
                        id: big
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        points: root.sel ? (root.series[root.sel.sym + "|" + root.range] || []) : []
                        rev: root.dataRev
                        lineWidth: 1.8
                        showBaseline: true
                        guideColor: root.cText
                        refColor: root.cText
                        refValue: {
                            if (!root.sel) return 0
                            var q = root.holdings[root.sel.sym], c = root.costs[root.sel.sym]
                            return q > 0 && c > 0 ? c / q : 0
                        }
                        refLabel: "tu compra " + root.fmt(refValue)
                        lineColor: {
                            var p = points
                            return p && p.length > 1 && p[p.length - 1].v < p[0].v ? root.cPlum : root.cSage
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onPositionChanged: function (mouse) { big.hoverIndex = big.indexAt(mouse.x) }
                            onExited: big.hoverIndex = -1
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            color: root.cDim
                            font.family: root.fontFamily
                            font.pixelSize: 10
                            font.features: ({ "tnum": 1 })
                            text: {
                                var p = big.points
                                if (big.hoverIndex >= 0 && p && p[big.hoverIndex]) {
                                    var pt = p[big.hoverIndex]
                                    return Qt.formatDateTime(new Date(pt.t), root.range === "1D" ? "HH:mm" : (root.range === "6M" || root.range === "1A" ? "dd/MM/yy" : "dd/MM HH:mm"))
                                           + "  ·  " + root.fmt(pt.v)
                                }
                                return ({ "1D": root.sel && root.sel.kind === "etf" ? "Última sesión" : "Últimas 24 h",
                                          "1S": "Última semana", "1M": "Último mes",
                                          "6M": "Últimos 6 meses", "1A": "Último año" })[root.range]
                            }
                        }
                        Repeater {
                            model: ["1D", "1S", "1M", "6M", "1A"]
                            delegate: Rectangle {
                                required property string modelData
                                readonly property bool active: root.range === modelData
                                width: 30; height: 18
                                color: active ? Qt.rgba(root.cPlum.r, root.cPlum.g, root.cPlum.b, 0.22) : "transparent"
                                border.width: 1
                                border.color: active ? root.cPlum : root.cLine
                                Text {
                                    anchors.centerIn: parent
                                    text: parent.modelData
                                    color: parent.active ? root.cText : root.cDim
                                    font.family: root.fontFamily
                                    font.pixelSize: 10
                                    font.weight: Font.DemiBold
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.range = parent.modelData
                                }
                            }
                        }
                    }
                }
            }

            // Lista de activos
            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 2
                model: assetModel
                boundsBehavior: Flickable.StopAtBounds

                delegate: Item {
                    id: rowItem
                    required property int index
                    required property string sym
                    required property string kind
                    required property real price
                    required property real pct
                    required property real qty
                    readonly property bool isSel: root.selected === index
                    property real prevPrice: 0

                    width: ListView.view.width
                    height: 46

                    onPriceChanged: {
                        if (prevPrice && price !== prevPrice) {
                            flashColor.to = price > prevPrice ? root.cSage : root.cPlum
                            flash.restart()
                        }
                        prevPrice = price
                    }

                    Rectangle {
                        anchors.fill: parent
                        color: rowItem.isSel ? "#1B211F" : (hover.containsMouse ? "#161B19" : "transparent")
                    }
                    Rectangle {
                        visible: rowItem.isSel
                        width: 3; height: parent.height
                        color: root.cPlum
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 8
                        spacing: 10

                        ColumnLayout {
                            Layout.preferredWidth: 62
                            spacing: 1
                            Text {
                                text: rowItem.sym
                                color: root.cText
                                font.family: root.fontFamily
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                            }
                            Text {
                                text: (rowItem.kind === "crypto" ? "CRIPTO" : "ETF")
                                      + (rowItem.qty > 0 ? " · " + rowItem.qty : "")
                                color: root.cDim
                                font.family: root.fontFamily
                                font.pixelSize: 9
                                font.letterSpacing: 1.2
                            }
                        }

                        LineChart {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 28
                            points: root.series[rowItem.sym + "|1D"] || []
                            rev: root.dataRev
                            lineWidth: 1.2
                            showDot: false
                            lineColor: rowItem.pct >= 0 ? root.cSage : root.cPlum
                        }

                        ColumnLayout {
                            Layout.preferredWidth: 86
                            spacing: 1
                            Text {
                                id: priceText
                                Layout.alignment: Qt.AlignRight
                                text: root.fmt(rowItem.price)
                                color: root.cText
                                font.family: root.fontFamily
                                font.pixelSize: 13
                                font.features: ({ "tnum": 1 })
                                SequentialAnimation {
                                    id: flash
                                    ColorAnimation { id: flashColor; target: priceText; property: "color"; duration: 80 }
                                    ColorAnimation { target: priceText; property: "color"; to: root.cText; duration: 900 }
                                }
                            }
                            Text {
                                Layout.alignment: Qt.AlignRight
                                text: rowItem.price ? root.fmtPct(rowItem.pct) : ""
                                color: rowItem.pct >= 0 ? root.cSage : root.cPlum
                                font.family: root.fontFamily
                                font.pixelSize: 10
                                font.features: ({ "tnum": 1 })
                            }
                        }
                    }

                    MouseArea {
                        id: hover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.selected = rowItem.index
                    }
                }
            }

            // Pie
            Text {
                Layout.fillWidth: true
                text: "Binance · Yahoo Finance  —  act. " + root.updatedAt
                color: Qt.rgba(root.cDim.r, root.cDim.g, root.cDim.b, 0.6)
                font.family: root.fontFamily
                font.pixelSize: 9
                font.letterSpacing: 0.5
            }
        }
    }
}
