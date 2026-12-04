#!/usr/bin/env python3
"""Generates SnapSight macOS .icns app icon and README hero banner."""
import os
import subprocess
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets"
ASSETS.mkdir(exist_ok=True)


def draw_icon(size: int) -> Image.Image:
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    pad = int(size * 0.08)
    r = int(size * 0.22)
    for y in range(pad, size - pad):
        t = (y - pad) / max(1, (size - 2 * pad))
        c = (int(28 + 38 * t), int(18 + 20 * t), int(38 + 36 * t), 255)
        d.line([(pad, y), (size - pad, y)], fill=c)

    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle([pad, pad, size - pad, size - pad], radius=r, fill=255)
    img.putalpha(mask)

    d = ImageDraw.Draw(img)
    d.rounded_rectangle(
        [pad + 2, pad + 2, size - pad - 2, size - pad - 2],
        radius=max(1, r - 2),
        outline=(251, 146, 60, 125),
        width=max(2, size // 128),
    )

    # Viewfinder corners
    lw = max(3, int(size * 0.052))
    c_len = int(size * 0.16)
    m = int(size * 0.22)
    col = (251, 146, 60, 255)
    d.line([(m, m + c_len), (m, m), (m + c_len, m)], fill=col, width=lw)
    d.line([(size - m - c_len, m), (size - m, m), (size - m, m + c_len)], fill=col, width=lw)
    d.line([(m, size - m - c_len), (m, size - m), (m + c_len, size - m)], fill=col, width=lw)
    d.line([(size - m - c_len, size - m), (size - m, size - m), (size - m, size - m - c_len)], fill=col, width=lw)

    # Camera lens ring in center
    cx, cy = size // 2, size // 2
    lr = int(size * 0.17)
    d.ellipse([cx - lr, cy - lr, cx + lr, cy + lr], outline=(248, 250, 252, 240), width=max(2, int(size * 0.045)))
    ir = int(size * 0.065)
    d.ellipse([cx - ir, cy - ir, cx + ir, cy + ir], fill=(244, 63, 94, 255))
    return img


def build_icns():
    iconset = ASSETS / "SnapSight.iconset"
    iconset.mkdir(exist_ok=True)
    for sz in [16, 32, 64, 128, 256, 512]:
        draw_icon(sz).save(iconset / f"icon_{sz}x{sz}.png")
        draw_icon(sz * 2).save(iconset / f"icon_{sz}x{sz}@2x.png")
    subprocess.run(["iconutil", "-c", "icns", str(iconset), "-o", str(ASSETS / "SnapSight.icns")], check=True)
    subprocess.run(["rm", "-rf", str(iconset)], check=True)


def build_hero():
    W, H = 1280, 640
    img = Image.new("RGB", (W, H), (22, 14, 28))
    d = ImageDraw.Draw(img)
    for y in range(H):
        t = y / H
        d.line([(0, y), (W, y)], fill=(int(22 + 18 * t), int(14 + 10 * t), int(28 + 20 * t)))

    def load_font(size, bold=False):
        for p in [
            "/System/Library/Fonts/SFNS.ttf",
            "/System/Library/Fonts/Supplemental/Arial Bold.ttf" if bold else "/System/Library/Fonts/Supplemental/Arial.ttf",
        ]:
            if os.path.exists(p):
                try:
                    return ImageFont.truetype(p, size)
                except Exception:
                    pass
        return ImageFont.load_default()

    f_title = load_font(62, bold=True)
    f_sub = load_font(23)
    f_pill = load_font(17, bold=True)
    f_card = load_font(20, bold=True)
    f_small = load_font(15)
    f_btn = load_font(14, bold=True)

    icon = draw_icon(96)
    img.paste(icon, (80, 110), icon)
    d.text((196, 118), "SnapSight", fill=(248, 250, 252), font=f_title)
    d.text((84, 232), "Native macOS screenshot annotator, offline OCR & floating pins.", fill=(180, 168, 194), font=f_sub)
    d.text((84, 268), "Open-source CleanShot X / Shottr alternative  ·  ~15 MB RAM", fill=(251, 146, 60), font=f_sub)

    row1 = ["Instant OCR (TR/EN)", "Arrow / Box / Blur", "Floating Pin", "100% Local"]
    px = 84
    for p in row1:
        tw = int(d.textlength(p, font=f_pill))
        d.rounded_rectangle([px, 340, px + tw + 26, 378], radius=18, fill=(46, 26, 48), outline=(251, 146, 60), width=1)
        d.text((px + 13, 350), p, fill=(255, 237, 213), font=f_pill)
        px += tw + 36

    # Right UI Mockup Card
    cx, cy, cw, ch = 815, 70, 390, 500
    d.rounded_rectangle([cx, cy, cx + cw, cy + ch], radius=22, fill=(32, 22, 40), outline=(120, 74, 96), width=2)
    d.text((cx + 24, cy + 20), "SnapSight", fill=(241, 245, 249), font=f_card)

    actions = [
        ("Capture & Annotate", "Option + Shift + S   ·   Arrow, Box, Blur", (234, 88, 12)),
        ("Instant Screen OCR", "Option + Shift + O   ·   Apple Vision TR/EN", (147, 51, 234)),
        ("Capture & Pin on Top", "Option + Shift + P   ·   Float above windows", (225, 29, 72)),
    ]
    for i, (title, sub, col) in enumerate(actions):
        iy = cy + 76 + i * 116
        d.rounded_rectangle([cx + 20, iy, cx + cw - 20, iy + 96], radius=14, fill=(46, 32, 56), outline=col, width=2)
        d.rounded_rectangle([cx + 34, iy + 18, cx + 44, iy + 78], radius=4, fill=col)
        d.text((cx + 58, iy + 22), title, fill=(248, 250, 252), font=f_card)
        d.text((cx + 58, iy + 54), sub, fill=(203, 213, 225), font=f_small)

    d.rounded_rectangle([cx + 20, cy + 432, cx + cw - 20, cy + 474], radius=10, fill=(24, 18, 32))
    d.text((cx + 36, cy + 445), "Copy (Cmd+C)  ·  Save (Cmd+S)  ·  Zero Cloud", fill=(251, 146, 60), font=f_btn)

    img.save(ASSETS / "hero.png")


if __name__ == "__main__":
    build_icns()
    build_hero()
    print("Generated SnapSight.icns and hero.png")
