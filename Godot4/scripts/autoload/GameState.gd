extends Node

signal dados_carregados
signal estado_alterado(estado: Dictionary)
signal intencao_revelada(ameaca: Dictionary)
signal ataque_resolvido(evento: Dictionary)
signal inimigo_acao_visualizada(acao: Dictionary)
signal carta_lancada(id: String, dano: int, vida_restante: int)
signal efeitos_inimigos_alterados(efeitos: Dictionary)
signal crise_iniciada(crise: Dictionary)
signal turn_verdict_ready(verdict: Dictionary)
signal turno_iniciado(turno: int, energia: int)
signal turno_encerrado(evento: Dictionary)
signal combo_ativado(combo: Dictionary)
signal ato_encerrado(resumo: Dictionary)
signal campanha_encerrada(resumo: Dictionary)
signal post_mortem_disponivel(resumo: Dictionary)
signal erro_ocorrido(mensagem: String)

const PONTOS_POR_TURNO := 4
const VIDA_INIMIGO := 15
const DANO_UTILITARIO := 2
const CARTAS_POR_TURNO := 5
const LIMIAR_DIVIDA := 3
const VERSAO := 1
const SAVE_PADRAO := "user://save_campaign.json"
const SAVE_ANTIGO := "user://campanha_2d.json"

var _cartas: Dictionary = {}
var _combos: Array = []
var _crises: Dictionary = {}
var _atos: Array = []
var _codex: Dictionary = {}
var _pronto := false
var _estado: Dictionary = _estado_inicial()


func _ready() -> void:
	carregar_dados()


func _estado_inicial() -> Dictionary:
	return {"divida": 0, "alertas_ignorados": 0, "reputacao": 100,
		"codex": [], "duelos": [], "duelo": null}


func _falhar(mensagem: String, codigo: Error = ERR_INVALID_DATA) -> Error:
	push_error(mensagem)
	erro_ocorrido.emit(mensagem)
	return codigo


func _notificar() -> void:
	estado_alterado.emit(obter_estado())


func _texto(valor: Variant) -> bool:
	return valor is String and not valor.strip_edges().is_empty()


func _inteiro(valor: Variant, minimo: int, maximo: int) -> bool:
	if not (valor is int or valor is float):
		return false
	return is_finite(float(valor)) and float(valor) == floor(float(valor)) and valor >= minimo and valor <= maximo


func _ler_json(caminho: String) -> Dictionary:
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null:
		return {"codigo": FileAccess.get_open_error(), "mensagem": "Não foi possível abrir " + caminho}
	var texto := arquivo.get_as_text()
	arquivo.close()
	var json := JSON.new()
	var codigo := json.parse(texto)
	if codigo != OK:
		return {"codigo": codigo, "mensagem": "%s, linha %d: %s" % [
			caminho, json.get_error_line(), json.get_error_message()]}
	return {"codigo": OK, "dados": json.data}


func _lista(dados: Variant, chave: String) -> bool:
	return dados is Dictionary and dados.has("versao") and _inteiro(dados["versao"], VERSAO, VERSAO) \
		and dados.has(chave) and dados[chave] is Array and not dados[chave].is_empty()


