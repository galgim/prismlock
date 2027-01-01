"""Draws the Prismlock app icon in the cream handheld style and writes the
iOS (light and dark) and Android files. Run from the repo root:

    python3 tool/make_icon.py

Needs Pillow (system Python), not a project dependency. Colours match
lib/theme/app_theme.dart.
"""
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

# (shell, bezel). Midnight is the dark version (iOS only).
CREAM = ((0xE4, 0xDF, 0xD2), (0x33, 0x33, 0x3D))
MIDNIGHT = ((0x26, 0x2C, 0x52), (0x0A, 0x0C, 0x1A))
SCREEN = (0x12, 0x15, 0x2B)
RED, BLUE = (0xE8, 0x3B, 0x3B), (0x3F, 0x7D, 0xE8)
YELLOW, GREEN = (0xF9, 0xD9, 0x23), (0x3B, 0xB5, 0x4A)

S = 2048  # drawn at 2x and scaled down for smooth edges


def _shape(img, box, r, br, color):
    """Rounded rect with radius r, except a bigger br bottom-right corner.
    Built as (all corners r) x (only bottom-right rounded by br), so no
    seams where pieces meet."""
    x0, y0, x1, y1 = (round(v) for v in box)
    r, br = round(r), round(br)
    small = Image.new("L", img.size, 0)
    ImageDraw.Draw(small).rounded_rectangle((x0, y0, x1, y1), r, fill=255)
    big = Image.new("L", img.size, 0)
    d = ImageDraw.Draw(big)
    d.rectangle((x0, y0, x1, y1), fill=255)
    d.rectangle((x1 - br, y1 - br, x1, y1), fill=0)
    d.ellipse((x1 - 2 * br, y1 - 2 * br, x1, y1), fill=255)
    img.paste(color, (0, 0), ImageChops.multiply(small, big))


def screen(img, box, color, r=110, br=260, bezel=44):
    """Dark screen with a bezel and the bigger bottom-right corner."""
    _shape(img, box, r, br, color)
    x0, y0, x1, y1 = box
    inner = (x0 + bezel, y0 + bezel, x1 - bezel, y1 - bezel)
    _shape(img, inner, max(r - bezel, 10), br - bezel, SCREEN)


def peg(d, x, y, size, color):
    d.rounded_rectangle((x, y, x + size, y + size), size * 0.18, fill=color)


def draw(img, d, bezel_color):
    """A wide screen with one row of four pegs, like a single guess. (A 2x2
    of red/blue/yellow/green was rejected: it reads as the Windows logo.)
    Layout in a 100-unit box, matching docs/mockups/icon_options.html #2."""
    u = S / 100
    screen(img, (10 * u, 28 * u, 90 * u, 72 * u), bezel_color, r=10 * u,
           br=24 * u, bezel=4.5 * u)
    # Slightly left of centre so the last peg clears the big corner.
    size, gap = 12.5 * u, 4 * u
    x0 = S / 2 - (4 * size + 3 * gap) / 2 - 2 * u
    y = S / 2 - size / 2
    for i, c in enumerate([RED, BLUE, YELLOW, GREEN]):
        peg(d, x0 + i * (size + gap), y, size, c)


def render(size=1024, theme=CREAM):
    shell, bezel_color = theme
    img = Image.new("RGB", (S, S), shell)
    draw(img, ImageDraw.Draw(img), bezel_color)
    return img.resize((size, size), Image.LANCZOS)


def install():
    master = render()
    # Xcode makes every smaller iOS size; iOS 18+ picks the dark one itself.
    ios = Path("ios/Runner/Assets.xcassets/AppIcon.appiconset")
    master.save(ios / "icon.png")
    render(theme=MIDNIGHT).save(ios / "icon-dark.png")
    android = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144,
               "xxxhdpi": 192}
    for density, px in android.items():
        out = Path(f"android/app/src/main/res/mipmap-{density}/ic_launcher.png")
        master.resize((px, px), Image.LANCZOS).save(out)
    print("installed icon")


if __name__ == "__main__":
    install()
