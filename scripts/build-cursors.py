#!/usr/bin/env python3
"""Generate minimalist 'Taller Facetado' XCursor themes for KDE Plasma 6 (Wayland & X11).

Produces real multi-size (24, 32, 48 px) XCursor binaries (including 12-frame
animated rotating-diamond wait/progress spinners) in both brand lanes:
  - TallerCursor     (Emerald Facet #68a078)
  - TallerCursorPlum (Plum Facet    #c4569a)

Usage:
  python3 scripts/build-cursors.py
"""
import math
import os
import shutil
import struct
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SIZES = (24, 32, 48)
SUPERSAMPLE = 4  # 4x oversampling for razor-sharp antialiased edges

# Palette
INK = (15, 18, 17, 255)
INK_DEEP = (11, 13, 12, 255)
PAPER = (238, 240, 236, 255)
CREAM = (245, 237, 219, 255)
HAIRLINE = (57, 65, 61, 255)
MUTED = (132, 141, 135, 255)
MUSTARD = (226, 177, 60, 255)
ERROR = (214, 96, 104, 255)
SHADOW = (0, 0, 0, 95)

THEMES = {
    "TallerCursor": {
        "display_name": "Taller Facetado",
        "comment": "Minimalist 45-degree chamfered obsidian & emerald cursor for KDE Plasma 6",
        "accent": (104, 160, 120, 255),      # #68a078
        "accent_deep": (79, 123, 92, 255),   # #4f7b5c
        "secondary": (196, 86, 154, 255),    # #c4569a
    },
    "TallerCursorPlum": {
        "display_name": "Taller Facetado Plum",
        "comment": "Minimalist 45-degree chamfered obsidian & plum cursor for KDE Plasma 6",
        "accent": (196, 86, 154, 255),       # #c4569a
        "accent_deep": (163, 61, 124, 255),  # #a33d7c
        "secondary": (104, 160, 120, 255),   # #68a078
    },
}

# Standard Wayland / KDE Plasma 6 / X11 / CSS cursor symlinks
SYMLINKS = {
    "default": [
        "left_ptr", "arrow", "top_left_arrow", "right_ptr",
    ],
    "pointer": [
        "hand", "hand1", "hand2", "pointing_hand", "link",
        "9d800788f1b08800ae810202380a0822", "e29285e634086352946a0e7090d73106",
    ],
    "text": [
        "xterm", "ibeam", "vertical-text",
    ],
    "progress": [
        "left_ptr_watch", "half-busy",
        "08e8e1c95fe2fc01f976f1e063a24ccd", "3ecb610c1bf2410f44200f48c40d3599",
        "9116a3ea924ed2162ecab71ba103b17f",
    ],
    "wait": [
        "watch",
    ],
    "crosshair": [
        "cross", "tcross", "plus", "cell",
    ],
    "move": [
        "fleur", "all-scroll", "size_all",
    ],
    "grab": [
        "openhand", "dnd-none",
    ],
    "grabbing": [
        "closedhand", "dnd-move", "9081237383d90e509aa00f00170e968f",
        "fcf21c00b30f7e3f83fe0dfd12e71cff",
    ],
    "not-allowed": [
        "crossed_circle", "no-drop", "dnd-no-drop", "forbidden",
        "03b6e0fcb3499374a867c04175629890",
    ],
    "help": [
        "question_arrow", "whats_this", "left_ptr_help",
        "d9ce0ab605698f320427677b458ad60b", "5c6cd98b3f3ebcb1f9c7f1c204630408",
    ],
    "copy": [
        "dnd-copy", "1081e37283d90000800003c07f3ef6bf", "6407b0e94181790501fd1e167b474872",
    ],
    "alias": [
        "dnd-link", "3085a0e285430894940527032f8b26df", "640fb0e74195791501fd1ed57b41487f",
    ],
    "context-menu": [
        "dnd-ask",
    ],
    "ew-resize": [
        "sb_h_double_arrow", "size_hor", "h_double_arrow", "col-resize",
        "left_side", "right_side", "split_h", "e-resize", "w-resize",
        "028006030e0e7ebffc7f7070c0600140",
    ],
    "ns-resize": [
        "sb_v_double_arrow", "size_ver", "v_double_arrow", "row-resize",
        "top_side", "bottom_side", "split_v", "n-resize", "s-resize",
        "00008160000006810000408080010102",
    ],
    "nwse-resize": [
        "size_fdiag", "bd_double_arrow", "top_left_corner", "bottom_right_corner",
        "nw-resize", "se-resize", "c7088f0f3e6c8088236ef8e1e3e70000",
    ],
    "nesw-resize": [
        "size_bdiag", "fd_double_arrow", "top_right_corner", "bottom_left_corner",
        "ne-resize", "sw-resize", "fcf1c3c7cd4491d801f1e1c78f100000",
    ],
    "zoom-in": [
        "zoom_in",
    ],
    "zoom-out": [
        "zoom_out",
    ],
}


