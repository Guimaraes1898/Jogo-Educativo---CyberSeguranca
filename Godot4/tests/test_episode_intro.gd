extends SceneTree
const MAOS = preload("res://tests/TestHands.gd")

var falhas := 0
var conclusoes := 0


func _initialize() -> void:
	call_deferred("_executar")


func _verificar(condicao: bool, mensagem: String) -> void:
	if not condicao:
		falhas += 1
		printerr("FALHOU: " + mensagem)


func _concluido() -> void:
	conclusoes += 1


func _executar() -> void:
	var estado = root.get_node("GameState")
	estado.nova_campanha()
	var mapa = load("res://scenes/WorldMap2D.tscn").instantiate()
	root.add_child(mapa)
	mapa._sessao_ativa = true
	mapa._entrar()
	await process_frame
	var abertura = mapa.get_node_or_null("EpisodeIntro")
	_verificar(abertura != null and abertura.visible and estado.obter_estado()["duelo"] == null,
		"abrir episódio antes de iniciar duelo")
	abertura.concluido.disconnect(mapa._iniciar_apos_abertura)
	abertura.concluido.connect(_concluido)
	for i in range(abertura.FALAS.size() - 1):
		abertura.get_node("%ProximaFala").pressed.emit()
		_verificar(abertura.visible and abertura.indice == i + 1, "avançar diálogos")
	_verificar(abertura.get_node("%ProximaFala").text == "Começar duelo", "última fala permite começar")
	abertura.get_node("%ProximaFala").pressed.emit()
	_verificar(not abertura.visible and conclusoes == 1, "concluir abertura uma vez")
	abertura._concluir()
	_verificar(conclusoes == 1, "abertura não conclui duas vezes")
	mapa.queue_free()

	estado.iniciar_proximo_ato()
	var arena = load("res://scenes/BattleBoard2D.tscn").instantiate()
	root.add_child(arena)
	await process_frame
	var orientacao: Label = arena.get_node("%Orientacao")
	_verificar(orientacao.text.contains("Prevenções") and orientacao.text.contains("oculta"),
		"tutorial explica prevenção sem revelar ameaça")
	MAOS.jogar(estado, "cofre")
	_verificar(orientacao.text.contains("duram o ato"), "orientação acompanha carta preparada")
	estado.resolver_ataque()
	var ataque: Dictionary = estado.obter_estado()["duelo"]["historico"][0]
	_verificar(orientacao.text.contains(str(ataque["dano_bruto"]))
		and orientacao.text.contains(str(ataque["reducao"]))
		and orientacao.text.contains(str(ataque["dano"])),
		"tutorial apresenta resultado real do primeiro ataque")
	var caminho := "user://test_episode_intro.json"
	_verificar(estado.salvar_campanha(caminho) == OK and estado.carregar_campanha(caminho) == OK,
		"retomada continua compatível com save")
	_verificar(orientacao.text.contains(str(ataque["dano"])), "retomada mantém orientação do resultado")
	arena.queue_free()

	var pulavel = load("res://scenes/EpisodeIntro.tscn").instantiate()
	root.add_child(pulavel)
	pulavel.concluido.connect(_concluido)
	pulavel.get_node("%PularAbertura").pressed.emit()
	_verificar(not pulavel.visible and conclusoes == 2, "abertura pode ser pulada")
	pulavel.queue_free()

	estado.nova_campanha()
	change_scene_to_packed(load("res://scenes/WorldMap2D.tscn"))
	await process_frame
	var mapa_real = current_scene
	mapa_real._sessao_ativa = true
	mapa_real._entrar()
	mapa_real.get_node("EpisodeIntro").get_node("%PularAbertura").pressed.emit()
	await process_frame
	await process_frame
	_verificar(current_scene.name == "BattleBoard2D" and estado.obter_estado()["duelo"] != null,
		"pular abertura inicia e abre o duelo")
	change_scene_to_packed(load("res://scenes/WorldMap2D.tscn"))
	await process_frame
	current_scene._continuar()
	await process_frame
	await process_frame
	_verificar(current_scene.name == "BattleBoard2D" and current_scene.get_node_or_null("EpisodeIntro") == null,
		"retomar save abre arena sem repetir abertura")
	if falhas == 0:
		print("Abertura e tutorial do primeiro episódio: testes aprovados.")
	quit(1 if falhas > 0 else 0)
