"""Gera ilustrações provisórias originais sem substituir arquivos existentes."""

import argparse
import math
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ASSETS = Path(__file__).parent / "assets"
RESAMPLE = Image.Resampling.LANCZOS
INK = (58, 47, 37, 255)
RUST = (153, 63, 49, 255)


def _paper(seed=7):
    rng = random.Random(seed)
    image = Image.new("RGB", (256, 256))
    pixels = []
    for y in range(256):
        for x in range(256):
            grain = rng.gauss(0, 3.8) + 2.5 * math.sin(x / 23 + y / 40)
            pixels.append(tuple(max(0, min(255, int(c + grain))) for c in (224, 211, 176)))
    image.putdata(pixels)
    d = ImageDraw.Draw(image, "RGBA")
    for _ in range(1900):
        x, y = rng.randrange(256), rng.randrange(256)
        length = rng.randrange(2, 15)
        d.line((x, y, x + length, y + rng.randrange(-2, 3)),
               fill=(81, 69, 51, rng.randrange(5, 28)), width=1)
    for _ in range(70):
        x, y = rng.randrange(256), rng.randrange(256)
        d.ellipse((x, y, x + rng.randrange(1, 4), y + rng.randrange(1, 4)),
                  fill=(96, 75, 52, rng.randrange(15, 50)))
    return image.convert("RGBA")


def _ragged_points(width, height, rng, inset=8):
    points = []
    for x in range(inset, width - inset, 5):
        points.append((x, inset + rng.randrange(-2, 3)))
    for y in range(inset, height - inset, 5):
        points.append((width - inset + rng.randrange(-2, 3), y))
    for x in range(width - inset, inset, -5):
        points.append((x, height - inset + rng.randrange(-2, 3)))
    for y in range(height - inset, inset, -5):
        points.append((inset + rng.randrange(-2, 3), y))
    return points


def _paper_frame(paper, seed, card=False):
    rng = random.Random(seed)
    points = _ragged_points(256, 256, rng, 9)
    mask = Image.new("L", (256, 256))
    ImageDraw.Draw(mask).polygon(points, fill=255)
    base = paper.copy()
    base.putalpha(mask)
    d = ImageDraw.Draw(base, "RGBA")
    d.line(points + [points[0]], fill=(72, 54, 40, 150), width=2, joint="curve")
    if card:
        for shift in (16, 19):
            jitter = [(x + rng.randrange(-1, 2), y + rng.randrange(-1, 2))
                      for x, y in ((shift, shift), (255-shift, shift),
                                   (255-shift, 255-shift), (shift, 255-shift), (shift, shift))]
            d.line(jitter, fill=(96, 62, 45, 145), width=1)
    return base


def _button_paper(paper):
    base = paper.resize((256, 60), RESAMPLE)
    points = _ragged_points(256, 60, random.Random(30), 4)
    mask = Image.new("L", base.size)
    ImageDraw.Draw(mask).polygon(points, fill=255)
    base.putalpha(mask)
    ImageDraw.Draw(base, "RGBA").line(points + [points[0]],
                                      fill=(89, 62, 45, 135), width=1)
    return base


def _seal():
    image = Image.new("RGBA", (150, 150))
    d = ImageDraw.Draw(image, "RGBA")
    rng = random.Random(21)
    for width in (4, 2):
        points = []
        for i in range(100):
            angle = i * 2 * math.pi / 99
            radius = 52 + rng.uniform(-2.2, 2.2) - (4 if width == 2 else 0)
            points.append((75 + radius * math.cos(angle), 75 + radius * math.sin(angle)))
        d.line(points, fill=(154, 51, 40, 175), width=width)
    for a, b in (((52, 63), (97, 63)), ((57, 78), (94, 78)),
                 ((75, 48), (73, 101)), ((57, 97), (95, 92))):
        d.line((a, b), fill=(154, 51, 40, 160), width=5)
    return image


