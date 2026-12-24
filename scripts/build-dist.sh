#!/usr/bin/env bash
# Rehace los paquetes de dist/ a partir de las carpetas del repo.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
pack() { tar --sort=name --owner=0 --group=0 --numeric-owner --mtime='2026-01-01' -C "$1" -cf - "$2" | gzip -9n > "dist/$2.tar.gz"; echo "◆ dist/$2.tar.gz"; }
pack aurorae TallerDeco
pack plasma TallerPlasma
pack kvantum TallerKvantum
pack icons TallerIcons
