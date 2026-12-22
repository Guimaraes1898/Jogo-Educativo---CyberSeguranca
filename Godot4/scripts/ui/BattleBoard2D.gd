extends Control

const CENA_CARTA = preload("res://scenes/CardUI.tscn")
const MAPA := "res://scenes/WorldMap2D.tscn"
const APRESENTACAO = preload("res://scripts/ui/CardPresentation.gd")

@onready var titulo: Label = %Titulo
@onready var contexto: Label = %Contexto
@onready var metricas: Label = %Metricas
@onready var intencao: Label = %Intencao
@onready var selo_veredito: Label = %SeloVeredito
@onready var detalhe_veredito: Label = %DetalheVeredito
@onready var feedback: Label = %Feedback
@onready var salvamento: Label = %Salvamento
@onready var orientacao: Label = %Orientacao
@onready var energia: Label = %Energia
@onready var vida_invasor: Label = %VidaInvasor
@onready var barra_invasor: ProgressBar = %BarraInvasor
@onready var status_chefe: Label = %StatusChefe
@onready var carta_lancada: Control = %CartaLancada
@onready var mao: GridContainer = %Mao
@onready var botao_turno: Button = %EncerrarTurno
@onready var botao_final: Button = %EncerrarDuelo
@onready var aviso_erro: AcceptDialog = %AvisoErro
@onready var modal_crise: Control = %CrisisModal
@onready var post_mortem: Control = %PostMortem
@onready var codex: Control = %CodexDrawer
@onready var retrato: Control = %RetratoHikari
@onready var invasor: Control = %RetratoInvasor
@onready var fala: Label = %FalaHikari
@onready var barra: ProgressBar = %BarraIntegridade
@onready var vida_empresa: Label = %VidaEmpresa
@onready var tutorial: Control = %Tutorial
@onready var preparacoes: Label = %ZonaPreparacao
@onready var ameaca_ativa: Label = %AmeacaAtiva
@onready var banner: Label = %Banner
@onready var castelo: Control = %Castelo
@onready var detalhes_carta: RichTextLabel = %DetalhesCarta
@onready var slots_shift_left: HFlowContainer = %SlotsShiftLeft
@onready var inspecao: Control = %Inspecao
var _carta_inspecionada: Dictionary = {}
var _ultima_carta: Dictionary = {}
var _animacao_banner: Tween
var _animacao_dano: Tween
var _animacao_tremor: Tween
var _animacao_selo: Tween
var _animacao_vida: Tween
var _vida_em_transicao := false


func _ready() -> void:
	GameState.estado_alterado.connect(_atualizar_estado)
	GameState.intencao_revelada.connect(_revelar_intencao)
	GameState.ataque_resolvido.connect(_mostrar_ataque)
	GameState.inimigo_acao_visualizada.connect(_mostrar_acao_inimiga)
	GameState.carta_lancada.connect(_mostrar_carta_lancada)
	GameState.efeitos_inimigos_alterados.connect(_atualizar_efeitos_inimigos)
	GameState.crise_iniciada.connect(_abrir_crise)
	GameState.turn_verdict_ready.connect(_mostrar_veredito)
	GameState.combo_ativado.connect(_mostrar_combo)
	GameState.turno_iniciado.connect(_iniciar_turno_visual)
	GameState.post_mortem_disponivel.connect(_mostrar_post_mortem)
	GameState.erro_ocorrido.connect(_mostrar_erro)
	botao_turno.pressed.connect(_encerrar_turno)
	botao_final.pressed.connect(_encerrar_duelo)
	%Salvar.pressed.connect(_salvar)
	%AbrirCodex.pressed.connect(_abrir_codex)
	%VoltarMapa.pressed.connect(_voltar_mapa)
	%AbrirDetalhes.pressed.connect(_alternar_detalhes)
	%FecharDetalhes.pressed.connect(_fechar_detalhes)
	%AbrirTutorial.pressed.connect(tutorial.apresentar)
	post_mortem.voltar_inicio.connect(_voltar_mapa)
	post_mortem.proximo_ato.connect(_voltar_mapa)
	modal_crise.opcao_escolhida.connect(_escolher_crise)
	_criar_cartas()
	var estado: Dictionary = GameState.obter_estado()
	_atualizar_estado(estado)
	_restaurar_veredito(estado)
	var crise: Dictionary = GameState.obter_crise_pendente()
	if not crise.is_empty():
		_abrir_crise(crise)
	tutorial.apresentar_automaticamente()


