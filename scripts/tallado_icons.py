"""Tema de íconos TallerIcons: carpetas con el color del carril y archivos neutros
con la esquina cortada. Solo trae carpetas, lugares y tipos de archivo; el resto
lo hereda de YAMIS. El color sale de las clases ColorScheme-*, así que sigue al
carril activo sin duplicar el tema."""
import os, re, shutil

PAPEL = '#eef0ec'
STYLE = ('<defs><style id="current-color-scheme" type="text/css">.ColorScheme-Text{color:#eef0ec;}'
         '.ColorScheme-Highlight{color:#47714f;}</style></defs>')

# Trazos en una grilla de 24
G = {
    'texto': 'M4,6 H20 M4,12 H20 M4,18 H14', 'imagen': 'M3,5 H21 V19 H3 Z M3,16 L9,11 L13,15 L16,12 L21,16',
    'audio': 'M9,18 V5 L19,3 V16 M9,18 L6,20.5 L3.5,18 L6,15.5 Z M19,16 L16,18.5 L13.5,16 L16,13.5 Z',
    'video': 'M6,4 L19,12 L6,20 Z', 'codigo': 'M8,6 L2,12 L8,18 M16,6 L22,12 L16,18', 'consola': 'M4,6 L10,12 L4,18 M12,19 H21',
    'planilla': 'M3,4 H21 V20 H3 Z M3,10 H21 M3,15 H21 M10,4 V20', 'presentacion': 'M3,4 H21 V16 H3 Z M12,16 V21 M8,21 H16',
    'pdf': 'M4,20 V4 H13 L17,8 V11 L13,14 H4', 'archivo': 'M12,2 V5 M12,7 V10 M12,12 V14 M9,16 H15 V21 H9 Z',
    'paquete': 'M12,2 L21,7 V17 L12,22 L3,17 V7 Z M3,7 L12,12 L21,7 M12,12 V22', 'fuente': 'M4,20 L12,3 L20,20 M7,14 H17',
    'markdown': 'M2,18 V6 L7,12 L12,6 V18 M18,6 V18 M14.5,14.5 L18,18 L21.5,14.5', 'vector': 'M12,2 L22,12 L12,22 L2,12 Z M12,8 L16,12 L12,16 L8,12 Z',
    'base': 'M4,5 L12,2 L20,5 V19 L12,22 L4,19 Z M4,5 L12,8 L20,5 M4,12 L12,15 L20,12', 'web': 'M12,2 L21,7 V17 L12,22 L3,17 V7 Z M3,12 H21 M12,2 L8,12 L12,22 L16,12 Z',
    'disco': 'M12,2 L19,5 L22,12 L19,19 L12,22 L5,19 L2,12 L5,5 Z M12,9 L15,12 L12,15 L9,12 Z', 'llave': 'M7,7 L12,12 L7,17 L2,12 Z M12,12 H22 V17 M17,12 V16',
    'exec': 'M12,2 L22,12 L12,22 L2,12 Z M10,8 L15,12 L10,16 Z', 'correo': 'M2,5 H22 V19 H2 Z M2,5 L12,13 L22,5',
    'fecha': 'M3,5 H21 V21 H3 Z M3,10 H21 M8,2 V7 M16,2 V7', 'libro': 'M12,5 L3,3 V19 L12,21 L21,19 V3 Z M12,5 V21',
    'tresd': 'M12,2 L21,7 V17 L12,22 L3,17 V7 Z M3,7 L21,17 M21,7 L3,17', 'nada': '', 'juego': 'M3,8 H21 V18 H3 Z M7,11 V15 M5,13 H9 M15,13 H18',
    'casa': 'M3,11 L12,3 L21,11 V21 H14 V14 H10 V21 H3 Z', 'escritorio': 'M2,4 H22 V17 H2 Z M8,21 H16 M12,17 V21', 'bajar': 'M12,3 V15 M6,10 L12,16 L18,10 M4,21 H20',
    'reciente': 'M12,2 L21,7 V17 L12,22 L3,17 V7 Z M12,7 V12 L16,14', 'red': 'M12,3 L16,7 L12,11 L8,7 Z M6,15 L9,18 L6,21 L3,18 Z M18,15 L21,18 L18,21 L15,18 Z M12,11 V14 M6,15 L12,13 L18,15',
    'papelera': 'M4,6 H20 M9,6 V3 H15 V6 M6,6 L7,21 H17 L18,6 M10,10 V17 M14,10 V17', 'papelera-llena': 'M4,6 H20 M9,6 V3 H15 V6 M6,6 L7,21 H17 L18,6 M8,10 H16 M8,13.5 H16 M8.5,17 H15.5',
    'compartir': 'M17,3 L21,7 L17,11 M21,7 H10 L4,13 V21', 'plantilla': 'M3,3 H15 V15 H3 Z M9,9 H21 V21 H9 Z', 'ciencia': 'M9,3 H15 M10,3 V9 L4,21 H20 L14,9 V3', 'servidor': 'M3,3 H21 V10 H3 Z M3,14 H21 V21 H3 Z M6,6.5 H9 M6,17.5 H9',
}
# nombre de ícono → dibujo (gana la primera regla que coincide)
RULES = [
    (r'zerosize|empty|none$|unknown|octet-stream|x-trash|x-bak|partial|application-x-core|generic-template$', 'nada'),
    (r'pdf|djvu|postscript|x-eps|viewps|dvi', 'pdf'), (r'markdown|readme', 'markdown'),
    (r'epub|ebook|fictionbook|mobi|comicbook|audiobook|x-chm|bibtex|viewbib', 'libro'),
    (r'calendar', 'fecha'), (r'mail|message|rfc822|msoutlook|vcard|contact|address-book|rmail', 'correo'),
    (r'font|type1', 'fuente'), (r'blender|model|godot-scene|dwg|dxf|acad|dgn|drawing-|autocad', 'tresd'),
    (r'-rom$|gamecube|nintendo|gameboy', 'juego'),
    (r'spreadsheet|excel|calc|csv|gnumeric|quattro|xls|xlt|siag|chart|labplot|jasp', 'planilla'),
    (r'presentation|powerpoint|impress|ppt|\.pot', 'presentacion'),
    (r'sql|database|access|kexi|rdata|dbf', 'base'),
    (r'svg|illustrator|draw|graphics|affinity|afdesigner|xfig|wmf|emf|kontour|tgif|scribus|xmind|qpicture', 'vector'),
    (r'^image|photoshop|krita|media-image|iccprofile|^raw$|pnm|afphoto', 'imagen'),
    (r'^audio|musescore|musicxml|m3u|playlist|podcast|^music|^sound|media-audio|midi|ardour|audacity|bitwig|jokosher|x-cue|x-cda|scheme-handler|lilypond|vnd\.abc|xmcd|application-ogg|mpegurl', 'audio'),
    (r'^video|kdenlive|flash|matroska|realmedia|mplayer|media-video|xges|^uri-|fusioncomp|theora|ffDia|nsplugin', 'video'),
    (r'srt|subrip|sami|ssa|microdvd|mpsub|subviewer|vtt', 'texto'),
    (r'pgp|pkcs|pkix|cert|encrypted|keepass|vpn|signature', 'llave'),
    (r'iso|disk|cd-image|x-img|squashfs|x-k3b|efi|firmware|ms-wim|raw-disk', 'disco'),
    (r'deb$|rpm|flatpak|appimage|apk|package|xpinstall|extension|addon|plugin|debian|x-pak', 'paquete'),
    (r'zip|7z|tar|rar|gz|bz|xz|lz|arj|arc$|x-ar$|ace$|cpio|lha|zoo|compress|archive|binhex|macbinary|xar', 'archivo'),
    (r'executable|exec|msdownload|sharedlib|x-object|binary|desktop|ms-shortcut|dos', 'exec'),
    (r'shellscript|x-script|x-log|awk|pkgbuild|install|dockerfile|makefile|cmake|kcrash|apport', 'consola'),
    (r'html|rss|atom|internet-feed|web|mswinurl|torrent|kgetlist|nzb|kml|marble|wap', 'web'),
    (r'xml|json|javascript|java|python|perl|php|ruby|rust|-rs$|text-x-c|csharp|css|sass|scss|go$|haskell|kotlin|lua|pascal|qml|scala|tcl|octave|arduino|adasrc|gdscript|godot|designer|qt\.resource|hdr|src|diff|patch|dtd|xsd|sgml|text-r$|x-R$|x-r$|x-r-source|m4|hex|codelite|ldif|katefile|kcsrc|script|xslfo|sif', 'codigo'),
    (r'.', 'texto'),
]
FOLDERS = {
    'folder': '', 'inode-directory': '', 'folder-open': '', 'folder-documents': 'texto', 'folder-download': 'bajar', 'folder-downloads': 'bajar',
    'folder-music': 'audio', 'folder-sound': 'audio', 'folder-pictures': 'imagen', 'folder-images': 'imagen', 'folder-image': 'imagen',
    'folder-videos': 'video', 'folder-video': 'video', 'folder-development': 'codigo', 'folder-script': 'consola', 'folder-scripts': 'consola',
    'folder-templates': 'plantilla', 'folder-publicshare': 'compartir', 'folder-public': 'compartir', 'folder-network': 'red', 'folder-remote': 'red',
    'folder-recent': 'reciente', 'folder-open-recent': 'reciente', 'folder-science': 'ciencia', 'folder-desktop': 'escritorio', 'folder-home': 'casa',
    'user-home': 'casa', 'user-desktop': 'escritorio', 'folder-games': 'juego', 'folder-text': 'texto', 'folder-tar': 'archivo', 'folder-temp': 'reciente',
}
TINTED = {'blue': '#4f7396', 'brown': '#7a5f45', 'cyan': '#3f7d86', 'green': '#47714f', 'grey': '#5a665f', 'orange': '#b0693c',
          'red': '#a8483f', 'violet': '#76549a', 'yellow': '#a8842f'}
