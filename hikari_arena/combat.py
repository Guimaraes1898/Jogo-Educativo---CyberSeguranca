"""Regras por turno e economia da defesa; nenhuma dependência de UI."""

from .cards import CARDS, SHOP
from .state import MAX_INTEGRITY, MAX_RAM, SAFE_BORROW_LIMIT, draw_hand, new_game

THREATS = {
    "phishing": {
        "name": "Engenharia social", "target": "hikari",
        "range_type": "melee", "damage": 12, "windup_turns": 0,
        "lesson": "Mensagens falsas podem levar pessoas a entregar credenciais.",
    },
    "credential": {
        "name": "Credencial exposta", "target": "empresa",
        "range_type": "ranged_attack", "damage": 12, "windup_turns": 0,
        "lesson": "Segredos expostos podem permitir acesso indevido.",
    },
    "traffic": {
        "name": "Abuso de tráfego", "target": "empresa",
        "range_type": "ranged_attack", "damage": 12, "windup_turns": 0,
        "lesson": "Limites de acesso ajudam a proteger a disponibilidade.",
    },
    "malware": {
        "name": "Arquivo malicioso", "target": "hikari",
        "range_type": "trap_armed", "damage": 12, "windup_turns": 0, "trap_damage": 14,
        "lesson": "Arquivos suspeitos precisam de validação e isolamento.",
    },
    "injection": {
        "name": "Entrada maliciosa", "target": "empresa",
        "range_type": "virus_dot", "damage": 12, "windup_turns": 0,
        "dot_damage": 5, "dot_turns": 4,
        "lesson": "Validar entradas ajuda a impedir alterações indevidas.",
    },
}

WAVES = (
    {"name": "Vila Aurora", "enemies": ((5, 0, 4), (7, 1, 5), (5, 0, 7)),
     "threats": ("phishing", "credential", "injection"), "payment": 10},
    {"name": "Castelo Commerce", "enemies": ((7, 1, 4), (6, 0, 5), (8, 2, 6), (6, 0, 8)),
     "threats": ("traffic", "phishing", "injection", "credential"), "payment": 13},
    {"name": "Torre da Rede", "enemies": ((8, 1, 4), (9, 2, 5), (7, 1, 6), (9, 2, 7), (8, 1, 8)),
     "threats": ("malware", "traffic", "credential", "phishing", "injection"), "payment": 16},
)


def start_game(seed=None):
    state = new_game(seed)
    _start_wave(state, 0)
    return state


def _start_wave(state, index):
    state["wave"] = index
    state["phase"] = "battle"
    state["ram"] = MAX_RAM
    state["heat"] = 0
    state["borrowed"] = 0
    state["overclock_locked"] = False
    state["wave_damage"] = 0
    state["wave_kills"] = 0
    state["wave_attacks"] = []
    state["turn"] = 0
    state["turn_verdict"] = None
    state["report"] = None
    state["enemies"] = [
        {"id": i, "hp": hp, "max_hp": hp, "shield": shield,
         "distance": distance, "slow": 0, "silence": 0,
         "threat": WAVES[index]["threats"][i],
         "range_type": THREATS[WAVES[index]["threats"][i]]["range_type"],
         "windup_turns": THREATS[WAVES[index]["threats"][i]].get("windup_turns", 0),
         "windup_remaining": THREATS[WAVES[index]["threats"][i]].get("windup_turns", 0),
         "virus_applied": False, "virus_remaining": 0,
         "trap_armed": False, "trap_detonated": False}
        for i, (hp, shield, distance) in enumerate(WAVES[index]["enemies"])
    ]
    state["selected"] = state["enemies"][0]["id"]
    draw_hand(state)
    state["log"] = "Hikari: Minha lâmina protege pessoas, não apenas sistemas!"