func carregar_dados() -> Error:
	var documentos: Dictionary = {}
	for item in [
		["cartas", "res://data/cards.json"], ["combos", "res://data/combos.json"],
		["crises", "res://data/crises.json"], ["atos", "res://data/acts.json"],
		["ameacas", "res://data/threats.json"], ["entradas", "res://data/codex.json"]
	]:
		var leitura := _ler_json(item[1])
		if leitura["codigo"] != OK:
			return _falhar(leitura["mensagem"], leitura["codigo"])
		if not _lista(leitura["dados"], item[0]):
			return _falhar("Formato inválido em " + item[1])
		documentos[item[0]] = leitura["dados"][item[0]]

	var codex: Dictionary = {}
	for item in documentos["entradas"]:
		if not item is Dictionary or not item.has("id") or not _texto(item["id"]) or codex.has(item["id"]):
			return _falhar("Entrada do Codex inválida ou duplicada.")
		if not item.has("titulo") or not _texto(item["titulo"]) or not item.has("texto") or not _texto(item["texto"]):
			return _falhar("Entrada do Codex incompleta: " + item["id"])
		if not item.has("pergunta") or not _texto(item["pergunta"]) \
				or not item.has("resposta") or not _texto(item["resposta"]):
			return _falhar("Revisão educativa incompleta no Codex: " + item["id"])
		codex[item["id"]] = item.duplicate(true)

	var cartas: Dictionary = {}
	for item in documentos["cartas"]:
		if not item is Dictionary:
			return _falhar("Carta deve ser um objeto.")
		for campo in ["type", "cost", "effect", "summary", "real_world", "anime_line", "codex"]:
			if not item.has(campo):
				return _falhar("Campo de carta ausente: " + campo)
		if not item["effect"] is Dictionary or not _texto(item["anime_line"]) or not item["codex"] is Array:
			return _falhar("Efeito ou informações da carta inválidos.")
		for termo in item["codex"]:
			if not termo is String or not codex.has(termo):
				return _falhar("Carta referencia entrada desconhecida no Codex.")
		item["tipo"] = item["type"]
		item["custo"] = item["cost"]
		item["o_que_faz"] = item["summary"]
		item["por_que_importa"] = item["real_world"]
		for campo in item["effect"]:
			if campo == "acao":
				item["efeito"] = item["effect"][campo]
			else:
				item[campo] = item["effect"][campo]
		if item.has("intercepts"):
			if not item["intercepts"] is Array:
				return _falhar("Interceptadores inválidos na carta: " + str(item.get("id", "sem ID")))
			for tipo_acao in item["intercepts"]:
				if tipo_acao not in ["ranged_attack", "virus_dot", "trap_armed", "advance", "all"]:
					return _falhar("Tipo de interceptação desconhecido: " + str(tipo_acao))
		if item.has("limpa_virus") and (not item["limpa_virus"] is bool or item["type"] != "investigacao"):
			return _falhar("Ação de limpeza de vírus inválida: " + str(item.get("id", "sem ID")))
		for campo in ["id", "nome", "tipo", "o_que_faz", "por_que_importa"]:
			if not item.has(campo) or not _texto(item[campo]):
				return _falhar("Campo de carta ausente ou inválido: " + campo)
		if cartas.has(item["id"]) or item["tipo"] not in ["prevencao", "defesa", "resposta", "investigacao", "engenharia"]:
			return _falhar("ID duplicado ou tipo de carta desconhecido: " + item["id"])
		if not item.has("custo") or not _inteiro(item["custo"], 1, PONTOS_POR_TURNO):
			return _falhar("Custo inválido: " + item["id"])
		if item["tipo"] in ["prevencao", "defesa"]:
			if not item.has("alvo") or not _texto(item["alvo"]):
				return _falhar("Alvo inválido: " + item["id"])
		if item["tipo"] in ["prevencao", "defesa", "resposta"]:
			if not item.has("reducao") or not _inteiro(item["reducao"], 0, 100):
				return _falhar("Redução inválida: " + item["id"])
		if item["tipo"] == "investigacao":
			if not item.has("efeito") or item["efeito"] not in ["revelar", "investigar_alertas"]:
				return _falhar("Efeito de investigação inválido: " + item["id"])
		if item["tipo"] == "engenharia":
			if not item.has("efeito") or item["efeito"] != "reduzir_divida":
				return _falhar("Efeito de engenharia inválido: " + item["id"])
		var carta: Dictionary = item.duplicate(true)
		carta["custo"] = int(carta["custo"])
		if carta.has("reducao"):
			carta["reducao"] = int(carta["reducao"])
		cartas[item["id"]] = carta

	var prevencoes := 0
	var defesas := 0
	for carta in cartas.values():
		if carta["tipo"] == "prevencao":
			prevencoes += 1
		elif carta["tipo"] == "defesa":
			defesas += 1
	if prevencoes == 0 or defesas == 0 or cartas.size() - prevencoes < CARTAS_POR_TURNO:
		return _falhar("O catálogo precisa de prevenção, defesa e cinco cartas que não sejam prevenções.")

	var combos: Array = []
	var ids_combos: Array = []
	for item in documentos["combos"]:
		if not item is Dictionary:
			return _falhar("Combo deve ser um objeto.")
		for campo in ["id", "nome", "prevencao", "defesa", "explicacao"]:
			if not item.has(campo) or not _texto(item[campo]):
				return _falhar("Campo de combo inválido: " + campo)
		if item["id"] in ids_combos:
			return _falhar("Combo duplicado: " + item["id"])
		if not item.has("bonus_reducao") or not _inteiro(item["bonus_reducao"], 0, 100):
			return _falhar("Bônus de combo inválido: " + item["id"])
		if not cartas.has(item["prevencao"]) or not cartas.has(item["defesa"]):
			return _falhar("Combo referencia carta inexistente: " + item["id"])
		var prevencao: Dictionary = cartas[item["prevencao"]]
		var defesa: Dictionary = cartas[item["defesa"]]
		if prevencao["tipo"] != "prevencao" or defesa["tipo"] not in ["defesa", "investigacao"]:
			return _falhar("Cartas incompatíveis no combo: " + item["id"])
		if defesa["tipo"] == "defesa" and prevencao["alvo"] != defesa["alvo"]:
			return _falhar("Cartas incompatíveis no combo: " + item["id"])
		ids_combos.append(item["id"])
		var combo: Dictionary = item.duplicate(true)
		combo["bonus_reducao"] = int(combo["bonus_reducao"])
		combos.append(combo)

	var crises: Dictionary = {}
	for item in documentos["crises"]:
		if not item is Dictionary:
			return _falhar("Crise deve ser um objeto.")
		for campo in ["id", "titulo", "descricao"]:
			if not item.has(campo) or not _texto(item[campo]):
				return _falhar("Campo de crise inválido: " + campo)
		if crises.has(item["id"]) or not item.has("opcoes") or not item["opcoes"] is Array or item["opcoes"].size() < 2:
			return _falhar("Crise duplicada ou sem opções suficientes: " + item["id"])
		if not item.has("codex") or not item["codex"] is Array:
			return _falhar("Referências de Codex ausentes na crise.")
		for termo in item["codex"]:
			if not termo is String or not codex.has(termo):
				return _falhar("Crise referencia entrada desconhecida no Codex.")
		var opcoes: Array = []
		for opcao in item["opcoes"]:
			if not opcao is Dictionary:
				return _falhar("Opção de crise inválida.")
			if not opcao.has("id") or not _texto(opcao["id"]) or opcao["id"] in opcoes:
				return _falhar("ID de opção de crise inválido ou duplicado.")
			if not opcao.has("texto") or not _texto(opcao["texto"]):
				return _falhar("Texto de opção de crise inválido.")
			if not opcao.has("aprendizado") or not _texto(opcao["aprendizado"]):
				return _falhar("Explicação educativa ausente na opção de crise.")
			if not opcao.has("efeitos") or not opcao["efeitos"] is Dictionary or opcao["efeitos"].is_empty():
				return _falhar("Efeitos de crise inválidos.")
			for metrica in opcao["efeitos"]:
				if metrica not in ["integridade", "disponibilidade", "divida", "reputacao", "energia", "alertas_ignorados"]:
					return _falhar("Métrica de crise desconhecida: " + str(metrica))
				if not _inteiro(opcao["efeitos"][metrica], -1000, 1000):
					return _falhar("Valor de efeito de crise inválido.")
			opcoes.append(opcao["id"])
		var crise: Dictionary = item.duplicate(true)
		for opcao in crise["opcoes"]:
			for metrica in opcao["efeitos"]:
				opcao["efeitos"][metrica] = int(opcao["efeitos"][metrica])
		crises[item["id"]] = crise
	if not crises.has("geral"):
		return _falhar("É necessária uma crise geral para dívida alta.")

	var ameacas: Dictionary = {}
	for item in documentos["ameacas"]:
		if not item is Dictionary:
			return _falhar("Ameaça deve ser um objeto.")
		for campo in ["id", "nome", "alvo", "impact_target", "o_que_faz", "por_que_importa", "crise"]:
			if not item.has(campo) or not _texto(item[campo]):
				return _falhar("Campo de ameaça inválido: " + campo)
		if item["impact_target"] not in ["empresa", "hikari"]:
			return _falhar("Destino do ataque inválido: " + item["id"])
		for campo in ["range_type", "trap_condition"]:
			if not item.has(campo) or not item[campo] is String:
				return _falhar("Campo de ação inimiga ausente ou inválido: " + campo)
		if item["range_type"] not in ["ranged_attack", "virus_dot", "trap_armed", "advance"]:
			return _falhar("Tipo de ação inimiga desconhecido: " + item["range_type"])
		if not item.has("windup_turns") or not _inteiro(item["windup_turns"], 0, 3):
			return _falhar("Preparação da ação inimiga inválida: " + item["id"])
		if item["range_type"] == "trap_armed":
			if item["trap_condition"] not in ["end_turn_without_shift_left", "end_turn_without_defense"]:
				return _falhar("Condição da armadilha inválida: " + item["id"])
			if not item.has("trap_damage") or not _inteiro(item["trap_damage"], 1, 100):
				return _falhar("Dano da armadilha inválido: " + item["id"])
		elif not item["trap_condition"].is_empty():
			return _falhar("Ameaça sem armadilha não pode declarar trap_condition: " + item["id"])
		if item["range_type"] == "virus_dot":
			if not item.has("dot_turns") or not _inteiro(item["dot_turns"], 1, 5):
				return _falhar("Duração do vírus inválida: " + item["id"])
			if not item.has("dot_damage") or not _inteiro(item["dot_damage"], 1, 100):
				return _falhar("Dano periódico do vírus inválido: " + item["id"])
		if ameacas.has(item["id"]) or not item.has("dano") or not _inteiro(item["dano"], 0, 100):
			return _falhar("Ameaça duplicada ou dano inválido.")
		if not item.has("critica") or not item["critica"] is bool or not crises.has(item["crise"]):
			return _falhar("Ameaça tem criticidade ou crise inválida.")
		ameacas[item["id"]] = item.duplicate(true)
		ameacas[item["id"]]["dano"] = int(item["dano"])
		ameacas[item["id"]]["windup_turns"] = int(item["windup_turns"])
		for campo in ["trap_damage", "dot_damage", "dot_turns"]:
			if item.has(campo):
				ameacas[item["id"]][campo] = int(item[campo])

	var atos: Array = []
	var ids_atos: Array = []
	for item in documentos["atos"]:
		if not item is Dictionary:
			return _falhar("Ato deve ser um objeto.")
		for campo in ["id", "nome", "contexto", "fala", "meta"]:
			if not item.has(campo) or not _texto(item[campo]):
				return _falhar("Campo de ato inválido: " + campo)
		if not item.has("aprendizagem") or not item["aprendizagem"] is Dictionary:
			return _falhar("Conteúdo de aprendizagem ausente no ato: " + item["id"])
		var aprendizagem: Dictionary = item["aprendizagem"]
		for campo in ["acao_pratica", "pergunta"]:
			if not aprendizagem.has(campo) or not _texto(aprendizagem[campo]):
				return _falhar("Campo educativo inválido no ato %s: %s" % [item["id"], campo])
		if not aprendizagem.has("opcoes") or not aprendizagem["opcoes"] is Array \
				or aprendizagem["opcoes"].size() != 2:
			return _falhar("Cada ato deve apresentar duas opções de reflexão.")
		var ids_reflexao: Array[String] = []
		var respostas_corretas := 0
		for opcao in aprendizagem["opcoes"]:
			if not opcao is Dictionary:
				return _falhar("Opção de reflexão inválida no ato: " + item["id"])
			for campo in ["id", "texto", "feedback"]:
				if not opcao.has(campo) or not _texto(opcao[campo]):
					return _falhar("Campo inválido na reflexão do ato %s: %s" % [item["id"], campo])
			if opcao["id"] in ids_reflexao or not opcao.has("correta") or not opcao["correta"] is bool:
				return _falhar("Opção de reflexão duplicada ou sem resposta válida.")
			ids_reflexao.append(opcao["id"])
			if opcao["correta"]:
				respostas_corretas += 1
		if respostas_corretas != 1:
			return _falhar("Cada reflexão deve ter exatamente uma resposta recomendada.")
		if item["id"] in ids_atos or not item.has("ameacas") or not item["ameacas"] is Array or item["ameacas"].is_empty():
			return _falhar("Ato duplicado ou sem ameaças: " + item["id"])
		if not item.has("ia") or not item["ia"] is Dictionary:
			return _falhar("Configuração de IA ausente.")
		for campo in ["por_divida", "por_alerta", "maximo"]:
			if not item["ia"].has(campo) or not _inteiro(item["ia"][campo], 0, 10):
				return _falhar("Configuração de IA inválida: " + campo)
		if not item["ia"].has("descricao") or not _texto(item["ia"]["descricao"]):
			return _falhar("Descrição da IA ausente.")
		if item.has("chefe"):
			if not item["chefe"] is Dictionary or not _texto(item["chefe"].get("nome", "")) \
					or not _inteiro(item["chefe"].get("vida", 0), 1, 1000) \
					or not _inteiro(item["chefe"].get("escudo", -1), 0, 100):
				return _falhar("Configuração do chefe inválida: " + item["id"])
		ids_atos.append(item["id"])
		var ato: Dictionary = item.duplicate(true)
		ato["ameacas"] = []
		for id in item["ameacas"]:
			if not id is String or not ameacas.has(id):
				return _falhar("Ato referencia ameaça desconhecida.")
			ato["ameacas"].append(ameacas[id].duplicate(true))
		atos.append(ato)

	var cartas_anteriores := _cartas
	var combos_anteriores := _combos
	var crises_anteriores := _crises
	var atos_anteriores := _atos
	var codex_anterior := _codex
	_cartas = cartas
	_combos = combos
	_crises = crises
	_atos = atos
	_codex = codex
	if not _validar_estado(_estado):
		_cartas = cartas_anteriores
		_combos = combos_anteriores
		_crises = crises_anteriores
		_atos = atos_anteriores
		_codex = codex_anterior
		return _falhar("Os novos dados são incompatíveis com a campanha em andamento.")
	_pronto = true
	print("GameState: %d cartas, %d combos, %d crises e %d atos carregados." % [
		_cartas.size(), _combos.size(), _crises.size(), _atos.size()])
	dados_carregados.emit()
	return OK


