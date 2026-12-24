# Barra Superior y Dock — Identidad "Taller Facetado" (CachyOS KDE Plasma 6)

Para que la barra superior y el dock no se vean genéricos sino parte directa del sistema de **Panda Designs** (*biseles a 45°, rombos `◆`, filetes de 1 px y doble carril Esmeralda/Ciruela*), `TallerPlasma` ya trae biseles reales en `panel-background.svgz`, popups con filete de acento en `dialogs/background.svgz` e indicadores de tarea limpios (barra a 45° sin cajas) en `tasks.svgz`.

---

## 1. Barra Superior — "Cabecera en 3 Islas" (34 px)

Para lograr **biseles reales a 45° y borde dinámico de 1 px (Esmeralda / Ciruela)** en las 3 islas sin depender de plugins externos, la forma recomendada en **KDE Plasma 6** es crear **3 paneles superiores flotantes separados** con `Ajustar al contenido` (`Fit content`), altura `34 px` y `Flotante: Activado`:

- **Isla Izquierda (Alineación: Izquierda):**
  - **Taller · Vista general** (`org.taller.vista`): botón minimalista solo con el ícono vectorial del panda (sin etiqueta ni recuadro, con micro-animación al pasar el cursor y cambio automático entre Esmeralda/Ciruela) que abre la Vista general de ventanas (`Overview`). El buscador de apps centrado (Rofi con apps fijas en `~/.config/rofi/pinned.conf`, sin blur de fondo) se abre directamente con la tecla `Meta` (Windows).
  - **Taller · Música** (`org.taller.musica`): reproductor global MPRIS con visualizador de barras (`cava` o fallback real en PipeWire) que aparece solo cuando hay reproducción activa.
- **Isla Central (Alineación: Centro):**
  - **Taller · Clima** (`org.taller.clima`): ícono + temperatura actual y pronóstico extendido al pasar el mouse o hacer clic.
  - **Reloj digital** con formato personalizado: `ddd d MMM  ◆  HH:mm` en `Archivo SemiBold` (`10 pt`).
  - **Notificaciones** (`org.kde.plasma.notifications`): campana / No Molestar en el extremo de la isla central.
- **Isla Derecha (Alineación: Derecha):**
  - **Bandeja del sistema** (`System Tray`) colapsada a una flechita discreta (todos los íconos de apps en segundo plano como Discord/Steam/Claude/portapapeles quedan ocultos hasta hacer clic).
  - **Taller · Centro de control** (`org.taller.control`): botón minimalista de switches (con micro-animación, rueda de volumen y badge de micrófono solo cuando está en uso/muteado) que despliega un panel modular sin scroll con toggles (Wi-Fi/Ethernet, Bluetooth con lista y batería, No Molestar, Caffeine), Audio/Salidas/Micrófono, Brillo + Luz nocturna, atajos editables (`~/.config/taller-control/shortcuts.json`), teclado `US`/`ES`, Bloquear y botón protagonista **APAGAR**. También se abre automáticamente llevando el cursor a la esquina superior derecha mediante el script de KWin `taller-control-edge` (o con `Meta+Shift+C`).

> **Islas pegadas (ventana maximizada):** al tocar una ventana, Plasma deja de hacer flotar los paneles, los vuelve opacos y les saca el borde que toca la pantalla. En ese estado se dibujan con `solid/widgets/panel-background.svgz`, que corta a 45° las esquinas que miran al contenido: las dos de abajo en la isla central, la de abajo a la derecha en la izquierda y la de abajo a la izquierda en la derecha. Las islas flotantes siguen usando el bisel diagonal (arriba a la izquierda y abajo a la derecha) de `widgets/` y `translucent/widgets/`.

> **Nota técnica (Plasma 6):** `TallerPlasma` incluye `panel-background.svgz`, `tasks.svgz` y `dialogs/background.svgz` dentro de `widgets/`, `translucent/widgets/` y `solid/widgets/` para evitar que Plasma 6 haga fallback al estilo redondeado de Breeze en paneles translúcidos. Además, las sombras de esquina se limpiaron para eliminar artefactos cuadrados y costuras internas en las esquinas de `10×10`.

