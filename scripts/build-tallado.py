#!/usr/bin/env python3
"""Taller Facetado «Tallado» — dibuja las piezas del tema desde una sola paleta.

Genera: controles de Kvantum, widgets de TallerPlasma, decoración TallerDeco y
el tema de íconos TallerIcons. Todas comparten la misma geometría (bisel a 45°
arriba-izquierda y abajo-derecha) y la misma luz (de arriba a la izquierda).
Lo activo lleva una «faceta encendida» en el bisel superior izquierdo.

Uso:  python3 scripts/build-tallado.py [kvantum|plasma|deco|icons ...]
Es idempotente: se puede correr de nuevo después de tocar los tokens.
Requiere python-lxml (solo para regenerar; instalar el tema no lo necesita).
"""
import gzip, os, re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# ── Tokens ────────────────────────────────────────────────────────────────
HUECO, VENTANA, RELIEVE, REALCE = '#0e1211', '#1a201d', '#28302c', '#39443e'
FILO, LUZ, SOMBRA = '#4a564f', '#7b8980', '#141917'   # borde, canto iluminado, canto en sombra
PAPEL, CREMA, TENUE = '#eef0ec', '#f5eddb', '#a3ada6'
MOSTAZA = '#e2b13c'
# Carril esmeralda; make-plum-kvantum.sh los traduce a ciruela
LIT, FILL, SOFT, SEL = '#7dbb90', '#47714f', '#243a2c', '#2f5b40'

PARTS = ('topleft', 'top', 'topright', 'left', 'center', 'right', 'bottomleft', 'bottom', 'bottomright')


def p(color, op=1):
    """Pintura fija."""
    return f'fill="{color}"' + (f' fill-opacity="{op}"' if op != 1 else '')


def k(name, op=1):
    """Pintura que sigue el esquema de color activo (Plasma / íconos)."""
    return f'class="ColorScheme-{name}" fill="currentColor"' + (f' fill-opacity="{op}"' if op != 1 else '')


def rect(x, y, w, h, paint):
    return f'<rect x="{x:g}" y="{y:g}" width="{w:g}" height="{h:g}" {paint}/>'


def poly(pts, paint):
    return '<polygon points="' + ' '.join(f'{x:g},{y:g}' for x, y in pts) + f'" {paint}/>'


NONE = 'fill="#000000" fill-opacity="0"'


def plate(F, c, fill, hi=None, lo=None, lit=None, M=16, cuts=('tl', 'br')):
    """Placa en 9 piezas. F: lado de la esquina, c: bisel (0 = recta),
    hi/lo: canto iluminado / en sombra, lit: faceta encendida."""
    # el trazo del bisel mide 1,4: si no entra en la esquina, Qt reescala la pieza
    assert not c or c + 1.4 <= F, (F, c)
    d = {}
    f = fill
    size = {'topleft': (F, F), 'top': (M, F), 'topright': (F, F), 'left': (F, M), 'center': (M, M),
            'right': (F, M), 'bottomleft': (F, F), 'bottom': (M, F), 'bottomright': (F, F)}
    for part, (w, h) in size.items():
        s = rect(0, 0, w, h, NONE)
        tl = part == 'topleft' and c and 'tl' in cuts
        br = part == 'bottomright' and c and 'br' in cuts
        bl = part == 'bottomleft' and c and 'bl' in cuts
        if f:
            if tl:
                s += poly([(c, 0), (F, 0), (F, F), (0, F), (0, c)], f)
            elif br:
                s += poly([(0, 0), (F, 0), (F, F - c), (F - c, F), (0, F)], f)
            elif bl:
                s += poly([(0, 0), (F, 0), (F, F), (c, F), (0, F - c)], f)
            else:
                s += rect(0, 0, w, h, f)
        if hi:
            if part == 'top' or part == 'topright':
                s += rect(0, 0, w, 1, hi)
            if part == 'left' or part == 'bottomleft':
                s += rect(0, 0, 1, h - c if bl else h, hi)
            if tl:
                s += rect(c, 0, F - c, 1, hi) + rect(0, c, 1, F - c, hi)
                s += poly([(0, c), (c, 0), (c + 1.4, 0), (0, c + 1.4)], hi)
            elif part == 'topleft':
                s += rect(0, 0, F, 1, hi) + rect(0, 1, 1, F - 1, hi)
        if lo:
            if part == 'bottom':
                s += rect(0, h - 1, w, 1, lo)
            if part == 'bottomleft':
                s += rect(c if bl else 0, h - 1, w - (c if bl else 0), 1, lo)
                if bl:
                    s += poly([(0, F - c), (c, F), (c + 1.4, F), (0, F - c - 1.4)], lo)
            if part == 'right':
                s += rect(w - 1, 0, 1, h, lo)
            if part == 'topright':
                s += rect(w - 1, 1, 1, h - 1, lo)
            if br:
                s += rect(0, F - 1, F - c, 1, lo) + rect(F - 1, 0, 1, F - c, lo)
                s += poly([(F, F - c), (F - c, F), (F - c - 1.4, F), (F, F - c - 1.4)], lo)
            elif part == 'bottomright':
                s += rect(0, F - 1, F, 1, lo) + rect(F - 1, 0, 1, F - 1, lo)
        if lit and tl:
            s += poly([(c, 0), (F, 0), (0, F), (0, c)], lit)
        d[part] = (w, h, s)
    return d


