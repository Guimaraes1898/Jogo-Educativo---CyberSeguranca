"""Demonstração de terminal das regras da etapa 1, sem os atos completos."""

from campanha import (
    concluir_duelo, criar_campanha, iniciar_duelo, jogar_carta,
    resolver_ataque, resolver_crise,
)
from cartas import CARTAS_CAMPANHA
from protagonista import PROTAGONISTA


def estado(campanha):
    duelo = campanha["duelo"]
    print(
        f"\nIntegridade: {duelo['integridade']} | Disponibilidade: {duelo['disponibilidade']} "
        f"| Pontos: {duelo['pontos']} | Dívida: {campanha['divida']} "
        f"| Alertas ignorados: {campanha['alertas_ignorados']} "
        f"| Reputação: {campanha['reputacao']}"
    )


def mostrar_cartas():
    print("\nCartas disponíveis (prevenções duram o duelo; demais efeitos duram o turno):")
    for numero, carta in enumerate(CARTAS_CAMPANHA, 1):
        print(f"\n[{numero}] {carta['nome']} — {carta['tipo']}, {carta['custo']} pontos")
        print(f"  O que faz: {carta['o_que_faz']}")
        print(f"  Por que importa na vida real: {carta['por_que_importa']}")
        if carta["tipo"] == "prevencao":
            print(f"  Efeito: reduz em 6 o dano contra {carta['alvo']} nos próximos ataques.")
        elif carta["tipo"] == "defesa":
            parceira = next(c for c in CARTAS_CAMPANHA if c["id"] == carta["combo"])
            print(
                f"  Efeito: reduz em 8 contra {carta['alvo']}; "
                f"com {parceira['nome']}, reduz mais 6."
            )
        elif carta["tipo"] == "resposta":
            print(f"  Efeito: reduz em {carta['reducao']} o dano de qualquer ameaça.")
    print("\n[0] Encerrar ações e enfrentar o próximo ataque")


def tratar_crise(campanha):
    crise = campanha["duelo"]["crise"]
    print(f"\n!!! CRISE: {crise['titulo']} !!!\n{crise['descricao']}")
    for numero, opcao in enumerate(crise["opcoes"], 1):
        efeitos = ", ".join(f"{nome}: {valor:+d}" for nome, valor in opcao["efeitos"].items())
        print(f"[{numero}] {opcao['texto']} ({efeitos})")
    while True:
        escolha = input("Sua decisão: ").strip()
        for numero, opcao in enumerate(crise["opcoes"], 1):
            if escolha == str(numero):
                resultado = resolver_crise(campanha, opcao["id"])
                print(f"Hikari: Assumimos esta escolha: {resultado['texto']}")
                print(f"Consequências aplicadas: {resultado['efeitos']}")
                return
        print("Escolha um dos números apresentados.")


def executar_duelo(campanha, nome, ameacas):
    iniciar_duelo(campanha, nome, ameacas)
    duelo = campanha["duelo"]
    print(f"\n=== {nome} | Agressividade adicional: +{duelo['agressividade']} ===")
    while duelo["fase"] != "finalizado":
        if duelo["fase"] == "crise":
            tratar_crise(campanha)
            continue
        print(f"\n--- Turno {duelo['indice'] + 1}/{len(duelo['ameacas'])} ---")
        estado(campanha)
        mostrar_cartas()
        while True:
            escolha = input(f"\nCarta (pontos restantes: {duelo['pontos']}): ").strip()
            if escolha == "0":
                break
            carta = next(
                (c for numero, c in enumerate(CARTAS_CAMPANHA, 1) if escolha == str(numero)),
                None,
            )
            if carta is None:
                print("Escolha um dos números apresentados.")
                continue
            try:
                intencao = jogar_carta(campanha, carta["id"])
            except ValueError as erro:
                print(f"Não foi possível jogar: {erro}")
                continue
            print(f"Hikari ativou: {carta['nome']}.")
            if intencao is not None:
                print(f"Próxima intenção: {intencao['nome']} ({intencao['alvo']}).")
                print(f"  O que faz: {intencao['o_que_faz']}")
                print(f"  Por que importa: {intencao['por_que_importa']}")
        ataque = resolver_ataque(campanha)
        print(f"\nAtaque: {ataque['nome']} | Dano inicial: {ataque['dano_bruto']} "
              f"| Redução: {ataque['reducao']} | Dano: {ataque['dano']}")
        print(f"  O que faz: {ataque['o_que_faz']}")
        print(f"  Por que importa na vida real: {ataque['por_que_importa']}")
        if ataque["combos"]:
            print("Combo ativado: preparação e defesa fortaleceram uma à outra!")
        print('Hikari: "As pessoas por trás deste sistema contam conosco!"')
        estado(campanha)
    resumo = concluir_duelo(campanha)
    print(f"\nFim do ensaio: {resumo['nome']}.")
    for evento in resumo["historico"]:
        print(f"- {evento['nome']}: {evento['dano']} de dano.")
        if evento["crise"]:
            print(f"  Crise: {evento['crise']['texto']}")


def main():
    campanha = criar_campanha()
    print("=== GUARDIÃ DO CÓDIGO: ENSAIO DA CAMPANHA ===")
    print(f"{PROTAGONISTA['nome']}: {PROTAGONISTA['lema']}")
    print("Dois duelos de ensaio demonstram as regras; ainda não são os atos da campanha.")
    print("Pontos são renovados a cada turno. Dívida aumenta a agressividade do próximo duelo.")
    executar_duelo(campanha, "Ensaio 1", ["chave_vazada", "entrada_maliciosa", "checkout"])
    executar_duelo(campanha, "Ensaio 2", ["conta_abusada", "pico", "cadeia"])
    print("\nFim da demonstração. O progresso deste ensaio não é salvo em arquivo.")


if __name__ == "__main__":
    try:
        main()
    except (EOFError, KeyboardInterrupt):
        print("\nEnsaio encerrado.")
