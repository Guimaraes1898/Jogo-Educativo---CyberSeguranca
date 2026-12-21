"""Campo de defesa e pergaminho de resultados em Canvas."""

from .cards import CARDS, SHOP
from .combat import WAVES
from .ui_deck import CYAN, INK, MOSS, PAPER, RED


def draw_arena(app):
    c, s = app.canvas, app.state
    c.create_rectangle(473, 76, 1270, 622, fill="#d5ddc1", outline=INK, width=3)
    c.create_oval(1040, 100, 1140, 200, fill="#edddb0", outline="")
    c.create_polygon(475, 355, 610, 245, 750, 352, 855, 260, 1000, 355,
                     1125, 270, 1268, 356, fill="#a7b49b", outline="")
    c.create_polygon(475, 394, 650, 310, 805, 390, 975, 318, 1268, 392,
                     fill="#879b7a", outline="")
    c.create_rectangle(475, 445, 1268, 620, fill="#9aaa80", outline="")
    for x in range(500, 1270, 75):
        c.create_line(x, 530, x + 40, 510, fill="#81946f", width=2)

    # Fortaleza protegida e personagem permanecem visíveis atrás da ação.
    c.create_rectangle(515, 300, 667, 469, fill="#d5c7a6", outline=INK, width=3)
    c.create_rectangle(497, 273, 550, 470, fill="#c6b591", outline=INK, width=3)
    c.create_rectangle(632, 273, 683, 470, fill="#c6b591", outline=INK, width=3)
    for x in (497, 515, 533, 632, 650, 668):
        c.create_rectangle(x, 260, x + 13, 276, fill="#c6b591", outline=INK, width=1)
    c.create_rectangle(563, 383, 619, 468, fill="#6c5342", outline=INK, width=3)
    c.create_line(591, 384, 591, 467, fill="#b09a78", width=2)
    c.create_text(590, 322, text="守", fill=RED, font=("Segoe UI", 22, "bold"))
    if "hikari" in app.images:
        c.create_image(704, 453, image=app.images["hikari"])
    else:
        _hikari(c, 704, 453)
    c.create_text(704, 500, text="HIKARI", fill=INK, font=("Segoe UI", 10, "bold"))

    c.create_rectangle(490, 91, 920, 143, fill="#f4e8c9", outline=INK, width=2)
    c.create_text(503, 100, text=f"ONDA {s['wave'] + 1}/3  •  {WAVES[s['wave']]['name']}",
                  anchor="nw", fill=INK, font=("Segoe UI", 12, "bold"))
    c.create_text(503, 122, text=f"Integridade {s['integrity']}/100   •   Moedas {s['money']}",
                  anchor="nw", fill=INK, font=("Segoe UI", 10))
    c.create_rectangle(943, 103, 1246, 125, fill="#6b4d40", outline=INK)
    c.create_rectangle(945, 105, 945 + 299 * s["integrity"] / 100, 123, fill=MOSS, outline="")
    c.create_text(1095, 114, text=f"INTEGRIDADE  {s['integrity']}%", fill="#fff4d9",
                  font=("Segoe UI", 9, "bold"))
    if s["phase"] == "battle":
        for enemy in s["enemies"]:
            x, y = enemy_position(enemy)
            _enemy(app, enemy, x, y)
        c.create_text(1251, 593, text="← invasores avançam a cada turno",
                      anchor="e", fill=INK, font=("Segoe UI", 9, "bold"))
    else:
        _overlay(app)

    c.create_rectangle(473, 632, 1270, 746, fill="#f3e7c8", outline=INK, width=3)
    card = CARDS.get(app.hovered)
    if card:
        text = f"{card['name']}  •  {card['type']}  •  {card['cost']} RAM\n{card['description']}\nNa vida real: {card['lesson']}"
    else:
        text = ("INSPEÇÃO  •  Passe o mouse sobre uma carta para ler seu efeito e a lição.\n"
                "Escolha o alvo no campo. Avançar renova a RAM e move os invasores.\n"
                "Cartas e inimigos são abstrações educativas, não ferramentas de invasão.")
    c.create_text(490, 645, text=text, anchor="nw", width=758, fill=INK,
                  font=("Segoe UI", 10))


def enemy_position(enemy):
    return 760 + min(enemy["distance"], 8) * 55, 390 + (enemy["id"] % 2) * 90


