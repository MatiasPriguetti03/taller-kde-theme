# Layout Moderno: Barra Superior Translúcida + Dock Flotante Inferior

Este tema está pensado para el layout moderno en **KDE Plasma 6 (CachyOS / Wayland)**:

## 1. Barra Superior Translúcida (28–30 px)
1. Clic derecho en el panel superior → **Mostrar configuración del panel**:
   - **Altura**: `28 px` (o `30 px`)
   - **Ancho**: `Llenar ancho`
   - **Flotante**: `Desactivado` (pegada al borde superior sobre el degradado `*-topblur.png`)
   - **Opacidad**: `Translúcida`
2. **Widgets recomendados (izquierda → centro → derecha)**:
   - **Izquierda**: Menú de aplicaciones (ícono personalizado `panda-emblem.png` o CachyOS minimalista) + **Menú Global** (`Global Menu`)
   - **Centro**: **Reloj digital** con formato `ddd d MMM  ◆  HH:mm` en fuente `Archivo SemiBold` (o `JetBrainsMono Nerd Font`)
   - **Derecha**: Bandeja del sistema (`System Tray`) compacta + indicador de audio/red/batería minimalista.
3. **Panel Colorizer (opcional, para 100% transparencia estilo Mystical Blue)**:
   - Instalá el widget **Panel Colorizer** desde *Obtener nuevos elementos gráficos*.
   - En *Appearance → Native Panel*, desactivá **Background** y dejá que el wallpaper `taller-obsidian-topblur.png` haga el progressive blur nativo sin costo de GPU.

## 2. Dock Flotante Inferior Minimalista (46 px)
1. Clic derecho en el escritorio → **Añadir panel → Panel vacío** (abajo):
   - **Posición**: Abajo, centrado
   - **Ancho**: `Ajustar al contenido` (`Fit content`)
   - **Altura**: `46 px`
   - **Flotante**: `Activado`
   - **Visibilidad**: `Esquivar ventanas` (`Dodge windows`)
   - **Opacidad**: `Translúcida` (usa el estilo obsidiana + borde filete de `TallerPlasma`)
2. **Widgets dentro del dock**:
   - **Gestor de tareas solo íconos** (`Icons-Only Task Manager`) con apps fijadas: Dolphin, Terminal (Konsole), Navegador, Editor/IDE, Rofi/Launcher, Preferencias.
   - Separador sutil + Papelera o Acceso rápido a carpetas del taller.

## 3. Tiling Dinámico (Krohnkite para Plasma 6)
- Activá **Krohnkite** en *Preferencias del sistema → Gestión de ventanas → Scripts de KWin*.
- Recomendación de gaps: `Inner gap: 10 px`, `Outer gap: 10 px` (para que respiren el dock flotante y el bisel de `TallerDeco`).

## 4. Better Blur (`kwin-effects-forceblur`)
- Activá **Better Blur** en *Preferencias del sistema → Gestión de ventanas → Efectos de escritorio*.
- Copiá la lista de clases de `configs/better-blur-classes.txt` dentro de *Force Blur → Window classes*.
- Blur strength recomendado: `10–12`, Noise: `1` (textura mineral sutil).
