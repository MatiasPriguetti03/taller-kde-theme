#!/usr/bin/env bash
# =============================================================================
# Cambiador rápido de carril de color — Taller Facetado
# Uso: ./switch-accent.sh emerald | plum | toggle
# =============================================================================
set -euo pipefail

MODE="${1:-toggle}"
ROFI_CFG="$HOME/.config/rofi/config.rasi"
FF_CFG="$HOME/.config/fastfetch/config.jsonc"
ICON_DIR="$HOME/.local/share/icons/TallerFacetado"
STATE_FILE="$HOME/.cache/taller-accent"
KVANTUM_DIR="$HOME/.config/Kvantum"
BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ "$MODE" == "toggle" ]]; then
    CURRENT="emerald"
    [[ -f "$STATE_FILE" ]] && CURRENT="$(cat "$STATE_FILE" 2>/dev/null || echo emerald)"
    if [[ "$CURRENT" == "emerald" ]]; then
        MODE="plum"
    else
        MODE="emerald"
    fi
fi

# Kvantum no lee el esquema de color de KDE: cada carril tiene su propio tema.
set_kvantum() {
    command -v kvantummanager >/dev/null 2>&1 || return 0
    if [[ ! -d "$KVANTUM_DIR/TallerKvantumPlum" || ! -d "$KVANTUM_DIR/TallerDolphinPlum" ]]; then
        if [[ -x "$BASE_DIR/scripts/make-plum-kvantum.sh" && -d "$BASE_DIR/kvantum/TallerKvantum" ]]; then
            "$BASE_DIR/scripts/make-plum-kvantum.sh" "$BASE_DIR/kvantum/TallerKvantum" "$KVANTUM_DIR" >/dev/null
        elif [[ -d "$KVANTUM_DIR/TallerKvantum" && -x "$BASE_DIR/make-plum-kvantum.sh" ]]; then
            "$BASE_DIR/make-plum-kvantum.sh" "$KVANTUM_DIR/TallerKvantum" "$KVANTUM_DIR" >/dev/null
        fi
    fi
    kvantummanager --set "$1" >/dev/null 2>&1 || true
    # Dolphin usa su propia variante (Lugares hundido), también por carril
    if command -v kwriteconfig6 >/dev/null 2>&1; then
        local on="TallerDolphin" off="TallerDolphinPlum"
        [[ "$1" == "TallerKvantumPlum" ]] && { on="TallerDolphinPlum"; off="TallerDolphin"; }
        kwriteconfig6 --file "$KVANTUM_DIR/kvantum.kvconfig" --group Applications --key "$off" --delete ""
        kwriteconfig6 --file "$KVANTUM_DIR/kvantum.kvconfig" --group Applications --key "$on" dolphin
    fi
}

set_cursor() {
    if command -v plasma-apply-cursortheme >/dev/null 2>&1; then
        plasma-apply-cursortheme "$1" >/dev/null 2>&1 || true
    elif command -v kwriteconfig6 >/dev/null 2>&1; then
        kwriteconfig6 --file kcminputrc --group Mouse --key cursorTheme "$1"
    fi
}

set_rofi_lane() {
    local lane="$1"
    [[ -f "$ROFI_CFG" ]] || return 0
    if [[ "$lane" == "emerald" ]]; then
        sed -i \
            -e 's/border-color:[[:space:]]*@plum;/border-color:     @emerald;/g' \
            -e 's/border-color:[[:space:]]*@plum-bright;/border-color:     @emerald-bright;/g' \
            -e 's/handle-color:[[:space:]]*@plum;/handle-color:     @emerald;/g' \
            -e 's/background-color:[[:space:]]*@plum;/background-color: @emerald;/g' \
            -e 's/background-color:[[:space:]]*@plum-soft;/background-color: @emerald-soft;/g' \
            "$ROFI_CFG"
    else
        # Garantizar que exista @plum-soft si es un config.rasi anterior
        if ! grep -q "plum-soft:" "$ROFI_CFG"; then
            sed -i '/plum:/a\    plum-soft:      rgba(163, 61, 124, 34%);' "$ROFI_CFG"
        fi
        sed -i \
            -e 's/border-color:[[:space:]]*@emerald;/border-color:     @plum;/g' \
            -e 's/border-color:[[:space:]]*@emerald-bright;/border-color:     @plum-bright;/g' \
            -e 's/handle-color:[[:space:]]*@emerald;/handle-color:     @plum;/g' \
            -e 's/background-color:[[:space:]]*@emerald;/background-color: @plum;/g' \
            -e 's/background-color:[[:space:]]*@emerald-soft;/background-color: @plum-soft;/g' \
            "$ROFI_CFG"
    fi
}

