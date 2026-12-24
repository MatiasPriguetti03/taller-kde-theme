#!/usr/bin/env python3
"""Restyle the task-manager indicators of a TallerPlasma tasks.svg.

Keeps every element id, position and the 45° chamfered base of each piece,
and replaces the drawing per state: no boxes, a 2 px line on the edge that
faces the screen edge, a soft tint only on hover / focus / attention.
Edit the ST table to tune colours and opacities.

Superseded: tasks.svgz is now drawn by scripts/build-tallado.py, which overwrites
any change made here. Kept for reference (2 px line style).

Usage (tasks.svgz is gzip-compressed SVG):
  zcat plasma/TallerPlasma/widgets/tasks.svgz > /tmp/tasks.svg
  python3 scripts/restyle-tasks.py /tmp/tasks.svg /tmp/tasks-new.svg
  gzip -9 -n -c /tmp/tasks-new.svg > plasma/TallerPlasma/widgets/tasks.svgz
Repeat for translucent/widgets/ and solid/widgets/.
"""
import re, sys

src, dst = sys.argv[1], sys.argv[2]
s = open(src).read()

T = 'fill="#eef0ec"'
# state -> (fill paint, fill opacity, indicator paint, indicator opacity)
ST = {
    'normal':    (None, 0, T, .45),
    'hover':     (T, .08, T, .75),
    'focus':     ('class="ColorScheme-ButtonFocus" fill="currentColor"', .20,
                  'class="ColorScheme-ButtonHover" fill="currentColor"', 1),
    'minimized': (None, 0, T, .22),
    'attention': ('class="ColorScheme-NeutralText" fill="currentColor"', .16,
                  'class="ColorScheme-NeutralText" fill="currentColor"', 1),
    'progress':  ('class="ColorScheme-ButtonHover" fill="currentColor"', .22, None, 0),
}
# edge piece that carries the 2 px indicator (facing the screen edge) and its geometry
EDGE = {
    '':       ('bottom', 'x="0" y="4" width="24" height="2"'),
    'south-': ('bottom', 'x="0" y="4" width="24" height="2"'),
    'north-': ('top',    'x="0" y="2" width="24" height="2"'),
    'west-':  ('left',   'x="2" y="0" width="2" height="24"'),
    'east-':  ('right',  'x="4" y="0" width="2" height="24"'),
}
n = 0


def fix(m):
    global n
    pre, state, part, tr, body = m.group(1) or '', m.group(2), m.group(3), m.group(4), m.group(5)
    box = re.match(r'\s*<rect width="\d+" height="\d+" fill="none"/>', body).group(0)
    # first filled shape after the sizing rect = the chamfered base of this piece
    found = re.search(r'<(polygon|rect)\b[^>]*>', body[len(box):])
    if found:
        shape = found.group(0)
    else:  # piece had no base (e.g. minimized): fill the whole piece
        w, h = re.search(r'width="(\d+)" height="(\d+)"', box).groups()
        shape = f'<rect x="0" y="0" width="{w}" height="{h}"/>'
    shape = re.sub(r'\s(class|fill|fill-opacity)="[^"]*"', '', shape)
    fc, fo, bc, bo = ST[state]
    out = box
    if fc and fo:
        out += shape.replace('/>', f' {fc} fill-opacity="{fo}"/>', 1)
    edge, geo = EDGE[pre]
    if bc and part == edge:
        out += f'<rect {geo} {bc} fill-opacity="{bo}" shape-rendering="crispEdges"/>'
    n += 1
    return f'<g id="{pre}{state}-{part}" transform="{tr}">{out}</g>'


s = re.sub(
    r'<g id="((?:north|south|east|west)-)?(normal|hover|focus|minimized|attention|progress)-'
    r'(topleft|topright|bottomleft|bottomright|top|bottom|left|right|center)" transform="([^"]+)">(.*?)</g>',
    fix, s, flags=re.S)
open(dst, 'w').write(s)
print('pieces rewritten:', n)
