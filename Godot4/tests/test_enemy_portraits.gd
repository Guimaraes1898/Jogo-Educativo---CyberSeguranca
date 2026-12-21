extends SceneTree

var falhas := 0


func _initialize() -> void:
	call_deferred("_executar")


func _verificar(condicao: bool, mensagem: String) -> void:
	if not condicao:
		falhas += 1
		printerr("FALHOU: " + mensagem)


func _executar() -> void:
	var estado = root.get_node("GameState")
	estado.nova_campanha()
	estado.iniciar_proximo_ato()
	var arena = load("res://scenes/BattleBoard2D.tscn").instantiate()
	root.add_child(arena)
	await process_frame
	await process_frame
	var invasor = arena.get_node("%RetratoInvasor")
	var vistos: Array[int] = []
	for turno in range(5):
		var anterior: int = invasor.indice_invasor
		vistos.append(anterior)
		_verificar(invasor.visible, "invasor visível no turno %d" % (turno + 1))
		_verificar(estado.resolver_ataque() == OK, "ataque resolvido")
		await process_frame
		_verificar(invasor.indice_invasor == anterior and invasor.visible,
			"o mesmo invasor permanece durante a animação")
		await create_timer(0.55).timeout
		if estado.obter_estado()["duelo"]["fase"] == "crise":
			var crise: Dictionary = estado.obter_crise_pendente()
			estado.resolver_crise(crise["opcoes"][0]["id"])
			await process_frame
		if turno < 4:
			_verificar(invasor.indice_invasor != anterior, "invasor muda no próximo turno")
		if turno == 0:
			var salvo := "user://test_enemy_portraits.json"
			var indice_salvo: int = invasor.indice_invasor
			_verificar(estado.salvar_campanha(salvo) == OK, "salvar turno em andamento")
			_verificar(estado.carregar_campanha(salvo) == OK, "recarregar turno em andamento")
			await process_frame
			_verificar(invasor.indice_invasor == indice_salvo,
				"recarregar mantém a aparência do turno")
	var unicos := {}
	for indice in vistos:
		unicos[indice] = true
	_verificar(unicos.size() == 5, "cinco aparências distintas no primeiro ato")
	_verificar(not invasor.visible, "invasor sai após o último ataque")
	_verificar(estado.concluir_ato() == OK, "concluir primeiro ato")
	_verificar(estado.iniciar_proximo_ato() == OK, "iniciar segundo ato")
	await process_frame
	await process_frame
	_verificar(invasor.visible and invasor.indice_invasor != vistos[0],
		"novo ato começa com outra aparência")
	arena.queue_free()
	if falhas == 0:
		print("Alternância de invasores, animação e save: testes aprovados.")
	quit(1 if falhas > 0 else 0)
