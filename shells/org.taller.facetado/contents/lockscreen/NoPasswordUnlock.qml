/*
    Taller Facetado — desbloqueo sin contraseña (cuando la sesión no la pide).

    Basado en NoPasswordUnlock.qml de Plasma (SPDX-FileCopyrightText: 2022 David Edmundson).
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import QtQuick.Controls as QQC2

import org.kde.kirigami as Kirigami

FocusScope {
    id: noPassword

    property var userListModel
    readonly property color accent: Kirigami.Theme.hoverColor

    focus: true

    QQC2.AbstractButton {
        id: loginButton
        anchors.centerIn: parent
        anchors.verticalCenterOffset: parent.height * 0.12
        implicitWidth: label.implicitWidth + 64
        implicitHeight: 48
        focus: true
        hoverEnabled: true
        Accessible.name: label.text

        background: Facet {
            cut: 12
            fillColor: loginButton.hovered || loginButton.visualFocus ? Qt.lighter(noPassword.accent, 1.12) : noPassword.accent
            strokeColor: loginButton.visualFocus ? Taller.text : "transparent"
        }
        contentItem: Text {
            id: label
            text: "◆  " + i18ndc("plasma_shell_org.kde.plasma.desktop", "@action:button no-password unlock", "Unlock").toUpperCase()
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: Taller.text
            font.family: Taller.fontMono
            font.pixelSize: 13
            font.weight: Font.DemiBold
            font.letterSpacing: 0.6
        }

        onClicked: Qt.quit()
        Keys.onEnterPressed: clicked()
        Keys.onReturnPressed: clicked()
    }

    Component.onCompleted: forceActiveFocus()
}
