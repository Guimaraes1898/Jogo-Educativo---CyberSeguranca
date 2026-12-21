extends SceneTree
const MAOS = preload("res://tests/TestHands.gd")

var falhas := 0


func _initialize() -> void:
	call_deferred("_executar")


func _verificar(condicao: bool, mensagem: String) -> void:
	if not condicao:
		falhas += 1
		printerr("FALHOU: " + mensagem)


func _carta(mao: Control, id: String) -> Control:
	for carta in mao.get_children():
		if carta._carta["id"] == id:
			return carta
	push_error("Carta não encontrada: " + id)
	return null


func _executar() -> void:
	var estado = root.get_node("GameState")
	estado.nova_campanha()
	estado.iniciar_proximo_ato()
	MAOS.definir(estado, ["cofre", "filtro", "telemetria", "refatoracao"])
	var arena = load("res://scenes/BattleBoard2D.tscn").instantiate()
	root.add_child(arena)
	await process_frame
	await process_frame
	var mao: Control = arena.get_node("%Mao")
	var cofre := _carta(mao, "cofre")
	var filtro := _carta(mao, "filtro")
	var telemetria := _carta(mao, "telemetria")
	var mutirao := _carta(mao, "refatoracao")
	var painel: Control = arena.get_node("%Inspecao")
	var detalhes: RichTextLabel = arena.get_node("%DetalhesCarta")

	_verificar(cofre.get_node("Faixa/Conteudo/Poder").text == "ATQ 6 · DEF 6"
		and cofre.get_node("Custo").text == "EN 2", "poder e custo da prevenção visíveis")
	_verificar(filtro.get_node("Faixa/Conteudo/Poder").text == "ATQ 8 · DEF 8", "poder da defesa visível")
	_verificar(telemetria.get_node("Faixa/Conteudo/Poder").text == "ATQ 2 · REVELA AMEAÇA"
		and mutirao.get_node("Faixa/Conteudo/Poder").text == "ATQ 0 · DÍVIDA -1", "efeitos não numéricos visíveis")
	_verificar(cofre.get_node("Faixa/Conteudo/Disponibilidade").text == "PRONTA", "carta pronta visível")

	cofre.mouse_entered.emit()
	_verificar(painel.visible and detalhes.text.contains("até 6 de dano")
		and detalhes.text.contains("segredos") and detalhes.text.contains("PRONTA"),
		"cursor abre detalhes com redução, alvo e disponibilidade")
	filtro.mouse_entered.emit()
	cofre.mouse_exited.emit()
	_verificar(painel.visible and detalhes.text.contains("Filtro de entrada"),
		"sair de carta anterior não fecha a carta atual")
	filtro.mouse_exited.emit()
	_verificar(not painel.visible, "sair da carta fecha a inspeção")
	arena.get_node("%AbrirDetalhes").pressed.emit()
	_verificar(painel.visible and detalhes.text.contains("Filtro de entrada"),
		"detalhes reabre a última carta para leitura completa")
	arena.get_node("%FecharDetalhes").pressed.emit()
	cofre.focus_entered.emit()
	_verificar(painel.visible, "foco de teclado abre inspeção")
	cofre.focus_exited.emit()
	_verificar(not painel.visible, "sair do foco fecha inspeção")

	cofre.mouse_entered.emit()
	estado.jogar_carta("cofre")
	_verificar(cofre.get_node("Faixa/Conteudo/Disponibilidade").text == "PREPARADA"
		and detalhes.text.contains("PREPARADA"), "estado da carta e painel atualizam após jogar")
	estado.jogar_carta("telemetria")
	_verificar(telemetria.get_node("Faixa/Conteudo/Disponibilidade").text == "USADA"
		and filtro.get_node("Faixa/Conteudo/Disponibilidade").text == "SEM ENERGIA",
		"usada e energia insuficiente são identificadas")
	_verificar(not filtro.disabled, "carta sem energia continua inspecionável")
	await process_frame
	for carta in mao.get_children():
		if not carta.visible:
			continue
		var poder: Label = carta.get_node("Faixa/Conteudo/Poder")
		var disponibilidade: Label = carta.get_node("Faixa/Conteudo/Disponibilidade")
		_verificar(not poder.get_global_rect().intersects(disponibilidade.get_global_rect()),
			"poder e disponibilidade não se sobrepõem")
		_verificar(carta.get_global_rect().encloses(disponibilidade.get_global_rect()),
			"disponibilidade permanece dentro da carta")
		for nome in ["Faixa/Conteudo/Poder", "Faixa/Conteudo/Disponibilidade", "Custo"]:
			var campo: Label = carta.get_node(nome)
			var fonte := campo.get_theme_font("font")
			var tamanho := campo.get_theme_font_size("font_size")
			_verificar(fonte.get_string_size(campo.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x <= campo.size.x,
				"%s cabe na carta %s" % [nome, carta._carta["id"]])
	cofre.mouse_exited.emit()
	estado.resolver_ataque()
	arena.get_node("%AbrirDetalhes").pressed.emit()
	_verificar(detalhes.text.begins_with("Passe o mouse"),
		"detalhes não reabrem carta que saiu da mão")
	arena.queue_free()
	if falhas == 0:
		print("Inspeção automática, poderes e disponibilidade: testes aprovados.")
	quit(1 if falhas > 0 else 0)
