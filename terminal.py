"""Apresentação e menus: única camada que conversa com quem joga."""

from cartas import PREVENCOES, RESPOSTAS
from duelo import LIMITE_PREPARACAO, ameaca_atual, preparar, responder
from finais import avaliar_final
from protagonista import PROTAGONISTA, criar_estado


def mostrar_estado(estado):
    print(f"\nIntegridade da Empresa: {estado['integridade']}/100 | "
          f"Recursos: {estado['recursos']}/12")


def mostrar_carta(carta, tipo):
    print(f"\n{carta['nome']} ({tipo})")
    if "custo" in carta:
        print(f"  Custo: {carta['custo']} recursos | Redução de dano: {carta['reducao']}")
    else:
        print(f"  Dano inicial: {carta['dano']}")
    print(f"  O que faz: {carta['o_que_faz']}")
    print(f"  Por que importa na vida real: {carta['por_que_importa']}")


def escolher(cartas, rotulo_zero, tipo):
    for numero, carta in enumerate(cartas, 1):
        print(f"\n[{numero}]", end=" ")
        mostrar_carta(carta, tipo)
    print(f"\n[0] {rotulo_zero}")
    while True:
        escolha = input("Sua escolha: ").strip()
        if escolha == "0":
            return None
        for numero, carta in enumerate(cartas, 1):
            if escolha == str(numero):
                return carta["id"]
        print("Escolha um dos números apresentados.")


def jogar():
    estado = criar_estado()
    print("=== GUARDIÃ DO CÓDIGO: O DUELO DA SEGURANÇA ===")
    print(f"\n{PROTAGONISTA['nome']}: {PROTAGONISTA['inicio']}")
    print(f"Jornada: {PROTAGONISTA['evolucao']}")
    print(f'Hikari: "{PROTAGONISTA["lema"]}"')
    print(
        "\nA empresa Ponte Digital prepara o lançamento de um serviço usado por "
        "pessoas reais. O prazo é apertado, e um cibercriminoso ameaça o projeto."
    )
    print(
        "Antes do lançamento, você tem duas escolhas de preparação. Cada carta "
        "preventiva protege contra sua ameaça correspondente. Depois, escolha "
        "como responder a cada ataque. Recursos não são recuperados."
    )
    mostrar_estado(estado)

    while estado["fase"] == "preparacao":
        print(f"\n--- Preparação {estado['escolhas_preparacao'] + 1}/{LIMITE_PREPARACAO} ---")
        escolha = escolher(PREVENCOES, "Economizar este espaço e recursos", "prevenção")
        try:
            preparar(estado, escolha)
        except ValueError as erro:
            print(f"Não foi possível jogar: {erro}")
            continue
        print('Hikari: "Cada decisão de hoje muda o amanhã!"')
        mostrar_estado(estado)

    print("\n=== LANÇAMENTO: O DUELO COMEÇA ===")
    while estado["fase"] == "resposta":
        ameaca = ameaca_atual(estado)
        print(f"\n--- Turno {estado['turno'] + 1} ---")
        print(ameaca["fala"])
        mostrar_carta(ameaca, "ataque")
        if ameaca["id"] in estado["protecao"]:
            print("Hikari: A prevenção correspondente já está preparada!")
        else:
            print("Hikari: Não preparamos uma defesa específica para isso!")
        escolha_valida = False
        while not escolha_valida:
            escolha = escolher(RESPOSTAS, "Não usar carta de resposta", "resposta")
            try:
                resultado = responder(estado, escolha)
            except ValueError as erro:
                print(f"Não foi possível jogar: {erro}")
            else:
                escolha_valida = True
        print(
            f"\nDano inicial: {ameaca['dano']} | Redução preventiva: {resultado['prevencao']} "
            f"| Redução de resposta: {resultado['resposta']} | Dano sofrido: {resultado['dano']}"
        )
        print('Hikari: "Ainda há pessoas contando conosco!"')
        mostrar_estado(estado)

    final = avaliar_final(estado)
    print(f"\n=== FINAL: {final['titulo']} ===")
    print(final["texto"])
    print(
        "\nLição: neste duelo, cada prevenção custa 2 recursos e reduz em 20 "
        "o dano da ameaça correspondente; conter uma emergência custa 5 e reduz 18. "
        "Na vida real, as medidas dependem do contexto e não garantem proteção absoluta."
    )


def iniciar():
    try:
        jogar()
    except (EOFError, KeyboardInterrupt):
        print("\nPartida encerrada.")