def select_enemy(state, enemy_id):
    if state["phase"] != "battle":
        raise ValueError("Não há alvos durante o relatório.")
    if not any(enemy["id"] == enemy_id for enemy in state["enemies"]):
        raise ValueError("Este invasor não está mais no campo.")
    state["selected"] = enemy_id


def _damage(enemy, amount, shield_break=0):
    enemy["shield"] = max(0, enemy["shield"] - shield_break)
    blocked = min(enemy["shield"], amount)
    enemy["shield"] -= blocked
    enemy["hp"] -= amount - blocked


def _enemy_event(state, enemy, range_type, damage, **details):
    threat = THREATS[enemy["threat"]]
    dealt = min(max(0, state["integrity"]), max(0, int(damage)))
    state["integrity"] -= dealt
    state["wave_damage"] += dealt
    return {
        "id": enemy["id"], "threat": enemy["threat"],
        "name": threat["name"], "target": threat["target"],
        "range_type": range_type, "source_distance": enemy["distance"],
        "damage": dealt, **details,
    }


def play_card(state, hand_index, allow_overclock=False):
    if state["phase"] != "battle":
        raise ValueError("Só é possível jogar cartas durante uma onda.")
    if not isinstance(hand_index, int) or not 0 <= hand_index < len(state["hand"]):
        raise ValueError("Escolha uma carta da mão.")
    target = next((e for e in state["enemies"] if e["id"] == state["selected"]), None)
    if target is None:
        raise ValueError("Escolha um invasor no campo.")
    card_id = state["hand"][hand_index]
    card = CARDS[card_id]
    deficit = max(0, card["cost"] - state["ram"])
    if deficit and not allow_overclock:
        raise ValueError("RAM insuficiente. Ative Overclock ou avance o turno.")
    if deficit and (state["overclock_locked"] or state["borrowed"] + deficit > SAFE_BORROW_LIMIT):
        raise ValueError("Limite de Overclock atingido neste turno.")

    state["ram"] = max(0, state["ram"] - card["cost"])
    state["borrowed"] += deficit
    state["heat"] += deficit
    state["hand"].pop(hand_index)
    state["discard"].append(card_id)
    damage = card["damage"] + deficit
    target_distance = target["distance"]
    affected = [target["id"]]
    _damage(target, damage, card.get("shield_break", 0))
    if card_id in ("carga", "explosao"):
        nearby = sorted(
            (e for e in state["enemies"] if e is not target and abs(e["distance"] - target_distance) <= 2),
            key=lambda e: (abs(e["distance"] - target_distance), e["id"]),
        )
        if card_id == "carga":
            nearby = nearby[:1]
        for enemy in nearby:
            _damage(enemy, 3 + deficit)
            affected.append(enemy["id"])
    target["slow"] += card.get("slow", 0)
    target["silence"] += card.get("silence", 0)
    if card.get("drain") and target["hp"] <= 0:
        state["ram"] = min(MAX_RAM, state["ram"] + 2)

    defeated = [e for e in state["enemies"] if e["hp"] <= 0]
    state["wave_kills"] += len(defeated)
    state["enemies"] = [e for e in state["enemies"] if e["hp"] > 0]
    feedback = 0
    if state["heat"] >= 3:
        feedback = min(4, state["integrity"])
        state["integrity"] -= feedback
        state["wave_damage"] += feedback
        state["heat"] = 0
        state["overclock_locked"] = True
    if target["hp"] <= 0:
        state["selected"] = min(state["enemies"], key=lambda e: e["distance"])["id"] if state["enemies"] else None
    state["log"] = f"Hikari: {card['name']}! " + (
        f"Overclock +{deficit}; feedback -{feedback} integridade!" if feedback
        else f"Overclock +{deficit} de dano." if deficit else "Defesa é ação!"
    )
    if state["integrity"] <= 0:
        state["phase"] = "lost"
    elif not state["enemies"]:
        _finish_wave(state)
    return {"card": card_id, "target": target["id"], "affected": affected, "feedback": feedback}


