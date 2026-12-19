import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.private.volume as PA
import org.kde.plasma.private.batterymonitor as BatteryMonitor
import org.kde.plasma.private.brightnesscontrolplugin as BrightCtrl
import org.kde.notificationmanager as NotificationManager
import org.kde.bluezqt as BluezQt
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    // ── Paleta Taller Facetado (sigue automáticamente Esmeralda / Ciruela) ───
    readonly property color cBg: "#F7131615"
    readonly property color cCard: "#1B201E"
    readonly property color cInset: "#111513"
    readonly property color cLine: "#313935"
    readonly property color cText: "#F5EDDB"
    readonly property color cSub: "#B8C0BA"
    readonly property color cDim: "#8E968F"
    readonly property color cSage: "#6BA77C"
    readonly property color cDanger: "#E05A66"
    readonly property color cDangerSoft: "#33E05A66"
    readonly property color cAccent: Kirigami.Theme.hoverColor
    readonly property color cAccentSoft: Qt.rgba(cAccent.r, cAccent.g, cAccent.b, 0.22)
    readonly property color cAccentTile: Qt.rgba(cAccent.r, cAccent.g, cAccent.b, 0.16)
    readonly property string fontUI: Kirigami.Theme.defaultFont.family
    readonly property string fontMono: "JetBrainsMono Nerd Font"
    readonly property real normalVol: 65536.0

    // ── Audio (PipeWire / PulseAudio nativo) ─────────────────────────────────
    PA.SinkModel { id: sinkModel }
    PA.SourceOutputModel { id: sourceOutputModel }

    PA.PulseObjectFilterModel {
        id: realMicStreams
        sourceModel: sourceOutputModel
        filters: [{ role: "VirtualStream", value: false }]
    }
    Repeater {
        id: micStreamCounter
        model: realMicStreams
        visible: false
        Item {
            readonly property string appName: {
                var po = model.PulseObject
                if (!po) return ""
                var p = po.properties || {}
                return String(p["application.name"] || po.name || "").toLowerCase()
            }
            readonly property bool isRealMic: appName.indexOf("cava") === -1
                && appName.indexOf("parec") === -1
                && appName.indexOf("pipewire-pulse") === -1
                && appName.indexOf("monitor") === -1
        }
    }

    readonly property bool micInUse: {
        var n = micStreamCounter.count
        for (var i = 0; i < n; i++) {
            var it = micStreamCounter.itemAt(i)
            if (it && it.isRealMic) return true
        }
        return false
    }

    readonly property var sink: PA.PreferredDevice.sink
    readonly property var source: PA.PreferredDevice.source
    readonly property bool sinkMuted: sink ? sink.muted : true
    readonly property int sinkPercent: sink ? Math.round((sink.volume / normalVol) * 100) : 0
    readonly property bool micMuted: source ? source.muted : false
    readonly property int micPercent: source ? Math.round((source.volume / normalVol) * 100) : 0
    readonly property bool showMicBadge: source !== null && (micInUse || micMuted)

    readonly property string volIcon: {
        if (!sink || sinkMuted || sinkPercent === 0) return "audio-volume-muted"
        if (sinkPercent < 34) return "audio-volume-low"
        if (sinkPercent < 68) return "audio-volume-medium"
        return "audio-volume-high"
    }

    function setSinkRatio(ratio) {
        if (!sink) return
        var v = Math.round(Math.max(0, Math.min(1, ratio)) * normalVol)
        sink.volume = v
        if (v > 0 && sink.muted) sink.muted = false
    }

    function stepSink(deltaPct) {
        if (!sink) return
        var next = Math.max(0, Math.min(100, sinkPercent + deltaPct))
        setSinkRatio(next / 100.0)
    }

    function setMicRatio(ratio) {
        if (!source) return
        var v = Math.round(Math.max(0, Math.min(1, ratio)) * normalVol)
        source.volume = v
        if (v > 0 && source.muted) source.muted = false
    }

    // ── Bluetooth nativo (BluezQt) ───────────────────────────────────────────
    readonly property var btAdapter: BluezQt.Manager.usableAdapter
    readonly property bool btAvailable: btAdapter !== null
    readonly property bool btPowered: btAvailable && btAdapter.powered
    readonly property var btConnected: BluezQt.Manager.connectedDevices || []
    readonly property var btPrimary: btConnected.length > 0 ? btConnected[0] : null
    readonly property int btBattery: {
        for (var i = 0; i < btConnected.length; i++) {
            var d = btConnected[i]
            if (d && d.battery && d.battery.percentage >= 0) return d.battery.percentage
        }
        return -1
    }
    readonly property string btSubtitle: {
        if (!btPowered) return "Desactivado"
        if (btPrimary) {
            var b = (btPrimary.battery && btPrimary.battery.percentage >= 0)
                ? (" · " + btPrimary.battery.percentage + "%")
                : ""
            return btPrimary.name + b
        }
        return "Sin dispositivos"
    }

    // ── Caffeine (inhibición de suspensión nativa PowerDevil) ────────────────
    BatteryMonitor.InhibitionControl {
        id: caffeine
        isSilent: true
    }
    readonly property bool caffeineOn: caffeine.isManuallyInhibited
    function toggleCaffeine() {
        if (caffeineOn) caffeine.uninhibit()
        else caffeine.inhibit("Taller Caffeine")
    }

    // ── No Molestar nativo (NotificationManager) ─────────────────────────────
    NotificationManager.Settings {
        id: notifSettings
        live: true
    }
    property bool dndActive: false
    function syncDnd() {
        var until = notifSettings.notificationsInhibitedUntil
        root.dndActive = until !== undefined && until !== null && !isNaN(until.getTime()) && until.getTime() > Date.now()
    }
    function toggleDnd() {
        if (dndActive) {
            notifSettings.notificationsInhibitedUntil = new Date(0)
        } else {
            var d = new Date()
            d.setFullYear(d.getFullYear() + 1)
            notifSettings.notificationsInhibitedUntil = d
        }
        notifSettings.save()
        syncDnd()
    }
    Connections {
        target: notifSettings
        function onSettingsChanged() { root.syncDnd() }
    }

    // ── Helper liviano: Red, VPN, Teclado, Brillo y Atajos ───────────────────
    property var netState: ({ wifiEnabled: false, wifiSsid: "", ethConnected: false, ethName: "", vpnActive: false, vpnName: "", vpns: [] })
    property var kbState: ({ index: 0, current: "US", layouts: [] })
    property var brightState: ({ available: false, value: 50, max: 100, percent: 50 })
    property var shortcuts: []
    property bool showSinks: false
    property bool showBtList: false
    property int reqId: 0
    readonly property string helperScript: Qt.resolvedUrl("../code/estado.py").toString().replace(/^file:\/\//, "")

    P5Support.DataSource {
        id: helperExec
        engine: "executable"
        connectedSources: []
        onNewData: function (source, data) {
            disconnectSource(source)
            var out = (data["stdout"] || "").trim()
            if (out.startsWith("{")) {
                try {
                    var parsed = JSON.parse(out)
                    if (parsed.net) root.netState = parsed.net
                    if (parsed.kb) root.kbState = parsed.kb
                    if (parsed.bright) root.brightState = parsed.bright
                    if (parsed.shortcuts) root.shortcuts = parsed.shortcuts
                } catch (e) {}
            }
        }
    }

    function runHelper(args) {
        root.reqId++
        helperExec.connectSource("python3 '" + root.helperScript + "' " + args + " # " + root.reqId)
    }

    function runCmd(cmd) {
        root.reqId++
        helperExec.connectSource(cmd + " # " + root.reqId)
    }

    function runShortcut(command) {
        if (!command) return
        root.expanded = false
        var trimmed = String(command).trim()
        if (trimmed.indexOf("spectacle") !== -1) {
            runCmd("bash -c 'sleep 0.25 && " + trimmed.replace(/'/g, "'\\''") + " >/dev/null 2>&1 &'")
        } else {
            runCmd("bash -c '" + trimmed.replace(/'/g, "'\\''") + " >/dev/null 2>&1 &'")
        }
    }

    Component.onCompleted: {
        syncDnd()
        runHelper("status")
    }

    onExpandedChanged: {
        if (expanded) {
            syncDnd()
            runHelper("status")
        } else {
            showSinks = false
            showBtList = false
        }
    }

    Timer {
        interval: root.expanded ? 2000 : 5000
        running: true
        repeat: true
        onTriggered: {
            root.syncDnd()
            root.runHelper("status")
        }
    }

    readonly property string netIcon: {
        if (netState.ethConnected) return "network-wired"
        if (netState.wifiEnabled && netState.wifiSsid) return "network-wireless-signal-excellent"
        if (netState.wifiEnabled) return "network-wireless-disconnected"
        return "network-wireless-off"
    }

    readonly property string netLabel: {
        if (netState.ethConnected) return netState.ethName || "Ethernet"
        if (netState.wifiEnabled && netState.wifiSsid) return netState.wifiSsid
        if (netState.wifiEnabled) return "Sin conexión"
        return "Desactivado"
    }

    toolTipMainText: "Centro de control"
    toolTipSubText: {
        var lines = []
        lines.push("Audio: " + (sinkMuted ? "Silenciado" : sinkPercent + "%") + (sink ? " · " + sink.description : ""))
        if (source && showMicBadge) lines.push("Micrófono: " + (micMuted ? "Silenciado" : "En uso"))
        lines.push("Red: " + netLabel + (netState.vpnActive ? " · VPN " + netState.vpnName : ""))
        if (btAvailable) {
            lines.push("Bluetooth: " + btSubtitle)
        }
        lines.push("Teclado: " + kbState.current + (caffeineOn ? " · Caffeine activo" : ""))
        return lines.join("\n")
    }

    // ── Representación compacta minimalista en la Isla Derecha ───────────────
    compactRepresentation: Item {
        Layout.preferredWidth: barRow.implicitWidth + 8
        Layout.minimumWidth: barRow.implicitWidth + 8
        Layout.fillHeight: true

        RowLayout {
            id: barRow
            anchors.centerIn: parent
            spacing: 6

            // 1. Micrófono (SOLO cuando está en uso o silenciado)
            Item {
                visible: root.showMicBadge
                Layout.preferredHeight: 24
                Layout.preferredWidth: micRow.implicitWidth + 4

                RowLayout {
                    id: micRow
                    anchors.centerIn: parent
                    spacing: 4
                    Kirigami.Icon {
                        Layout.preferredWidth: 14; Layout.preferredHeight: 14
                        source: root.micMuted ? "microphone-sensitivity-muted" : "audio-input-microphone"
                        isMask: true
                        color: root.cDanger
                        scale: micBarMa.pressed ? 0.88 : (micBarMa.containsMouse ? 1.10 : 1.0)
                        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }
                    }
                    Rectangle {
                        visible: root.micInUse && !root.micMuted
                        width: 5; height: 5; radius: 3
                        color: root.cDanger
                    }
                }

                MouseArea {
                    id: micBarMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (root.source) root.source.muted = !root.source.muted
                }
            }

            // 2. Botón único minimalista de Centro de Control (estilo switches, sin recuadro)
            Item {
                Layout.preferredWidth: 28
                Layout.preferredHeight: 26

                Item {
                    id: ccGlyph
                    anchors.centerIn: parent
                    width: 18
                    height: 15

                    readonly property color glyphColor: (root.expanded || ccMa.containsMouse) ? root.cAccent : root.cText
                    opacity: ccMa.pressed ? 0.78 : ((root.expanded || ccMa.containsMouse) ? 1.0 : 0.90)
                    scale: ccMa.pressed ? 0.88 : (ccMa.containsMouse ? 1.10 : 1.0)

                    Behavior on scale {
                        NumberAnimation {
                            duration: ccMa.pressed ? 75 : 150
                            easing.type: ccMa.pressed ? Easing.OutQuad : Easing.OutBack
                        }
                    }
                    Behavior on opacity {
                        NumberAnimation { duration: 120; easing.type: Easing.OutQuad }
                    }

                    // Switch superior
                    Rectangle {
                        x: 0; y: 1
                        width: 18; height: 5.5; radius: 2.75
                        color: "transparent"
                        border.color: ccGlyph.glyphColor
                        border.width: 1.4
                        Behavior on border.color { ColorAnimation { duration: 140 } }

                        Rectangle {
                            width: 3.5; height: 3.5; radius: 1.75
                            anchors.verticalCenter: parent.verticalCenter
                            x: root.expanded ? 2 : (parent.width - width - 2)
                            color: ccGlyph.glyphColor
                            Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                            Behavior on color { ColorAnimation { duration: 140 } }
                        }
                    }

                    // Switch inferior
                    Rectangle {
                        x: 0; y: 8.5
                        width: 18; height: 5.5; radius: 2.75
                        color: ccGlyph.glyphColor
                        opacity: 0.92
                        Behavior on color { ColorAnimation { duration: 140 } }

                        Rectangle {
                            width: 3.5; height: 3.5; radius: 1.75
                            anchors.verticalCenter: parent.verticalCenter
                            x: root.expanded ? (parent.width - width - 2) : 2
                            color: root.cInset
                            Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                        }
                    }
                }

                MouseArea {
                    id: ccMa
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: function (m) {
                        if (m.button === Qt.MiddleButton) {
                            if (root.sink) root.sink.muted = !root.sink.muted
                        } else {
                            root.expanded = !root.expanded
                        }
                    }
                    onWheel: function (w) {
                        root.stepSink(w.angleDelta.y > 0 ? 5 : -5)
                    }
                }
            }
        }
    }

    // ── Componente: Botón de acción en cabecera ──────────────────────────────
    component HeaderBtn: Rectangle {
        id: hbtn
        property string iconSource: ""
        property string glyphText: ""
        property string tip: ""
        property bool danger: false
        signal triggered()

        Layout.preferredWidth: 28
        Layout.preferredHeight: 26
        color: hMa.containsMouse ? (hbtn.danger ? root.cDangerSoft : root.cAccentSoft) : root.cInset
        border.color: hMa.containsMouse ? (hbtn.danger ? root.cDanger : root.cAccent) : root.cLine
        border.width: 1

        Behavior on color { ColorAnimation { duration: 110 } }
        Behavior on border.color { ColorAnimation { duration: 110 } }

        Kirigami.Icon {
            visible: hbtn.iconSource.length > 0
            anchors.centerIn: parent
            width: 14; height: 14
            source: hbtn.iconSource
            isMask: true
            color: hMa.containsMouse ? (hbtn.danger ? root.cDanger : root.cAccent) : root.cText
        }

        Text {
            visible: hbtn.glyphText.length > 0
            anchors.centerIn: parent
            text: hbtn.glyphText
            color: root.cAccent
            font.pixelSize: 13
        }

        QQC2.ToolTip.visible: hMa.containsMouse && hbtn.tip.length > 0
        QQC2.ToolTip.delay: 450
        QQC2.ToolTip.text: hbtn.tip

        MouseArea {
            id: hMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: hbtn.triggered()
        }
    }

    // ── Componente: Toggle Tile 2×2 estilo Flex Hub + Taller ─────────────────
    component QuickTile: Rectangle {
        id: tile
        property string title: ""
        property string subtitle: ""
        property string iconSource: ""
        property bool useCoffee: false
        property bool active: false
        property bool expandable: false
        property bool expandedList: false
        signal toggled()
        signal secondaryClicked()

        Layout.fillWidth: true
        Layout.preferredHeight: 56
        color: tile.active ? root.cAccentTile : root.cCard
        border.color: tile.active ? root.cAccent : (tileMa.containsMouse ? root.cDim : root.cLine)
        border.width: 1

        Behavior on color { ColorAnimation { duration: 130 } }
        Behavior on border.color { ColorAnimation { duration: 130 } }

        // Barra vertical de acento (identidad Taller)
        Rectangle {
            width: 3
            height: parent.height - 2
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            color: tile.active ? root.cAccent : "transparent"
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: tile.expandable ? 6 : 10
            spacing: 10

            // Badge de ícono bien legible
            Rectangle {
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                color: tile.active ? root.cAccentSoft : root.cInset
                border.color: tile.active ? Qt.rgba(root.cAccent.r, root.cAccent.g, root.cAccent.b, 0.55) : root.cLine
                border.width: 1

                Kirigami.Icon {
                    visible: !tile.useCoffee
                    anchors.centerIn: parent
                    width: 17; height: 17
                    source: tile.iconSource
                    isMask: true
                    color: tile.active ? root.cAccent : root.cSub
                }
                CoffeeIcon {
                    visible: tile.useCoffee
                    anchors.centerIn: parent
                    width: 16; height: 16
                    active: tile.active
                    color: tile.active ? root.cAccent : root.cSub
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    Layout.fillWidth: true
                    text: tile.title
                    color: root.cText
                    font.family: root.fontUI
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                Text {
                    Layout.fillWidth: true
                    text: tile.subtitle
                    color: tile.active ? root.cSub : root.cDim
                    font.family: root.fontUI
                    font.pixelSize: 11
                    elide: Text.ElideRight
                }
            }

            // Botón secundario (flecha / abrir lista)
            Rectangle {
                visible: tile.expandable
                Layout.preferredWidth: 24
                Layout.preferredHeight: 36
                color: secMa.containsMouse ? root.cInset : "transparent"
                border.color: secMa.containsMouse ? root.cLine : "transparent"
                border.width: 1
                Text {
                    anchors.centerIn: parent
                    text: tile.expandedList ? "▴" : "▾"
                    color: secMa.containsMouse ? root.cAccent : root.cSub
                    font.pixelSize: 12
                }
                MouseArea {
                    id: secMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: function (m) {
                        m.accepted = true
                        tile.secondaryClicked()
                    }
                }
            }
        }

        MouseArea {
            id: tileMa
            anchors.fill: parent
            anchors.rightMargin: tile.expandable ? 30 : 0
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tile.toggled()
        }
    }

    // ── Popup Centro de Control Modular (sin scroll, altura automática) ──────
    fullRepresentation: Item {
        readonly property int targetH: contentCol.implicitHeight + 36
        Layout.preferredWidth: 400
        Layout.minimumWidth: 388
        Layout.maximumWidth: 420
        Layout.preferredHeight: targetH
        Layout.minimumHeight: targetH
        Layout.maximumHeight: targetH

        FacetCard {
            anchors.fill: parent
            anchors.margins: 4
            fillColor: root.cBg
            strokeColor: root.cLine
            accent: root.cAccent
            accentSize: 18
            padding: 14

            ColumnLayout {
                id: contentCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                spacing: 10

                // ── 1. Cabecera + Acciones rápidas ───────────────────────────
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        text: "CONTROL"
                        color: root.cSub
                        font.family: root.fontMono
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        font.letterSpacing: 1.5
                    }
                    Text { text: "◆"; color: root.cAccent; font.pixelSize: 10 }
                    Text {
                        text: "TALLER"
                        color: root.cText
                        font.family: root.fontMono
                        font.pixelSize: 11
                        font.letterSpacing: 1.1
                    }

                    Item { Layout.fillWidth: true }

                    HeaderBtn {
                        iconSource: "spectacle"
                        tip: "Captura de pantalla (región)"
                        onTriggered: root.runShortcut("spectacle -r")
                    }
                    HeaderBtn {
                        glyphText: "◈"
                        tip: "Alternar carril Esmeralda / Ciruela"
                        onTriggered: root.runCmd("$HOME/.local/bin/taller-switch-accent toggle >/dev/null 2>&1 &")
                    }
                }

                // ── 2. Grilla 2×2 de Toggles ─────────────────────────────────
                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8

                    QuickTile {
                        title: root.netState.ethConnected ? "Ethernet" : "Wi-Fi"
                        subtitle: root.netLabel
                        iconSource: root.netIcon
                        active: root.netState.ethConnected || root.netState.wifiEnabled
                        expandable: true
                        onToggled: root.runHelper("toggle-wifi")
                        onSecondaryClicked: {
                            root.expanded = false
                            root.runCmd("kcmshell6 kcm_networkmanagement >/dev/null 2>&1 &")
                        }
                    }

                    QuickTile {
                        title: "Bluetooth"
                        subtitle: root.btSubtitle
                        iconSource: root.btPowered ? "network-bluetooth-activated" : "network-bluetooth"
                        active: root.btPowered
                        expandable: root.btAvailable
                        expandedList: root.showBtList
                        onToggled: {
                            if (root.btAdapter) root.btAdapter.powered = !root.btAdapter.powered
                        }
                        onSecondaryClicked: root.showBtList = !root.showBtList
                    }

                    QuickTile {
                        title: "No molestar"
                        subtitle: root.dndActive ? "Silenciadas" : "Activas"
                        iconSource: root.dndActive ? "notifications-disabled" : "notifications"
                        active: root.dndActive
                        onToggled: root.toggleDnd()
                    }

                    QuickTile {
                        title: "Caffeine"
                        subtitle: root.caffeineOn ? "Pantalla despierta" : "Normal"
                        useCoffee: true
                        active: root.caffeineOn
                        onToggled: root.toggleCaffeine()
                    }
                }

                // ── Lista desplegable de dispositivos Bluetooth ──────────────
                Rectangle {
                    visible: root.showBtList && root.btAvailable
                    Layout.fillWidth: true
                    Layout.preferredHeight: btListCol.implicitHeight + 16
                    color: root.cInset
                    border.color: root.cLine
                    border.width: 1

                    ColumnLayout {
                        id: btListCol
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 5

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "DISPOSITIVOS BLUETOOTH"
                                color: root.cSub
                                font.family: root.fontMono
                                font.pixelSize: 10
                                font.letterSpacing: 1.0
                            }
                            Item { Layout.fillWidth: true }
                            Text {
                                text: "Ajustes ↗"
                                color: root.cAccent
                                font.family: root.fontMono
                                font.pixelSize: 10
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.expanded = false
                                        root.runCmd("kcmshell6 kcm_bluetooth >/dev/null 2>&1 &")
                                    }
                                }
                            }
                        }

                        Repeater {
                            model: BluezQt.Manager.devices || []
                            Rectangle {
                                visible: modelData && modelData.paired
                                Layout.fillWidth: true
                                Layout.preferredHeight: visible ? 32 : 0
                                color: devMa.containsMouse ? root.cCard : "transparent"
                                border.color: (modelData && modelData.connected) ? root.cAccent : "transparent"
                                border.width: 1

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8
                                    spacing: 8
                                    Kirigami.Icon {
                                        Layout.preferredWidth: 15; Layout.preferredHeight: 15
                                        source: (modelData && modelData.icon) ? modelData.icon : "network-bluetooth"
                                        isMask: true
                                        color: (modelData && modelData.connected) ? root.cAccent : root.cSub
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData ? modelData.name : ""
                                        color: (modelData && modelData.connected) ? root.cText : root.cSub
                                        font.family: root.fontUI
                                        font.pixelSize: 12
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        visible: modelData && modelData.connected && modelData.battery && modelData.battery.percentage >= 0
                                        text: (modelData && modelData.battery) ? (modelData.battery.percentage + "%") : ""
                                        color: root.cAccent
                                        font.family: root.fontMono
                                        font.pixelSize: 11
                                        font.weight: Font.Bold
                                    }
                                    Text {
                                        text: (modelData && modelData.connected) ? "Conectado" : "Conectar"
                                        color: (modelData && modelData.connected) ? root.cSage : root.cDim
                                        font.family: root.fontMono
                                        font.pixelSize: 10
                                    }
                                }
                                MouseArea {
                                    id: devMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (!modelData) return
                                        if (modelData.connected) modelData.disconnectFromDevice()
                                        else modelData.connectToDevice()
                                    }
                                }
                            }
                        }

                        Text {
                            visible: (BluezQt.Manager.devices || []).length === 0
                            text: "No hay dispositivos emparejados."
                            color: root.cDim
                            font.family: root.fontUI
                            font.pixelSize: 11
                            Layout.leftMargin: 4
                        }
                    }
                }

                // ── 3. Bloque Audio (Volumen + Salidas + Micrófono) ──────────
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: audioCol.implicitHeight + 20
                    color: root.cCard
                    border.color: root.cLine
                    border.width: 1

                    ColumnLayout {
                        id: audioCol
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 9

                        // Fila volumen principal
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 9

                            Rectangle {
                                Layout.preferredWidth: 28; Layout.preferredHeight: 28
                                color: vmMa.containsMouse ? root.cAccentSoft : root.cInset
                                border.color: root.cLine; border.width: 1
                                Kirigami.Icon {
                                    anchors.centerIn: parent
                                    width: 16; height: 16
                                    source: root.volIcon
                                    isMask: true
                                    color: root.sinkMuted ? root.cDim : root.cText
                                }
                                MouseArea {
                                    id: vmMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: if (root.sink) root.sink.muted = !root.sink.muted
                                }
                            }

                            TallerSlider {
                                Layout.fillWidth: true
                                value: root.sinkPercent / 100.0
                                fillColor: root.cAccent
                                muted: root.sinkMuted
                                onMoved: function (v) { root.setSinkRatio(v) }
                            }

                            Text {
                                Layout.preferredWidth: 38
                                horizontalAlignment: Text.AlignRight
                                text: root.sinkPercent + "%"
                                color: root.sinkMuted ? root.cDim : root.cText
                                font.family: root.fontMono
                                font.pixelSize: 12
                                font.weight: Font.Bold
                            }

                            Rectangle {
                                Layout.preferredWidth: 26; Layout.preferredHeight: 26
                                color: root.showSinks ? root.cAccentSoft : (soMa.containsMouse ? root.cInset : "transparent")
                                border.color: root.showSinks ? root.cAccent : root.cLine
                                border.width: 1
                                Text {
                                    anchors.centerIn: parent
                                    text: root.showSinks ? "▴" : "▾"
                                    color: root.showSinks ? root.cAccent : root.cSub
                                    font.pixelSize: 12
                                }
                                MouseArea {
                                    id: soMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.showSinks = !root.showSinks
                                }
                            }
                        }

                        // Etiqueta de salida actual
                        RowLayout {
                            visible: root.sink !== null && !root.showSinks
                            Layout.fillWidth: true
                            spacing: 6
                            Text {
                                text: "SALIDA"
                                color: root.cDim
                                font.family: root.fontMono
                                font.pixelSize: 10
                            }
                            Text {
                                Layout.fillWidth: true
                                text: root.sink ? root.sink.description : ""
                                color: root.cSub
                                font.family: root.fontUI
                                font.pixelSize: 11
                                elide: Text.ElideRight
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.showSinks = true
                                }
                            }
                        }

                        // Selector desplegable de salidas
                        ColumnLayout {
                            visible: root.showSinks
                            Layout.fillWidth: true
                            spacing: 4

                            Text {
                                text: "SALIDA DE AUDIO"
                                color: root.cSub
                                font.family: root.fontMono
                                font.pixelSize: 10
                                font.letterSpacing: 1.0
                            }

                            Repeater {
                                model: sinkModel
                                Rectangle {
                                    readonly property var dev: model.PulseObject
                                    readonly property bool isDefault: dev && dev.default
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 30
                                    color: isDefault ? root.cAccentSoft : (skMa.containsMouse ? root.cInset : "transparent")
                                    border.color: isDefault ? root.cAccent : root.cLine
                                    border.width: 1

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 8
                                        spacing: 8
                                        Text {
                                            text: isDefault ? "◆" : "◇"
                                            color: isDefault ? root.cAccent : root.cDim
                                            font.pixelSize: 10
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            text: dev ? dev.description : ""
                                            color: isDefault ? root.cText : root.cSub
                                            font.family: root.fontUI
                                            font.pixelSize: 12
                                            font.weight: isDefault ? Font.DemiBold : Font.Normal
                                            elide: Text.ElideRight
                                        }
                                    }

                                    MouseArea {
                                        id: skMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (dev) {
                                                dev.default = true
                                                dev.switchStreams()
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // Separador + Micrófono
                        Rectangle {
                            visible: root.source !== null
                            Layout.fillWidth: true
                            height: 1
                            color: root.cLine
                        }

                        RowLayout {
                            visible: root.source !== null
                            Layout.fillWidth: true
                            spacing: 9

                            Rectangle {
                                Layout.preferredWidth: 28; Layout.preferredHeight: 28
                                color: (root.micMuted || root.micInUse) ? root.cDangerSoft : root.cInset
                                border.color: (root.micMuted || root.micInUse) ? root.cDanger : root.cLine
                                border.width: 1
                                Kirigami.Icon {
                                    anchors.centerIn: parent
                                    width: 15; height: 15
                                    source: root.micMuted ? "microphone-sensitivity-muted" : "audio-input-microphone"
                                    isMask: true
                                    color: (root.micMuted || root.micInUse) ? root.cDanger : root.cText
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: if (root.source) root.source.muted = !root.source.muted
                                }
                            }

                            TallerSlider {
                                Layout.fillWidth: true
                                value: root.micPercent / 100.0
                                fillColor: root.micInUse ? root.cDanger : root.cSage
                                muted: root.micMuted
                                onMoved: function (v) { root.setMicRatio(v) }
                            }

                            Text {
                                Layout.preferredWidth: 38
                                horizontalAlignment: Text.AlignRight
                                text: root.micMuted ? "MUTE" : (root.micPercent + "%")
                                color: root.micMuted ? root.cDanger : root.cSub
                                font.family: root.fontMono
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                            }
                        }
                    }
                }

                // ── 4. Bloque Pantalla (Brillo + Luz Nocturna) ───────────────
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 48
                    color: root.cCard
                    border.color: root.cLine
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 9

                        Kirigami.Icon {
                            visible: root.brightState.available
                            Layout.preferredWidth: 17; Layout.preferredHeight: 17
                            source: "brightness-high"
                            isMask: true
                            color: root.cText
                        }

                        TallerSlider {
                            visible: root.brightState.available
                            Layout.fillWidth: true
                            value: root.brightState.percent / 100.0
                            fillColor: root.cAccent
                            onMoved: function (v) {
                                var raw = Math.round(v * root.brightState.max)
                                root.brightState = {
                                    available: true,
                                    value: raw,
                                    max: root.brightState.max,
                                    percent: Math.round(v * 100)
                                }
                                root.runHelper("set-brightness " + raw)
                            }
                        }

                        Text {
                            visible: root.brightState.available
                            Layout.preferredWidth: 38
                            horizontalAlignment: Text.AlignRight
                            text: root.brightState.percent + "%"
                            color: root.cText
                            font.family: root.fontMono
                            font.pixelSize: 12
                            font.weight: Font.Bold
                        }

                        Text {
                            visible: !root.brightState.available
                            Layout.fillWidth: true
                            text: "Luz nocturna"
                            color: root.cText
                            font.family: root.fontUI
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }

                        // Chip Luz nocturna
                        Rectangle {
                            readonly property bool nightOn: !BrightCtrl.NightLightInhibitor.inhibited
                            Layout.preferredWidth: nightRow.implicitWidth + 14
                            Layout.preferredHeight: 28
                            color: nightOn ? root.cAccentSoft : root.cInset
                            border.color: nightOn ? root.cAccent : root.cLine
                            border.width: 1
                            RowLayout {
                                id: nightRow
                                anchors.centerIn: parent
                                spacing: 5
                                Kirigami.Icon {
                                    Layout.preferredWidth: 14; Layout.preferredHeight: 14
                                    source: "redshift-status-on"
                                    isMask: true
                                    color: parent.parent.nightOn ? root.cAccent : root.cDim
                                }
                                Text {
                                    text: "Noche"
                                    color: parent.parent.nightOn ? root.cText : root.cDim
                                    font.family: root.fontMono
                                    font.pixelSize: 10
                                    font.weight: Font.DemiBold
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: BrightCtrl.NightLightInhibitor.toggleInhibition()
                            }
                        }
                    }
                }

                // ── 5. VPN (condicional) ─────────────────────────────────────
                Rectangle {
                    visible: (root.netState.vpns || []).length > 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: vpnCol.implicitHeight + 16
                    color: root.cCard
                    border.color: root.netState.vpnActive ? root.cAccent : root.cLine
                    border.width: 1

                    ColumnLayout {
                        id: vpnCol
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 5
                        Text {
                            text: "VPN"
                            color: root.cSub
                            font.family: root.fontMono
                            font.pixelSize: 10
                            font.letterSpacing: 1.0
                        }
                        Repeater {
                            model: root.netState.vpns || []
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                Text {
                                    text: modelData.active ? "◆" : "◇"
                                    color: modelData.active ? root.cAccent : root.cDim
                                    font.pixelSize: 10
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.name
                                    color: modelData.active ? root.cText : root.cSub
                                    font.family: root.fontUI
                                    font.pixelSize: 12
                                    elide: Text.ElideRight
                                }
                                Rectangle {
                                    Layout.preferredWidth: 78; Layout.preferredHeight: 24
                                    color: modelData.active ? root.cAccentSoft : root.cInset
                                    border.color: modelData.active ? root.cAccent : root.cLine
                                    border.width: 1
                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.active ? "Activa" : "Conectar"
                                        color: modelData.active ? root.cText : root.cSub
                                        font.family: root.fontMono
                                        font.pixelSize: 10
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            var safe = String(modelData.name).replace(/'/g, "")
                                            root.runHelper("toggle-vpn '" + safe + "' " + (modelData.active ? "1" : "0"))
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ── 6. Atajos personalizados editables (estilo Flex Hub) ─────
                ColumnLayout {
                    visible: (root.shortcuts || []).length > 0
                    Layout.fillWidth: true
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: "ATAJOS"
                            color: root.cSub
                            font.family: root.fontMono
                            font.pixelSize: 10
                            font.weight: Font.Bold
                            font.letterSpacing: 1.2
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: "✎ Editar"
                            color: editScMa.containsMouse ? root.cAccent : root.cDim
                            font.family: root.fontMono
                            font.pixelSize: 10
                            MouseArea {
                                id: editScMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.expanded = false
                                    root.runCmd("xdg-open $HOME/.config/taller-control/shortcuts.json >/dev/null 2>&1 &")
                                }
                            }
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        columnSpacing: 8
                        rowSpacing: 8

                        Repeater {
                            model: root.shortcuts || []
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 36
                                color: scMa.containsMouse ? root.cAccentSoft : root.cCard
                                border.color: scMa.containsMouse ? root.cAccent : root.cLine
                                border.width: 1

                                Behavior on color { ColorAnimation { duration: 110 } }
                                Behavior on border.color { ColorAnimation { duration: 110 } }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    spacing: 8

                                    Kirigami.Icon {
                                        Layout.preferredWidth: 16; Layout.preferredHeight: 16
                                        source: modelData.icon || "system-run"
                                        isMask: true
                                        color: scMa.containsMouse ? root.cAccent : root.cText
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.label || ""
                                        color: root.cText
                                        font.family: root.fontUI
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    id: scMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.runShortcut(modelData.command)
                                }
                            }
                        }
                    }
                }

                // ── 7. Pie: Teclado + Ajustes + Bloquear + Apagado ───────────
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    // Teclado (si hay más de un layout)
                    RowLayout {
                        visible: (root.kbState.layouts || []).length > 1
                        spacing: 4

                        Repeater {
                            model: root.kbState.layouts || []
                            Rectangle {
                                readonly property bool active: index === root.kbState.index
                                Layout.preferredHeight: 34
                                Layout.preferredWidth: kLbl.implicitWidth + 14
                                color: active ? root.cAccentSoft : root.cInset
                                border.color: active ? root.cAccent : root.cLine
                                border.width: 1
                                Text {
                                    id: kLbl
                                    anchors.centerIn: parent
                                    text: modelData.short
                                    color: active ? root.cText : root.cSub
                                    font.family: root.fontMono
                                    font.pixelSize: 11
                                    font.weight: active ? Font.Bold : Font.Normal
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.runHelper("set-layout " + index)
                                }
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // Botón protagonista de Ajustes
                    Rectangle {
                        Layout.preferredWidth: 108
                        Layout.preferredHeight: 34
                        color: cfgFootMa.containsMouse
                            ? root.cAccent
                            : Qt.rgba(root.cAccent.r, root.cAccent.g, root.cAccent.b, 0.16)
                        border.color: cfgFootMa.containsMouse
                            ? root.cAccent
                            : Qt.rgba(root.cAccent.r, root.cAccent.g, root.cAccent.b, 0.70)
                        border.width: 1

                        Behavior on color { ColorAnimation { duration: 120 } }
                        Behavior on border.color { ColorAnimation { duration: 120 } }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 6
                            Kirigami.Icon {
                                Layout.preferredWidth: 16; Layout.preferredHeight: 16
                                source: "configure"
                                isMask: true
                                color: cfgFootMa.containsMouse ? root.cInset : root.cAccent
                            }
                            Text {
                                text: "AJUSTES"
                                color: cfgFootMa.containsMouse ? root.cInset : root.cText
                                font.family: root.fontMono
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                font.letterSpacing: 0.9
                            }
                        }

                        MouseArea {
                            id: cfgFootMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.expanded = false
                                root.runCmd("systemsettings >/dev/null 2>&1 &")
                            }
                        }
                    }

                    // Botón Bloquear pantalla
                    Rectangle {
                        Layout.preferredWidth: 34
                        Layout.preferredHeight: 34
                        color: lockFootMa.containsMouse ? root.cAccentSoft : root.cCard
                        border.color: lockFootMa.containsMouse ? root.cAccent : root.cLine
                        border.width: 1

                        Behavior on color { ColorAnimation { duration: 110 } }
                        Behavior on border.color { ColorAnimation { duration: 110 } }

                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 16; height: 16
                            source: "system-lock-screen"
                            isMask: true
                            color: lockFootMa.containsMouse ? root.cAccent : root.cText
                        }

                        QQC2.ToolTip.visible: lockFootMa.containsMouse
                        QQC2.ToolTip.delay: 450
                        QQC2.ToolTip.text: "Bloquear pantalla"

                        MouseArea {
                            id: lockFootMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.expanded = false
                                root.runCmd("loginctl lock-session")
                            }
                        }
                    }

                    // Botón grande de Apagado / Energía
                    Rectangle {
                        Layout.preferredWidth: 112
                        Layout.preferredHeight: 34
                        color: pwrFootMa.containsMouse ? root.cDanger : Qt.rgba(root.cDanger.r, root.cDanger.g, root.cDanger.b, 0.16)
                        border.color: root.cDanger
                        border.width: 1

                        Behavior on color { ColorAnimation { duration: 120 } }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 6
                            Kirigami.Icon {
                                Layout.preferredWidth: 16; Layout.preferredHeight: 16
                                source: "system-shutdown"
                                isMask: true
                                color: pwrFootMa.containsMouse ? root.cInset : root.cDanger
                            }
                            Text {
                                text: "APAGAR"
                                color: pwrFootMa.containsMouse ? root.cInset : root.cText
                                font.family: root.fontMono
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                font.letterSpacing: 0.9
                            }
                        }

                        MouseArea {
                            id: pwrFootMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.expanded = false
                                root.runCmd("qdbus6 org.kde.LogoutPrompt /LogoutPrompt promptAll")
                            }
                        }
                    }
                }
            }
        }
    }
}
