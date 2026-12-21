#!/usr/bin/env python3
"""FerOS Plymouth boot animation: мерцающее пламя на знаке F (30 кадров).
Пишет в config/includes.chroot/usr/share/plymouth/themes/spinner/:
  throbber-0001..0030.png  (128x128, двухшаговая тема spinner)
  animation-*.png          (32x32, даунскейл тех же кадров для диалогов)
  watermark.png            (128x128, знак внизу экрана)
Запуск: python scripts/make-boot-animation.py
"""
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "config/includes.chroot/usr/share/plymouth/themes/spinner"
S = 256          # суперсэмплинг, финал 128
FINAL = 128
FRAMES = 30
STOPS = [(255, 216, 74), (245, 196, 0), (179, 134, 0)]  # верх -> низ знака (чёрно-жёлтая тема)


def lerp(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def gradient():
    img = Image.new("RGB", (S, S))
    px = img.load()
    for y in range(S):
        t = max(0.0, min(1.0, (y - 40) / 176))
        c = lerp(STOPS[0], STOPS[1], t * 2) if t < 0.5 else lerp(STOPS[1], STOPS[2], (t - 0.5) * 2)
        for x in range(S):
            px[x, y] = c
    return img


GRAD = gradient()
# Формы знака F (x, y, w, h) на холсте 256
SHAPES = [(76, 44, 32, 168), (76, 44, 124, 34), (76, 118, 88, 28)]


def flame_poly(flicker):
    cx, base = 192, 86
    return [
        (cx, base - 66 * flicker),
        (cx + 18, base - 26 * flicker),
        (cx + 14, base),
        (cx, base + 7),
        (cx - 14, base),
        (cx - 18, base - 24 * flicker),
    ]


def frame(i):
    t = i / FRAMES
    flicker = 1 + 0.22 * math.sin(t * 4 * math.pi) + 0.08 * math.sin(t * 6 * math.pi + 1)
    mask = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(mask)
    for x, y, w, h in SHAPES:
        d.rounded_rectangle([x, y, x + w, y + h], radius=10, fill=255)
    d.polygon(flame_poly(flicker), fill=255)

    grad = GRAD.convert("RGBA")
    grad.putalpha(mask)
    pulse = int(235 + 20 * math.sin(t * 2 * math.pi))
    grad.putalpha(mask.point(lambda v: v * pulse // 255))

    # свечение вокруг пламени, пульс в противофазе с мерцанием
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    a = int(55 + 35 * math.sin(t * 4 * math.pi + 0.8))
    gd.ellipse([192 - 46, 70 - 40, 192 + 46, 70 + 40], fill=(245, 196, 0, max(0, a)))
    glow = glow.filter(ImageFilter.GaussianBlur(16))
    base = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    base.alpha_composite(glow)
    base.alpha_composite(grad)
    return base.resize((FINAL, FINAL), Image.LANCZOS)


def main():
    frames = []
    for i in range(FRAMES):
        im = frame(i)
        frames.append(im)
        im.save(OUT / f"throbber-{i + 1:04d}.png")
    for p in sorted(OUT.glob("animation-*.png")):
        n = int(p.stem.split("-")[1])
        frames[(n - 1) % FRAMES].resize((32, 32), Image.LANCZOS).save(p)
    # watermark: знак без щита, 128px внизу экрана (уменьшаем из готового рендера 512)
    wm = OUT / "watermark.png"
    if wm.exists() and Image.open(wm).size != (128, 128):
        Image.open(wm).convert("RGBA").resize((128, 128), Image.LANCZOS).save(wm)
    # превью для проверки глазами
    prev = Image.new("RGBA", (FINAL * 4, FINAL), (17, 17, 17, 255))
    for j, idx in enumerate((0, 7, 15, 22)):
        prev.alpha_composite(frames[idx], (j * FINAL, 0))
    prev.save(ROOT / "branding/boot-animation-preview.png")
    print(f"frames={len(frames)} out={OUT}")


if __name__ == "__main__":
    main()
