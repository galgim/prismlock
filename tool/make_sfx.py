"""Generates the game's sound effects as WAV files.

click.wav (key down) and release.wav (key up) are NOT made here: they are
trimmed from a Pixabay recording, "Spacebar Click Keyboard" by LightningBulb (pixabay.com, sound 199448).

tick.wav (colour wheel) is one tick from "UI Picker Wheel Ticks" by Chisper
(pixabay.com, sound 634806), lowered 3 semitones.

The other sounds are built from a "thocky" keyboard press: noise split into pitch bands, each
band following its own loudness curve (THOCK). Those curves are measurements of
how such a key sounds; no recording is used, so the sounds are our own. Win and
lose add short high notes on top. Standard library only.
Run: python3 tool/make_sfx.py
"""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 44100
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio"

# (low Hz, high Hz, loudness at each millisecond). The key lands at 4 ms.
THOCK = [
    (140, 176, (0, 14, 13, 13, 13, 12, 12, 12, 12, 11, 10, 10, 9, 8, 8, 8, 8, 8, 8, 9, 8, 7, 6, 6, 5, 4, 2, 2, 2, 2, 1, 1, 1, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0)),
    (176, 221, (0, 10, 12, 12, 13, 14, 15, 17, 18, 18, 17, 17, 18, 18, 18, 17, 14, 13, 11, 9, 10, 8, 8, 7, 5, 4, 3, 2, 3, 2, 1, 0, 0, 0, 0, 1, 1, 2, 3, 2, 2, 2, 2, 1)),
    (221, 279, (1, 15, 16, 16, 17, 17, 17, 16, 16, 16, 16, 15, 14, 14, 14, 14, 14, 13, 11, 10, 9, 8, 8, 7, 6, 5, 4, 3, 4, 4, 3, 3, 4, 3, 3, 3, 2, 1, 0, 0, 0, 1, 1, 1)),
    (279, 351, (2, 19, 21, 25, 27, 27, 27, 28, 26, 25, 24, 23, 24, 22, 20, 17, 15, 14, 14, 15, 14, 11, 6, 3, 3, 5, 3, 0, 1, 1, 2, 3, 1, 2, 2, 2, 3, 3, 3, 3, 3, 3, 4, 3)),
    (351, 442, (4, 27, 34, 37, 40, 43, 46, 47, 41, 36, 31, 29, 24, 18, 17, 12, 10, 10, 5, 6, 5, 5, 6, 7, 7, 6, 6, 6, 5, 1, 2, 1, 2, 3, 2, 2, 4, 4, 5, 3, 1, 1, 1, 1)),
    (442, 557, (2, 42, 67, 89, 105, 120, 122, 129, 126, 119, 110, 98, 72, 60, 38, 25, 21, 17, 19, 20, 25, 28, 27, 15, 9, 7, 4, 4, 4, 9, 9, 11, 8, 7, 4, 5, 6, 7, 4, 4, 2, 5, 4, 3)),
    (557, 701, (0, 58, 102, 169, 236, 256, 284, 313, 297, 270, 230, 175, 111, 70, 36, 32, 34, 43, 40, 24, 11, 12, 13, 17, 28, 28, 22, 17, 8, 3, 2, 0, 3, 1, 2, 0, 0, 4, 2, 4, 0, 0, 0, 1)),
    (701, 883, (15, 72, 82, 139, 245, 357, 403, 449, 433, 369, 232, 142, 80, 63, 72, 70, 70, 38, 26, 27, 29, 37, 35, 19, 15, 27, 31, 26, 9, 3, 9, 13, 12, 1, 0, 0, 8, 8, 3, 0, 0, 6, 15, 9)),
    (883, 1112, (9, 79, 122, 148, 275, 423, 481, 497, 431, 310, 205, 135, 106, 93, 80, 55, 49, 58, 54, 48, 23, 34, 36, 35, 22, 16, 19, 20, 4, 11, 25, 35, 16, 0, 8, 16, 14, 3, 9, 17, 24, 16, 8, 12)),
    (1112, 1400, (7, 85, 109, 195, 268, 373, 545, 530, 441, 283, 183, 146, 86, 105, 88, 55, 63, 64, 48, 38, 49, 51, 30, 23, 35, 25, 12, 17, 14, 24, 27, 23, 10, 9, 29, 28, 20, 18, 17, 12, 11, 17, 10, 11)),
    (1400, 1762, (4, 82, 122, 175, 313, 421, 558, 751, 620, 389, 208, 188, 109, 100, 71, 60, 60, 41, 50, 42, 31, 53, 43, 34, 31, 32, 26, 23, 0, 1, 8, 12, 12, 16, 10, 12, 30, 15, 11, 11, 8, 1, 0, 5)),
    (1762, 2218, (0, 112, 110, 198, 324, 564, 695, 888, 999, 423, 282, 180, 158, 123, 83, 114, 53, 71, 43, 75, 61, 74, 48, 39, 34, 21, 40, 18, 36, 15, 36, 16, 22, 23, 20, 28, 14, 30, 12, 23, 18, 14, 17, 13)),
    (2218, 2793, (9, 61, 103, 130, 300, 329, 499, 475, 540, 285, 185, 136, 107, 104, 77, 79, 53, 55, 52, 59, 50, 32, 24, 28, 19, 13, 13, 14, 16, 8, 6, 17, 11, 19, 11, 5, 11, 12, 12, 9, 15, 9, 7, 9)),
    (2793, 3516, (0, 29, 45, 75, 114, 195, 282, 304, 176, 120, 76, 48, 41, 42, 32, 26, 23, 29, 16, 13, 27, 24, 13, 14, 11, 11, 7, 13, 7, 5, 3, 2, 3, 3, 6, 4, 5, 1, 4, 5, 4, 2, 3, 4)),
    (3516, 4427, (0, 14, 21, 31, 52, 79, 99, 122, 97, 58, 33, 36, 22, 15, 16, 12, 10, 11, 10, 8, 9, 7, 6, 7, 5, 4, 5, 3, 2, 2, 2, 2, 3, 2, 2, 3, 2, 3, 0, 0, 4, 1, 2, 4)),
    (4427, 5573, (0, 8, 9, 17, 31, 42, 53, 60, 52, 27, 20, 14, 10, 10, 8, 7, 6, 6, 5, 4, 5, 2, 3, 4, 4, 3, 2, 1, 1, 1, 1, 1, 1, 1, 0, 1, 0, 2, 1, 2, 1, 1, 2, 1)),
    (5573, 7016, (0, 3, 3, 6, 11, 18, 23, 16, 15, 11, 7, 5, 4, 4, 2, 2, 2, 2, 1, 2, 2, 1, 2, 1, 2, 2, 1, 1, 1, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0)),
    (7016, 8833, (0, 3, 4, 6, 10, 19, 23, 30, 14, 9, 9, 5, 4, 4, 4, 3, 1, 2, 2, 1, 2, 2, 1, 1, 1, 1, 1, 1, 1, 0, 1, 0, 1, 1, 0, 0, 1, 1, 0, 1, 0, 0, 0, 1)),
    (8833, 11120, (0, 2, 3, 4, 7, 9, 16, 19, 16, 10, 8, 6, 5, 3, 1, 2, 2, 1, 1, 1, 1, 1, 1, 1, 0, 1, 1, 1, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0)),
    (11120, 14000, (0, 1, 1, 2, 3, 5, 7, 11, 10, 6, 3, 3, 2, 1, 1, 0, 1, 1, 0, 1, 1, 0, 1, 0, 0, 1, 1, 0, 0, 0, 0, 0, 1, 0, 0, 1, 1, 0, 1, 0, 1, 0, 0, 0)),
]


