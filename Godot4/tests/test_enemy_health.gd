extends SceneTree
const MAOS = preload("res://tests/TestHands.gd")

var falhas := 0
var lancamentos: Array = []
var ataques: Array = []
var turnos := 0
var vereditos: Array = []


func _initialize() -> void:
	call_deferred("_executar")


func _verificar(condicao: bool, mensagem: String) -> void:
	if not condicao:
		falhas += 1
		printerr("FALHOU: " + mensagem)


func _lancamento(id: String, dano: int, vida: int) -> void:
	lancamentos.append([id, dano, vida])


func _ataque(evento: Dictionary) -> void:
	ataques.append(evento.duplicate(true))


func _turno(_numero: int, _energia: int) -> void:
	turnos += 1


func _veredito(dados: Dictionary) -> void:
	vereditos.append(dados.duplicate(true))


func _executar() -> void:
	var estado = root.get_node("GameState")
	estado.carta_lancada.connect(_lancamento)
	estado.ataque_resolvido.connect(_ataque)
	estado.turno_iniciado.connect(_turno)
	estado.turn_verdict_ready.connect(_veredito)
	var caminho := "user://teste_vida_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var arena = load("res://scenes/BattleBoard2D.tscn").instantiate()
	root.add_child(arena)
	estado.nova_campanha()
	estado.iniciar_proximo_ato()
	await process_frame
	await process_frame

	_verificar(arena.get_node("%Energia").text.contains("4")
		and arena.get_node("%VidaInvasor").text.contains("15"), "energia e vida no HUD")
	_verificar(estado.obter_dano_carta("refatoracao") == 0
		and estado.obter_dano_carta("telemetria") == 2, "utilidade inicial das cartas")
	_verificar(MAOS.jogar(estado, "telemetria") == OK and lancamentos[-1] == ["telemetria", 2, 13],
		"investigação útil causa dano")
	_verificar(estado.obter_dano_carta("auditoria") == 0, "investigação redundante não causa dano")
	_verificar(MAOS.jogar(estado, "auditoria") == OK and lancamentos[-1] == ["auditoria", 0, 13],
		"investigação inútil não causa dano")
	_verificar(estado.salvar_campanha(caminho) == OK and estado.carregar_campanha(caminho) == OK
		and estado.obter_estado()["duelo"]["vida_inimigo"] == 13, "salvar e carregar vida parcial")
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	var dados: Dictionary = JSON.parse_string(arquivo.get_as_text())
	arquivo.close()
	dados["campanha"]["duelo"].erase("vida_inimigo")
	arquivo = FileAccess.open(caminho, FileAccess.WRITE)
	arquivo.store_string(JSON.stringify(dados))
	arquivo.close()
	_verificar(estado.carregar_campanha(caminho) == OK
		and estado.obter_estado()["duelo"]["vida_inimigo"] == 15, "save antigo recebe vida inicial")

	estado.nova_campanha()
	estado.iniciar_proximo_ato()
	await process_frame
	var invasor = arena.get_node("%RetratoInvasor")
	var anterior: int = invasor.indice_invasor
	var turnos_antes := turnos
	var ataques_antes := ataques.size()
	var vereditos_antes := vereditos.size()
	_verificar(MAOS.jogar(estado, "filtro") == OK and lancamentos[-1] == ["filtro", 8, 7],
		"defesa causa dano mesmo sem revelar ou corresponder à ameaça")
	_verificar(not estado.obter_estado()["duelo"]["revelada"], "dano não revela a intenção")
	_verificar(arena.get_node("%CartaLancada").visible
		and arena.get_node("%VidaInvasor").text.contains("7"), "arremesso e vida parcial visíveis")
	_verificar(MAOS.jogar(estado, "mfa_defesa") == OK and lancamentos[-1] == ["mfa_defesa", 7, 0],
		"dano letal não excede a vida restante")
	var duelo: Dictionary = estado.obter_estado()["duelo"]
	_verificar(duelo["indice"] == 1 and duelo["vida_inimigo"] == 15
		and duelo["historico"].size() == 1 and duelo["integridade"] == 100,
		"neutralização avança e cancela somente ataque atual")
	_verificar(ataques.size() == ataques_antes + 1 and bool(ataques[-1]["neutralizada"])
		and ataques[-1]["acoes_inimigas"].is_empty() and turnos == turnos_antes + 1
		and vereditos.size() == vereditos_antes + 3, "sinais e vereditos emitidos uma vez")
	_verificar(arena.get_node("%VidaInvasor").text.contains("0 / 15")
		and invasor.indice_invasor == anterior, "invasor derrotado permanece durante animação")
	await create_timer(0.65).timeout
	_verificar(arena.get_node("%VidaInvasor").text.contains("15 / 15")
		and invasor.indice_invasor != anterior, "próximo invasor e vida aparecem após animação")

	estado.nova_campanha()
	estado.iniciar_proximo_ato()
	estado.resolver_ataque()
	_verificar(estado.obter_dano_carta("refatoracao") == 2, "engenharia útil causa dano")
	_verificar(MAOS.jogar(estado, "refatoracao") == OK and lancamentos[-1] == ["refatoracao", 2, 13],
		"engenharia reduz dívida e causa dano")
	estado.nova_campanha()
	estado.iniciar_proximo_ato()
	MAOS.jogar(estado, "cofre")
	MAOS.jogar(estado, "rotacao")
	estado.resolver_ataque()
	MAOS.jogar(estado, "validacao")
	MAOS.jogar(estado, "filtro")
	estado.resolver_ataque()
	MAOS.jogar(estado, "rotacao")
	MAOS.jogar(estado, "mfa_defesa")
	duelo = estado.obter_estado()["duelo"]
	_verificar(duelo["fase"] == "acao" and duelo["indice"] == 3
		and duelo["active_viruses"].is_empty() and bool(duelo["historico"][-1]["neutralizada"]),
		"neutralizar ameaça crítica impede novo vírus e crise dessa ameaça")

	estado.nova_campanha()
	estado.iniciar_proximo_ato()
	estado.resolver_ataque()
	estado.resolver_ataque()
	estado.resolver_ataque()
	_verificar(estado.resolver_crise("revogar") == OK, "crise da infecção")
	estado.resolver_ataque()
	duelo = estado.obter_estado()["duelo"]
	_verificar(duelo["active_viruses"].size() == 1 and duelo["pending_actions"].size() == 1,
		"vírus e projétil anteriores permanecem ativos")
	MAOS.jogar(estado, "filtro")
	MAOS.jogar(estado, "mfa_defesa")
	duelo = estado.obter_estado()["duelo"]
	var ultimo: Dictionary = duelo["historico"][-1]
	_verificar(bool(ultimo["neutralizada"]) and ultimo["acoes_inimigas"].size() == 2
		and int(ultimo["dano"]) == 10 and duelo["fase"] == "crise",
		"efeitos anteriores causam dano e podem gerar crise apesar da neutralização")
	_verificar(estado.resolver_crise("conter") == OK
		and estado.obter_estado()["duelo"]["fase"] == "finalizado", "último invasor encerra o ato")
	_verificar(estado.concluir_ato() == OK, "ato neutralizado permite post-mortem")

	estado.nova_campanha()
	estado.iniciar_proximo_ato()
	estado._estado["duelo"]["integridade"] = 7
	estado._estado["duelo"]["armed_traps"].append({
		"ameaca": "entrada_maliciosa", "nome": "Entrada maliciosa", "alvo": "entrada",
		"destino": "empresa", "dano_bruto": 14,
		"trap_condition": "end_turn_without_shift_left", "armada": true
	})
	MAOS.jogar(estado, "rotacao")
	MAOS.jogar(estado, "mfa_defesa")
	duelo = estado.obter_estado()["duelo"]
	ultimo = duelo["historico"][-1]
	_verificar(duelo["fase"] == "finalizado" and duelo["integridade"] == 0
		and ultimo["dano"] == 7 and ultimo["acoes_inimigas"][0].get("detonada", false),
		"armadilha anterior ainda detona e pode esgotar a integridade")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	arena.queue_free()
	if falhas == 0:
		print("Vida dos invasores, neutralização e efeitos anteriores: testes aprovados.")
	quit(1 if falhas > 0 else 0)
