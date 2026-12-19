/*
    Taller Facetado — reloj de la pantalla de bloqueo.
    Kicker en mono con rombo, hora fina en Archivo y fecha bajo un filete de
    1 px con rombo central, igual que el widget Taller · Reloj.

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import QtQuick.Layouts

import org.kde.plasma.clock as PlasmaClock
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: clock

    // WallpaperFader espera una sombra que pueda apagar al mostrar el login.
    property Item shadow: Item {}
    property real timeSize: 128

    readonly property color accent: Kirigami.Theme.hoverColor

    spacing: 0

    PlasmaClock.Clock {
        id: timeSource
        trackSeconds: false
    }

    Text {
        Layout.alignment: Qt.AlignHCenter
        text: "◆  SESIÓN BLOQUEADA"
        textFormat: Text.PlainText
        color: Taller.sub
        font.family: Taller.fontMono
        font.pixelSize: Math.round(clock.timeSize * 0.1)
        font.weight: Font.DemiBold
        font.letterSpacing: Math.round(clock.timeSize * 0.035)

        // pinta solo el rombo con el acento del carril
        Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "◆"
            color: clock.accent
            font: parent.font
        }
    }

    Text {
        id: timeLabel
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: -Math.round(clock.timeSize * 0.06)
        text: Qt.formatTime(timeSource.dateTime, "HH:mm")
        textFormat: Text.PlainText
        color: Taller.text
        font.family: Taller.fontUI
        font.pixelSize: clock.timeSize
        font.weight: Font.ExtraLight
        font.letterSpacing: -Math.round(clock.timeSize * 0.02)
        font.features: ({ "tnum": 1 })
        renderType: Text.QtRendering
    }

    // filete ─── ◆ ───
    Item {
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: Math.round(clock.timeSize * 0.02)
        implicitWidth: timeLabel.implicitWidth * 0.9
        implicitHeight: 10

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: rhomb.left
            anchors.rightMargin: 10
            height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 1; color: Taller.sub }
            }
        }
        Rectangle {
            id: rhomb
            anchors.centerIn: parent
            width: 7; height: 7
            rotation: 45
            color: clock.accent
            antialiasing: true
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: rhomb.right
            anchors.right: parent.right
            anchors.leftMargin: 10
            height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Taller.sub }
                GradientStop { position: 1; color: "transparent" }
            }
        }
    }

    Text {
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: Math.round(clock.timeSize * 0.09)
        text: Qt.locale().toString(timeSource.dateTime, "dddd d MMMM").toUpperCase()
        textFormat: Text.PlainText
        color: Taller.text
        opacity: 0.85
        font.family: Taller.fontMono
        font.pixelSize: Math.round(clock.timeSize * 0.115)
        font.letterSpacing: Math.round(clock.timeSize * 0.03)
    }
}