func obter_estado() -> Dictionary:
	return _estado.duplicate(true)


func obter_cartas() -> Array:
	return _cartas.values().duplicate(true)


func obter_atos() -> Array:
	return _atos.duplicate(true)


func obter_chefe_atual() -> Dictionary:
	if _estado["duelo"] == null:
		return {}
	return _ato_por_id(_estado["duelo"]["ato_id"]).get("chefe", {}).duplicate(true)


func obter_vida_maxima_inimigo() -> int:
	var chefe := obter_chefe_atual()
	return int(chefe["vida"]) if not chefe.is_empty() else VIDA_INIMIGO


func obter_combos() -> Array:
	return _combos.duplicate(true)


func obter_crise_pendente() -> Dictionary:
	if _duelo_na_fase("crise"):
		return _crises[_estado["duelo"]["crise"]].duplicate(true)
	return {}


func obter_codex() -> Array:
	var entradas: Array = []
	for termo in _estado["codex"]:
		if _codex.has(termo):
			entradas.append(_codex[termo].duplicate(true))
	return entradas


func tem_salvamento() -> bool:
	return FileAccess.file_exists(SAVE_PADRAO) or FileAccess.file_exists(SAVE_ANTIGO)


func nova_campanha() -> void:
	_estado = _estado_inicial()
	_notificar()


func _ato_por_id(id: String) -> Dictionary:
	for ato in _atos:
		if ato["id"] == id:
			return ato
	return {}


func iniciar_proximo_ato() -> Error:
	if not _pronto:
		return _falhar("Os dados ainda não foram carregados.")
	if _estado["duelo"] != null:
		return _falhar("Conclua o ato em andamento.")
	var indice: int = _estado["duelos"].size()
	if indice >= _atos.size():
		return _falhar("Não há outro ato nos dados carregados.")
	var ia: Dictionary = _atos[indice]["ia"]
	_estado["duelo"] = {
		"ato_id": _atos[indice]["id"], "indice": 0, "fase": "acao",
		"integridade": 100, "disponibilidade": 100, "pontos": PONTOS_POR_TURNO,
		"agressividade": mini(int(ia["maximo"]), int(_estado["divida"]) * int(ia["por_divida"]) \
			+ int(_estado["alertas_ignorados"]) * int(ia["por_alerta"])),
		"preparadas": [], "jogadas": [], "cartas_usadas": [],
		"revelada": false, "crise": null, "historico": [],
		"pending_actions": [], "active_viruses": [], "armed_traps": [],
		"advance_pressure": 0, "vida_inimigo": int(_atos[indice].get("chefe", {}).get("vida", VIDA_INIMIGO))
	}
	_estado["duelo"]["mao"] = _sortear_mao(_estado["duelo"])
	_notificar()
	turno_iniciado.emit(1, PONTOS_POR_TURNO)
	return OK


func _duelo_na_fase(fase: String) -> bool:
	return _estado["duelo"] != null and _estado["duelo"]["fase"] == fase


func _sortear_mao(duelo: Dictionary) -> Array:
	var mao: Array = duelo["jogadas"].duplicate()
	var disponiveis: Array = []
	for id in _cartas:
		if id not in duelo["preparadas"] and id not in mao:
			disponiveis.append(id)
	disponiveis.shuffle()
	for tipo in ["prevencao", "defesa"]:
		var ja_tem := false
		for id in mao:
			if _cartas[id]["tipo"] == tipo:
				ja_tem = true
		if ja_tem or mao.size() >= CARTAS_POR_TURNO:
			continue
		for id in disponiveis:
			if _cartas[id]["tipo"] == tipo:
				mao.append(id)
				disponiveis.erase(id)
				break
	while mao.size() < CARTAS_POR_TURNO and not disponiveis.is_empty():
		mao.append(disponiveis.pop_back())
	mao.shuffle()
	return mao


func _ameaca_atual(duelo: Dictionary) -> Dictionary:
	var ato := _ato_por_id(duelo["ato_id"])
	return ato["ameacas"][int(duelo["indice"])]


func _desbloquear(termo: String) -> void:
	if termo not in _estado["codex"]:
		_estado["codex"].append(termo)


func _metricas_veredito(duelo: Dictionary) -> Dictionary:
	return {
		"integridade": int(duelo["integridade"]),
		"energia": int(duelo["pontos"]),
		"divida": int(_estado["divida"])
	}


func _criar_veredito(duelo: Dictionary, antes: Dictionary, etapa: String,
		origem: String, rating: String, summary: String, tip: String) -> Dictionary:
	var depois := _metricas_veredito(duelo)
	var deltas: Dictionary = {}
	for metrica in antes:
		deltas[metrica] = int(depois[metrica]) - int(antes[metrica])
	return {
		"turno": int(duelo["indice"]) + 1, "etapa": etapa, "origem": origem,
		"rating": rating, "deltas": deltas, "summary": summary, "tip": tip
	}


func _veredito_carta(duelo: Dictionary, antes: Dictionary, carta: Dictionary) -> Dictionary:
	var rating := "PRAGMATICA"
	var summary := "A carta consome energia para preparar a defesa deste turno."
	var tip := "Investigue a intenção para escolher uma defesa adequada."
	match carta["tipo"]:
		"prevencao":
			summary = "A prevenção exige energia agora e permanece nos próximos turnos."
			tip = "Combine esta prevenção com uma defesa do mesmo alvo para ampliar a redução."
		"investigacao":
			summary = "A investigação usa energia para revelar a próxima ameaça."
			tip = "Use a informação para escolher uma defesa compatível com o alvo."
		"engenharia":
			if int(_estado["divida"]) < int(antes["divida"]):
				summary = "O mutirão gastou energia para reduzir dívida acumulada."
			else:
				rating = "CUSTOSA"
				summary = "O mutirão consumiu energia, mas não havia dívida para reduzir."
			tip = "Reserve energia para defesas ou use o mutirão quando houver dívida."
		"resposta":
			summary = "A resposta usa energia para reduzir o impacto do próximo ataque."
			tip = "Uma prevenção combinada com defesa pode reduzir mais dano no alvo adequado."
		"defesa":
			summary = "A defesa usa energia e atua se o alvo corresponder à ameaça."
			tip = "Uma prevenção do mesmo alvo pode fortalecer esta defesa em um combo."
	if bool(carta.get("limpa_virus", false)):
		summary = "A investigação limpou infecções ativas antes de causarem novo dano."
		tip = "Use prevenção Shift-Left compatível para interceptar a infecção antes que se instale."
	var veredito := _criar_veredito(duelo, antes, "carta", carta["nome"], rating, summary, tip)
	veredito["aplicacao_real"] = carta["real_world"]
	return veredito


