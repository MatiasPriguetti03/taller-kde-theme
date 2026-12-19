/*
    Taller Facetado — forma base biselada (esquinas a 45° arriba-izquierda y
    abajo-derecha, con una faceta opcional de acento arriba-derecha).
    Es la misma geometría que la FacetCard de los widgets del escritorio.

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import QtQuick.Shapes

Shape {
    id: facet

    property real cut: 12
    property color fillColor: "transparent"
    property color strokeColor: "transparent"
    property real strokeWidth: 1
    property color accent: "transparent"
    property real accentSize: 0

    readonly property real _h: strokeWidth / 2

    layer.enabled: true
    layer.samples: 4

    ShapePath {
        fillColor: facet.fillColor
        strokeColor: facet.strokeColor
        strokeWidth: facet.strokeWidth
        joinStyle: ShapePath.MiterJoin
        startX: facet.cut; startY: facet._h
        PathLine { x: facet.width - facet._h; y: facet._h }
        PathLine { x: facet.width - facet._h; y: facet.height - facet.cut }
        PathLine { x: facet.width - facet.cut; y: facet.height - facet._h }
        PathLine { x: facet._h; y: facet.height - facet._h }
        PathLine { x: facet._h; y: facet.cut }
        PathLine { x: facet.cut; y: facet._h }
    }

    ShapePath {
        fillColor: facet.accent
        strokeColor: "transparent"
        startX: facet.width - facet.accentSize; startY: 0
        PathLine { x: facet.width; y: 0 }
        PathLine { x: facet.width; y: facet.accentSize }
        PathLine { x: facet.width - facet.accentSize; y: 0 }
    }
}