class Sheet:
    """Acomoda las piezas en una grilla, cada una con su id."""

    def __init__(self, x0=0, y0=0, width=600):
        self.x0, self.x, self.y, self.row, self.W, self.out = x0, x0, y0, 0, width, []

    def add(self, id_, w, h, body):
        w_, h_ = int(w + 5), int(h + 5)
        if self.x + w_ > self.x0 + self.W:
            self.x, self.y, self.row = self.x0, self.y + self.row, 0
        self.out.append(f'<g id="{id_}" transform="translate({self.x},{self.y})">{body}</g>')
        self.x += w_
        self.row = max(self.row, h_)

    def frame(self, prefix, pl, center=None):
        """center: nombre de la pieza central (Kvantum usa el prefijo a secas)."""
        for part, (w, h, s) in pl.items():
            name = f'{prefix}-{part}' if prefix else part
            if part == 'center' and center is not None:
                name = center
            self.add(name, w, h, s)

    def margins(self, prefix, t, r, b, l, kind='hint'):
        pre = f'{prefix}-' if prefix else ''
        for side, w, h in (('top', 4, t), ('right', r, 4), ('bottom', 4, b), ('left', l, 4)):
            if w and h:
                self.add(f'{pre}{kind}-{side}-margin', w, h, rect(0, 0, w, h, 'fill="#ff00ff"'))

    @property
    def bottom(self):
        return self.y + self.row


