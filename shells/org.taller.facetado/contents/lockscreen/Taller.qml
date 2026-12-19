/*
    Taller Facetado — paleta de la pantalla de bloqueo.
    El acento no vive acá: cada pieza lo toma de Kirigami.Theme.hoverColor,
    así sigue solo al carril Esmeralda o Ciruela que dejó switch-accent.sh.

    SPDX-License-Identifier: GPL-2.0-or-later
*/

pragma Singleton

import QtQuick
import org.kde.kirigami as Kirigami

QtObject {
    readonly property color obsidian: "#0D0F0E"
    readonly property color card: "#E6131615"
    readonly property color inset: "#CC0D0F0E"
    readonly property color line: "#313935"
    readonly property color lineSoft: "#5C313935"
    readonly property color text: "#F5EDDB"
    readonly property color sub: "#B8C0BA"
    readonly property color dim: "#8E968F"
    readonly property color mustard: "#E2B13C"
    readonly property color danger: "#E05A66"

    readonly property string fontUI: Kirigami.Theme.defaultFont.family
    readonly property string fontMono: "JetBrainsMono Nerd Font"
}
