"""Modelo e regras de campanha, independentes de menus e armazenamento."""

from copy import deepcopy

from cartas import AMEACAS_CAMPANHA, CARTAS_CAMPANHA
from crises import obter_crise

PONTOS_POR_TURNO = 4
LIMIAR_DIVIDA = 3


def _buscar(catalogo, identificador):
    for item in catalogo:
        if item["id"] == identificador:
            return item
    raise ValueError("Identificador desconhecido: " + str(identificador))


def criar_campanha():
    return {
        "divida": 0,
        "alertas_ignorados": 0,
        "reputacao": 100,
        "codex": [],
        "duelos": [],
        "duelo": None,
    }


def iniciar_duelo(campanha, nome, ameacas):
    """Inicia um duelo configurável; o catálogo não define os atos."""
    if campanha["duelo"] is not None:
        raise ValueError("Conclua o duelo anterior antes de iniciar outro.")
    if not nome or not ameacas:
        raise ValueError("Informe o nome e pelo menos uma ameaça para o duelo.")
    ids = list(ameacas)
    if not ids:
        raise ValueError("Informe pelo menos uma ameaça para o duelo.")
    for identificador in ids:
        _buscar(AMEACAS_CAMPANHA, identificador)
    campanha["duelo"] = {
        "nome": nome,
        "ameacas": ids,
        "indice": 0,
        "fase": "acao",
        "integridade": 100,
        "disponibilidade": 100,
        "pontos": PONTOS_POR_TURNO,
        "agressividade": min(10, campanha["divida"] * 2),
        "preparadas": [],
        "jogadas": [],
        "cartas_usadas": [],
        "revelada": False,
        "crise": None,
        "historico": [],
    }


def _duelo_em_fase(campanha, fase):
    duelo = campanha["duelo"]
    if duelo is None or duelo["fase"] != fase:
        raise ValueError("A ação não está disponível nesta fase do duelo.")
    return duelo


def jogar_carta(campanha, identificador):
    """Gasta pontos e aplica uma carta; devolve a intenção só para investigação."""
    duelo = _duelo_em_fase(campanha, "acao")
    carta = _buscar(CARTAS_CAMPANHA, identificador)
    if identificador in duelo["jogadas"]:
        raise ValueError("Essa carta já foi usada neste turno.")
    if identificador in duelo["preparadas"]:
        raise ValueError("Essa prevenção já foi preparada neste duelo.")
    if duelo["pontos"] < carta["custo"]:
        raise ValueError("Pontos insuficientes neste turno.")

    duelo["pontos"] -= carta["custo"]
    duelo["jogadas"].append(identificador)
    if identificador not in duelo["cartas_usadas"]:
        duelo["cartas_usadas"].append(identificador)
    termos = {
        "prevencao": "shift_left",
        "investigacao": "telemetria",
        "resposta": "resposta",
        "engenharia": "divida",
    }
    if carta["tipo"] in termos:
        desbloquear(campanha, termos[carta["tipo"]])
    if carta["tipo"] == "prevencao":
        duelo["preparadas"].append(identificador)
    if identificador == "refatoracao":
        campanha["divida"] = max(0, campanha["divida"] - 1)
    if carta["tipo"] == "investigacao":
        duelo["revelada"] = True
        if identificador == "investigacao":
            campanha["alertas_ignorados"] = max(0, campanha["alertas_ignorados"] - 1)
        return deepcopy(_buscar(AMEACAS_CAMPANHA, duelo["ameacas"][duelo["indice"]]))
    return None


def desbloquear(campanha, termo):
    if termo not in campanha["codex"]:
        campanha["codex"].append(termo)


def _avancar_turno(duelo):
    duelo["indice"] += 1
    duelo["jogadas"] = []
    duelo["revelada"] = False
    if duelo["integridade"] == 0 or duelo["indice"] == len(duelo["ameacas"]):
        duelo["fase"] = "finalizado"
        duelo["pontos"] = 0
    else:
        duelo["fase"] = "acao"
        duelo["pontos"] = PONTOS_POR_TURNO


