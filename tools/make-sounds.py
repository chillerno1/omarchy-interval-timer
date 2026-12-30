#!/usr/bin/env python3
"""Draws the three end signals into app/sounds. Needs ffmpeg for the .oga files."""
import math, pathlib, struct, subprocess, tempfile, wave

RATE = 48000
OUT = pathlib.Path(__file__).resolve().parent.parent / "app" / "sounds"


def strike(buf, at, freq, length, gain, partials):
    """A struck note: a fast attack, then each partial dies away on its own."""
    start = int(at * RATE)
    for i in range(int(length * RATE)):
        t = i / RATE
        attack = min(1.0, t / 0.004)
        tail = min(1.0, (length - t) / 0.03)
        v = sum(a * math.sin(2 * math.pi * freq * m * t) * math.exp(-t * d) for m, a, d in partials)
        buf[start + i] += gain * attack * tail * v


SOFT = [(1, 1.0, 3.0), (2, 0.35, 5.0), (3, 0.12, 8.0)]
BELL = [(0.5, 0.35, 1.6), (1, 1.0, 2.2), (2.0, 0.5, 3.4), (2.76, 0.45, 4.6), (5.4, 0.2, 8.0)]
BEEP = [(1, 1.0, 0.0), (3, 0.18, 0.0)]


def chime(b):
    strike(b, 0.00, 659.26, 1.0, 0.8, SOFT)
    strike(b, 0.18, 880.00, 1.0, 0.8, SOFT)
    strike(b, 0.36, 1318.51, 1.5, 0.8, SOFT)


def bell(b):
    strike(b, 0.0, 740.0, 2.4, 1.0, BELL)


def beeps(b):
    for n in range(3):
        strike(b, n * 0.22, 1760.0, 0.12, 0.8, BEEP)
    strike(b, 0.66, 2349.3, 0.32, 0.8, BEEP)


# The beeps hold their level where the others die away, so they get less of it.
for name, seconds, draw, level in (("chime", 1.9, chime, 0.85), ("bell", 2.4, bell, 0.85), ("beeps", 1.0, beeps, 0.4)):
    buf = [0.0] * int(seconds * RATE + 1)
    draw(buf)
    peak = max(abs(v) for v in buf)
    with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
        with wave.open(tmp.name, "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
            w.writeframes(b"".join(struct.pack("<h", int(v / peak * level * 32767)) for v in buf))
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", tmp.name, "-c:a", "libvorbis", "-q:a", "5",
                        "-map_metadata", "-1", str(OUT / f"{name}.oga")], check=True)