func _criar_cartas() -> void:
	var combos: Array = GameState.obter_combos()
	var cartas: Array = GameState.obter_cartas()
	mao.columns = GameState.CARTAS_POR_TURNO
	for carta in cartas:
		var componente = CENA_CARTA.instantiate()
		mao.add_child(componente)
		componente.configurar(carta, combos)
		componente.carta_escolhida.connect(_jogar_carta)
		componente.carta_inspecionada.connect(_inspecionar_carta)
		componente.carta_desinspecionada.connect(_desinspecionar_carta)


func _atualizar_vida_invasor(duelo: Variant) -> void:
	var mostrar: bool = duelo != null and duelo["fase"] != "finalizado"
	barra_invasor.visible = mostrar
	vida_invasor.visible = mostrar
	if mostrar:
		var vida := int(duelo["vida_inimigo"])
		var vida_maxima: int = GameState.obter_vida_maxima_inimigo()
		barra_invasor.max_value = vida_maxima
		barra_invasor.value = vida
		vida_invasor.text = "%s %d / %d" % [
			"CHEFE" if not GameState.obter_chefe_atual().is_empty() else "INVASOR", vida, vida_maxima]


func _mostrar_carta_lancada(_id: String, dano: int, vida: int) -> void:
	retrato.atacar()
	invasor.receber_golpe()
	carta_lancada.lancar(dano)
	if vida == 0:
		_vida_em_transicao = true
		barra_invasor.visible = true
		vida_invasor.visible = true
		barra_invasor.value = 0
		vida_invasor.text = "%s 0 / %d" % [
			"CHEFE" if not GameState.obter_chefe_atual().is_empty() else "INVASOR",
			GameState.obter_vida_maxima_inimigo()]
		if _animacao_vida != null and _animacao_vida.is_running():
			_animacao_vida.kill()
		_animacao_vida = create_tween()
		_animacao_vida.tween_interval(0.52)
		_animacao_vida.tween_callback(func() -> void:
			_vida_em_transicao = false
			_atualizar_vida_invasor(GameState.obter_estado()["duelo"]))


