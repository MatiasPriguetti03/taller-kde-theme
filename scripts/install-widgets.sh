#!/usr/bin/env bash
# =============================================================================
# Taller Facetado — Instala o actualiza los widgets de escritorio y barra (plasmoides)
#   Mercados · Equipo · Panda de foco · Reloj · Vista general · Música · Clima · Centro de control · Selector del dock
# Uso: ./scripts/install-widgets.sh [--restart]
#   --restart  reinicia plasmashell para cargar de inmediato una versión nueva
# =============================================================================
set -euo pipefail

BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RESTART=false
[[ "${1:-}" == "--restart" ]] && RESTART=true

if ! command -v kpackagetool6 >/dev/null 2>&1; then
    echo "◇ Falta kpackagetool6 (viene con Plasma 6). No se instalaron los widgets." >&2
    exit 1
fi

for dir in "$BASE_DIR"/plasmoids/*/; do
    id="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["KPlugin"]["Id"])' "$dir/metadata.json")"
    if kpackagetool6 -t Plasma/Applet -s "$id" >/dev/null 2>&1; then
        kpackagetool6 -t Plasma/Applet -u "$dir" >/dev/null
        echo "◆ Widget actualizado: $id"
    else
        kpackagetool6 -t Plasma/Applet -i "$dir" >/dev/null
        echo "◆ Widget instalado:   $id"
    fi
done

if $RESTART && command -v systemctl >/dev/null 2>&1; then
    systemctl --user restart plasma-plasmashell
    echo "◆ plasmashell reiniciado"
else
    echo "  Agregalos con clic derecho en el escritorio → Agregar widgets → «Taller · …»."
    echo "  El selector del dock se activa con ./scripts/apply-dock-selector.sh"
    echo "  Si ya estaban en el escritorio, la versión nueva carga al reiniciar sesión o con --restart."
fi
