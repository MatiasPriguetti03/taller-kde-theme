import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami

// Marca de una app: fondo al pasar el mouse y un segmento por ventana (hasta 3).
// Mientras existe, oculta el dibujo del tema en esa app.
Item {
    id: mark

    required property Item task
    required property Item frame    // fondo que dibuja el tema (widgets/tasks)
    property int dur: 200

    readonly property string st: {
        const m = task?.model
        return !m || m.IsLauncher ? "launcher" : (frame?.basePrefix ?? "launcher")
    }
    readonly property bool attention: st === "attention"
    readonly property bool minimized: st === "minimized"
    readonly property int count: st === "launcher" || st === "focus" ? 0
        : Math.max(1, Math.min(3, task?.childCount ?? 1))

    readonly property Item expander: Array.from(task?.children ?? []).find(c => String(c.elementId ?? "").startsWith("group-expander")) ?? null
    readonly property Item icon: {
        const box = Array.from(task?.children ?? []).find(c => c.adjustMargin !== undefined)
        return Array.from(box?.children ?? []).find(c => c.roundToIconSize !== undefined) ?? null
    }
    property real iconOpacity: minimized ? .5 : 1
    Behavior on iconOpacity { NumberAnimation { duration: mark.dur } }
    onIconOpacityChanged: if (icon) icon.opacity = iconOpacity
    onIconChanged: if (icon) icon.opacity = iconOpacity
    onExpanderChanged: if (expander) expander.opacity = 0

    function release() {
        if (frame) frame.opacity = 1
        if (expander) expander.opacity = 1
        if (icon) icon.opacity = 1
        visible = false
        parent = null
    }

    anchors.fill: parent
    z: -1
    Component.onCompleted: frame.opacity = 0

    Shape {
        id: plate
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        readonly property real c: 7
        opacity: mark.task?.highlighted ? .08 : 0
        Behavior on opacity { NumberAnimation { duration: mark.dur * .7 } }
        ShapePath {
            strokeWidth: -1
            fillColor: "#eef0ec"
            startX: plate.c; startY: 0
            PathLine { x: plate.width; y: 0 }
            PathLine { x: plate.width; y: plate.height - plate.c }
            PathLine { x: plate.width - plate.c; y: plate.height }
            PathLine { x: 0; y: plate.height }
            PathLine { x: 0; y: plate.c }
        }
    }

    Row {
        anchors { bottom: parent.bottom; bottomMargin: 3; horizontalCenter: parent.horizontalCenter }
        spacing: 2
        Repeater {
            model: 3
            Bar {
                required property int index
                readonly property bool on: index < mark.count
                visible: width > .5
                width: on ? (mark.attention ? 12 : 8) : 0
                opacity: !on ? 0 : mark.attention ? 1 : mark.minimized ? .28 : .65
                color: mark.attention ? Kirigami.Theme.neutralTextColor : "#eef0ec"
                Behavior on width { NumberAnimation { duration: mark.dur; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: mark.dur } }
            }
        }
        // Late tres veces y queda fija
        SequentialAnimation on opacity {
            running: mark.attention && mark.dur > 0
            loops: 3
            alwaysRunToEnd: true
            NumberAnimation { to: .25; duration: 300; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1; duration: 300; easing.type: Easing.InOutSine }
        }
    }
}
