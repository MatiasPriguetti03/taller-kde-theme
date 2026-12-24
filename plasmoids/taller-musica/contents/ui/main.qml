import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.private.mpris as Mpris
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    // ── Paleta Taller (sigue automáticamente el carril Esmeralda / Ciruela) ──
    readonly property color cBg: "#EB1A201D"
    readonly property color cInset: "#B80E1211"
    readonly property color cLine: "#39443E"
    readonly property color cText: "#F5EDDB"
    readonly property color cDim: "#A3ADA6"
    readonly property color cAccent: Kirigami.Theme.hoverColor
    readonly property color cAccentSoft: Qt.rgba(cAccent.r, cAccent.g, cAccent.b, 0.22)
    readonly property string fontUI: Kirigami.Theme.defaultFont.family
    readonly property string fontMono: "JetBrainsMono Nerd Font"

    readonly property bool showVisualizer: Plasmoid.configuration.showVisualizer
    readonly property bool hideWhenIdle: Plasmoid.configuration.hideWhenIdle
    readonly property int maxBarWidth: Plasmoid.configuration.maxWidth || 240

    Mpris.Mpris2Model {
        id: mprisModel
    }

    readonly property var player: mprisModel.currentPlayer
    readonly property bool hasPlayer: player !== null && (trackTitle.length > 0 || playerIdentity.length > 0)
    readonly property bool isPlaying: player !== null && player.playbackStatus === Mpris.PlaybackStatus.Playing
    readonly property string trackTitle: player ? (player.track || player.identity || "") : ""
    readonly property string trackArtist: player ? (player.artist || "") : ""
    readonly property string trackAlbum: player ? (player.album || "") : ""
    readonly property string artUrl: player ? (player.artUrl || "") : ""
    readonly property string playerIdentity: player ? (player.identity || "MPRIS") : ""
    readonly property real trackLength: player ? (player.length || 0) : 0
    property real trackPos: 0
    property double lastWheelTs: 0

    // ── Espectro de audio (cava / parec fallback) ────────────────────────────
    property var bars: [12, 22, 16, 28, 18, 14, 24, 15]
    property string barsFile: ""
    property string vizBackend: "cava"
    readonly property string cavaScript: Qt.resolvedUrl("../code/cava-bars.py").toString().replace(/^file:\/\//, "")
    property int hbReq: 0

    P5Support.DataSource {
        id: cavaExec
        engine: "executable"
        connectedSources: []
        onNewData: function (source, data) {
            disconnectSource(source)
            var out = (data["stdout"] || "").trim()
            if (out.indexOf("|") > 0) {
                var parts = out.split("|")
                root.barsFile = parts[0]
                root.vizBackend = parts[1]
            }
        }
    }

    function sendHeartbeat() {
        if (!root.showVisualizer) return
        root.hbReq++
        cavaExec.connectSource("python3 '" + root.cavaScript + "' pulse # " + root.hbReq)
    }

    function stopCava() {
        root.hbReq++
        cavaExec.connectSource("python3 '" + root.cavaScript + "' stop # " + root.hbReq)
        root.bars = [10, 10, 10, 10, 10, 10, 10, 10]
    }

    onIsPlayingChanged: {
        if (isPlaying && showVisualizer) {
            sendHeartbeat()
        } else {
            stopCava()
        }
    }

    Component.onCompleted: {
        if (isPlaying && showVisualizer) sendHeartbeat()
    }
    Component.onDestruction: stopCava()

    // Latido cada 3 s mientras reproduce (si se pausa o cierra, el daemon muere solo)
    Timer {
        interval: 3000
        running: root.isPlaying && root.showVisualizer
        repeat: true
        onTriggered: root.sendHeartbeat()
    }

    // Lectura de RAM (/dev/shm) a ~18 fps sin lanzar procesos
    Timer {
        interval: 55
        running: root.isPlaying && root.showVisualizer && root.barsFile.length > 0
        repeat: true
        onTriggered: {
            var xhr = new XMLHttpRequest()
            xhr.open("GET", "file://" + root.barsFile, true)
            xhr.onreadystatechange = function () {
                if (xhr.readyState === XMLHttpRequest.DONE && xhr.responseText) {
                    var parts = xhr.responseText.trim().split(";")
                    if (parts.length >= 6) {
                        var next = []
                        for (var i = 0; i < 8; i++) {
                            var v = parseInt(parts[i] || "0", 10)
                            next.push(isNaN(v) ? 8 : Math.max(8, Math.min(100, v)))
                        }
                        root.bars = next
                    }
                }
            }
            xhr.send()
        }
    }

    // Posición en el popup
    Timer {
        interval: 1000
        running: root.expanded && root.hasPlayer
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (root.player) {
                root.player.updatePosition()
                root.trackPos = root.player.position || 0
            }
        }
    }

    function fmtTime(us) {
        if (!us || us <= 0) return "0:00"
        var s = Math.floor(us / 1000000)
        var m = Math.floor(s / 60)
        var r = s % 60
        return m + ":" + (r < 10 ? "0" + r : r)
    }

    toolTipMainText: hasPlayer ? trackTitle : "Taller · Música"
    toolTipSubText: hasPlayer
        ? (trackArtist ? trackArtist + " · " : "") + playerIdentity + (isPlaying ? " (reproduciendo)" : " (en pausa)")
        : "Sin reproducción activa"

    Plasmoid.status: (!hasPlayer && hideWhenIdle) ? PlasmaCore.Types.HiddenStatus : PlasmaCore.Types.ActiveStatus

    // ── Representación compacta en la Isla Izquierda ─────────────────────────
    compactRepresentation: Item {
        id: compact
        readonly property bool hidden: !root.hasPlayer && root.hideWhenIdle
        visible: !hidden
        Layout.minimumWidth: hidden ? 0 : Math.min(row.implicitWidth + 14, root.maxBarWidth)
        Layout.preferredWidth: hidden ? 0 : Math.min(row.implicitWidth + 14, root.maxBarWidth)
        Layout.maximumWidth: hidden ? 0 : root.maxBarWidth
        Layout.fillHeight: true

        // Separador sutil a la izquierda (entre TALLER y música)
        Rectangle {
            visible: root.hasPlayer
            width: 1
            height: 14
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            color: root.cLine
        }

        RowLayout {
            id: row
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 4
            spacing: 7

            // Mini visualizador cava (6 barras) o ícono nota
            Item {
                visible: root.hasPlayer && root.showVisualizer
                Layout.preferredWidth: 22
                Layout.preferredHeight: 16
                Layout.alignment: Qt.AlignVCenter

                Row {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 1
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 2
                    Repeater {
                        model: 6
                        Rectangle {
                            width: 2
                            radius: 1
                            anchors.bottom: parent.bottom
                            height: root.isPlaying
                                ? Math.max(3, Math.round(((root.bars[index] || 10) / 100.0) * 14))
                                : 3
                            color: root.isPlaying ? root.cAccent : root.cDim
                            Behavior on height {
                                NumberAnimation { duration: 60; easing.type: Easing.OutQuad }
                            }
                        }
                    }
                }
            }

            // Texto: Título · Artista
            Text {
                id: label
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: root.hasPlayer
                    ? (root.trackTitle + (root.trackArtist ? "  ·  " + root.trackArtist : ""))
                    : "♪"
                color: root.isPlaying ? root.cText : root.cDim
                font.family: root.fontUI
                font.pixelSize: 13
                font.weight: root.isPlaying ? Font.DemiBold : Font.Normal
                elide: Text.ElideRight
            }

            // Botón micro Play / Pause inline
            Rectangle {
                visible: root.hasPlayer
                Layout.preferredWidth: 20
                Layout.preferredHeight: 20
                Layout.alignment: Qt.AlignVCenter
                radius: 2
                color: playHover.containsMouse ? root.cAccentSoft : "transparent"

                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: 13
                    height: 13
                    source: root.isPlaying ? "media-playback-pause" : "media-playback-start"
                    isMask: true
                    color: playHover.containsMouse ? root.cAccent : root.cText
                }

                MouseArea {
                    id: playHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: function (mouse) {
                        mouse.accepted = true
                        if (root.player) root.player.PlayPause()
                    }
                }
            }
        }

        // Click en la píldora abre popup; click medio = play/pause; rueda = sig/ant
        MouseArea {
            anchors.fill: parent
            anchors.rightMargin: root.hasPlayer ? 24 : 0
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            cursorShape: Qt.PointingHandCursor
            onClicked: function (mouse) {
                if (mouse.button === Qt.MiddleButton) {
                    if (root.player) root.player.PlayPause()
                } else {
                    root.expanded = !root.expanded
                }
            }
            onWheel: function (wheel) {
                var now = Date.now()
                if (now - root.lastWheelTs < 260 || !root.player) return
                root.lastWheelTs = now
                if (wheel.angleDelta.y > 0) root.player.Previous()
                else if (wheel.angleDelta.y < 0) root.player.Next()
            }
        }
    }

    // ── Popup completo estilo Taller ─────────────────────────────────────────
    fullRepresentation: Item {
        Layout.preferredWidth: 356
        Layout.minimumWidth: 332
        Layout.preferredHeight: root.hasPlayer ? (mprisModel.count > 1 ? 242 : 212) : 120
        Layout.minimumHeight: root.hasPlayer ? 212 : 120

        FacetCard {
            anchors.fill: parent
            anchors.margins: 4
            fillColor: root.cBg
            strokeColor: root.cLine
            accent: root.cAccent
            accentSize: 16
            padding: 14

            ColumnLayout {
                anchors.fill: parent
                spacing: 10

                // Cabecera
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: "MÚSICA"
                        color: root.cDim
                        font.family: root.fontMono
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        font.letterSpacing: 0.4
                    }
                    Text {
                        text: "◆"
                        color: root.cAccent
                        font.pixelSize: 11
                    }
                    Text {
                        Layout.fillWidth: true
                        text: root.hasPlayer ? root.playerIdentity.toUpperCase() : "EN ESPERA"
                        color: root.cText
                        font.family: root.fontMono
                        font.pixelSize: 12
                        elide: Text.ElideRight
                    }
                    // Barras cava en cabecera del popup
                    Row {
                        visible: root.hasPlayer && root.showVisualizer
                        spacing: 2
                        height: 14
                        Repeater {
                            model: 8
                            Rectangle {
                                width: 2
                                radius: 1
                                anchors.bottom: parent.bottom
                                height: root.isPlaying
                                    ? Math.max(2, Math.round(((root.bars[index] || 10) / 100.0) * 14))
                                    : 2
                                color: root.cAccent
                                Behavior on height {
                                    NumberAnimation { duration: 60; easing.type: Easing.OutQuad }
                                }
                            }
                        }
                    }
                }

                // Cuerpo sin reproducción
                Text {
                    visible: !root.hasPlayer
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    text: "No hay ningún reproductor activo.\nIniciá Spotify, YouTube o cualquier audio para controlarlo acá."
                    color: root.cDim
                    font.family: root.fontUI
                    font.pixelSize: 13
                    wrapMode: Text.WordWrap
                    verticalAlignment: Text.AlignVCenter
                }

                // Cuerpo con reproducción
                RowLayout {
                    visible: root.hasPlayer
                    Layout.fillWidth: true
                    spacing: 12

                    // Carátula
                    Rectangle {
                        Layout.preferredWidth: 70
                        Layout.preferredHeight: 70
                        color: root.cInset
                        border.color: root.cLine
                        border.width: 1
                        clip: true

                        Image {
                            anchors.fill: parent
                            anchors.margins: 1
                            source: root.artUrl
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            visible: status === Image.Ready
                        }
                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 28
                            height: 28
                            source: "emblem-music-symbolic"
                            isMask: true
                            color: root.cDim
                            visible: root.artUrl.length === 0
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3

                        Text {
                            Layout.fillWidth: true
                            text: root.trackTitle || "Sin título"
                            color: root.cText
                            font.family: root.fontUI
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            visible: root.trackArtist.length > 0
                            text: root.trackArtist
                            color: root.cDim
                            font.family: root.fontUI
                            font.pixelSize: 13
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            visible: root.trackAlbum.length > 0
                            text: root.trackAlbum
                            color: Qt.rgba(root.cDim.r, root.cDim.g, root.cDim.b, 0.72)
                            font.family: root.fontUI
                            font.pixelSize: 12
                            elide: Text.ElideRight
                        }
                    }
                }

                // Barra de progreso interactiva
                ColumnLayout {
                    visible: root.hasPlayer && root.trackLength > 0
                    Layout.fillWidth: true
                    spacing: 3

                    Item {
                        Layout.fillWidth: true
                        height: 12

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width
                            height: 3
                            color: root.cLine
                            Rectangle {
                                width: root.trackLength > 0
                                    ? Math.max(0, Math.min(parent.width, parent.width * (root.trackPos / root.trackLength)))
                                    : 0
                                height: parent.height
                                color: root.cAccent
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: function (mouse) {
                                if (root.player && root.player.canSeek && root.trackLength > 0) {
                                    var ratio = Math.max(0, Math.min(1, mouse.x / width))
                                    root.player.position = Math.round(ratio * root.trackLength)
                                    root.trackPos = root.player.position
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: root.fmtTime(root.trackPos)
                            color: root.cDim
                            font.family: root.fontMono
                            font.pixelSize: 12
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: root.fmtTime(root.trackLength)
                            color: root.cDim
                            font.family: root.fontMono
                            font.pixelSize: 12
                        }
                    }
                }

                // Controles principales
                RowLayout {
                    visible: root.hasPlayer
                    Layout.fillWidth: true
                    spacing: 8

                    Item { Layout.fillWidth: true }

                    // Anterior
                    Rectangle {
                        Layout.preferredWidth: 34
                        Layout.preferredHeight: 30
                        color: prevMa.containsMouse ? root.cInset : "transparent"
                        border.color: prevMa.containsMouse ? root.cLine : "transparent"
                        border.width: 1
                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 16; height: 16
                            source: "media-skip-backward"
                            isMask: true
                            color: root.cText
                        }
                        MouseArea {
                            id: prevMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (root.player) root.player.Previous()
                        }
                    }

                    // Play / Pause destacado
                    Rectangle {
                        Layout.preferredWidth: 46
                        Layout.preferredHeight: 30
                        color: ppMa.containsMouse ? root.cAccent : root.cAccentSoft
                        border.color: root.cAccent
                        border.width: 1
                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 17; height: 17
                            source: root.isPlaying ? "media-playback-pause" : "media-playback-start"
                            isMask: true
                            color: root.cText
                        }
                        MouseArea {
                            id: ppMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (root.player) root.player.PlayPause()
                        }
                    }

                    // Siguiente
                    Rectangle {
                        Layout.preferredWidth: 34
                        Layout.preferredHeight: 30
                        color: nextMa.containsMouse ? root.cInset : "transparent"
                        border.color: nextMa.containsMouse ? root.cLine : "transparent"
                        border.width: 1
                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 16; height: 16
                            source: "media-skip-forward"
                            isMask: true
                            color: root.cText
                        }
                        MouseArea {
                            id: nextMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (root.player) root.player.Next()
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // Abrir ventana del reproductor
                    Rectangle {
                        visible: root.player && root.player.canRaise
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        color: raiseMa.containsMouse ? root.cInset : "transparent"
                        border.color: raiseMa.containsMouse ? root.cLine : "transparent"
                        border.width: 1
                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 14; height: 14
                            source: "window-new"
                            isMask: true
                            color: root.cDim
                        }
                        MouseArea {
                            id: raiseMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (root.player) root.player.Raise()
                        }
                    }
                }

                // Selector si hay varios reproductores activos
                RowLayout {
                    visible: mprisModel.count > 1
                    Layout.fillWidth: true
                    spacing: 4
                    Repeater {
                        model: mprisModel
                        Rectangle {
                            readonly property bool active: index === mprisModel.currentIndex
                            Layout.preferredHeight: 22
                            Layout.preferredWidth: pLbl.implicitWidth + 14
                            color: active ? root.cAccentSoft : root.cInset
                            border.color: active ? root.cAccent : root.cLine
                            border.width: 1
                            Text {
                                id: pLbl
                                anchors.centerIn: parent
                                text: model.identity || ("Player " + (index + 1))
                                color: active ? root.cText : root.cDim
                                font.family: root.fontMono
                                font.pixelSize: 12
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: mprisModel.currentIndex = index
                            }
                        }
                    }
                }
            }
        }
    }
}
