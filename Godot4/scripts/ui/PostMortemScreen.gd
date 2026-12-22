extends Control

signal proximo_ato
signal voltar_inicio

@onready var resumo: RichTextLabel = %Resumo
@onready var resumo_aprendizado: RichTextLabel = %ResumoAprendizado
@onready var pergunta_reflexao: Label = %PerguntaReflexao
@onready var opcao_a: Button = %OpcaoReflexaoA
@onready var opcao_b: Button = %OpcaoReflexaoB
@onready var feedback_reflexao: Label = %FeedbackReflexao
@onready var upgrades: RichTextLabel = %Upgrades
@onready var continuar: Button = %ProximoAto
@onready var premio_vitoria: PanelContainer = %PremioVitoria

var _opcoes_reflexao: Array = []


func _ready() -> void:
	continuar.pressed.connect(func() -> void: proximo_ato.emit())
	%VoltarInicio.pressed.connect(func() -> void: voltar_inicio.emit())
	opcao_a.pressed.connect(_responder_reflexao.bind(0))
	opcao_b.pressed.connect(_responder_reflexao.bind(1))


func apresentar(texto: String, pode_avancar: bool) -> void:
	premio_vitoria.hide()
	resumo.text = texto
	upgrades.text = "CONTROLES APLICADOS\n\nOs controles de segurança usados neste ato aparecem aqui."
	resumo_aprendizado.text = ""
	pergunta_reflexao.text = ""
	opcao_a.disabled = true
	opcao_b.disabled = true
	_opcoes_reflexao.clear()
	feedback_reflexao.text = ""
	feedback_reflexao.remove_theme_color_override("font_color")
	continuar.visible = pode_avancar
	%VoltarInicio.visible = not pode_avancar
	show()


func apresentar_dados(dados: Dictionary) -> void:
	premio_vitoria.visible = bool(dados.get("trofeu_conquistado", false))
	var linhas: Array[String] = [
		"[b]MISSION DEBRIEF — %s[/b]" % dados["nome"],
		"Turnos enfrentados: %d   |   Integridade: %d   |   Disponibilidade: %d" % [
			dados["turnos"], dados["integridade"], dados["disponibilidade"]],
		"Meta: " + dados["meta"], "", "[b]O que aconteceu[/b]"
	]
	for evento in dados["eventos"]:
		var observacoes: Array[String] = []
		if bool(evento.get("neutralizada", false)):
			observacoes.append("invasor neutralizado")
			if int(evento["dano"]) > 0:
				observacoes.append("dano de efeitos anteriores")
		if not evento["combos"].is_empty():
			observacoes.append("combo ativado")
		linhas.append("• %s: %d de dano%s" % [
			evento["nome"], evento["dano"],
			" (%s)" % "; ".join(observacoes) if not observacoes.is_empty() else ""])
		for verdict in evento.get("vereditos", []):
			var deltas: Dictionary = verdict["deltas"]
			linhas.append("  %s — %s: %s (integridade %+d, energia %+d, dívida %+d)" % [
				verdict["rating"], verdict["origem"], verdict["summary"],
				int(deltas["integridade"]), int(deltas["energia"]), int(deltas["divida"])])
			linhas.append("  Dica: " + verdict["tip"])
	linhas.append("\n[b]Danos por origem[/b]")
	for falha in dados["falhas"]:
		linhas.append("• %s: %d" % [falha["origem"].capitalize(), falha["dano"]])
	linhas.append("\n[b]Decisões de crise[/b]")
	if dados["decisoes"].is_empty():
		linhas.append("Nenhuma crise exigiu uma decisão.")
	for decisao in dados["decisoes"]:
		linhas.append("• %s: %s" % [decisao["titulo"], decisao["texto"]])
		if decisao.has("aprendizado"):
			linhas.append("  Na prática: " + decisao["aprendizado"])
		var efeitos: Array[String] = []
		for chave in decisao["efeitos"]:
			efeitos.append("%s: %+d" % [chave.capitalize(), int(decisao["efeitos"][chave])])
		linhas.append("  Efeitos: " + " | ".join(efeitos))
	linhas.append("\n[b]Cicatrizes para o próximo ato[/b]")
	linhas.append("Dívida: %d   |   Alertas ignorados: %d   |   Reputação: %d" % [
		dados["divida"], dados["alertas"], dados["reputacao"]])
	linhas.append("\nHikari: Proteger pessoas começa antes do lançamento!")
	if not dados["final_campanha"].is_empty():
		linhas.append("\n[b]FINAL DA CAMPANHA[/b]\n" + dados["final_campanha"]["texto"])
	resumo.text = "\n".join(linhas)
	var cartas_usadas: Array = dados.get("cartas_usadas", [])
	_render_upgrades(cartas_usadas)
	_apresentar_aprendizado(dados.get("aprendizado", {}))
	continuar.visible = dados["tem_proximo_ato"]
	%VoltarInicio.visible = not dados["tem_proximo_ato"]
	show()


