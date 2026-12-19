/*
    Taller Facetado — botón de acción de la pantalla de bloqueo
    (Suspender, Hibernar, Cambiar usuario): placa biselada fantasma con ícono
    y rótulo en mono que se enciende con el acento al pasar el mouse.

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import QtQuick.Controls as QQC2

import org.kde.kirigami as Kirigami

QQC2.AbstractButton {
    id: action

    readonly property color accent: Kirigami.Theme.hoverColor
    readonly property bool lit: hovered || visualFocus || down

    implicitHeight: 34
    implicitWidth: row.implicitWidth + 28
    focusPolicy: Qt.TabFocus
    hoverEnabled: true
    Accessible.name: label.text

    Keys.onEnterPressed: clicked()
    Keys.onReturnPressed: clicked()

    background: Facet {
        cut: 8
        fillColor: action.lit ? Qt.rgba(action.accent.r, action.accent.g, action.accent.b, 0.18) : "#33131615"
        strokeColor: action.lit ? action.accent : Taller.line
    }

    contentItem: Item {
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 8

            Kirigami.Icon {
                anchors.verticalCenter: parent.verticalCenter
                width: 16; height: 16
                source: action.icon.name
                color: action.lit ? action.accent : Taller.sub
                isMask: true
            }
            Text {
                id: label
                anchors.verticalCenter: parent.verticalCenter
                // los textos de Plasma traen el mnemónico "&" (p. ej. "Sus&pender")
                text: action.text.replace("&", "").toUpperCase()
                textFormat: Text.PlainText
                color: action.lit ? Taller.text : Taller.sub
                font.family: Taller.fontMono
                font.pixelSize: 11
                font.letterSpacing: 1.5
            }
        }
    }
}
