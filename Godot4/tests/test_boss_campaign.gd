extends SceneTree

const MAOS = preload("res://tests/TestHands.gd")
var falhas := 0
var final: Dictionary = {}


func _initialize() -> void:
	call_deferred("_executar")


func _verificar(condicao: bool, mensagem: String) -> void:
	if not condicao:
		falhas += 1
		printerr("FALHOU: " + mensagem)


func _receber_final(dados: Dictionary) -> void:
	final = dados.duplicate(true)


func _completar_ato(estado: Node) -> void:
	var passos := 0
	while estado.obter_estado()["duelo"]["fase"] != "finalizado" and passos < 20:
		estado._estado["duelo"]["integridade"] = 100
		estado._estado["divida"] = 0
		if estado.obter_estado()["duelo"]["fase"] == "crise":
			estado.resolver_crise(estado.obter_crise_pendente()["opcoes"][0]["id"])
		else:
			estado.resolver_ataque()
		passos += 1
	estado._estado["duelo"]["integridade"] = 100
	_verificar(estado.concluir_ato() == OK, "concluir etapa anterior")


func _executar() -> void:
	var estado = root.get_node("GameState")
	estado.campanha_encerrada.connect(_receber_final)
	var caminho := "user://teste_chefe_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var parcial := caminho + ".parcial"
	estado.nova_campanha()
	for i in range(4):
		_verificar(estado.iniciar_proximo_ato() == OK, "iniciar ato %d" % (i + 1))
		if i == 3:
			_verificar(estado.obter_estado()["duelo"]["ato_id"] == "rede_confianca",
				"quarta etapa é a Rede de Confiança")
		_completar_ato(estado)
	_verificar(final.is_empty() and estado.obter_estado()["duelos"].size() == 4,
		"campanha continua até o chefe")
	estado._estado["divida"] = 0
	estado._estado["alertas_ignorados"] = 0
	_verificar(estado.salvar_campanha(caminho) == OK, "guardar progresso antes do chefe")

	var mapa = load("res://scenes/WorldMap2D.tscn").instantiate()
	root.add_child(mapa)
	await process_frame
	await process_frame
	for i in range(mapa.castelos.size()):
		_verificar(mapa.get_viewport_rect().encloses(mapa.castelos[i].get_global_rect()),
			"destino %d cabe no mapa" % (i + 1))
		for j in range(i):
			_verificar(not mapa.castelos[i].get_global_rect().intersects(mapa.castelos[j].get_global_rect()),
				"destinos %d e %d não se sobrepõem" % [j + 1, i + 1])
	mapa._sessao_ativa = true
	mapa._selecionado = 4
	mapa._andando = false
	mapa._entrar()
	var abertura = mapa.get_node_or_null("EpisodeIntro")
	_verificar(abertura != null and abertura.falas == abertura.FALAS_CHEFE
		and abertura.falas[1]["nome"].contains("NEXO"), "história do chefe aparece antes do duelo")
	_verificar(mapa.get_node("%Castelo4").text.contains("Sombra")
		and mapa.get_node("%Mapa").posicoes().size() == 5, "mapa apresenta cinco fases")
	mapa.queue_free()

	_verificar(estado.iniciar_proximo_ato() == OK, "iniciar duelo final")
	var arena = load("res://scenes/BattleBoard2D.tscn").instantiate()
	root.add_child(arena)
	await process_frame
	await process_frame
	var duelo: Dictionary = estado.obter_estado()["duelo"]
	_verificar(duelo["vida_inimigo"] == 36 and arena.get_node("%VidaInvasor").text == "CHEFE 36 / 36"
		and arena.get_node("%RetratoInvasor").chefe, "chefe tem vida e retrato próprios")
	_verificar(estado.obter_dano_carta("filtro") == 6 and estado.obter_dano_carta("validacao") == 6
		and arena.get_node("%StatusChefe").text.contains("ATIVO"), "escudo reduz dano sem prevenção")
	var status: Label = arena.get_node("%StatusChefe")
	var fonte := status.get_theme_font("font")
	_verificar(arena.get_viewport_rect().encloses(status.get_global_rect())
		and fonte.get_string_size(status.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			status.get_theme_font_size("font_size")).x <= status.size.x,
		"indicador do escudo cabe na tela")
	MAOS.definir(estado, ["filtro", "validacao"])
	var carta_filtro: Control
	for carta in arena.get_node("%Mao").get_children():
		if carta._carta["id"] == "filtro":
			carta_filtro = carta
	_verificar(carta_filtro.visible and carta_filtro.get_node("Faixa/Conteudo/Poder").text == "ATQ 6 · DEF 8",
		"carta mostra o dano reduzido pelo escudo")
	_verificar(estado.jogar_carta("filtro") == OK and estado.jogar_carta("validacao") == OK,
		"defesa e prevenção no primeiro turno")
	_verificar(estado.obter_estado()["duelo"]["vida_inimigo"] == 24
		and arena.get_node("%StatusChefe").text.contains("ROMPIDO")
		and carta_filtro.get_node("Faixa/Conteudo/Poder").text == "ATQ 8 · DEF 8"
		and estado.obter_dano_carta("mfa_defesa") == 8, "prevenção rompe o escudo")
	estado.resolver_ataque()
	duelo = estado.obter_estado()["duelo"]
	_verificar(duelo["indice"] == 1 and duelo["vida_inimigo"] == 24, "vida do chefe persiste entre turnos")
	var mao: Array = duelo["mao"].duplicate()
	_verificar(estado.salvar_campanha(parcial) == OK and estado.carregar_campanha(parcial) == OK
		and estado.obter_estado()["duelo"]["vida_inimigo"] == 24
		and estado.obter_estado()["duelo"]["mao"] == mao, "retomar preserva vida e mão")
	MAOS.definir(estado, ["mfa_defesa", "isolamento"])
	estado.jogar_carta("mfa_defesa")
	estado.jogar_carta("isolamento")
	estado.resolver_ataque()
	_verificar(estado.obter_estado()["duelo"]["active_viruses"].size() == 1,
		"efeito anterior permanece ativo contra o chefe")
	MAOS.jogar(estado, "filtro")
	duelo = estado.obter_estado()["duelo"]
	var ultimo: Dictionary = duelo["historico"][-1]
	_verificar(duelo["fase"] == "finalizado" and duelo["indice"] == 3
		and duelo["vida_inimigo"] == 0 and bool(ultimo["neutralizada"]),
		"derrotar Nexo encerra o ato antes da última rodada")
	_verificar(ultimo["dano"] == 4 and ultimo["acoes_inimigas"].size() == 1
		and ultimo["acoes_inimigas"][0]["ameaca"] == "nexo_infeccao",
		"golpe final cancela ameaça atual, mas resolve vírus anterior")
	_verificar(estado.salvar_campanha(parcial) == OK and estado.carregar_campanha(parcial) == OK,
		"save aceita chefe derrotado antes do último turno")
	_verificar(estado.concluir_ato() == OK and final.get("duelos", 0) == 5
		and final["texto"].contains("Defesa sólida") and final["vitoria"],
		"vitória conclui campanha e libera condição de conquista")
	var integridade_vitoriosa: int = estado._estado["duelos"][-1]["integridade"]
	estado._estado["duelos"][-1]["integridade"] = 0
	_verificar(not estado._final_campanha()["vitoria"],
		"integridade zerada no confronto final impede a conquista")
	estado._estado["duelos"][-1]["integridade"] = integridade_vitoriosa
	var tela_pos_mortem = load("res://scenes/PostMortemScreen.tscn").instantiate()
	root.add_child(tela_pos_mortem)
	await process_frame
	var relatorio_final: Dictionary = estado._criar_post_mortem(estado._estado["duelos"][-1])
	tela_pos_mortem.apresentar_dados(relatorio_final)
	_verificar(relatorio_final["trofeu_conquistado"]
		and tela_pos_mortem.get_node("%PremioVitoria").visible
		and tela_pos_mortem.get_node("%MensagemPremio").text.contains("cibersegurança"),
		"relatório final de vitória exibe troféu e mensagem")
	tela_pos_mortem.apresentar_dados(estado._criar_post_mortem(estado._estado["duelos"][0]))
	_verificar(not tela_pos_mortem.get_node("%PremioVitoria").visible,
		"relatórios de atos anteriores não repetem o troféu")
	tela_pos_mortem.queue_free()
	arena.queue_free()

	_verificar(estado.carregar_campanha(caminho) == OK and estado.iniciar_proximo_ato() == OK,
		"retomar para testar crise após golpe final")
	estado._estado["duelo"]["vida_inimigo"] = 8
	estado._estado["duelo"]["pending_actions"].append({
		"tipo": "ranged_attack", "ameaca": "nexo_ruptura", "nome": "Ruptura coordenada",
		"alvo": "operacao", "destino": "empresa", "dano_bruto": 12,
		"restante": 1, "critica": true
	})
	MAOS.definir(estado, ["validacao", "mfa_defesa"])
	estado.jogar_carta("validacao")
	estado.jogar_carta("mfa_defesa")
	_verificar(estado.obter_estado()["duelo"]["fase"] == "crise"
		and estado.obter_estado()["duelo"]["vida_inimigo"] == 0,
		"efeito crítico anterior ainda gera crise após neutralizar Nexo")
	_verificar(estado.salvar_campanha(parcial) == OK and estado.carregar_campanha(parcial) == OK
		and estado.resolver_crise("conter") == OK
		and estado.obter_estado()["duelo"]["fase"] == "finalizado",
		"retomar e resolver crise encerra duelo com chefe derrotado")

	final = {}
	_verificar(estado.carregar_campanha(caminho) == OK and estado.iniciar_proximo_ato() == OK,
		"retomar progresso para testar derrota")
	var passos := 0
	while estado.obter_estado()["duelo"]["fase"] != "finalizado" and passos < 20:
		if estado.obter_estado()["duelo"]["fase"] == "crise":
			estado.resolver_crise(estado.obter_crise_pendente()["opcoes"][0]["id"])
		else:
			estado.resolver_ataque()
		passos += 1
	_verificar(estado.obter_estado()["duelo"]["vida_inimigo"] == 36
		and estado.concluir_ato() == OK and final["texto"].contains("Nexo resistiu"),
		"chefe não derrotado produz desfecho de derrota")
	_verificar(not final["vitoria"], "derrota não libera a conquista")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(parcial))
	if falhas == 0:
		print("Campanha expandida e chefe: testes aprovados.")
	quit(1 if falhas > 0 else 0)
