"""Dados da jornada e estado inicial, independentes da interface."""

PROTAGONISTA = {
    "nome": "Hikari",
    "lema": "Uma internet mais segura começa com as escolhas que fazemos hoje!",
    "inicio": "Uma desenvolvedora iniciante, idealista e determinada.",
    "evolucao": "De iniciante idealista a guardiã de uma arquitetura segura.",
}


def criar_estado():
    """Cria uma partida nova; nenhuma informação é compartilhada entre partidas."""
    return {
        "integridade": 100,
        "recursos": 12,
        "fase": "preparacao",
        "escolhas_preparacao": 0,
        "protecao": [],
        "turno": 0,
        "historico": [],
    }
