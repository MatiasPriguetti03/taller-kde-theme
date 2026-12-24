import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.ksysguard.sensors as Sensors

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    readonly property color cBg: "#E61A201D"
    readonly property color cInset: "#B30E1211"
    readonly property color cLine: "#39443E"
    readonly property color cText: "#F5EDDB"
    readonly property color cDim: "#A3ADA6"
    readonly property color cAccent: Kirigami.Theme.hoverColor
    readonly property color cHot: "#F08A78"   // cerca del límite
    readonly property string fontFamily: Kirigami.Theme.defaultFont.family

    // ── Sensores ────────────────────────────────────────────────
    Sensors.Sensor { id: cpuUse;   sensorId: "cpu/all/usage";              updateRateLimit: 1000 }
    Sensors.Sensor { id: cpuTemp;  sensorId: "cpu/all/averageTemperature"; updateRateLimit: 2000 }
    Sensors.Sensor { id: cpuFreq;  sensorId: "cpu/all/averageFrequency";   updateRateLimit: 2000 }
    Sensors.Sensor { id: gpuUse;   sensorId: "gpu/gpu0/usage";             updateRateLimit: 1000 }
    Sensors.Sensor { id: gpuTemp;  sensorId: "gpu/gpu0/temperature";       updateRateLimit: 2000 }
    Sensors.Sensor { id: gpuHot;   sensorId: "gpu/gpu0/temp2";             updateRateLimit: 2000 }
    Sensors.Sensor { id: gpuPower; sensorId: "gpu/gpu0/power1";            updateRateLimit: 2000 }
    Sensors.Sensor { id: gpuFan;   sensorId: "gpu/gpu0/fan1";              updateRateLimit: 2000 }
    Sensors.Sensor { id: vramUsed; sensorId: "gpu/gpu0/usedVram";          updateRateLimit: 2000 }
    Sensors.Sensor { id: vramTot;  sensorId: "gpu/gpu0/totalVram" }
    Sensors.Sensor { id: ramUsed;  sensorId: "memory/physical/used";       updateRateLimit: 2000 }
    Sensors.Sensor { id: ramTot;   sensorId: "memory/physical/total" }
    Sensors.Sensor { id: gpuName;  sensorId: "gpu/gpu0/name" }

    function num(s) { var v = Number(s.value); return isNaN(v) ? 0 : v }
    function gb(b) { return Number(b / 1073741824).toLocaleString(Qt.locale(), "f", 1) }
    function hot(t, limit) { return t >= limit ? cPlum : cText }

    readonly property string gpuLabel: {
        var n = String(gpuName.value || "")
        var m = n.match(/\((RX\s*\d+\s*\w*)/i)
        return m ? m[1].replace(/\s+(Challenger|Gaming|Pulse|Nitro).*/i, "") : "GPU"
    }

    // Historial de uso (últimos 90 s)
    property var cpuHist: []
    property var gpuHist: []
    property int histRev: 0
    Timer {
        interval: 1000; running: true; repeat: true
        onTriggered: {
            var t = Date.now()
            var c = root.cpuHist.concat([{ t: t, v: root.num(cpuUse) }]).slice(-90)
            var g = root.gpuHist.concat([{ t: t, v: root.num(gpuUse) }]).slice(-90)
            root.cpuHist = c; root.gpuHist = g; root.histRev++
        }
    }

    component Gauge: ColumnLayout {
        id: gauge
        property string title
        property string subtitle
        property real usage
        property real temp
        property real hotAt: 85
        property var hist: []
        spacing: 6
        Layout.fillWidth: true

        Item {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 118
            Layout.preferredHeight: 118
            HexGauge {
                anchors.fill: parent
                value: gauge.usage
                trackColor: root.cLine
                fillColor: gauge.usage >= 85 ? root.cHot : root.cAccent
            }
            ColumnLayout {
                anchors.centerIn: parent
                spacing: -2
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: Math.round(gauge.usage) + "%"
                    color: root.cText
                    font.family: root.fontFamily
                    font.pixelSize: 26
                    font.weight: Font.Light
                    font.features: ({ "tnum": 1 })
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: gauge.temp > 0 ? Math.round(gauge.temp) + " °C" : "— °C"
                    color: gauge.temp >= gauge.hotAt ? root.cHot : root.cDim
                    font.family: root.fontFamily
                    font.pixelSize: 12
                    font.features: ({ "tnum": 1 })
                }
            }
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: gauge.title
            color: root.cText
            font.family: root.fontFamily
            font.pixelSize: 13
            font.weight: Font.DemiBold
            font.letterSpacing: 0.6
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: gauge.subtitle
            color: root.cDim
            font.family: root.fontFamily
            font.pixelSize: 11
            font.letterSpacing: 0.3
        }
        LineChart {
            Layout.fillWidth: true
            Layout.preferredHeight: 26
            points: gauge.hist
            rev: root.histRev
            lineWidth: 1.1
            showDot: false
            fixedRange: [0, 100]
            lineColor: gauge.usage >= 85 ? root.cHot : root.cAccent
        }
    }

    component Bar: ColumnLayout {
        id: bar
        property string label
        property string valueText
        property real fraction: 0
        spacing: 4
        Layout.fillWidth: true
        RowLayout {
            Layout.fillWidth: true
            Text { text: bar.label; color: root.cDim; font.family: root.fontFamily; font.pixelSize: 12; font.letterSpacing: 0.4 }
            Item { Layout.fillWidth: true }
            Text { text: bar.valueText; color: root.cText; font.family: root.fontFamily; font.pixelSize: 12; font.features: ({ "tnum": 1 }) }
        }
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 4
            Rectangle { anchors.fill: parent; color: root.cLine }
            Rectangle {
                height: parent.height
                width: parent.width * Math.max(0, Math.min(1, bar.fraction))
                color: bar.fraction >= 0.9 ? root.cHot : root.cAccent
                Behavior on width { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
            }
        }
    }

    component Stat: ColumnLayout {
        id: stat
        property string label
        property string valueText
        property color valueColor: root.cText
        spacing: 1
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Text { text: stat.label; color: root.cDim; font.family: root.fontFamily; font.pixelSize: 11; font.letterSpacing: 0.4 }
        Text { text: stat.valueText; color: stat.valueColor; font.family: root.fontFamily; font.pixelSize: 13; font.features: ({ "tnum": 1 }) }
    }

    fullRepresentation: FacetCard {
        Layout.preferredWidth: Kirigami.Units.gridUnit * 22
        Layout.preferredHeight: Kirigami.Units.gridUnit * 21
        Layout.minimumWidth: Kirigami.Units.gridUnit * 18
        Layout.minimumHeight: Kirigami.Units.gridUnit * 20
        cut: 20
        padding: 18
        fillColor: root.cBg
        strokeColor: root.cLine
        accent: Math.max(root.num(cpuTemp), root.num(gpuHot) - 10) >= 85 ? root.cHot : root.cAccent
        accentSize: 30

        ColumnLayout {
            anchors.fill: parent
            spacing: 14

            RowLayout {
                Layout.fillWidth: true
                Layout.rightMargin: 18
                Text {
                    text: "EQUIPO"
                    color: root.cDim
                    font.family: root.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.6
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: "i5-11400F  ·  " + root.gpuLabel
                    color: root.cDim
                    font.family: root.fontFamily
                    font.pixelSize: 12
                    font.letterSpacing: 0.3
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 18
                Gauge {
                    title: "CPU"
                    subtitle: Number(root.num(cpuFreq) / 1000).toLocaleString(Qt.locale(), "f", 1) + " GHz"
                    usage: root.num(cpuUse)
                    temp: root.num(cpuTemp)
                    hotAt: 85
                    hist: root.cpuHist
                }
                Gauge {
                    title: "GPU"
                    subtitle: Math.round(root.num(gpuPower)) + " W"
                    usage: root.num(gpuUse)
                    temp: root.num(gpuTemp)
                    hotAt: 85
                    hist: root.gpuHist
                }
            }

            FacetCard {
                Layout.fillWidth: true
                Layout.preferredHeight: inner.implicitHeight + 24
                cut: 10
                padding: 12
                fillColor: root.cInset
                strokeColor: root.cLine

                ColumnLayout {
                    id: inner
                    anchors.left: parent.left
                    anchors.right: parent.right
                    spacing: 12
                    Bar {
                        label: "RAM"
                        valueText: root.gb(root.num(ramUsed)) + " / " + root.gb(root.num(ramTot)) + " GB"
                        fraction: root.num(ramTot) ? root.num(ramUsed) / root.num(ramTot) : 0
                    }
                    Bar {
                        label: "VRAM"
                        valueText: root.gb(root.num(vramUsed)) + " / " + root.gb(root.num(vramTot)) + " GB"
                        fraction: root.num(vramTot) ? root.num(vramUsed) / root.num(vramTot) : 0
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Stat {
                            label: "UNIÓN GPU"
                            valueText: root.num(gpuHot) ? Math.round(root.num(gpuHot)) + " °C" : "—"
                            valueColor: root.hot(root.num(gpuHot), 95)
                        }
                        Stat {
                            label: "VENTILADOR"
                            valueText: root.num(gpuFan) > 0 ? Math.round(root.num(gpuFan)) + " rpm" : "detenido"
                        }
                        Stat {
                            label: "CONSUMO GPU"
                            valueText: Math.round(root.num(gpuPower)) + " W"
                        }
                    }
                }
            }
            Item { Layout.fillHeight: true }
        }
    }
}
