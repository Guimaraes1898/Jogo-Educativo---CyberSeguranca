"""Interface de terminal para a campanha completa."""

from atos import ATOS, iniciar_proximo_ato
from campanha import concluir_duelo, criar_campanha, jogar_carta, resolver_ataque, resolver_crise
from cartas import AMEACAS_CAMPANHA, CARTAS_CAMPANHA
from protagonista import PROTAGONISTA
from relatorios import CODEX, avaliar_campanha, post_mortem, resumo_campanha
from salvamento import CAMINHO_PADRAO, carregar_campanha, salvar_campanha


def _escolher(mensagem, opcoes):
    while True:
        escolha = input(mensagem).strip()
        if escolha in opcoes:
            return escolha
        print("Escolha um dos números apresentados.")


def _mostrar_codex(campanha):
    print("\n=== CODEX ===")
    if not campanha["codex"]:
        print("Nenhum termo desbloqueado ainda. Explore cartas e enfrente ameaças!")
    for identificador in campanha["codex"]:
        nome, descricao = CODEX[identificador]
        print(f"- {nome}: {descricao}")


def _detalhe(carta):
    print(f"\n{carta['nome']} | {carta['tipo']} | {carta['custo']} pontos")
    print(f"  O que faz: {carta['o_que_faz']}")
    print(f"  Por que importa na vida real: {carta['por_que_importa']}")
    if carta["tipo"] == "prevencao":
        print(f"  Efeito: reduz 6 de dano de {carta['alvo']} neste duelo.")
    elif carta["tipo"] == "defesa":
        parceira = next(c for c in CARTAS_CAMPANHA if c["id"] == carta["combo"])
        print(f"  Efeito: reduz 8 de {carta['alvo']}; com {parceira['nome']}, mais 6.")
    elif carta["tipo"] == "resposta":
        print(f"  Efeito: reduz {carta['reducao']} de dano neste turno.")
    elif carta["id"] == "refatoracao":
        print("  Efeito: reduz a dívida em 1, até o mínimo de 0.")
    elif carta["id"] == "investigacao":
        print("  Efeito: revela o próximo ataque e reduz em 1 os alertas ignorados.")
    else:
        print("  Efeito: revela o próximo ataque.")


def _cartas():
    print("\n=== SUAS CARTAS ===")
    for numero, carta in enumerate(CARTAS_CAMPANHA, 1):
        print(f"[{numero}] {carta['nome']} ({carta['tipo']}, {carta['custo']} pontos)")


def _estado(campanha):
    duelo = campanha["duelo"]
    preparadas = [
        carta["nome"] for carta in CARTAS_CAMPANHA if carta["id"] in duelo["preparadas"]
    ]
    print(
        f"\nIntegridade: {duelo['integridade']} | Disponibilidade: {duelo['disponibilidade']} "
        f"| Pontos: {duelo['pontos']} | Dívida: {campanha['divida']} "
        f"| Alertas ignorados: {campanha['alertas_ignorados']} | "
        f"Reputação: {campanha['reputacao']}"
    )
    print("Prevenções preparadas: " + (", ".join(preparadas) if preparadas else "nenhuma"))
    jogadas = [carta["nome"] for carta in CARTAS_CAMPANHA if carta["id"] in duelo["jogadas"]]
    if jogadas:
        print("Cartas usadas neste turno: " + ", ".join(jogadas))
    if duelo["revelada"]:
        identificador = duelo["ameacas"][duelo["indice"]]
        ameaca = next(c for c in AMEACAS_CAMPANHA if c["id"] == identificador)
        print(f"Intenção revelada: {ameaca['nome']} ({ameaca['alvo']}).")


def _mostrar_relatorio(resumo):
    relatorio = post_mortem(resumo)
    print(f"\n=== POST-MORTEM: {relatorio['nome']} ===")
    print(
        f"Turnos enfrentados: {relatorio['turnos']} | Integridade: {relatorio['integridade']} "
        f"| Disponibilidade: {relatorio['disponibilidade']}"
    )
    print("Danos por origem (ataques e perda de integridade em crises):")
    for origem, dano in relatorio["falhas"]:
        print(f"- {origem}: {dano}")
    if not relatorio["decisoes"]:
        print("Nenhuma crise exigiu decisão.")
    for decisao in relatorio["decisoes"]:
        print(f"- {decisao['titulo']}: {decisao['texto']} Efeitos: {decisao['efeitos']}")
    usadas = [carta["nome"] for carta in CARTAS_CAMPANHA if carta["id"] in resumo["cartas_usadas"]]
    print("Cartas usadas: " + (", ".join(usadas) if usadas else "nenhuma"))
    print(
        f"Cicatrizes: dívida {relatorio['divida']}, alertas {relatorio['alertas']}, "
        f"reputação {relatorio['reputacao']}."
    )


def _crise(campanha):
    crise = campanha["duelo"]["crise"]
    print(f"\n!!! CRISE: {crise['titulo']} !!!\n{crise['descricao']}")
    for numero, opcao in enumerate(crise["opcoes"], 1):
        efeitos = ", ".join(f"{nome}: {valor:+d}" for nome, valor in opcao["efeitos"].items())
        print(f"[{numero}] {opcao['texto']} ({efeitos})")
    print("[0] Salvar e sair sem decidir agora")
    escolha = _escolher("Sua decisão: ", [str(i) for i in range(len(crise["opcoes"]) + 1)])
    if escolha == "0":
        return False
    resultado = resolver_crise(campanha, crise["opcoes"][int(escolha) - 1]["id"])
    salvar_campanha(campanha)
    print(f"Hikari: {resultado['texto']}")
    print(f"Efeitos aplicados: {resultado['efeitos']}")
    return True


