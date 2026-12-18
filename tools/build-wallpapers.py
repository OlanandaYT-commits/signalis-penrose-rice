#!/usr/bin/env python3
"""Recolours the Penrose wallpapers for the other colour profiles.

The original wallpaper uses exactly six colours; each is swapped for the
matching colour of the profile, so the picture keeps its shape and the mood
changes. Needs Pillow. Output: quickshell/penrose/assets/wallpapers/.

    tools/build-wallpapers.py
"""
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import profiles as P  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "quickshell/penrose/assets"
# original colour -> role in the profile
ROLES = {(16, 20, 19): "bg", (25, 32, 30): "panel", (48, 59, 53): "hover",
         (69, 83, 76): "line", (120, 135, 128): "faint", (173, 185, 177): "fg2"}


def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def recolour(src, pid):
    p = P.PROFILES[pid]
    values = dict(p, faint=p["bright"][0])
    table = {k: rgb(values[v]) for k, v in ROLES.items()}
    im = Image.open(src).convert("RGB")
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            px[x, y] = table[px[x, y]]
    return im


def main():
    out = ASSETS / "wallpapers"
    out.mkdir(exist_ok=True)
    for pid in P.ORDER:
        if pid == "penrose":
            continue
        recolour(ASSETS / "penrose-wallpaper.png", pid).save(out / f"{pid}.png")
        recolour(ASSETS / "penrose-wallpaper-2160x1440.png", pid).save(out / f"{pid}-2160x1440.png")
    return 0


if __name__ == "__main__":
    sys.exit(main())