func _atualizar_estado(estado: Dictionary) -> void:
	var duelo: Variant = estado["duelo"]
	energia.text = "ENERGIA %d / %d" % [
		int(duelo["pontos"]) if duelo != null else 0, GameState.PONTOS_POR_TURNO]
	if not _vida_em_transicao:
		_atualizar_vida_invasor(duelo)
	_atualizar_orientacao(estado)
	var chefe: Dictionary = GameState.obter_chefe_atual()
	status_chefe.visible = not chefe.is_empty() and duelo != null and duelo["fase"] != "finalizado"
	if status_chefe.visible:
		status_chefe.text = "NEXO // ESCUDO: %s" % (
			"ATIVO −%d ATQ · prepare Shift-Left" % int(chefe["escudo"])
			if duelo["preparadas"].is_empty() else "ROMPIDO · prevenção ativa")
	var indice_invasor := -1
	if duelo != null and duelo["fase"] != "finalizado":
		indice_invasor = 4 if not chefe.is_empty() else estado["duelos"].size() + int(duelo["indice"])
	invasor.chefe = not chefe.is_empty()
	invasor.selecionar_invasor(indice_invasor)
	botao_turno.disabled = duelo == null or duelo["fase"] != "acao"
	botao_final.disabled = duelo == null or duelo["fase"] != "finalizado"
	botao_final.visible = duelo != null and duelo["fase"] == "finalizado"
	botao_turno.visible = not botao_final.visible
	for carta in mao.get_children():
		carta.visible = duelo != null and carta._carta["id"] in duelo["mao"]
		carta.atualizar(estado)
	if not _carta_inspecionada.is_empty() and (duelo == null or _carta_inspecionada["id"] not in duelo["mao"]):
		_carta_inspecionada = {}
		inspecao.hide()
	if not _ultima_carta.is_empty() and (duelo == null or _ultima_carta["id"] not in duelo["mao"]):
		_ultima_carta = {}
	if not _carta_inspecionada.is_empty():
		_render_detalhes()
	if duelo == null:
		metricas.text = "Integridade: --   |   Pontos: --   |   Dívida: %d   |   Reputação: %d" % [
			estado["divida"], estado["reputacao"]]
		intencao.text = "Inicie ou retome uma campanha."
		barra.value = 0
		vida_empresa.text = "EMPRESA -- / 100"
		castelo.integridade = 0
		castelo.escudo = false
		castelo.virus_active = false
		castelo.trap_armed = false
		castelo.advance_pressure = 0
		castelo.projectile_progress = 0.0
		preparacoes.text = "SHIFT-LEFT: nenhuma preparação"
		ameaca_ativa.text = "AMEAÇA: oculta"
		_atualizar_slots([])
		return
	var ato: Dictionary = GameState.obter_atos()[estado["duelos"].size()]
	titulo.text = "HIKARI // SHADOW DEFENSE  ·  " + ato["nome"]
	contexto.text = "%s\nMeta: %s | Pressão herdada: +%d" % [
		ato["contexto"], ato["meta"], duelo["agressividade"]]
	barra.value = int(duelo["integridade"])
	vida_empresa.text = "EMPRESA %d / 100" % int(duelo["integridade"])
	castelo.integridade = int(duelo["integridade"])
	var defesa_ativa: bool = not duelo["preparadas"].is_empty()
	_atualizar_efeitos_inimigos({
		"virus": duelo.get("active_viruses", []),
		"armadilhas": duelo.get("armed_traps", []),
		"pending_actions": duelo.get("pending_actions", []),
		"pressao_avanco": duelo.get("advance_pressure", 0)
	})
	var nomes: Array[String] = []
	for carta in GameState.obter_cartas():
		if carta["id"] in duelo["preparadas"]:
			nomes.append(carta["nome"])
		if carta["id"] in duelo["jogadas"] and carta["tipo"] in ["defesa", "resposta"]:
			defesa_ativa = true
	castelo.escudo = defesa_ativa
	preparacoes.text = "SHIFT-LEFT: %d" % nomes.size()
	preparacoes.tooltip_text = ", ".join(nomes) if not nomes.is_empty() else "Nenhuma prevenção preparada."
	_atualizar_slots(nomes)
	ameaca_ativa.text = "AMEAÇA: oculta"
	ameaca_ativa.tooltip_text = ""
	intencao.tooltip_text = ""
	metricas.text = "INT %d | DISP %d | EN %d | DÍV %d | ALERT %d | REP %d" % [
		duelo["integridade"], duelo["disponibilidade"], duelo["pontos"],
		estado["divida"], estado["alertas_ignorados"], estado["reputacao"]]
	if duelo["fase"] == "finalizado":
		intencao.text = "Nexo resistiu" if not chefe.is_empty() and int(duelo["vida_inimigo"]) > 0 else "Duelo encerrado"
	elif duelo["fase"] == "crise":
		intencao.text = "Crise em andamento"
		ameaca_ativa.text = "AMEAÇA: crise"
		ameaca_ativa.tooltip_text = duelo["historico"][-1]["nome"]
	elif duelo["revelada"]:
		var ameaca: Dictionary = ato["ameacas"][int(duelo["indice"])]
		_revelar_intencao(ameaca)
	else:
		intencao.text = "Turno %d/%d — intenção oculta" % [
			int(duelo["indice"]) + 1, ato["ameacas"].size()]