SMALL = {'user-home': 'casa', 'user-desktop': 'escritorio', 'folder-documents': 'texto', 'folder-download': 'bajar', 'folder-downloads': 'bajar',
         'folder-music': 'audio', 'folder-pictures': 'imagen', 'folder-images': 'imagen', 'folder-videos': 'video', 'user-trash': 'papelera',
         'user-trash-full': 'papelera-llena', 'folder-network': 'red', 'folder-remote': 'red', 'network-workgroup': 'red', 'folder-recent': 'reciente',
         'folder-open-recent': 'reciente', 'document-open-recent': 'reciente', 'folder-templates': 'plantilla', 'folder-publicshare': 'compartir',
         'folder-public': 'compartir', 'folder-development': 'codigo', 'folder-games': 'juego', 'network-server': 'servidor'}


def doc(size, body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 {size} {size}">{STYLE}{body}</svg>\n')


def folder(glyph='', color=None):
    f = f'fill="{color}"' if color else 'class="ColorScheme-Highlight" fill="currentColor"'
    mark = (f'<path d="{G[glyph]}" transform="translate(22,27.5) scale(.84)" fill="none" stroke="#f5eddb" '
            f'stroke-opacity=".85" stroke-width="2.2"/>') if glyph else ''
    return doc(64, (
        f'<path d="M4,18 L12,10 H27 L33,16 H60 V54 H4 Z" {f}/><path d="M4,18 L12,10 H27 L33,16 H60 V54 H4 Z" fill="#000" fill-opacity=".3"/>'
        f'<path d="M4,23 H60 V48 L53,55 H4 Z" {f}/>'
        '<path d="M4,23 H60 V24.4 H4 Z" fill="#fff" fill-opacity=".28"/>'
        # faceta encendida
        f'<path d="M4,18 L12,10 H21 L8,23 H4 Z" {f}/><path d="M4,18 L12,10 H21 L8,23 H4 Z" fill="#fff" fill-opacity=".36"/>' + mark))


def sheet(glyph):
    mark = f'<path d="{G[glyph]}" transform="translate(20.5,25) scale(.96)" fill="none" stroke="{PAPEL}" stroke-width="2.2"/>' if G[glyph] else ''
    return doc(64, ('<path d="M12,6 H40 L52,18 V58 H12 Z" fill="#4a564f"/><path d="M13.4,7.4 H39.4 L50.6,18.6 V56.6 H13.4 Z" fill="#39443e"/>'
                    '<path d="M40,6 L52,18 H40 Z" fill="#a3ada6"/>' + mark))


def small(glyph):
    if glyph:
        b = f'<path d="{G[glyph]}" fill="none" class="ColorScheme-Text" stroke="currentColor" stroke-width="1.9"/>'
    else:
        b = '<path d="M2,8 L6,4 H10.5 L13,6.5 H22 V17 L19,20 H2 Z" class="ColorScheme-Text" fill="currentColor"/>'
    return doc(24, b)


def icons(root):
    base = root / 'icons/TallerIcons'
    shutil.rmtree(base, ignore_errors=True)
    for d in ('places/64', 'places/16', 'mimetypes/64'):
        (base / d).mkdir(parents=True)

    def emit(d, items, draw):
        """Escribe un SVG por dibujo y enlaza el resto de los nombres."""
        seen = {}
        for name, g in items:
            f = base / d / f'{name}.svg'
            if g in seen:
                os.symlink(seen[g], f)
            else:
                f.write_text(draw(g)); seen[g] = f.name
    emit('places/64', FOLDERS.items(), folder)
    for n, c in TINTED.items():
        (base / 'places/64' / f'folder-{n}.svg').write_text(folder('', c))
    sm = {n: SMALL.get(n, '') for n in [*FOLDERS, *SMALL, *(f'folder-{t}' for t in TINTED)]}
    emit('places/16', sorted(sm.items()), small)
    names = sorted(set((root / 'icons/mimetypes.txt').read_text().split()))
    emit('mimetypes/64', [(n, next(g for r, g in RULES if re.search(r, n))) for n in names], sheet)
    # KDE busca primero el nombre exacto *dentro de cada tema* y, si no está, recorta
    # el sufijo («audio-volume-high» → «audio»). Para que nuestras hojas no se cuelen
    # en íconos de acciones, el tema incluye las carpetas de YAMIS después de las propias.
    os.symlink('../yet-another-monochrome-icon-set', base / 'yamis')
    own = [('places/16', 'Places', 24, 8, 28), ('places/64', 'Places', 64, 29, 512), ('mimetypes/64', 'MimeTypes', 64, 8, 512)]
    ctx = {'actions': 'Actions', 'apps': 'Applications', 'categories': 'Categories', 'devices': 'Devices', 'emblems': 'Emblems',
           'places': 'Places', 'mimetypes': 'MimeTypes', 'status': 'Status', 'preferences': 'Preferences'}
    for c, name in ctx.items():
        both = c in ('actions', 'apps', 'places')
        if both:
            own.append((f'yamis/{c}/16', name, 24, 8, 28))
        own.append((f'yamis/{c}/scalable', name, 64, 29 if both else 8, 512))
    head = """[Icon Theme]
Name=Taller Icons
Comment=Carpetas facetadas con el color del carril y archivos neutros (Panda Designs)
Inherits=yet-another-monochrome-icon-set,Papirus-Dark,breeze-dark,hicolor
Example=folder
FollowsColorScheme=true
DisplayDepth=32
KDE-Extensions=.svg
"""
    (base / 'index.theme').write_text(head + 'Directories=' + ','.join(d for d, *_ in own) + '\n' + ''.join(
        f'\n[{d}]\nContext={c}\nSize={n}\nMinSize={lo}\nMaxSize={hi}\nType=Scalable\n' for d, c, n, lo, hi in own))
    print('icons:', sum(1 for _ in base.rglob('*.svg')), 'nombres')
