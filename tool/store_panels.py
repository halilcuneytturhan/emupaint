#!/usr/bin/env python3
"""App Store görselleri: ham ekranı başlıkla birleştirir.

Önce ham ekranlar (bkz. store_panels_test.dart), sonra:
    python3 tool/store_panels.py
Çıktı: store_assets/appstore_1.1/<dil>/<cihaz>_<sıra>.jpg
iPhone 1179x2556, iPad 2064x2752, RGB (saydamlık yok: Apple istemiyor).
"""
import os
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = f"{ROOT}/build/store_raw"
OUT = f"{ROOT}/store_assets/appstore_1.1"
FONT = "/usr/share/fonts/opentype/inter/Inter-{}.otf"
SIZES = {"iphone": (1179, 2556), "ipad": (2064, 2752)}

# (ham ekran, zemin rengi, Türkçe, İngilizce)
PANELS = [
    (1, (240, 178, 78), "Gerçek yağlı boya\ngibi karışır", "Mixes like real\noil paint"),
    (2, (226, 96, 76), "Altı farklı yol,\ntek uygulama", "Six ways to paint,\none app"),
    (3, (92, 124, 196), "Resminin\nyapılışını izle", "Watch your\npainting come alive"),
    (5, (62, 142, 158), "Sayıları takip et,\nresmi tamamla", "Follow the numbers,\nfinish the picture"),
    (4, (120, 164, 92), "Hazır çizimleri\ndilediğin gibi boya", "Color drawings\nyour own way"),
    (6, (236, 146, 128), "Adım adım\nçizmeyi öğren", "Learn to draw,\nstep by step"),
    (7, (142, 108, 176), "Simetrik\nmandalalar çiz", "Create symmetric\nmandalas"),
    (8, (52, 58, 96), "Siyahı kazı,\nrenkler çıksın", "Scratch the black,\nreveal the color"),
]


def panel(dev, lang, raw, color, text):
    w, h = SIZES[dev]
    top = tuple(min(255, int(c * 1.08 + 10)) for c in color)
    bottom = tuple(int(c * 0.80) for c in color)
    grad = Image.new("RGB", (1, 256))
    for y in range(256):
        t = y / 255
        grad.putpixel((0, y), tuple(int(a + (b - a) * t) for a, b in zip(top, bottom)))
    out = grad.resize((w, h), Image.BICUBIC)
    d = ImageDraw.Draw(out)
    # yazı: iki satır, kenarlara değmeden
    size = int(w * (0.104 if dev == "iphone" else 0.074))
    while True:
        font = ImageFont.truetype(FONT.format("ExtraBold"), size)
        box = d.multiline_textbbox((0, 0), text, font=font, spacing=size * 0.16)
        if box[2] - box[0] <= w * 0.86:
            break
        size -= 2
    dark = sum(c * k for c, k in zip(color, (0.3, 0.59, 0.11))) > 150
    ink = (48, 24, 12) if dark else (255, 250, 240)
    y = int(h * 0.05)
    d.multiline_text((w / 2, y), text, font=font, fill=ink, anchor="ma",
                     align="center", spacing=size * 0.16)
    # telefon / tablet: koyu çerçeve içinde ekran
    screen = Image.open(f"{RAW}/{lang}_{dev}_{raw}.png").convert("RGB")
    sw = int(w * (0.80 if dev == "iphone" else 0.76))
    sh = sw * screen.height // screen.width
    screen = screen.resize((sw, sh), Image.LANCZOS)
    b = int(w * (0.018 if dev == "iphone" else 0.016))
    r = int(sw * (0.125 if dev == "iphone" else 0.03))
    x, sy = (w - sw) // 2, int(h * (0.198 if dev == "iphone" else 0.212))
    shadow = Image.new("L", (w, h), 0)
    ImageDraw.Draw(shadow).rounded_rectangle(
        (x - b, sy - b + 40, x + sw + b, sy + sh + b + 40), r + b, fill=120)
    out.paste((20, 10, 6), (0, 0), shadow.filter(ImageFilter.GaussianBlur(40)))
    k = 3  # köşeler pürüzsüz olsun
    def rounded(box, rad):
        m = Image.new("L", ((box[2] - box[0]) * k, (box[3] - box[1]) * k), 0)
        ImageDraw.Draw(m).rounded_rectangle((0, 0, m.width - 1, m.height - 1), rad * k, fill=255)
        return m.resize((m.width // k, m.height // k), Image.LANCZOS)
    body = (x - b, sy - b, x + sw + b, sy + sh + b)
    out.paste((14, 12, 14), body[:2], rounded(body, r + b))
    out.paste(screen, (x, sy), rounded((x, sy, x + sw, sy + sh), r))
    assert out.size == (w, h) and out.mode == "RGB"
    return out


if __name__ == "__main__":
    for lang, col in (("tr", 2), ("en", 3)):
        os.makedirs(f"{OUT}/{lang}", exist_ok=True)
        for dev in SIZES:
            for i, p in enumerate(PANELS, 1):
                if os.path.exists(f"{RAW}/{lang}_{dev}_{p[0]}.png"):
                    panel(dev, lang, p[0], p[1], p[col]).save(
                        f"{OUT}/{lang}/{dev}_{i}.jpg", quality=90)