def write_xcursor(path: Path, frames: list[tuple[Image.Image, int, int, int]]):
    """Write a standard XCursor binary file.

    frames: list of (RGBA PIL.Image, xhot, yhot, delay_ms)
    """
    # Header: magic "Xcur", header_size=16, version=0x00010000, ntoc
    ntoc = len(frames)
    header_size = 16
    toc_size = ntoc * 12
    offset = header_size + toc_size

    toc_entries = []
    chunks = []
    for img, xhot, yhot, delay in frames:
        img = img.convert("RGBA")
        w, h = img.size
        # XCursor expects premultiplied BGRA in little-endian uint32 (0xAARRGGBB)
        raw = img.tobytes()
        pixels = bytearray(w * h * 4)
        for i in range(0, len(raw), 4):
            r, g, b, a = raw[i], raw[i + 1], raw[i + 2], raw[i + 3]
            if a == 0:
                pr = pg = pb = 0
            elif a == 255:
                pr, pg, pb = r, g, b
            else:
                pr = (r * a + 127) // 255
                pg = (g * a + 127) // 255
                pb = (b * a + 127) // 255
            pixels[i] = pb
            pixels[i + 1] = pg
            pixels[i + 2] = pr
            pixels[i + 3] = a

        # Image chunk header = 36 bytes:
        # chunk_header(36), type(0xfffd0002), subtype(nominal size), version(1),
        # width, height, xhot, yhot, delay
        chunk = struct.pack(
            "<IIIIIIIII",
            36, 0xFFFD0002, w, 1, w, h, xhot, yhot, delay
        ) + bytes(pixels)
        toc_entries.append(struct.pack("<III", 0xFFFD0002, w, offset))
        chunks.append(chunk)
        offset += len(chunk)

    with open(path, "wb") as f:
        f.write(b"Xcur")
        f.write(struct.pack("<III", header_size, 0x00010000, ntoc))
        for entry in toc_entries:
            f.write(entry)
        for chunk in chunks:
            f.write(chunk)


def canvas(size: int):
    s = size * SUPERSAMPLE
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img), s


def finish(img: Image.Image, size: int) -> Image.Image:
    return img.resize((size, size), Image.Resampling.LANCZOS)


def pt(s: int, x: float, y: float) -> tuple[float, float]:
    """Map normalized [0..1] coordinates to supersampled canvas pixels."""
    return (x * s, y * s)


def draw_poly(draw, s, pts, fill=None, outline=None, width=1.0):
    scaled = [pt(s, x, y) for x, y in pts]
    if fill:
        draw.polygon(scaled, fill=fill)
    if outline:
        w = max(1, round(width * s / 24.0))
        draw.line(scaled + [scaled[0]], fill=outline, width=w, joint="curve")


def draw_diamond(draw, s, cx, cy, r, fill=None, outline=None, width=1.2):
    pts = [(cx, cy - r), (cx + r, cy), (cx, cy + r), (cx - r, cy)]
    draw_poly(draw, s, pts, fill=fill, outline=outline, width=width)