# ── Kvantum ───────────────────────────────────────────────────────────────
def kvantum():
    from lxml import etree
    f = ROOT / 'kvantum/TallerKvantum/TallerKvantum.svg'
    root = etree.parse(str(f)).getroot()
    sh = Sheet(0, 700, 380)
    kf = lambda n, pl: sh.frame(n, pl, center=n)
    hi, lo, edge = p(LUZ), p(SOMBRA), p(FILO)
    L, S = p(LIT), p(SOFT)

    # Botones, combos
    for el in ('button', 'combo'):
        kf(f'{el}-normal', plate(7, 5.5, p(RELIEVE), edge, lo))
        kf(f'{el}-focused', plate(7, 5.5, p(REALCE), hi, lo))
        kf(f'{el}-pressed', plate(7, 5.5, p(HUECO), lo, edge))
        kf(f'{el}-toggled', plate(7, 5.5, S, edge, edge, L))
    sh.add('button-default-indicator', 10, 10, rect(0, 0, 10, 10, NONE) + poly([(10, 2), (10, 6), (6, 10), (2, 10)], L))
    # Campos: hundidos
    kf('lineedit-normal', plate(7, 5.5, p(HUECO), edge, edge))
    kf('lineedit-focused', plate(7, 5.5, p(HUECO), L, L))

    # Casillas y opciones
    def box(state, on, edge_, fill, mark=''):
        o = poly([(5, 0), (18, 0), (18, 13), (13, 18), (0, 18), (0, 5)], p(edge_))
        i = poly([(5.6, 1.4), (16.6, 1.4), (16.6, 12.4), (12.4, 16.6), (1.4, 16.6), (1.4, 5.6)], p(fill))
        sh.add(f'checkbox-{state}', 18, 18, rect(0, 0, 18, 18, NONE) + o + i + mark)
    tick = f'<path d="M4.6,9.2 L7.8,12.4 L13.4,6" fill="none" stroke="{CREMA}" stroke-width="2.1"/>'
    dash = rect(5, 8, 8, 2, p(CREMA))
    box('normal', 0, LUZ, HUECO); box('focused', 0, LIT, HUECO)
    box('checked-normal', 1, FILL, FILL, tick); box('checked-focused', 1, LIT, FILL, tick)
    box('tristate-normal', 1, FILL, FILL, dash); box('tristate-focused', 1, LIT, FILL, dash)

    def rhomb(r, cx=9, cy=9):
        return [(cx, cy - r), (cx + r, cy), (cx, cy + r), (cx - r, cy)]
    for st, e, on in (('normal', LUZ, 0), ('focused', LIT, 0), ('checked-normal', LIT, 1), ('checked-focused', CREMA, 1)):
        sh.add(f'radio-{st}', 18, 18, rect(0, 0, 18, 18, NONE) + poly(rhomb(9), p(e)) + poly(rhomb(7), p(HUECO))
               + (poly(rhomb(4.6), L) if on else ''))

    # Deslizador: rombo con dos caras; el surco queda por debajo
    for st, a, b in (('normal', CREMA, '#c3c7be'), ('focused', '#ffffff', CREMA), ('pressed', LIT, FILL), ('disabled', FILO, REALCE)):
        sh.add(f'slidercursor-{st}', 18, 18, rect(0, 0, 18, 18, NONE) + poly(rhomb(9), p(VENTANA)) + poly(rhomb(8), p(a))
               + poly([(9, 1), (17, 9), (9, 17)], p(b)))
    kf('slider-normal', plate(2, 0, p(HUECO), None, p(REALCE)))
    kf('slider-toggled', plate(2, 0, p(FILL)))
    kf('progress-normal', plate(3, 0, p(HUECO), None, p(REALCE)))
    kf('progress-pattern-normal', plate(3, 0, L))
    kf('progress-pattern-disabled', plate(3, 0, p(FILO)))
    sh.add('scrollbarslider-normal', 8, 24, rect(0, 0, 8, 24, NONE) + rect(2, 0, 4, 24, p(FILO)))
    sh.add('scrollbarslider-focused', 8, 24, rect(0, 0, 8, 24, NONE) + rect(1, 0, 6, 24, p(LUZ)))
    sh.add('scrollbarslider-pressed', 8, 24, rect(0, 0, 8, 24, NONE) + rect(1, 0, 6, 24, L))
    sh.add('scrollbargroove-normal', 8, 24, rect(0, 0, 8, 24, NONE))

    # Listas y menús: la selección se enciende en el bisel
    for el, F, c in (('itemview', 8, 4), ('menubaritem', 6, 3)):
        kf(f'{el}-focused', plate(F, c, p(PAPEL, .07)))
        kf(f'{el}-pressed', plate(F, c, S, p(FILO), p(FILO), L))
        kf(f'{el}-toggled', plate(F, c, S, p(FILO), p(FILO), L))
    kf('menuitem-normal', plate(6, 3, S, None, None, L))
    kf('menu-normal', plate(1, 0, p(VENTANA, .98), p(FILO), p(REALCE)))
    kf('tooltip-normal', plate(3, 0, p(RELIEVE, .98), p(LUZ), p(FILO)))

    # Pestañas
    for el in ('tab', 'floating-tab'):
        kf(f'{el}-normal', plate(8, 5, p(HUECO, .55)))
        kf(f'{el}-focused', plate(8, 5, p(REALCE)))
        kf(f'{el}-toggled', plate(8, 5, p(RELIEVE), p(FILO), lo, L))

    # Superficies; los paneles laterales (Lugares en Dolphin) van hundidos
    kf('dock-normal', plate(1, 0, p('#121715'), p('#121715'), p('#121715')))
    sh.add('window-normal', 40, 40, rect(0, 0, 40, 40, p(VENTANA, .97)))
    kf('menubar-normal', plate(1, 0, p('#252c29'), None, p(SOMBRA)))
    for st, c in (('normal', RELIEVE), ('focused', REALCE), ('pressed', HUECO), ('toggled', REALCE)):
        kf(f'header-{st}', plate(1, 0, p(c), None, p(FILO)))
    kf('focus', {a: b for a, b in plate(1, 0, None, p(LIT, .7), p(LIT, .7)).items() if a != 'center'})

    out = '\n'.join(sh.out)
    ids = set(re.findall(r'<g id="([^"]+)"', out))
    old = root.find('.//*[@id="tallado"]')
    if old is not None:
        old.getparent().remove(old)
    for e in list(root.iter()):
        i = e.get('id') if isinstance(e.tag, str) else None
        if i and (i in ids or i.startswith('expand-')):
            e.set('id', 'viejo')
            par = e.getparent()
            if par is not None:
                par.remove(e)
    root.append(etree.fromstring(f'<g xmlns="http://www.w3.org/2000/svg" id="tallado">\n{out}\n</g>'))
    h = sh.bottom + 10
    root.set('height', str(h)); root.set('viewBox', f'0 0 380 {h}'); root.set('width', '380')
    s = etree.tostring(root, encoding='unicode')
    # Restos de la plantilla original: azules → tokens
    for a, b in (('#3584e4', FILL), ('#546996', FILL), ('#232c41', SOFT), ('#2c374e', SOFT),
                 ('#68a078', LIT), ('#7ab88c', LIT), ('#4f7b5c', FILL), ('#2f4737', SOFT)):
        s = re.sub(a, b, s, flags=re.I)
    f.write_text('<?xml version="1.0" encoding="UTF-8"?>\n' + s + '\n')
    print('kvantum:', len(ids), 'piezas')


