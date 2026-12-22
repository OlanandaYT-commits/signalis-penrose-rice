#!/usr/bin/env python3
"""Draws the built-in wallpaper styles (grid, radar, scan, plain, orbit, tower,
bulkhead, tribar) in the colours of every profile. Needs Pillow. Output: quickshell/penrose/assets/wallpapers/
as <style>-<profile>.png (1440x900) and <style>-<profile>-2160x1440.png.

    tools/build-wallpaper-styles.py

The first style, "penrose", is the original picture drawn by
tools/build-wallpapers.py. Everything here is still: no animation, no flicker.
The four scenes (orbit, tower, bulkhead, tribar) are original pixel art: drawn
at half size with ordered dither between neighbouring tones, then doubled.
Nothing in them comes from the game's files or other people's pictures.
"""
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import profiles as P  # noqa: E402

OUT = Path(__file__).resolve().parent.parent / "quickshell/penrose/assets/wallpapers"
SIZES = {"": (1440, 900), "-2160x1440": (2160, 1440)}
STYLES = ["grid", "radar", "scan", "plain"]
SCENES = ["orbit", "tower", "bulkhead", "tribar"]
ART = 2  # one art pixel of a scene, in picture pixels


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


# ---- Scenes (pixel art) ---------------------------------------------------

BAYER = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + 0.5) / 16


def ramp(p):
    """Tones from the background towards the text colour. Neighbours are close,
    so dither between them never makes a harsh pattern."""
    bg, hover, line, fg = rgb(p["bg"]), rgb(p["hover"]), rgb(p["line"]), rgb(p["fg"])
    return [bg, mix(bg, hover, 0.3), mix(bg, hover, 0.65), hover, mix(hover, line, 0.55),
            line, mix(line, fg, 0.2), mix(line, fg, 0.45)]


def canvas(level, w, h):
    return np.full((h, w), float(level))


def dither(level, tones):
    h, w = level.shape
    thr = np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]
    idx = np.clip(np.floor(level + thr), 0, len(tones) - 1).astype(int)
    return Image.fromarray(np.array(tones, dtype=np.uint8)[idx], "RGB")


def mask(w, h, points):
    m = Image.new("1", (w, h), 0)
    ImageDraw.Draw(m).polygon([(round(x), round(y)) for x, y in points], fill=1)
    return np.array(m, dtype=bool)


def stars(d, w, h, tones, seed, n, floor=1.0):
    rnd = random.Random(seed)
    for _ in range(n):
        x, y = rnd.randrange(w), rnd.randrange(int(h * floor))
        d.point((x, y), tones[rnd.choice((3, 4, 4, 5, 5, 6))])


