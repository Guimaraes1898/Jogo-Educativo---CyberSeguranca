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
	_verificar(estado.resolver_crise("revogar") == OK, "revogar chave")
	_verificar(estado.obter_estado()["duelo"]["pontos"] == 3, "energia da crise afeta próxima rodada")
	tabuleiro.get_node("%CrisisModal").hide()
	_rodada(estado, ["filtro"])
	_rodada(estado, ["mfa_defesa"])
	_verificar(estado.concluir_ato() == OK, "concluir ato 1")
	_verificar(relatorio["tem_proximo_ato"] and relatorio["decisoes"].size() == 1, "post-mortem do ato 1")
	_verificar(tabuleiro.get_node("%PostMortem").visible, "tela de post-mortem")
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
	_verificar(final.get("duelos", 0) == 3 and final["texto"].contains("Defesa sólida"), "final da campanha")
	_verificar(not relatorio["tem_proximo_ato"] and not relatorio["final_campanha"].is_empty(), "relatório final")
	_verificar("cofre_rotacao" in combos and "identidade_mfa" in combos and "continuidade_isolamento" in combos, "combos nos atos")
	_verificar(turnos_iniciados == 15 and turnos_encerrados == 15, "sinais de turno")
	_verificar(estado.obter_codex().size() >= 5, "Codex desbloqueável")
	_verificar(estado.salvar_campanha(caminho) == OK and estado.carregar_campanha(caminho) == OK, "salvar campanha concluída")
	_verificar(estado.reabrir_post_mortem(2) == OK and not relatorio["final_campanha"].is_empty(), "reabrir final")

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
		print("Campanha de três atos: testes aprovados.")
	quit(1 if falhas > 0 else 0)