func _atualizar_orientacao(estado: Dictionary) -> void:
	var duelo: Variant = estado["duelo"]
	if duelo == null:
		orientacao.text = "Hikari: Cada escolha protege pessoas."
		return
	if not estado["duelos"].is_empty():
		return
	if int(duelo["indice"]) == 0:
		if not duelo["preparadas"].is_empty():
			orientacao.text = "Hikari: Prevenções duram o ato. Use a energia restante ou enfrente o ataque!"
		elif not duelo["jogadas"].is_empty():
			orientacao.text = "Hikari: Algumas cartas valem só neste turno. Use sua energia ou enfrente o ataque!"
		else:
			orientacao.text = "Hikari: Inspecione as cartas. Prevenções duram o ato; a ameaça está oculta."
	elif int(duelo["indice"]) == 1 and not duelo["historico"].is_empty():
		var ataque: Dictionary = duelo["historico"][0]
		if bool(ataque.get("neutralizada", false)):
			orientacao.text = "Hikari: Neutralizamos a ameaça! Efeitos anteriores ainda precisam de atenção."
		else:
			orientacao.text = "Hikari: Ataque %d − redução %d = %d de dano. Prevenções continuam no ato!" % [
				int(ataque["dano_bruto"]), int(ataque["reducao"]), int(ataque["dano"])]
	orientacao.tooltip_text = orientacao.text


func _revelar_intencao(ameaca: Dictionary) -> void:
	var tipos := {
		"ranged_attack": "PROJÉTIL", "virus_dot": "VÍRUS",
		"trap_armed": "ARMADILHA", "advance": "AVANÇO"
	}
	var tipo: String = tipos.get(ameaca.get("range_type", "advance"), "AMEAÇA")
	var preparacao := int(ameaca.get("windup_turns", 0))
	ameaca_ativa.text = "AMEAÇA: %s · %s" % [ameaca["alvo"].capitalize(), tipo]
	var detalhe := "%s: %s Alvo: %s." % [
		ameaca["nome"], ameaca["o_que_faz"], ameaca.get("impact_target", "empresa")]
	if preparacao > 0:
		detalhe += " Impacto remoto em %d rodada(s), se não for interceptado." % preparacao
	if ameaca.get("range_type", "") == "trap_armed":
		detalhe += " Detonação: " + str(ameaca.get("trap_condition", "fim da rodada")) + "."
	if ameaca.get("range_type", "") == "virus_dot":
		detalhe += " Dano periódico por %d rodadas." % int(ameaca.get("dot_turns", 1))
	ameaca_ativa.tooltip_text = detalhe
	intencao.text = "Intenção revelada · " + tipo
	intencao.tooltip_text = ameaca_ativa.tooltip_text


func _atualizar_slots(nomes: Array) -> void:
	for filho in slots_shift_left.get_children():
		slots_shift_left.remove_child(filho)
		filho.queue_free()
	for i in range(maxi(5, nomes.size())):
		var slot := Label.new()
		slot.text = nomes[i] if i < nomes.size() else "[ vazio ]"
		slot.add_theme_font_size_override("font_size", 13)
		slot.add_theme_color_override("font_color", Color("8af0df") if i < nomes.size() else Color("829ba5"))
		slots_shift_left.add_child(slot)


func _inspecionar_carta(carta: Dictionary) -> void:
	_carta_inspecionada = carta.duplicate(true)
	_ultima_carta = carta.duplicate(true)
	_render_detalhes()
	inspecao.show()


func _desinspecionar_carta(id: String) -> void:
	if not _carta_inspecionada.is_empty() and _carta_inspecionada["id"] == id:
		_fechar_detalhes()


func _fechar_detalhes() -> void:
	_carta_inspecionada.clear()
	inspecao.hide()