def _hikari(c, x, y):
    c.create_polygon(x - 20, y + 25, x - 15, y - 20, x, y - 34, x + 18, y - 20,
                     x + 24, y + 25, fill="#455b50", outline=INK, width=3)
    c.create_oval(x - 12, y - 45, x + 12, y - 20, fill="#d6aa83", outline=INK, width=2)
    c.create_polygon(x - 13, y - 34, x - 12, y - 48, x + 7, y - 51, x + 14, y - 36,
                     x + 1, y - 42, fill=INK)
    c.create_line(x + 10, y - 12, x + 47, y - 42, fill="#ddd9c3", width=5)
    c.create_line(x + 7, y - 17, x + 17, y - 4, fill=RED, width=4)
    c.create_line(x - 19, y + 9, x - 35, y + 2, fill=CYAN, width=5)


def _enemy(app, enemy, x, y):
    c = app.canvas
    selected = enemy["id"] == app.state["selected"]
    if selected:
        c.create_oval(x - 30, y - 38, x + 30, y + 38, outline=RED, width=3, dash=(4, 3))
    if "enemy" in app.images:
        c.create_image(x, y, image=app.images["enemy"])
    else:
        c.create_polygon(x, y - 28, x + 25, y - 10, x + 18, y + 24, x, y + 32,
                         x - 18, y + 24, x - 25, y - 10, fill="#554941", outline=INK, width=3)
        c.create_line(x - 12, y - 5, x - 3, y - 1, fill=RED, width=3)
        c.create_line(x + 12, y - 5, x + 3, y - 1, fill=RED, width=3)
    c.create_rectangle(x - 29, y - 51, x + 29, y - 43, fill="#7e5142", outline=INK)
    c.create_rectangle(x - 28, y - 50, x - 28 + 56 * max(0, enemy["hp"]) / enemy["max_hp"],
                       y - 44, fill="#a6b887", outline="")
    label = f"ESC {enemy['shield']}"
    if enemy["slow"]:
        label += " LAG"
    if enemy["silence"]:
        label += " SILÊNCIO"
    c.create_text(x, y + 45, text=label, fill=INK, font=("Segoe UI", 8, "bold"))
    app.hotspot(x - 30, y - 40, x + 30, y + 40,
                lambda enemy_id=enemy["id"]: app.select(enemy_id))


def _overlay(app):
    c, s = app.canvas, app.state
    c.create_rectangle(510, 160, 1233, 566, fill="#f4e6c1", outline=INK, width=4)
    if s["phase"] == "report":
        report = s["report"]
        c.create_text(534, 178, text="RELATÓRIO DE CAMPO", anchor="nw",
                      fill=RED, font=("Segoe UI", 20, "bold"))
        c.create_text(534, 221,
                      text=f"{report['name']}  •  Pagamento: {report['payment']} moedas\n"
                           f"Invasores detidos: {report['kills']}  •  Dano recebido: {report['damage']}\n"
                           f"Integridade ao fim da onda: {report['integrity']}  •  Atual: {s['integrity']}  •  Moedas: {s['money']}",
                      anchor="nw", fill=INK, font=("Segoe UI", 11))
        app.button(534, 310, 1195, 345, "REPARAR +20 INTEGRIDADE  •  5 MOEDAS", app.repair, MOSS)
        c.create_text(534, 356, text="Adicionar carta ao descarte  •  6 moedas cada",
                      anchor="nw", fill=INK, font=("Segoe UI", 10, "bold"))
        for i, card_id in enumerate(SHOP):
            x, y = 534 + (i % 2) * 337, 382 + (i // 2) * 43
            app.button(x, y, x + 324, y + 34, CARDS[card_id]["name"],
                       lambda identifier=card_id: app.buy(identifier), CYAN)
        label = "CONCLUIR CAMPANHA" if s["wave"] == len(WAVES) - 1 else "PRÓXIMA ONDA"
        app.button(534, 478, 1195, 521, label, app.next_wave, RED)
    else:
        title = "DEFESA CONCLUÍDA" if s["phase"] == "won" else "A DEFESA CAIU"
        c.create_text(871, 245, text=title, fill=RED, font=("Segoe UI", 24, "bold"))
        c.create_text(871, 305, text=s["log"], width=620, justify="center",
                      fill=INK, font=("Segoe UI", 12))
        app.button(655, 385, 1085, 432, "RECOMEÇAR", app.restart, MOSS)
