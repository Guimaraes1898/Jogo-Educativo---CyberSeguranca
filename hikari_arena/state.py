"""Estado da arena; não importa a camada gráfica."""

import random

from .cards import STARTING_DECK

MAX_INTEGRITY = 100
MAX_RAM = 4
HAND_SIZE = 4
SAFE_BORROW_LIMIT = 3


def new_game(seed=None):
    rng = random.Random(seed)
    deck = list(STARTING_DECK)
    rng.shuffle(deck)
    return {
        "rng": rng, "phase": "battle", "wave": 0,
        "integrity": MAX_INTEGRITY, "ram": MAX_RAM, "money": 0,
        "heat": 0, "borrowed": 0, "overclock_locked": False,
        "draw": deck, "discard": [], "hand": [], "enemies": [],
        "selected": None, "wave_damage": 0, "wave_kills": 0, "turn": 0,
        "turn_verdict": None, "wave_attacks": [],
        "report": None, "log": "Hikari: Por quem depende destes sistemas!",
    }


def draw_hand(state):
    """Recompõe a mão, embaralhando o descarte quando necessário."""
    while len(state["hand"]) < HAND_SIZE:
        if not state["draw"]:
            if not state["discard"]:
                break
            state["draw"] = state["discard"]
            state["discard"] = []
            state["rng"].shuffle(state["draw"])
        state["hand"].append(state["draw"].pop())