mkdir -p "$(dirname "$STATE_FILE")"

case "$MODE" in
    emerald|verde|green)
        echo "◆ Activando carril Esmeralda (Taller / Construcción)..."
        command -v plasma-apply-colorscheme >/dev/null 2>&1 && plasma-apply-colorscheme TallerFacetado
        set_kvantum TallerKvantum
        set_cursor TallerCursor
        set_rofi_lane emerald
        if [[ -f "$FF_CFG" ]]; then
            sed -i 's/panda-emblem-plum\.png/panda-emblem.png/g' "$FF_CFG"
            sed -i -E 's/"keys": "#(c4569a|e285bf|68a078)"/"keys": "#7dbb90"/g' "$FF_CFG"
            sed -i -E 's/"separator": "#(a33d7c|4f7b5c)"/"separator": "#47714f"/g' "$FF_CFG"
        fi
        if [[ -f "$ICON_DIR/taller-panda-launcher.svg" ]]; then
            ln -sf "$ICON_DIR/taller-panda-launcher.svg" "$ICON_DIR/taller-panda-active.svg"
        fi
        echo "emerald" > "$STATE_FILE"
        command -v notify-send >/dev/null 2>&1 && notify-send -i "$ICON_DIR/taller-panda-launcher.svg" "Taller Facetado" "Carril Esmeralda (#47714f) activo" 2>/dev/null || true
        echo "✓ Carril Esmeralda (#47714f) activo. Reabrí las apps abiertas para ver el cambio de Kvantum."
        ;;
    plum|purpura|purple)
        echo "◆ Activando carril Ciruela (Creativo / A tu manera)..."
        command -v plasma-apply-colorscheme >/dev/null 2>&1 && plasma-apply-colorscheme TallerPlum
        set_kvantum TallerKvantumPlum
        set_cursor TallerCursorPlum
        set_rofi_lane plum
        if [[ -f "$FF_CFG" ]]; then
            sed -i 's/panda-emblem\.png/panda-emblem-plum.png/g' "$FF_CFG"
            sed -i -E 's/"keys": "#(68a078|7dbb90|c4569a)"/"keys": "#e285bf"/g' "$FF_CFG"
            sed -i -E 's/"separator": "#(4f7b5c|47714f)"/"separator": "#a33d7c"/g' "$FF_CFG"
        fi
        if [[ -f "$ICON_DIR/taller-panda-launcher-plum.svg" ]]; then
            ln -sf "$ICON_DIR/taller-panda-launcher-plum.svg" "$ICON_DIR/taller-panda-active.svg"
        fi
        echo "plum" > "$STATE_FILE"
        command -v notify-send >/dev/null 2>&1 && notify-send -i "$ICON_DIR/taller-panda-launcher-plum.svg" "Taller Facetado" "Carril Ciruela (#a33d7c) activo" 2>/dev/null || true
        echo "✓ Carril Ciruela (#a33d7c) activo. Reabrí las apps abiertas para ver el cambio de Kvantum."
        ;;
    *)
        echo "Uso: $0 <emerald|plum|toggle>"
        exit 1
        ;;
esac