def press(seed, semitones=0.0, weight=1.0):
    """One key press. weight > 1 lasts longer and has more low end."""
    rnd = random.Random(seed)
    pitch = 2 ** (semitones / 12)
    n = RATE * (len(THOCK[0][2]) - 1) // 1000
    out = [0.0] * n
    for low, high, curve in THOCK:
        # Many sines at random pitches inside the band add up to noise.
        waves = [(2 * math.pi * rnd.uniform(low, high) * pitch / RATE,
                  rnd.uniform(0, 2 * math.pi)) for _ in range(24)]
        gain = weight ** 0.8 if high < 900 else 1.0
        for i in range(n):
            ms = i * 1000 / RATE
            k = int(ms)
            level = curve[k] + (curve[k + 1] - curve[k]) * (ms - k)
            if level:
                level *= gain * math.exp(-max(0, ms - 4) / (16 * weight))
                out[i] += level * sum(math.sin(w * i + p) for w, p in waves)
    fade = RATE * 8 // 1000
    peak = max(map(abs, out))
    return [v / peak * min(1, i / 26, (n - 1 - i) / fade)
            for i, v in enumerate(out)]


def note(freq, decay):
    """A clean high note: quick start, no pitch slide, no echo."""
    n = int(RATE * decay * 5 / 1000)
    fade = RATE * 10 // 1000
    out = []
    for i in range(n):
        ms = i * 1000 / RATE
        a = 2 * math.pi * freq * i / RATE
        tone = (math.sin(a) + 0.25 * math.exp(-ms / decay) * math.sin(2 * a)
                + 0.12 * math.exp(-3 * ms / decay) * math.sin(4 * a))
        out.append(tone * min(1, ms / 2, (n - 1 - i) / fade)
                   * math.exp(-ms / decay))
    return out


