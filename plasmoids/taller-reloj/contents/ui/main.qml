import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    readonly property color cBg: "#E61A201D"
    readonly property color cInset: "#B30E1211"
    readonly property color cLine: "#39443E"
    readonly property color cText: "#F5EDDB"
    readonly property color cDim: "#A3ADA6"
    // El acento es el del carril activo; el contraste, el del otro carril
    readonly property color cAccent: Kirigami.Theme.hoverColor
    readonly property color cContrast: cAccent.r > cAccent.g ? "#7DBB90" : "#E285BF"
    readonly property string fontFamily: Kirigami.Theme.defaultFont.family

    property var now: new Date()
    property var events: []
    property string status: ""          // mensaje de error o vacío
    readonly property string statusHint: /\/public\//.test(url)
        ? "Pegaste la dirección pública. Usá la «Dirección secreta en formato iCal» (contiene /private-)."
        : "Google no devolvió el calendario. Verificá que la dirección esté completa."
    property bool loaded: false
    property int reqId: 0
    readonly property string url: (Plasmoid.configuration.icalUrl || "").trim()
    readonly property bool hasUrl: /^https?:\/\/[^'\s]+$/.test(url) || /^file:\/\/[^'\s]+$/.test(url)

    readonly property string script: Qt.resolvedUrl("../code/agenda.py").toString().replace(/^file:\/\//, "")

    function refresh() {
        if (!hasUrl) { events = []; loaded = false; return }
        reqId++
        exec.connectSource("python3 -I '" + script + "' '" + url + "' 7 # " + reqId)
    }

    onUrlChanged: refresh()
    Component.onCompleted: refresh()

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: function (source, data) {
            disconnectSource(source)
            try {
                var r = JSON.parse(data["stdout"])
                if (r.error) { root.status = "No pude leer el calendario"; console.warn("taller-reloj:", r.error); return }
                root.events = r
                root.status = ""
                root.loaded = true
            } catch (e) {
                root.status = "No pude leer el calendario"
            }
        }
    }

    Timer {
        interval: 1000; running: true; repeat: true
        onTriggered: root.now = new Date()
    }
    Timer { interval: 5 * 60 * 1000; running: true; repeat: true; onTriggered: root.refresh() }

    // ── Cálculos de agenda ──────────────────────────────────────
    readonly property var upcoming: {
        var t = now.getTime()
        return events.filter(e => e.end > t)
    }
    // Evento destacado: el que está en curso (no de día completo) o el próximo
    readonly property var featured: {
        var t = now.getTime()
        var timed = upcoming.filter(e => !e.allDay)
        return timed.length ? timed[0] : null
    }
    readonly property bool featuredNow: featured ? featured.start <= now.getTime() : false
    readonly property var rest: {
        var f = featured
        return upcoming.filter(e => e !== f).slice(0, 5)
    }

    function dayStart(d) { var x = new Date(d); x.setHours(0, 0, 0, 0); return x.getTime() }
    function dayLabel(ms) {
        var diff = Math.round((dayStart(ms) - dayStart(now)) / 86400000)
        if (diff <= 0) return "Hoy"
        if (diff === 1) return "Mañana"
        var s = new Date(ms).toLocaleDateString(Qt.locale(), "dddd")
        return s.charAt(0).toUpperCase() + s.slice(1)
    }
    function hhmm(ms) { return Qt.formatTime(new Date(ms), "HH:mm") }
    function span(min) {
        if (min < 1) return "menos de 1 min"
        if (min < 60) return min + " min"
        var h = Math.floor(min / 60), m = min % 60
        return h + " h" + (m ? " " + m + " min" : "")
    }
    function countdown(e) {
        var t = now.getTime()
        if (e.start <= t) return "AHORA  ·  termina en " + span(Math.ceil((e.end - t) / 60000))
        var mins = Math.ceil((e.start - t) / 60000)
        if (mins < 24 * 60) return "PRÓXIMO  ·  en " + span(mins)
        return "PRÓXIMO  ·  " + dayLabel(e.start).toUpperCase() + " " + hhmm(e.start)
    }

    // ── Interfaz ────────────────────────────────────────────────
    fullRepresentation: FacetCard {
        Layout.preferredWidth: Kirigami.Units.gridUnit * 22
        Layout.preferredHeight: Kirigami.Units.gridUnit * 24
        Layout.minimumWidth: Kirigami.Units.gridUnit * 16
        Layout.minimumHeight: Kirigami.Units.gridUnit * 16
        cut: 20
        padding: 18
        fillColor: root.cBg
        strokeColor: root.cLine
        accent: root.featuredNow ? root.cContrast : root.cAccent
        accentSize: 30

        ColumnLayout {
            anchors.fill: parent
            spacing: 12

            // Fecha
            Text {
                text: root.now.toLocaleDateString(Qt.locale(), "dddd d 'de' MMMM").toUpperCase()
                color: root.cDim
                font.family: root.fontFamily
                font.pixelSize: 12
                font.weight: Font.DemiBold
                font.letterSpacing: 0.6
            }

            // Hora
            RowLayout {
                spacing: 6
                Layout.topMargin: -6
                Text {
                    text: Qt.formatTime(root.now, "HH:mm")
                    color: root.cText
                    font.family: root.fontFamily
                    font.pixelSize: 76
                    font.weight: Font.ExtraLight
                    font.features: ({ "tnum": 1 })
                }
                ColumnLayout {
                    Layout.alignment: Qt.AlignBottom
                    Layout.bottomMargin: 14
                    spacing: 6
                    Rectangle {
                        width: 8; height: 8; rotation: 45
                        color: root.cContrast
                        opacity: root.now.getSeconds() % 2 ? 1 : 0.35
                        Behavior on opacity { NumberAnimation { duration: 400 } }
                    }
                    Text {
                        visible: Plasmoid.configuration.showSeconds
                        text: Qt.formatTime(root.now, "ss")
                        color: root.cDim
                        font.family: root.fontFamily
                        font.pixelSize: 16
                        font.features: ({ "tnum": 1 })
                    }
                }
            }

            // Evento destacado
            FacetCard {
                Layout.fillWidth: true
                Layout.preferredHeight: feat.implicitHeight + 28
                cut: 10
                padding: 14
                fillColor: root.cInset
                strokeColor: root.featuredNow ? root.cContrast : root.cLine

                ColumnLayout {
                    id: feat
                    anchors.left: parent.left
                    anchors.right: parent.right
                    spacing: 4

                    Text {
                        text: !root.hasUrl ? "AGENDA"
                              : root.featured ? root.countdown(root.featured)
                              : root.status ? root.status.toUpperCase()
                              : root.loaded ? "SIN EVENTOS" : "CARGANDO…"
                        color: root.featuredNow || root.status ? root.cContrast : root.cAccent
                        font.family: root.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.6
                    }
                    Text {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: !root.hasUrl ? "Conectá tu Google Calendar"
                              : root.featured ? root.featured.title
                              : root.status ? "Revisá la dirección en Configurar"
                              : "Nada más por los próximos 7 días"
                        color: root.cText
                        font.family: root.fontFamily
                        font.pixelSize: 16
                        font.weight: Font.DemiBold
                    }
                    Text {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        elide: Text.ElideRight
                        maximumLineCount: 2
                        visible: text.length > 0
                        text: !root.hasUrl ? "Clic derecho → Configurar y pegá la dirección secreta iCal de tu calendario."
                              : root.featured ? root.hhmm(root.featured.start) + " – " + root.hhmm(root.featured.end)
                                                + (root.featured.location ? "  ·  " + root.featured.location : "")
                              : root.status ? root.statusHint
                              : ""
                        color: root.cDim
                        font.family: root.fontFamily
                        font.pixelSize: 12
                    }
                    // Avance del evento en curso
                    Item {
                        visible: root.featuredNow
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        Layout.preferredHeight: 3
                        Rectangle { anchors.fill: parent; color: root.cLine }
                        Rectangle {
                            height: parent.height
                            color: root.cContrast
                            width: root.featured && root.featuredNow
                                   ? parent.width * Math.min(1, (root.now.getTime() - root.featured.start) / (root.featured.end - root.featured.start))
                                   : 0
                        }
                    }
                }
            }

            // Resto de la agenda
            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                interactive: false
                model: root.rest
                spacing: 0
                delegate: Item {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool newDay: index === 0
                        || root.dayStart(root.rest[index - 1].start) !== root.dayStart(modelData.start)
                    width: ListView.view.width
                    height: 34 + (newDay ? 18 : 0)

                    Text {
                        visible: row.newDay
                        y: 2
                        text: root.dayLabel(row.modelData.start).toUpperCase()
                        color: root.cDim
                        font.family: root.fontFamily
                        font.pixelSize: 11
                        font.letterSpacing: 0.6
                    }
                    RowLayout {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 34
                        spacing: 12
                        Text {
                            Layout.preferredWidth: 44
                            text: row.modelData.allDay ? "todo\nel día" : root.hhmm(row.modelData.start)
                            color: row.modelData.allDay ? root.cDim : root.cText
                            font.family: root.fontFamily
                            font.pixelSize: row.modelData.allDay ? 9 : 13
                            lineHeight: 0.9
                            font.features: ({ "tnum": 1 })
                        }
                        Rectangle {
                            width: 6; height: 6; rotation: 45
                            color: row.modelData.allDay ? root.cAccent : root.cLine
                            border.width: 1
                            border.color: row.modelData.allDay ? root.cAccent : root.cDim
                        }
                        Text {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            text: row.modelData.title
                            color: root.cText
                            font.family: root.fontFamily
                            font.pixelSize: 13
                        }
                    }
                }
            }
        }
    }
}