def advance_turn(state):
    if state["phase"] != "battle":
        raise ValueError("A onda não está em combate.")
    state["turn"] = state.get("turn", 0) + 1
    breached = []
    movements = []
    attacks = []
    damage = 0
    remote_damage = 0
    ram_before = state["ram"]
    for enemy in state["enemies"]:
        origin = enemy["distance"]
        threat = THREATS[enemy["threat"]]
        range_type = enemy.get("range_type", threat.get("range_type", "melee"))
        damaged_this_turn = False
        if enemy["silence"]:
            enemy["silence"] -= 1
            status = "silencio"
        else:
            if range_type == "ranged_attack":
                windup = int(enemy.get("windup_remaining", 0))
                if windup > 0:
                    enemy["windup_remaining"] = windup - 1
                    attacks.append(_enemy_event(
                        state, enemy, range_type, 0,
                        windup_turns=windup, active=True,
                    ))
                else:
                    attack = _enemy_event(
                        state, enemy, range_type, threat.get("damage", 12),
                        active=False,
                    )
                    attacks.append(attack)
                    damage += attack["damage"]
                    remote_damage += attack["damage"]
                    damaged_this_turn = attack["damage"] > 0
                status = range_type
            elif range_type == "virus_dot":
                if not enemy.get("virus_applied", False):
                    enemy["virus_applied"] = True
                    enemy["virus_remaining"] = max(0, int(threat.get("dot_turns", 1)) - 1)
                    attack = _enemy_event(
                        state, enemy, range_type, threat.get("dot_damage", 5),
                        applied=True, active=enemy["virus_remaining"] > 0,
                        remaining=enemy["virus_remaining"],
                    )
                    attacks.append(attack)
                    damage += attack["damage"]
                    remote_damage += attack["damage"]
                    damaged_this_turn = attack["damage"] > 0
                elif enemy.get("virus_remaining", 0) > 0:
                    enemy["virus_remaining"] -= 1
                    attack = _enemy_event(
                        state, enemy, range_type, threat.get("dot_damage", 5),
                        applied=False, active=enemy["virus_remaining"] > 0,
                        remaining=enemy["virus_remaining"],
                    )
                    attacks.append(attack)
                    damage += attack["damage"]
                    remote_damage += attack["damage"]
                    damaged_this_turn = attack["damage"] > 0
                status = range_type
            elif range_type == "trap_armed":
                if not enemy.get("trap_armed", False) and not enemy.get("trap_detonated", False):
                    enemy["trap_armed"] = True
                    attacks.append(_enemy_event(
                        state, enemy, range_type, 0, armed=True, active=True,
                    ))
                elif enemy.get("trap_armed", False):
                    enemy["trap_armed"] = False
                    enemy["trap_detonated"] = True
                    attack = _enemy_event(
                        state, enemy, range_type, threat.get("trap_damage", 14),
                        armed=False, detonated=True, active=False,
                    )
                    attacks.append(attack)
                    damage += attack["damage"]
                    remote_damage += attack["damage"]
                    damaged_this_turn = attack["damage"] > 0
                status = range_type
            if enemy["slow"]:
                enemy["slow"] -= 1
                if range_type == "melee":
                    status = "lag"
            else:
                enemy["distance"] -= 1
                if enemy["distance"] <= 0:
                    status = "ataque"
                    breached.append(enemy)
                elif range_type == "melee":
                    status = "avanco"
                else:
                    status = range_type
            if enemy in breached and not damaged_this_turn:
                attack = _enemy_event(
                    state, enemy, "melee", threat.get("damage", 12),
                    active=False,
                )
                attacks.append(attack)
                damage += attack["damage"]
        movements.append({"id": enemy["id"], "from": origin,
                          "to": enemy["distance"], "status": status})
    state["wave_attacks"].extend(attacks)
    state["enemies"] = [e for e in state["enemies"] if e not in breached]
    if state["selected"] not in [e["id"] for e in state["enemies"]]:
        state["selected"] = min(state["enemies"], key=lambda e: e["distance"])["id"] if state["enemies"] else None
    focus_loss = 0
    if state["integrity"] <= 0:
        state["phase"] = "lost"
    elif not state["enemies"]:
        _finish_wave(state)
    else:
        focus_loss = min(MAX_RAM - 1, sum(
            1 for attack in attacks if attack["target"] == "hikari" and attack["damage"] > 0
        ))
        state["ram"] = MAX_RAM - focus_loss
        state["heat"] = max(0, state["heat"] - 1)
        state["borrowed"] = 0
        state["overclock_locked"] = False
        draw_hand(state)
        remote_attacks = [attack for attack in attacks
                          if attack["range_type"] in ("ranged_attack", "virus_dot", "trap_armed")]
        if remote_attacks:
            names = ", ".join(attack["name"] for attack in remote_attacks)
            state["log"] = (
                f"Turno {state['turn']}: ação à distância ({names}) causou "
                f"-{remote_damage} integridade."
            )
        elif attacks:
            state["log"] = f"Ataque atingiu a defesa: -{damage} integridade" + (
                f" e -{focus_loss} RAM neste turno." if focus_loss else "."
            )
        else:
            state["log"] = "Invasores avançam; antecipe o ataque com suas cartas."
    verdict = {
        "turn": state["turn"],
        "rating": "ARRISCADA" if damage else "PRAGMATICA" if attacks else "OTIMA",
        "deltas": {"integrity": -damage, "ram": state["ram"] - ram_before},
        "summary": (
            f"A defesa sofreu {damage} de dano ({remote_damage} à distância) "
            f"no turno {state['turn']}."
            if damage else f"A defesa não sofreu dano no turno {state['turn']}."
        ),
        "tip": "Priorize o invasor que dispara ou mantém um efeito ativo.",
    }
    state["turn_verdict"] = verdict
    return {"turn": state["turn"], "damage": damage, "breached": len(breached),
            "attacks": attacks, "movements": movements, "turn_verdict": verdict}


