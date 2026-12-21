extends SceneTree
const MAOS = preload("res://tests/TestHands.gd")

var falhas := 0
var vereditos: Array = []
var relatorio: Dictionary = {}


func _initialize() -> void:
	call_deferred("_executar")


func _verificar(condicao: bool, mensagem: String) -> void:
	if not condicao:
		falhas += 1
		printerr("FALHOU: " + mensagem)


func _receber_veredito(verdict: Dictionary) -> void:
	vereditos.append(verdict.duplicate(true))


func _receber_relatorio(dados: Dictionary) -> void:
	relatorio = dados


func _executar() -> void:
	var estado = root.get_node("GameState")
	estado.turn_verdict_ready.connect(_receber_veredito)
	estado.post_mortem_disponivel.connect(_receber_relatorio)
	var tabuleiro = load("res://scenes/BattleBoard2D.tscn").instantiate()
	root.add_child(tabuleiro)
	var caminho := "user://teste_veredito_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var antigo := caminho + ".antigo"
	if FileAccess.file_exists(caminho) or FileAccess.file_exists(antigo):
		printerr("Arquivos de teste já existem; execução cancelada.")
		quit(1)
		return

	estado.nova_campanha()
	_verificar(estado.iniciar_proximo_ato() == OK, "iniciar ato")
	_verificar(MAOS.jogar(estado, "telemetria") == OK, "jogar telemetria")
	var verdict: Dictionary = vereditos[-1]
	_verificar(verdict["rating"] == "PRAGMATICA" and verdict["deltas"]["energia"] == -1, "telemetria e custo")
	_verificar(not verdict["summary"].contains("Segredo em registros"), "avaliação da carta não antecipa ameaça")
	_verificar(MAOS.jogar(estado, "refatoracao") == OK, "jogar mutirão")
	verdict = vereditos[-1]
	_verificar(verdict["rating"] == "CUSTOSA" and verdict["deltas"]["energia"] == -3 and verdict["deltas"]["divida"] == 0, "mutirão sem dívida")
	_verificar(estado.resolver_ataque() == OK, "resolver ataque desprotegido")
	verdict = vereditos[-1]
	_verificar(verdict["rating"] == "ARRISCADA" and verdict["deltas"] == {
		"integridade": -12, "energia": 0, "divida": 1}, "deltas do ataque sem recarga")
	_verificar(tabuleiro.get_node("%SeloVeredito").text.contains("ARRISCADA"), "selo acompanha sinal")

	estado.nova_campanha()
	estado.iniciar_proximo_ato()
	MAOS.jogar(estado, "cofre")
	MAOS.jogar(estado, "telemetria")
	estado.resolver_ataque()
	verdict = vereditos[-1]
	_verificar(verdict["rating"] == "CUSTOSA" and verdict["deltas"]["integridade"] == -3, "defesa parcial e alto gasto")
	_verificar(verdict["tip"].contains("Rotação preparada"), "dica de combo aplicável")

	estado.nova_campanha()
	estado.iniciar_proximo_ato()
	MAOS.jogar(estado, "rotacao")
	estado.resolver_ataque()
	_verificar(vereditos[-1]["rating"] == "PRAGMATICA", "defesa parcial com gasto moderado")

	estado.nova_campanha()
	estado.iniciar_proximo_ato()
	MAOS.jogar(estado, "cofre")
	_verificar(estado.salvar_campanha(caminho) == OK, "salvar carta pendente")
	_verificar(estado.carregar_campanha(caminho) == OK, "carregar carta pendente")
	_verificar(estado.obter_estado()["duelo"]["vereditos_pendentes"].size() == 1, "veredito pendente preservado")
	tabuleiro._restaurar_veredito(estado.obter_estado())
	_verificar(tabuleiro.get_node("%DetalheVeredito").text.contains("prevenção"), "restaurar selo pendente")
	MAOS.jogar(estado, "rotacao")
	estado.resolver_ataque()
	verdict = vereditos[-1]
	_verificar(verdict["rating"] == "OTIMA" and verdict["deltas"]["integridade"] == 0, "combo sem dano")
	_verificar(tabuleiro.get_node("%SeloVeredito").text.contains("ÓTIMA"), "selo de combo")
	_verificar(estado.obter_estado()["duelo"]["historico"][0]["vereditos"].size() == 3, "cartas e ataque no histórico")
	_verificar(estado.salvar_campanha(caminho) == OK, "salvar histórico")

	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	var documento: Dictionary = JSON.parse_string(arquivo.get_as_text())
	arquivo.close()
	documento["campanha"]["duelo"]["historico"][0].erase("vereditos")
	arquivo = FileAccess.open(antigo, FileAccess.WRITE)
	arquivo.store_string(JSON.stringify(documento))
	arquivo.close()
	_verificar(estado.carregar_campanha(antigo) == OK, "compatibilidade com salvamento anterior")
	_verificar(estado.carregar_campanha(caminho) == OK, "restaurar histórico novo")

	estado.resolver_ataque()
	estado.resolver_ataque()
	_verificar(estado.obter_estado()["duelo"]["fase"] == "crise", "crise pendente")
	_verificar(estado.salvar_campanha(caminho) == OK and estado.carregar_campanha(caminho) == OK, "salvar e retomar crise")
	estado.resolver_crise("revogar")
	tabuleiro.get_node("%CrisisModal").hide()
	verdict = vereditos[-1]
	_verificar(verdict["rating"] == "CUSTOSA" and verdict["etapa"] == "crise", "avaliação do trade-off")
	_verificar(verdict["deltas"] == {"integridade": 0, "energia": -1, "divida": 0}, "deltas reais da crise")
	_verificar(tabuleiro.get_node("%DetalheVeredito").text.contains(verdict["tip"]), "dica na interface")
	while estado.obter_estado()["duelo"]["fase"] != "finalizado":
		if estado.obter_estado()["duelo"]["fase"] == "crise":
			estado.resolver_crise("conter")
		else:
			estado.resolver_ataque()
	estado.concluir_ato()
	_verificar(relatorio["eventos"][2]["vereditos"][-1]["etapa"] == "crise", "crise no post-mortem")
	_verificar(tabuleiro.get_node("%PostMortem").get_node("%Resumo").text.contains("Dica: "), "dicas no post-mortem")
	_verificar(estado.salvar_campanha(caminho) == OK and estado.carregar_campanha(caminho) == OK, "salvar ato concluído")
	estado.reabrir_post_mortem(0)
	_verificar(relatorio["eventos"][0]["vereditos"].size() == 3, "post-mortem restaurado")

	estado.nova_campanha()
	estado.iniciar_proximo_ato()
	estado.resolver_ataque()
	estado.resolver_ataque()
	estado.resolver_ataque()
	estado.resolver_crise("rotacao_gradual")
	verdict = vereditos[-1]
	_verificar(verdict["rating"] == "ARRISCADA" and verdict["deltas"] == {
		"integridade": -8, "energia": 0, "divida": 1}, "trade-off com exposição e dívida")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(antigo))
	tabuleiro.queue_free()
	if falhas == 0:
		print("Avaliações de turno: testes aprovados.")
	quit(1 if falhas > 0 else 0)
