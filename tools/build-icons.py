#!/usr/bin/env python3
"""Draws the Penrose icon theme in the colours of every colour profile.

One theme per profile: themes/icons/Penrose-<profile>/ with flat SVG icons for
folders, files and the trash. It inherits from other icon themes (Papirus,
Adwaita, hicolor), so every other icon still exists; only these are replaced.
Needs only the standard library.

    tools/build-icons.py
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import profiles as P  # noqa: E402

OUT = Path(__file__).resolve().parent.parent / "themes/icons"
INHERITS = "Papirus-Dark,Papirus,Adwaita,breeze-dark,hicolor"

# Folder glyphs: name -> list of SVG shapes in a 48x48 box, drawn with `fg` on the folder body.
GLYPHS = {
    "folder": "",
    "folder-documents": '<path d="M19 22h10v2H19zm0 5h10v2H19zm0 5h7v2h-7z"/>',
    "folder-download": '<path d="M22.5 20h3v8h4L24 35l-5.500-7h4z"/>',
    "folder-pictures": '<path d="M17 33l6-8 4 5 3-3 4 6z"/><circle cx="29" cy="23" r="2"/>',
    "folder-music": '<path d="M26 20v10.500a3 3 0 1 1-2-2.800V22l8-2v8.500a3 3 0 1 1-2-2.800V20z"/>',
    "folder-videos": '<path d="M20 21l10 6.500L20 34z"/>',
    "folder-publicshare": '<circle cx="24" cy="28" r="6" fill="none" stroke="{fg}" stroke-width="2"/><path d="M18 28h12M24 22v12" stroke="{fg}" stroke-width="1.500"/>',
    "folder-templates": '<path d="M19 22h10v2H19zm0 5h4v2h-4zm6 0h4v2h-4zm-6 5h10v2H19z"/>',
    "user-home": '<path d="M24 20l-9 8h3v7h6v-5h0v5h6v-7h3z"/>',
    "user-desktop": '<path d="M17 22h14v9H17zm4 11h6v2h-6z"/>',
}

FILES = {  # name -> inner shapes of a sheet of paper
    "text-x-generic": '<path d="M16 22h16v2H16zm0 5h16v2H16zm0 5h10v2H16z"/>',
    "image-x-generic": '<path d="M15 35l8-11 5 6 4-4 6 9z"/><circle cx="33" cy="20" r="2.500"/>',
    "audio-x-generic": '<path d="M26 18v14a4 4 0 1 1-2-3.500V22l10-3v10a4 4 0 1 1-2-3.500V18z"/>',
    "video-x-generic": '<path d="M19 22l12 7-12 7z"/>',
    "package-x-generic": '<path d="M16 21h16v14H16zM22 21v14M26 21v14" fill="none" stroke="{fg}" stroke-width="2"/>',
    "application-x-executable": '<path d="M18 22l-3 6 3 6M30 22l3 6-3 6M26 20l-4 16" fill="none" stroke="{fg}" stroke-width="2"/>',
    "application-pdf": '<path d="M16 22h16v2H16zm0 5h16v2H16z"/><rect x="16" y="32" width="9" height="4" fill="{accent}"/>',
}

ALIASES = {  # more names that show the same drawing
    "folder": ["inode-directory", "folder-open", "folder-remote", "folder-saved-search"],
    "text-x-generic": ["text-plain", "x-office-document", "text-x-script"],
    "image-x-generic": ["image-png", "image-jpeg"],
    "audio-x-generic": ["audio-x-mp3"],
    "video-x-generic": ["video-mp4"],
    "package-x-generic": ["application-zip", "application-x-compressed-tar", "application-x-archive"],
}


def folder_svg(c, glyph):
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48">
<path d="M4 12h15l4 4h21v26H4z" fill="{c["line"]}"/>
<path d="M4 17h40v25H4z" fill="{c["panel"]}" stroke="{c["line"]}" stroke-width="2" stroke-linejoin="miter"/>
<path d="M4 12h15l3 3H4z" fill="{c["accent"]}"/>
<g fill="{c["fg"]}">{glyph.format(fg=c["fg"], accent=c["accent"])}</g>
</svg>
'''


def file_svg(c, glyph):
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48">
<path d="M10 4h20l10 10v30H10z" fill="{c["panel"]}" stroke="{c["line"]}" stroke-width="2" stroke-linejoin="miter"/>
<path d="M30 4v10h10z" fill="{c["line"]}"/>
<rect x="10" y="4" width="4" height="10" fill="{c["accent"]}"/>
<g fill="{c["fg"]}">{glyph.format(fg=c["fg"], accent=c["accent"])}</g>
</svg>
'''


def trash_svg(c, full):
    lid = f'<path d="M10 12h28v4H10z" fill="{c["line"]}"/><path d="M19 8h10v4H19z" fill="{c["line"]}"/>'
    body = f'<path d="M13 16h22l-2 28H15z" fill="{c["panel"]}" stroke="{c["line"]}" stroke-width="2"/>'
    ribs = f'<path d="M20 21v18M24 21v18M28 21v18" stroke="{c["muted"]}" stroke-width="2"/>'
    mark = f'<rect x="10" y="12" width="28" height="2" fill="{c["accent"]}"/>' if full else ""
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48">{body}{ribs}{lid}{mark}</svg>\n'


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)


def build(pid):
    c = P.PROFILES[pid]
    root = OUT / f"Penrose-{pid}"
    names = P.PROFILES[pid]["name"]
    places = root / "scalable/places"
    mimes = root / "scalable/mimetypes"
    for name, glyph in GLYPHS.items():
        write(places / f"{name}.svg", folder_svg(c, glyph))
    for name in ALIASES["folder"]:
        write(places / f"{name}.svg", folder_svg(c, ""))
    write(places / "user-trash.svg", trash_svg(c, False))
    write(places / "user-trash-full.svg", trash_svg(c, True))
    for name, glyph in FILES.items():
        write(mimes / f"{name}.svg", file_svg(c, glyph))
        for alias in ALIASES.get(name, []):
            write(mimes / f"{alias}.svg", file_svg(c, glyph))
    write(root / "index.theme", f"""[Icon Theme]
Name=Penrose {names[1]}
Name[ru]=Penrose {names[0]}
Comment=Folders and files in the colours of the Penrose profile "{names[1]}"
Inherits={INHERITS}
Directories=scalable/places,scalable/mimetypes

[scalable/places]
Context=Places
Size=48
MinSize=16
MaxSize=512
Type=Scalable

[scalable/mimetypes]
Context=MimeTypes
Size=48
MinSize=16
MaxSize=512
Type=Scalable
""")


def main():
    for pid in P.ORDER:
        build(pid)
    return 0


if __name__ == "__main__":
    sys.exit(main())