def _icon(kind):
    image = Image.new("RGBA", (220, 150))
    d = ImageDraw.Draw(image, "RGBA")
    rng = random.Random({"Corte": 3, "Carga": 6, "Exploit": 9}[kind])
    color = {"Corte": (146, 60, 44), "Carga": (160, 105, 47), "Exploit": (55, 116, 113)}[kind]
    for _ in range(140):
        x = rng.gauss(110, 39)
        y = rng.gauss(75, 26)
        r = rng.randrange(3, 12)
        d.ellipse((x-r, y-r, x+r, y+r), fill=(*color, rng.randrange(5, 23)))
    if kind == "Corte":
        d.polygon([(29, 119), (57, 98), (170, 17), (186, 12), (177, 29),
                   (65, 110), (45, 128)], fill=(210, 206, 182, 240), outline=INK, width=3)
        d.line([(43, 119), (167, 28)], fill=(91, 94, 80, 190), width=2)
        d.line([(41, 98), (67, 126)], fill=(77, 51, 38, 255), width=6)
        for y in range(34, 114, 13):
            d.line([(32, y + 15), (172, y - 10)], fill=(*color, 65), width=2)
    elif kind == "Carga":
        for n in range(4):
            d.arc((45-n*8, 24-n*5, 169+n*8, 124+n*5), 188, 340,
                  fill=(*color, 100+n*25), width=3)
        for angle in range(0, 360, 30):
            a = math.radians(angle)
            d.line((110 + 28*math.cos(a), 73 + 25*math.sin(a),
                    110 + rng.randrange(38, 60)*math.cos(a),
                    73 + rng.randrange(33, 55)*math.sin(a)), fill=(*color, 180), width=3)
        d.polygon([(107, 30), (130, 62), (165, 73), (132, 84), (110, 121),
                   (91, 86), (55, 74), (89, 61)], fill=(*color, 205), outline=INK, width=3)
    else:
        for x in range(30, 190, 22):
            for y in range(28, 132, 22):
                if rng.random() < 0.6:
                    d.line((x, y, x+12, y, x+12, y-8), fill=(*color, 95), width=2)
        d.line([(70, 46), (45, 75), (70, 103)], fill=(*color, 230), width=7, joint="curve")
        d.line([(150, 46), (175, 75), (150, 103)], fill=(*color, 230), width=7, joint="curve")
        d.line((120, 35, 101, 114), fill=INK, width=5)
    return image


def _building(draw, x, y, scale, palette):
    wall, roof = palette
    def p(px, py):
        return (int(x + px * scale), int(y + py * scale))
    draw.polygon([p(0, 0), p(114, -6), p(120, 126), p(3, 130)],
                 fill=wall, outline=INK, width=3)
    draw.polygon([p(-18, 5), p(50, -54), p(132, -3), p(114, 5), p(51, -38), p(0, 12)],
                 fill=roof, outline=INK, width=4)
    for yy in (12, 45, 78, 111):
        draw.line([p(5, yy), p(116, yy - 3)], fill=(79, 67, 52, 90), width=1)
    for xx in (12, 39, 68, 96):
        draw.line([p(xx, 8), p(xx + 2, 126)], fill=(81, 65, 51, 115), width=2)
    for xx in (25, 82):
        draw.polygon([p(xx, 35), p(xx+15, 34), p(xx+15, 59), p(xx, 60)],
                     fill=(94, 99, 83, 255), outline=INK, width=2)
        draw.line([p(xx+7, 35), p(xx+7, 59)], fill=(223, 208, 169, 210), width=1)
    draw.polygon([p(49, 79), p(71, 78), p(73, 129), p(49, 128)],
                 fill=(105, 76, 57, 255), outline=INK, width=2)
    draw.line([p(60, 80), p(61, 128)], fill=(213, 192, 154, 130), width=1)
    for yy in range(84, 125, 7):
        draw.line([p(50, yy), p(71, yy-5)], fill=(42, 37, 31, 65), width=1)
    for yy in range(17, 127, 13):
        for xx in range(15, 108, 27):
            draw.line([p(xx, yy), p(xx+8, yy-5)], fill=(60, 51, 41, 65), width=1)
    for i in range(7):
        draw.line([p(-4+i*17, 0), p(48+i*7, -39)], fill=(55, 46, 38, 90), width=1)