# ── Plasma ────────────────────────────────────────────────────────────────
STYLE = f'''<defs><style id="current-color-scheme" type="text/css">
.ColorScheme-Text {{ color:{PAPEL}; }}
.ColorScheme-Background {{ color:{VENTANA}; }}
.ColorScheme-Highlight {{ color:{FILL}; }}
.ColorScheme-ButtonHover {{ color:{LIT}; }}
.ColorScheme-ButtonFocus {{ color:{FILL}; }}
.ColorScheme-ViewBackground {{ color:{HUECO}; }}
.ColorScheme-NegativeText {{ color:#f08a78; }}
.ColorScheme-NeutralText {{ color:{MOSTAZA}; }}
</style></defs>'''


def svg(sh, W=None):
    w, h = W or sh.W, sh.bottom + 10
    return (f'<?xml version="1.0" encoding="UTF-8"?>\n<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" '
            f'viewBox="0 0 {w} {h}">\n{STYLE}\n' + '\n'.join(sh.out) + '\n</svg>\n')


def save(path, sh):
    path = ROOT / 'plasma/TallerPlasma' / path
    path.parent.mkdir(parents=True, exist_ok=True)
    data = svg(sh).encode()
    with open(path, 'wb') as fh:
        if path.suffix == '.svgz':
            with gzip.GzipFile(filename='', mode='wb', fileobj=fh, mtime=0, compresslevel=9) as z:
                z.write(data)
        else:
            fh.write(data)


