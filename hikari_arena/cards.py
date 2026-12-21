"""Cartas originais e seus efeitos, sem dependência da interface."""

CARDS = {
    "corte": {
        "name": "Corte de Firewall", "type": "Corte", "cost": 2,
        "damage": 5, "shield_break": 2,
        "description": "Causa 5 de dano e remove até 2 de escudo.",
        "lesson": "Isolar e filtrar acessos reduz a superfície de ataque.",
    },
    "iaijutsu": {
        "name": "Iaijutsu Seguro", "type": "Corte", "cost": 3,
        "damage": 8, "shield_break": 3,
        "description": "Corte preciso: 8 de dano e quebra 3 de escudo.",
        "lesson": "Uma resposta preparada reduz o tempo de exposição.",
    },
    "carga": {
        "name": "Carga Ricochete", "type": "Carga", "cost": 2,
        "damage": 4,
        "description": "Causa 4 de dano e ricocheteia por 3 em um invasor próximo.",
        "lesson": "Segmentar sistemas limita a propagação de incidentes.",
    },
    "explosao": {
        "name": "Selo Explosivo", "type": "Carga", "cost": 3,
        "damage": 5,
        "description": "Causa 5 de dano ao alvo e 3 a inimigos próximos.",
        "lesson": "Defesas em camadas reduzem o impacto de ameaças simultâneas.",
    },
    "lag": {
        "name": "Lag Controlado", "type": "Exploit", "cost": 1,
        "damage": 2, "slow": 1,
        "description": "Causa 2 de dano e atrasa o avanço do alvo por um turno.",
        "lesson": "Limites de acesso dificultam abusos automatizados.",
    },
    "silencio": {
        "name": "Silêncio de Pacote", "type": "Exploit", "cost": 2,
        "damage": 2, "silence": 1,
        "description": "Causa 2 de dano e impede a próxima ação do alvo.",
        "lesson": "Conter uma ameaça compra tempo para investigar.",
    },
    "ram": {
        "name": "Dreno de RAM", "type": "Exploit", "cost": 1,
        "damage": 2, "drain": True,
        "description": "Causa 2 de dano; se o alvo for derrotado, recupera 2 de RAM.",
        "lesson": "Liberar recursos ajuda a manter serviços disponíveis.",
    },
}

STARTING_DECK = [
    "corte", "corte", "iaijutsu", "carga", "carga",
    "explosao", "lag", "lag", "silencio", "ram",
]

SHOP = ("iaijutsu", "explosao", "silencio", "ram")