def scene_orbit(w, h, p, t):
    cx, cy, r = w * 0.74, h * 1.02, h * 0.66
    yy, xx = np.mgrid[0:h, 0:w]
    dx, dy = (xx - cx) / r, (yy - cy) / r
    rr = dx * dx + dy * dy
    z = np.sqrt(np.clip(1 - rr, 0, 1))
    light = np.clip(-0.55 * dx - 0.72 * dy + 0.42 * z, 0, 1)  # sun upper left
    bands = 0.45 * np.sin((dy * 0.92 - dx * 0.2) * 21) + 0.3 * np.sin((dy - dx * 0.12) * 47)
    level = canvas(0, w, h)
    planet = rr <= 1
    level[planet] = np.clip(0.4 + light[planet] * 5.4 + bands[planet] * light[planet] * 1.3, 0.4, 6)
    halo = (rr > 1) & (rr < 1.05) & (-dx - dy > 0.2)
    level[halo] = 1.2
    im = dither(level, t)
    d = ImageDraw.Draw(im)
    sky = Image.new("RGB", (w, h))
    stars(ImageDraw.Draw(sky), w, h, t, 11, w * h // 2400)
    im.paste(sky, (0, 0), Image.fromarray(((~(rr <= 1.06)) & (np.array(sky).sum(2) > 0))))
    d.arc([cx - r, cy - r, cx + r, cy + r], 180, 290, fill=t[6])
    # one orbit: the far side of the ellipse hides behind the planet
    a, b, tilt = r * 1.5, r * 0.42, math.radians(-17)
    def orbit(q):
        x, y = a * math.cos(q), b * math.sin(q)
        return (cx + x * math.cos(tilt) - y * math.sin(tilt), cy - r * 0.42 + x * math.sin(tilt) + y * math.cos(tilt))
    for i in range(720):
        q = math.radians(i / 2)
        x, y = orbit(q)
        if math.sin(q) < 0 and (x - cx) ** 2 + (y - cy) ** 2 < r * r:
            continue
        d.point((round(x), round(y)), t[5])
    # a small survey ship on the orbit, nose along it
    q = math.radians(232)
    x, y = orbit(q)
    nx, ny = orbit(q + 0.02)
    ang = math.atan2(ny - y, nx - x)
    u = h / 450
    def at(px, py):
        return (x + u * (px * math.cos(ang) - py * math.sin(ang)), y + u * (px * math.sin(ang) + py * math.cos(ang)))
    d.polygon([at(17, 0), at(7, -4), at(-9, -4), at(-12, -9), at(-15, -9), at(-14, 9), at(-12, 9), at(-9, 4), at(7, 4)],
              fill=t[2], outline=t[7])
    d.line([at(-4, -4), at(-4, 4)], t[5])
    ax, ay = at(9, 0)
    d.rectangle([ax - 1, ay - 1, ax + 1, ay + 1], fill=rgb(p["accent"]))
    # measuring marks, upper left
    m, k = round(h * 0.07), round(h * 0.035)
    d.line([(m, m + k), (m, m), (m + k, m)], t[5])
    for i in range(9):
        d.line([(m + i * 6, m + k + 8), (m + i * 6, m + k + (14 if i % 4 == 0 else 11))], t[4])
    return im


def ridge(w, base, rough, seed, peaks):
    """A mountain line: fixed peaks joined by midpoint displacement."""
    rnd = random.Random(seed)
    pts = [(x * w, y) for x, y in peaks]
    step = rough
    for _ in range(6):
        out = [pts[0]]
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            out += [((x0 + x1) / 2, (y0 + y1) / 2 + rnd.uniform(-step, step)), (x1, y1)]
        pts, step = out, step * 0.52
    return pts


def scene_tower(w, h, p, t):
    yy, xx = np.mgrid[0:h, 0:w]
    level = 0.1 + np.clip((yy / h - 0.15) / 0.55, 0, 1) * 2.1  # sky lifts to the horizon
    far = ridge(w, 0, h * 0.05, 3, [(0, h * .66), (.17, h * .50), (.31, h * .62), (.47, h * .55), (.6, h * .68), (.83, h * .47), (1, h * .60)])
    mid = ridge(w, 0, h * 0.045, 5, [(0, h * .74), (.2, h * .70), (.38, h * .80), (.56, h * .74), (.71, h * .62), (.86, h * .73), (1, h * .70)])
    near = ridge(w, 0, h * 0.02, 9, [(0, h * .84), (.3, h * .90), (.55, h * .87), (.8, h * .93), (1, h * .88)])
    for line, tone, drop in ((far, 3.0, -1.1), (mid, 2.0, -1.2), (near, 0.7, -0.6)):
        m = mask(w, h, line + [(w, h), (0, h)])
        top = np.interp(np.arange(w), [q[0] for q in line], [q[1] for q in line])
        depth = np.clip((yy - top[None, :]) / (h * 0.22), 0, 1)
        level[m] = (tone + drop * depth)[m]
    im = dither(level, t)
    d = ImageDraw.Draw(im)
    sky = Image.new("RGB", (w, h))
    stars(ImageDraw.Draw(sky), w, h, t, 21, w * h // 4200, 0.4)
    im.paste(sky, (0, 0), Image.fromarray(np.array(sky).sum(2) > 0))
    for line, tone in ((far, 4), (mid, 5), (near, 4)):
        d.line([(round(x), round(y)) for x, y in line], fill=t[tone])
    # lattice mast on the middle summit
    mx = 0.71 * w
    foot = float(np.interp(mx, [q[0] for q in mid], [q[1] for q in mid])) + 3
    top = h * 0.2
    half = lambda y: 1 + (y - top) / (foot - top) * h * 0.035
    y = foot
    side = 1
    while y - top > 8:
        ny = y - max(6, half(y) * 1.5)
        ny = max(ny, top)
        d.line([(mx - side * half(y), y), (mx + side * half(ny), ny)], t[5])
        d.line([(mx - half(ny), ny), (mx + half(ny), ny)], t[5])
        y, side = ny, -side
    for sgn in (-1, 1):
        d.line([(mx + sgn * half(foot), foot), (mx + sgn, top)], t[7])
    d.line([(mx, top), (mx, top - h * 0.035)], t[7])
    ly = round(top - h * 0.035)
    d.rectangle([mx - 2, ly - 4, mx + 2, ly], fill=rgb(p["accent"]))
    for yk in (top + h * 0.05, top + h * 0.1):  # dishes
        d.pieslice([mx - half(yk) - 9, yk - 7, mx - half(yk) + 3, yk + 7], 90, 270, fill=t[4], outline=t[6])
    # a small hut with one lit window, and still snow
    hx, hy = round(mx - h * 0.1), round(float(np.interp(mx - h * 0.1, [q[0] for q in mid], [q[1] for q in mid])))
    d.rectangle([hx, hy - 9, hx + 24, hy + 3], fill=t[1], outline=t[5])
    d.line([(hx - 2, hy - 10), (hx + 26, hy - 10)], t[6])
    d.rectangle([hx + 15, hy - 5, hx + 19, hy - 2], fill=t[7])
    rnd = random.Random(33)
    for _ in range(w * h // 1100):
        x, y = rnd.randrange(w), rnd.randrange(h)
        d.point((x, y), t[rnd.choice((3, 4, 5))])
    return im


def octagon(cx, cy, rx, ry, cut=0.29):
    kx, ky = rx * (1 - cut * 2 * ry / (rx + ry)), ry * (1 - cut * 2 * ry / (rx + ry))
    return [(cx - kx, cy - ry), (cx + kx, cy - ry), (cx + rx, cy - ky), (cx + rx, cy + ky),
            (cx + kx, cy + ry), (cx - kx, cy + ry), (cx - rx, cy + ky), (cx - rx, cy - ky)]


def scene_bulkhead(w, h, p, t):
    cx, cy = w * 0.64, h * 0.47
    frames = [(h * 1.5 * s, h * 1.0 * s) for s in (1.0, 0.66, 0.45, 0.32, 0.235)]
    level = canvas(0, w, h)
    for i, (rx, ry) in enumerate(frames):  # each section a little brighter: light at the far end
        level[mask(w, h, octagon(cx, cy, rx, ry))] = 0.35 + i * 0.5
    near, far = octagon(cx, cy, *frames[0]), octagon(cx, cy, *frames[-1])
    floor = mask(w, h, [far[5], far[4], near[4], near[5]])  # the deck, darker than the walls
    level[floor] = np.maximum(level[floor] - 0.6, 0)
    im = dither(level, t)
    d = ImageDraw.Draw(im)
    for a, b in zip(octagon(cx, cy, *frames[0]), octagon(cx, cy, *frames[-1])):
        d.line([a, b], t[3])
    for i, (rx, ry) in enumerate(frames):
        o = octagon(cx, cy, rx, ry)
        d.line(o + [o[0]], fill=t[5], width=2 if i < 3 else 1)
        o = octagon(cx, cy, rx * 0.955, ry * 0.955)
        d.line(o + [o[0]], fill=t[3])
    # the door at the end
    rx, ry = frames[-1][0] * 0.82, frames[-1][1] * 0.82
    d.polygon(octagon(cx, cy, rx, ry), fill=t[2], outline=t[6])
    d.line([(cx, cy - ry), (cx, cy + ry)], t[0], 3)
    for sgn in (-1, 1):
        d.rectangle([cx + sgn * rx * 0.55 - rx * 0.22, cy - ry * 0.5, cx + sgn * rx * 0.55 + rx * 0.22, cy - ry * 0.22], outline=t[5])
        d.line([(cx + sgn * rx * 0.12, cy - ry * 0.08), (cx + sgn * rx * 0.12, cy + ry * 0.2)], t[7], 2)
        for k in range(4):
            y = cy + ry * (0.45 + k * 0.1)
            d.line([(cx + sgn * rx * 0.3, y), (cx + sgn * rx * 0.75, y)], t[4])
    # status lamp over the door
    ly = cy - ry - h * 0.022
    d.rectangle([cx - 14, ly - 3, cx + 14, ly + 3], fill=t[1], outline=t[5])
    d.rectangle([cx - 10, ly - 1, cx - 3, ly + 1], fill=rgb(p["accent"]))
    return im


# The flat tribar of assets/penrose-logo.svg (86.6 x 100): (tone, points).
TRIBAR = [
    (2, [(14.43, 0), (86.6, 41.67), (72.17, 50), (0, 8.33)]),
    (1, [(86.6, 58.33), (72.17, 66.67), (72.17, 50), (86.6, 41.67)]),
    (0, [(0, 25), (72.17, 66.67), (72.17, 50), (0, 8.33)]),
    (2, [(57.74, 41.67), (72.17, 50), (14.43, 83.33), (0, 75)]),
    (1, [(72.17, 66.67), (14.43, 100), (14.43, 83.33), (72.17, 50)]),
    (0, [(0, 91.67), (14.43, 100), (14.43, 83.33), (0, 75)]),
    (2, [(14.43, 0), (28.87, 8.33), (14.43, 16.67), (0, 8.33)]),
    (1, [(28.87, 75), (14.43, 83.33), (14.43, 16.67), (28.87, 8.33)]),
    (0, [(0, 75), (14.43, 83.33), (14.43, 16.67), (0, 8.33)]),
    (2, [(14.43, 0), (43.3, 16.67), (28.87, 25), (0, 8.33)]),
    (0, [(0, 25), (28.87, 41.67), (28.87, 25), (0, 8.33)]),
]


def scene_tribar(w, h, p, t):
    k = h * 0.0062
    ox, oy = w * 0.68 - 43.3 * k, h * 0.5 - 50 * k
    at = lambda pts: [(round(ox + x * k), round(oy + y * k)) for x, y in pts]
    cx, cy = ox + 28.87 * k, oy + 50 * k  # centre of the three bars
    yy, xx = np.mgrid[0:h, 0:w]
    level = np.clip(1.0 - np.hypot(xx - cx, yy - cy) / (h * 0.75), 0, 1) * 1.4
    for tone, pts in TRIBAR:
        m = mask(w, h, at(pts))
        x0, x1 = min(q[0] for q in pts), max(q[0] for q in pts)
        fade = ((xx - ox) / k - x0) / (x1 - x0)
        level[m] = (2.0 + tone * 1.7 + 0.7 * (0.5 - fade))[m]
    im = dither(level, t)
    d = ImageDraw.Draw(im)
    R = h * 0.43
    d.ellipse([cx - R, cy - R, cx + R, cy + R], outline=t[3])
    for deg in range(0, 360, 6):
        q = math.radians(deg)
        r2 = R + (9 if deg % 30 == 0 else 4)
        d.line([(cx + R * math.cos(q), cy + R * math.sin(q)), (cx + r2 * math.cos(q), cy + r2 * math.sin(q))], t[4])
    d.line([(0, cy), (cx - R - 14, cy)], t[2])
    d.line([(cx + R + 14, cy), (w, cy)], t[2])
    d.rectangle([cx - 2, cy - 2, cx + 2, cy + 2], fill=rgb(p["accent"]))
    return im


SCENE = {"orbit": scene_orbit, "tower": scene_tower, "bulkhead": scene_bulkhead, "tribar": scene_tribar}


def scene(style, p, w, h):
    small = SCENE[style](w // ART, h // ART, p, ramp(p))
    return small.resize((w, h), Image.NEAREST)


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
        for style in SCENES:
            for suffix, size in SIZES.items():
                scene(style, P.PROFILES[pid], *size).save(OUT / f"{style}-{pid}{suffix}.png")
    return 0


if __name__ == "__main__":
    sys.exit(main())
