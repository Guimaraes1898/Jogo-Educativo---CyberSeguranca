extends SceneTree
const MAOS = preload("res://tests/TestHands.gd")

var falhas := 0
var acoes: Array = []
var ataques: Array = []
var vereditos: Array = []


func _initialize() -> void:
	call_deferred("_executar")


func _verificar(condicao: bool, mensagem: String) -> void:
	if not condicao:
		falhas += 1
		printerr("FALHOU: " + mensagem)


func _receber_acao(acao: Dictionary) -> void:
	acoes.append(acao.duplicate(true))


func _receber_veredito(verdict: Dictionary) -> void:
	vereditos.append(verdict.duplicate(true))


func _receber_ataque(evento: Dictionary) -> void:
	ataques.append(evento.duplicate(true))


func _acao_no_ultimo_turno(tipo: String) -> Dictionary:
	for i in range(acoes.size() - 1, -1, -1):
		if acoes[i].get("range_type", "") == tipo:
			return acoes[i]
	return {}


func _executar() -> void:
	var estado = root.get_node("GameState")
	estado.inimigo_acao_visualizada.connect(_receber_acao)
	estado.turn_verdict_ready.connect(_receber_veredito)
	estado.ataque_resolvido.connect(_receber_ataque)
	var tabuleiro = load("res://scenes/BattleBoard2D.tscn").instantiate()
	root.add_child(tabuleiro)

	estado.nova_campanha()
	_verificar(estado.iniciar_proximo_ato() == OK, "iniciar ato")

	_verificar(estado.resolver_ataque() == OK, "resolver ataque remoto imediato")
	var projetil := _acao_no_ultimo_turno("ranged_attack")
	_verificar(not projetil.is_empty() and int(projetil["dano"]) == 12,
		"projétil remoto causa dano sem contato")
	_verificar(projetil.get("destino", "") == "empresa", "destino visual do projétil")

	_verificar(estado.resolver_ataque() == OK, "resolver armadilha")
	var armadilha := _acao_no_ultimo_turno("trap_armed")
	_verificar(bool(armadilha.get("detonada", false)) and int(armadilha["dano"]) == 14,
		"armadilha detona quando termina o turno sem prevenção")
	_verificar(not tabuleiro.get_node("%Castelo").trap_armed, "palco remove armadilha detonada")

	_verificar(estado.resolver_ataque() == OK, "aplicar vírus")
	_verificar(estado.obter_estado()["duelo"]["active_viruses"].size() == 1,
		"vírus permanece ativo após a ameaça")
	_verificar(vereditos[-1]["rating"] == "ARRISCADA", "efeito persistente afeta o veredito")
	_verificar(estado.resolver_crise("revogar") == OK, "resolver crise da chave")

	_verificar(MAOS.jogar(estado, "validacao") == OK, "preparar defesa Shift-Left")
	_verificar(estado.resolver_ataque() == OK, "agendar projétil com windup")
	var estado_duelo: Dictionary = estado.obter_estado()["duelo"]
	_verificar(estado_duelo["pending_actions"].size() == 1
		and estado_duelo["pending_actions"][0]["restante"] == 1,
		"projétil com windup fica pendente")
	_verificar(int(ataques[-1]["dano"]) == 5, "vírus causa dano periódico")
	_verificar(_acao_no_ultimo_turno("ranged_attack").get("windup_turns", 0) == 1,
		"UI recebe aviso de preparação do projétil")

	_verificar(MAOS.jogar(estado, "auditoria") == OK, "limpar vírus com investigação")
	_verificar(estado.obter_estado()["duelo"]["active_viruses"].is_empty(),
		"investigação limpa o efeito periódico")
	_verificar(not tabuleiro.get_node("%Castelo").virus_active, "palco remove indicador de vírus")
	_verificar(estado.resolver_ataque() == OK, "resolver impacto remoto pendente")
	var impacto := _acao_no_ultimo_turno("ranged_attack")
	_verificar(int(impacto["dano"]) == 7,
		"Shift-Left reduz o dano do projétil antes do impacto")
	_verificar(estado.obter_estado()["duelo"]["pending_actions"].is_empty(),
		"projétil pendente é removido após o impacto")
	_verificar(tabuleiro.get_node("%SeloVeredito").text != "VEREDITO: —",
		"tabuleiro apresenta o veredito")

	tabuleiro.queue_free()
	if falhas == 0:
		print("Ações inimigas remotas e efeitos persistentes: testes aprovados.")
	quit(1 if falhas > 0 else 0)
