import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    readonly property color cBg: "#EB131615"
    readonly property color cInset: "#B80F1211"
    readonly property color cLine: "#2C3330"
    readonly property color cText: "#F5EDDB"
    readonly property color cDim: "#8E968F"
    readonly property color cSage: "#6BA77C"
    readonly property color cAccent: Kirigami.Theme.hoverColor
    readonly property color cAccentSoft: Qt.rgba(cAccent.r, cAccent.g, cAccent.b, 0.20)
    readonly property string fontUI: Kirigami.Theme.defaultFont.family
    readonly property string fontMono: "JetBrainsMono Nerd Font"

    property var weather: null
    property bool loading: true
    property int reqId: 0
    readonly property string cityCfg: (Plasmoid.configuration.city || "").trim()
    readonly property int refreshMins: Math.max(10, Plasmoid.configuration.refreshMinutes || 20)
    readonly property string scriptPath: Qt.resolvedUrl("../code/clima.py").toString().replace(/^file:\/\//, "")

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: function (source, data) {
            disconnectSource(source)
            root.loading = false
            try {
                var parsed = JSON.parse(data["stdout"])
                if (!parsed.error) root.weather = parsed
            } catch (e) {}
        }
    }

    function refresh() {
        root.loading = true
        root.reqId++
        var safeCity = root.cityCfg.replace(/'/g, "")
        exec.connectSource("python3 '" + root.scriptPath + "' '" + safeCity + "' # " + root.reqId)
    }

    onCityCfgChanged: refresh()
    Component.onCompleted: refresh()

    Timer {
        interval: root.refreshMins * 60 * 1000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    toolTipMainText: weather
        ? (weather.city + " · " + weather.temp + "° " + weather.desc)
        : "Taller · Clima"
    toolTipSubText: {
        if (!weather) return "Actualizando pronóstico…"
        var line1 = "Sensación " + weather.feels + "° · Humedad " + weather.humidity + "% · Viento " + weather.wind + " km/h"
        var hrs = weather.hourly || []
        if (hrs.length >= 3) {
            var parts = []
            for (var i = 0; i < Math.min(4, hrs.length); i++) {
                parts.push(hrs[i].hour + " " + hrs[i].temp + "°")
            }
            return line1 + "\n" + parts.join("  ·  ")
        }
        return line1
    }

    // ── Representación compacta en la Isla Central ───────────────────────────
    compactRepresentation: Item {
        Layout.preferredWidth: cRow.implicitWidth + 10
        Layout.minimumWidth: cRow.implicitWidth + 10
        Layout.fillHeight: true

        Rectangle {
            anchors.fill: parent
            anchors.topMargin: 3
            anchors.bottomMargin: 3
            color: cMa.containsMouse ? root.cAccentSoft : "transparent"
            radius: 2
        }

        RowLayout {
            id: cRow
            anchors.centerIn: parent
            spacing: 5

            Kirigami.Icon {
                Layout.preferredWidth: 15
                Layout.preferredHeight: 15
                source: root.weather ? root.weather.icon : "weather-clouds"
                isMask: true
                color: cMa.containsMouse ? root.cAccent : root.cText
            }
            Text {
                text: root.weather ? (root.weather.temp + "°") : "–°"
                color: root.cText
                font.family: root.fontUI
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
            Text {
                text: "◆"
                color: root.cAccent
                font.pixelSize: 8
                Layout.leftMargin: 3
            }
        }

        MouseArea {
            id: cMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.expanded = !root.expanded
        }
    }

    // ── Popup pronóstico extendido estilo Taller ─────────────────────────────
    fullRepresentation: Item {
        Layout.preferredWidth: 356
        Layout.minimumWidth: 336
        Layout.preferredHeight: root.weather ? 392 : 140
        Layout.minimumHeight: root.weather ? 392 : 140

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
                spacing: 11

                // Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 7
                    Text {
                        text: "CLIMA"
                        color: root.cDim
                        font.family: root.fontMono
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        font.letterSpacing: 1.4
                    }
                    Text { text: "◆"; color: root.cAccent; font.pixelSize: 9 }
                    Text {
                        Layout.fillWidth: true
                        text: root.weather ? root.weather.city.toUpperCase() : "CARGANDO"
                        color: root.cText
                        font.family: root.fontMono
                        font.pixelSize: 10
                        elide: Text.ElideRight
                    }
                    Text {
                        visible: root.weather !== null
                        text: root.weather ? root.weather.updated : ""
                        color: root.cDim
                        font.family: root.fontMono
                        font.pixelSize: 10
                    }
                    Rectangle {
                        Layout.preferredWidth: 22
                        Layout.preferredHeight: 22
                        color: refMa.containsMouse ? root.cInset : "transparent"
                        border.color: refMa.containsMouse ? root.cLine : "transparent"
                        border.width: 1
                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 13; height: 13
                            source: "view-refresh"
                            isMask: true
                            color: refMa.containsMouse ? root.cAccent : root.cDim
                        }
                        MouseArea {
                            id: refMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.refresh()
                        }
                    }
                }

                Text {
                    visible: !root.weather
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    text: root.loading ? "Consultando Open-Meteo…" : "No se pudo obtener el clima. Hacé click en actualizar."
                    color: root.cDim
                    font.family: root.fontUI
                    font.pixelSize: 12
                    verticalAlignment: Text.AlignVCenter
                }

                // Hero temperatura actual
                RowLayout {
                    visible: root.weather !== null
                    Layout.fillWidth: true
                    spacing: 12

                    Kirigami.Icon {
                        Layout.preferredWidth: 44
                        Layout.preferredHeight: 44
                        source: root.weather ? root.weather.icon : "weather-clear"
                        isMask: true
                        color: root.cAccent
                    }

                    ColumnLayout {
                        spacing: 1
                        Text {
                            text: root.weather ? (root.weather.temp + "°") : ""
                            color: root.cText
                            font.family: root.fontUI
                            font.pixelSize: 32
                            font.weight: Font.Bold
                            lineHeight: 0.95
                        }
                        Text {
                            text: root.weather ? root.weather.desc : ""
                            color: root.cDim
                            font.family: root.fontUI
                            font.pixelSize: 12
                        }
                    }

                    Item { Layout.fillWidth: true }

                    ColumnLayout {
                        spacing: 3
                        Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                        Text {
                            Layout.alignment: Qt.AlignRight
                            text: root.weather ? ("ST " + root.weather.feels + "°") : ""
                            color: root.cText
                            font.family: root.fontMono
                            font.pixelSize: 11
                        }
                        Text {
                            Layout.alignment: Qt.AlignRight
                            text: root.weather ? ("HUM " + root.weather.humidity + "%") : ""
                            color: root.cDim
                            font.family: root.fontMono
                            font.pixelSize: 10
                        }
                        Text {
                            Layout.alignment: Qt.AlignRight
                            text: root.weather ? ("VTO " + root.weather.wind + " km/h") : ""
                            color: root.cDim
                            font.family: root.fontMono
                            font.pixelSize: 10
                        }
                    }
                }

                // Próximas horas
                ColumnLayout {
                    visible: root.weather !== null && (root.weather.hourly || []).length > 0
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        text: "PRÓXIMAS HORAS"
                        color: root.cDim
                        font.family: root.fontMono
                        font.pixelSize: 10
                        font.letterSpacing: 1.1
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 5
                        Repeater {
                            model: root.weather ? (root.weather.hourly || []) : []
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 68
                                color: root.cInset
                                border.color: root.cLine
                                border.width: 1

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 5
                                    spacing: 3
                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: modelData.hour
                                        color: root.cDim
                                        font.family: root.fontMono
                                        font.pixelSize: 10
                                    }
                                    Kirigami.Icon {
                                        Layout.alignment: Qt.AlignHCenter
                                        Layout.preferredWidth: 16
                                        Layout.preferredHeight: 16
                                        source: modelData.icon
                                        isMask: true
                                        color: root.cText
                                    }
                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: modelData.temp + "°"
                                        color: root.cText
                                        font.family: root.fontUI
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                    }
                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: modelData.rain >= 15 ? (modelData.rain + "%") : ""
                                        color: root.cAccent
                                        font.family: root.fontMono
                                        font.pixelSize: 9
                                    }
                                }
                            }
                        }
                    }
                }

                // Próximos 5 días
                ColumnLayout {
                    visible: root.weather !== null && (root.weather.daily || []).length > 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 5

                    Text {
                        text: "PRÓXIMOS 5 DÍAS"
                        color: root.cDim
                        font.family: root.fontMono
                        font.pixelSize: 10
                        font.letterSpacing: 1.1
                    }

                    Repeater {
                        model: root.weather ? (root.weather.daily || []) : []
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            readonly property real span: Math.max(1, (root.weather.weekMax - root.weather.weekMin))
                            readonly property real leftFrac: (modelData.min - root.weather.weekMin) / span
                            readonly property real widthFrac: Math.max(0.12, (modelData.max - modelData.min) / span)

                            Text {
                                Layout.preferredWidth: 34
                                text: modelData.day
                                color: index === 0 ? root.cText : root.cDim
                                font.family: root.fontUI
                                font.pixelSize: 12
                                font.weight: index === 0 ? Font.DemiBold : Font.Normal
                            }
                            Kirigami.Icon {
                                Layout.preferredWidth: 15
                                Layout.preferredHeight: 15
                                source: modelData.icon
                                isMask: true
                                color: root.cText
                            }
                            Text {
                                Layout.preferredWidth: 28
                                text: modelData.rain >= 15 ? (modelData.rain + "%") : ""
                                color: root.cAccent
                                font.family: root.fontMono
                                font.pixelSize: 10
                                horizontalAlignment: Text.AlignRight
                            }
                            Text {
                                Layout.preferredWidth: 26
                                text: modelData.min + "°"
                                color: root.cDim
                                font.family: root.fontMono
                                font.pixelSize: 11
                                horizontalAlignment: Text.AlignRight
                            }
                            Item {
                                Layout.fillWidth: true
                                height: 4
                                Rectangle {
                                    anchors.fill: parent
                                    color: root.cLine
                                }
                                Rectangle {
                                    x: parent.width * leftFrac
                                    width: Math.min(parent.width - x, parent.width * widthFrac)
                                    height: parent.height
                                    gradient: Gradient {
                                        orientation: Gradient.Horizontal
                                        GradientStop { position: 0.0; color: root.cSage }
                                        GradientStop { position: 1.0; color: root.cAccent }
                                    }
                                }
                            }
                            Text {
                                Layout.preferredWidth: 26
                                text: modelData.max + "°"
                                color: root.cText
                                font.family: root.fontMono
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                                horizontalAlignment: Text.AlignRight
                            }
                        }
                    }
                }
            }
        }
    }
}