def draw_arrow_base(draw, s, accent, highlight_tip=False):
    """Minimalist architectural chamfered pointer (clean geometry, zero clutter)."""
    # Subtle drop shadow
    arrow = [
        (0.14, 0.08),   # Sharp tip (hotspot)
        (0.14, 0.80),   # Left vertical spine
        (0.32, 0.64),   # Inner notch
        (0.46, 0.90),   # Chamfered tail bottom-left
        (0.56, 0.85),   # Chamfered tail bottom-right
        (0.43, 0.60),   # Inner right notch
        (0.66, 0.56),   # Right wing
    ]
    shadow_pts = [(x + 0.03, y + 0.035) for x, y in arrow]
    draw_poly(draw, s, shadow_pts, fill=SHADOW)

    # Outer paper outline + matte obsidian core
    draw_poly(draw, s, arrow, fill=INK, outline=PAPER, width=1.45)

    # Signature subtle facet accent inside the wing
    if highlight_tip:
        facet = [(0.19, 0.19), (0.19, 0.54), (0.48, 0.49)]
        draw_poly(draw, s, facet, fill=accent)
    else:
        # Clean minimalist accent triangle on the right bevel facet
        facet = [(0.22, 0.25), (0.22, 0.55), (0.31, 0.49), (0.51, 0.48)]
        draw_poly(draw, s, facet, fill=(24, 29, 26, 255))
        # Crisp architectural accent diamond/pip inside lower spine
        draw_diamond(draw, s, 0.29, 0.47, 0.055, fill=accent)


def render_default(size, theme):
    img, draw, s = canvas(size)
    draw_arrow_base(draw, s, theme["accent"], highlight_tip=False)
    return finish(img, size), round(0.14 * size), round(0.08 * size)


def render_pointer(size, theme):
    """Link/action cursor: chamfered obsidian pointing hand with an accent fingertip facet.

    Index finger points up (hotspot on its tip); the other three fingers are folded
    as stepped 45-degree knuckles and the thumb juts out to the left.
    """
    img, draw, s = canvas(size)
    hand = [
        (0.30, 0.11), (0.34, 0.06), (0.41, 0.06), (0.45, 0.11),   # index tip (chamfered)
        (0.45, 0.39),                                             # index right edge
        (0.48, 0.36), (0.55, 0.36), (0.58, 0.39),                 # middle knuckle
        (0.61, 0.38), (0.67, 0.38), (0.70, 0.41),                 # ring knuckle
        (0.73, 0.41), (0.78, 0.41), (0.81, 0.45),                 # pinky knuckle
        (0.81, 0.74),                                             # back of hand
        (0.71, 0.92), (0.40, 0.92),                               # chamfered wrist
        (0.31, 0.81),                                             # heel of palm
        (0.15, 0.63), (0.15, 0.56), (0.20, 0.52),                 # thumb tip
        (0.30, 0.60),                                             # thumb root
    ]
    draw_poly(draw, s, [(x + 0.03, y + 0.035) for x, y in hand], fill=SHADOW)
    draw_poly(draw, s, hand, fill=INK, outline=PAPER, width=1.45)

    # Folded-finger creases
    crease_w = max(1, round(1.1 * s / 24.0))
    for x0, y0 in [(0.58, 0.42), (0.70, 0.44)]:
        draw.line([pt(s, x0, y0), pt(s, x0, y0 + 0.13)], fill=HAIRLINE, width=crease_w)
    # Accent facet on the index fingertip signals interactivity
    draw_poly(draw, s, [(0.345, 0.13), (0.405, 0.13), (0.405, 0.30), (0.345, 0.26)], fill=theme["accent"])
    # Signature accent pip on the back of the hand
    draw_diamond(draw, s, 0.58, 0.72, 0.065, fill=theme["accent"])
    return finish(img, size), round(0.375 * size), round(0.06 * size)


