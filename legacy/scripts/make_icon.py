#!/usr/bin/env python3
"""Draws the 1024x1024 app icon. Original art, no third-party assets.

Run from the repo root:  python3 scripts/make_icon.py
"""
from PIL import Image, ImageDraw

S = 2048  # supersample, then downscale
OUT = "ChaoGarden/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"


def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def main():
    img = Image.new("RGB", (S, S), (255, 255, 255))
    d = ImageDraw.Draw(img, "RGBA")

    # Background gradient: soft mint at the top, deeper green at the bottom.
    top = (150, 226, 180)
    bottom = (46, 140, 92)
    for y in range(S):
        d.line([(0, y), (S, y)], fill=lerp(top, bottom, y / S))

    # Warm light from the top-left.
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    for r in range(1400, 0, -20):
        alpha = int(1.6 * (1400 - r) / 1400 * 8)
        gd.ellipse([260 - r, 180 - r, 260 + r, 180 + r], fill=(255, 255, 230, alpha))
    img = Image.alpha_composite(img.convert("RGBA"), glow)
    d = ImageDraw.Draw(img, "RGBA")

    cx = S // 2

    # Ground shadow
    d.ellipse([cx - 400, 1750, cx + 400, 1930], fill=(24, 78, 48, 70))

    body = (168, 220, 247)
    body_dark = (126, 190, 227)
    body_light = (214, 240, 252)

    # Feet
    d.ellipse([cx - 300, 1740, cx - 90, 1850], fill=body_dark)
    d.ellipse([cx + 90, 1740, cx + 300, 1850], fill=body_dark)

    # Body
    d.ellipse([cx - 400, 1010, cx + 400, 1790], fill=body)
    d.ellipse([cx - 250, 1080, cx + 250, 1700], fill=body_light)

    # Arms
    d.ellipse([cx - 520, 1250, cx - 340, 1400], fill=body_dark)
    d.ellipse([cx + 340, 1250, cx + 520, 1400], fill=body_dark)

    # Head
    d.ellipse([cx - 350, 660, cx + 350, 1360], fill=body)
    d.ellipse([cx - 250, 720, cx - 40, 900], fill=body_light)

    # Floating ball on a stalk
    d.line([(cx, 660), (cx, 540)], fill=body_dark, width=26)
    d.ellipse([cx - 95, 415, cx + 95, 605], fill=body_light)
    d.ellipse([cx - 95, 415, cx + 95, 605], outline=body_dark, width=10)

    # Eyes
    for dx in (-140, 140):
        d.ellipse([cx + dx - 105, 890, cx + dx + 105, 1130], fill=(255, 255, 255))
        d.ellipse([cx + dx - 48, 960, cx + dx + 48, 1060], fill=(30, 38, 52))
        d.ellipse([cx + dx - 30, 975, cx + dx - 6, 1002], fill=(255, 255, 255))

    # Smile
    d.arc([cx - 110, 1090, cx + 110, 1215], start=20, end=160, fill=(60, 88, 108), width=20)

    img = img.convert("RGB").resize((1024, 1024), Image.LANCZOS)
    img.save(OUT, "PNG")
    print("wrote", OUT, img.size)


if __name__ == "__main__":
    main()
