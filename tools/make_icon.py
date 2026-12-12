"""Gera o ícone do Terminal Invasion (icon.png 256px + icon.ico multi-tamanho).

Uso: python tools/make_icon.py   (requer Pillow)
Estilo: prompt ">_" neon com aberração cromática, scanlines e borda brilhante.
"""
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

S = 1024
BG = (7, 11, 16, 255)
GREEN = (57, 255, 136, 255)
CYAN = (51, 225, 255, 255)
MAGENTA = (255, 63, 164, 255)
ROOT = Path(__file__).resolve().parent.parent


def rounded_mask(size, radius):
    m = Image.new("L", (size, size), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, size - 1, size - 1), radius, fill=255)
    return m


def chevron(draw, ox, oy, color, w):
    # ">" grosso
    pts = [(300 + ox, 300 + oy), (560 + ox, 512 + oy), (300 + ox, 724 + oy)]
    draw.line(pts, fill=color, width=w, joint="curve")


def cursor(draw, ox, oy, color):
    draw.rectangle((600 + ox, 650 + oy, 790 + ox, 734 + oy), fill=color)


def layer(fn):
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    fn(ImageDraw.Draw(img))
    return img


def build() -> Image.Image:
    radius = int(S * 0.18)
    base = Image.new("RGBA", (S, S), BG)
    # leve brilho interno junto à borda (camada separada para misturar, não substituir)
    vign = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    vd = ImageDraw.Draw(vign)
    for i in range(0, 220, 4):
        a = int(22 * (1 - i / 220))
        vd.rounded_rectangle((i, i, S - 1 - i, S - 1 - i), radius, outline=(57, 255, 136, a), width=4)
    base = Image.alpha_composite(base, vign)

    w = 118
    # aberração cromática (cópias deslocadas)
    ghost_m = layer(lambda dr: (chevron(dr, -26, 0, MAGENTA, w), cursor(dr, -26, 0, MAGENTA)))
    ghost_c = layer(lambda dr: (chevron(dr, 26, 0, CYAN, w), cursor(dr, 26, 0, CYAN)))
    for g in (ghost_m, ghost_c):
        g.putalpha(g.getchannel("A").point(lambda v: int(v * 0.55)))
        base = Image.alpha_composite(base, g)

    main = layer(lambda dr: chevron(dr, 0, 0, GREEN, w))
    cur = layer(lambda dr: cursor(dr, 0, 0, MAGENTA))
    glow = Image.alpha_composite(main, cur).filter(ImageFilter.GaussianBlur(38))
    base = Image.alpha_composite(base, glow)
    base = Image.alpha_composite(base, main)
    base = Image.alpha_composite(base, cur)

    # faixa de glitch atravessando
    gl = layer(lambda dr: dr.rectangle((250, 470, 640, 492), fill=BG))
    base = Image.alpha_composite(base, gl)

    # scanlines
    scan = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sd = ImageDraw.Draw(scan)
    for y in range(0, S, 16):
        sd.rectangle((0, y, S, y + 5), fill=(0, 0, 0, 60))
    base = Image.alpha_composite(base, scan)

    # borda neon com brilho
    border = layer(lambda dr: dr.rounded_rectangle((34, 34, S - 35, S - 35), radius - 30, outline=GREEN, width=30))
    base = Image.alpha_composite(base, border.filter(ImageFilter.GaussianBlur(22)))
    base = Image.alpha_composite(base, border)
    # cantos cortados decorativos (magenta)
    corners = layer(lambda dr: (
        dr.line((S - 230, S - 90, S - 90, S - 230), fill=MAGENTA, width=26),
        dr.line((90, 230, 230, 90), fill=MAGENTA, width=26),
    ))
    base = Image.alpha_composite(base, corners)

    mask = rounded_mask(S, radius)
    out = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    out.paste(base, (0, 0), ImageChops.multiply(mask, base.getchannel("A")))
    return out


def main():
    img = build()
    img.resize((256, 256), Image.LANCZOS).save(ROOT / "icon.png")
    sizes = [(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)]
    img.save(ROOT / "icon.ico", sizes=sizes)
    img.resize((512, 512), Image.LANCZOS).save(ROOT / "tools" / "icon_preview.png")
    print("ok:", ROOT / "icon.png", ROOT / "icon.ico")


if __name__ == "__main__":
    main()