def _scene(index, paper):
    rng = random.Random(100 + index)
    palettes = [
        ((220, 220, 197), (119, 142, 113), (192, 176, 140), (113, 73, 59)),
        ((219, 211, 189), (120, 135, 117), (191, 170, 139), (105, 79, 67)),
        ((202, 216, 205), (106, 130, 120), (180, 183, 166), (86, 91, 80)),
    ]
    sky, hill, wall, roof = palettes[index]
    image = Image.new("RGB", (800, 540), sky)
    d = ImageDraw.Draw(image, "RGBA")
    for _ in range(150):
        x, y = rng.randrange(800), rng.randrange(310)
        rx, ry = rng.randrange(20, 110), rng.randrange(5, 30)
        d.ellipse((x-rx, y-ry, x+rx, y+ry), fill=(247, 232, 199, rng.randrange(3, 15)))
    for layer in range(3):
        ybase = 240 + layer * 72
        pts = [(0, 540), (0, ybase)]
        for x in range(0, 810, 8):
            y = (ybase + 25 * math.sin(x / (92 + layer * 17) + layer)
                 + 7 * math.sin(x / 23 + layer * 2) + 2 * math.sin(x / 7))
            pts.append((x, y))
        pts.extend([(800, 540)])
        shade = tuple(max(0, c - layer * 13) for c in hill)
        d.polygon(pts, fill=(*shade, 255))
        d.line(pts[1:-1], fill=(59, 75, 59, 90), width=2, joint="curve")
        for _ in range(260):
            x = rng.randrange(800)
            y = rng.randrange(ybase + 30, min(540, ybase + 100))
            rx, ry = rng.randrange(6, 25), rng.randrange(1, 5)
            d.ellipse((x-rx, y-ry, x+rx, y+ry),
                      fill=(47, 69, 48, rng.randrange(3, 17)))
    # Arquitetura e traços variam por região; são imagens temporárias, não sprites finais.
    _building(d, 90, 280, 1.14, ((*wall, 255), (*roof, 255)))
    _building(d, 205, 329, .65, ((*wall, 255), (*roof, 255)))
    _building(d, 5, 338, .58, ((*wall, 255), (*roof, 255)))
    if index == 2:
        d.polygon([(173, 275), (179, 152), (214, 138), (244, 154), (248, 284)],
                  fill=(151, 158, 143, 255), outline=INK, width=4)
        for y in range(174, 255, 18):
            d.line((188, y, 237, y-3), fill=(66, 79, 70, 140), width=2)
    elif index == 1:
        _building(d, 270, 308, .8, ((180, 161, 133, 255), (94, 72, 61, 255)))
    d.polygon([(0, 482), (170, 425), (350, 454), (800, 409), (800, 540), (0, 540)],
              fill=(143, 153, 113, 255))
    for _ in range(330):
        x, y = rng.randrange(800), rng.randrange(440, 540)
        length = rng.randrange(3, 16)
        d.line((x, y, x+length, y-rng.randrange(1, 5)),
               fill=(57, 77, 54, rng.randrange(20, 95)), width=1)
    for _ in range(850):
        x, y = rng.randrange(800), rng.randrange(430, 540)
        r = rng.randrange(2, 9)
        d.ellipse((x-r*2, y-r//2, x+r*2, y+r//2),
                  fill=(207, 191, 142, rng.randrange(4, 27)))
    for x, y, scale in ((26, 370, 0.9), (302, 388, 0.7), (760, 391, 0.8)):
        d.line((x, y, x-2, y-62*scale), fill=(78, 68, 52, 210), width=max(2, int(6*scale)))
        for _ in range(80):
            px = x + rng.gauss(0, 24*scale)
            py = y - 68*scale + rng.gauss(0, 20*scale)
            r = rng.randrange(4, 13)*scale
            d.ellipse((px-r, py-r, px+r, py+r),
                      fill=(rng.randrange(68, 110), rng.randrange(94, 125), 68, rng.randrange(30, 90)))
    texture = paper.convert("RGB").resize(image.size, RESAMPLE)
    multiplied = ImageChops.multiply(image.convert("RGB"), texture)
    return Image.blend(image.convert("RGB"), multiplied, .18).convert("RGBA")


def _character(enemy=False):
    image = Image.new("RGBA", (160, 220))
    d = ImageDraw.Draw(image, "RGBA")
    rng = random.Random(400 if enemy else 401)
    cloak = (67, 70, 61, 255) if enemy else (70, 91, 75, 255)
    d.ellipse((29, 197, 138, 214), fill=(40, 37, 30, 60))
    d.polygon([(58, 91), (41, 117), (27, 194), (72, 177), (88, 194), (130, 195),
               (116, 113), (96, 90)], fill=cloak, outline=INK, width=5)
    d.polygon([(63, 91), (78, 122), (91, 91), (100, 147), (78, 163), (57, 145)],
              fill=(157, 145, 117, 255), outline=INK, width=3)
    d.line((58, 151, 105, 145), fill=RUST, width=8)
    if enemy:
        d.polygon([(55, 73), (51, 41), (77, 25), (104, 41), (100, 73), (79, 91)],
                  fill=(57, 57, 52, 255), outline=INK, width=4)
        d.line((59, 58, 73, 62), fill=RUST, width=4)
        d.line((98, 58, 84, 62), fill=RUST, width=4)
    else:
        d.ellipse((57, 39, 101, 88), fill=(212, 171, 137, 255), outline=INK, width=3)
        d.polygon([(52, 61), (52, 36), (70, 22), (98, 28), (108, 48), (94, 42),
                   (78, 51), (67, 46), (59, 67)], fill=(51, 45, 39, 255), outline=INK, width=3)
        d.line((69, 63, 77, 64), fill=INK, width=2)
        d.line((89, 63, 96, 61), fill=INK, width=2)
        d.line((104, 125, 150, 48), fill=(220, 218, 196, 255), width=6)
        d.line((100, 116, 113, 128), fill=RUST, width=6)
        d.line((39, 134, 20, 119), fill=(74, 128, 122, 255), width=6)
        d.line([(52, 85), (44, 104), (34, 128)], fill=(47, 42, 35, 205), width=5)
        d.line([(94, 31), (104, 49), (112, 80), (108, 96)], fill=(44, 40, 34, 190), width=4)
        d.polygon([(34, 133), (26, 123), (23, 113), (31, 116), (43, 125)],
                  fill=(210, 169, 135, 255), outline=INK, width=2)
    for x in (53, 61, 91, 104):
        d.line((x, 164, x-6, 187), fill=(37, 42, 35, 80), width=2)
    for _ in range(70):
        x, y = rng.randrange(45, 114), rng.randrange(104, 181)
        d.line((x, y, x+4, y-4), fill=(32, 35, 30, 45), width=1)
    textured = ImageChops.multiply(image.convert("RGB"), _paper(413).convert("RGB").resize(image.size, RESAMPLE))
    result = Image.blend(image.convert("RGB"), textured, .16).convert("RGBA")
    result.putalpha(image.getchannel("A"))
    return result


def _book(paper):
    image = Image.new("RGBA", (720, 430))
    shadow = Image.new("RGBA", image.size)
    ds = ImageDraw.Draw(shadow)
    ds.polygon([(17, 25), (348, 10), (369, 18), (700, 25), (711, 411),
                (369, 422), (350, 412), (12, 414)], fill=(36, 26, 21, 100))
    image.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(8)))
    for i, x in enumerate((16, 350)):
        page = paper.resize((354, 394), RESAMPLE)
        mask = Image.new("L", page.size)
        points = _ragged_points(354, 394, random.Random(55+i), 8)
        ImageDraw.Draw(mask).polygon(points, fill=255)
        page.putalpha(mask)
        pd = ImageDraw.Draw(page, "RGBA")
        pd.line(points + [points[0]], fill=(82, 61, 44, 205), width=3)
        image.alpha_composite(page, (x, 14))
    spine = Image.new("RGBA", image.size)
    d = ImageDraw.Draw(spine)
    for x in range(343, 376):
        alpha = int(75 * (1 - abs(x-359)/17))
        if alpha > 0:
            d.line((x, 24, x, 398), fill=(68, 48, 35, alpha), width=1)
    image.alpha_composite(spine)
    return image


