/*
    Taller Facetado — forma base biselada (esquinas a 45° arriba-izquierda y
    abajo-derecha, con una faceta encendida opcional en el bisel superior).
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
    readonly property real _f: Math.min(9, accentSize * 0.4)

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

    // faceta encendida sobre el bisel superior izquierdo
    ShapePath {
        fillColor: facet.accent
        strokeColor: "transparent"
        startX: facet.cut; startY: 0
        PathLine { x: facet.cut + facet._f; y: 0 }
        PathLine { x: 0; y: facet.cut + facet._f }
        PathLine { x: 0; y: facet.cut }
        PathLine { x: facet.cut; y: 0 }
    }
}
