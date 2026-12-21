"""Compositor de camadas Pillow, isolado das regras e da janela Tkinter."""

import math
import os
from functools import lru_cache
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont, ImageOps

from .cards import CARDS, SHOP
from .combat import THREATS, WAVES

ASSETS = Path(__file__).parent / "assets"
SIZE = (1280, 760)
INK = (61, 48, 37, 255)
RUST = (145, 55, 42, 255)
MOSS = (70, 91, 67, 255)
TEAL = (55, 111, 107, 255)
CREAM = (246, 235, 208, 255)
RESAMPLE = Image.Resampling.LANCZOS
BACKGROUNDS = ("backgrounds/aurora.png", "backgrounds/commerce.png", "backgrounds/torre.png")
PAINTED_BACKGROUNDS = (
    "backgrounds/aurora_pintado.png",
    "backgrounds/commerce_pintado.png",
    "backgrounds/torre_pintado.png",
)
ICONS = {"Corte": "icons/corte.png", "Carga": "icons/carga.png", "Exploit": "icons/exploit.png"}
PAINTED_ICONS = {
    "Corte": "icons/corte_pintado.png",
    "Carga": "icons/carga_pintado.png",
    "Exploit": "icons/exploit_pintado.png",
}
THEMES = {
    "field": {
        "ink": INK, "rust": RUST, "moss": MOSS, "teal": TEAL,
    },
    "futuristic": {
        "ink": (211, 231, 240, 255), "rust": (255, 117, 128, 255),
        "moss": (99, 224, 206, 255), "teal": (131, 173, 255, 255),
    },
}


def enemy_position(enemy):
    return int(760 + min(enemy["distance"], 8) * 55), 342 + enemy["id"] * 50