func _veredito_ataque(duelo: Dictionary, antes: Dictionary, evento: Dictionary) -> Dictionary:
	var gasto := 0
	for id in duelo["jogadas"]:
		gasto += int(_cartas[id]["custo"])
	var dano := int(evento["dano"])
	var ameaca_persistente := false
	var interceptou := false
	for acao in evento.get("acoes_inimigas", []):
		interceptou = interceptou or bool(acao.get("interceptada", false))
		ameaca_persistente = ameaca_persistente \
			or (acao["range_type"] == "virus_dot" and bool(acao.get("aplicado", false))) \
			or (acao["range_type"] == "trap_armed" and bool(acao.get("armada", false))) \
			or int(acao.get("windup_turns", 0)) > 0
	var efeitos: Dictionary = evento.get("efeitos_inimigos", {})
	ameaca_persistente = ameaca_persistente \
		or not efeitos.get("virus", []).is_empty() \
		or not efeitos.get("armadilhas", []).is_empty() \
		or not efeitos.get("pending_actions", []).is_empty() \
		or int(efeitos.get("pressao_avanco", 0)) > 0
	var rating := "PRAGMATICA"
	var summary := "A defesa limitou o dano, equilibrando proteção e recursos."
	if ameaca_persistente:
		rating = "ARRISCADA"
		summary = "A ameaça deixou pressão ou um efeito ativo que ainda exige contenção."
	elif dano >= 10 or int(duelo["integridade"]) == 0 or int(_estado["divida"]) > int(antes["divida"]):
		rating = "ARRISCADA"
		summary = "O ataque causou dano elevado, esgotou a integridade ou acrescentou dívida."
	elif dano > 0 and gasto >= 3:
		rating = "CUSTOSA"
		summary = "A defesa consumiu bastante energia e ainda houve dano."
	elif bool(evento.get("neutralizada", false)) and dano == 0:
		rating = "OTIMA"
		summary = "O invasor foi neutralizado antes de executar a ameaça deste turno."
	elif dano == 0 and interceptou:
		rating = "OTIMA"
		summary = "Uma prevenção Shift-Left interceptou a ameaça antes do impacto."
	elif dano == 0 and int(evento["reducao"]) > 0 and (not evento["combos"].is_empty() or gasto <= 2):
		rating = "OTIMA"
		summary = "A defesa evitou o dano com combo ou baixo gasto de energia."
	elif dano == 0:
		summary = "O ataque não causou dano, com %d de energia investida." % gasto
	elif int(evento["reducao"]) == 0:
		summary = "Nenhuma redução se aplicou e o ataque causou %d de dano." % dano
	else:
		summary = "A defesa reduziu o impacto, mas restaram %d de dano." % dano
	var tip := "Guarde energia e combine prevenção e defesa conforme a próxima ameaça."
	if ameaca_persistente:
		if not efeitos.get("virus", []).is_empty():
			tip = "Use Auditoria de alertas para limpar a infecção ou prevenção compatível para interceptá-la."
		elif not efeitos.get("pending_actions", []).is_empty():
			tip = "Prepare Shift-Left para o alvo da ameaça e reduza ou intercepte o projétil antes do impacto."
		elif not efeitos.get("armadilhas", []).is_empty():
			tip = "Prepare Shift-Left com interceptação de armadilhas ou cumpra a condição de defesa."
		else:
			tip = "Use prevenção de capacidade para conter o avanço antes que a pressão complete o ciclo."
	elif dano > 0:
		tip = "Uma resposta ou defesa compatível pode reduzir o dano restante."
		for combo in _combos:
			if _cartas[combo["prevencao"]]["alvo"] == evento["alvo"] and combo["id"] not in evento["combos"]:
				tip = "O combo %s + %s pode reduzir mais dano neste alvo." % [
					_cartas[combo["prevencao"]]["nome"], _cartas[combo["defesa"]]["nome"]]
				break
	var veredito := _criar_veredito(duelo, antes, "ataque", evento["nome"], rating, summary, tip)
	veredito["aplicacao_real"] = str(evento.get("por_que_importa", ""))
	return veredito


func _veredito_crise(duelo: Dictionary, antes: Dictionary, crise: Dictionary,
		efeitos: Dictionary, aplicacao_real: String) -> Dictionary:
	var rating := "PRAGMATICA"
	var summary := "A decisão distribuiu os impactos da crise entre as métricas."
	if int(efeitos.get("integridade", 0)) < 0 or int(efeitos.get("divida", 0)) > 0:
		rating = "ARRISCADA"
		summary = "A decisão causou perda de integridade ou aumentou a dívida."
	elif int(efeitos.get("disponibilidade", 0)) <= -10:
		rating = "CUSTOSA"
		summary = "A contenção reduziu a exposição, mas afetou a disponibilidade."
	var tip := "Compare a perda de disponibilidade com o risco de exposição e dívida da alternativa."
	var veredito := _criar_veredito(duelo, antes, "crise", crise["titulo"], rating, summary, tip)
	veredito["aplicacao_real"] = aplicacao_real
	return veredito


func _preparacao_intercepta(duelo: Dictionary, tipo_acao: String, alvo: String) -> bool:
	for id in duelo["preparadas"]:
		var carta: Dictionary = _cartas[id]
		if carta.get("alvo", "") != alvo:
			continue
		var intercepta: Array = carta.get("intercepts", [])
		if tipo_acao in intercepta or "all" in intercepta:
			return true
	return false


func _reducao_para_alvo(duelo: Dictionary, alvo: String) -> int:
	var reducao := 0
	for id in duelo["preparadas"]:
		var prevencao: Dictionary = _cartas[id]
		if prevencao.get("alvo", "") == alvo:
			reducao += int(prevencao.get("reducao", 0))
	for id in duelo["jogadas"]:
		var carta: Dictionary = _cartas[id]
		if carta["tipo"] == "defesa" and carta.get("alvo", "") == alvo:
			reducao += int(carta["reducao"])
		elif carta["tipo"] == "resposta":
			reducao += int(carta["reducao"])
	for combo in _combos:
		if combo["prevencao"] in duelo["preparadas"] and combo["defesa"] in duelo["jogadas"]:
			if _cartas[combo["prevencao"]].get("alvo", "") == alvo:
				reducao += int(combo["bonus_reducao"])
	return reducao


func _defesa_para_alvo(duelo: Dictionary, alvo: String) -> bool:
	for id in duelo["preparadas"]:
		if _cartas[id].get("alvo", "") == alvo:
			return true
	for id in duelo["jogadas"]:
		var carta: Dictionary = _cartas[id]
		if carta["tipo"] == "resposta" or (carta["tipo"] == "defesa" and carta.get("alvo", "") == alvo):
			return true
	return false


func _acao_visual(tipo: String, ameaca_id: String, nome: String, alvo: String,
		dano: int, interceptada: bool = false, extra: Dictionary = {}) -> Dictionary:
	var acao := {
		"range_type": tipo, "ameaca": ameaca_id, "nome": nome, "alvo": alvo,
		"dano": dano, "interceptada": interceptada
	}
	for chave in extra:
		acao[chave] = extra[chave]
	return acao


func _impactar_ameaca(duelo: Dictionary, dano_bruto: int, alvo: String,
		tipo: String, ameaca_id: String, nome: String) -> Dictionary:
	var interceptada := _preparacao_intercepta(duelo, tipo, alvo)
	var reducao := _reducao_para_alvo(duelo, alvo)
	var dano := 0
	if not interceptada:
		dano = mini(int(duelo["integridade"]), maxi(0, dano_bruto - reducao))
		duelo["integridade"] = int(duelo["integridade"]) - dano
	return _acao_visual(tipo, ameaca_id, nome, alvo, dano, interceptada,
		{"dano_bruto": dano_bruto, "reducao": mini(dano_bruto, reducao)})


func _condicao_armadilha(campo: Dictionary, duelo: Dictionary) -> bool:
	if campo["trap_condition"] == "end_turn_without_shift_left":
		for id in duelo["preparadas"]:
			if _cartas[id].get("alvo", "") == campo["alvo"]:
				return false
		return true
	if campo["trap_condition"] == "end_turn_without_defense":
		return not _defesa_para_alvo(duelo, campo["alvo"])
	return false


func _status_inimigo(duelo: Dictionary) -> Dictionary:
	return {
		"virus": duelo.get("active_viruses", []).duplicate(true),
		"armadilhas": duelo.get("armed_traps", []).duplicate(true),
		"pending_actions": duelo.get("pending_actions", []).duplicate(true),
		"pressao_avanco": int(duelo.get("advance_pressure", 0))
	}


func _dano_carta(carta: Dictionary, duelo: Dictionary) -> int:
	var dano := int(carta.get("reducao", 0))
	if carta["tipo"] == "investigacao":
		var util: bool = not duelo["revelada"] \
			or (carta["efeito"] == "investigar_alertas" and int(_estado["alertas_ignorados"]) > 0) \
			or (bool(carta.get("limpa_virus", false)) and not duelo["active_viruses"].is_empty())
		dano = DANO_UTILITARIO if util else 0
	elif carta["tipo"] == "engenharia":
		dano = DANO_UTILITARIO if int(_estado["divida"]) > 0 else 0
	var chefe: Dictionary = _ato_por_id(duelo["ato_id"]).get("chefe", {})
	if not chefe.is_empty() and duelo["preparadas"].is_empty() and carta["tipo"] != "prevencao":
		dano = maxi(0, dano - int(chefe["escudo"]))
	return dano


func obter_dano_carta(id: String) -> int:
	if not _duelo_na_fase("acao"):
		return 0
	return _dano_carta(_cartas[id], _estado["duelo"])