def generate_assets(root=ASSETS, force=False):
    """Cria apenas arquivos ausentes, a menos que force seja explicitamente True."""
    root = Path(root)
    paper = _paper()
    factories = {
        "paper/washi.png": lambda: paper,
        "paper/frame.png": lambda: _paper_frame(paper, 11),
        "paper/card.png": lambda: _paper_frame(paper, 12, True),
        "paper/button.png": lambda: _button_paper(paper),
        "paper/book.png": lambda: _book(paper),
        "paper/seal.png": _seal,
        "icons/corte.png": lambda: _icon("Corte"),
        "icons/carga.png": lambda: _icon("Carga"),
        "icons/exploit.png": lambda: _icon("Exploit"),
        "backgrounds/aurora.png": lambda: _scene(0, paper),
        "backgrounds/commerce.png": lambda: _scene(1, paper),
        "backgrounds/torre.png": lambda: _scene(2, paper),
        "hikari.png": lambda: _character(),
        "enemy.png": lambda: _character(True),
    }
    created = []
    for name, factory in factories.items():
        path = root.joinpath(*name.split("/"))
        if path.exists() and not force:
            continue
        path.parent.mkdir(parents=True, exist_ok=True)
        factory().save(path, "PNG")
        created.append(path)
    return created


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--force", action="store_true", help="Substitui também imagens existentes.")
    args = parser.parse_args()
    created = generate_assets(force=args.force)
    print(f"{len(created)} imagens geradas em {ASSETS}; imagens existentes foram preservadas"
          if not args.force else f"{len(created)} imagens geradas em {ASSETS} (--force).")


if __name__ == "__main__":
    main()
