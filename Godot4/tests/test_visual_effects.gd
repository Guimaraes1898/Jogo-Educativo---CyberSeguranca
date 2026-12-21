extends SceneTree
const MAOS = preload("res://tests/TestHands.gd")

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
	MAOS.definir(estado, ["telemetria", "resposta_rapida"])
	var arena = load("res://scenes/BattleBoard2D.tscn").instantiate()
	root.add_child(arena)
	await process_frame
	var castelo = arena.get_node("%Castelo")
	arena._jogar_carta("telemetria")
	_verificar(castelo.efeito_tipo == "investigacao", "telemetria anima investigação")
	arena._jogar_carta("resposta_rapida")
	_verificar(castelo.efeito_tipo == "resposta" and castelo.efeito_alvo == "invasor",
		"resposta anima corte direcionado")
	arena._mostrar_acao_inimiga({"range_type": "virus_dot", "destino": "hikari", "aplicado": true})
	_verificar(castelo.efeito_tipo == "virus_dot" and castelo.virus_active,
		"vírus mostra animação e indicador persistente")
	arena._mostrar_acao_inimiga({"range_type": "trap_armed", "destino": "empresa", "armada": true})
	_verificar(castelo.efeito_tipo == "trap_armed" and castelo.trap_armed,
		"armadilha mostra animação e indicador persistente")
	arena._mostrar_acao_inimiga({"range_type": "advance", "interceptada": true})
	_verificar(castelo.efeito_tipo == "inimigo_interceptado", "interceptação tem efeito próprio")
	await create_timer(0.65).timeout
	_verificar(castelo.efeito_tipo.is_empty() and castelo.virus_active and castelo.trap_armed,
		"animação termina sem apagar indicadores persistentes")
	arena.queue_free()
	if falhas == 0:
		print("Efeitos de cartas e ataques: testes aprovados.")
	quit(1 if falhas > 0 else 0)