func jogar_carta(id: String) -> Error:
	if not _duelo_na_fase("acao"):
		return _falhar("Não é possível jogar carta nesta fase.")
	if not _cartas.has(id):
		return _falhar("Carta desconhecida: " + id)
	var duelo: Dictionary = _estado["duelo"]
	if id not in duelo["mao"]:
		return _falhar("Esta carta não está na mão deste turno.")
	var carta: Dictionary = _cartas[id]
	if id in duelo["jogadas"] or id in duelo["preparadas"]:
		return _falhar("Carta já utilizada neste turno ou preparada.")
	if int(carta["custo"]) > int(duelo["pontos"]):
		return _falhar("Pontos insuficientes.")
	var antes := _metricas_veredito(duelo)
	var dano := mini(_dano_carta(carta, duelo), int(duelo["vida_inimigo"]))
	duelo["vida_inimigo"] = int(duelo["vida_inimigo"]) - dano
	duelo["pontos"] = int(duelo["pontos"]) - int(carta["custo"])
	duelo["jogadas"].append(id)
	if id not in duelo["cartas_usadas"]:
		duelo["cartas_usadas"].append(id)
	if carta["tipo"] == "prevencao":
		duelo["preparadas"].append(id)
		_desbloquear("shift_left")
	elif carta["tipo"] == "resposta":
		_desbloquear("resposta")
	elif carta["tipo"] == "engenharia":
		_estado["divida"] = maxi(0, int(_estado["divida"]) - 1)
		_desbloquear("divida")
	elif carta["tipo"] == "investigacao":
		duelo["revelada"] = true
		_desbloquear("telemetria")
		if carta["efeito"] == "investigar_alertas":
			_estado["alertas_ignorados"] = maxi(0, int(_estado["alertas_ignorados"]) - 1)
		if bool(carta.get("limpa_virus", false)):
			duelo["active_viruses"].clear()
			efeitos_inimigos_alterados.emit(_status_inimigo(duelo))
	for termo in carta["codex"]:
		_desbloquear(termo)
	var verdict := _veredito_carta(duelo, antes, carta)
	if not duelo.has("vereditos_pendentes"):
		duelo["vereditos_pendentes"] = []
	duelo["vereditos_pendentes"].append(verdict)
	carta_lancada.emit(id, dano, int(duelo["vida_inimigo"]))
	if int(duelo["vida_inimigo"]) > 0:
		_notificar()
	if carta["tipo"] == "investigacao":
		intencao_revelada.emit(_ameaca_atual(duelo).duplicate(true))
	turn_verdict_ready.emit(verdict.duplicate(true))
	if int(duelo["vida_inimigo"]) == 0:
		return _resolver_ataque(true)
	return OK


func resolver_ataque() -> Error:
	return _resolver_ataque(false)


func _resolver_ataque(neutralizada: bool) -> Error:
	if not _duelo_na_fase("acao"):
		return _falhar("Não há ataque para resolver nesta fase.")
	var duelo: Dictionary = _estado["duelo"]
	var ameaca := _ameaca_atual(duelo)
	var antes := _metricas_veredito(duelo)
	var reducao := _reducao_para_alvo(duelo, ameaca["alvo"])
	var defesa_ativa := _defesa_para_alvo(duelo, ameaca["alvo"])
	var combos: Array = []
	for combo in _combos:
		if combo["prevencao"] in duelo["preparadas"] and combo["defesa"] in duelo["jogadas"]:
			if _cartas[combo["prevencao"]]["alvo"] == ameaca["alvo"]:
				combos.append(combo["id"])
	var dano_bruto := int(ameaca["dano"]) + int(duelo["agressividade"])
	var dano := 0
	var acoes: Array = []
	var efeito_critico := false
	var ataque_critico_pendente := false

	var pendentes: Array = []
	for pendente in duelo.get("pending_actions", []):
		var restante := int(pendente["restante"]) - 1
		if restante > 0:
			pendente["restante"] = restante
			pendentes.append(pendente)
			acoes.append(_acao_visual("ranged_attack", pendente["ameaca"], pendente["nome"],
				pendente["destino"], 0, false, {"windup_turns": restante}))
			continue
		var impacto := _impactar_ameaca(duelo, int(pendente["dano_bruto"]), pendente["alvo"],
			"ranged_attack", pendente["ameaca"], pendente["nome"])
		impacto["destino"] = pendente["destino"]
		acoes.append(impacto)
		dano += int(impacto["dano"])
		if bool(pendente.get("critica", false)) and int(impacto["dano"]) > 0:
			ataque_critico_pendente = true
	duelo["pending_actions"] = pendentes

	var virus_restantes: Array = []
	for virus in duelo.get("active_viruses", []):
		if _preparacao_intercepta(duelo, "virus_dot", virus["alvo"]):
			acoes.append(_acao_visual("virus_dot", virus["ameaca"], virus["nome"],
				virus["destino"], 0, true, {"limpo": true, "turnos": int(virus["restantes"])}))
			continue
		var tick := _impactar_ameaca(duelo, int(virus["dano"]), virus["alvo"],
			"virus_dot", virus["ameaca"], virus["nome"])
		tick["destino"] = virus["destino"]
		tick["turnos"] = int(virus["restantes"]) - 1
		acoes.append(tick)
		dano += int(tick["dano"])
		virus["restantes"] = int(virus["restantes"]) - 1
		if int(virus["restantes"]) > 0:
			virus_restantes.append(virus)
	duelo["active_viruses"] = virus_restantes

	var armadilhas_restantes: Array = []
	for armadilha in duelo.get("armed_traps", []):
		if _preparacao_intercepta(duelo, "trap_armed", armadilha["alvo"]):
			acoes.append(_acao_visual("trap_armed", armadilha["ameaca"], armadilha["nome"],
				armadilha["destino"], 0, true, {"desarmada": true}))
		elif _condicao_armadilha(armadilha, duelo):
			var detonacao_armada := _impactar_ameaca(duelo, int(armadilha["dano_bruto"]),
				armadilha["alvo"], "trap_armed", armadilha["ameaca"], armadilha["nome"])
			detonacao_armada["destino"] = armadilha["destino"]
			detonacao_armada["detonada"] = true
			acoes.append(detonacao_armada)
			dano += int(detonacao_armada["dano"])
		else:
			armadilha["armada"] = true
			armadilhas_restantes.append(armadilha)
	duelo["armed_traps"] = armadilhas_restantes

	match ("neutralizada" if neutralizada else ameaca["range_type"]):
		"ranged_attack":
			if _preparacao_intercepta(duelo, "ranged_attack", ameaca["alvo"]):
				acoes.append(_acao_visual("ranged_attack", ameaca["id"], ameaca["nome"],
					ameaca["impact_target"], 0, true))
			elif int(ameaca["windup_turns"]) > 0:
				duelo["pending_actions"].append({
					"tipo": "ranged_attack", "ameaca": ameaca["id"], "nome": ameaca["nome"],
					"alvo": ameaca["alvo"], "destino": ameaca["impact_target"],
					"dano_bruto": dano_bruto, "restante": int(ameaca["windup_turns"]),
					"critica": bool(ameaca["critica"])
				})
				acoes.append(_acao_visual("ranged_attack", ameaca["id"], ameaca["nome"],
					ameaca["impact_target"], 0, false,
					{"windup_turns": int(ameaca["windup_turns"])}))
			else:
				var disparo := _impactar_ameaca(duelo, dano_bruto, ameaca["alvo"],
					"ranged_attack", ameaca["id"], ameaca["nome"])
				disparo["destino"] = ameaca["impact_target"]
				acoes.append(disparo)
				dano += int(disparo["dano"])
		"virus_dot":
			if _preparacao_intercepta(duelo, "virus_dot", ameaca["alvo"]):
				acoes.append(_acao_visual("virus_dot", ameaca["id"], ameaca["nome"],
					ameaca["impact_target"], 0, true, {"limpo": true}))
			else:
				var virus := {
					"ameaca": ameaca["id"], "nome": ameaca["nome"], "alvo": ameaca["alvo"],
					"destino": ameaca["impact_target"], "dano": int(ameaca["dot_damage"]),
					"restantes": int(ameaca["dot_turns"])
				}
				duelo["active_viruses"].append(virus)
				acoes.append(_acao_visual("virus_dot", ameaca["id"], ameaca["nome"],
					ameaca["impact_target"], 0, false,
					{"aplicado": true, "turnos": int(ameaca["dot_turns"])}))
				efeito_critico = true
		"trap_armed":
			if _preparacao_intercepta(duelo, "trap_armed", ameaca["alvo"]):
				acoes.append(_acao_visual("trap_armed", ameaca["id"], ameaca["nome"],
					ameaca["impact_target"], 0, true, {"desarmada": true}))
			else:
				var armadilha := {
					"ameaca": ameaca["id"], "nome": ameaca["nome"], "alvo": ameaca["alvo"],
					"destino": ameaca["impact_target"], "dano_bruto": int(ameaca["trap_damage"]),
					"trap_condition": ameaca["trap_condition"], "armada": true
				}
				if _condicao_armadilha(ameaca, duelo):
					var detonacao_nova := _impactar_ameaca(duelo, int(ameaca["trap_damage"]),
						ameaca["alvo"], "trap_armed", ameaca["id"], ameaca["nome"])
					detonacao_nova["destino"] = ameaca["impact_target"]
					detonacao_nova["detonada"] = true
					acoes.append(detonacao_nova)
					dano += int(detonacao_nova["dano"])
				else:
					duelo["armed_traps"].append(armadilha)
					acoes.append(_acao_visual("trap_armed", ameaca["id"], ameaca["nome"],
						ameaca["impact_target"], 0, false, {"armada": true,
							"trap_condition": ameaca["trap_condition"]}))
				efeito_critico = true
		"advance":
			if _preparacao_intercepta(duelo, "advance", ameaca["alvo"]):
				duelo["advance_pressure"] = 0
				acoes.append(_acao_visual("advance", ameaca["id"], ameaca["nome"],
					ameaca["impact_target"], 0, true, {"pressao_avanco": 0}))
			else:
				duelo["advance_pressure"] = int(duelo.get("advance_pressure", 0)) + 1
				var dano_avanco := 0
				if int(duelo["advance_pressure"]) >= 3:
					duelo["advance_pressure"] = 0
					var impacto_avanco := _impactar_ameaca(duelo, maxi(1, ceili(float(dano_bruto) / 3.0)),
						ameaca["alvo"], "advance", ameaca["id"], ameaca["nome"])
					impacto_avanco["destino"] = ameaca["impact_target"]
					acoes.append(impacto_avanco)
					dano_avanco = int(impacto_avanco["dano"])
				else:
					acoes.append(_acao_visual("advance", ameaca["id"], ameaca["nome"],
						ameaca["impact_target"], 0, false,
						{"pressao_avanco": int(duelo["advance_pressure"])}))
				dano += dano_avanco

	duelo["advance_pressure"] = int(duelo.get("advance_pressure", 0))
	if dano >= 10:
		_estado["divida"] = int(_estado["divida"]) + 1
	if dano > 0 and not defesa_ativa:
		_estado["alertas_ignorados"] = int(_estado["alertas_ignorados"]) + 1
		_desbloquear("alertas")
	var evento := {
		"ameaca": ameaca["id"], "nome": ameaca["nome"], "alvo": ameaca["alvo"],
		"por_que_importa": ameaca["por_que_importa"],
		"dano_bruto": 0 if neutralizada else dano_bruto,
		"reducao": 0 if neutralizada else mini(dano_bruto, reducao),
		"dano": dano, "combos": combos, "crise": null, "acoes_inimigas": acoes,
		"neutralizada": neutralizada,
		"efeitos_inimigos": _status_inimigo(duelo),
		"vereditos": duelo.get("vereditos_pendentes", []).duplicate(true)
	}
	var verdict := _veredito_ataque(duelo, antes, evento)
	evento["vereditos"].append(verdict)
	duelo.erase("vereditos_pendentes")
	duelo["historico"].append(evento)
	if int(_estado["divida"]) > 0:
		_desbloquear("divida")
	if ameaca["alvo"] == "escala":
		_desbloquear("resiliencia")
	if (not neutralizada and ameaca["critica"] and (dano > 0 or efeito_critico)) or ataque_critico_pendente \
			or int(_estado["divida"]) >= LIMIAR_DIVIDA:
		duelo["fase"] = "crise"
		duelo["crise"] = ameaca["crise"]
		_desbloquear("tradeoff")
	else:
		_avancar(duelo)
	_notificar()
	for acao in acoes:
		inimigo_acao_visualizada.emit(acao.duplicate(true))
	efeitos_inimigos_alterados.emit(_status_inimigo(duelo))
	ataque_resolvido.emit(evento.duplicate(true))
	turn_verdict_ready.emit(verdict.duplicate(true))
	for id in combos:
		for combo in _combos:
			if combo["id"] == id:
				combo_ativado.emit(combo.duplicate(true))
	turno_encerrado.emit(evento.duplicate(true))
	if duelo["fase"] == "crise":
		crise_iniciada.emit(_crises[duelo["crise"]].duplicate(true))
	elif duelo["fase"] == "acao":
		turno_iniciado.emit(int(duelo["indice"]) + 1, int(duelo["pontos"]))
	return OK


