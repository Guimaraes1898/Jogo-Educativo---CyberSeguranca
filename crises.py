"""Cenários de crise e consequências explícitas das escolhas."""

CRISES = {
    "chave_vazada": {
        "titulo": "Chave de API vazada",
        "descricao": "A equipe precisa decidir como interromper a exposição.",
        "opcoes": [
            {
                "id": "revogar", "texto": "Revogar já: interrompe integrações de parceiros.",
                "efeitos": {"disponibilidade": -15, "reputacao": -3},
            },
            {
                "id": "rotacao_gradual",
                "texto": "Rotacionar aos poucos: preserva integrações, mas mantém uma janela de exposição.",
                "efeitos": {"integridade": -8, "reputacao": -10, "divida": 1},
            },
        ],
    },
    "checkout": {
        "titulo": "Checkout sob suspeita",
        "descricao": "Sinais de invasão exigem uma decisão sobre as vendas.",
        "opcoes": [
            {
                "id": "isolar", "texto": "Isolar o banco: interrompe as vendas por duas horas.",
                "efeitos": {"disponibilidade": -20, "reputacao": -3},
            },
            {
                "id": "manter", "texto": "Manter no ar: evita a parada, mas aumenta o risco de vazamento.",
                "efeitos": {"integridade": -10, "reputacao": -12, "divida": 1},
            },
        ],
    },
    "geral": {
        "titulo": "Crise de segurança",
        "descricao": "A contenção imediata pode afetar o serviço; adiar mantém a exposição.",
        "opcoes": [
            {
                "id": "conter", "texto": "Isolar componentes: reduz a exposição, mas interrompe serviços.",
                "efeitos": {"disponibilidade": -15, "reputacao": -3},
            },
            {
                "id": "adiar", "texto": "Continuar operando: preserva serviços, mas prolonga a exposição.",
                "efeitos": {"integridade": -8, "reputacao": -10, "divida": 1},
            },
        ],
    },
}


def obter_crise(ameaca):
    """Seleciona o cenário sem depender da interface de apresentação."""
    return CRISES.get(ameaca["id"], CRISES["geral"])
