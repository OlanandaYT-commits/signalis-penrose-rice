#!/usr/bin/env python3
"""Draw the PNG pieces of the Penrose boot splash into plymouth/penrose/.

Run it again after changing colours or words; the PNGs are committed so the
installer needs no Python. Needs Pillow and IBM Plex Sans / Plex Sans
Condensed (any .ttf/.otf/.woff). Fonts are only used to draw the pictures
and are not copied anywhere.

  PENROSE_FONT_DIR=/path/to/fonts tools/build-plymouth.py
"""
import os, re, subprocess, sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "plymouth" / "penrose"
LOGO = ROOT / "quickshell" / "penrose" / "assets" / "penrose-logo.svg"
# Palette Penrose.
BG, FG, FG2, LINE, SEL = "#101413", "#E4DFD3", "#ADB9B1", "#45534C", "#303B35"
SS = 4  # supersampling for the logo

def font(family, style, size):
    d = os.environ.get("PENROSE_FONT_DIR")
    if d:
        pat = re.compile(re.escape(family.replace(" ", "")) + "-" + style + r"\.(ttf|otf|woff)$", re.I)
        for p in Path(d).rglob("*"):
            if pat.search(p.name):
                return ImageFont.truetype(str(p), size)
    try:
        f = subprocess.run(["fc-match", "-f", "%{file}", f"{family}:style={style}"],
                           capture_output=True, text=True).stdout
        if f and family.split()[1].lower() in f.lower():
            return ImageFont.truetype(f, size)
    except OSError:
        pass
    sys.exit(f"font {family} {style} not found: set PENROSE_FONT_DIR")

def logo(height):
    svg = LOGO.read_text()
    w, h = (float(x) for x in re.search(r'width="([\d.]+)" height="([\d.]+)"', svg).groups())
    k = height * SS / h
    im = Image.new("RGBA", (round(w * k), round(h * k)), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for path, fill in re.findall(r'<path d="([^"]+)" fill="(#[0-9A-Fa-f]{6})"', svg):
        pts = [(float(x) * k, float(y) * k) for x, y in re.findall(r"([\d.]+) ([\d.]+)", path)]
        d.polygon(pts, fill=fill)
    return im.resize((round(w * height / h), height), Image.LANCZOS)

def text(s, fnt, color):
    l, t, r, b = fnt.getbbox(s)
    im = Image.new("RGBA", (r - l + 2, b - t + 2), (0, 0, 0, 0))
    ImageDraw.Draw(im).text((1 - l, 1 - t), s, font=fnt, fill=color)
    return im

def main():
    OUT.mkdir(parents=True, exist_ok=True)
    logo(176).save(OUT / "logo.png")
    cond = font("IBM Plex Sans Condensed", "SemiBold", 30)
    sans = font("IBM Plex Sans", "Regular", 17)
    text("PENROSE-512", cond, FG).save(OUT / "name.png")
    # Progress bar: an empty frame and a solid fill the script stretches.
    W, H = 320, 6
    fr = Image.new("RGBA", (W, H), LINE)
    ImageDraw.Draw(fr).rectangle((1, 1, W - 2, H - 2), fill=BG)
    fr.save(OUT / "bar-frame.png")
    Image.new("RGBA", (W - 2, H - 2), FG).save(OUT / "bar-fill.png")
    # Disk password prompt (LUKS), in Russian and English: the initramfs
    # has no language setting.
    text("Пароль диска", sans, FG).save(OUT / "prompt-ru.png")
    text("Disk password", sans, FG2).save(OUT / "prompt-en.png")
    box = Image.new("RGBA", (360, 40), LINE)
    ImageDraw.Draw(box).rectangle((1, 1, 358, 38), fill=BG)
    box.save(OUT / "field.png")
    dot = Image.new("RGBA", (12, 12), (0, 0, 0, 0))
    ImageDraw.Draw(dot).rectangle((2, 2, 9, 9), fill=FG)
    dot.save(OUT / "bullet.png")
    print("wrote", OUT)

main()