func _alternar_detalhes() -> void:
	if inspecao.visible:
		_fechar_detalhes()
	else:
		_carta_inspecionada = _ultima_carta.duplicate(true)
		_render_detalhes()
		inspecao.show()


func _render_detalhes() -> void:
	var linhas: Array[String] = []
	if not _carta_inspecionada.is_empty():
		var carta := _carta_inspecionada
		linhas.append_array([
			"[b]%s[/b] — %s | %d energia" % [carta["nome"], carta["tipo"].capitalize(), carta["custo"]],
			"[b]Efeito:[/b] " + APRESENTACAO.efeito_detalhado(carta),
			"[b]Dano ao invasor:[/b] até %d" % GameState.obter_dano_carta(carta["id"]),
			"[b]Disponibilidade:[/b] " + APRESENTACAO.disponibilidade(carta, GameState.obter_estado()),
			"[b]O que faz[/b]\n" + carta["o_que_faz"],
			"[b]Por que importa[/b]\n" + carta["por_que_importa"],
			"[b]Combos[/b]"
		])
		var encontrou := false
		for combo in GameState.obter_combos():
			if carta["id"] in [combo["prevencao"], combo["defesa"]]:
				linhas.append("%s (+%d): %s" % [combo["nome"], combo["bonus_reducao"], combo["explicacao"]])
				encontrou = true
		if not encontrou:
			linhas.append("Nenhum combo cadastrado para esta carta.")
	else:
		linhas.append("Passe o mouse ou selecione uma carta para inspecionar.")
	linhas.append("\n[b]Situação do duelo[/b]\n" + contexto.text)
	linhas.append("\n[b]Último resultado[/b]\n" + feedback.text)
	linhas.append("\n[b]Avaliação[/b]\n" + detalhe_veredito.text)
	linhas.append("\n" + fala.text)
	detalhes_carta.text = "\n".join(linhas)


func _mostrar_veredito(verdict: Dictionary) -> void:
	var nomes := {"OTIMA": "ÓTIMA", "PRAGMATICA": "PRAGMÁTICA", "ARRISCADA": "ARRISCADA", "CUSTOSA": "CUSTOSA"}
	var reacoes := {
		"OTIMA": "Hikari: Preparar fez a diferença!",
		"PRAGMATICA": "Hikari: Vamos seguir avaliando as opções.",
		"ARRISCADA": "Hikari: Precisamos acompanhar essa exposição!",
		"CUSTOSA": "Hikari: Precisamos considerar o preço dessa escolha."
	}
	var cores := {
		"OTIMA": Color("71e4b5"), "PRAGMATICA": Color("8edcff"),
		"ARRISCADA": Color("ff9f91"), "CUSTOSA": Color("ffcd82")
	}
	var rating: String = verdict["rating"]
	var deltas: Dictionary = verdict["deltas"]
	var estado: Dictionary = GameState.obter_estado()
	var explicacao_real := str(verdict.get("aplicacao_real", ""))
	if not explicacao_real.is_empty():
		orientacao.text = "Na prática: " + explicacao_real
		orientacao.tooltip_text = explicacao_real
	elif estado["duelo"] != null and (not estado["duelos"].is_empty()
			or int(estado["duelo"]["indice"]) > 1):
		orientacao.text = reacoes[rating]
		orientacao.tooltip_text = orientacao.text
	var expressoes := {"OTIMA": "determinado", "PRAGMATICA": "normal", "ARRISCADA": "tenso", "CUSTOSA": "tenso"}
	retrato.expressao = "critico" if estado["duelo"] != null and int(estado["duelo"]["integridade"]) <= 25 else expressoes[rating]
	fala.text = reacoes[rating]
	selo_veredito.text = nomes[rating]
	selo_veredito.add_theme_color_override("font_color", cores[rating])
	if _animacao_selo != null and _animacao_selo.is_running():
		_animacao_selo.kill()
	selo_veredito.pivot_offset = selo_veredito.size / 2.0
	selo_veredito.scale = Vector2(1.12, 1.12)
	_animacao_selo = create_tween()
	_animacao_selo.tween_property(selo_veredito, "scale", Vector2.ONE, 0.22)
	var linha_aplicacao := "\nNa prática: " + explicacao_real if not explicacao_real.is_empty() else ""
	detalhe_veredito.text = "%s  Integridade %+d | Energia %+d | Dívida %+d\n%s  Dica: %s%s" % [
		verdict["summary"], int(deltas["integridade"]), int(deltas["energia"]),
		int(deltas["divida"]), reacoes[rating], verdict["tip"], linha_aplicacao]
	selo_veredito.tooltip_text = detalhe_veredito.text
	_render_detalhes()


