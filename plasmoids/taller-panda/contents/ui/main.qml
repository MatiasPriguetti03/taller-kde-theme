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
    readonly property color cLine: "#39443E"
    readonly property color cText: "#F5EDDB"
    readonly property color cDim: "#A3ADA6"
    // El acento es el del carril activo; el contraste, el del otro carril
    readonly property color cAccent: Kirigami.Theme.hoverColor
    readonly property color cContrast: cAccent.r > cAccent.g ? "#7DBB90" : "#E285BF"
    readonly property string fontFamily: Kirigami.Theme.defaultFont.family

    // ── Estado ──────────────────────────────────────────────────
    // phase: "focus" | "break" | "long"
    property string phase: "focus"
    property bool running: false
    property real endTime: 0
    property int remaining: phaseLength("focus")
    property int count: 0                       // bloques terminados hoy

    function phaseLength(ph) {
        var c = Plasmoid.configuration
        return (ph === "focus" ? c.focusMin : ph === "long" ? c.longBreakMin : c.breakMin) * 60
    }
    function todayKey() { return Qt.formatDate(new Date(), "yyyy-MM-dd") }
    function loadCount() {
        count = Plasmoid.configuration.dayKey === todayKey() ? Plasmoid.configuration.dayCount : 0
    }
    function saveCount() {
        Plasmoid.configuration.dayKey = todayKey()
        Plasmoid.configuration.dayCount = count
    }

    function start() {
        endTime = Date.now() + remaining * 1000
        running = true
    }
    function pause() {
        tick()
        running = false
    }
    function reset() {
        running = false
        phase = "focus"
        remaining = phaseLength("focus")
    }
    function skip() { finish(false) }

    function finish(natural) {
        running = false
        if (phase === "focus") {
            if (natural) { count++; saveCount() }
            phase = (count > 0 && count % 4 === 0 && natural) ? "long" : "break"
            remaining = phaseLength(phase)
            if (natural) notify("Bloque terminado", count + (count === 1 ? " bloque" : " bloques")
                                + " hoy. Descanso de " + Math.round(remaining / 60) + " min.")
            start()                                  // el descanso arranca solo
        } else {
            phase = "focus"
            remaining = phaseLength("focus")
            if (natural) notify("Fin del descanso", "Cuando quieras, arrancá el próximo bloque.")
        }
    }

    function tick() {
        if (!running) return
        var left = Math.max(0, Math.round((endTime - Date.now()) / 1000))
        remaining = left
        if (left === 0) finish(true)
    }

    function notify(title, body) {
        var esc = s => "'" + String(s).replace(/'/g, "'\\''") + "'"
        exec.connectSource("notify-send -a 'Panda de foco' -i chronometer " + esc(title) + " " + esc(body)
                           + "; paplay /usr/share/sounds/ocean/stereo/complete-media-burn.oga # " + Date.now())
    }

    function mmss(s) {
        var m = Math.floor(s / 60), r = s % 60
        return (m < 10 ? "0" : "") + m + ":" + (r < 10 ? "0" : "") + r
    }

    Component.onCompleted: loadCount()

    Connections {
        target: Plasmoid.configuration
        function onFocusMinChanged() { if (!root.running && root.phase === "focus") root.remaining = root.phaseLength("focus") }
    }

    Timer { interval: 250; running: root.running; repeat: true; onTriggered: root.tick() }
    Timer {   // reinicio del contador al cambiar el día
        interval: 60000; running: true; repeat: true
        onTriggered: if (Plasmoid.configuration.dayKey !== root.todayKey() && root.count > 0) { root.count = 0; root.saveCount() }
    }

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: function (source) { disconnectSource(source) }
    }

    component FacetButton: Item {
        id: btn
        property string icon
        property bool primary: false
        signal clicked
        implicitWidth: primary ? 52 : 38
        implicitHeight: primary ? 40 : 32
        FacetCard {
            anchors.fill: parent
            cut: btn.primary ? 9 : 7
            padding: 0
            fillColor: btn.primary ? Qt.rgba(root.cContrast.r, root.cContrast.g, root.cContrast.b, area.containsMouse ? 0.38 : 0.24)
                                   : (area.containsMouse ? "#39443E" : "#222925")
            strokeColor: btn.primary ? root.cContrast : root.cLine
        }
        Kirigami.Icon {
            anchors.centerIn: parent
            width: btn.primary ? 20 : 16
            height: width
            source: btn.icon
            isMask: true
            color: root.cText
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
    }

    fullRepresentation: FacetCard {
        Layout.preferredWidth: Kirigami.Units.gridUnit * 17
        Layout.preferredHeight: Kirigami.Units.gridUnit * 24
        Layout.minimumWidth: Kirigami.Units.gridUnit * 14
        Layout.minimumHeight: Kirigami.Units.gridUnit * 20
        cut: 20
        padding: 18
        fillColor: root.cBg
        strokeColor: root.cLine
        accent: root.phase === "focus" ? root.cContrast : root.cAccent
        accentSize: 30

        ColumnLayout {
            anchors.fill: parent
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                Layout.rightMargin: 18
                Text {
                    text: "FOCO"
                    color: root.cDim
                    font.family: root.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.6
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: Math.min(root.count, 8) + " / 8 hoy" + (root.count > 8 ? "  +" + (root.count - 8) : "")
                    color: root.count >= 8 ? root.cAccent : root.cDim
                    font.family: root.fontFamily
                    font.pixelSize: 12
                    font.letterSpacing: 0.3
                    font.features: ({ "tnum": 1 })
                }
            }

            Panda {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 140
                lit: root.count
                active: root.running && root.phase === "focus"
                progress: root.phase === "focus" ? 1 - root.remaining / root.phaseLength("focus") : 0
                sage: root.cAccent
                plum: root.cContrast
                line: root.cLine
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: root.mmss(root.remaining)
                color: root.cText
                font.family: root.fontFamily
                font.pixelSize: 44
                font.weight: Font.Light
                font.features: ({ "tnum": 1 })
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: -6
                text: (root.phase === "focus" ? "BLOQUE DE FOCO" : root.phase === "long" ? "DESCANSO LARGO" : "DESCANSO")
                      + (root.running ? "" : "  ·  EN PAUSA")
                color: root.phase === "focus" ? root.cContrast : root.cAccent
                font.family: root.fontFamily
                font.pixelSize: 12
                font.letterSpacing: 0.6
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 4
                spacing: 10
                FacetButton {
                    icon: "edit-undo"
                    onClicked: root.reset()
                }
                FacetButton {
                    primary: true
                    icon: root.running ? "media-playback-pause" : "media-playback-start"
                    onClicked: root.running ? root.pause() : root.start()
                }
                FacetButton {
                    icon: "media-skip-forward"
                    onClicked: root.skip()
                }
            }
        }
    }
}
