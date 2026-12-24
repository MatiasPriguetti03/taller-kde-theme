# Taller Facetado — KDE Plasma 6 Theme (CachyOS)

Identidad visual moderna para **KDE Plasma 6 en CachyOS**, nacida del sistema de diseño **"El taller facetado"** de [Panda Designs](https://github.com/MatiasPriguetti03/panda-designs) e inspirada en la estética translúcida minimalista de [Mystical Blue Theme](https://github.com/juxtopposed/Mystical-Blue-Theme).

> **Geometría:** biseles a 45° arriba-izquierda y abajo-derecha, rombos (`◆`) y cantos de 1 px con luz desde arriba a la izquierda. Lo activo lleva una *faceta encendida* en el bisel.  
> **Paleta:** obsidiana mineral (`#0e1211` hueco / `#1a201d` ventana / `#28302c` relieve), verde esmeralda (`#47714f` relleno / `#7dbb90` encendido), ciruela (`#a33d7c` / `#e285bf`), mostaza (`#e2b13c`) y papel crema (`#eef0ec` / `#f5eddb`).  
> **Tipografía:** **Archivo** (interfaz y títulos de ventana) + **JetBrainsMono Nerd Font** (terminal y datos).

---

## Instalación rápida en CachyOS KDE

```bash
git clone https://github.com/MatiasPriguetti03/taller-kde-theme.git
cd taller-kde-theme
chmod +x install.sh switch-accent.sh
./install.sh
```

Opciones útiles:
- `./install.sh --yes` → instala dependencias y aplica todo automáticamente.
- `./install.sh --panda` → aplica el wallpaper escultórico del Panda geométrico (por defecto usa `taller-obsidian-topblur.png`).
- `./install.sh --skip-deps` → instala y aplica solo los archivos del tema sin tocar `pacman`.

---

## Dos carriles de color (Esmeralda y Ciruela)

Igual que el sistema de diseño del taller, podés alternar en un segundo entre el modo **Esmeralda** (construcción/foco) y el modo **Ciruela** (creativo / "A tu manera"):

```bash
./switch-accent.sh emerald
./switch-accent.sh plum
./switch-accent.sh toggle   # alterna automáticamente (también disponible como botón 1-clic en el dock)
```

El cambio alcanza al esquema de color, al panel y los widgets de Plasma (el tema `TallerPlasma` hereda el esquema activo), a Kvantum (`TallerKvantum` / `TallerKvantumPlum`, que el instalador genera con `scripts/make-plum-kvantum.sh`), al cursor (`TallerCursor` / `TallerCursorPlum`), al ícono Panda de la barra superior, a Rofi y a Fastfetch. Las apps que ya estaban abiertas toman el nuevo Kvantum al reabrirlas. La decoración de ventanas no cambia: maximizar en esmeralda y cerrar en ciruela son la firma del panda en los dos carriles.

---

## Qué incluye este paquete

| Componente | Ubicación en el repo | Destino en tu CachyOS |
|---|---|---|
| **Esquemas de color KDE** | `colors/TallerFacetado.colors` y `TallerPlum.colors` | `~/.local/share/color-schemes/` |
| **Decoración de ventanas (Aurorae)** | `aurorae/TallerDeco/` (`dist/TallerDeco.tar.gz`) | `~/.local/share/aurorae/themes/` |
| **Plasma Desktop Theme (biselado + rombos)** | `plasma/TallerPlasma/` (`dist/TallerPlasma.tar.gz`) | `~/.local/share/plasma/desktoptheme/` |
| **Kvantum Glassmorphism** | `kvantum/TallerKvantum/` (`dist/TallerKvantum.tar.gz`) + `TallerKvantumPlum` | `~/.config/Kvantum/` |
| **Kvantum para Dolphin** | lo genera `scripts/make-plum-kvantum.sh` | `~/.config/Kvantum/TallerDolphin{,Plum}/` |
| **Tema de íconos (carpetas y archivos)** | `icons/TallerIcons/` | `~/.local/share/icons/TallerIcons/` |
| **Cursores minimalistas (24/32/48 px + animación)** | `cursors/TallerCursor/` y `TallerCursorPlum/` (`dist/`) | `~/.local/share/icons/` |
| **Íconos vectoriales Panda + Switcher 1-clic** | `icons/taller-*.svg` + `apps/taller-switch-accent.desktop` | `~/.local/share/icons/TallerFacetado/` y `applications/` |
| **Presets Barra 3 Islas + Placa Dock** | `configs/panel-colorizer-{topbar,dock}.json` | Panel Colorizer + `configs/panel-layout-guide.md` |
| **Rofi Launcher** | `rofi/config.rasi` | `~/.config/rofi/` |
| **Konsole** | `konsole/TallerFacetado.{colorscheme,profile}` | `~/.local/share/konsole/` |
| **Fastfetch (con emblema Panda)** | `fastfetch/config.jsonc` + `panda-emblem*.png` | `~/.config/fastfetch/` |
| **Starship Prompt** | `starship/starship.toml` | `~/.config/starship.toml` |
| **Pantalla de bloqueo facetada** | `shells/org.taller.facetado/` | `~/.local/share/plasma/shells/` + drop-ins en `~/.config/systemd/user/` |
| **Wallpapers 16:9 + TopBlur** | `wallpapers/` | `~/.local/share/wallpapers/TallerFacetado/` |
| **Widgets de escritorio facetados** | `plasmoids/taller-{mercados,equipo,panda,reloj}/` | `~/.local/share/plasma/plasmoids/` (con `scripts/install-widgets.sh`) |
| **Script Progressive Blur** | `scripts/apply-progressive-blur.py` | Procesa cualquier wallpaper futuro para barra transparente |

---

## Modificar el estilo

Los controles, el tema de Plasma, la decoración y los íconos salen de un solo script con la paleta y la geometría arriba de todo:

```bash
python3 scripts/build-tallado.py                 # regenera todo (requiere python-lxml)
python3 scripts/build-tallado.py icons plasma    # o solo una parte: kvantum, plasma, deco, icons
./scripts/build-dist.sh                          # rehace los .tar.gz de dist/
```

Dolphin usa su propia variante de Kvantum (Lugares hundido, archivos al frente). Los íconos siguen el esquema de color activo, así que un mismo tema sirve para los dos carriles.

---

## Pantalla de bloqueo

Reloj fino en Archivo con kicker `◆ SESIÓN BLOQUEADA` y fecha bajo un filete con rombo; al mover el mouse o tocar una tecla, el fondo se desenfoca bajo un velo de obsidiana, el reloj sube y aparece la placa biselada (avatar recortado a 45°, campo de contraseña biselado, botón y faceta con el acento del carril, acciones en mono). Sigue sola al carril Esmeralda o Ciruela y usa el mismo wallpaper del escritorio.

En Plasma 6 el bloqueador toma su diseño del *paquete de shell*, no del tema global. Por eso el instalador agrega un shell mínimo (`org.taller.facetado`) que solo trae `lockscreen/` y hereda todo lo demás, y se lo asigna **solo al bloqueador** con un drop-in de systemd para KWin (`PLASMA_DEFAULT_SHELL`). Otro drop-in deja a plasmashell fijado en `org.kde.plasma.desktop`, así tu escritorio y su layout no cambian. Se activa al volver a iniciar sesión.

Probarla sin bloquear la sesión (se cierra sola a los 15 s):

```bash
PLASMA_DEFAULT_SHELL=org.taller.facetado timeout 15 /usr/lib/kscreenlocker_greet --testing
```

Para volver a la de Plasma: borrá `~/.config/systemd/user/plasma-{kwin_wayland,plasmashell}.service.d/taller-lockscreen.conf` y volvé a iniciar sesión.

---

## Widgets de escritorio

Cuatro plasmoides nativos de Plasma 6 con la misma tarjeta biselada del tema (esquinas a 45°, una faceta de acento y verde/ciruela para bien/alerta):

| Widget | Qué muestra | Datos |
|---|---|---|
| **Taller · Mercados** | Cripto y ETFs con gráficas en tiempo real (1D · 1S · 1M · 6M · 1A), valor de tu cartera, variación del día, ganancia total y una línea con tu precio promedio de compra | Binance (WebSocket, sin clave) y Yahoo Finance |
| **Taller · Equipo** | CPU y GPU en indicadores hexagonales, temperaturas, RAM, VRAM, consumo y ventilador de la GPU | Sensores de Plasma (`ksystemstats`) |
| **Taller · Panda de foco** | Pomodoro: cada bloque terminado enciende facetas del panda de Panda Designs; con 8 bloques queda completo | Local, con aviso por `notify-send` |
| **Taller · Reloj y agenda** | Hora, fecha y tus próximos eventos con cuenta regresiva | Dirección secreta iCal de Google Calendar (u otro `.ics`) |

```bash
./scripts/install-widgets.sh            # instala o actualiza los cuatro
./scripts/install-widgets.sh --restart  # además reinicia plasmashell para cargar la versión nueva
```

Después: clic derecho en el escritorio → **Agregar widgets** → «Taller · …». Cada uno se configura con clic derecho → **Configurar**:

- **Mercados:** símbolos de cripto (pares contra USDT) y de ETFs/acciones, y tus tenencias con el formato `BTC=0.05@2400; SPY=3` (cantidad y, opcional, US$ invertidos). Las tenencias quedan solo en la configuración local de Plasma.
- **Reloj y agenda:** pegá la *Dirección secreta en formato iCal* de tu calendario (Google Calendar → Configuración → tu calendario → Integrar el calendario). No uses la dirección pública: solo funciona con calendarios públicos.
- **Panda de foco:** duración de los bloques y de los descansos.

---

## Layout recomendado (Barra en 3 Islas + Placa Dock + Mouse/Tiling)

Seguí la guía en [`configs/panel-layout-guide.md`](configs/panel-layout-guide.md) para dejar:
1. **Barra superior en 3 islas nativas biseladas (34 px):** 3 paneles superiores flotantes (`Izquierda`, `Centro`, `Derecha`, *Ajustar al contenido*) que usan directamente los biseles a 45° y el borde dinámico de `TallerPlasma` (sin depender de plugins externos): Panda + `TALLER` + Menú Global · Paginador + Reloj `ddd d MMM ◆ HH:mm` · Bandeja del sistema. *(Alternativa con un solo panel: presets `configs/panel-colorizer-*.json` con Panel Colorizer).*
2. **Dock flotante "Placa del Taller" (56 px):** usa el fondo biselado a 45° de `TallerPlasma` (incluye variantes `translucent/` y `solid/` para evitar el fallback a Breeze en Plasma 6), indicadores de tarea limpios en `tasks.svgz` (una barra a 45°: corta para las apps abiertas, larga y con el acento del carril para la activa), selector animado opcional (`./scripts/apply-dock-selector.sh`), botón 1-clic `◈` de cambio de carril y *Dodge Windows*.
3. **Better Blur (`kwin-effects-forceblur` / `better-blur-dx`)** usando la lista de clases de [`configs/better-blur-classes.txt`](configs/better-blur-classes.txt).
4. **Organización de ventanas:** ventanas flotantes con mouse usando las zonas nativas de Plasma 6 (`Shift + arrastrar`, editables con `Meta+T`), o **Krohnkite** en *Scripts de KWin* con gaps de `10 px` si preferís tiling dinámico por teclado.
5. **Íconos:** `TallerIcons` trae carpetas y archivos propios y toma el resto de [YAMIS (Yet Another Monochrome Icon Set)](https://store.kde.org/p/2105677), que tiene que estar instalado: sin él, el instalador copia el tema pero no lo activa.

---

## Crear tu propio wallpaper con progressive blur

```bash
python3 scripts/apply-progressive-blur.py mi-fondo.jpg mi-fondo-topblur.png
```

El radio del blur escala con el ancho de la imagen, así que el resultado se ve igual en 1080p que en 4K. Los wallpapers incluidos miden 1344×756: para pantallas 1440p o 4K conviene re-exportarlos desde el original a 3840×2160 y regenerar los `-topblur.png` con este script.

---

## Créditos

- Identidad visual, paleta y geometría: **Matías Priguetti — Panda Designs ("El taller facetado")**.
- Estructura base de Kvantum/Plasma inspirada en [juxtopposed/Mystical-Blue-Theme](https://github.com/juxtopposed/Mystical-Blue-Theme) y No Man's Sky Kvantum (Patrik Wyde).