def render_text(size, theme):
    """Minimalist precision I-beam with 45-degree serif ticks & center accent diamond."""
    img, draw, s = canvas(size)
    w_outer = max(2, round(3.2 * s / 24.0))
    w_inner = max(1, round(1.5 * s / 24.0))
    # Shadow + dark backing stroke for visibility on both dark & light backgrounds
    for col, w in [(INK_DEEP, w_outer), (PAPER, w_inner)]:
        draw.line([pt(s, 0.50, 0.16), pt(s, 0.50, 0.84)], fill=col, width=w)
        draw.line([pt(s, 0.36, 0.16), pt(s, 0.64, 0.16)], fill=col, width=w)
        draw.line([pt(s, 0.36, 0.84), pt(s, 0.64, 0.84)], fill=col, width=w)
    draw_diamond(draw, s, 0.50, 0.50, 0.065, fill=theme["accent"], outline=INK_DEEP, width=0.8)
    return finish(img, size), size // 2, size // 2


def render_crosshair(size, theme):
    img, draw, s = canvas(size)
    w_out = max(2, round(3.0 * s / 24.0))
    w_in = max(1, round(1.35 * s / 24.0))
    for col, w in [(INK_DEEP, w_out), (PAPER, w_in)]:
        draw.line([pt(s, 0.50, 0.12), pt(s, 0.50, 0.37)], fill=col, width=w)
        draw.line([pt(s, 0.50, 0.63), pt(s, 0.50, 0.88)], fill=col, width=w)
        draw.line([pt(s, 0.12, 0.50), pt(s, 0.37, 0.50)], fill=col, width=w)
        draw.line([pt(s, 0.63, 0.50), pt(s, 0.88, 0.50)], fill=col, width=w)
    draw_diamond(draw, s, 0.50, 0.50, 0.06, fill=theme["accent"], outline=INK_DEEP, width=0.7)
    return finish(img, size), size // 2, size // 2


def render_wait_frame(size, theme, frame_idx, total_frames):
    """Animated minimalist rotating faceted diamond ring."""
    img, draw, s = canvas(size)
    cx, cy = 0.50, 0.50
    angle = (frame_idx / total_frames) * (2.0 * math.pi)
    # Outer matte obsidian diamond frame
    draw_diamond(draw, s, cx, cy, 0.34, fill=INK, outline=HAIRLINE, width=1.2)
    # Rotating inner faceted diamond
    r = 0.21
    rot_pts = []
    for k in range(4):
        a = angle + k * (math.pi / 2.0)
        rot_pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    draw_poly(draw, s, rot_pts, fill=None, outline=PAPER, width=1.4)
    # Two opposite accent vertices
    for k, col in [(0, theme["accent"]), (2, theme["secondary"])]:
        a = angle + k * (math.pi / 2.0)
        vx, vy = cx + r * math.cos(a), cy + r * math.sin(a)
        draw_diamond(draw, s, vx, vy, 0.065, fill=col)
    # Center static micro-diamond
    draw_diamond(draw, s, cx, cy, 0.055, fill=CREAM)
    return finish(img, size), size // 2, size // 2


def render_progress_frame(size, theme, frame_idx, total_frames):
    """Pointer + compact rotating diamond spinner in lower-right corner."""
    img, draw, s = canvas(size)
    # Slightly compact pointer
    arrow = [
        (0.10, 0.06),
        (0.10, 0.66),
        (0.25, 0.52),
        (0.36, 0.74),
        (0.45, 0.70),
        (0.34, 0.49),
        (0.54, 0.46),
    ]
    draw_poly(draw, s, [(x + 0.025, y + 0.03) for x, y in arrow], fill=SHADOW)
    draw_poly(draw, s, arrow, fill=INK, outline=PAPER, width=1.35)

    # Compact rotating diamond badge bottom-right
    cx, cy = 0.70, 0.72
    angle = (frame_idx / total_frames) * (2.0 * math.pi)
    draw_diamond(draw, s, cx, cy, 0.21, fill=INK, outline=PAPER, width=1.0)
    r = 0.12
    vx = cx + r * math.cos(angle)
    vy = cy + r * math.sin(angle)
    draw_diamond(draw, s, vx, vy, 0.055, fill=theme["accent"])
    vx2 = cx - r * math.cos(angle)
    vy2 = cy - r * math.sin(angle)
    draw_diamond(draw, s, vx2, vy2, 0.045, fill=theme["secondary"])
    return finish(img, size), round(0.10 * size), round(0.06 * size)


