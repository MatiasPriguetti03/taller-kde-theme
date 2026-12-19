#!/usr/bin/env bash
# =============================================================================
# Cambiador rápido de carril de color — Taller Facetado
# Uso: ./switch-accent.sh emerald | plum
# =============================================================================
set -euo pipefail

MODE="${1:-}"
ROFI_CFG="$HOME/.config/rofi/config.rasi"
FF_CFG="$HOME/.config/fastfetch/config.jsonc"

case "$MODE" in
    emerald|verde|green)
        echo "◆ Activando carril Esmeralda (Taller / Construcción)..."
        command -v plasma-apply-colorscheme >/dev/null 2>&1 && plasma-apply-colorscheme TallerFacetado
        if [[ -f "$FF_CFG" ]]; then
            sed -i 's/panda-emblem-plum\.png/panda-emblem.png/g' "$FF_CFG"
            sed -i 's/"keys": "#c4569a"/"keys": "#68a078"/g' "$FF_CFG"
        fi
        if [[ -f "$ROFI_CFG" ]]; then
            sed -i 's/border-color:[[:space:]]*@plum;/border-color:     @emerald;/g' "$ROFI_CFG"
            sed -i 's/handle-color:[[:space:]]*@plum;/handle-color:     @emerald;/g' "$ROFI_CFG"
        fi
        echo "✓ Carril Esmeralda (#4f7b5c) activo."
        ;;
    plum|purpura|purple)
        echo "◆ Activando carril Ciruela (Creativo / A tu manera)..."
        command -v plasma-apply-colorscheme >/dev/null 2>&1 && plasma-apply-colorscheme TallerPlum
        if [[ -f "$FF_CFG" ]]; then
            sed -i 's/panda-emblem\.png/panda-emblem-plum.png/g' "$FF_CFG"
            sed -i 's/"keys": "#68a078"/"keys": "#c4569a"/g' "$FF_CFG"
        fi
        if [[ -f "$ROFI_CFG" ]]; then
            sed -i 's/border-color:[[:space:]]*@emerald;/border-color:     @plum;/g' "$ROFI_CFG"
            sed -i 's/handle-color:[[:space:]]*@emerald;/handle-color:     @plum;/g' "$ROFI_CFG"
        fi
        echo "✓ Carril Ciruela (#a33d7c) activo."
        ;;
    *)
        echo "Uso: $0 <emerald|plum>"
        exit 1
        ;;
esac
