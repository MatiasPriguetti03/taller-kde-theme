import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    property alias cfg_city: cityField.text
    property alias cfg_refreshMinutes: refreshSpin.value

    QQC2.TextField {
        id: cityField
        Kirigami.FormData.label: "Ciudad:"
        placeholderText: "Vacío = detectar automáticamente"
    }
    QQC2.SpinBox {
        id: refreshSpin
        Kirigami.FormData.label: "Actualizar cada (min):"
        from: 10
        to: 120
        stepSize: 5
    }
}
