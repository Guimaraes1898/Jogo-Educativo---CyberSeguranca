"""Regras do duelo: não lê entradas nem imprime no terminal."""

from cartas import AMEACAS, PREVENCOES, RESPOSTAS

LIMITE_PREPARACAO = 2


def _buscar_carta(cartas, identificador):
    for carta in cartas:
        if carta["id"] == identificador:
            return carta
    raise ValueError("Carta desconhecida.")


def preparar(estado, identificador=None):
    """Usa um espaço de preparação; None representa economizar."""
    if estado["fase"] != "preparacao":
        raise ValueError("A fase de preparação terminou.")
    if identificador is not None:
        carta = _buscar_carta(PREVENCOES, identificador)
        if identificador in estado["protecao"]:
            raise ValueError("Essa prevenção já foi preparada.")
        if estado["recursos"] < carta["custo"]:
            raise ValueError("Recursos insuficientes para essa carta.")
        estado["recursos"] -= carta["custo"]
        estado["protecao"].append(identificador)

    estado["escolhas_preparacao"] += 1
    if estado["escolhas_preparacao"] == LIMITE_PREPARACAO:
        estado["fase"] = "resposta"


def ameaca_atual(estado):
    """Retorna a ameaça aguardando resposta."""
    if estado["fase"] != "resposta":
        raise ValueError("Não há ameaça aguardando resposta.")
    return AMEACAS[estado["turno"]]


def responder(estado, identificador=None):
    """Resolve uma ameaça; None representa não usar uma carta de resposta."""
    ameaca = ameaca_atual(estado)
    resposta = None
    if identificador is not None:
        resposta = _buscar_carta(RESPOSTAS, identificador)
        if estado["recursos"] < resposta["custo"]:
            raise ValueError("Recursos insuficientes para essa carta.")

    reducao_preventiva = 0
    if ameaca["id"] in estado["protecao"]:
        prevencao = _buscar_carta(PREVENCOES, ameaca["id"])
        reducao_preventiva = prevencao["reducao"]

    reducao_resposta = 0
    if resposta is not None:
        estado["recursos"] -= resposta["custo"]
        reducao_resposta = resposta["reducao"]

    dano = max(0, ameaca["dano"] - reducao_preventiva - reducao_resposta)
    estado["integridade"] = max(0, estado["integridade"] - dano)
    resultado = {
        "ameaca": ameaca["id"],
        "prevencao": reducao_preventiva,
        "resposta": reducao_resposta,
        "dano": dano,
    }
    estado["historico"].append(resultado)
    estado["turno"] += 1
    if estado["integridade"] == 0 or estado["turno"] == len(AMEACAS):
        estado["fase"] = "finalizado"
    return resultado
