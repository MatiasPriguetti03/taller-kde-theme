import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property alias cfg_cryptoSymbols: crypto.text
    property alias cfg_etfSymbols: etf.text
    property alias cfg_holdings: holdings.text
    property alias cfg_etfInterval: interval.value

    Kirigami.FormLayout {
        QQC2.TextField {
            id: crypto
            Kirigami.FormData.label: "Cripto (par contra USDT):"
            placeholderText: "BTC,ETH,SOL"
        }
        QQC2.TextField {
            id: etf
            Kirigami.FormData.label: "ETFs / acciones:"
            placeholderText: "SPY,QQQ,VOO"
        }
        QQC2.TextField {
            id: holdings
            Kirigami.FormData.label: "Tenencias (opcional):"
            placeholderText: "BTC=0.05@2400; SPY=3"
        }
        QQC2.Label {
            text: "Formato: SÍMBOLO=cantidad@US$ invertidos (lo de @ es opcional).\nCon tenencias, el widget muestra el valor total, la variación del día y la ganancia total.\nSe guardan solo en la configuración local de Plasma."
            font: Kirigami.Theme.smallFont
            opacity: 0.7
        }
        QQC2.SpinBox {
            id: interval
            Kirigami.FormData.label: "Actualizar ETFs cada (s):"
            from: 15
            to: 600
        }
    }
}
