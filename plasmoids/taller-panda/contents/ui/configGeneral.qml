import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_focusMin: focus.value
    property alias cfg_breakMin: brk.value
    property alias cfg_longBreakMin: longBrk.value
    property int cfg_dayCount
    property string cfg_dayKey

    Kirigami.FormLayout {
        QQC2.SpinBox { id: focus; Kirigami.FormData.label: "Bloque de foco (min):"; from: 5; to: 120 }
        QQC2.SpinBox { id: brk; Kirigami.FormData.label: "Descanso corto (min):"; from: 1; to: 30 }
        QQC2.SpinBox { id: longBrk; Kirigami.FormData.label: "Descanso largo, cada 4 bloques (min):"; from: 5; to: 60 }
    }
}
