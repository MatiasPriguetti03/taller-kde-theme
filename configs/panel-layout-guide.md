# Barra Superior y Dock — Identidad "Taller Facetado" (CachyOS KDE Plasma 6)

Para que la barra superior y el dock no se vean genéricos sino parte directa del sistema de **Panda Designs** (*biseles a 45°, rombos `◆`, filetes de 1 px y doble carril Esmeralda/Ciruela*), `TallerPlasma` ya trae biseles reales en `panel-background.svgz`, popups con filete de acento en `dialogs/background.svgz` e indicadores rombo en `tasks.svgz`.

---

## 1. Barra Superior — "Cabecera en 3 Islas" (30 px)

En lugar de una tira plana genérica de punta a punta, dividila en **3 cápsulas flotantes** separadas por espaciadores:

- **Isla Izquierda (Marca + Contexto):**
  - **Lanzador de aplicaciones** con tu ícono vectorial geométrico: `~/.local/share/icons/TallerFacetado/taller-panda-active.svg` (cambia automáticamente entre facetas esmeralda y ciruela al usar `switch-accent.sh`).
  - **Menú Global** (`Global Menu`) o título de ventana activa en `JetBrainsMono Nerd Font`.
- **Isla Central (Placa Horaria + Escritorios):**
  - **Paginador de escritorios** (`Pager`) compacto.
  - **Reloj digital** con formato personalizado: `ddd d MMM  ◆  HH:mm` en `Archivo SemiBold`.
- **Isla Derecha (Telemetría + Bandeja):**
  - Monitor compacto CPU/RAM + **Bandeja del sistema** (`System Tray`).
  - Botón 1-clic **Taller: Alternar Carril** (icono `◈`, alterna Esmeralda ↔ Ciruela).

### Cómo activarla en 30 segundos
1. En el panel superior: clic derecho → **Mostrar configuración del panel** → Altura `30 px`, Flotante `Desactivado` (o `Activado` si usás las 3 islas).
2. Instalá **Panel Colorizer** desde *Obtener nuevos elementos gráficos* y aplicá los valores de [`configs/panel-colorizer-topbar.json`](panel-colorizer-topbar.json):
   - Desactivá el fondo nativo del panel para que cada grupo de widgets flote como **isla obsidiana translúcida con filete `#39413d` de 1 px** y borde activo al pasar el puntero en el color del carril.
   - Si preferís no instalar Panel Colorizer, dejá el fondo nativo de `TallerPlasma` (ya aplica obsidiana translúcida + filete inferior de 1 px con acento dinámico sobre el `*-topblur.png`).

---

## 2. Dock Flotante — "Placa del Taller" (48 px)

El dock abandona por completo el rectángulo redondeado genérico: **usa directamente el `panel-background.svgz` biselado de `TallerPlasma`**, que corta a 45° las esquinas arriba-izquierda y abajo-derecha (exactamente como las ventanas `TallerDeco`), dibuja un filete superior en tu color de acento y usa **rombos (`◆` / `◇`)** en `tasks.svgz` para las apps activas y abiertas.

1. Clic derecho en el escritorio → **Añadir panel → Panel vacío** (Abajo):
   - **Alineación**: Centro · **Ancho**: `Ajustar al contenido` (`Fit content`)
   - **Altura**: `48 px` · **Flotante**: `Activado`
   - **Visibilidad**: `Esquivar ventanas` (`Dodge windows`)
   - **Opacidad**: `Translúcida` (dejar el fondo nativo de `TallerPlasma` activo — **no** taparlo con bordes redondeados).
2. **Estructura en 3 zonas con separadores de margen:**
   - **Zona 1 — Taller y Dev:** `Icons-Only Task Manager` (Dolphin, Konsole, Zen/Navegador, IDE, Bambu Studio / diseño).
   - **Separador** (`Margins Separator`).
   - **Zona 2 — Acción rápida:** Lanzador **Rofi** + **Taller: Alternar Carril** (`taller-switch-accent.desktop`, ícono `◈` que cambia todo el escritorio entre Esmeralda y Ciruela con un clic).
   - **Zona 3 — Utilidades:** Papelera o acceso directo a tu carpeta de proyectos.

---

## 3. Tiling y Vidrio (Krohnkite + Better Blur)
- **Krohnkite (Plasma 6):** *Preferencias del sistema → Scripts de KWin* → gaps `10 px` (deja respirar los biseles a 45° de `TallerDeco` y el dock flotante).
- **Better Blur (`kwin-effects-forceblur`):** pegá las clases de [`configs/better-blur-classes.txt`](better-blur-classes.txt). Blur `10–12`, ruido `1`.
- **Íconos monocromáticos:** **YAMIS (Yet Another Monochrome Icon Set)** para que el contraste de los rombos de acento destaque limpio.
