#!/usr/bin/env bash
# =============================================================================
# Taller Facetado — Instalador para CachyOS / Arch Linux (KDE Plasma 6)
# Identidad visual: Obsidiana mineral, Verde Esmeralda (#47714f) y Ciruela (#a33d7c)
# =============================================================================
set -euo pipefail

BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Colores ANSI (paleta Taller Facetado)
C_EMERALD='\033[38;2;104;160;120m'
C_PLUM='\033[38;2;196;86;154m'
C_MUSTARD='\033[38;2;226;177;60m'
C_MUTED='\033[38;2;132;141;135m'
C_CREAM='\033[38;2;245;237;219m'
C_RESET='\033[0m'

info()  { echo -e "${C_EMERALD}◆${C_RESET} $*"; }
step()  { echo -e "\n${C_PLUM}▸${C_RESET} ${C_CREAM}$*${C_RESET}"; }
warn()  { echo -e "${C_MUSTARD}◇${C_RESET} $*"; }
muted() { echo -e "${C_MUTED}  $*${C_RESET}"; }

AUTO_YES=false
SKIP_DEPS=false
WALLPAPER_CHOICE="obsidian"

for arg in "$@"; do
    case "$arg" in
        -y|--yes)       AUTO_YES=true ;;
        --skip-deps)    SKIP_DEPS=true ;;
        --panda)        WALLPAPER_CHOICE="panda" ;;
        --obsidian)     WALLPAPER_CHOICE="obsidian" ;;
        -h|--help)
            echo "Uso: ./install.sh [--yes] [--skip-deps] [--obsidian|--panda]"
            echo "  --yes         Aceptar defaults sin preguntar"
            echo "  --skip-deps   Omitir instalación de paquetes con pacman/paru"
            echo "  --obsidian    Usar fondo Taller Obsidian TopBlur (default)"
            echo "  --panda       Usar fondo Taller Panda Studio TopBlur"
            exit 0
            ;;
    esac
done

ask_yn() {
    local prompt="$1"
    local default="${2:-N}"
    if $AUTO_YES; then
        [[ "$default" == "Y" ]] && return 0 || return 1
    fi
    local hint="[y/N]"
    [[ "$default" == "Y" ]] && hint="[Y/n]"
    read -r -p "$(echo -e "${C_MUSTARD}?${C_RESET} ${prompt} ${hint}: ")" ans
    ans="${ans:-$default}"
    [[ "$ans" =~ ^[YySs]$ ]]
}

# Sin -q: con pipefail, grep -q corta la tubería y el resultado sale siempre negativo.
has_font() { fc-list | grep -i "$1" >/dev/null; }

backup_file() {
    local target="$1"
    if [[ -f "$target" ]]; then
        local bak="${target}.bak.$(date +%Y%m%d-%H%M%S)"
        cp "$target" "$bak"
        muted "Respaldo guardado en: $bak"
    fi
}

echo -e "${C_EMERALD}╔══════════════════════════════════════════════════════════╗${C_RESET}"
echo -e "${C_EMERALD}║${C_RESET}  ${C_CREAM}TALLER FACETADO${C_RESET} ${C_PLUM}◆${C_RESET} ${C_MUTED}KDE Plasma 6 Theme for CachyOS${C_RESET}       ${C_EMERALD}║${C_RESET}"
echo -e "${C_EMERALD}╚══════════════════════════════════════════════════════════╝${C_RESET}"

# Detectar gestor de paquetes (CachyOS trae pacman + paru por defecto)
AUR_HELPER=""
if command -v paru >/dev/null 2>&1; then
    AUR_HELPER="paru"
elif command -v yay >/dev/null 2>&1; then
    AUR_HELPER="yay"
fi