def plasma():
    L, F_ = k('ButtonHover'), k('Highlight')
    edge, hi, lo = p(FILO), p(LUZ), p(SOMBRA)
    tint = k('Highlight', .34)
    W = 'widgets/'

    def noshadow(sh):
        for part, (w, h, _) in plate(2, 0, None).items():
            sh.add(f'shadow-{part}', w, h, rect(0, 0, w, h, NONE))
        sh.margins('shadow', 1, 1, 1, 1)

    # Paneles: canto neutro, sin borde de acento
    def panel(op, north_cuts):
        sh = Sheet()
        bg = p(VENTANA, op)
        for pre, cuts in (('', ('tl', 'br')), ('north', north_cuts), ('south', ('tl', 'br'))):
            sh.frame(pre, plate(11, 9, bg, hi if 'tl' in cuts else edge, p(REALCE), M=32, cuts=cuts))
        sh.frame('mask', plate(11, 9, p('#000000'), M=32))
        sh.margins('', 4, 10, 4, 10)
        sh.margins('', 5, 12, 5, 12, kind='thick-hint')
        noshadow(sh)
        return sh
    save(W + 'panel-background.svgz', panel(.94, ('tl', 'br')))
    save('translucent/' + W + 'panel-background.svgz', panel(.90, ('tl', 'br')))
    save('solid/' + W + 'panel-background.svgz', panel(.98, ('bl', 'br')))

    # Diálogos y emergentes: faceta encendida
    for d in ('', 'translucent/', 'solid/'):
        sh = Sheet()
        sh.frame('', plate(14, 9, p(VENTANA, .97), hi, p(REALCE), L, M=40))
        sh.frame('mask', plate(14, 9, p('#000000'), M=40))
        sh.margins('', 10, 10, 10, 10)
        sh.add('hint-tile-center', 4, 4, rect(0, 0, 4, 4, NONE))
        save(d + 'dialogs/background.svgz', sh)

    # Fondo de widgets de terceros y globos
    for name, op in (('background', .96), ('translucentbackground', .88)):
        sh = Sheet()
        sh.frame('', plate(12, 10, p(VENTANA, op), hi, p(REALCE), M=40))
        sh.frame('mask', plate(12, 10, p('#000000'), M=40))
        noshadow(sh)
        sh.margins('', 12, 12, 12, 12)
        if name == 'translucentbackground':
            sh.add('hint-no-border-padding', 4, 4, rect(0, 0, 4, 4, NONE))
        save(W + name + '.svgz', sh)
    sh = Sheet()
    sh.frame('', plate(7, 5.5, p(RELIEVE, .98), hi, edge, M=20))
    sh.frame('mask', plate(7, 5.5, p('#000000'), M=20))
    noshadow(sh)
    sh.margins('', 6, 6, 6, 6)
    save(W + 'tooltip.svgz', sh)

    # Botones
    sh = Sheet()
    sh.frame('normal', plate(7, 5.5, p(RELIEVE), hi, lo))
    sh.frame('hover', plate(7, 5.5, None, L, L))
    sh.frame('focus', plate(7, 5.5, None, L, L))
    sh.frame('pressed', plate(9, 5, tint, edge, edge, L))
    sh.frame('toolbutton-hover', plate(7, 5, p(PAPEL, .09)))
    sh.frame('toolbutton-focus', plate(7, 5, None, L, L))
    sh.frame('toolbutton-pressed', plate(9, 5, tint, edge, edge, L))
    for s in ('normal', 'hover', 'focus', 'pressed'):
        sh.margins(s, 5, 7, 5, 7)
        if s != 'normal':
            sh.margins('toolbutton-' + s, 4, 4, 4, 4)
    save(W + 'button.svgz', sh)

    sh = Sheet()
    sh.frame('base', plate(7, 5.5, p(HUECO), edge, edge))
    sh.frame('hover', plate(7, 5.5, None, hi, hi))
    sh.frame('focus', plate(7, 5.5, None, L, L))
    sh.margins('base', 5, 7, 5, 7)
    for s in ('hover', 'focus'):          # el anillo se dibuja hacia afuera de estos márgenes
        sh.margins(s, 1, 1, 1, 1)
    sh.add('hint-focus-over-base', 4, 4, rect(0, 0, 4, 4, NONE))
    save(W + 'lineedit.svgz', sh)

    # Selección en listas
    sh = Sheet()
    sh.frame('normal', plate(9, 5, None))
    sh.frame('hover', plate(9, 5, p(PAPEL, .07)))
    sh.frame('selected', plate(9, 5, tint, edge, edge, L))
    sh.frame('selected+hover', plate(9, 5, k('Highlight', .48), hi, edge, L))
    save(W + 'viewitem.svgz', sh)
    sh = Sheet()
    sh.frame('normal', plate(6, 0, None))
    sh.frame('hover', plate(9, 5, p(PAPEL, .07)))
    sh.frame('pressed', plate(9, 5, tint, edge, edge, L))
    sh.frame('section', plate(6, 0, p(PAPEL, .04)))
    sh.add('separator', 32, 1, rect(0, 0, 32, 1, p(REALCE)))
    for s in ('normal', 'pressed', 'section'):
        sh.margins(s, 4, 6, 4, 6)
    save(W + 'listitem.svgz', sh)
    sh = Sheet()
    sh.frame('normal', plate(6, 0, None))
    sh.frame('hover', plate(7, 5, p(PAPEL, .09)))
    sh.frame('pressed', plate(9, 5, tint, edge, edge, L))
    for s in ('normal', 'hover', 'pressed'):
        sh.margins(s, 2, 8, 2, 8)
    save(W + 'menubaritem.svgz', sh)

    # Casilla y opción
    sh = Sheet()
    sh.add('checkbox', 22, 22, rect(0, 0, 22, 22, NONE) + poly([(6, 0), (22, 0), (22, 16), (16, 22), (0, 22), (0, 6)], F_)
           + f'<path d="M5.6,11.2 L9.5,15.1 L16.4,7.4" fill="none" stroke="{CREMA}" stroke-width="2.5"/>')
    rh = lambda r, c=11: [(c, c - r), (c + r, c), (c, c + r), (c - r, c)]
    sh.add('radiobutton', 22, 22, rect(0, 0, 22, 22, NONE) + poly(rh(6), L))
    save(W + 'checkmarks.svg', sh)
    sh = Sheet()
    ring = lambda a: poly(rh(11), a) + poly(rh(9), p(HUECO))
    for i, a in (('normal', hi), ('hover', L), ('focus', L), ('checked', L)):
        sh.add(i, 22, 22, rect(0, 0, 22, 22, NONE) + ring(a))
    sh.add('symbol', 22, 22, rect(0, 0, 22, 22, NONE) + poly(rh(6), L))
    sh.add('shadow', 22, 22, rect(0, 0, 22, 22, NONE))
    sh.add('hint-size', 22, 22, rect(0, 0, 22, 22, NONE))
    save(W + 'radiobutton.svgz', sh)

    # Deslizador (perilla opaca: el surco nunca se ve encima)
    sh = Sheet()
    knob = rect(0, 0, 20, 20, NONE) + poly(rh(10, 10), p(VENTANA)) + poly(rh(8.8, 10), p(CREMA)) \
        + poly([(10, 1.2), (18.8, 10), (10, 18.8)], p('#c3c7be'))
    outline = rect(0, 0, 20, 20, NONE) + f'<path fill-rule="evenodd" d="M10,0 L20,10 L10,20 L0,10 Z M10,2 L18,10 L10,18 L2,10 Z" {L}/>'
    for o in ('horizontal', 'vertical'):
        sh.add(f'{o}-slider-handle', 20, 20, knob)
        sh.add(f'{o}-slider-hover', 20, 20, outline)
        sh.add(f'{o}-slider-focus', 20, 20, outline)
        sh.add(f'{o}-slider-shadow', 20, 20, rect(0, 0, 20, 20, NONE))
    sh.add('hint-handle-size', 20, 20, rect(0, 0, 20, 20, NONE))
    sh.frame('groove', plate(2, 0, p(HUECO), None, p(FILO), M=8))
    sh.frame('groove-highlight', plate(2, 0, F_, M=8))
    save(W + 'slider.svgz', sh)

    sh = Sheet()
    sh.frame('inactive', plate(7, 5.5, p(HUECO), hi, edge, M=8))
    sh.frame('active', plate(7, 5.5, F_, F_, F_, M=8))
    sh.add('hint-bar-size', 36, 18, rect(0, 0, 36, 18, NONE))
    sh.add('hint-stretch-borders', 4, 4, rect(0, 0, 4, 4, NONE))
    sh.add('handle', 20, 20, knob)
    for i in ('hover', 'focus', 'pressed'):
        sh.add(f'handle-{i}', 20, 20, knob + outline)
    sh.add('handle-shadow', 20, 20, rect(0, 0, 20, 20, NONE))
    save(W + 'switch.svgz', sh)

    for o in ('horizontal', 'vertical'):
        sh = Sheet()
        sh.frame('bar-inactive', plate(2, 0, p(HUECO), None, p(FILO), M=8))
        sh.frame('bar-active', plate(2, 0, L, M=8))
        sh.add('bar-hint-stretch-borders', 4, 4, rect(0, 0, 4, 4, NONE))
        save(W + f'bar_meter_{o}.svgz', sh)

    sh = Sheet()
    for i, a in (('slider', p(FILO)), ('mouseover-slider', hi), ('sunken-slider', L)):
        sh.frame(i, plate(2, 0, a, M=6))
    sh.frame('background-vertical', plate(2, 0, p(HUECO, .5), M=6))
    sh.frame('background-horizontal', plate(2, 0, p(HUECO, .5), M=6))
    sh.add('hint-scrollbar-size', 8, 8, rect(0, 0, 8, 8, NONE))
    save(W + 'scrollbar.svgz', sh)

    # Indicador de carga: rombo con una cara encendida
    sh = Sheet()
    for name, n in (('busywidget', 64), ('22-22-busywidget', 22), ('16-16-busywidget', 16)):
        c, r, t = n / 2, n * .46, max(2, n * .1)
        ring = f'M{c},{c - r} L{c + r},{c} L{c},{c + r} L{c - r},{c} Z M{c},{c - r + t} L{c - r + t},{c} L{c},{c + r - t} L{c + r - t},{c} Z'
        sh.add(name, n, n, rect(0, 0, n, n, NONE) + f'<path d="{ring}" {p(FILO)}/>'
               + poly([(c, c - r), (c + r, c), (c + r - t, c), (c, c - r + t)], L))
    save(W + 'busywidget.svgz', sh)

    # Pestañas: placa apenas en relieve y filo encendido del lado del contenido
    sh = Sheet()
    for side, part in (('north', 'bottom'), ('south', 'top'), ('west', 'right'), ('east', 'left')):
        pl = plate(7, 5, p(PAPEL, .08))
        w, h, s = pl[part]
        geo = {'bottom': (0, h - 2, w, 2), 'top': (0, 0, w, 2), 'right': (w - 2, 0, 2, h), 'left': (0, 0, 2, h)}[part]
        pl[part] = (w, h, s + rect(*geo, L))
        sh.frame(f'{side}-active-tab', pl)
        sh.margins(f'{side}-active-tab', 4, 6, 4, 6)
    save(W + 'tabbar.svgz', sh)

    sh = Sheet()
    sh.frame('plain', plate(7, 5.5, p(RELIEVE, .6), edge, p(REALCE)))
    sh.frame('raised', plate(7, 5.5, p(RELIEVE), hi, lo))
    sh.frame('sunken', plate(7, 5.5, p(HUECO, .8), p(REALCE), p(REALCE)))
    for s in ('plain', 'raised', 'sunken'):
        sh.margins(s, 6, 6, 6, 6)
    save(W + 'frame.svgz', sh)

    # Indicadores de tareas: una barra a 45°, corta si está abierta y larga si está activa.
    # Es el respaldo fijo de plasmoids/taller-selector, que dibuja lo mismo con animación.
    sh = Sheet()
    SIDE = {'': 'bottom', 'south-': 'bottom', 'north-': 'top', 'west-': 'left', 'east-': 'right'}

    def bar(side, w, h, n, paint, off=0):
        """Barra de n px de largo, a 3 px del borde de la pantalla."""
        if side in ('top', 'bottom'):
            x, y = w / 2 - n / 2 + off, (h - 6 if side == 'bottom' else 3)
            return poly([(x + 3, y), (x + n, y), (x + n - 3, y + 3), (x, y + 3)], paint)
        x, y = (w - 6 if side == 'right' else 3), h / 2 - n / 2 + off
        return poly([(x, y + 3), (x + 3, y), (x + 3, y + n - 3), (x, y + n)], paint)

    W_, M_K = p(PAPEL, .08), k('NeutralText')
    T = {'normal': (None, 8, p(PAPEL, .65)), 'hover': (W_, 8, p(PAPEL, .65)),
         'focus': (None, 20, L), 'focus-hover': (W_, 20, L),
         'minimized': (None, 8, p(PAPEL, .28)), 'minimized-hover': (W_, 8, p(PAPEL, .28)),
         'attention': (None, 12, M_K), 'attention-hover': (W_, 12, M_K),
         'launcher-hover': (W_, 0, None), 'progress': (k('ButtonHover', .22), 0, None)}
    for pre, side in SIDE.items():
        for st, (fill, n, paint) in T.items():
            pl = plate(11, 7, fill, M=48)
            if n:
                w, h, s = pl[side]
                pl[side] = (w, h, s + bar(side, w, h, n, paint))
            sh.frame(f'{pre}{st}', pl)
    # Varias ventanas: una marca a cada lado de la barra
    for side in ('top', 'bottom', 'left', 'right'):
        w, h = (40, 6) if side in ('top', 'bottom') else (6, 40)
        sh.add(f'group-expander-{side}', w, h, rect(0, 0, w, h, NONE)
               + ''.join(bar(side, w, h, 6, p(PAPEL, .65), o) for o in (-17, 17)))
    sh.margins('', 5, 7, 7, 7)
    sh.margins('', 5, 7, 7, 7, kind='thick-hint')
    # el borde se estira (no se repite) para que haya una sola barra por app
    sh.add('hint-stretch-borders', 4, 4, rect(0, 0, 4, 4, NONE))
    for d in ('', 'translucent/', 'solid/'):
        save(d + W + 'tasks.svgz', sh)

    # Las piezas que no se redibujan solo cambian de color
    M_ = {'#4f7b5c': FILL, '#68a078': LIT, '#8ab896': LIT, '#6084d2': FILL, '#7890c5': LIT, '#6a85c0': FILL, '#52668e': FILO,
          '#3f527c': FILL, '#2c3244': RELIEVE, '#202522': RELIEVE, '#1b201d': VENTANA, '#161a18': VENTANA,
          '#141816': VENTANA, '#111413': HUECO, '#2a302d': REALCE, '#39413d': FILO, '#848d87': TENUE, '#c44d56': '#f08a78'}
    done = {'panel-background', 'tasks', 'background', 'translucentbackground', 'tooltip', 'button', 'lineedit', 'viewitem',
            'listitem', 'menubaritem', 'checkmarks', 'radiobutton', 'slider', 'switch', 'bar_meter_horizontal',
            'bar_meter_vertical', 'scrollbar', 'tabbar', 'frame', 'busywidget'}
    for f in (ROOT / 'plasma/TallerPlasma/widgets').glob('*.svgz'):
        if f.stem in done:
            continue
        s = o = gzip.decompress(f.read_bytes()).decode()
        for a, b in M_.items():
            s = re.sub(a, b, s, flags=re.I)
        if s != o:
            f.write_bytes(gzip.compress(s.encode(), 9, mtime=0))
    print('plasma: listo')


