import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    readonly property color cAccent: Kirigami.Theme.hoverColor
    readonly property string iconPath: Qt.resolvedUrl("../../../../../icons/TallerFacetado/taller-panda-active.svg").toString()

    property int reqId: 0

    preferredRepresentation: compactRepresentation
    activationTogglesExpanded: false

    toolTipMainText: "Vista general"
    toolTipSubText: "Abrir la vista global de ventanas (Meta+W)"

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: function (source, data) {
            disconnectSource(source)
        }
    }

    function openOverview() {
        root.reqId++
        exec.connectSource("qdbus6 org.kde.kglobalaccel /component/kwin invokeShortcut Overview # " + root.reqId)
    }

    compactRepresentation: Item {
        id: compact
        Layout.minimumWidth: 30
        Layout.preferredWidth: 32
        Layout.maximumWidth: 36
        Layout.fillHeight: true

        Image {
            id: iconImg
            anchors.centerIn: parent
            width: 22
            height: 22
            sourceSize: Qt.size(44, 44)
            source: root.iconPath
            fillMode: Image.PreserveAspectFit
            smooth: true
            cache: false

            opacity: ma.pressed ? 0.78 : (ma.containsMouse ? 1.0 : 0.90)
            scale: ma.pressed ? 0.88 : (ma.containsMouse ? 1.10 : 1.0)

            Behavior on scale {
                NumberAnimation {
                    duration: ma.pressed ? 75 : 150
                    easing.type: ma.pressed ? Easing.OutQuad : Easing.OutBack
                }
            }
            Behavior on opacity {
                NumberAnimation { duration: 120; easing.type: Easing.OutQuad }
            }
        }

        // Recarga el SVG cuando taller-switch-accent cambia entre Esmeralda y Ciruela
        Timer {
            id: reloadIconTimer
            interval: 180
            repeat: false
            onTriggered: {
                iconImg.source = ""
                iconImg.source = root.iconPath
            }
        }

        Connections {
            target: root
            function onCAccentChanged() {
                reloadIconTimer.restart()
            }
        }

        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton
            cursorShape: Qt.PointingHandCursor
            onClicked: root.openOverview()
        }
    }

    fullRepresentation: Item {}
}
