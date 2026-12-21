"""Persistência JSON da campanha, com validação e substituição atômica."""

import json
import os
import tempfile
from pathlib import Path

from atos import ATOS
from campanha import PONTOS_POR_TURNO
from cartas import AMEACAS_CAMPANHA, CARTAS_CAMPANHA
from crises import CRISES
from relatorios import CODEX

VERSAO = 1
CAMINHO_PADRAO = Path(__file__).with_name("campanha_salva.json")


class ErroSalvamento(ValueError):
    """O conteúdo de um salvamento não pode ser usado."""


def _exigir(condicao):
    if not condicao:
        raise ErroSalvamento("Arquivo de campanha inválido ou incompatível.")


def _numero(valor, minimo=0, maximo=None):
    return type(valor) is int and valor >= minimo and (maximo is None or valor <= maximo)


def _validar_evento(evento):
    _exigir(isinstance(evento, dict))
    for chave in ("ameaca", "nome", "alvo", "o_que_faz", "por_que_importa"):
        _exigir(isinstance(evento.get(chave), str))
    _exigir(evento["ameaca"] in {c["id"] for c in AMEACAS_CAMPANHA})
    for chave in ("dano_bruto", "reducao", "dano"):
        _exigir(_numero(evento.get(chave)))
    combos = evento.get("combos")
    _exigir(isinstance(combos, list))
    _exigir(all(isinstance(par, list) and len(par) == 2 and
                all(isinstance(item, str) for item in par) for par in combos))
    _exigir("crise" in evento)
    crise = evento["crise"]
    if crise is not None:
        _exigir(isinstance(crise, dict))
        for chave in ("titulo", "escolha", "texto"):
            _exigir(isinstance(crise.get(chave), str))
        efeitos = crise.get("efeitos")
        _exigir(isinstance(efeitos, dict))
        _exigir(all(chave in ("integridade", "disponibilidade", "divida", "reputacao")
                    and type(valor) is int for chave, valor in efeitos.items()))


def _validar_duelo(duelo, arquivado):
    _exigir(isinstance(duelo, dict))
    _exigir(isinstance(duelo.get("nome"), str))
    ameacas = duelo.get("ameacas")
    ids_ameacas = {c["id"] for c in AMEACAS_CAMPANHA}
    _exigir(isinstance(ameacas, list) and bool(ameacas))
    _exigir(all(isinstance(item, str) and item in ids_ameacas for item in ameacas))
    indice = duelo.get("indice")
    _exigir(_numero(indice, 0, len(ameacas)))
    fase = duelo.get("fase")
    _exigir(fase in ("acao", "crise", "finalizado"))
    _exigir(not arquivado or fase == "finalizado")
    for chave in ("integridade", "disponibilidade"):
        _exigir(_numero(duelo.get(chave), 0, 100))
    _exigir(_numero(duelo.get("pontos"), 0, PONTOS_POR_TURNO))
    _exigir(_numero(duelo.get("agressividade"), 0, 10))
    _exigir(type(duelo.get("revelada")) is bool)
    ids_cartas = {c["id"] for c in CARTAS_CAMPANHA}
    ids_preventivas = {c["id"] for c in CARTAS_CAMPANHA if c["tipo"] == "prevencao"}
    for chave in ("preparadas", "jogadas", "cartas_usadas"):
        itens = duelo.get(chave)
        _exigir(isinstance(itens, list))
        _exigir(all(isinstance(item, str) and item in ids_cartas for item in itens))
        _exigir(len(itens) == len(set(itens)))
    _exigir(all(item in ids_preventivas for item in duelo["preparadas"]))
    historico = duelo.get("historico")
    _exigir(isinstance(historico, list))
    for evento in historico:
        _validar_evento(evento)
    _exigir(len(historico) == indice + (1 if fase == "crise" else 0))
    if fase == "crise":
        _exigir(indice < len(ameacas))
        _exigir(duelo.get("crise") in CRISES.values())
        _exigir(historico[-1]["crise"] is None)
    else:
        _exigir(duelo.get("crise") is None)
        if fase == "acao":
            _exigir(indice < len(ameacas) and duelo["integridade"] > 0)
        else:
            _exigir(indice == len(ameacas) or duelo["integridade"] == 0)
    if arquivado:
        for chave in ("divida_ao_final", "alertas_ao_final"):
            _exigir(_numero(duelo.get(chave)))
        _exigir(_numero(duelo.get("reputacao_ao_final"), 0, 100))


def validar_campanha(campanha):
    _exigir(isinstance(campanha, dict))
    for chave in ("divida", "alertas_ignorados"):
        _exigir(_numero(campanha.get(chave)))
    _exigir(_numero(campanha.get("reputacao"), 0, 100))
    codex = campanha.get("codex")
    _exigir(isinstance(codex, list))
    _exigir(all(isinstance(termo, str) and termo in CODEX for termo in codex))
    _exigir(len(codex) == len(set(codex)))
    duelos = campanha.get("duelos")
    _exigir(isinstance(duelos, list) and len(duelos) <= len(ATOS))
    for indice, duelo in enumerate(duelos):
        _validar_duelo(duelo, True)
        _exigir(duelo["nome"] == ATOS[indice]["nome"])
    _exigir("duelo" in campanha)
    duelo = campanha["duelo"]
    if duelo is not None:
        _exigir(len(duelos) < len(ATOS))
        _validar_duelo(duelo, False)
        _exigir(duelo["nome"] == ATOS[len(duelos)]["nome"])


def salvar_campanha(campanha, caminho=CAMINHO_PADRAO):
    validar_campanha(campanha)
    caminho = Path(caminho)
    temporario = None
    try:
        with tempfile.NamedTemporaryFile(
            mode="w", encoding="utf-8", dir=caminho.parent, delete=False
        ) as arquivo:
            temporario = Path(arquivo.name)
            json.dump({"versao": VERSAO, "campanha": campanha}, arquivo, ensure_ascii=False, indent=2)
            arquivo.flush()
            os.fsync(arquivo.fileno())
        os.replace(temporario, caminho)
    finally:
        if temporario is not None and temporario.exists():
            temporario.unlink()


def carregar_campanha(caminho=CAMINHO_PADRAO):
    try:
        with Path(caminho).open(encoding="utf-8") as arquivo:
            dados = json.load(arquivo)
    except (json.JSONDecodeError, UnicodeDecodeError) as erro:
        raise ErroSalvamento("Arquivo de campanha não contém JSON válido.") from erro
    _exigir(isinstance(dados, dict) and dados.get("versao") == VERSAO)
    campanha = dados.get("campanha")
    validar_campanha(campanha)
    return campanha
