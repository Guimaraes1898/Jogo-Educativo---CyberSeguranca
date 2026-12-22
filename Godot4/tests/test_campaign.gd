extends SceneTree
const MAOS = preload("res://tests/TestHands.gd")

var falhas := 0
var combos: Array = []
var final: Dictionary = {}
var relatorio: Dictionary = {}
var turnos_iniciados := 0
var turnos_encerrados := 0


func _initialize() -> void:
	call_deferred("_executar")


func _verificar(condicao: bool, mensagem: String) -> void:
	if not condicao:
		falhas += 1
		printerr("FALHOU: " + mensagem)


func _registrar_combo(combo: Dictionary) -> void:
	combos.append(combo["id"])


func _registrar_final(dados: Dictionary) -> void:
	final = dados


func _registrar_relatorio(dados: Dictionary) -> void:
	relatorio = dados


func _inicio_turno(_turno: int, _energia: int) -> void:
	turnos_iniciados += 1


func _fim_turno(_evento: Dictionary) -> void:
	turnos_encerrados += 1


func _rodada(estado: Node, cartas: Array) -> void:
	MAOS.definir(estado, cartas)
	for carta in cartas:
		_verificar(estado.jogar_carta(carta) == OK, "jogar " + carta)
	_verificar(estado.resolver_ataque() == OK, "resolver ataque")


