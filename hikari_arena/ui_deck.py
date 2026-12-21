"""Console de cartas desenhado em Canvas; não contém regras."""

from .cards import CARDS

INK = "#352c24"
PAPER = "#eadbb9"
RED = "#a33d32"
MOSS = "#526044"
CYAN = "#4c7e7b"
COLORS = {"Corte": "#91463b", "Carga": "#aa753d", "Exploit": "#4c7e7b"}


def draw_deck(app):
    c, s = app.canvas, app.state
    c.create_rectangle(10, 76, 459, 746, fill=PAPER, outline=INK, width=3)
    c.create_text(28, 93, text="CONSOLE DE CARTAS", anchor="nw", fill=INK,
                  font=("Segoe UI", 15, "bold"))
    c.create_text(28, 128, text=f"RAM / FOCO  {s['ram']}/4     COMPRA  {len(s['draw'])}     DESCARTE  {len(s['discard'])}",
                  anchor="nw", fill=INK, font=("Segoe UI", 10, "bold"))
    lock = "  • BLOQUEADO" if s["overclock_locked"] else ""
    c.create_text(28, 151, text=f"CALOR {s['heat']}/3  •  EXCESSO {s['borrowed']}/3{lock}",
                  anchor="nw", fill=RED, font=("Segoe UI", 10, "bold"))
    active = "ON" if app.overclock else "OFF"
    app.button(28, 180, 214, 215, f"OVERCLOCK: {active}", app.toggle_overclock,
               fill=RED if app.overclock else MOSS)
    c.create_text(226, 182, text="Excesso = +dano\nCalor 3 = -4 integridade",
                  anchor="nw", fill=INK, font=("Segoe UI", 9))

    for i, card_id in enumerate(s["hand"]):
        x = 28 + (i % 2) * 207
        y = 228 + (i // 2) * 170
        card = CARDS[card_id]
        color = COLORS[card["type"]]
        c.create_rectangle(x, y, x + 191, y + 156, fill="#f7edcf", outline=color, width=3)
        c.create_rectangle(x + 5, y + 5, x + 186, y + 30, fill=color, outline="")
        c.create_text(x + 12, y + 17, text=f"{i + 1}  {card['type'].upper()}",
                      anchor="w", fill="#fff5db", font=("Segoe UI", 9, "bold"))
        c.create_oval(x + 151, y + 36, x + 183, y + 68, fill=INK, outline="")
        c.create_text(x + 167, y + 52, text=str(card["cost"]), fill="#fff5db",
                      font=("Segoe UI", 12, "bold"))
        _card_icon(c, x + 95, y + 75, card["type"], color)
        c.create_text(x + 95, y + 116, text=card["name"], width=178, fill=INK,
                      font=("Segoe UI", 10, "bold"), justify="center")
        c.create_text(x + 95, y + 143, text=f"RAM {card['cost']}  •  dano {card['damage']}",
                      fill=INK, font=("Segoe UI", 9))
        app.hotspot(x, y, x + 191, y + 156, lambda index=i: app.play(index), card_id)

    if s["phase"] == "battle":
        app.button(28, 577, 426, 621, "EXECUTAR / AVANÇAR TURNO  [ESPAÇO]",
                   app.advance, fill=RED)
    else:
        c.create_text(28, 587, text="Ações da onda encerradas.", anchor="nw",
                      fill=INK, font=("Segoe UI", 11, "bold"))
    c.create_line(28, 635, 438, 635, fill="#a89878")
    c.create_text(28, 645, text=s["log"], anchor="nw", width=404, fill=INK,
                  font=("Segoe UI", 10))
    c.create_text(28, 713, text="Clique em um invasor e depois em uma carta.",
                  anchor="nw", fill="#685a48", font=("Segoe UI", 9))


def _card_icon(c, x, y, kind, color):
    c.create_oval(x - 30, y - 25, x + 30, y + 25, fill="#e1d1ac", outline=color, width=2)
    if kind == "Corte":
        c.create_line(x - 19, y + 15, x + 19, y - 16, fill=color, width=5)
        c.create_line(x - 18, y + 7, x - 10, y + 17, fill=INK, width=3)
    elif kind == "Carga":
        c.create_polygon(x, y - 20, x + 6, y - 7, x + 22, y - 5, x + 10, y + 4,
                         x + 13, y + 18, x, y + 10, x - 13, y + 18,
                         x - 10, y + 4, x - 22, y - 5, x - 6, y - 7, fill=color)
    else:
        c.create_line(x - 19, y - 9, x - 9, y, x - 19, y + 9, fill=color, width=4)
        c.create_line(x + 19, y - 9, x + 9, y, x + 19, y + 9, fill=color, width=4)
        c.create_line(x + 3, y - 15, x - 3, y + 15, fill=color, width=3)
