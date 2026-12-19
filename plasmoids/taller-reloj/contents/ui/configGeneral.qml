import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_icalUrl: url.text
    property alias cfg_showSeconds: secs.checked

    Kirigami.FormLayout {
        QQC2.TextField {
            id: url
            Kirigami.FormData.label: "Dirección iCal del calendario:"
            placeholderText: "https://calendar.google.com/calendar/ical/…/private-…/basic.ics"
            echoMode: activeFocus ? TextInput.Normal : TextInput.Password
            Layout.preferredWidth: Kirigami.Units.gridUnit * 24
        }
        QQC2.Label {
            Layout.preferredWidth: Kirigami.Units.gridUnit * 24
            wrapMode: Text.WordWrap
            font: Kirigami.Theme.smallFont
            opacity: 0.75
            text: "En Google Calendar (web): Configuración → tu calendario → Integrar el calendario → "
                + "«Dirección secreta en formato iCal». Copiala y pegala acá. Es privada: "
                + "quien la tenga puede ver tu calendario, así que no la compartas."
        }
        QQC2.CheckBox {
            id: secs
            Kirigami.FormData.label: "Reloj:"
            text: "Mostrar segundos"
        }
    }
}
