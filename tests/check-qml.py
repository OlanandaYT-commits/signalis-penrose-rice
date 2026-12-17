#!/usr/bin/env python3
"""Checks the Penrose Quickshell files without Quickshell itself.

1. Every .qml file must parse (qmlformat reads it; a syntax error fails).
2. Photosensitivity rules from the project: nothing may blink or loop.
   - every TextInput/TextEdit needs `cursorDelegate:` (Qt's own cursor blinks)
   - no animation that loops forever (`loops: Animation.Infinite`)
   - no Timer that flips `visible`/`opacity` on its own
3. Security: every `Text` must set `textFormat`. Qt shows text that looks like
   HTML as rich text, and rich text can load pictures from the web. Wi-Fi
   names, Bluetooth names, notifications, track titles, QR codes and
   polkit messages come from other people, so they must be plain text.

Usage: tests/check-qml.py [QMLFORMAT]   (default: qmlformat or pyside6-qmlformat)
"""
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
QML_DIR = ROOT / "quickshell" / "penrose"


def find_qmlformat():
    if len(sys.argv) > 1:
        return sys.argv[1]
    for name in ("qmlformat", "qmlformat6", "pyside6-qmlformat"):
        path = shutil.which(name)
        if path:
            return path
    sys.exit("check-qml: qmlformat not found (pip install PySide6-Essentials)")


def blocks(text, opener):
    """Yields the text of every `opener {...}` block, braces balanced."""
    for m in re.finditer(r"\b" + opener + r"\s*\{", text):
        depth, i = 0, m.end() - 1
        while i < len(text):
            if text[i] == "{":
                depth += 1
            elif text[i] == "}":
                depth -= 1
                if depth == 0:
                    yield m.start(), text[m.start():i + 1]
                    break
            i += 1


def line_of(text, pos):
    return text.count("\n", 0, pos) + 1


def main():
    qmlformat = find_qmlformat()
    files = sorted(QML_DIR.rglob("*.qml"))
    problems = []
    for f in files:
        rel = f.relative_to(ROOT)
        res = subprocess.run([qmlformat, str(f)], capture_output=True, text=True)
        if res.returncode != 0:
            problems.append(f"{rel}: does not parse\n{res.stderr.strip()}")
            continue
        text = f.read_text(encoding="utf-8")
        for kind in ("TextInput", "TextEdit"):
            for pos, block in blocks(text, kind):
                if "cursorDelegate" not in block:
                    problems.append(f"{rel}:{line_of(text, pos)}: {kind} without cursorDelegate (default cursor blinks)")
        for m in re.finditer(r"loops\s*:\s*Animation\.Infinite", text):
            problems.append(f"{rel}:{line_of(text, m.start())}: animation loops forever")
        for pos, block in blocks(text, "Text"):
            if "textFormat" not in block:
                problems.append(f"{rel}:{line_of(text, pos)}: Text without textFormat (set Text.PlainText)")
        for pos, block in blocks(text, "Timer"):
            if "repeat: true" in block and re.search(r"\b(visible|opacity)\s*=", block):
                problems.append(f"{rel}:{line_of(text, pos)}: repeating Timer changes visible/opacity (blinking)")
    for p in problems:
        print(p)
    print(f"check-qml: {len(files)} files, {len(problems)} problem(s)")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
