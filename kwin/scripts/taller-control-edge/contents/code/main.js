// Abre/cierra el Centro de Control de Taller al tocar la esquina superior derecha
const EDGE_TOP_RIGHT = (typeof KWin !== "undefined" && KWin.ElectricTopRight !== undefined)
    ? KWin.ElectricTopRight
    : 1;

function toggleControlCenter() {
    callDBus(
        "org.kde.kglobalaccel",
        "/component/plasmashell",
        "org.kde.kglobalaccel.Component",
        "invokeShortcut",
        "activate widget 91"
    );
}

registerScreenEdge(EDGE_TOP_RIGHT, toggleControlCenter);