def _acoes(campanha):
    duelo = campanha["duelo"]
    print(f"\n--- Turno {duelo['indice'] + 1}/{len(duelo['ameacas'])} ---")
    _estado(campanha)
    _cartas()
    detalhes = len(CARTAS_CAMPANHA) + 1
    codex = detalhes + 1
    sair = detalhes + 2
    print(f"[{detalhes}] Ver detalhes de todas as cartas | [{codex}] Codex | [{sair}] Salvar e sair")
    print("[0] Encerrar ações e enfrentar o ataque")
    opcoes = [str(i) for i in range(sair + 1)]
    while True:
        escolha = int(_escolher(f"\nSua escolha (pontos: {duelo['pontos']}): ", opcoes))
        if escolha == sair:
            return False
        if escolha == codex:
            _mostrar_codex(campanha)
        elif escolha == detalhes:
            for carta in CARTAS_CAMPANHA:
                _detalhe(carta)
        elif escolha == 0:
            evento = resolver_ataque(campanha)
            salvar_campanha(campanha)
            print(
                f"\nAtaque: {evento['nome']} | Dano inicial: {evento['dano_bruto']} "
                f"| Redução: {evento['reducao']} | Dano sofrido: {evento['dano']}"
            )
            print(f"  O que faz: {evento['o_que_faz']}")
            print(f"  Por que importa na vida real: {evento['por_que_importa']}")
            if evento["combos"]:
                print("Combo! A defesa foi fortalecida pela preparação antecipada.")
            print('Hikari: "As pessoas por trás deste sistema contam conosco!"')
            _estado_apos_ataque(campanha)
            return True
        else:
            carta = CARTAS_CAMPANHA[escolha - 1]
            _detalhe(carta)
            if _escolher("Ativar esta carta? [1] Sim [0] Não: ", ("0", "1")) == "0":
                continue
            try:
                intencao = jogar_carta(campanha, carta["id"])
            except ValueError as erro:
                print(f"Não foi possível jogar: {erro}")
                continue
            salvar_campanha(campanha)
            print(f"Hikari ativou {carta['nome']}!")
            if intencao:
                print(f"Próxima intenção: {intencao['nome']} ({intencao['alvo']}).")
                print(f"  O que faz: {intencao['o_que_faz']}")
                print(f"  Por que importa: {intencao['por_que_importa']}")


def _estado_apos_ataque(campanha):
    duelo = campanha["duelo"]
    print(
        f"Integridade: {duelo['integridade']} | Disponibilidade: {duelo['disponibilidade']} "
        f"| Dívida: {campanha['divida']} | Reputação: {campanha['reputacao']}"
    )


def jogar_campanha(campanha):
    print(f"\n{PROTAGONISTA['nome']}: {PROTAGONISTA['inicio']}")
    print(f'Hikari: "{PROTAGONISTA["lema"]}"')
    print(
        "Cada turno oferece 4 pontos. Prevenções duram o ato; defesas e respostas "
        "duram um turno. Telemetria revela a próxima ameaça. O progresso é salvo "
        "automaticamente após cada decisão."
    )
    while len(campanha["duelos"]) < len(ATOS):
        indice = len(campanha["duelos"])
        ato = ATOS[indice]
        if campanha["duelo"] is None:
            iniciar_proximo_ato(campanha)
            salvar_campanha(campanha)
            print(f"\n=== {ato['nome']} ===\n{ato['contexto']}\n{ato['fala']}")
            print(f"Perfil do inimigo: {ato['perfil']}")
            if indice:
                print(
                    f"As cicatrizes da jornada influenciam o atacante: "
                    f"dívida {campanha['divida']}, alertas {campanha['alertas_ignorados']}."
                )
            print(f"Agressividade adicional neste ato: +{campanha['duelo']['agressividade']}")
        else:
            print(f"\n=== Retomando {ato['nome']} ===")
        duelo = campanha["duelo"]
        while duelo["fase"] != "finalizado":
            if duelo["fase"] == "crise":
                if not _crise(campanha):
                    print("Campanha salva; a crise continuará aguardando sua decisão.")
                    return
            else:
                if duelo["indice"] == len(duelo["ameacas"]) // 2 and not duelo["jogadas"]:
                    print("\n" + ato["meio"])
                if not _acoes(campanha):
                    print("Campanha salva. Até a próxima!")
                    return
        resumo = concluir_duelo(campanha)
        salvar_campanha(campanha)
        print(f"\n{ato['desfecho']}")
        _mostrar_relatorio(resumo)

    final = avaliar_campanha(campanha)
    print(f"\n=== FINAL DA CAMPANHA: {final['titulo']} ===\n{final['texto']}")
    print("\n=== POST-MORTEM DA CAMPANHA ===")
    total = resumo_campanha(campanha)
    print(f"Turnos enfrentados: {total['turnos']} | Crises decididas: {len(total['decisoes'])}")
    print("Danos totais por origem, do maior para o menor:")
    for origem, dano in total["falhas"]:
        print(f"- {origem}: {dano}")
    for resumo in campanha["duelos"]:
        _mostrar_relatorio(resumo)
    _mostrar_codex(campanha)


def menu_campanha():
    print("\n=== CAMPANHA ===")
    print("[1] Nova campanha | [2] Continuar campanha salva | [0] Voltar")
    escolha = _escolher("Sua escolha: ", ("0", "1", "2"))
    if escolha == "0":
        return
    if escolha == "1":
        if CAMINHO_PADRAO.exists():
            print("Uma campanha salva já existe. Iniciar outra apagará esse progresso.")
            if _escolher("Confirmar? [1] Sim [0] Não: ", ("0", "1")) == "0":
                return
        campanha = criar_campanha()
        salvar_campanha(campanha)
    else:
        campanha = carregar_campanha()
    jogar_campanha(campanha)
