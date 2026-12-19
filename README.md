# Taller Facetado — KDE Plasma 6 Theme (CachyOS)

Identidad visual moderna para **KDE Plasma 6 en CachyOS**, nacida del sistema de diseño **"El taller facetado"** de [Panda Designs](https://github.com/MatiasPriguetti03/panda-designs) e inspirada en la estética translúcida minimalista de [Mystical Blue Theme](https://github.com/juxtopposed/Mystical-Blue-Theme).

> **Geometría:** biseles a 45°, rombos (`◆`) y filetes de 1 px.  
> **Paleta:** obsidiana mineral (`#0d0f0e` / `#161a18`), verde esmeralda (`#4f7b5c` / `#68a078`), ciruela (`#a33d7c` / `#c4569a`), mostaza (`#e2b13c`) y papel crema (`#eef0ec` / `#f5eddb`).  
> **Tipografía:** **Archivo** (interfaz) + **JetBrainsMono Nerd Font** (terminal, barra y títulos).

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
```

---

## Qué incluye este paquete

| Componente | Ubicación en el repo | Destino en tu CachyOS |
|---|---|---|
| **Esquemas de color KDE** | `colors/TallerFacetado.colors` y `TallerPlum.colors` | `~/.local/share/color-schemes/` |
| **Decoración de ventanas (Aurorae)** | `aurorae/TallerDeco/` (`dist/TallerDeco.tar.gz`) | `~/.local/share/aurorae/themes/` |
| **Plasma Desktop Theme** | `plasma/TallerPlasma/` (`dist/TallerPlasma.tar.gz`) | `~/.local/share/plasma/desktoptheme/` |
| **Kvantum Glassmorphism** | `kvantum/TallerKvantum/` (`dist/TallerKvantum.tar.gz`) | `~/.config/Kvantum/` |
| **Rofi Launcher** | `rofi/config.rasi` | `~/.config/rofi/` |
| **Konsole** | `konsole/TallerFacetado.{colorscheme,profile}` | `~/.local/share/konsole/` |
| **Fastfetch (con emblema Panda)** | `fastfetch/config.jsonc` + `panda-emblem*.png` | `~/.config/fastfetch/` |
| **Starship Prompt** | `starship/starship.toml` | `~/.config/starship.toml` |
| **Wallpapers 16:9 + TopBlur** | `wallpapers/` | `~/.local/share/wallpapers/TallerFacetado/` |
| **Script Progressive Blur** | `scripts/apply-progressive-blur.py` | Procesa cualquier wallpaper futuro para barra transparente |

---

## Layout recomendado (Barra superior + Dock flotante + Krohnkite)

Seguí la guía corta en [`configs/panel-layout-guide.md`](configs/panel-layout-guide.md) para dejar:
1. **Barra superior translúcida (28–30 px)** con Menú Global, reloj centrado y bandeja minimalista (aprovechando el *progressive blur* ya horneado en `*-topblur.png`).
2. **Dock flotante inferior (46 px)** con `Icons-Only Task Manager` y *Dodge Windows*.
3. **Better Blur (`kwin-effects-forceblur`)** usando la lista de clases de [`configs/better-blur-classes.txt`](configs/better-blur-classes.txt).
4. **Krohnkite** activado en *Scripts de KWin* con gaps de `10 px` para tiling dinámico.
5. **Íconos monocromáticos**: [YAMIS (Yet Another Monochrome Icon Set)](https://store.kde.org/p/2105677).

---

## Crear tu propio wallpaper con progressive blur

```bash
python3 scripts/apply-progressive-blur.py mi-fondo.jpg mi-fondo-topblur.png
```

---

## Créditos

- Identidad visual, paleta y geometría: **Matías Priguetti — Panda Designs ("El taller facetado")**.
- Estructura base de Kvantum/Plasma inspirada en [juxtopposed/Mystical-Blue-Theme](https://github.com/juxtopposed/Mystical-Blue-Theme) y No Man's Sky Kvantum (Patrik Wyde).