func _executar() -> void:
	var estado = root.get_node("GameState")
	estado.combo_ativado.connect(_registrar_combo)
	estado.campanha_encerrada.connect(_registrar_final)
	estado.post_mortem_disponivel.connect(_registrar_relatorio)
	estado.turno_iniciado.connect(_inicio_turno)
	estado.turno_encerrado.connect(_fim_turno)
	var tabuleiro = load("res://scenes/BattleBoard2D.tscn").instantiate()
	root.add_child(tabuleiro)
	var caminho := "user://teste_campanha_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	if FileAccess.file_exists(caminho):
		printerr("Arquivo de teste já existe; execução cancelada.")
		quit(1)
		return

	estado.nova_campanha()
	estado.iniciar_proximo_ato()
	_rodada(estado, ["cofre", "rotacao"])
	_rodada(estado, ["validacao", "filtro"])
	_rodada(estado, ["resposta_rapida"])
	_verificar(estado.obter_estado()["duelo"]["fase"] == "crise", "crise da chave")
	_verificar(estado.salvar_campanha(caminho) == OK and estado.carregar_campanha(caminho) == OK, "retomar crise")
	var modal_crise = tabuleiro.get_node("%CrisisModal")
	var opcoes_crise = modal_crise.get_node("Centro/Painel/Margem/Conteudo/Opcoes")
	_verificar(modal_crise.visible and opcoes_crise.get_child(0).text.contains("Na prática:"),
		"decisão de crise exibe trade-off educativo")
	_verificar(estado.resolver_crise("revogar") == OK, "revogar chave")
	_verificar(estado.obter_estado()["duelo"]["pontos"] == 3, "energia da crise afeta próxima rodada")
	modal_crise.hide()
	_rodada(estado, ["filtro"])
	_rodada(estado, ["mfa_defesa"])
	_verificar(estado.concluir_ato() == OK, "concluir ato 1")
	_verificar(relatorio["tem_proximo_ato"] and relatorio["decisoes"].size() == 1, "post-mortem do ato 1")
	_verificar(relatorio.has("aprendizado") and not relatorio["aprendizado"]["acao_pratica"].is_empty(),
		"post-mortem inclui ação prática")
	_verificar(not relatorio["decisoes"][0].get("aprendizado", "").is_empty(),
		"debrief explica o trade-off da crise")
	var aplicacao_em_veredito := false
	for evento in relatorio["eventos"]:
		for veredito in evento.get("vereditos", []):
			if veredito["etapa"] == "carta" and not veredito.get("aplicacao_real", "").is_empty():
				aplicacao_em_veredito = true
	_verificar(aplicacao_em_veredito, "veredito de carta conecta efeito e prática real")
	_verificar(tabuleiro.get_node("%PostMortem").visible, "tela de post-mortem")
	var post_mortem = tabuleiro.get_node("%PostMortem")
	var opcoes_reflexao: Array = relatorio["aprendizado"]["opcoes"]
	var indice_correto := 0 if opcoes_reflexao[0]["correta"] else 1
	var indice_incorreto := 1 - indice_correto
	var botoes_reflexao: Array = [
		post_mortem.get_node("%OpcaoReflexaoA"),
		post_mortem.get_node("%OpcaoReflexaoB")
	]
	botoes_reflexao[indice_incorreto].emit_signal("pressed")
	_verificar(post_mortem.get_node("%FeedbackReflexao").text.begins_with("REVEJA A SITUAÇÃO"),
		"resposta incorreta recebe explicação sem penalidade")
	botoes_reflexao[indice_correto].emit_signal("pressed")
	_verificar(post_mortem.get_node("%FeedbackReflexao").text.begins_with("BOA ANÁLISE"),
		"resposta recomendada recebe feedback educativo")
	var codex = tabuleiro.get_node("%CodexDrawer")
	codex.apresentar(estado.obter_codex())
	var pergunta_codex: Label = codex.get_node("%PerguntaRevisao")
	var pergunta_inicial := pergunta_codex.text
	codex.get_node("%RevelarResposta").emit_signal("pressed")
	_verificar(codex.get_node("%RespostaRevisao").visible,
		"Codex permite revelar aplicação de conceito")
	codex.get_node("%ProximoConceito").emit_signal("pressed")
	_verificar(pergunta_codex.text != pergunta_inicial,
		"Codex permite revisar o próximo conceito")
	_verificar(estado.salvar_campanha(caminho) == OK and estado.carregar_campanha(caminho) == OK, "retomar entre atos")
	_verificar(estado.iniciar_proximo_ato() == OK, "iniciar ato 2")
	_verificar(estado.obter_estado()["duelo"]["ato_id"] == "ecommerce_pico", "transição ao ato 2")
	_rodada(estado, ["mfa_projeto", "mfa_defesa"])
	_rodada(estado, ["limite_projeto", "limite_defesa"])
	_rodada(estado, ["validacao", "filtro"])
	_rodada(estado, ["mfa_defesa"])
	_rodada(estado, ["limite_defesa"])
	_verificar(estado.concluir_ato() == OK, "concluir ato 2")
	_verificar(estado.iniciar_proximo_ato() == OK, "iniciar ato 3")
	_rodada(estado, ["mfa_projeto", "mfa_defesa"])
	_rodada(estado, ["backup", "isolamento"])
	_rodada(estado, ["cofre", "rotacao"])
	if estado.obter_estado()["duelo"]["fase"] == "crise":
		_verificar(estado.resolver_crise("revogar") == OK, "conter chave na ameaça em cadeia")
		tabuleiro.get_node("%CrisisModal").hide()
	_rodada(estado, ["isolamento"])
	_rodada(estado, ["isolamento"])
	_verificar(estado.concluir_ato() == OK, "concluir ato 3")
	_verificar(final.is_empty(), "campanha continua após o terceiro ato")
	_verificar(relatorio["tem_proximo_ato"] and relatorio["final_campanha"].is_empty(), "relatório permite novas fases")
	_verificar("cofre_rotacao" in combos and "identidade_mfa" in combos and "continuidade_isolamento" in combos, "combos nos atos")
	_verificar(turnos_iniciados == 15 and turnos_encerrados == 15, "sinais de turno")
	_verificar(estado.obter_codex().size() >= 5, "Codex desbloqueável")
	_verificar(estado.salvar_campanha(caminho) == OK and estado.carregar_campanha(caminho) == OK, "salvar progresso após terceiro ato")
	_verificar(estado.reabrir_post_mortem(2) == OK and relatorio["tem_proximo_ato"], "reabrir relatório intermediário")

	estado.nova_campanha()
	estado.iniciar_proximo_ato()
	for i in range(3):
		_rodada(estado, [])
	_verificar(estado.resolver_crise("rotacao_gradual") == OK, "escolha de risco")
	while estado.obter_estado()["duelo"]["fase"] != "finalizado":
		if estado.obter_estado()["duelo"]["fase"] == "crise":
			estado.resolver_crise("conter")
		else:
			estado.resolver_ataque()
	var cicatrizes: Dictionary = estado.obter_estado()
	estado.concluir_ato()
	estado.iniciar_proximo_ato()
	_verificar(estado.obter_estado()["duelo"]["agressividade"] == mini(10, int(cicatrizes["divida"]) * 2 + int(cicatrizes["alertas_ignorados"])), "cicatrizes alteram IA do ato 2")
	_verificar(estado.salvar_campanha(caminho) == OK and estado.carregar_campanha(caminho) == OK, "persistir cicatrizes")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	tabuleiro.queue_free()
	if falhas == 0:
		print("Primeiros três atos e continuidade: testes aprovados.")
	quit(1 if falhas > 0 else 0)