func _restaurar_veredito(estado: Dictionary) -> void:
	selo_veredito.text = "VEREDITO: —"
	detalhe_veredito.text = "As decisões serão avaliadas sem uma resposta única."
	var duelo: Variant = estado["duelo"]
	if duelo == null:
		return
	var pendentes: Array = duelo.get("vereditos_pendentes", [])
	if not pendentes.is_empty():
		_mostrar_veredito(pendentes[-1])
	elif not duelo["historico"].is_empty():
		var vereditos: Array = duelo["historico"][-1].get("vereditos", [])
		if not vereditos.is_empty():
			_mostrar_veredito(vereditos[-1])


func _jogar_carta(id: String) -> void:
	var antes: Dictionary = GameState.obter_estado()
	var historico_antes: int = antes["duelo"]["historico"].size()
	if GameState.jogar_carta(id) == OK:
		retrato.expressao = "determinado"
		var depois: Dictionary = GameState.obter_estado()
		if depois["duelo"]["historico"].size() == historico_antes:
			feedback.text = "Hikari ativou uma carta. As escolhas preventivas valem desde já!"
		for carta in GameState.obter_cartas():
			if carta["id"] == id:
				fala.text = "Hikari: " + carta["anime_line"]
				castelo.animar_efeito(carta["tipo"],
					"invasor" if carta["tipo"] == "resposta" else "empresa")
				break
		_render_detalhes()
		_salvar()


func _encerrar_turno() -> void:
	if GameState.resolver_ataque() == OK:
		_salvar()


func _mostrar_ataque(evento: Dictionary) -> void:
	var mensagem := "%s: dano inicial %d, redução %d, dano sofrido %d." % [
		evento["nome"], evento["dano_bruto"], evento["reducao"], evento["dano"]]
	if bool(evento.get("neutralizada", false)):
		mensagem = "%s: invasor neutralizado antes de atacar. Efeitos anteriores causaram %d de dano." % [
			evento["nome"], evento["dano"]]
		_mostrar_banner("NEXO NEUTRALIZADO — FIM DO DUELO" if not GameState.obter_chefe_atual().is_empty() \
			else "INVASOR NEUTRALIZADO")
	if not evento["combos"].is_empty():
		mensagem += " Combo Shift-Left ativado!"
	for acao in evento.get("acoes_inimigas", []):
		var linha := ""
		match acao["range_type"]:
			"ranged_attack":
				linha = "Projétil remoto: "
				if bool(acao.get("interceptada", false)):
					linha += "interceptado por Shift-Left."
				elif int(acao.get("windup_turns", 0)) > 0:
					linha += "preparando impacto em %d rodada(s)." % int(acao["windup_turns"])
				else:
					linha += "atingiu %s por %d." % [acao["alvo"], int(acao["dano"])]
			"virus_dot":
				linha = "Vírus: "
				if bool(acao.get("interceptada", false)):
					linha += "interceptado ou limpo."
				elif bool(acao.get("aplicado", false)):
					linha += "instalado; causa dano periódico."
				else:
					linha += "dano periódico de %d." % int(acao["dano"])
			"trap_armed":
				linha = "Armadilha: "
				if bool(acao.get("interceptada", false)):
					linha += "desarmada por Shift-Left."
				elif bool(acao.get("detonada", false)):
					linha += "detonou por %d." % int(acao["dano"])
				elif bool(acao.get("armada", false)):
					linha += "armada; observe a condição de disparo."
			"advance":
				linha = "Pressão de avanço: %d/3." % int(acao.get("pressao_avanco", 0))
				if bool(acao.get("interceptada", false)):
					linha = "Avanço interrompido por Shift-Left."
		if not linha.is_empty():
			mensagem += "\n" + linha
	var estado: Dictionary = GameState.obter_estado()
	var ato: Dictionary = GameState.obter_atos()[estado["duelos"].size()]
	for ameaca in ato["ameacas"]:
		if ameaca["id"] == evento["ameaca"]:
			mensagem += "\nO que faz: %s Por que importa: %s" % [
				ameaca["o_que_faz"], ameaca["por_que_importa"]]
			break
	feedback.text = mensagem
	retrato.expressao = "critico" if int(evento["dano"]) > 0 else "determinado"
	_render_detalhes()
	if int(evento["dano"]) > 0:
		_animar_dano()