func resolver_crise(id_opcao: String) -> Error:
	if not _duelo_na_fase("crise"):
		return _falhar("Não há crise aguardando decisão.")
	var duelo: Dictionary = _estado["duelo"]
	var crise: Dictionary = _crises[duelo["crise"]]
	var escolhida: Dictionary = {}
	for opcao in crise["opcoes"]:
		if opcao["id"] == id_opcao:
			escolhida = opcao
			break
	if escolhida.is_empty():
		return _falhar("Opção de crise desconhecida.")
	var antes := _metricas_veredito(duelo)
	var efeitos: Dictionary = {}
	var ajuste_energia := int(escolhida["efeitos"].get("energia", 0))
	for metrica in escolhida["efeitos"]:
		if metrica == "energia":
			continue
		var destino: Dictionary = _estado if metrica in ["divida", "reputacao", "alertas_ignorados"] else duelo
		var anterior := int(destino[metrica])
		var valor := maxi(0, anterior + int(escolhida["efeitos"][metrica]))
		if metrica not in ["divida", "alertas_ignorados"]:
			valor = mini(100, valor)
		destino[metrica] = valor
		efeitos[metrica] = valor - anterior
	for termo in crise["codex"]:
		_desbloquear(termo)
	if int(_estado["divida"]) > 0:
		_desbloquear("divida")
	if int(_estado["alertas_ignorados"]) > 0:
		_desbloquear("alertas")
	var evento: Dictionary = duelo["historico"][-1]
	var turno := int(duelo["indice"]) + 1
	duelo["crise"] = null
	_avancar(duelo, ajuste_energia)
	antes["energia"] = PONTOS_POR_TURNO if duelo["fase"] == "acao" else 0
	efeitos["energia"] = int(duelo["pontos"]) - int(antes["energia"])
	evento["crise"] = {
		"titulo": crise["titulo"], "escolha": escolhida["id"],
		"texto": escolhida["texto"], "aprendizado": escolhida["aprendizado"],
		"efeitos": efeitos
	}
	var verdict := _veredito_crise(duelo, antes, crise, efeitos, escolhida["aprendizado"])
	verdict["turno"] = turno
	if not evento.has("vereditos"):
		evento["vereditos"] = []
	evento["vereditos"].append(verdict)
	_notificar()
	turn_verdict_ready.emit(verdict.duplicate(true))
	if duelo["fase"] == "acao":
		turno_iniciado.emit(int(duelo["indice"]) + 1, int(duelo["pontos"]))
	return OK


func _avancar(duelo: Dictionary, ajuste_energia: int = 0) -> void:
	duelo["indice"] = int(duelo["indice"]) + 1
	duelo["jogadas"] = []
	duelo["revelada"] = false
	var ato := _ato_por_id(duelo["ato_id"])
	var chefe: Dictionary = ato.get("chefe", {})
	var chefe_derrotado := not chefe.is_empty() and int(duelo["vida_inimigo"]) == 0
	if int(duelo["integridade"]) == 0 or int(duelo["indice"]) == ato["ameacas"].size() or chefe_derrotado:
		duelo["fase"] = "finalizado"
		duelo["pontos"] = 0
		if chefe.is_empty():
			duelo["vida_inimigo"] = 0
		duelo["mao"] = []
	else:
		duelo["fase"] = "acao"
		duelo["pontos"] = clampi(PONTOS_POR_TURNO + ajuste_energia, 0, PONTOS_POR_TURNO)
		if chefe.is_empty():
			duelo["vida_inimigo"] = VIDA_INIMIGO
		duelo["mao"] = _sortear_mao(duelo)


func concluir_ato() -> Error:
	if not _duelo_na_fase("finalizado"):
		return _falhar("O ato ainda não terminou.")
	var resumo: Dictionary = _estado["duelo"].duplicate(true)
	resumo["divida_ao_final"] = _estado["divida"]
	resumo["alertas_ao_final"] = _estado["alertas_ignorados"]
	resumo["reputacao_ao_final"] = _estado["reputacao"]
	_estado["duelos"].append(resumo)
	_estado["duelo"] = null
	_notificar()
	var relatorio := _criar_post_mortem(resumo)
	ato_encerrado.emit(relatorio.duplicate(true))
	post_mortem_disponivel.emit(relatorio)
	if _estado["duelos"].size() == _atos.size():
		campanha_encerrada.emit(_final_campanha())
	return OK


func _final_campanha() -> Dictionary:
	var perdas := 0
	for duelo in _estado["duelos"]:
		if int(duelo["integridade"]) == 0:
			perdas += 1
	var final := "Defesa sólida: Hikari fortaleceu os serviços e protegeu a confiança das pessoas."
	var ultimo: Dictionary = _estado["duelos"][-1]
	var chefe: Dictionary = _ato_por_id(ultimo["ato_id"]).get("chefe", {})
	var venceu := not chefe.is_empty() and int(ultimo["vida_inimigo"]) <= 0 \
		and int(ultimo["integridade"]) > 0
	if not venceu and not chefe.is_empty() and int(ultimo["vida_inimigo"]) > 0:
		final = "Nexo resistiu: a equipe precisa reconstruir suas defesas antes que a Sombra volte a avançar."
	elif not venceu:
		final = "A defesa não resistiu ao confronto final: a equipe precisará reconstruir os serviços e se preparar para uma nova tentativa."
	elif perdas > 0 or int(_estado["divida"]) >= 8:
		final = "Incidente grave: a equipe precisará reconstruir serviços e enfrentar as cicatrizes acumuladas."
	elif int(_estado["divida"]) >= 4 or int(_estado["reputacao"]) < 75:
		final = "Vitória com desgaste: os serviços resistiram, mas a equipe ainda enfrenta custos e riscos."
	return {"texto": final, "divida": _estado["divida"], "alertas": _estado["alertas_ignorados"],
		"reputacao": _estado["reputacao"], "duelos": _estado["duelos"].size(), "vitoria": venceu}


