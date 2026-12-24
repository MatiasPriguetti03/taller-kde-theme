import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

// Dibuja un único selector que viaja entre las apps del gestor de tareas del
// mismo panel. El gestor de Plasma no se reemplaza: se buscan sus elementos por
// las propiedades que exponen (probado en Plasma 6.8). Si una actualización las
// cambia, el widget no se engancha y quedan los indicadores de widgets/tasks.svgz.
PlasmoidItem {
    id: root

    Plasmoid.status: PlasmaCore.Types.HiddenStatus
    preferredRepresentation: fullRepresentation
    fullRepresentation: Item {}

    readonly property bool supported: Plasmoid.location === PlasmaCore.Types.BottomEdge
    // Duración propia: con el factor global acelerado el viaje no se ve.
    // Con las animaciones del sistema apagadas, también se apaga.
    readonly property real k: Kirigami.Units.longDuration <= 1 ? 0 : 1
    readonly property real len: 20

    property Item list: null
    property var marks: []
    property Item active: null
    property int tries: 0

    function findList(it) {
        if (it.animationsRunning !== undefined && it.stripeCount !== undefined) return it
        for (const c of it.children) {
            const r = findList(c)
            if (r) return r
        }
        return null
    }
    function attach() {
        tries++
        let top = root
        while (top.parent) top = top.parent
        const l = findList(top)
        if (!l) return
        list = l
        sel.parent = l.parent
        sync()
    }
    function detach() {
        for (const m of marks) if (m) m.release()
        marks = []
        active = null
        sel.parent = root
        list = null
        tries = 0
    }
    function sync() {
        if (!list) return
        const next = marks.filter(m => m?.task)
        for (const t of list.children) {
            if (t.tasksRoot === undefined || next.some(m => m.task === t)) continue
            const f = Array.from(t.children).find(c => c.basePrefix !== undefined)
            if (f) next.push(markC.createObject(t, { task: t, frame: f, dur: Qt.binding(() => 200 * root.k) }))
        }
        marks = next
    }

    onSupportedChanged: if (!supported) detach()
    Component.onDestruction: detach()

    Component { id: markC; Mark {} }
    Timer {
        interval: root.tries < 20 ? 300 : 5000
        repeat: true
        triggeredOnStart: true
        running: root.supported && !root.list
        onTriggered: root.attach()
    }
    Connections {
        target: root.list
        function onChildrenChanged() { Qt.callLater(root.sync) }
    }
    Instantiator {
        model: root.marks
        delegate: QtObject {
            required property var modelData
            readonly property bool on: modelData?.st === "focus"
            function update() {
                if (on) root.active = modelData.task
                else if (modelData && root.active === modelData.task) root.active = null
            }
            onOnChanged: update()
            Component.onCompleted: if (on) update()
        }
    }

    readonly property real target: active ? active.x + (active.width - len) / 2 : -1
    onTargetChanged: Qt.callLater(go)
    function go() {
        if (target < 0) {
            sel.opacity = 0
            return
        }
        if (sel.opacity === 0) {    // aparece creciendo desde el centro
            aL.stop(); aR.stop()
            sel.l = target + len / 2 - 3
            sel.r = target + len / 2 + 3
        }
        const right = target > sel.l    // la punta delantera llega antes que la trasera
        aL.duration = (right ? 300 : 170) * k
        aR.duration = (right ? 170 : 300) * k
        aL.to = target
        aR.to = target + len
        aL.restart(); aR.restart()
        sel.opacity = 1
    }
    Bar {
        id: sel
        property real l: 0
        property real r: 0
        x: l
        y: parent ? parent.height - 6 : 0
        z: 10
        width: Math.max(0, r - l)
        opacity: 0
        color: Kirigami.Theme.hoverColor
        Behavior on opacity { NumberAnimation { duration: 120 * root.k } }
        NumberAnimation { id: aL; target: sel; property: "l"; easing.type: Easing.OutCubic }
        NumberAnimation { id: aR; target: sel; property: "r"; easing.type: Easing.OutCubic }
    }
}