def _finish_wave(state):
    payment = WAVES[state["wave"]]["payment"]
    state["money"] += payment
    state["report"] = {
        "name": WAVES[state["wave"]]["name"], "payment": payment,
        "damage": state["wave_damage"], "kills": state["wave_kills"],
        "integrity": state["integrity"], "attacks": list(state["wave_attacks"]),
    }
    state["phase"] = "report"
    state["log"] = "Hikari: Cada sistema protegido representa pessoas reais."


def repair(state):
    if state["phase"] != "report":
        raise ValueError("Reparos só estão disponíveis no relatório.")
    if state["money"] < 5:
        raise ValueError("Reparo custa 5 moedas.")
    if state["integrity"] >= MAX_INTEGRITY:
        raise ValueError("A integridade já está completa.")
    state["money"] -= 5
    healed = min(20, MAX_INTEGRITY - state["integrity"])
    state["integrity"] += healed
    state["log"] = f"Reparo aplicado: +{healed} de integridade."


def buy_card(state, card_id):
    if state["phase"] != "report":
        raise ValueError("Compras só estão disponíveis no relatório.")
    if card_id not in SHOP:
        raise ValueError("Carta indisponível.")
    if state["money"] < 6:
        raise ValueError("Uma carta custa 6 moedas.")
    state["money"] -= 6
    state["discard"].append(card_id)
    state["log"] = f"{CARDS[card_id]['name']} adicionada ao descarte."


def next_wave(state):
    if state["phase"] != "report":
        raise ValueError("Conclua a onda antes de avançar.")
    if state["wave"] + 1 == len(WAVES):
        state["phase"] = "won"
        state["log"] = "Hikari: Uma internet mais segura se constrói juntos!"
    else:
        _start_wave(state, state["wave"] + 1)