# ── Decoración de ventanas ────────────────────────────────────────────────
def deco():
    D = ROOT / 'aurorae/TallerDeco'
    PAD, B, TH, c = 10, 9, 32, 13        # margen exterior, lado de la pieza, alto del título, bisel
    sh = Sheet(width=400)
    title, body = '#252c29', VENTANA

    def window(prefix, bar, hi, lo, lit):
        M = 40
        E, T = PAD + 20, PAD + TH        # ancho de esquina y alto de la fila superior
        def add(part, w, h, s):
            sh.add(f'{prefix}-{part}', w, h, rect(0, 0, w, h, NONE) + s)
        P = PAD
        add('topleft', E, T, poly([(P + c, P), (E, P), (E, T), (P, T), (P, P + c)], p(bar))
            + rect(P, P + c, 1, T - P - c, p(hi)) + rect(P + c, P, E - P - c, 1, p(hi))
            + (poly([(P + c, P), (P + 20, P), (P, P + 20), (P, P + c)], lit) if lit
               else poly([(P, P + c), (P + c, P), (P + c + 1.4, P), (P, P + c + 1.4)], p(hi))))
        add('top', M, T, rect(0, P, M, TH, p(bar)) + rect(0, P, M, 1, p(hi)))
        add('topright', E, T, rect(0, P, 20, TH, p(bar)) + rect(0, P, 20, 1, p(hi)) + rect(19, P, 1, TH, p(lo)))
        add('left', E, M, rect(P, 0, 20, M, p(body)) + rect(P, 0, 1, M, p(hi)))
        add('center', M, M, rect(0, 0, M, M, p(body)))
        add('right', E, M, rect(0, 0, 20, M, p(body)) + rect(19, 0, 1, M, p(lo)))
        add('bottomleft', E, E, rect(P, 0, 20, 20, p(body)) + rect(P, 0, 1, 20, p(hi)) + rect(P, 19, 20, 1, p(lo)))
        add('bottom', M, E, rect(0, 0, M, 20, p(body)) + rect(0, 19, M, 1, p(lo)))
        q = 6                             # el bisel inferior cabe justo en BorderBottom: KWin no recorta el contenido
        add('bottomright', E, E, poly([(0, 0), (20, 0), (20, 20 - q), (20 - q, 20), (0, 20)], p(body))
            + rect(19, 0, 1, 20 - q, p(lo)) + rect(0, 19, 20 - q, 1, p(lo))
            + poly([(20, 20 - q), (20 - q, 20), (20 - q - 1.4, 20), (20, 20 - q - 1.4)], p(lo)))
    window('decoration', title, LUZ, REALCE, k('ButtonHover'))
    window('decoration-inactive', '#1f2623', FILO, RELIEVE, None)
    for pre, bar in (('decoration-maximized', title), ('decoration-maximized-inactive', '#1f2623')):
        sh.add(f'{pre}-center', 40, 40, rect(0, 0, 40, 40, p(bar)))
    # máscara para el desenfoque: misma silueta
    m = p('#000000'); P = PAD
    for part, w, h, s in (
        ('topleft', 30, 42, poly([(P + c, P), (30, P), (30, 42), (P, 42), (P, P + c)], m)), ('top', 40, 42, rect(0, P, 40, 32, m)),
        ('topright', 30, 42, rect(0, P, 20, 32, m)), ('left', 30, 40, rect(P, 0, 20, 40, m)), ('center', 40, 40, rect(0, 0, 40, 40, m)),
        ('right', 30, 40, rect(0, 0, 20, 40, m)), ('bottomleft', 30, 30, rect(P, 0, 20, 20, m)), ('bottom', 40, 30, rect(0, 0, 40, 20, m)),
        ('bottomright', 30, 30, poly([(0, 0), (20, 0), (20, 14), (14, 20), (0, 20)], m))):
        sh.add(f'mask-{part}', w, h, rect(0, 0, w, h, NONE) + s)
    (D / 'decoration.svg').write_text(svg(sh, 400))

    # Botones 22×16: dos caras con la luz arriba a la izquierda
    W_, H_ = 22, 16
    G = {'close': 'M8.2,5.2 L13.8,10.8 M13.8,5.2 L8.2,10.8', 'maximize': 'M8,5 H14 V11 H8 Z', 'minimize': 'M8,8 H14',
         'restore': 'M11,4.6 L14.4,8 L11,11.4 L7.6,8 Z', 'alldesktops': 'M11,5 V11 M8,8 H14', 'keepabove': 'M8,9.6 L11,6.4 L14,9.6',
         'keepbelow': 'M8,6.4 L11,9.6 L14,6.4'}
    em, pl_, ne = ('#6ba77c', '#47714f'), ('#c4569a', '#a33d7c'), (FILO, REALCE)
    C = {'close': pl_, 'maximize': em, 'restore': em}
    light = {em: (LIT, '#5c9068'), pl_: ('#e285bf', '#c4569a'), ne: (LUZ, FILO)}
    dark = {em: ('#47714f', '#2f5b40'), pl_: ('#a33d7c', '#681748'), ne: (REALCE, RELIEVE)}
    sil = [(5, 0), (W_, 0), (W_, H_ - 5), (W_ - 5, H_), (0, H_), (0, 5)]
    for name, d in G.items():
        base = C.get(name, ne)
        st = {'active': (base, .95), 'hover': (light[base], 1), 'pressed': (dark[base], 1),
              'inactive': ((REALCE, RELIEVE), .6), 'deactivated': ((RELIEVE, VENTANA), .25)}
        if name in ('alldesktops', 'keepabove', 'keepbelow'):
            st['toggled'] = (em, 1); st['toggled-hover'] = (light[em], 1)
        o = []
        for n, (s_, ((a, b), op)) in enumerate(st.items()):
            o.append(f'<g id="{s_}-center" transform="translate(0,{n * 20})">{rect(0, 0, W_, H_, NONE)}{poly(sil, p(b))}'
                     f'{poly([(5, 0), (15, 0), (7, H_), (0, H_), (0, 5)], p(a))}'
                     f'<path d="{d}" fill="none" stroke="{CREMA}" stroke-opacity="{op}" stroke-width="1.4"/></g>')
        H = len(st) * 20
        (D / f'{name}.svg').write_text(f'<?xml version="1.0" encoding="UTF-8"?>\n<svg xmlns="http://www.w3.org/2000/svg" width="{W_}" '
                                       f'height="{H}" viewBox="0 0 {W_} {H}">\n' + '\n'.join(o) + '\n</svg>\n')
    print('deco: listo')


# ── Íconos ────────────────────────────────────────────────────────────────
from tallado_icons import icons  # noqa: E402

if __name__ == '__main__':
    todo = sys.argv[1:] or ['kvantum', 'plasma', 'deco', 'icons']
    for t in todo:
        {'kvantum': kvantum, 'plasma': plasma, 'deco': deco, 'icons': lambda: icons(ROOT)}[t]()
