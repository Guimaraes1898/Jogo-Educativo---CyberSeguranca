extends SceneTree
const MAOS = preload("res://tests/TestHands.gd")

var falhas := 0
var jogadas := 0


func _initialize() -> void:
	call_deferred("_executar")


func _verificar(condicao: bool, mensagem: String) -> void:
	if not condicao:
		falhas += 1
		printerr("FALHOU: " + mensagem)


func _carta_jogada(_id: String) -> void:
	jogadas += 1


func _executar() -> void:
	var estado = root.get_node("GameState")
	estado.nova_campanha()
	estado.iniciar_proximo_ato()
	MAOS.definir(estado, ["cofre", "rotacao"])
	var mapa = load("res://scenes/WorldMap2D.tscn").instantiate()
	root.add_child(mapa)
	var arena = load("res://scenes/BattleBoard2D.tscn").instantiate()
	root.add_child(arena)
	await process_frame
	await process_frame
	await process_frame
	_verificar(not mapa.get_node("%Castelo0").disabled and mapa.get_node("%Castelo1").disabled,
		"somente o primeiro castelo está liberado")
	mapa._selecionar(1)
	_verificar(mapa._selecionado == 0, "castelo bloqueado não é selecionado")

	for carta in arena.get_node("%Mao").get_children():
		if not carta.visible:
			continue
		var elementos: Array[Control] = [
			carta.get_node("Titulo"),
			carta.get_node("Custo"),
			carta.get_node("Arte")
		]
		var limites: Rect2 = carta.get_global_rect()
		for elemento in elementos:
			_verificar(limites.encloses(elemento.get_global_rect()), "conteúdo não cortado na carta")
		_verificar(elementos[0].get_global_rect().end.y <= elementos[2].get_global_rect().position.y,
			"título e arte não se sobrepõem")

	var primeira = arena.get_node("%Mao").get_child(0)
	primeira._inspecionar()
	_verificar(arena.get_node("%DetalhesCarta").text.contains("Por que importa")
		and arena.get_node("%DetalhesCarta").text.contains("Segredo protegido"), "painel de inspeção")
	estado.jogar_carta("cofre")
	_verificar(arena.get_node("%SlotsShiftLeft").get_child(0).text == "Cofre de segredos", "prevenção no slot")
	primeira.carta_escolhida.connect(_carta_jogada)
	primeira._ao_clicar()
	_verificar(jogadas == 0 and not primeira.disabled, "carta indisponível permanece inspecionável")

	estado.resolver_ataque()
	estado.resolver_ataque()
	estado.resolver_ataque()
	_verificar(estado.obter_estado()["duelo"]["fase"] == "crise", "crise pendente")
	var arena_reaberta = load("res://scenes/BattleBoard2D.tscn").instantiate()
	root.add_child(arena_reaberta)
	_verificar(arena_reaberta.get_node("%CrisisModal").visible, "crise reaberta na arena")

	arena_reaberta.queue_free()
	arena.queue_free()
	mapa.queue_free()
	if falhas == 0:
		print("Mapa e cartas: testes aprovados.")
	quit(1 if falhas > 0 else 0)
