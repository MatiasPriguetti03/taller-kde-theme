import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    property alias cfg_showVisualizer: showViz.checked
    property alias cfg_hideWhenIdle: hideIdle.checked
    property alias cfg_maxWidth: maxW.value

    QQC2.CheckBox {
        id: showViz
        Kirigami.FormData.label: "Visualizador (cava):"
        text: "Mostrar barras de audio en vivo"
    }
    QQC2.CheckBox {
        id: hideIdle
        Kirigami.FormData.label: "Cuando no hay música:"
        text: "Ocultar automáticamente de la barra"
    }
    QQC2.SpinBox {
        id: maxW
        Kirigami.FormData.label: "Ancho máximo (px):"
        from: 140
        to: 420
        stepSize: 10
    }
}