func _apresentar_aprendizado(aprendizado: Dictionary) -> void:
	_opcoes_reflexao = aprendizado.get("opcoes", []).duplicate(true)
	resumo_aprendizado.text = "[b]PONTO FORTE / SINAL POSITIVO[/b]\n%s\n\n[b]PONTO A FORTALECER[/b]\n%s\n\n[b]PRÓXIMA AÇÃO NO MUNDO REAL[/b]\n%s" % [
		aprendizado.get("acerto", "Revise as decisões registradas."),
		aprendizado.get("ponto_atencao", "Compare riscos e controles."),
		aprendizado.get("acao_pratica", "Converse com a equipe sobre uma ação preventiva.")]
	pergunta_reflexao.text = "REFLEXÃO · " + str(aprendizado.get("pergunta", "Qual decisão você revisaria?"))
	opcao_a.disabled = _opcoes_reflexao.size() < 2
	opcao_b.disabled = _opcoes_reflexao.size() < 2
	if _opcoes_reflexao.size() >= 2:
		opcao_a.text = _opcoes_reflexao[0]["texto"]
		opcao_b.text = _opcoes_reflexao[1]["texto"]
	feedback_reflexao.text = "Sem nota: escolha para ver a explicação."
	feedback_reflexao.add_theme_color_override("font_color", Color("9bb2c9"))


func _responder_reflexao(indice: int) -> void:
	if indice < 0 or indice >= _opcoes_reflexao.size():
		return
	var opcao: Dictionary = _opcoes_reflexao[indice]
	var correta := bool(opcao["correta"])
	feedback_reflexao.text = "%s · %s" % [
		"BOA ANÁLISE" if correta else "REVEJA A SITUAÇÃO", opcao["feedback"]]
	feedback_reflexao.add_theme_color_override("font_color",
		Color("71e4b5") if correta else Color("ffcd82"))


func _render_upgrades(ids: Array) -> void:
	var cartas_por_id: Dictionary = {}
	for carta in GameState.obter_cartas():
		cartas_por_id[carta["id"]] = carta
	var linhas: Array[String] = ["[b]CONTROLES APLICADOS[/b]\n"]
	var nomes_tipos := {
		"prevencao": "SHIFT-LEFT",
		"defesa": "DEFESA ATIVA",
		"resposta": "RESPOSTA",
		"investigacao": "TELEMETRIA",
		"engenharia": "ENGENHARIA"
	}
	if ids.is_empty():
		linhas.append("Nenhum controle foi acionado neste ato.")
	for id in ids:
		if not cartas_por_id.has(id):
			continue
		var carta: Dictionary = cartas_por_id[id]
		linhas.append("[color=#78e9ff][b]%s[/b][/color]" % carta["nome"])
		linhas.append("%s  |  %d ENERGIA" % [
			nomes_tipos.get(carta["tipo"], "CONTROLE"), int(carta["custo"])])
		if carta.has("reducao"):
			linhas.append("REDUÇÃO POTENCIAL: %d" % int(carta["reducao"]))
		linhas.append(str(carta["o_que_faz"]))
		linhas.append("")
	upgrades.text = "\n".join(linhas)