func _atualizar_efeitos_inimigos(efeitos: Dictionary) -> void:
	var virus: Array = efeitos.get("virus", [])
	var armadilhas: Array = efeitos.get("armadilhas", [])
	castelo.virus_active = not virus.is_empty()
	castelo.trap_armed = not armadilhas.is_empty()
	castelo.advance_pressure = int(efeitos.get("pressao_avanco", 0))
	if not virus.is_empty():
		castelo.virus_target = virus[0].get("destino", "empresa")
	if not armadilhas.is_empty():
		castelo.trap_target = armadilhas[0].get("destino", "empresa")


func _mostrar_acao_inimiga(acao: Dictionary) -> void:
	if not _vida_em_transicao:
		invasor.atacar()
	var tipo: String = acao["range_type"]
	var destino: String = acao.get("destino", acao.get("alvo", "empresa"))
	if bool(acao.get("interceptada", false)):
		castelo.animar_efeito("inimigo_interceptado", destino)
	elif tipo != "ranged_attack":
		castelo.animar_efeito(tipo, destino)
	if int(acao.get("dano", 0)) > 0:
		retrato.expressao = "critico"
	elif bool(acao.get("interceptada", false)):
		retrato.expressao = "determinado"
	else:
		retrato.expressao = "tenso"
	match acao["range_type"]:
		"ranged_attack":
			if bool(acao.get("interceptada", false)):
				_mostrar_banner("SHIFT-LEFT — PROJÉTIL INTERCEPTADO")
			elif int(acao.get("windup_turns", 0)) > 0:
				_mostrar_banner("AMEAÇA REMOTA — IMPACTO PREPARANDO")
			else:
				castelo.projectile_target = acao.get("destino", acao.get("alvo", "empresa"))
				castelo.projectile_progress = 0.0
				var tween := create_tween()
				tween.tween_property(castelo, "projectile_progress", 1.0, 0.38)
				tween.tween_callback(func() -> void: castelo.projectile_progress = 0.0)
		"virus_dot":
			if bool(acao.get("interceptada", false)):
				_mostrar_banner("VÍRUS CONTIDO — SHIFT-LEFT")
			elif bool(acao.get("aplicado", false)):
				castelo.virus_active = true
				castelo.virus_target = acao.get("destino", acao.get("alvo", "empresa"))
				_mostrar_banner("INFECÇÃO ATIVA — LIMPE OU INTERCEPTE")
		"trap_armed":
			if bool(acao.get("interceptada", false)):
				_mostrar_banner("ARMADILHA DESARMADA — SHIFT-LEFT")
			elif bool(acao.get("armada", false)):
				castelo.trap_armed = true
				castelo.trap_target = acao.get("destino", acao.get("alvo", "empresa"))
				_mostrar_banner("ARMADILHA ARMADA")
			elif bool(acao.get("detonada", false)):
				castelo.trap_armed = false
				_mostrar_banner("ARMADILHA DETONADA")
		"advance":
			if bool(acao.get("interceptada", false)):
				_mostrar_banner("AVANÇO CONTIDO PELA ARQUITETURA")
			elif int(acao.get("dano", 0)) > 0:
				_mostrar_banner("AVANÇO ATINGIU A DEFESA — %d DE DANO" % int(acao["dano"]))
			elif int(acao.get("pressao_avanco", 0)) > 0:
				_mostrar_banner("ONDA AVANÇANDO — PRESSÃO %d/3" % int(acao["pressao_avanco"]))


