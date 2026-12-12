"""Gera as imagens do assistente do instalador (BMP) a partir do ícone. Uso: python tools/make_installer_art.py"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "installer"
BG = (7, 11, 16)
GREEN = (57, 255, 136)
MAGENTA = (255, 63, 164)
icon = Image.open(ROOT / "tools" / "icon_preview.png").convert("RGBA")


def font(size):
    for f in ("consolab.ttf", "consola.ttf"):
        try:
            return ImageFont.truetype(f, size)
        except OSError:
            pass
    return ImageFont.load_default()


def big(scale):
    w, h = 164 * scale, 314 * scale
    im = Image.new("RGB", (w, h), BG)
    d = ImageDraw.Draw(im)
    for y in range(0, h, 4 * scale):
        d.line((0, y, w, y), fill=(12, 20, 26), width=scale)
    for x in range(0, w, 20 * scale):
        d.line((x, 0, x, h), fill=(10, 24, 20), width=1)
    s = 120 * scale
    ic = icon.resize((s, s), Image.LANCZOS)
    im.paste(ic, ((w - s) // 2, 50 * scale), ic)
    f = font(22 * scale)
    for i, (txt, col) in enumerate((("TERMINAL", GREEN), ("INVASION", MAGENTA))):
        tw = d.textlength(txt, font=f)
        y = (196 + i * 30) * scale
        d.text(((w - tw) / 2 - 2 * scale, y), txt, font=f, fill=(51, 225, 255))
        d.text(((w - tw) / 2, y), txt, font=f, fill=col)
    f2 = font(9 * scale)
    t = "roguelike deckbuilder"
    d.text(((w - d.textlength(t, font=f2)) / 2, 262 * scale), t, font=f2, fill=(90, 130, 110))
    im.save(OUT / f"wizard_{scale}x.bmp")


def small(scale):
    s = 55 * scale
    im = Image.new("RGB", (s, s), (255, 255, 255))
    ic = icon.resize((s, s), Image.LANCZOS)
    im.paste(ic, (0, 0), ic)
    im.save(OUT / f"wizard_small_{scale}x.bmp")


for k in (1, 2):
    big(k)
    small(k)
print("ok")