def render_resize(size, theme, angle_deg):
    """Minimalist geometric double-ended chamfered resize arrow at any angle."""
    img, draw, s = canvas(size)
    rad = math.radians(angle_deg)
    cos_a, sin_a = math.cos(rad), math.sin(rad)

    def rot(x, y):
        rx = x * cos_a - y * sin_a + 0.50
        ry = x * sin_a + y * cos_a + 0.50
        return (rx, ry)

    # Horizontal canonical arrow centered at (0,0)
    shape = [
        (-0.40, 0.00),
        (-0.20, -0.17),
        (-0.20, -0.06),
        (0.20, -0.06),
        (0.20, -0.17),
        (0.40, 0.00),
        (0.20, 0.17),
        (0.20, 0.06),
        (-0.20, 0.06),
        (-0.20, 0.17),
    ]
    pts = [rot(x, y) for x, y in shape]
    draw_poly(draw, s, [(x + 0.025, y + 0.025) for x, y in pts], fill=SHADOW)
    draw_poly(draw, s, pts, fill=INK, outline=PAPER, width=1.3)
    draw_diamond(draw, s, 0.50, 0.50, 0.065, fill=theme["accent"])
    return finish(img, size), size // 2, size // 2


def render_move(size, theme):
    """4-way minimalist architectural move cursor with emerald/plum center diamond."""
    img, draw, s = canvas(size)
    # 4 directional triangles around a chamfered center diamond
    for ang in (0, 90, 180, 270):
        rad = math.radians(ang)
        c, sn = math.cos(rad), math.sin(rad)
        tri = [(0.39, 0.0), (0.21, -0.13), (0.21, 0.13)]
        pts = [(x * c - y * sn + 0.50, x * sn + y * c + 0.50) for x, y in tri]
        draw_poly(draw, s, pts, fill=INK, outline=PAPER, width=1.2)
    draw_diamond(draw, s, 0.50, 0.50, 0.12, fill=theme["accent"], outline=PAPER, width=1.1)
    return finish(img, size), size // 2, size // 2


def render_grab(size, theme):
    """Minimalist open caliper diamond (ready to grab / openhand)."""
    img, draw, s = canvas(size)
    # Subtle shadow + expanded hollow diamond frame
    pts = [(0.50, 0.14), (0.86, 0.50), (0.50, 0.86), (0.14, 0.50)]
    draw_poly(draw, s, [(x + 0.025, y + 0.03) for x, y in pts], fill=SHADOW)
    draw_diamond(draw, s, 0.50, 0.50, 0.34, fill=INK, outline=PAPER, width=1.45)
    # Inner dark recess + subtle center accent pip (open/relaxed state)
    draw_diamond(draw, s, 0.50, 0.50, 0.19, fill=INK_DEEP, outline=HAIRLINE, width=1.0)
    draw_diamond(draw, s, 0.50, 0.50, 0.08, fill=theme["accent"])
    return finish(img, size), size // 2, size // 2