func reabrir_post_mortem(indice: int) -> Error:
	if indice < 0 or indice >= _estado["duelos"].size():
		return _falhar("Post-mortem não encontrado.")
	post_mortem_disponivel.emit(_criar_post_mortem(_estado["duelos"][indice]))
	return OK


func _criar_aprendizado(resumo: Dictionary, falhas: Array) -> Dictionary:
	var acerto := ""
	var ponto_atencao := ""
	var maior_risco := 0
	for evento in resumo["historico"]:
		for veredito in evento.get("vereditos", []):
			if acerto.is_empty() and veredito["rating"] == "OTIMA":
				acerto = veredito["summary"]
			var risco := 2 if veredito["rating"] == "ARRISCADA" else (
				1 if veredito["rating"] == "CUSTOSA" else 0)
			if risco > maior_risco:
				maior_risco = risco
				ponto_atencao = "%s %s" % [veredito["summary"], veredito["tip"]]
		if acerto.is_empty() and int(evento["dano"]) == 0:
			acerto = "%s não causou dano imediato; confira se ficaram efeitos ativos." % evento["nome"]
	if acerto.is_empty():
		acerto = "Você concluiu a missão e está usando o registro para revisar decisões; isso cria uma base para melhorar."
	if ponto_atencao.is_empty():
		if not falhas.is_empty():
			var principal: Dictionary = falhas[0]
			ponto_atencao = "Maior dano registrado: %s (%d). Releia a ameaça e verifique qual controle poderia reduzir sua exposição." % [
				str(principal["origem"]).capitalize(), int(principal["dano"])]
		else:
			ponto_atencao = "Não houve dano registrado. Continue monitorando efeitos persistentes e valide a recuperação."
	var ato := _ato_por_id(resumo["ato_id"])
	var plano: Dictionary = ato["aprendizagem"]
	return {
		"acerto": acerto, "ponto_atencao": ponto_atencao,
		"acao_pratica": plano["acao_pratica"], "pergunta": plano["pergunta"],
		"opcoes": plano["opcoes"].duplicate(true)
	}


func _criar_post_mortem(resumo: Dictionary) -> Dictionary:
	var danos: Dictionary = {}
	var decisoes: Array = []
	for evento in resumo["historico"]:
		var alvo: String = evento["alvo"]
		danos[alvo] = int(danos.get(alvo, 0)) + int(evento["dano"])
		if evento["crise"] != null:
			var crise: Dictionary = evento["crise"]
			danos[alvo] += maxi(0, -int(crise["efeitos"].get("integridade", 0)))
			decisoes.append(crise.duplicate(true))
	var falhas: Array = []
	for alvo in danos:
		falhas.append({"origem": alvo, "dano": danos[alvo]})
	falhas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["dano"] == b["dano"]:
			return a["origem"] < b["origem"]
		return a["dano"] > b["dano"])
	var campanha_final: Dictionary = _final_campanha() if _estado["duelos"].size() == _atos.size() else {}
	var trofeu_conquistado := not campanha_final.is_empty() and bool(campanha_final["vitoria"]) \
		and resumo["ato_id"] == _estado["duelos"][-1]["ato_id"]
	return {
		"ato_id": resumo["ato_id"], "nome": _ato_por_id(resumo["ato_id"])["nome"],
		"turnos": resumo["historico"].size(), "integridade": resumo["integridade"],
		"disponibilidade": resumo["disponibilidade"], "falhas": falhas,
		"eventos": resumo["historico"].duplicate(true),
		"cartas_usadas": resumo["cartas_usadas"].duplicate(),
		"decisoes": decisoes, "divida": resumo["divida_ao_final"],
		"alertas": resumo["alertas_ao_final"], "reputacao": resumo["reputacao_ao_final"],
		"meta": _ato_por_id(resumo["ato_id"])["meta"],
		"aprendizado": _criar_aprendizado(resumo, falhas),
		"tem_proximo_ato": _estado["duelo"] == null and _estado["duelos"].size() < _atos.size(),
		"final_campanha": campanha_final, "trofeu_conquistado": trofeu_conquistado
	}


func _validar_duelo(duelo: Variant, arquivado: bool) -> bool:
	if not duelo is Dictionary:
		return false
	for chave in ["ato_id", "indice", "fase", "integridade", "disponibilidade", "pontos",
			"agressividade", "preparadas", "jogadas", "cartas_usadas", "revelada", "crise", "historico"]:
		if not duelo.has(chave):
			return false
	if not _texto(duelo["ato_id"]):
		return false
	var ato := _ato_por_id(duelo["ato_id"])
	if ato.is_empty() or duelo["fase"] not in ["acao", "crise", "finalizado"]:
		return false
	if arquivado and duelo["fase"] != "finalizado":
		return false
	if not _inteiro(duelo["indice"], 0, ato["ameacas"].size()):
		return false
	for chave in ["integridade", "disponibilidade"]:
		if not _inteiro(duelo[chave], 0, 100):
			return false
	if not _inteiro(duelo["pontos"], 0, PONTOS_POR_TURNO) or not _inteiro(duelo["agressividade"], 0, 10):
		return false
	var chefe: Dictionary = ato.get("chefe", {})
	var vida_maxima := int(chefe.get("vida", VIDA_INIMIGO))
	if duelo.has("vida_inimigo") and (not _inteiro(duelo["vida_inimigo"], 0, vida_maxima)
			or (duelo["fase"] == "acao" and int(duelo["vida_inimigo"]) == 0)):
		return false
	if duelo.has("advance_pressure") and not _inteiro(duelo["advance_pressure"], 0, 2):
		return false
	for chave in ["pending_actions", "active_viruses", "armed_traps"]:
		if not duelo.has(chave):
			continue
		if not duelo[chave] is Array:
			return false
		for efeito in duelo[chave]:
			if not efeito is Dictionary or not _texto(efeito.get("ameaca", "")) \
					or not _texto(efeito.get("alvo", "")) or not _texto(efeito.get("destino", "")):
				return false
			if efeito["destino"] not in ["empresa", "hikari"]:
				return false
			if chave == "pending_actions":
				if not _inteiro(efeito.get("restante", -1), 1, 3) \
						or not _inteiro(efeito.get("dano_bruto", -1), 0, 110):
					return false
			elif chave == "active_viruses":
				if not _inteiro(efeito.get("restantes", -1), 1, 5) \
						or not _inteiro(efeito.get("dano", -1), 1, 100):
					return false
			elif not _inteiro(efeito.get("dano_bruto", -1), 0, 110) \
					or not _texto(efeito.get("trap_condition", "")):
				return false
	for chave in ["preparadas", "jogadas", "cartas_usadas"]:
		if not duelo[chave] is Array:
			return false
		var ids: Array = []
		for id in duelo[chave]:
			if not id is String or not _cartas.has(id) or id in ids:
				return false
			if chave == "preparadas" and _cartas[id]["tipo"] != "prevencao":
				return false
			ids.append(id)
	if duelo.has("mao"):
		if not duelo["mao"] is Array or duelo["mao"].size() != (0 if duelo["fase"] == "finalizado" else CARTAS_POR_TURNO):
			return false
		var ids_mao: Array = []
		for id in duelo["mao"]:
			if not id is String or not _cartas.has(id) or id in ids_mao:
				return false
			ids_mao.append(id)
		for id in duelo["jogadas"]:
			if id not in ids_mao and duelo["fase"] != "finalizado":
				return false
	if not duelo["revelada"] is bool or not duelo["historico"] is Array:
		return false
	if duelo.has("vereditos_pendentes"):
		if not duelo["vereditos_pendentes"] is Array or duelo["fase"] != "acao":
			return false
		for verdict in duelo["vereditos_pendentes"]:
			if not _validar_veredito(verdict) or verdict["etapa"] != "carta":
				return false
	var indice := int(duelo["indice"])
	if duelo["historico"].size() != indice + (1 if duelo["fase"] == "crise" else 0):
		return false
	for evento in duelo["historico"]:
		if not evento is Dictionary:
			return false
		for chave in ["ameaca", "nome", "alvo", "dano_bruto", "reducao", "dano", "combos", "crise"]:
			if not evento.has(chave):
				return false
		if not _texto(evento["ameaca"]) or not _texto(evento["nome"]) or not _texto(evento["alvo"]):
			return false
		if evento.has("por_que_importa") and not _texto(evento["por_que_importa"]):
			return false
		if not _inteiro(evento["dano"], 0, 100) or not _inteiro(evento["dano_bruto"], 0, 110) \
				or not _inteiro(evento["reducao"], 0, 110) or not evento["combos"] is Array:
			return false
		for combo in evento["combos"]:
			if not combo is String:
				return false
		if evento.has("acoes_inimigas"):
			if not evento["acoes_inimigas"] is Array:
				return false
			for acao in evento["acoes_inimigas"]:
				if not acao is Dictionary or acao.get("range_type", "") not in [
						"ranged_attack", "virus_dot", "trap_armed", "advance"]:
					return false
				if not _inteiro(acao.get("dano", -1), 0, 100) \
						or acao.get("destino", acao.get("alvo", "")) not in ["empresa", "hikari"]:
					return false
		if evento.has("efeitos_inimigos") and not evento["efeitos_inimigos"] is Dictionary:
			return false
		if evento.has("neutralizada") and not evento["neutralizada"] is bool:
			return false
		if evento.has("vereditos"):
			if not evento["vereditos"] is Array:
				return false
			for verdict in evento["vereditos"]:
				if not _validar_veredito(verdict):
					return false
		if evento["crise"] != null and not _validar_crise_registrada(evento["crise"]):
			return false
	if duelo["fase"] == "crise":
		if indice >= ato["ameacas"].size() or not duelo["crise"] is String or not _crises.has(duelo["crise"]):
			return false
		if duelo["historico"][-1]["crise"] != null:
			return false
	elif duelo["crise"] != null:
		return false
	if duelo["fase"] == "acao" and (indice >= ato["ameacas"].size() or int(duelo["integridade"]) == 0):
		return false
	if duelo["fase"] == "finalizado" and indice < ato["ameacas"].size() and int(duelo["integridade"]) != 0 \
			and (chefe.is_empty() or int(duelo.get("vida_inimigo", vida_maxima)) != 0):
		return false
	if arquivado:
		for chave in ["divida_ao_final", "alertas_ao_final"]:
			if not duelo.has(chave) or not _inteiro(duelo[chave], 0, 1000000):
				return false
		if not duelo.has("reputacao_ao_final") or not _inteiro(duelo["reputacao_ao_final"], 0, 100):
			return false
	return true


