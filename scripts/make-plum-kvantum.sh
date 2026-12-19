#!/usr/bin/env bash
# =============================================================================
# Genera la variante Ciruela de Kvantum (TallerKvantumPlum) a partir de
# TallerKvantum, cambiando los tonos esmeralda por sus pares ciruela.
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
#   #4f7b5c → #a33d7c   acento
#   #68a078 → #c4569a   acento claro
#   #5c8f6b → #b34a8b   intermedio
#   #7ab88c → #d66eae   brillo
#   #2f4737 → #5a2347   selección inactiva
SWAP='s/#c4569a/@@VISITED@@/gI;
      s/#4f7b5c/#a33d7c/gI; s/#68a078/#c4569a/gI; s/#5c8f6b/#b34a8b/gI;
      s/#7ab88c/#d66eae/gI; s/#2f4737/#5a2347/gI;
      s/@@VISITED@@/#68a078/g'

sed "$SWAP" "$SRC/TallerKvantum.svg" > "$DEST/TallerKvantumPlum.svg"
sed -e "$SWAP" -e 's/Emerald & Plum/Plum \& Emerald/' \
    "$SRC/TallerKvantum.kvconfig" > "$DEST/TallerKvantumPlum.kvconfig"

echo "TallerKvantumPlum generado en $DEST"
