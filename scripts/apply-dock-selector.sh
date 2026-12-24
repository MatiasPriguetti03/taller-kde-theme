#!/usr/bin/env bash
# =============================================================================
# Taller Facetado — Agrega o quita el selector animado del dock
#   El widget es invisible (solo dibuja la barra), así que no se puede quitar con
#   clic derecho: usá --remove. Sin él quedan los indicadores fijos del tema.
# Uso: ./scripts/apply-dock-selector.sh [--remove]
# =============================================================================
set -euo pipefail

BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ID="org.taller.selector"
run_js() { qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$1"; }

if [[ "${1:-}" == "--remove" ]]; then
    run_js "panels().forEach(p => p.widgets('$ID').forEach(w => w.remove()));"
    echo "◆ Selector quitado del dock"
    exit 0
fi

if ! kpackagetool6 -t Plasma/Applet -s "$ID" >/dev/null 2>&1; then
    kpackagetool6 -t Plasma/Applet -i "$BASE_DIR/plasmoids/taller-selector" >/dev/null
fi
APPLETSRC="$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc"
if [[ -f "$APPLETSRC" ]]; then
    BAK="${APPLETSRC}.bak.$(date +%Y%m%d-%H%M%S)"
    cp "$APPLETSRC" "$BAK"
    echo "◆ Respaldo de paneles guardado en: $BAK"
fi
OUT="$(run_js "
var n = 0;
panels().forEach(p => {
    if (p.location !== 'bottom') return;
    if (!p.widgets('org.kde.plasma.icontasks').length && !p.widgets('org.kde.plasma.taskmanager').length) return;
    n++;
    if (!p.widgets('$ID').length) p.addWidget('$ID');
});
print(n);")"
if [[ "$OUT" == "0" ]]; then
    echo "◇ No hay un panel inferior con gestor de tareas. Armá el dock primero (configs/panel-layout-guide.md)." >&2
    exit 1
fi
echo "◆ Selector activo en el dock"
