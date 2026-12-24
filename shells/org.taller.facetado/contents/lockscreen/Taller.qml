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
    readonly property color card: "#E61A201D"
    readonly property color inset: "#CC0D0F0E"
    readonly property color line: "#39443E"
    readonly property color lineSoft: "#5C39443E"
    readonly property color text: "#F5EDDB"
    readonly property color sub: "#C9D1CB"
    readonly property color dim: "#A3ADA6"
    readonly property color mustard: "#E2B13C"
    readonly property color danger: "#F08A78"

    readonly property string fontUI: Kirigami.Theme.defaultFont.family
    readonly property string fontMono: "JetBrainsMono Nerd Font"
}
