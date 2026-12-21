"""Post-mortem, codex e finais da campanha, sem entrada ou saída."""

from atos import ATOS

CODEX = {
    "shift_left": (
        "Shift-Left",
        "Considerar segurança desde o planejamento e desenvolvimento, antes da operação.",
    ),
    "telemetria": (
        "Telemetria",
        "Sinais e medições ajudam a equipe a observar o comportamento de um sistema.",
    ),
    "resposta": (
        "Resposta a incidentes",
        "Ações coordenadas para identificar, conter e recuperar-se de um incidente.",
    ),
    "divida": (
        "Dívida de segurança",
        "Riscos e correções adiadas que podem aumentar custos e danos futuros.",
    ),
    "resiliencia": (
        "Resiliência",
        "Capacidade de manter ou recuperar serviços mesmo diante de falhas.",
    ),
    "tradeoff": (
        "Trade-off",
        "Escolha entre objetivos em conflito, como disponibilidade e contenção.",
    ),
}


def post_mortem(resumo):
    """Agrupa danos por causa e conserva cada escolha de crise."""
    falhas = {}
    decisoes = []
    for evento in resumo["historico"]:
        alvo = evento["alvo"]
        falhas[alvo] = falhas.get(alvo, 0) + evento["dano"]
        if evento["crise"]:
            crise = evento["crise"]
            falhas[alvo] += max(0, -crise["efeitos"].get("integridade", 0))
            decisoes.append(crise)
    return {
        "nome": resumo["nome"],
        "turnos": len(resumo["historico"]),
        "integridade": resumo["integridade"],
        "disponibilidade": resumo["disponibilidade"],
        "falhas": sorted(falhas.items(), key=lambda item: (-item[1], item[0])),
        "decisoes": decisoes,
        "divida": resumo["divida_ao_final"],
        "alertas": resumo["alertas_ao_final"],
        "reputacao": resumo["reputacao_ao_final"],
    }


def resumo_campanha(campanha):
    avaliar_campanha(campanha)
    falhas = {}
    decisoes = []
    for duelo in campanha["duelos"]:
        relatorio = post_mortem(duelo)
        for origem, dano in relatorio["falhas"]:
            falhas[origem] = falhas.get(origem, 0) + dano
        for decisao in relatorio["decisoes"]:
            decisoes.append((duelo["nome"], decisao))
    return {
        "turnos": sum(len(duelo["historico"]) for duelo in campanha["duelos"]),
        "falhas": sorted(falhas.items(), key=lambda item: (-item[1], item[0])),
        "decisoes": decisoes,
    }


def avaliar_campanha(campanha):
    if campanha["duelo"] is not None or len(campanha["duelos"]) != len(ATOS):
        raise ValueError("A campanha ainda não terminou.")
    duelos = campanha["duelos"]
    if any(duelo["integridade"] == 0 for duelo in duelos) or campanha["reputacao"] <= 25:
        return {
            "id": "incidente",
            "titulo": "Cicatrizes e reconstrução",
            "texto": (
                "Incidentes graves abalaram as empresas. Hikari reúne as equipes "
                "para reconstruir a confiança com segurança desde o início."
            ),
        }
    if any(duelo["disponibilidade"] <= 35 for duelo in duelos) or campanha["divida"] >= 6:
        return {
            "id": "desgaste",
            "titulo": "Defesa sob desgaste",
            "texto": (
                "Os serviços resistiram, mas interrupções ou dívida acumulada "
                "exigem um plano de recuperação sustentável."
            ),
        }
    if campanha["reputacao"] > 60 and all(duelo["integridade"] >= 50 for duelo in duelos):
        return {
            "id": "solido",
            "titulo": "Guardiã da arquitetura segura",
            "texto": (
                "As equipes preservaram a operação e a confiança. Hikari inspira "
                "cada projeto a começar com as pessoas e a segurança em mente."
            ),
        }
    return {
        "id": "ressalvas",
        "titulo": "Uma rede mais forte, com ressalvas",
        "texto": (
            "A campanha termina com serviços em operação e riscos a corrigir. "
            "Hikari transforma as lições em prioridades para o próximo projeto."
        ),
    }
