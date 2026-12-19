#!/usr/bin/env bash
# =============================================================================
# Taller Facetado — Configura las 3 islas superiores en KDE Plasma 6
#   Isla izquierda: Taller · Vista general (panda minimalista) + Taller · Música (MPRIS + cava)
#   Isla central:   Taller · Clima + Reloj digital + Campana de notificaciones
#   Isla derecha:   Taller · Centro de control (Quick Settings) + bandeja mínima
# =============================================================================
set -euo pipefail

APPLETSRC="$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc"
if [[ -f "$APPLETSRC" ]]; then
    BAK="${APPLETSRC}.bak.$(date +%Y%m%d-%H%M%S)"
    cp "$APPLETSRC" "$BAK"
    echo "◆ Respaldo de paneles guardado en: $BAK"
fi

JS_SCRIPT='
var topPanels = [];
for (var p of panels()) {
    if (p.location === "top") {
        topPanels.push(p);
    }
}

function findPanelByAlignment(align) {
    for (var p of topPanels) {
        if (p.alignment === align) return p;
    }
    return null;
}

function hasWidget(panel, type) {
    for (var w of panel.widgets()) {
        if (w.type === type) return w;
    }
    return null;
}

function removeWidget(panel, type) {
    for (var w of panel.widgets()) {
        if (w.type === type) w.remove();
    }
}

// 1. Isla izquierda: Taller · Vista general (panda) + Taller · Música
var pLeft = findPanelByAlignment("left");
if (pLeft) {
    removeWidget(pLeft, "org.kde.plasma.appmenu");
    removeWidget(pLeft, "org.kde.plasma.kickoff");
    var wVista = hasWidget(pLeft, "org.taller.vista") || pLeft.addWidget("org.taller.vista");
    var wMus   = hasWidget(pLeft, "org.taller.musica") || pLeft.addWidget("org.taller.musica");
    if (wVista && wMus) {
        pLeft.currentConfigGroup = ["General"];
        pLeft.writeConfig("AppletOrder", wVista.id + ";" + wMus.id);
    }
}

// 2. Isla central: Taller · Clima + Reloj digital + Notificaciones
var pCenter = findPanelByAlignment("center");
if (pCenter) {
    removeWidget(pCenter, "org.kde.plasma.pager");
    var wClima = hasWidget(pCenter, "org.taller.clima") || pCenter.addWidget("org.taller.clima");
    var wClock = hasWidget(pCenter, "org.kde.plasma.digitalclock") || pCenter.addWidget("org.kde.plasma.digitalclock");
    var wNotif = hasWidget(pCenter, "org.kde.plasma.notifications") || pCenter.addWidget("org.kde.plasma.notifications");
    pCenter.currentConfigGroup = ["General"];
    pCenter.writeConfig("AppletOrder", wClima.id + ";" + wClock.id + ";" + wNotif.id);
}

// 3. Isla derecha: Flechita discreta de bandeja + Taller · Centro de control
var pRight = findPanelByAlignment("right");
if (pRight) {
    var wCtrl = hasWidget(pRight, "org.taller.control") || pRight.addWidget("org.taller.control");
    wCtrl.globalShortcut = "Meta+Shift+C";
    var wTray = hasWidget(pRight, "org.kde.plasma.systemtray");
    if (wTray) {
        wTray.currentConfigGroup = ["General"];
        wTray.writeConfig("extraItems", "org.kde.kdeconnect,org.kde.plasma.cameraindicator,org.kde.plasma.clipboard,org.kde.plasma.devicenotifier");
        wTray.writeConfig("hiddenItems", "org.kde.kdeconnect,org.kde.plasma.cameraindicator,org.kde.plasma.clipboard,org.kde.plasma.devicenotifier,Claude_status_icon_1,Cachy-Update,steam,discord1,Discord,chrome_status_icon_1");
        wTray.writeConfig("shownItems", "");
        wTray.writeConfig("showAllItems", false);
        pRight.currentConfigGroup = ["General"];
        pRight.writeConfig("AppletOrder", wTray.id + ";" + wCtrl.id);
    }
}
'

qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$JS_SCRIPT"
echo "◆ 3 islas actualizadas en Plasma."
