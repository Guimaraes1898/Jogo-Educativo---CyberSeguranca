extends Control

signal proximo_ato
signal voltar_inicio

@onready var resumo: RichTextLabel = %Resumo
@onready var upgrades: RichTextLabel = %Upgrades
@onready var continuar: Button = %ProximoAto


func _ready() -> void:
	continuar.pressed.connect(func() -> void: proximo_ato.emit())
	%VoltarInicio.pressed.connect(func() -> void: voltar_inicio.emit())


func apresentar(texto: String, pode_avancar: bool) -> void:
	resumo.text = texto
	upgrades.text = "CONTROLES APLICADOS\n\nOs controles de segurança usados neste ato aparecem aqui."
	continuar.visible = pode_avancar
	%VoltarInicio.visible = not pode_avancar
	show()


func apresentar_dados(dados: Dictionary) -> void:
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
	continuar.visible = dados["tem_proximo_ato"]
	%VoltarInicio.visible = not dados["tem_proximo_ato"]
	show()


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