if ! $SKIP_DEPS && command -v pacman >/dev/null 2>&1; then
    step "1. Dependencias base para CachyOS / Arch Linux"
    PKGS_TO_INSTALL=()
    command -v kvantummanager >/dev/null 2>&1 || PKGS_TO_INSTALL+=(kvantum)
    command -v rofi >/dev/null 2>&1           || PKGS_TO_INSTALL+=(rofi)
    command -v fastfetch >/dev/null 2>&1      || PKGS_TO_INSTALL+=(fastfetch)
    command -v starship >/dev/null 2>&1       || PKGS_TO_INSTALL+=(starship)
    has_font "JetBrainsMono"                  || PKGS_TO_INSTALL+=(ttf-jetbrains-mono-nerd)
    # Widgets de escritorio y barra: precios en vivo, agenda, avisos del panda y visualizador cava
    command -v curl >/dev/null 2>&1           || PKGS_TO_INSTALL+=(curl)
    command -v notify-send >/dev/null 2>&1    || PKGS_TO_INSTALL+=(libnotify)
    command -v cava >/dev/null 2>&1           || PKGS_TO_INSTALL+=(cava)
    pacman -Q qt6-websockets >/dev/null 2>&1  || PKGS_TO_INSTALL+=(qt6-websockets)

    if (( ${#PKGS_TO_INSTALL[@]} > 0 )); then
        info "Paquetes recomendados faltantes: ${PKGS_TO_INSTALL[*]}"
        if ask_yn "¿Instalar estos paquetes con pacman ahora?" "Y"; then
            sudo pacman -S --needed --noconfirm "${PKGS_TO_INSTALL[@]}"
        else
            warn "Instalación de paquetes omitida. Podés instalarlos luego con: sudo pacman -S ${PKGS_TO_INSTALL[*]}"
        fi
    else
        info "Todas las dependencias base (kvantum, rofi, fastfetch, starship, JetBrainsMono) ya están instaladas."
    fi
fi

# 2. Tipografía Archivo (identidad Panda Designs)
step "2. Tipografía Archivo + JetBrainsMono"
FONT_DIR="$HOME/.local/share/fonts"
mkdir -p "$FONT_DIR/Archivo"
if ! has_font "Archivo"; then
    info "Descargando tipografía Archivo Variable..."
    TMP_FONT="$(mktemp -d)"
    if curl -fsSL "https://github.com/Omnibus-Type/Archivo/raw/master/fonts/variable/Archivo%5Bwdth%2Cwght%5D.ttf" -o "$TMP_FONT/Archivo-Variable.ttf" 2>/dev/null; then
        cp "$TMP_FONT/Archivo-Variable.ttf" "$FONT_DIR/Archivo/"
        fc-cache -f "$FONT_DIR" >/dev/null 2>&1 || true
        info "Archivo Variable instalada en $FONT_DIR/Archivo/"
    else
        warn "No se pudo descargar Archivo automáticamente. Podés instalarla desde AUR: ${AUR_HELPER:-paru} -S ttf-archivo"
    fi
    rm -rf "$TMP_FONT"
else
    info "Fuente Archivo ya disponible en el sistema."
fi

# 3. Instalar componentes KDE Plasma 6
step "3. Instalando tema KDE Plasma 6 (Colores, Aurorae, Plasma, Kvantum)"
COLOR_DIR="$HOME/.local/share/color-schemes"
AURORAE_DIR="$HOME/.local/share/aurorae/themes"
PLASMA_DIR="$HOME/.local/share/plasma/desktoptheme"
KVANTUM_DIR="$HOME/.config/Kvantum"
WALLPAPER_DIR="$HOME/.local/share/wallpapers/TallerFacetado"

mkdir -p "$COLOR_DIR" "$AURORAE_DIR" "$PLASMA_DIR" "$KVANTUM_DIR" "$WALLPAPER_DIR"

cp "$BASE_DIR/colors/TallerFacetado.colors" "$COLOR_DIR/"
cp "$BASE_DIR/colors/TallerPlum.colors" "$COLOR_DIR/"
info "Esquemas de color instalados: TallerFacetado (Esmeralda) y TallerPlum (Ciruela)"

rm -rf "$AURORAE_DIR/TallerDeco"
cp -r "$BASE_DIR/aurorae/TallerDeco" "$AURORAE_DIR/"
info "Decoración de ventanas biselada instalada: TallerDeco"

rm -rf "$PLASMA_DIR/TallerPlasma"
cp -r "$BASE_DIR/plasma/TallerPlasma" "$PLASMA_DIR/"
rm -f "$HOME/.cache/plasma_theme_TallerPlasma"*.kcache "$HOME/.cache/plasma-svgelements-TallerPlasma"*
info "Estilo de escritorio Plasma instalado: TallerPlasma (caché SVG refrescada)"

rm -rf "$KVANTUM_DIR/TallerKvantum"
cp -r "$BASE_DIR/kvantum/TallerKvantum" "$KVANTUM_DIR/"
"$BASE_DIR/scripts/make-plum-kvantum.sh" "$BASE_DIR/kvantum/TallerKvantum" "$KVANTUM_DIR" >/dev/null
info "Tema Kvantum instalado: TallerKvantum + TallerKvantumPlum, con variante propia para Dolphin"

cp "$BASE_DIR/wallpapers/"* "$WALLPAPER_DIR/"
info "Wallpapers instalados en $WALLPAPER_DIR"

# Pantalla de bloqueo facetada. En Plasma 6 el bloqueador toma su QML del
# paquete de shell (no del tema global): instalamos uno mínimo que solo trae
# lockscreen/ y hereda todo lo demás de org.kde.plasma.desktop.
SHELL_DIR="$HOME/.local/share/plasma/shells"
mkdir -p "$SHELL_DIR"
rm -rf "$SHELL_DIR/org.taller.facetado"
cp -r "$BASE_DIR/shells/org.taller.facetado" "$SHELL_DIR/"
# Solo el bloqueador lo usa: kscreenlocker_greet lo lanza KWin y hereda su
# PLASMA_DEFAULT_SHELL. plasmashell queda fijado en el shell de siempre para
# que su layout (plasma-org.kde.plasma.desktop-appletsrc) no cambie nunca.
SYSTEMD_USER_DIR="$HOME/.config/systemd/user"
mkdir -p "$SYSTEMD_USER_DIR/plasma-kwin_wayland.service.d" "$SYSTEMD_USER_DIR/plasma-plasmashell.service.d"
cat > "$SYSTEMD_USER_DIR/plasma-kwin_wayland.service.d/taller-lockscreen.conf" <<'UNIT'
[Service]
Environment=PLASMA_DEFAULT_SHELL=org.taller.facetado
UNIT
cat > "$SYSTEMD_USER_DIR/plasma-plasmashell.service.d/taller-lockscreen.conf" <<'UNIT'
[Service]
Environment=PLASMA_DEFAULT_SHELL=org.kde.plasma.desktop
UNIT
command -v systemctl >/dev/null 2>&1 && systemctl --user daemon-reload >/dev/null 2>&1 || true
info "Pantalla de bloqueo facetada instalada (se activa al volver a iniciar sesión)"

# Iconos vectoriales del Taller (Panda Launcher + Carril Toggle) + lanzador 1-clic
ICON_DIR="$HOME/.local/share/icons/TallerFacetado"
HICOLOR_DIR="$HOME/.local/share/icons/hicolor/scalable/apps"
BIN_DIR="$HOME/.local/bin"
APP_DIR="$HOME/.local/share/applications"
mkdir -p "$ICON_DIR" "$HICOLOR_DIR" "$BIN_DIR" "$APP_DIR"
cp "$BASE_DIR/icons/"*.svg "$ICON_DIR/"
cp "$BASE_DIR/icons/taller-accent-toggle.svg" "$HICOLOR_DIR/"
ln -sf "$ICON_DIR/taller-panda-launcher.svg" "$ICON_DIR/taller-panda-active.svg"
cp "$BASE_DIR/switch-accent.sh" "$BIN_DIR/taller-switch-accent"
cp "$BASE_DIR/scripts/make-plum-kvantum.sh" "$BIN_DIR/make-plum-kvantum.sh"
chmod +x "$BIN_DIR/taller-switch-accent" "$BIN_DIR/make-plum-kvantum.sh"
cp "$BASE_DIR/apps/taller-switch-accent.desktop" "$APP_DIR/"
info "Íconos geométricos Panda + botón 1-clic 'Taller: Alternar Carril' instalados"

# Tema de íconos: carpetas y archivos propios; todo lo demás sale de YAMIS, que
# TallerIcons incluye por enlace (icons/TallerIcons/yamis).
rm -rf "$HOME/.local/share/icons/TallerIcons"
cp -a "$BASE_DIR/icons/TallerIcons" "$HOME/.local/share/icons/"
YAMIS_DIR=""
for d in "$HOME/.local/share/icons" "$HOME/.icons" /usr/share/icons; do
    if [[ -z "$YAMIS_DIR" && -f "$d/yet-another-monochrome-icon-set/index.theme" ]]; then
        YAMIS_DIR="$d/yet-another-monochrome-icon-set"
    fi
done
if [[ -n "$YAMIS_DIR" ]]; then
    ln -sfn "$YAMIS_DIR" "$HOME/.local/share/icons/TallerIcons/yamis"
    info "Tema de íconos instalado: TallerIcons (sigue el color del carril)"
else
    warn "TallerIcons copiado, pero no se activa: necesita el tema YAMIS (yet-another-monochrome-icon-set)."
    muted "Instalalo desde Preferencias del sistema → Iconos → Obtener novedades y volvé a correr este script."
fi

# Cursores minimalistas Taller Facetado (24/32/48 px, Esmeralda + Ciruela)
# Se enlazan también en ~/.icons/ porque plasma-apply-cursortheme/libxcursor busca allí por defecto
rm -rf "$HOME/.local/share/icons/TallerCursor" "$HOME/.local/share/icons/TallerCursorPlum"
cp -a "$BASE_DIR/cursors/TallerCursor" "$HOME/.local/share/icons/"
cp -a "$BASE_DIR/cursors/TallerCursorPlum" "$HOME/.local/share/icons/"
mkdir -p "$HOME/.icons"
ln -sfn "$HOME/.local/share/icons/TallerCursor" "$HOME/.icons/TallerCursor"
ln -sfn "$HOME/.local/share/icons/TallerCursorPlum" "$HOME/.icons/TallerCursorPlum"
info "Cursores minimalistas instalados: TallerCursor + TallerCursorPlum"

# Widgets de escritorio y barra superior (Mercados, Equipo, Panda, Reloj, Música, Clima y Control)
if "$BASE_DIR/scripts/install-widgets.sh" >/dev/null; then
    info "Widgets Taller instalados: Mercados, Equipo, Panda de foco, Reloj, Música, Clima y Centro de control"
    muted "Agregalos en el escritorio o en las 3 islas → Agregar widgets → «Taller · …»"
else
    warn "No se pudieron instalar los widgets (¿falta kpackagetool6?)"
fi

# Atajos por defecto del Centro de control + Script KWin de esquina superior derecha
mkdir -p "$HOME/.config/taller-control" "$HOME/.local/share/kwin/scripts"
if [[ ! -f "$HOME/.config/taller-control/shortcuts.json" ]]; then
    cp "$BASE_DIR/configs/taller-control-shortcuts.json" "$HOME/.config/taller-control/shortcuts.json"
fi
rm -rf "$HOME/.local/share/kwin/scripts/taller-control-edge"
cp -r "$BASE_DIR/kwin/scripts/taller-control-edge" "$HOME/.local/share/kwin/scripts/"
info "Atajos del Centro de control y esquina activa superior derecha instalados"

# 4. Instalar Rofi, Konsole, Fastfetch y Starship
step "4. Instalando perfiles de Rofi, Konsole, Fastfetch y Starship"

# Rofi (buscador centrado con apps predefinidas en ~/.config/rofi/pinned.conf)
mkdir -p "$HOME/.config/rofi" "$HOME/.local/share/kglobalaccel"
backup_file "$HOME/.config/rofi/config.rasi"
sed "s|__HOME__|$HOME|g" "$BASE_DIR/rofi/config.rasi" > "$HOME/.config/rofi/config.rasi"
if [[ ! -f "$HOME/.config/rofi/pinned.conf" ]]; then
    cp "$BASE_DIR/rofi/pinned.conf" "$HOME/.config/rofi/pinned.conf"
fi
cp "$BASE_DIR/scripts/taller-apps-mode" "$BIN_DIR/taller-apps-mode"
cp "$BASE_DIR/scripts/taller-launcher" "$BIN_DIR/taller-launcher"
chmod +x "$BIN_DIR/taller-apps-mode" "$BIN_DIR/taller-launcher"
cp "$BASE_DIR/apps/taller-launcher.desktop" "$APP_DIR/taller-launcher.desktop"
ln -sf "$APP_DIR/taller-launcher.desktop" "$HOME/.local/share/kglobalaccel/taller-launcher.desktop"
info "Rofi centrado + modo apps fijas instalado (~/.config/rofi/pinned.conf)"

# Konsole
mkdir -p "$HOME/.local/share/konsole"
cp "$BASE_DIR/konsole/TallerFacetado.colorscheme" "$HOME/.local/share/konsole/"
cp "$BASE_DIR/konsole/TallerFacetado.profile" "$HOME/.local/share/konsole/"
info "Konsole configurado (esquema + perfil TallerFacetado)"

# Fastfetch
mkdir -p "$HOME/.config/fastfetch"
backup_file "$HOME/.config/fastfetch/config.jsonc"
cp "$BASE_DIR/fastfetch/config.jsonc" "$HOME/.config/fastfetch/config.jsonc"
cp "$BASE_DIR/fastfetch/panda-emblem.png" "$HOME/.config/fastfetch/"
cp "$BASE_DIR/fastfetch/panda-emblem-plum.png" "$HOME/.config/fastfetch/"
info "Fastfetch configurado con emblema geométrico Panda (~/.config/fastfetch/)"

# Starship (opcional para no pisar prompt existente sin permiso)
if ask_yn "¿Aplicar el preset Taller Facetado para Starship (~/.config/starship.toml)?" "Y"; then
    mkdir -p "$HOME/.config"
    backup_file "$HOME/.config/starship.toml"
    cp "$BASE_DIR/starship/starship.toml" "$HOME/.config/starship.toml"
    info "Starship configurado (~/.config/starship.toml)"
fi

# 5. Aplicar el tema automáticamente en KDE Plasma 6
step "5. Aplicando tema en KDE Plasma 6"

if command -v plasma-apply-colorscheme >/dev/null 2>&1; then
    # Si TallerFacetado ya estaba activo, KDE no relee el archivo: pasar por el otro
    # carril obliga a copiar los colores nuevos a kdeglobals.
    plasma-apply-colorscheme TallerPlum >/dev/null 2>&1 || true
    plasma-apply-colorscheme TallerFacetado && info "Color scheme activo: TallerFacetado"
fi

if command -v plasma-apply-desktoptheme >/dev/null 2>&1; then
    plasma-apply-desktoptheme TallerPlasma && info "Plasma Desktop Theme activo: TallerPlasma"
fi

if command -v plasma-apply-cursortheme >/dev/null 2>&1; then
    plasma-apply-cursortheme TallerCursor && info "Cursor minimalista activo: TallerCursor"
elif command -v kwriteconfig6 >/dev/null 2>&1; then
    kwriteconfig6 --file kcminputrc --group Mouse --key cursorTheme TallerCursor
    info "Cursor minimalista configurado en kcminputrc: TallerCursor"
fi

if command -v kvantummanager >/dev/null 2>&1; then
    kvantummanager --set TallerKvantum >/dev/null 2>&1 || true
    if command -v kwriteconfig6 >/dev/null 2>&1; then
        kwriteconfig6 --file "$KVANTUM_DIR/kvantum.kvconfig" --group Applications --key TallerDolphinPlum --delete ""
        kwriteconfig6 --file "$KVANTUM_DIR/kvantum.kvconfig" --group Applications --key TallerDolphin dolphin
    fi
    info "Kvantum activo: TallerKvantum (Dolphin: TallerDolphin)"
fi

if [[ -n "$YAMIS_DIR" ]]; then
    if [[ -x /usr/lib/plasma-changeicons ]]; then
        /usr/lib/plasma-changeicons TallerIcons >/dev/null 2>&1 || true
    elif command -v kwriteconfig6 >/dev/null 2>&1; then
        kwriteconfig6 --file kdeglobals --group Icons --key Theme TallerIcons
    fi
    info "Tema de íconos activo: TallerIcons"
fi

if command -v kwriteconfig6 >/dev/null 2>&1; then
    # Estilo de aplicaciones = kvantum
    kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle kvantum
    # Decoración de ventanas = Aurorae TallerDeco
    # (motor v2 si está; al actualizar, pasar por Breeze hace que KWin relea los SVG)
    AURORAE_LIB="org.kde.kwin.aurorae"
    [[ -f /usr/lib/qt6/plugins/org.kde.kdecoration3/org.kde.kwin.aurorae.v2.so ]] && AURORAE_LIB="org.kde.kwin.aurorae.v2"
    if command -v qdbus6 >/dev/null 2>&1; then
        kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key library org.kde.breeze
        kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme Breeze
        qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
        sleep 1
    fi
    kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key library "$AURORAE_LIB"
    kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme __aurorae__svg__TallerDeco
    kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnLeft ""
    kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnRight "IAX"
    # Borde mínimo: el marco lo dibuja TallerDeco y no queda costura junto a la barra
    kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key BorderSizeAuto false
    kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key BorderSize Tiny
    # Dolphin: barra de estado completa con tamaño de íconos y espacio libre
    kwriteconfig6 --file dolphinrc --group General --key ShowStatusBar FullWidth
    kwriteconfig6 --file dolphinrc --group General --key ShowZoomSlider true
    # Tipografías: Archivo para UI + JetBrainsMono para código/terminal
    kwriteconfig6 --file kdeglobals --group General --key font "Archivo,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
    kwriteconfig6 --file kdeglobals --group General --key menuFont "Archivo,10,-1,5,500,0,0,0,0,0,0,0,0,0,0,1"
    kwriteconfig6 --file kdeglobals --group General --key toolBarFont "Archivo,10,-1,5,500,0,0,0,0,0,0,0,0,0,0,1"
    kwriteconfig6 --file kdeglobals --group General --key fixed "JetBrainsMono Nerd Font,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
    kwriteconfig6 --file kdeglobals --group WM --key activeFont "Archivo,10,-1,5,600,0,0,0,0,0,0,0,0,0,0,1"
    # Script KWin: esquina superior derecha abre el Centro de control
    kwriteconfig6 --file kwinrc --group Plugins --key taller-control-edgeEnabled true
    # Perfil por defecto de Konsole
    kwriteconfig6 --file konsolerc --group "Desktop Entry" --key DefaultProfile "TallerFacetado.profile"
    info "KWin (TallerDeco), widgetStyle (kvantum) y tipografías aplicadas via kwriteconfig6"
fi

# Aplicar wallpaper elegido (versión progressive top-blur para la barra superior transparente)
if [[ "$WALLPAPER_CHOICE" == "panda" ]]; then
    SELECTED_WALL="$WALLPAPER_DIR/taller-panda-studio-topblur.png"
else
    SELECTED_WALL="$WALLPAPER_DIR/taller-obsidian-topblur.png"
fi

if command -v plasma-apply-wallpaperimage >/dev/null 2>&1 && [[ -f "$SELECTED_WALL" ]]; then
    plasma-apply-wallpaperimage "$SELECTED_WALL" && info "Wallpaper aplicado: $(basename "$SELECTED_WALL")"
fi

# La pantalla de bloqueo usa el mismo fondo, sin el top-blur (ahí no hay barra).
LOCK_WALL="${SELECTED_WALL%-topblur.png}.jpg"
if command -v kwriteconfig6 >/dev/null 2>&1 && [[ -f "$LOCK_WALL" ]]; then
    kwriteconfig6 --file kscreenlockerrc --group Greeter --key WallpaperPlugin org.kde.image
    kwriteconfig6 --file kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.image --group General --key Image "file://$LOCK_WALL"
    kwriteconfig6 --file kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.image --group General --key PreviewImage "file://$LOCK_WALL"
    info "Fondo de la pantalla de bloqueo: $(basename "$LOCK_WALL")"
fi

# Recargar KWin y caché de aplicaciones sin cerrar sesión
if command -v qdbus6 >/dev/null 2>&1; then
    qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
    info "KWin recargado."
fi
command -v kbuildsycoca6 >/dev/null 2>&1 && kbuildsycoca6 --noincremental >/dev/null 2>&1 || true

# 6. Extras opcionales para CachyOS (Krohnkite Plasma 6 + Better Blur)
step "6. Extras recomendados para Plasma 6 (Krohnkite Tiling + Better Blur)"

if [[ -n "$AUR_HELPER" ]]; then
    if ask_yn "¿Instalar Better Blur (kwin-effects-forceblur) vía $AUR_HELPER para vidrio translúcido en ventanas?" "N"; then
        "$AUR_HELPER" -S --needed kwin-effects-forceblur || warn "Podés instalarlo manualmente luego con: $AUR_HELPER -S kwin-effects-forceblur"
    fi
    if ask_yn "¿Instalar Krohnkite (tiling dinámico para Plasma 6) vía $AUR_HELPER?" "N"; then
        "$AUR_HELPER" -S --needed kwin-scripts-krohnkite || warn "Podés instalarlo desde Preferencias del sistema → Scripts de KWin → Obtener nuevos"
    fi
else
    muted "No se detectó paru/yay; podés instalar kwin-effects-forceblur y krohnkite desde Preferencias del sistema."
fi

echo ""
echo -e "${C_EMERALD}════════════════════════════════════════════════════════════${C_RESET}"
echo -e "  ${C_CREAM}Taller Facetado instalado correctamente en CachyOS KDE${C_RESET}"
echo -e "${C_EMERALD}════════════════════════════════════════════════════════════${C_RESET}"
echo -e "  ${C_EMERALD}◆${C_RESET} Cambiar acento rápido: ${C_CREAM}./switch-accent.sh emerald${C_RESET} | ${C_PLUM}./switch-accent.sh plum${C_RESET}"
echo -e "  ${C_EMERALD}◆${C_RESET} Guía de barra superior + dock flotante: ${C_CREAM}configs/panel-layout-guide.md${C_RESET}"
echo -e "  ${C_EMERALD}◆${C_RESET} Selector animado del dock: ${C_CREAM}./scripts/apply-dock-selector.sh${C_RESET}"
echo -e "  ${C_EMERALD}◆${C_RESET} Clases para Better Blur: ${C_CREAM}configs/better-blur-classes.txt${C_RESET}"
echo -e "  ${C_MUSTARD}◇${C_RESET} Tip: si algún icono/ventana no refresca al instante, cerrá sesión y volvé a entrar."
