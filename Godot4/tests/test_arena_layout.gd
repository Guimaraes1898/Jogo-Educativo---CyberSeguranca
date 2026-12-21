extends SceneTree
const MAOS = preload("res://tests/TestHands.gd")

var falhas := 0


func _initialize() -> void:
	call_deferred("_executar")


func _verificar(condicao: bool, mensagem: String) -> void:
	if not condicao:
		falhas += 1
		printerr("FALHOU: " + mensagem)


func _texto_cabe(campo: Label) -> bool:
	var fonte := campo.get_theme_font("font")
	var tamanho := campo.get_theme_font_size("font_size")
	return fonte.get_string_size(campo.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x <= campo.size.x


func _executar() -> void:
	var estado = root.get_node("GameState")
	estado.nova_campanha()
	estado.iniciar_proximo_ato()
	MAOS.definir(estado, ["telemetria", "resposta_rapida"])
	var arena = load("res://scenes/BattleBoard2D.tscn").instantiate()
	root.add_child(arena)
	await process_frame
	await process_frame
	await process_frame
	var viewport: Rect2 = arena.get_viewport_rect()
	var area: Rect2 = arena.get_node("%AreaCenica").get_global_rect()
	var area_tela: float = viewport.size.x * viewport.size.y
	var area_livre := area.intersection(viewport).get_area()
	_verificar(area_livre / area_tela >= 0.65, "cenário livre ocupa ao menos 65% da tela")
	var hikari: Control = arena.get_node("%RetratoHikari")
	var invasor: Control = arena.get_node("%RetratoInvasor")
	_verificar(hikari.visible and invasor.visible and invasor.invasor,
		"personagens da defensora e do invasor visíveis na arena")
	_verificar(area.encloses(hikari.get_global_rect()) and area.encloses(invasor.get_global_rect()),
		"personagens cabem na área cênica")
	arena._mostrar_acao_inimiga({"range_type": "ranged_attack", "dano": 1})
	await create_timer(0.16).timeout
	_verificar(invasor.impulso > 0.0 and hikari.expressao == "critico",
		"ação inimiga anima invasor e provoca reação da defensora")
	for nome in ["EncerrarTurno", "Salvar", "AbrirCodex", "VoltarMapa", "AbrirDetalhes", "AbrirTutorial"]:
		var botao: Control = arena.get_node("%" + nome)
		_verificar(viewport.encloses(botao.get_global_rect()), "botão visível: " + nome)
	for nome in ["Titulo", "Intencao", "Metricas", "ZonaPreparacao", "AmeacaAtiva", "SeloVeredito", "Energia", "VidaInvasor", "VidaEmpresa"]:
		var campo: Label = arena.get_node("%" + nome)
		_verificar(_texto_cabe(campo), "texto do HUD cabe: " + nome)
	var energia: Control = arena.get_node("%Energia")
	var vida_invasor: Control = arena.get_node("%VidaInvasor")
	_verificar(not energia.get_global_rect().intersects(arena.get_node("%Intencao").get_global_rect())
		and not energia.get_global_rect().intersects(arena.get_node("%BarraIntegridade").get_global_rect())
		and not vida_invasor.get_global_rect().intersects(arena.get_node("%SeloVeredito").get_global_rect())
		and not vida_invasor.get_global_rect().intersects(arena.get_node("%BarraIntegridade").get_global_rect()),
		"energia e vida do invasor não se sobrepõem aos demais indicadores")
	var titulo_ato: Label = arena.get_node("%Titulo")
	for ato in estado.obter_atos():
		titulo_ato.text = ato["nome"]
		_verificar(_texto_cabe(titulo_ato), "título do ato cabe: " + ato["id"])
	estado.jogar_carta("telemetria")
	_verificar(arena.get_node("%RetratoHikari").expressao == "normal",
		"reação de Hikari acompanha o veredito")
	_verificar(_texto_cabe(arena.get_node("%SeloVeredito"))
		and _texto_cabe(arena.get_node("%AmeacaAtiva")), "veredito e ameaça revelada cabem")
	estado.jogar_carta("resposta_rapida")
	_verificar(arena.get_node("%Castelo").escudo, "escudo indica resposta ativa")
	var mao: GridContainer = arena.get_node("%Mao")
	var visiveis: Array = mao.get_children().filter(func(carta): return carta.visible)
	_verificar(visiveis.size() == 5, "cinco cartas visíveis")
	for carta in visiveis:
		var titulo: Label = carta.get_node("Titulo")
		var custo: Label = carta.get_node("Custo")
		var arte: Control = carta.get_node("Arte")
		var limites: Rect2 = carta.get_global_rect()
		_verificar(viewport.encloses(limites), "carta inteira no viewport")
		_verificar(limites.encloses(titulo.get_global_rect()) and limites.encloses(custo.get_global_rect())
			and limites.encloses(arte.get_global_rect()), "conteúdo da carta não cortado")
		_verificar(titulo.get_global_rect().end.y <= arte.get_global_rect().position.y,
			"título separado da arte")
		_verificar(arte.size.y >= 60.0, "ícone central com pelo menos 60 pixels")
		var fonte := titulo.get_theme_font("font")
		var tamanho := titulo.get_theme_font_size("font_size")
		_verificar(fonte.get_string_size(titulo.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x <= titulo.size.x,
			"título curto cabe na carta")
	var selecionada = visiveis[0]
	selecionada._inspecionar()
	var painel: Control = arena.get_node("%Inspecao")
	var coberta := area.intersection(painel.get_global_rect()).get_area()
	_verificar(painel.visible and (area_livre - coberta) / area_tela >= 0.65,
		"cenário continua 65% visível com inspeção aberta")
	print("Área livre: %.2f%%; com inspeção: %.2f%%." % [
		100.0 * area_livre / area_tela, 100.0 * (area_livre - coberta) / area_tela])
	_verificar(arena.get_node("%DetalhesCarta").text.contains("Por que importa"), "detalhes educativos disponíveis")
	arena.get_node("%FecharDetalhes").pressed.emit()
	_verificar(not painel.visible, "painel de inspeção recolhe")
	var passos := 0
	while estado.obter_estado()["duelo"]["fase"] != "finalizado" and passos < 20:
		if estado.obter_estado()["duelo"]["fase"] == "crise":
			var crise: Dictionary = estado.obter_crise_pendente()
			estado.resolver_crise(crise["opcoes"][0]["id"])
		else:
			estado.resolver_ataque()
		passos += 1
	await create_timer(0.55).timeout
	var final: Control = arena.get_node("%EncerrarDuelo")
	_verificar(final.visible and viewport.encloses(final.get_global_rect()), "post-mortem acessível ao fim")
	_verificar(not invasor.visible, "invasor oculto ao terminar o duelo")
	_verificar(estado.concluir_ato() == OK, "abrir relatório final do ato")
	await process_frame
	var post_mortem: Control = arena.get_node("%PostMortem")
	var resumo: RichTextLabel = post_mortem.get_node("%Resumo")
	var upgrades: RichTextLabel = post_mortem.get_node("%Upgrades")
	var painel_resumo: Control = post_mortem.get_node("Centro/Painel/Margem/Conteudo/Colunas/PainelDebrief")
	var painel_upgrades: Control = post_mortem.get_node("Centro/Painel/Margem/Conteudo/Colunas/PainelUpgrades")
	var estilo := post_mortem.get_node("Centro/Painel").get_theme_stylebox("panel") as StyleBoxFlat
	_verificar(post_mortem.visible and resumo.text.contains("MISSION DEBRIEF"),
		"debrief abre com o relatório")
	var titulo_upgrades: Label = post_mortem.get_node(
		"Centro/Painel/Margem/Conteudo/Colunas/PainelUpgrades/MargemUpgrades/ConteudoUpgrades/TituloUpgrades")
	_verificar(titulo_upgrades.text == "SYSTEM UPGRADES"
		and upgrades.text.contains("CONTROLES APLICADOS"),
		"painel de upgrades integrado ao debrief")
	_verificar(not painel_resumo.get_global_rect().intersects(painel_upgrades.get_global_rect()),
		"debrief e upgrades não se sobrepõem")
	_verificar(estilo.bg_color.v < 0.2 and estilo.bg_color.a < 1.0
		and resumo.get_theme_color("default_color").v > estilo.bg_color.v,
		"texto de alto contraste em painel escuro translúcido")
	_verificar(viewport.encloses(post_mortem.get_node("%ProximoAto").get_global_rect()),
		"ação do post-mortem permanece visível")
	arena.queue_free()
	if falhas == 0:
		print("Área cênica, cartas e rodapé: testes aprovados.")
	quit(1 if falhas > 0 else 0)
