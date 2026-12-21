extends RefCounted

var cartas: Array = []
var crises: Dictionary = {}
var ultimo_erro: String = ""


func _falhar(mensagem: String, codigo: Error = ERR_INVALID_DATA) -> Error:
	ultimo_erro = mensagem
	return codigo


func _ler_json(caminho: String) -> Dictionary:
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null:
		return {"codigo": FileAccess.get_open_error(), "mensagem": "Não foi possível abrir: " + caminho}
	var texto := arquivo.get_as_text()
	arquivo.close()
	var json := JSON.new()
	var codigo := json.parse(texto)
	if codigo != OK:
		return {
			"codigo": codigo,
			"mensagem": "%s, linha %d: %s" % [caminho, json.get_error_line(), json.get_error_message()]
		}
	return {"codigo": OK, "dados": json.data}


func _texto_valido(valor: Variant) -> bool:
	return valor is String and not valor.strip_edges().is_empty()


func _inteiro(valor: Variant, minimo: int, maximo: int) -> bool:
	if not (valor is int or valor is float):
		return false
	return is_finite(float(valor)) and float(valor) == floor(float(valor)) and valor >= minimo and valor <= maximo


func carregar_cartas(caminho: String) -> Error:
	var leitura := _ler_json(caminho)
	if leitura["codigo"] != OK:
		return _falhar(leitura["mensagem"], leitura["codigo"])
	var dados: Variant = leitura["dados"]
	if not dados is Array or dados.is_empty():
		return _falhar("Cartas: esperado um array não vazio.")
	var por_id: Dictionary = {}
	for item in dados:
		if not item is Dictionary:
			return _falhar("Cartas: cada item precisa ser um objeto.")
		var carta: Dictionary = item
		for campo in ["id", "nome", "tipo", "o_que_faz", "por_que_importa"]:
			if not carta.has(campo) or not _texto_valido(carta[campo]):
				return _falhar("Cartas: campo ausente ou inválido: " + campo)
		if carta["tipo"] not in ["prevencao", "defesa", "resposta", "investigacao", "engenharia"]:
			return _falhar("Carta %s: tipo desconhecido." % carta["id"])
		if not carta.has("custo") or not _inteiro(carta["custo"], 1, 100):
			return _falhar("Carta %s: custo inválido." % carta["id"])
		if por_id.has(carta["id"]):
			return _falhar("Carta duplicada: " + carta["id"])
		if carta["tipo"] in ["prevencao", "defesa"]:
			if not carta.has("alvo") or carta["alvo"] not in ["segredos", "entrada", "acesso", "escala"]:
				return _falhar("Carta %s: alvo inválido." % carta["id"])
		if carta["tipo"] == "defesa":
			if not carta.has("combo") or not _texto_valido(carta["combo"]):
				return _falhar("Carta %s: prevenção do combo inválida." % carta["id"])
		if carta["tipo"] == "resposta":
			if not carta.has("reducao") or not _inteiro(carta["reducao"], 0, 100):
				return _falhar("Carta %s: redução inválida." % carta["id"])
		por_id[carta["id"]] = carta
	for carta in dados:
		if carta["tipo"] == "defesa":
			var parceira: String = carta["combo"]
			if not por_id.has(parceira):
				return _falhar("Carta %s: combo aponta para carta inexistente." % carta["id"])
			if por_id[parceira]["tipo"] != "prevencao" or por_id[parceira]["alvo"] != carta["alvo"]:
				return _falhar("Carta %s: prevenção do combo incompatível." % carta["id"])
	cartas = dados.duplicate(true)
	for carta in cartas:
		carta["custo"] = int(carta["custo"])
		if carta.has("reducao"):
			carta["reducao"] = int(carta["reducao"])
	ultimo_erro = ""
	return OK


func carregar_crises(caminho: String) -> Error:
	var leitura := _ler_json(caminho)
	if leitura["codigo"] != OK:
		return _falhar(leitura["mensagem"], leitura["codigo"])
	var dados: Variant = leitura["dados"]
	if not dados is Dictionary or not dados.has("geral"):
		return _falhar("Crises: esperado um objeto com cenário 'geral'.")
	for identificador in dados:
		if not _texto_valido(identificador) or not dados[identificador] is Dictionary:
			return _falhar("Crise inválida: " + str(identificador))
		var crise: Dictionary = dados[identificador]
		if not crise.has("titulo") or not _texto_valido(crise["titulo"]):
			return _falhar("Crise %s: título inválido." % identificador)
		if not crise.has("descricao") or not _texto_valido(crise["descricao"]):
			return _falhar("Crise %s: descrição inválida." % identificador)
		if not crise.has("opcoes") or not crise["opcoes"] is Array or crise["opcoes"].size() < 2:
			return _falhar("Crise %s: informe pelo menos duas opções." % identificador)
		var ids: Array = []
		for item in crise["opcoes"]:
			if not item is Dictionary:
				return _falhar("Crise %s: opção inválida." % identificador)
			var opcao: Dictionary = item
			if not opcao.has("id") or not _texto_valido(opcao["id"]) or opcao["id"] in ids:
				return _falhar("Crise %s: identificador de opção inválido ou duplicado." % identificador)
			ids.append(opcao["id"])
			if not opcao.has("texto") or not _texto_valido(opcao["texto"]):
				return _falhar("Crise %s: texto de opção inválido." % identificador)
			if not opcao.has("efeitos") or not opcao["efeitos"] is Dictionary or opcao["efeitos"].is_empty():
				return _falhar("Crise %s: efeitos inválidos." % identificador)
			for metrica in opcao["efeitos"]:
				if metrica not in ["integridade", "disponibilidade", "divida", "reputacao"]:
					return _falhar("Crise %s: métrica desconhecida." % identificador)
				if not _inteiro(opcao["efeitos"][metrica], -1000, 1000):
					return _falhar("Crise %s: valor de efeito inválido." % identificador)
	crises = dados.duplicate(true)
	for crise in crises.values():
		for opcao in crise["opcoes"]:
			for metrica in opcao["efeitos"]:
				opcao["efeitos"][metrica] = int(opcao["efeitos"][metrica])
	ultimo_erro = ""
	return OK