def render_grabbing(size, theme):
    """Minimalist clamped facet grip (actively dragging / closedhand / dnd-move)."""
    img, draw, s = canvas(size)
    # 4 inward-clamping diagonal chevron brackets around a tight filled accent core
    w_out = max(2, round(2.8 * s / 24.0))
    w_in = max(1, round(1.5 * s / 24.0))
    # Compact solid center diamond (contracted + lit with accent to signal active hold)
    core = [(0.50, 0.27), (0.73, 0.50), (0.50, 0.73), (0.27, 0.50)]
    draw_poly(draw, s, [(x + 0.025, y + 0.03) for x, y in core], fill=SHADOW)
    draw_diamond(draw, s, 0.50, 0.50, 0.23, fill=theme["accent"], outline=PAPER, width=1.5)
    draw_diamond(draw, s, 0.50, 0.50, 0.09, fill=INK)

    # 4 tight corner grip chevrons hugging the diamond
    brackets = [
        [(0.22, 0.34), (0.22, 0.22), (0.34, 0.22)],  # TL
        [(0.66, 0.22), (0.78, 0.22), (0.78, 0.34)],  # TR
        [(0.78, 0.66), (0.78, 0.78), (0.66, 0.78)],  # BR
        [(0.34, 0.78), (0.22, 0.78), (0.22, 0.66)],  # BL
    ]
    for col, w in [(INK_DEEP, w_out), (PAPER, w_in)]:
        for b in brackets:
            draw.line([pt(s, x, y) for x, y in b], fill=col, width=w, joint="curve")
    return finish(img, size), size // 2, size // 2


def render_not_allowed(size, theme):
    img, draw, s = canvas(size)
    draw_diamond(draw, s, 0.50, 0.50, 0.34, fill=INK, outline=PAPER, width=1.4)
    w = max(2, round(2.2 * s / 24.0))
    draw.line([pt(s, 0.35, 0.35), pt(s, 0.65, 0.65)], fill=ERROR, width=w)
    draw.line([pt(s, 0.65, 0.35), pt(s, 0.35, 0.65)], fill=ERROR, width=w)
    return finish(img, size), size // 2, size // 2


def render_badge_pointer(size, theme, badge_type):
    """Pointer + small chamfered badge (help / copy / alias / context-menu)."""
    img, draw, s = canvas(size)
    arrow = [
        (0.10, 0.06),
        (0.10, 0.68),
        (0.26, 0.54),
        (0.38, 0.76),
        (0.47, 0.72),
        (0.35, 0.50),
        (0.55, 0.47),
    ]
    draw_poly(draw, s, [(x + 0.025, y + 0.03) for x, y in arrow], fill=SHADOW)
    draw_poly(draw, s, arrow, fill=INK, outline=PAPER, width=1.35)

    cx, cy = 0.72, 0.72
    badge_col = theme["accent"] if badge_type in ("copy", "context-menu") else (MUSTARD if badge_type == "help" else theme["secondary"])
    draw_diamond(draw, s, cx, cy, 0.20, fill=INK, outline=badge_col, width=1.35)
    w = max(1, round(1.6 * s / 24.0))
    if badge_type == "copy":
        draw.line([pt(s, cx - 0.08, cy), pt(s, cx + 0.08, cy)], fill=CREAM, width=w)
        draw.line([pt(s, cx, cy - 0.08), pt(s, cx, cy + 0.08)], fill=CREAM, width=w)
    elif badge_type == "alias":
        draw.line([pt(s, cx - 0.07, cy + 0.06), pt(s, cx + 0.06, cy - 0.07)], fill=CREAM, width=w)
        draw.line([pt(s, cx - 0.02, cy - 0.07), pt(s, cx + 0.06, cy - 0.07)], fill=CREAM, width=w)
        draw.line([pt(s, cx + 0.06, cy - 0.07), pt(s, cx + 0.06, cy + 0.01)], fill=CREAM, width=w)
    elif badge_type == "help":
        draw.line([pt(s, cx - 0.05, cy - 0.06), pt(s, cx + 0.04, cy - 0.06), pt(s, cx + 0.04, cy), pt(s, cx, cy + 0.02)], fill=CREAM, width=w)
        draw_diamond(draw, s, cx, cy + 0.09, 0.025, fill=CREAM)
    elif badge_type == "context-menu":
        for dy in (-0.06, 0.0, 0.06):
            draw.line([pt(s, cx - 0.07, cy + dy), pt(s, cx + 0.07, cy + dy)], fill=CREAM, width=w)
    return finish(img, size), round(0.10 * size), round(0.06 * size)