func _abrir_crise(crise: Dictionary) -> void:
	_mostrar_banner("CRISE — " + crise["titulo"])
	modal_crise.apresentar(crise)


func _escolher_crise(id: String) -> void:
	if GameState.resolver_crise(id) == OK:
		modal_crise.hide()
		var duelo: Dictionary = GameState.obter_estado()["duelo"]
		var decisao: Dictionary = duelo["historico"][-1]["crise"]
		feedback.text = "Decisão de crise: %s\nAprendizado: %s" % [
			decisao["texto"], decisao["aprendizado"]]
		_render_detalhes()
		_salvar()


func _encerrar_duelo() -> void:
	if GameState.concluir_ato() == OK:
		_salvar()


func _abrir_codex() -> void:
	codex.apresentar(GameState.obter_codex())


func _iniciar_turno_visual(turno: int, energia: int) -> void:
	salvamento.text = "Rodada %d: %d de energia disponíveis." % [turno, energia]
	if retrato.expressao != "critico":
		retrato.expressao = "normal"


func _mostrar_combo(combo: Dictionary) -> void:
	_mostrar_banner("COMBO — " + combo["nome"])


func _mostrar_banner(texto: String) -> void:
	if _animacao_banner != null and _animacao_banner.is_running():
		_animacao_banner.kill()
	banner.text = texto
	banner.modulate = Color.WHITE
	banner.show()
	_animacao_banner = create_tween()
	_animacao_banner.tween_interval(1.0)
	_animacao_banner.tween_property(banner, "modulate:a", 0.0, 0.5)
	_animacao_banner.tween_callback(banner.hide)


func _animar_dano() -> void:
	if _animacao_dano != null and _animacao_dano.is_running():
		_animacao_dano.kill()
	if _animacao_tremor != null and _animacao_tremor.is_running():
		_animacao_tremor.kill()
	castelo.impacto = 0.45
	castelo.tremor = 0.0
	_animacao_dano = create_tween().set_parallel(true)
	_animacao_dano.tween_property(castelo, "impacto", 0.0, 0.3)
	_animacao_tremor = create_tween()
	_animacao_tremor.tween_property(castelo, "tremor", 6.0, 0.04)
	_animacao_tremor.tween_property(castelo, "tremor", -6.0, 0.04)
	_animacao_tremor.tween_property(castelo, "tremor", 0.0, 0.04)


func _mostrar_post_mortem(dados: Dictionary) -> void:
	post_mortem.apresentar_dados(dados)


func _salvar() -> Error:
	var erro: Error = GameState.salvar_campanha()
	if erro == OK:
		salvamento.text = "Progresso salvo."
	return erro


func _mostrar_erro(mensagem: String) -> void:
	feedback.text = "Erro: " + mensagem
	salvamento.text = "Não foi possível concluir a operação."
	aviso_erro.dialog_text = mensagem
	aviso_erro.popup_centered()


func _voltar_mapa() -> void:
	if _salvar() != OK:
		return
	var erro := get_tree().change_scene_to_file(MAPA)
	if erro != OK:
		_mostrar_erro("Não foi possível abrir o mapa: " + error_string(erro))