class AssetCache:
    def __init__(self, root=ASSETS):
        self.root = Path(root)
        self._images = {}
        self._scaled = {}
        self._fitted = {}
        self._contained = {}
        self._slices = {}

    def exists(self, name):
        return self.root.joinpath(*name.split("/")).is_file()

    def get(self, name):
        if name not in self._images:
            path = self.root.joinpath(*name.split("/"))
            if not path.is_file():
                raise FileNotFoundError(
                    f"Asset ausente: {path}. Execute python -m hikari_arena.assets_bootstrap"
                )
            with Image.open(path) as image:
                self._images[name] = image.convert("RGBA")
        return self._images[name]

    def scaled(self, name, size):
        key = (name, tuple(size))
        if key not in self._scaled:
            self._scaled[key] = self.get(name).resize(size, RESAMPLE)
        return self._scaled[key]

    def fitted(self, name, size):
        key = (name, tuple(size))
        if key not in self._fitted:
            image = ImageOps.fit(self.get(name), size, method=RESAMPLE)
            mask = Image.new("L", size)
            ImageDraw.Draw(mask).rounded_rectangle(
                (3, 3, size[0]-4, size[1]-4), radius=6, fill=255
            )
            mask = mask.filter(ImageFilter.GaussianBlur(3))
            image.putalpha(ImageChops.multiply(image.getchannel("A"), mask))
            self._fitted[key] = image
        return self._fitted[key]

    def contained(self, name, size):
        key = (name, tuple(size))
        if key not in self._contained:
            self._contained[key] = ImageOps.contain(self.get(name), size, method=RESAMPLE)
        return self._contained[key]

    def nine_slice(self, name, size, border=28):
        source = self.get(name)
        w, h = size
        sw, sh = source.size
        border = min(border, (min(w, h, sw, sh) - 1) // 2)
        if border < 1:
            raise ValueError(f"Tamanho insuficiente para nine-slice: {name}, {size}")
        key = (name, tuple(size), border)
        if key not in self._slices:
            result = Image.new("RGBA", size)
            sx, sy = (0, border, sw-border, sw), (0, border, sh-border, sh)
            dx, dy = (0, border, w-border, w), (0, border, h-border, h)
            for row in range(3):
                for col in range(3):
                    piece = source.crop((sx[col], sy[row], sx[col+1], sy[row+1]))
                    target_size = (dx[col+1] - dx[col], dy[row+1] - dy[row])
                    result.alpha_composite(piece.resize(target_size, RESAMPLE), (dx[col], dy[row]))
            self._slices[key] = result
        return self._slices[key]


@lru_cache(maxsize=32)
def _font(size, bold=False):
    fonts_dir = Path(os.environ.get("WINDIR", "C:\\Windows")) / "Fonts"
    candidates = ("georgiab.ttf", "Georgia Bold.ttf") if bold else ("georgia.ttf", "Georgia.ttf")
    for candidate in candidates:
        path = fonts_dir / candidate
        if path.is_file():
            return ImageFont.truetype(str(path), size)
    try:
        return ImageFont.truetype("DejaVuSans-Bold.ttf" if bold else "DejaVuSans.ttf", size)
    except OSError:
        return ImageFont.load_default(size=size)


def _wrap(draw, text, font, max_width):
    lines = []
    for paragraph in text.split("\n"):
        line = ""
        for word in paragraph.split():
            candidate = f"{line} {word}".strip()
            if line and draw.textlength(candidate, font=font) > max_width:
                lines.append(line)
                line = word
            else:
                line = candidate
        lines.append(line)
    return lines


def _text(image, xy, text, size=14, color=INK, bold=False, width=None, align="left"):
    draw = ImageDraw.Draw(image)
    font = _font(size, bold)
    lines = _wrap(draw, text, font, width) if width else text.split("\n")
    x, y = xy
    for line in lines:
        offset = (width - draw.textlength(line, font=font)) / 2 if width and align == "center" else 0
        draw.text((int(x + offset), y), line, font=font, fill=color, stroke_width=0)
        y += size + 5
    return y


def _stroke(image, points, color, width=2):
    padding = width + 1
    left = max(0, int(min(x for x, _ in points)) - padding)
    top = max(0, int(min(y for _, y in points)) - padding)
    right = min(image.width, int(max(x for x, _ in points)) + padding + 1)
    bottom = min(image.height, int(max(y for _, y in points)) + padding + 1)
    if right <= left or bottom <= top:
        return
    overlay = Image.new("RGBA", (right-left, bottom-top))
    ImageDraw.Draw(overlay).line([(x-left, y-top) for x, y in points],
                                 fill=color, width=width, joint="curve")
    image.alpha_composite(overlay, (left, top))


def _multiply_texture(image, texture, strength):
    rgb = image.convert("RGB")
    multiplied = ImageChops.multiply(rgb, texture.convert("RGB").resize(image.size, RESAMPLE))
    result = Image.blend(rgb, multiplied, strength).convert("RGBA")
    result.putalpha(image.getchannel("A"))
    return result


@lru_cache(maxsize=1)
def _vignette():
    mask = Image.new("RGBA", (320, 190))
    pixels = mask.load()
    for y in range(mask.height):
        for x in range(mask.width):
            distance = math.sqrt(((x-159.5)/160)**2 + ((y-94.5)/95)**2)
            pixels[x, y] = (47, 33, 25, max(0, min(32, int((distance-.35)*35))))
    return mask.resize(SIZE, RESAMPLE)


@lru_cache(maxsize=1)
def _future_vignette():
    mask = Image.new("RGBA", (320, 190))
    pixels = mask.load()
    for y in range(mask.height):
        for x in range(mask.width):
            distance = math.sqrt(((x-159.5)/160)**2 + ((y-94.5)/95)**2)
            alpha = max(0, min(80, int((distance-.3)*90)))
            pixels[x, y] = (3, 10, 22, alpha)
    return mask.resize(SIZE, RESAMPLE)


class Renderer:
    def __init__(self, assets=ASSETS, theme="field"):
        if theme not in THEMES:
            raise ValueError(f"Tema desconhecido: {theme}. Opções: {', '.join(THEMES)}")
        self.assets = AssetCache(assets)
        self.theme = theme
        self.palette = THEMES[theme]
        self._backgrounds = {}

    def _background(self, wave):
        if wave not in self._backgrounds:
            painted = PAINTED_BACKGROUNDS[wave]
            name = painted if self.assets.exists(painted) else BACKGROUNDS[wave]
            source = self.assets.scaled(name, (778, 525))
            if self.theme == "futuristic":
                gray = ImageOps.grayscale(source)
                graded = ImageOps.colorize(gray, "#071522", "#c5e8ed").convert("RGBA")
                source = Image.blend(source, graded, .82)
                grid = Image.new("RGBA", source.size)
                draw = ImageDraw.Draw(grid)
                for x in range(18, source.width, 48):
                    draw.line((x, 0, x, source.height), fill=(88, 206, 220, 18), width=1)
                for y in range(12, source.height, 48):
                    draw.line((0, y, source.width, y), fill=(88, 206, 220, 15), width=1)
                draw.ellipse((250, 96, 528, 374), outline=(92, 218, 233, 48), width=2)
                draw.ellipse((272, 118, 506, 352), outline=(92, 218, 233, 32), width=1)
                self._backgrounds[wave] = Image.alpha_composite(source, grid)
            else:
                self._backgrounds[wave] = _multiply_texture(
                    source, self.assets.get("paper/washi.png"), .12
                )
        return self._backgrounds[wave]

    def _frame(self, canvas, x, y, width, height, card=False):
        if self.theme == "futuristic":
            overlay = Image.new("RGBA", (width, height))
            draw = ImageDraw.Draw(overlay)
            draw.rounded_rectangle(
                (1, 1, width-2, height-2), radius=13,
                fill=(7, 19, 34, 222), outline=(71, 177, 201, 205), width=2,
            )
            inset = 9 if card else 12
            draw.rounded_rectangle(
                (inset, inset, width-inset-1, height-inset-1), radius=9,
                outline=(71, 177, 201, 55), width=1,
            )
            mark = min(18, width//5, height//5)
            for px, py, sx, sy in (
                (5, 5, 1, 1), (width-6, 5, -1, 1),
                (5, height-6, 1, -1), (width-6, height-6, -1, -1),
            ):
                draw.line((px, py, px+sx*mark, py), fill=(110, 231, 232, 235), width=2)
                draw.line((px, py, px, py+sy*mark), fill=(110, 231, 232, 235), width=2)
            canvas.alpha_composite(overlay, (x, y))
            return
        name = "paper/card.png" if card else "paper/frame.png"
        canvas.alpha_composite(self.assets.nine_slice(name, (width, height)), (x, y))

    def _button(self, canvas, hotspots, box, label, action, color=None):
        x1, y1, x2, y2 = box
        color = color or self.palette["moss"]
        if self.theme == "futuristic":
            draw = ImageDraw.Draw(canvas, "RGBA")
            draw.polygon(
                ((x1+8, y1), (x2-4, y1), (x2, y1+8), (x2, y2-7),
                 (x2-7, y2), (x1, y2), (x1, y1+8)),
                fill=(12, 35, 51, 230), outline=(*color[:3], 210), width=2,
            )
            _stroke(canvas, [(x1+14, y2-5), (x1+int((x2-x1)*.52), y2-7),
                             (x2-14, y2-5)], (*color[:3], 95), 1)
        else:
            canvas.alpha_composite(
                self.assets.nine_slice("paper/button.png", (x2-x1, y2-y1), 8),
                (x1, y1),
            )
            _stroke(canvas, [(x1+15, y2-12), (x1+int((x2-x1)*.52), y2-15),
                             (x2-15, y2-12)], (*color[:3], 115), 3)
        _text(canvas, (x1+12, y1+(y2-y1-14)//2-2), label, 13, color, True,
              width=x2-x1-24, align="center")
        if action is not None:
            hotspots.append((box, action, None))

    def _card(self, canvas, x, y, card_id, index, hotspots, preview):
        card = CARDS[card_id]
        self._frame(canvas, x, y, 191, 156, card=True)
        custom_art = f"cards/{card_id}.png"
        painted = PAINTED_ICONS[card["type"]]
        if self.assets.exists(custom_art):
            icon = self.assets.scaled(custom_art, (151, 68))
        elif self.assets.exists(painted):
            icon = self.assets.fitted(painted, (151, 68))
        else:
            icon = self.assets.scaled(ICONS[card["type"]], (151, 68))
        if self.theme == "futuristic":
            gray = ImageOps.grayscale(icon)
            hologram = ImageOps.colorize(gray, "#091726", "#9cecf1").convert("RGBA")
            hologram.putalpha(icon.getchannel("A"))
            icon = Image.blend(icon, hologram, .72)
        canvas.alpha_composite(icon, (x+20, y+33))
        _text(canvas, (x+18, y+19), f"{index+1}  {card['type'].upper()}",
              11, self.palette["rust"], True)
        if self.theme == "futuristic":
            draw = ImageDraw.Draw(canvas, "RGBA")
            draw.polygon(((x+155, y+7), (x+177, y+18), (x+155, y+34),
                          (x+134, y+18)), fill=(10, 32, 48, 230),
                         outline=self.palette["moss"], width=2)
        else:
            seal = self.assets.scaled("paper/seal.png", (36, 36))
            canvas.alpha_composite(seal, (x+143, y+8))
        _text(canvas, (x+154, y+17), str(card["cost"]), 13, self.palette["rust"], True)
        _text(canvas, (x+13, y+105), card["name"], 13, self.palette["ink"],
              True, width=164, align="center")
        _text(canvas, (x+13, y+124), f"RAM {card['cost']}  ·  DANO {card['damage']}",
              10, self.palette["ink"], width=164, align="center")
        hotspots.append(((x, y, x+191, y+156), None if preview else ("play", index), card_id))

    def _console(self, canvas, state, overclock, hotspots, preview, enemy_turn=False):
        self._frame(canvas, 10, 76, 449, 670)
        title = "TACTICAL DECK // COMBAT" if self.theme == "futuristic" else "CADERNO DE COMBATE"
        _text(canvas, (30, 93), title, 19, self.palette["ink"], True)
        _text(canvas, (31, 125),
              f"RAM {state['ram']}/4    COMPRA {len(state['draw'])}    DESCARTE {len(state['discard'])}",
              12, self.palette["ink"], True)
        lock = "  ·  BLOQUEADO" if state["overclock_locked"] else ""
        _text(canvas, (31, 148), f"CALOR {state['heat']}/3  ·  EXCESSO {state['borrowed']}/3{lock}",
              12, self.palette["rust"], True)
        self._button(canvas, hotspots, (28, 178, 212, 220),
                     f"OVERCLOCK {'ON' if overclock else 'OFF'}",
                     None if preview else ("overclock",),
                     self.palette["rust"] if overclock else self.palette["moss"])
        _text(canvas, (224, 185), "Excesso: +dano\nCalor 3: -4 integridade",
              11, self.palette["ink"])
        hand = list(state["hand"])
        if preview:
            hand = ["corte", "carga", "lag", "iaijutsu"]
        for i, card_id in enumerate(hand):
            self._card(canvas, 28+(i % 2)*207, 228+(i//2)*170, card_id, i, hotspots, preview)
        if enemy_turn:
            _text(canvas, (35, 591), "ENEMY TURN // HOLD" if self.theme == "futuristic"
                  else "TURNO INIMIGO  ·  AGUARDE", 12, self.palette["rust"], True)
        elif state["phase"] == "battle" and not preview:
            self._button(canvas, hotspots, (28, 575, 428, 625),
                         "EXECUTAR // AVANÇAR  ·  ESPAÇO" if self.theme == "futuristic"
                         else "AVANÇAR TURNO  ·  ESPAÇO",
                         ("advance",), self.palette["rust"])
        else:
            _text(canvas, (35, 591), "Ações da onda encerradas" if not preview else
                  "PREVIEW // READ ONLY" if self.theme == "futuristic"
                  else "PREVIEW  ·  painel não interativo", 12, self.palette["moss"], True)
        divider = (79, 191, 208, 110) if self.theme == "futuristic" else (102, 79, 57, 110)
        _stroke(canvas, [(30, 637), (140, 635), (288, 638), (430, 635)], divider, 2)
        _text(canvas, (31, 648), state["log"], 12, self.palette["ink"], width=397)
        _text(canvas, (31, 714), "Selecione um alvo e execute uma carta."
              if self.theme == "futuristic" else
              "Escolha um invasor e jogue uma carta.", 11, self.palette["moss"])

    def _enemy(self, canvas, state, enemy, hotspots, preview):
        x, y = enemy_position(enemy)
        if self.theme == "futuristic":
            halo = Image.new("RGBA", (80, 80))
            draw = ImageDraw.Draw(halo)
            draw.ellipse((1, 1, 78, 78),
                         outline=(92, 218, 233, 100), width=2)
            draw.ellipse((8, 8, 71, 71),
                         outline=(92, 218, 233, 45), width=1)
            canvas.alpha_composite(halo, (x-40, y-50))
        if self.assets.exists("enemy_pintado.png"):
            sprite = self.assets.contained("enemy_pintado.png", (78, 92))
            canvas.alpha_composite(sprite, (x-sprite.width//2, y+45-sprite.height))
        else:
            sprite = self.assets.scaled("enemy.png", (67, 92))
            canvas.alpha_composite(sprite, (x-33, y-47))
        if enemy["id"] == state["selected"] and self.theme != "futuristic":
            canvas.alpha_composite(self.assets.scaled("paper/seal.png", (74, 74)), (x-37, y-42))
        _stroke(canvas, [(x-29, y-52), (x+28, y-53)],
                self.palette["teal"] if self.theme == "futuristic" else (90, 60, 49, 255), 6)
        hp = max(0, enemy["hp"]) / enemy["max_hp"]
        if hp:
            _stroke(canvas, [(x-28, y-52), (int(x-28+56*hp), y-53)],
                    (120, 239, 216, 255) if self.theme == "futuristic"
                    else (193, 205, 157, 255), 4)
        label = f"ESC {enemy['shield']} · {max(0, math.ceil(enemy['distance']))}T"
        if enemy["slow"]:
            label += " LAG"
        if enemy["silence"]:
            label += " SILÊNCIO"
        _text(canvas, (x-48, y+45), label, 10, self.palette["ink"],
              True, width=96, align="center")
        if not preview:
            hotspots.append(((x-32, y-47, x+32, y+45), ("select", enemy["id"]), None))

    def _book(self, canvas, state, hotspots, preview):
        canvas.alpha_composite(self.assets.scaled("paper/book.png", (720, 430)), (510, 170))
        if preview:
            report = {"name": "Vila Aurora", "payment": 10, "kills": 3,
                      "damage": 12, "integrity": 88, "attacks": []}
        else:
            report = state["report"]
        if preview or state["phase"] == "report":
            _text(canvas, (545, 202), "MISSION DEBRIEF" if self.theme == "futuristic"
                  else "RELATÓRIO", 23, self.palette["rust"], True)
            _text(canvas, (545, 237), report["name"], 17, self.palette["ink"],
                  True, width=285)
            _stroke(canvas, [(545, 266), (705, 268), (824, 264)], (100, 72, 53, 130), 2)
            attacks = report["attacks"]
            incident = attacks[0]["name"] if attacks else "Nenhum ataque atravessou."
            _text(canvas, (545, 283), f"Pagamento    {report['payment']} moedas\n\n"
                  f"Invasores detidos    {report['kills']}\n\n"
                  f"Ataques sofridos    {len(attacks)}\n\n"
                  f"Dano recebido    {report['damage']}\n\n"
                  f"Integridade    {report['integrity']}   ·   Atual    {state['integrity']}\n\n"
                  f"Incidente: {incident}",
                  13, self.palette["ink"], width=285)
            if self.theme == "futuristic":
                glow = Image.new("RGBA", (88, 88))
                ImageDraw.Draw(glow).ellipse((8, 8, 80, 80),
                                             outline=self.palette["moss"], width=3)
                ImageDraw.Draw(glow).ellipse((20, 20, 68, 68),
                                             outline=(*self.palette["teal"][:3], 150), width=2)
                canvas.alpha_composite(glow, (739, 458))
            else:
                canvas.alpha_composite(self.assets.scaled("paper/seal.png", (88, 88)), (739, 458))
            _text(canvas, (882, 204), "SYSTEM UPGRADES" if self.theme == "futuristic"
                  else "REPAROS E CARTAS", 17, self.palette["ink"], True)
            action = None if preview else ("repair",)
            self._button(canvas, hotspots, (879, 236, 1196, 278), "REPARAR +20  ·  5 MOEDAS", action)
            for i, card_id in enumerate(SHOP):
                y = 282 + i*42
                self._button(canvas, hotspots, (879, y, 1196, y+40),
                             f"{CARDS[card_id]['name']}  ·  6",
                             None if preview else ("buy", card_id), self.palette["teal"])
            label = "CONCLUIR CAMPANHA" if state["wave"] == 2 and not preview else "PRÓXIMA ONDA"
            self._button(canvas, hotspots, (879, 458, 1196, 506),
                         label, None if preview else ("next",), self.palette["rust"])
        else:
            title = "DEFESA CONCLUÍDA" if state["phase"] == "won" else "A DEFESA CAIU"
            _text(canvas, (545, 225), title, 22, self.palette["rust"], True, width=288)
            _text(canvas, (545, 280), state["log"], 15, self.palette["ink"], width=285)
            canvas.alpha_composite(self.assets.scaled("paper/seal.png", (110, 110)), (650, 400))
            _text(canvas, (892, 240), "NEXT SECTOR" if self.theme == "futuristic"
                  else "UM NOVO CAPÍTULO", 18, self.palette["ink"], True)
            self._button(canvas, hotspots, (890, 320, 1190, 368), "RECOMEÇAR", ("restart",))

    def render(self, state, overclock=False, hovered=None, preview=False, effect=None):
        canvas = self.assets.scaled("paper/washi.png", SIZE).copy()
        hotspots = []
        if self.theme == "futuristic":
            canvas = Image.new("RGBA", SIZE, (5, 14, 26, 255))
            self._frame(canvas, 10, 4, 1260, 64)
            _text(canvas, (31, 20), "HIKARI // SHADOW DEFENSE", 20,
                  self.palette["ink"], True)
            _text(canvas, (930, 24), "GATE PROTOCOL  ·  ONLINE", 12,
                  self.palette["moss"], True)
        else:
            self._frame(canvas, 10, 4, 1260, 64)
            _text(canvas, (31, 20), "HIKARI  /  GUARDIÃ DA REDE",
                  20, self.palette["ink"], True)
            _text(canvas, (930, 24), "LÂMINA  ·  CARTAS  ·  CÓDIGO",
                  12, self.palette["moss"], True)
        self._console(canvas, state, overclock, hotspots, preview,
                      enemy_turn=bool(effect and effect.get("enemy_turn")))
        self._frame(canvas, 470, 76, 800, 546)
        canvas.alpha_composite(self._background(state["wave"]), (481, 87))
        if self.theme == "futuristic":
            glow = Image.new("RGBA", canvas.size)
            draw = ImageDraw.Draw(glow)
            for radius, alpha in ((66, 75), (53, 45), (39, 28)):
                draw.ellipse((704-radius, 430-radius, 704+radius, 430+radius),
                             outline=(92, 218, 233, alpha), width=2)
            canvas.alpha_composite(glow)
        if self.assets.exists("hikari_pintado.png"):
            hikari = self.assets.contained("hikari_pintado.png", (120, 140))
            canvas.alpha_composite(hikari, (704-hikari.width//2, 494-hikari.height))
        else:
            canvas.alpha_composite(self.assets.scaled("hikari.png", (100, 138)), (655, 356))
        self._frame(canvas, 489, 91, 760, 59)
        _text(canvas, (508, 103),
              f"SECTOR {state['wave']+1}/3  ·  {WAVES[state['wave']]['name']}"
              if self.theme == "futuristic" else
              f"ONDA {state['wave']+1}/3  ·  {WAVES[state['wave']]['name']}",
              14, self.palette["ink"], True)
        _text(canvas, (508, 126), f"INTEGRIDADE {state['integrity']}/100   ·   MOEDAS {state['money']}",
              12, self.palette["moss"], True)
        track = (70, 111, 130, 210) if self.theme == "futuristic" else (115, 77, 61, 230)
        _stroke(canvas, [(968, 119), (1224, 117)], track, 9)
        length = int(254 * state["integrity"] / 100)
        if length:
            health = ((106, 235, 206, 255) if self.theme == "futuristic"
                      else (100, 130, 87, 255))
            _stroke(canvas, [(969, 119), (969+length, 117)], health, 5)
        if state["phase"] == "battle" and not preview:
            for enemy in state["enemies"]:
                shown = enemy
                if effect and effect.get("enemy_turn"):
                    movement = next(item for item in effect["movements"] if item["id"] == enemy["id"])
                    progress = min(1.0, effect["step"] / 6)
                    shown = dict(enemy, distance=movement["from"] +
                                 (movement["to"] - movement["from"]) * progress)
                self._enemy(canvas, state, shown, hotspots, preview)
        else:
            self._book(canvas, state, hotspots, preview)
        self._frame(canvas, 470, 627, 800, 119)
        card = CARDS.get(hovered)
        if card:
            inspection = f"{card['name']}  ·  {card['type']}  ·  {card['cost']} RAM\n{card['description']}\nNa vida real: {card['lesson']}"
        else:
            selected = next((e for e in state["enemies"] if e["id"] == state["selected"]), None)
            if selected and state["phase"] == "battle":
                threat = THREATS[selected["threat"]]
                range_type = selected.get(
                    "range_type", threat.get("range_type", "melee")
                )
                if range_type == "ranged_attack":
                    timing = "DISPARO NO PRÓXIMO TURNO" if selected.get("windup_remaining", 0) else "DISPARO IMEDIATO"
                elif range_type == "virus_dot":
                    timing = "INFECÇÃO / DANO PERIÓDICO"
                elif range_type == "trap_armed":
                    timing = "ARMADILHA / DETONAÇÃO"
                else:
                    turns = max(0, math.ceil(selected["distance"])) + selected["slow"] + selected["silence"]
                    timing = f"CONTATO EM {turns} TURNO(S)"
                inspection = (f"AMEAÇA: {threat['name']}  ·  {timing}\n"
                              f"Alvo: {threat['target']}.  {threat['lesson']}\n"
                              "Detenha ou atrase o invasor; passe o mouse sobre cartas para inspecioná-las.")
            else:
                inspection = ("DIÁRIO DE CAMPO  ·  Passe o mouse sobre uma carta para inspecionar.\n"
                              "Detenha ameaças antes que alcancem Hikari ou a empresa.")
        verdict = state.get("turn_verdict")
        if verdict:
            inspection += (f"\nVEREDITO T{verdict['turn']} · {verdict['rating']}: "
                           f"{verdict['summary']} Dica: {verdict['tip']}")
        _text(canvas, (493, 645), inspection, 12, self.palette["ink"], width=746)
        if effect:
            self._effect(canvas, effect)
        if self.theme == "futuristic":
            scanlines = Image.new("RGBA", SIZE)
            scan_draw = ImageDraw.Draw(scanlines)
            for y in range(0, SIZE[1], 4):
                scan_draw.line((0, y, SIZE[0], y), fill=(98, 210, 230, 9), width=1)
            canvas.alpha_composite(scanlines)
            vignette = _future_vignette()
        else:
            vignette = (self.assets.scaled("paper/vignette.png", SIZE)
                        if self.assets.exists("paper/vignette.png") else _vignette())
        canvas.alpha_composite(vignette)
        return canvas, hotspots

    def _effect(self, canvas, effect):
        if effect.get("enemy_turn"):
            self._enemy_effect(canvas, effect)
            return
        if effect.get("flash"):
            seal = self.assets.scaled("paper/seal.png", (200, 200))
            canvas.alpha_composite(seal, (508, 280))
            return
        x, y = effect["target"]
        step = effect["step"]
        kind = effect["kind"]
        if step <= 8:
            x = int(704 + (x-704)*step/8)
            y = int(430 + (y-430)*step/8)
            icon = self.assets.scaled(ICONS[kind], (65, 44))
            canvas.alpha_composite(icon, (x-32, y-22))
        else:
            if self.theme == "futuristic":
                draw = ImageDraw.Draw(canvas, "RGBA")
                for radius in (42, 30, 18):
                    draw.ellipse((x-radius, y-radius, x+radius, y+radius),
                                 outline=(*self.palette["moss"][:3], 210), width=2)
            else:
                seal = self.assets.scaled("paper/seal.png", (100, 100))
                canvas.alpha_composite(seal, (x-50, y-50))
            ink = self.palette["teal"] if kind == "Exploit" else self.palette["rust"]
            _stroke(canvas, [(x-30, y+19), (x-5, y+2), (x+31, y-24)], ink, 4)

    def _enemy_effect(self, canvas, effect):
        step = effect["step"]
        attacks = effect["attacks"]
        if not attacks:
            _text(canvas, (500, 158), "ENEMIES IN MOTION" if self.theme == "futuristic"
                  else "INVASORES EM MOVIMENTO", 13, self.palette["ink"], True)
            return
        phase_title = "HOSTILE ACTION" if self.theme == "futuristic" else "ATAQUE INIMIGO"
        _text(canvas, (500, 158), f"{phase_title}  ·  {attacks[0]['name'].upper()}",
              14, self.palette["rust"], True)
        verdict = effect.get("turn_verdict")
        if verdict:
            _text(canvas, (500, 180),
                  f"VEREDITO T{verdict['turn']}  ·  {verdict['rating']}: {verdict['summary']}",
                  11, self.palette["rust"] if verdict["rating"] == "ARRISCADA"
                  else self.palette["moss"], True, width=730)
        progress = min(1.0, max(0.0, (step - 7) / 6))
        draw = ImageDraw.Draw(canvas, "RGBA")
        for attack in attacks:
            source = enemy_position({
                "id": attack["id"], "distance": attack.get("source_distance", 0)
            })
            target = (704, 430) if attack["target"] == "hikari" else (570, 310)
            range_type = attack.get("range_type", "melee")
            x = int(source[0] + (target[0] - source[0]) * progress)
            y = int(source[1] + (target[1] - source[1]) * progress)
            if range_type == "ranged_attack":
                if attack.get("windup_turns", 0):
                    radius = 15 + step % 4 * 3
                    draw.ellipse((source[0]-radius, source[1]-radius,
                                  source[0]+radius, source[1]+radius),
                                 outline=(145, 55, 42, 230), width=3)
                    _text(canvas, (source[0]-46, source[1]-39),
                          "LOCKING" if self.theme == "futuristic" else "MIRANDO",
                          9, self.palette["rust"], True)
                elif step >= 7:
                    _stroke(canvas, [source, (x, y)], (161, 52, 40, 220), 4)
                    draw.ellipse((x-9, y-6, x+9, y+6), fill=(193, 72, 49, 235))
                    draw.ellipse((x-4, y-3, x+4, y+3), fill=(246, 235, 208, 255))
            elif range_type == "virus_dot":
                moving = bool(attack.get("applied")) and step < 13
                cx, cy = (x, y) if moving else target
                radius = 10 if moving else 14 + (step % 4) * 2
                draw.ellipse((cx-radius, cy-radius, cx+radius, cy+radius),
                             fill=(150, 65, 72, 235), outline=(61, 48, 37, 255), width=3)
                for dx, dy in ((0, -1), (1, 0), (0, 1), (-1, 0)):
                    draw.line((cx+dx*(radius-4), cy+dy*(radius-4),
                               cx+dx*(radius+5), cy+dy*(radius+5)),
                              fill=(246, 235, 208, 255), width=3)
                draw.ellipse((cx-4, cy-4, cx+4, cy+4), fill=(246, 235, 208, 255))
                if not moving and step >= 13:
                    pulse = radius + 7
                    draw.ellipse((cx-pulse, cy-pulse, cx+pulse, cy+pulse),
                                 outline=(150, 65, 72, 165), width=2)
                if attack.get("active") or attack.get("applied"):
                    _text(canvas, (cx+radius+7, cy-10),
                          "MALWARE ACTIVE" if self.theme == "futuristic" else "VÍRUS ATIVO",
                          9, self.palette["rust"], True)
            elif range_type == "trap_armed":
                cx, cy = target
                if attack.get("detonated"):
                    radius = 12 + max(0, step-7) * 8
                    draw.ellipse((cx-radius, cy-radius, cx+radius, cy+radius),
                                 outline=(193, 72, 49, 230), width=4)
                    draw.ellipse((cx-radius//2, cy-radius//2,
                                  cx+radius//2, cy+radius//2),
                                 outline=(246, 235, 208, 240), width=3)
                    for dx, dy in ((0, -1), (1, 0), (0, 1), (-1, 0),
                                   (1, -1), (1, 1), (-1, 1), (-1, -1)):
                        draw.line((cx+dx*(radius-5), cy+dy*(radius-5),
                                   cx+dx*(radius+8), cy+dy*(radius+8)),
                                  fill=(145, 55, 42, 220), width=3)
                    _text(canvas, (cx+radius+6, cy-9),
                          "TRAP DETONATION" if self.theme == "futuristic" else "DETONAÇÃO",
                          9, self.palette["rust"], True)
                else:
                    radius = 19 + step % 4 * 3
                    draw.ellipse((cx-radius, cy-radius, cx+radius, cy+radius),
                                 outline=(145, 55, 42, 190), width=2)
                    draw.polygon(((cx, cy-17), (cx+16, cy+13), (cx-16, cy+13)),
                                 fill=(246, 235, 208, 235), outline=(145, 55, 42, 240))
                    draw.line((cx, cy-6, cx, cy+3), fill=(145, 55, 42, 255), width=3)
                    draw.ellipse((cx-2, cy+7, cx+2, cy+11), fill=(145, 55, 42, 255))
                    if attack.get("armed"):
                        _text(canvas, (cx+23, cy-10),
                              "ARMED" if self.theme == "futuristic" else "ARMADA",
                              9, self.palette["rust"], True)
            elif range_type == "melee" and step >= 8:
                phase = (step - 8) % 4
                reach = 20 + phase * 7
                draw.arc((target[0]-reach, target[1]-reach,
                          target[0]+reach, target[1]+reach),
                         start=205 + phase*12, end=335 + phase*12,
                         fill=(246, 235, 208, 245), width=7)
                draw.line((target[0]-reach, target[1]+reach//2,
                           target[0]+reach, target[1]-reach//2),
                          fill=(145, 55, 42, 240), width=4)
                draw.line((target[0]-reach//2, target[1]-reach,
                           target[0]+reach//2, target[1]+reach),
                          fill=(61, 48, 37, 230), width=3)
            elif step >= 7:
                _stroke(canvas, [source, (x, y)], (161, 52, 40, 180), 4)
            if step >= 13 and attack["damage"]:
                _text(canvas, (target[0]-65, target[1]-65), f"-{attack['damage']} INTEGRIDADE",
                      12, self.palette["rust"], True, width=160, align="center")