def resolver_ataque(campanha):
    """Resolve o próximo ataque e pausa para crise quando aplicável."""
    duelo = _duelo_em_fase(campanha, "acao")
    ameaca = _buscar(AMEACAS_CAMPANHA, duelo["ameacas"][duelo["indice"]])
    reducao = 0
    combos = []
    defesa_ativa = False
    for identificador in duelo["preparadas"]:
        carta = _buscar(CARTAS_CAMPANHA, identificador)
        if carta["alvo"] == ameaca["alvo"]:
            reducao += 6
    for identificador in duelo["jogadas"]:
        carta = _buscar(CARTAS_CAMPANHA, identificador)
        if carta["tipo"] == "defesa":
            defesa_ativa = True
            if carta["alvo"] == ameaca["alvo"]:
                reducao += 8
                if carta["combo"] in duelo["preparadas"]:
                    reducao += 6
                    combos.append([carta["combo"], carta["id"]])
        elif carta["tipo"] == "resposta":
            defesa_ativa = True
            reducao += carta["reducao"]

    dano_bruto = ameaca["dano"] + duelo["agressividade"]
    dano = min(duelo["integridade"], max(0, dano_bruto - reducao))
    duelo["integridade"] -= dano
    if dano >= 10:
        campanha["divida"] += 1
    if dano > 0 and not defesa_ativa:
        campanha["alertas_ignorados"] += 1
    evento = {
        "ameaca": ameaca["id"],
        "nome": ameaca["nome"],
        "alvo": ameaca["alvo"],
        "o_que_faz": ameaca["o_que_faz"],
        "por_que_importa": ameaca["por_que_importa"],
        "dano_bruto": dano_bruto,
        "reducao": min(dano_bruto, reducao),
        "dano": dano,
        "combos": combos,
        "crise": None,
    }
    duelo["historico"].append(evento)
    if campanha["divida"]:
        desbloquear(campanha, "divida")
    if ameaca["alvo"] == "escala":
        desbloquear(campanha, "resiliencia")
    if (ameaca["critica"] and dano > 0) or campanha["divida"] >= LIMIAR_DIVIDA:
        desbloquear(campanha, "tradeoff")
        duelo["crise"] = deepcopy(obter_crise(ameaca))
        duelo["fase"] = "crise"
    else:
        _avancar_turno(duelo)
    return deepcopy(evento)


def resolver_crise(campanha, identificador):
    """Aplica o trade-off e retoma o duelo; a escolha fica no histórico."""
    duelo = _duelo_em_fase(campanha, "crise")
    crise = duelo["crise"]
    opcao = _buscar(crise["opcoes"], identificador)
    efeitos_aplicados = {}
    for metrica, variacao in opcao["efeitos"].items():
        destino = campanha if metrica in ("divida", "reputacao") else duelo
        anterior = destino[metrica]
        novo = max(0, anterior + variacao)
        if metrica != "divida":
            novo = min(100, novo)
        destino[metrica] = novo
        efeitos_aplicados[metrica] = novo - anterior
    resultado = {
        "titulo": crise["titulo"],
        "escolha": opcao["id"],
        "texto": opcao["texto"],
        "efeitos": efeitos_aplicados,
    }
    duelo["historico"][-1]["crise"] = resultado
    duelo["crise"] = None
    _avancar_turno(duelo)
    return deepcopy(resultado)


def concluir_duelo(campanha):
    """Arquiva o histórico e conserva as cicatrizes para o próximo duelo."""
    duelo = _duelo_em_fase(campanha, "finalizado")
    resumo = deepcopy(duelo)
    resumo["divida_ao_final"] = campanha["divida"]
    resumo["alertas_ao_final"] = campanha["alertas_ignorados"]
    resumo["reputacao_ao_final"] = campanha["reputacao"]
    campanha["duelos"].append(resumo)
    campanha["duelo"] = None
    return deepcopy(resumo)