func _validar_veredito(verdict: Variant) -> bool:
	if not verdict is Dictionary:
		return false
	for chave in ["turno", "etapa", "origem", "rating", "deltas", "summary", "tip"]:
		if not verdict.has(chave):
			return false
	if not _inteiro(verdict["turno"], 1, 1000000) or verdict["etapa"] not in ["carta", "ataque", "crise"]:
		return false
	if verdict["rating"] not in ["OTIMA", "PRAGMATICA", "ARRISCADA", "CUSTOSA"]:
		return false
	if not _texto(verdict["origem"]) or not _texto(verdict["summary"]) or not _texto(verdict["tip"]):
		return false
	if verdict.has("aplicacao_real") and not _texto(verdict["aplicacao_real"]):
		return false
	if not verdict["deltas"] is Dictionary:
		return false
	for chave in ["integridade", "energia", "divida"]:
		if not verdict["deltas"].has(chave) or not _inteiro(verdict["deltas"][chave], -1000000, 1000000):
			return false
	return true


func _validar_crise_registrada(crise: Variant) -> bool:
	if not crise is Dictionary:
		return false
	for chave in ["titulo", "escolha", "texto"]:
		if not crise.has(chave) or not _texto(crise[chave]):
			return false
	if crise.has("aprendizado") and not _texto(crise["aprendizado"]):
		return false
	if not crise.has("efeitos") or not crise["efeitos"] is Dictionary:
		return false
	for metrica in crise["efeitos"]:
		if metrica not in ["integridade", "disponibilidade", "divida", "reputacao", "energia", "alertas_ignorados"]:
			return false
		if not _inteiro(crise["efeitos"][metrica], -1000, 1000):
			return false
	return true


func _normalizar_estado(estado: Dictionary) -> void:
	for chave in ["divida", "alertas_ignorados", "reputacao"]:
		estado[chave] = int(estado[chave])
	var duelos: Array = estado["duelos"].duplicate()
	if estado["duelo"] != null:
		duelos.append(estado["duelo"])
	for duelo in duelos:
		duelo["pending_actions"] = duelo.get("pending_actions", []).duplicate(true)
		duelo["active_viruses"] = duelo.get("active_viruses", []).duplicate(true)
		duelo["armed_traps"] = duelo.get("armed_traps", []).duplicate(true)
		duelo["advance_pressure"] = int(duelo.get("advance_pressure", 0))
		var vida_maxima := int(_ato_por_id(duelo["ato_id"]).get("chefe", {}).get("vida", VIDA_INIMIGO))
		duelo["vida_inimigo"] = int(duelo.get("vida_inimigo",
			0 if duelo["fase"] == "finalizado" else vida_maxima))
		if not duelo.has("mao"):
			duelo["mao"] = [] if duelo["fase"] == "finalizado" else _sortear_mao(duelo)
		for chave in ["indice", "integridade", "disponibilidade", "pontos", "agressividade",
				"divida_ao_final", "alertas_ao_final", "reputacao_ao_final"]:
			if duelo.has(chave):
				duelo[chave] = int(duelo[chave])
		var vereditos: Array = duelo.get("vereditos_pendentes", []).duplicate()
		for evento in duelo["historico"]:
			if not evento.has("acoes_inimigas"):
				evento["acoes_inimigas"] = []
			if not evento.has("efeitos_inimigos"):
				evento["efeitos_inimigos"] = {
					"virus": [], "armadilhas": [], "pending_actions": [], "pressao_avanco": 0
				}
			vereditos.append_array(evento.get("vereditos", []))
			for chave in ["dano_bruto", "reducao", "dano"]:
				evento[chave] = int(evento[chave])
			if evento["crise"] != null:
				for metrica in evento["crise"]["efeitos"]:
					evento["crise"]["efeitos"][metrica] = int(evento["crise"]["efeitos"][metrica])
		for verdict in vereditos:
			verdict["turno"] = int(verdict["turno"])
			for metrica in ["integridade", "energia", "divida"]:
				verdict["deltas"][metrica] = int(verdict["deltas"][metrica])


func _validar_estado(estado: Variant) -> bool:
	if not estado is Dictionary:
		return false
	for chave in ["divida", "alertas_ignorados", "reputacao", "codex", "duelos", "duelo"]:
		if not estado.has(chave):
			return false
	if not _inteiro(estado["divida"], 0, 1000000) or not _inteiro(estado["alertas_ignorados"], 0, 1000000):
		return false
	if not _inteiro(estado["reputacao"], 0, 100) or not estado["codex"] is Array or not estado["duelos"] is Array:
		return false
	if estado["duelos"].size() > _atos.size():
		return false
	for termo in estado["codex"]:
		if not termo is String:
			return false
	for indice in range(estado["duelos"].size()):
		if not _validar_duelo(estado["duelos"][indice], true) or estado["duelos"][indice]["ato_id"] != _atos[indice]["id"]:
			return false
	if estado["duelo"] != null:
		if estado["duelos"].size() >= _atos.size() or not _validar_duelo(estado["duelo"], false):
			return false
		if estado["duelo"]["ato_id"] != _atos[estado["duelos"].size()]["id"]:
			return false
	return true


func salvar_campanha(caminho: String = SAVE_PADRAO) -> Error:
	if not _pronto or not _validar_estado(_estado):
		return _falhar("Estado inválido; salvamento cancelado.")
	var temporario := caminho + ".tmp"
	var arquivo := FileAccess.open(temporario, FileAccess.WRITE)
	if arquivo == null:
		return _falhar("Não foi possível abrir o salvamento temporário.", FileAccess.get_open_error())
	var gravou := arquivo.store_string(JSON.stringify({"versao": VERSAO, "campanha": _estado}, "\t"))
	arquivo.close()
	if not gravou:
		return _falhar("Não foi possível gravar o salvamento.", ERR_FILE_CANT_WRITE)
	var codigo := DirAccess.rename_absolute(temporario, caminho)
	if codigo != OK:
		return _falhar("Não foi possível substituir o salvamento anterior.", codigo)
	return OK


func carregar_campanha(caminho: String = SAVE_PADRAO) -> Error:
	if not _pronto:
		return _falhar("Carregue os dados antes do salvamento.")
	if caminho == SAVE_PADRAO and not FileAccess.file_exists(caminho) and FileAccess.file_exists(SAVE_ANTIGO):
		caminho = SAVE_ANTIGO
	var leitura := _ler_json(caminho)
	if leitura["codigo"] != OK:
		return _falhar(leitura["mensagem"], leitura["codigo"])
	var dados: Variant = leitura["dados"]
	if not dados is Dictionary or not dados.has("versao") or not dados.has("campanha"):
		return _falhar("Formato de salvamento inválido.")
	if not _inteiro(dados["versao"], VERSAO, VERSAO) or not _validar_estado(dados["campanha"]):
		return _falhar("Salvamento incompatível ou inválido.")
	_estado = dados["campanha"].duplicate(true)
	_normalizar_estado(_estado)
	_notificar()
	if _duelo_na_fase("crise"):
		crise_iniciada.emit(_crises[_estado["duelo"]["crise"]].duplicate(true))
	return OK
