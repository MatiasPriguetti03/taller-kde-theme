/*
    Taller Facetado — bloque de desbloqueo.
    Mantiene la API del MainBlock de Plasma (passwordResult, mainPasswordBox,
    notificationMessage, actionItems…) para que LockScreenUi y la
    autenticación funcionen igual; cambia solo el dibujo: una placa biselada
    con faceta de acento, avatar recortado a 45°, campo de contraseña
    biselado y botón de acento.

    Basado en MainBlock.qml de Plasma (SPDX-FileCopyrightText: 2016 David Edmundson).
    SPDX-License-Identifier: LGPL-2.0-or-later
*/

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import Qt5Compat.GraphicalEffects

import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import org.kde.kscreenlocker as ScreenLocker

import org.kde.breeze.components

FocusScope {
    id: sessionManager

    property alias passwordInputVisible: passwordLayout.visible
    readonly property alias mainPasswordBox: passwordBox
    property bool lockScreenUiVisible: false
    property alias showPassword: passwordBox.showPassword

    property alias notificationMessage: notificationsLabel.text
    property alias actionItems: actionItemsLayout.children
    property alias actionItemsVisible: actionItemsLayout.visible
    property var userListModel
    property bool showUserList: true
    property Item authenticationTypeItem: null
    default property alias _children: extraLayout.children

    // Dónde arranca la placa (coordenadas propias): LockScreenUi ubica el reloj arriba.
    readonly property alias cardY: card.y
    readonly property alias cardHeight: card.height

    readonly property color accent: Kirigami.Theme.hoverColor
    readonly property var user: userListModel && userListModel.count > 0 ? userListModel.get(0) : null
    readonly property string displayName: user ? (user.realName || user.name) : ""

    //the y position that should be ensured visible when the on screen keyboard is visible
    property int visibleBoundary: mapFromItem(loginButton, 0, 0).y
    onHeightChanged: visibleBoundary = mapFromItem(loginButton, 0, 0).y + loginButton.height + Kirigami.Units.smallSpacing

    signal passwordResult(string password)
    signal userSelected()

    function playHighlightAnimation() {
        bounceAnimation.start();
    }

    function startLogin() {
        const password = passwordBox.text

        // Ver QTBUG-55460: sacar el foco del TextField antes de cerrar.
        loginButton.forceActiveFocus();
        passwordBox.showPassword = false;
        passwordResult(password);
    }

    Facet {
        id: card

        width: Math.min(Kirigami.Units.gridUnit * 23, sessionManager.width - Kirigami.Units.gridUnit * 2)
        height: column.implicitHeight + 2 * padding
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(Math.max(sessionManager.height * 0.40,
                               (sessionManager.height - height) / 2 + sessionManager.height * 0.08))

        readonly property real padding: 28

        cut: 18
        fillColor: Taller.card
        strokeColor: Taller.line
        accent: sessionManager.accent
        accentSize: 26

        ColumnLayout {
            id: column
            anchors.fill: parent
            anchors.margins: card.padding
            spacing: 0

            // ── Usuario ───────────────────────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                spacing: 16

                Item {
                    id: avatar
                    Layout.preferredWidth: 60
                    Layout.preferredHeight: 60

                    Facet {
                        id: avatarMask
                        anchors.fill: parent
                        cut: 14
                        fillColor: "black"
                        visible: false
                    }
                    Image {
                        id: avatarImage
                        anchors.fill: parent
                        anchors.margins: 1
                        source: sessionManager.user ? sessionManager.user.icon : ""
                        sourceSize.width: 120
                        sourceSize.height: 120
                        fillMode: Image.PreserveAspectCrop
                        smooth: true
                        visible: false
                    }
                    OpacityMask {
                        anchors.fill: parent
                        source: avatarImage
                        maskSource: avatarMask
                        visible: avatarImage.status === Image.Ready
                    }
                    Facet {
                        anchors.fill: parent
                        cut: 14
                        fillColor: avatarImage.status === Image.Ready ? "transparent"
                                 : Qt.rgba(sessionManager.accent.r, sessionManager.accent.g, sessionManager.accent.b, 0.16)
                        strokeColor: sessionManager.accent
                        strokeWidth: 1.5
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: avatarImage.status !== Image.Ready
                        text: sessionManager.displayName.length ? sessionManager.displayName.charAt(0).toUpperCase() : "◆"
                        color: Taller.text
                        font.family: Taller.fontMono
                        font.pixelSize: 26
                        font.weight: Font.DemiBold
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3

                    Text {
                        Layout.fillWidth: true
                        text: sessionManager.displayName
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: Taller.text
                        font.family: Taller.fontUI
                        font.pixelSize: 20
                        font.weight: Font.DemiBold
                    }
                    Text {
                        Layout.fillWidth: true
                        text: "◆ " + (passwordLayout.visible ? "INGRESÁ TU CONTRASEÑA" : "ELEGÍ CÓMO DESBLOQUEAR")
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: Taller.dim
                        font.family: Taller.fontMono
                        font.pixelSize: 12
                        font.letterSpacing: 0.6
                    }
                }
            }

            // filete
            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: 20
                Layout.bottomMargin: 20
                implicitHeight: 1
                color: Taller.line
            }

            // ── Métodos de autenticación (huella, smartcard…) ────────
            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: visible ? 12 : 0
                spacing: 0
                visible: sessionManager.authenticationTypeItem !== null && sessionManager.authenticationTypeItem.visible
                children: [sessionManager.authenticationTypeItem]
            }

            // ── Contraseña ───────────────────────────────────────────
            RowLayout {
                id: passwordLayout
                Layout.fillWidth: true
                spacing: 8

                PlasmaExtras.PasswordField {
                    id: passwordBox
                    Layout.fillWidth: true
                    Layout.preferredHeight: 44
                    text: PasswordSync.password

                    font.family: Taller.fontUI
                    font.pixelSize: 15
                    color: Taller.text
                    placeholderText: i18ndc("plasma_shell_org.kde.plasma.desktop", "@info:placeholder in text field", "Password")
                    placeholderTextColor: Taller.dim
                    selectionColor: sessionManager.accent
                    leftPadding: 16
                    focus: true

                    background: Facet {
                        cut: 10
                        fillColor: Taller.inset
                        strokeColor: passwordBox.activeFocus ? sessionManager.accent : Taller.line
                        strokeWidth: passwordBox.activeFocus ? 1.5 : 1
                    }

                    // Necesario para despertar del protector de pantalla sin parpadeos de más.
                    cursorVisible: visible

                    onAccepted: {
                        if (sessionManager.lockScreenUiVisible) {
                            sessionManager.startLogin();
                        }
                    }

                    Connections {
                        target: root
                        function onClearPassword() {
                            passwordBox.forceActiveFocus()
                            passwordBox.text = "";
                            passwordBox.text = Qt.binding(() => PasswordSync.password);
                        }
                        function onNotificationRepeated() {
                            sessionManager.playHighlightAnimation();
                        }
                    }
                }
                Binding {
                    target: PasswordSync
                    property: "password"
                    value: passwordBox.text
                }

                QQC2.AbstractButton {
                    id: loginButton
                    Accessible.name: i18ndc("plasma_shell_org.kde.plasma.desktop", "@action:button accessible only", "Unlock")
                    Layout.preferredHeight: 44
                    Layout.preferredWidth: 44
                    hoverEnabled: true

                    background: Facet {
                        cut: 10
                        fillColor: loginButton.down ? Kirigami.Theme.focusColor
                                 : (loginButton.hovered || loginButton.visualFocus) ? Qt.lighter(sessionManager.accent, 1.12)
                                 : sessionManager.accent
                        strokeColor: loginButton.visualFocus ? Taller.text : "transparent"
                    }
                    contentItem: Item {
                        Kirigami.Icon {
                            anchors.centerIn: parent
                            width: 18; height: 18
                            source: LayoutMirroring.enabled ? "go-previous" : "go-next"
                            color: Taller.text
                            isMask: true
                        }
                    }

                    onClicked: sessionManager.startLogin()
                    Keys.onEnterPressed: clicked()
                    Keys.onReturnPressed: clicked()
                }
            }

            // ── Avisos (Bloq Mayús, error, huella…) ──────────────────
            Text {
                id: notificationsLabel
                Layout.fillWidth: true
                Layout.topMargin: text.length ? 12 : 0
                visible: text.length > 0
                textFormat: Text.PlainText
                wrapMode: Text.WordWrap
                color: Taller.mustard
                font.family: Taller.fontMono
                font.pixelSize: 12
                font.letterSpacing: 0.1

                SequentialAnimation {
                    id: bounceAnimation
                    PropertyAnimation {
                        target: notificationsLabel; property: "scale"
                        from: 1.0; to: 1.06
                        duration: Kirigami.Units.longDuration; easing.type: Easing.OutQuad
                    }
                    PropertyAnimation {
                        target: notificationsLabel; property: "scale"
                        from: 1.06; to: 1.0
                        duration: Kirigami.Units.longDuration; easing.type: Easing.InQuad
                    }
                }
            }

            FailableLabel {
                kind: ScreenLocker.Authenticator.Fingerprint
                label: i18ndc("plasma_shell_org.kde.plasma.desktop", "@info:usagetip", "(or scan your fingerprint on the reader)")
            }
            FailableLabel {
                kind: ScreenLocker.Authenticator.Smartcard
                label: i18ndc("plasma_shell_org.kde.plasma.desktop", "@info:usagetip", "(or scan your smartcard)")
            }

            // ── Extras (controles multimedia) ────────────────────────
            ColumnLayout {
                id: extraLayout
                Layout.fillWidth: true
                Layout.topMargin: visibleChildren.length ? 8 : 0
            }

            // ── Acciones ─────────────────────────────────────────────
            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: 20
                implicitHeight: 1
                color: Taller.line
                visible: actionItemsLayout.visibleChildren.length > 0
            }
            Flow {
                id: actionItemsLayout
                Layout.fillWidth: true
                Layout.topMargin: visibleChildren.length ? 16 : 0
                spacing: 8
            }
        }
    }

    component FailableLabel : Text {
        id: _failableLabel
        required property int kind
        required property string label

        Layout.fillWidth: true
        Layout.topMargin: visible ? 10 : 0
        visible: authenticator.authenticatorTypes & kind
        text: label
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        color: Taller.sub
        font.family: Taller.fontMono
        font.pixelSize: 12

        RejectPasswordAnimation {
            id: _rejectAnimation
            target: _failableLabel
            onFinished: _timer.restart()
        }

        Connections {
            target: authenticator
            function onNoninteractiveError(kind, authenticator) {
                if (kind & _failableLabel.kind) {
                    _failableLabel.text = Qt.binding(() => authenticator.errorMessage)
                    _rejectAnimation.start()
                }
            }
        }
        Timer {
            id: _timer
            interval: Kirigami.Units.humanMoment
            onTriggered: {
                _failableLabel.text = Qt.binding(() => _failableLabel.label)
            }
        }
    }
}
