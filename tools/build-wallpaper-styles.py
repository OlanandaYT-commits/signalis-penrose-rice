#!/usr/bin/env python3
"""Draws the built-in wallpaper styles (grid, radar, scan, plain) in the colours
of every profile. Needs Pillow. Output: quickshell/penrose/assets/wallpapers/
as <style>-<profile>.png (1440x900) and <style>-<profile>-2160x1440.png.

    tools/build-wallpaper-styles.py

The first style, "penrose", is the original picture drawn by
tools/build-wallpapers.py. Everything here is still: no animation, no flicker.
"""
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import profiles as P  # noqa: E402

OUT = Path(__file__).resolve().parent.parent / "quickshell/penrose/assets/wallpapers"
SIZES = {"": (1440, 900), "-2160x1440": (2160, 1440)}
STYLES = ["grid", "radar", "scan", "plain"]


def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def mix(a, b, t):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def colours(p):
    bg, line, accent = rgb(p["bg"]), rgb(p["line"]), rgb(p["accent"])
    return {"bg": bg, "faint": mix(bg, line, 0.22), "dim": mix(bg, line, 0.5),
            "line": line, "accent": accent, "panel": rgb(p["panel"])}


def draw_grid(d, w, h, c, s):
    step = 40 * s
    for x in range(0, w, step):
        for y in range(0, h, step):
            d.point((x, y), c["dim"])
            if x % (step * 4) == 0 and y % (step * 4) == 0:
                d.line([(x - 4 * s, y), (x + 4 * s, y)], c["line"], s)
                d.line([(x, y - 4 * s), (x, y + 4 * s)], c["line"], s)
    m, k = 48 * s, 36 * s  # corner brackets
    for cx, cy, dx, dy in ((m, m, 1, 1), (w - m, m, -1, 1), (m, h - m, 1, -1), (w - m, h - m, -1, -1)):
        d.line([(cx, cy), (cx + dx * k, cy)], c["line"], 2 * s)
        d.line([(cx, cy), (cx, cy + dy * k)], c["line"], 2 * s)
    d.rectangle([w // 2 - 4 * s, h // 2 - 4 * s, w // 2 + 4 * s, h // 2 + 4 * s], outline=c["accent"], width=s)


def draw_radar(d, w, h, c, s):
    cx, cy = int(w * 0.68), int(h * 0.5)
    for i, r in enumerate((90, 180, 270, 360, 450)):
        r *= s
        d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=c["dim"] if i % 2 else c["faint"], width=s)
    d.line([(cx - 470 * s, cy), (cx + 470 * s, cy)], c["faint"], s)
    d.line([(cx, cy - 470 * s), (cx, cy + 470 * s)], c["faint"], s)
    for a in range(0, 360, 10):  # ticks on the outer ring
        r1, r2 = 450 * s, (462 if a % 30 == 0 else 456) * s
        t = math.radians(a)
        d.line([(cx + r1 * math.cos(t), cy + r1 * math.sin(t)), (cx + r2 * math.cos(t), cy + r2 * math.sin(t))], c["line"], s)
    t = math.radians(-35)  # one still sweep line and one contact
    d.line([(cx, cy), (cx + 450 * s * math.cos(t), cy + 450 * s * math.sin(t))], c["line"], s)
    px, py = cx + 270 * s * math.cos(math.radians(-70)), cy + 270 * s * math.sin(math.radians(-70))
    d.rectangle([px - 5 * s, py - 5 * s, px + 5 * s, py + 5 * s], fill=c["accent"])


def draw_scan(d, w, h, c, s):
    for y in range(0, h, 4 * s):
        d.line([(0, y), (w, y)], c["faint"] if (y // (4 * s)) % 2 else c["bg"], s)
    rnd = random.Random(7)
    x, y0 = 80 * s, h - 120 * s  # barcode strip, lower left
    for _ in range(46):
        bw = rnd.choice((1, 1, 2, 3)) * s
        d.rectangle([x, y0, x + bw - 1, y0 + 40 * s], fill=c["line"])
        x += bw + rnd.choice((2, 3, 4)) * s
    d.rectangle([80 * s, y0 + 50 * s, 80 * s + 56 * s, y0 + 54 * s], fill=c["accent"])
    d.line([(0, int(h * 0.62)), (w, int(h * 0.62))], c["dim"], 2 * s)


def draw_plain(d, w, h, c, s):
    cx, cy, r = int(w * 0.82), int(h * 0.78), 70 * s
    pts = [(cx + r * math.cos(math.radians(a)), cy + r * math.sin(math.radians(a))) for a in (-90, 30, 150)]
    d.polygon(pts, outline=c["line"], width=2 * s)
    mid = [((pts[i][0] + pts[(i + 1) % 3][0]) / 2, (pts[i][1] + pts[(i + 1) % 3][1]) / 2) for i in range(3)]
    d.polygon(mid, outline=c["dim"], width=s)
    d.rectangle([cx - 3 * s, cy - 3 * s, cx + 3 * s, cy + 3 * s], fill=c["accent"])


DRAW = {"grid": draw_grid, "radar": draw_radar, "scan": draw_scan, "plain": draw_plain}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for pid in P.ORDER:
        c = colours(P.PROFILES[pid])
        for style in STYLES:
            for suffix, (w, h) in SIZES.items():
                s = 1 if not suffix else 2 if w > 2000 else 1
                im = Image.new("RGB", (w, h), c["bg"])
                DRAW[style](ImageDraw.Draw(im), w, h, c, s)
                im.save(OUT / f"{style}-{pid}{suffix}.png")
    return 0


if __name__ == "__main__":
    sys.exit(main())
