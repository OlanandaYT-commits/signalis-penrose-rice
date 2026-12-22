#!/usr/bin/env python3
"""Makes the Penrose menu sounds (quickshell/penrose/assets/sounds/*.wav).

The sounds are synthesised here from plain sine waves and filtered noise;
nothing is taken from the game. They are short, quiet and start softly, so
there is no sharp pop. Run after changing a recipe:  python3 tools/build-sounds.py
"""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 44100
OUT = Path(__file__).resolve().parent.parent / "quickshell/penrose/assets/sounds"


def tone(ms, start_hz, end_hz, peak, noise=0.0, seed=512):
    """A sine that glides from start_hz to end_hz and dies away, plus a
    little smoothed noise for the feel of a key."""
    rng = random.Random(seed)
    n = int(RATE * ms / 1000)
    attack = int(RATE * 0.002)
    phase, low, out = 0.0, 0.0, []
    for i in range(n):
        t = i / n
        phase += 2 * math.pi * (start_hz + (end_hz - start_hz) * t) / RATE
        low += 0.25 * (rng.uniform(-1, 1) - low)
        env = min(1.0, i / attack) * math.exp(-5 * t) * (1 - t)
        out.append(peak * env * ((1 - noise) * math.sin(phase) + noise * low * 2))
    return out


def save(name, samples):
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples))


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    save("click", tone(28, 1150, 900, 0.16, noise=0.35))
    save("tick", tone(16, 1700, 1500, 0.09, noise=0.25))
    save("open", tone(70, 520, 780, 0.12))
    save("close", tone(60, 700, 460, 0.10))
