extends SceneTree

var falhas := 0


func _initialize() -> void:
	call_deferred("_executar")


func _verificar(condicao: bool, mensagem: String) -> void:
	if not condicao:
		falhas += 1
		printerr("FALHOU: " + mensagem)


func _tipos(estado: Node, mao: Array) -> Array:
	var tipos: Array = []
	for id in mao:
		tipos.append(estado._cartas[id]["tipo"])
	return tipos


func _executar() -> void:
	var estado = root.get_node("GameState")
	var caminho := "user://teste_mao_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var caminho_tutorial := caminho + ".cfg"
	var sorteios: Dictionary = {}
	for tentativa in range(50):
		estado.nova_campanha()
		estado.iniciar_proximo_ato()
		var mao: Array = estado.obter_estado()["duelo"]["mao"]
		var unicas := {}
		for id in mao:
			unicas[id] = true
		var tipos := _tipos(estado, mao)
		_verificar(mao.size() == 5 and unicas.size() == 5
			and "prevencao" in tipos and "defesa" in tipos, "sorteio com cinco cartas únicas e opções equilibradas")
		mao.sort()
		sorteios[JSON.stringify(mao)] = true
	_verificar(sorteios.size() > 1, "mãos variam entre sorteios")

	var duelo: Dictionary = estado.obter_estado()["duelo"]
	var fora := ""
	for carta in estado.obter_cartas():
		if carta["id"] not in duelo["mao"]:
			fora = carta["id"]
			break
	var erros: Array = []
	estado.erro_ocorrido.connect(func(mensagem: String): erros.append(mensagem))
	_verificar(estado.jogar_carta(fora) != OK and not erros.is_empty()
		and estado.obter_estado()["duelo"] == duelo, "jogada fora da mão é rejeitada sem alterar estado")
	var prevencao := ""
	for id in duelo["mao"]:
		if estado._cartas[id]["tipo"] == "prevencao":
			prevencao = id
			break
	_verificar(estado.jogar_carta(prevencao) == OK, "jogar prevenção sorteada")
	var mao_original: Array = estado.obter_estado()["duelo"]["mao"]
	_verificar(estado.salvar_campanha(caminho) == OK and estado.carregar_campanha(caminho) == OK
		and estado.obter_estado()["duelo"]["mao"] == mao_original, "save mantém a mão durante o turno")
	var invalido: Dictionary = estado.obter_estado()
	invalido["duelo"]["mao"][0] = invalido["duelo"]["mao"][1]
	_verificar(not estado._validar_estado(invalido), "save com cartas duplicadas é rejeitado")
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	var documento: Dictionary = JSON.parse_string(arquivo.get_as_text())
	arquivo.close()
	documento["campanha"]["duelo"].erase("mao")
	arquivo = FileAccess.open(caminho, FileAccess.WRITE)
	arquivo.store_string(JSON.stringify(documento))
	arquivo.close()
	_verificar(estado.carregar_campanha(caminho) == OK, "save antigo sem mão é aceito")
	duelo = estado.obter_estado()["duelo"]
	_verificar(duelo["mao"].size() == 5 and prevencao in duelo["mao"]
		and prevencao in duelo["preparadas"], "migração preserva a carta já jogada")
	estado.resolver_ataque()
	duelo = estado.obter_estado()["duelo"]
	_verificar(duelo["mao"].size() == 5 and prevencao not in duelo["mao"],
		"novo turno sorteia mão sem prevenção já preparada")
	for carta in estado.obter_cartas():
		if carta["tipo"] == "prevencao" and carta["id"] not in estado._estado["duelo"]["preparadas"]:
			estado._estado["duelo"]["preparadas"].append(carta["id"])
	var sem_prevencao: Array = estado._sortear_mao(estado._estado["duelo"])
	_verificar(sem_prevencao.size() == 5 and "prevencao" not in _tipos(estado, sem_prevencao)
		and "defesa" in _tipos(estado, sem_prevencao), "mão permanece jogável quando todas as prevenções estão preparadas")

	estado.nova_campanha()
	estado.iniciar_proximo_ato()
	var arena = load("res://scenes/BattleBoard2D.tscn").instantiate()
	root.add_child(arena)
	await process_frame
	await process_frame
	var visiveis: Array = arena.get_node("%Mao").get_children().filter(func(carta): return carta.visible)
	_verificar(visiveis.size() == 5 and arena.get_node("%VidaEmpresa").text == "EMPRESA 100 / 100",
		"arena mostra cinco cartas e vitalidade inicial explícita")
	estado.resolver_ataque()
	_verificar(arena.get_node("%VidaEmpresa").text == "EMPRESA 88 / 100"
		and arena.get_node("%BarraIntegridade").value == 88, "vitalidade acompanha dano")
	arena.get_node("%AbrirTutorial").pressed.emit()
	_verificar(arena.get_node("%Tutorial").visible, "botão reabre tutorial")
	arena.queue_free()

	var tutorial = load("res://scenes/Tutorial.tscn").instantiate()
	tutorial._arquivo = caminho_tutorial
	root.add_child(tutorial)
	tutorial.apresentar_automaticamente()
	_verificar(tutorial.visible and tutorial.indice == 0, "tutorial aparece no primeiro acesso")
	tutorial.get_node("%ProximoTutorial").pressed.emit()
	_verificar(tutorial.indice == 1, "avança tutorial")
	tutorial.get_node("%AnteriorTutorial").pressed.emit()
	_verificar(tutorial.indice == 0, "retorna etapa do tutorial")
	tutorial.get_node("%PularTutorial").pressed.emit()
	_verificar(not tutorial.visible and FileAccess.file_exists(caminho_tutorial), "pular registra preferência")
	tutorial.apresentar_automaticamente()
	_verificar(not tutorial.visible, "tutorial não se repete em outro acesso")
	tutorial.apresentar()
	_verificar(tutorial.visible and tutorial.indice == 0, "tutorial pode ser revisto")
	for passo in range(tutorial.PASSOS.size()):
		await process_frame
		var corpo: Label = tutorial.get_node("%TextoTutorial")
		var altura_linha := corpo.get_theme_font("font").get_height(corpo.get_theme_font_size("font_size"))
		_verificar(corpo.get_line_count() * altura_linha <= corpo.size.y
			and tutorial.get_viewport_rect().encloses(corpo.get_global_rect()),
			"texto do tutorial cabe na etapa %d" % (passo + 1))
		tutorial.get_node("%ProximoTutorial").pressed.emit()
	_verificar(not tutorial.visible, "concluir todas as etapas fecha tutorial")
	tutorial.queue_free()

	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho_tutorial))
	if falhas == 0:
		print("Mãos aleatórias, vitalidade e tutorial: testes aprovados.")
	quit(1 if falhas > 0 else 0)