def render_zoom(size, theme, zoom_in=True):
    img, draw, s = canvas(size)
    cx, cy = 0.42, 0.42
    w = max(2, round(2.2 * s / 24.0))
    draw.line([pt(s, 0.56, 0.56), pt(s, 0.84, 0.84)], fill=PAPER, width=w)
    draw_diamond(draw, s, cx, cy, 0.28, fill=INK, outline=PAPER, width=1.4)
    w_s = max(1, round(1.6 * s / 24.0))
    draw.line([pt(s, cx - 0.11, cy), pt(s, cx + 0.11, cy)], fill=theme["accent"], width=w_s)
    if zoom_in:
        draw.line([pt(s, cx, cy - 0.11), pt(s, cx, cy + 0.11)], fill=theme["accent"], width=w_s)
    return finish(img, size), round(cx * size), round(cy * size)


def build_theme(theme_id: str, theme: dict):
    out_dir = ROOT / "cursors" / theme_id
    cur_dir = out_dir / "cursors"
    if out_dir.exists():
        shutil.rmtree(out_dir)
    cur_dir.mkdir(parents=True, exist_ok=True)

    static_specs = {
        "default": render_default,
        "pointer": render_pointer,
        "text": render_text,
        "crosshair": render_crosshair,
        "move": render_move,
        "grab": render_grab,
        "grabbing": render_grabbing,
        "not-allowed": render_not_allowed,
        "help": lambda sz, th: render_badge_pointer(sz, th, "help"),
        "copy": lambda sz, th: render_badge_pointer(sz, th, "copy"),
        "alias": lambda sz, th: render_badge_pointer(sz, th, "alias"),
        "context-menu": lambda sz, th: render_badge_pointer(sz, th, "context-menu"),
        "ew-resize": lambda sz, th: render_resize(sz, th, 0),
        "ns-resize": lambda sz, th: render_resize(sz, th, 90),
        "nwse-resize": lambda sz, th: render_resize(sz, th, 45),
        "nesw-resize": lambda sz, th: render_resize(sz, th, -45),
        "zoom-in": lambda sz, th: render_zoom(sz, th, True),
        "zoom-out": lambda sz, th: render_zoom(sz, th, False),
    }

    for name, fn in static_specs.items():
        frames = []
        for sz in SIZES:
            im, xh, yh = fn(sz, theme)
            frames.append((im, xh, yh, 50))
        write_xcursor(cur_dir / name, frames)

    # Animated 12-frame spinners (wait & progress)
    total_frames = 12
    for anim_name, fn in [("wait", render_wait_frame), ("progress", render_progress_frame)]:
        frames = []
        for sz in SIZES:
            for i in range(total_frames):
                im, xh, yh = fn(sz, theme, i, total_frames)
                frames.append((im, xh, yh, 75))
        write_xcursor(cur_dir / anim_name, frames)

    # Create standard Wayland/X11/KDE symlinks
    for target, aliases in SYMLINKS.items():
        for alias in aliases:
            link_path = cur_dir / alias
            if not link_path.exists() and not link_path.is_symlink():
                os.symlink(target, link_path)

    (out_dir / "index.theme").write_text(f"""[Icon Theme]
Name={theme["display_name"]}
Comment={theme["comment"]}
Inherits=breeze_cursors
""", encoding="utf-8")

    (out_dir / "cursor.theme").write_text(f"""[Icon Theme]
Name={theme["display_name"]}
Inherits={theme_id}
""", encoding="utf-8")

    print(f"[OK] Built {theme_id}: {len(static_specs) + 2} binaries + {sum(len(v) for v in SYMLINKS.values())} symlinks")


def main():
    for tid, tcfg in THEMES.items():
        build_theme(tid, tcfg)


if __name__ == "__main__":
    main()