### Alternativa con un solo panel (Panel Colorizer)
Si preferís un único panel superior continuo simulando 3 islas rectangulares, podés usar **Panel Colorizer** con [`configs/panel-colorizer-topbar.json`](panel-colorizer-topbar.json) (requiere el paquete compilado con plugin C++ en Plasma 6).

---

## 2. Dock Flotante — "Placa del Taller" (56 px)

El dock abandona por completo el rectángulo redondeado genérico: **usa directamente el `panel-background.svgz` biselado de `TallerPlasma`**, que corta a 45° las esquinas arriba-izquierda y abajo-derecha (exactamente como las ventanas `TallerDeco`), tiene cantos neutros de `1 px` y en `tasks.svgz` reserva el acento para la app activa:
- **App con foco:** barra larga a 45° con el acento del carril (`ButtonHover`: `#7dbb90` / `#e285bf`).
- **App abierta sin foco:** barra corta papel; con varias ventanas suma marcas a los lados.
- **Hover:** fondo papel muy leve en toda la sección, sin cambiar la barra.
- **Minimizada:** la misma barra corta, atenuada.
- **Atención:** barra en mostaza (`#e2b13c`).

**Selector animado (opcional):** el widget invisible **Taller · Selector del dock** hace que la barra viaje de una app a otra, muestra un segmento por ventana (hasta 3), atenúa el ícono de las minimizadas y hace latir tres veces la que pide atención. Con el dock ya armado:

```bash
./scripts/apply-dock-selector.sh            # lo agrega (guarda un respaldo de los paneles)
./scripts/apply-dock-selector.sh --remove   # lo quita; quedan los indicadores fijos del tema
```

Funciona en paneles inferiores. Se apoya en partes internas del gestor de tareas (probado en Plasma 6.8): si una actualización las cambia, quedan los indicadores fijos.

1. Clic derecho en el escritorio → **Añadir panel → Panel vacío** (Abajo):
   - **Alineación**: Centro · **Ancho**: `Ajustar al contenido` (`Fit content`)
   - **Altura**: `56 px` (con menos de 56, Plasma baja los íconos de 32 a 22 px) · **Flotante**: `Activado`
   - **Visibilidad**: `Esquivar ventanas` (`Dodge windows`)
   - **Opacidad**: `Translúcida` (dejar el fondo nativo de `TallerPlasma` activo — **no** taparlo con bordes redondeados).
2. **Estructura con separador de margen:**
   - **Zona 1 — Taller y Dev:** `Icons-Only Task Manager` (Dolphin, Konsole, Navegador, IDE, etc.). Fijá las apps **dentro** del gestor de tareas (clic derecho en la app abierta → *Fijar en el gestor de tareas*), no como widgets de ícono sueltos: un ícono suelto no sabe si la app está abierta, la duplica en el dock y al hacer clic abre otra instancia.
   - **Separador** (`Margins Separator`).
   - **Zona 2 — Acción rápida:** **Taller: Alternar Carril** (`taller-switch-accent.desktop`, ícono `◈` que cambia todo el escritorio entre Esmeralda y Ciruela con un clic).

---

## 3. Ventanas, Vidrio e Íconos
- **Ventanas con mouse (sin tiling forzado):** Plasma 6 trae zonas de mosaico nativas activables solo cuando querés arrastrando una ventana con **`Shift + mouse`** (podés personalizar las zonas con `Meta+T`).
- **Tiling dinámico opcional (Krohnkite):** si preferís tiling automático por teclado, activá **Krohnkite** en *Preferencias del sistema → Scripts de KWin* con gaps de `10 px`.
- **Better Blur (`kwin-effects-forceblur` / `better-blur-dx`):** pegá las clases de [`configs/better-blur-classes.txt`](better-blur-classes.txt). Blur `10–12`, ruido `1`.
- **Íconos:** `TallerIcons` (carpetas y archivos del Taller) sobre **YAMIS (Yet Another Monochrome Icon Set)** en `~/.local/share/icons/yet-another-monochrome-icon-set` para que herede el esquema de color activo y destaque limpio sobre los paneles obsidiana.
