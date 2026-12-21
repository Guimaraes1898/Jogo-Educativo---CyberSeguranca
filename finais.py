"""Avaliação dos finais, separada das regras e da apresentação."""


def avaliar_final(estado):
    if estado["fase"] != "finalizado":
        raise ValueError("O duelo ainda não terminou.")

    if estado["integridade"] <= 50:
        return {
            "id": "incidente",
            "titulo": "Incidente grave",
            "texto": (
                "O lançamento sofre com os danos acumulados. Hikari promete "
                "levar segurança para o início do próximo projeto."
            ),
        }
    if estado["recursos"] <= 2:
        return {
            "id": "desgaste",
            "titulo": "Vitória com desgaste",
            "texto": (
                "A empresa continua operando, mas a equipe esgotou quase todos "
                "os recursos em emergências."
            ),
        }
    if estado["integridade"] >= 80 and len(estado["protecao"]) == 2:
        return {
            "id": "solido",
            "titulo": "Arquitetura guardiã",
            "texto": (
                "O lançamento é preservado. Ao proteger o projeto desde cedo, "
                "Hikari se torna uma guardiã de arquitetura segura."
            ),
        }
    return {
        "id": "ressalvas",
        "titulo": "Lançamento com ressalvas",
        "texto": (
            "A empresa segue em operação, mas restaram riscos e lições para "
            "o próximo ciclo de desenvolvimento."
        ),
    }