def mix(*parts):
    """Layers sounds. Each part is (start ms, level, samples)."""
    out = [0.0] * max(int(RATE * t / 1000) + len(s) for t, _, s in parts)
    for t, level, samples in parts:
        start = int(RATE * t / 1000)
        for i, v in enumerate(samples):
            out[start + i] += level * v
    return out


def write(name, samples, peak):
    OUT.mkdir(parents=True, exist_ok=True)
    gain = peak / max(map(abs, samples))
    with wave.open(str(OUT / name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(
            struct.pack("<h", int(s * gain * 32767)) for s in samples))


D5, A5, C6, E6, F6, G6, C7 = (
    587.33, 880.0, 1046.5, 1318.51, 1396.91, 1567.98, 2093.0)
F5, C5 = 698.46, 523.25

GO_SEED = 18


def go():
    return press(GO_SEED, -4, 1.6)


def win(short=70, long=170):
    """Fast rising typing with climbing notes, then a solid press and chord."""
    keys = [(i * 65, 0.6 + 0.05 * i, press(100 + i, 2 * i)) for i in range(6)]
    return mix(*keys, (450, 1, go()),
               (4, 0.22, note(C6, short)), (134, 0.24, note(E6, short)),
               (264, 0.26, note(G6, short)),
               (454, 0.20, note(C5, long)), (454, 0.20, note(C6, long)),
               (454, 0.15, note(E6, long)), (454, 0.15, note(G6, long)),
               (454, 0.14, note(C7, long)))


def lose(short=80, long=170):
    """Three presses, each lower and slower, with falling notes on top."""
    return mix((0, 0.8, press(120)), (150, 0.9, press(121, -4, 1.4)),
               (340, 1, press(122, -8, 2)),
               (4, 0.22, note(C6, short)), (4, 0.10, note(A5, short)),
               (154, 0.22, note(A5, short)), (154, 0.10, note(F5, short)),
               (344, 0.24, note(D5, long)), (344, 0.18, note(F5, long)),
               (344, 0.12, note(D5 * 2, long)))


if __name__ == "__main__":
    write("go.wav", go(), 0.85)
    write("win.wav", win(), 0.85)
    write("lose.wav", lose(), 0.85)
