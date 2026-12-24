#!/usr/bin/env bash
# =============================================================================
# Genera las variantes de Kvantum a partir de TallerKvantum:
#   TallerKvantumPlum                  carril Ciruela
#   TallerDolphin, TallerDolphinPlum   solo Dolphin: Lugares hundido y archivos al frente
# Uso: scripts/make-plum-kvantum.sh <dir TallerKvantum> <dir destino Kvantum>
#   ej: scripts/make-plum-kvantum.sh kvantum/TallerKvantum ~/.config/Kvantum
# =============================================================================
set -euo pipefail

SRC="${1:?Falta el directorio de TallerKvantum}"
DEST_ROOT="${2:?Falta el directorio destino (ej. ~/.config/Kvantum)}"
DEST="$DEST_ROOT/TallerKvantumPlum"

rm -rf "$DEST"
mkdir -p "$DEST"
cp "$SRC/LICENSE" "$DEST/" 2>/dev/null || true

# Esmeralda → Ciruela (el enlace visitado hace el camino inverso, como en TallerPlum.colors)
#   #47714f → #a33d7c   relleno
#   #7dbb90 → #e285bf   acento encendido
#   #243a2c → #43233a   selección suave
#   #2f5b40 → #762054   selección
SWAP='s/#e285bf/@@VISITED@@/gI;
      s/#47714f/#a33d7c/gI; s/#7dbb90/#e285bf/gI;
      s/#243a2c/#43233a/gI; s/#2f5b40/#762054/gI;
      s/@@VISITED@@/#7dbb90/g'

sed "$SWAP" "$SRC/TallerKvantum.svg" > "$DEST/TallerKvantumPlum.svg"
sed -e "$SWAP" -e 's/Emerald & Plum/Plum \& Emerald/' \
    "$SRC/TallerKvantum.kvconfig" > "$DEST/TallerKvantumPlum.kvconfig"

# Dolphin: la ventana (Lugares, barra de estado) pasa a ser el fondo hundido y
# la vista de archivos toma el color de ventana, así queda por delante.
for lane in "" Plum; do
    FROM="$SRC/TallerKvantum"; [[ -n "$lane" ]] && FROM="$DEST/TallerKvantumPlum"
    OUT="$DEST_ROOT/TallerDolphin$lane"
    rm -rf "$OUT"; mkdir -p "$OUT"
    sed -E '/id="window-normal"/ s/#1a201d/#121715/g' "$FROM.svg" > "$OUT/TallerDolphin$lane.svg"
    sed -e 's/^transparent_dolphin_view=true/transparent_dolphin_view=false/' \
        -e 's/^window\.color=.*/window.color=#121715/' \
        -e 's/^base\.color=.*/base.color=#1a201d/' \
        "$FROM.kvconfig" > "$OUT/TallerDolphin$lane.kvconfig"
done

echo "TallerKvantumPlum, TallerDolphin y TallerDolphinPlum generados en $DEST_ROOT"
