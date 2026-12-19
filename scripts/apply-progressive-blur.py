#!/usr/bin/env python3
"""Apply Taller Facetado progressive top-bar blur to any desktop wallpaper.
Usage: python3 scripts/apply-progressive-blur.py input.jpg output.png [--height 0.075]
"""
import argparse
from PIL import Image, ImageFilter, ImageDraw

def main():
    p = argparse.ArgumentParser(description="Add progressive top-bar blur for transparent KDE Plasma panels.")
    p.add_argument("input", help="Path to source wallpaper")
    p.add_argument("output", help="Path to output PNG")
    p.add_argument("--height", type=float, default=0.075, help="Fraction of height for top blur fade (default 0.075)")
    p.add_argument("--radius", type=int, default=18, help="Gaussian blur radius (default 18)")
    args = p.parse_args()

    img = Image.open(args.input).convert("RGBA")
    w, h = img.size
    band_h = max(48, int(h * args.height))
    blurred = img.filter(ImageFilter.GaussianBlur(radius=args.radius))
    glaze = Image.new("RGBA", (w, h), (11, 13, 12, 115))
    blurred_dark = Image.alpha_composite(blurred, glaze)

    mask = Image.new("L", (w, h), 0)
    draw = ImageDraw.Draw(mask)
    for y in range(band_h):
        t = 1.0 - (y / float(band_h))
        alpha = int(255 * (t ** 1.6))
        draw.line([(0, y), (w, y)], fill=alpha)

    out = Image.composite(blurred_dark, img, mask).convert("RGB")
    out.save(args.output, "PNG", optimize=True)
    print(f"[+] Saved progressive-blur wallpaper to {args.output}")

if __name__ == "__main__":
    main()
