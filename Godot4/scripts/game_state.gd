extends Node

signal dados_carregados(total_cartas: int, total_crises: int)
signal estado_alterado(estado: Dictionary)
signal turno_iniciado(pontos: int)
signal erro_ocorrido(mensagem: String)

const ParserDados = preload("res://scripts/parser_dados.gd")
const CAMINHO_CARTAS := "res://dados/cartas.json"
const CAMINHO_CRISES := "res://dados/crises.json"
const CAMINHO_SAVE := "user://campanha_godot.json"
const VERSAO_SAVE := 1
const PONTOS_POR_TURNO := 4

var _parser = ParserDados.new()
var _estado: Dictionary = _estado_inicial()


func _ready() -> void:
	var codigo := carregar_dados()
	if codigo == OK:
		print("GameState: %d cartas e %d crises carregadas." % [_parser.cartas.size(), _parser.crises.size()])


func _estado_inicial() -> Dictionary:
	return {
		"divida": 0,
		"alertas_ignorados": 0,
		"reputacao": 100,
		"codex": [],
		"duelos": [],
		"duelo": null
	}


func _falhar(mensagem: String, codigo: Error = ERR_INVALID_DATA) -> Error:
	push_error(mensagem)
	erro_ocorrido.emit(mensagem)
	return codigo


func _notificar() -> void:
	estado_alterado.emit(obter_estado())


func carregar_dados() -> Error:
	var novo_parser = ParserDados.new()
	var codigo: Error = novo_parser.carregar_cartas(CAMINHO_CARTAS)
	if codigo != OK:
		return _falhar(novo_parser.ultimo_erro, codigo)
	codigo = novo_parser.carregar_crises(CAMINHO_CRISES)
	if codigo != OK:
		return _falhar(novo_parser.ultimo_erro, codigo)
	_parser = novo_parser
	dados_carregados.emit(_parser.cartas.size(), _parser.crises.size())
	return OK


func obter_cartas() -> Array:
	return _parser.cartas.duplicate(true)


func obter_crises() -> Dictionary:
	return _parser.crises.duplicate(true)


func obter_estado() -> Dictionary:
	return _estado.duplicate(true)


func nova_campanha() -> void:
	_estado = _estado_inicial()
	_notificar()


func iniciar_ato(nome: String, ameacas: Array) -> Error:
	if _estado["duelo"] != null:
		return _falhar("Já existe um ato em andamento.")
	if nome.strip_edges().is_empty() or ameacas.is_empty():
		return _falhar("Informe o nome do ato e suas ameaças.")
	for identificador in ameacas:
		if not identificador is String or identificador.strip_edges().is_empty():
			return _falhar("Cada ameaça precisa ter um identificador válido.")
	_estado["duelo"] = {
		"nome": nome,
		"ameacas": ameacas.duplicate(),
		"indice": 0,
		"integridade": 100,
		"disponibilidade": 100,
		"pontos": PONTOS_POR_TURNO,
		"agressividade": mini(10, int(_estado["divida"]) * 2),
		"historico": []
	}
	_notificar()
	turno_iniciado.emit(PONTOS_POR_TURNO)
	return OK


func gastar_pontos(custo: int) -> Error:
	if _estado["duelo"] == null:
		return _falhar("Não há ato em andamento.")
	if custo <= 0 or custo > int(_estado["duelo"]["pontos"]):
		return _falhar("Custo inválido ou pontos insuficientes.")
	_estado["duelo"]["pontos"] = int(_estado["duelo"]["pontos"]) - custo
	_notificar()
	return OK


func iniciar_proximo_turno() -> Error:
	if _estado["duelo"] == null:
		return _falhar("Não há ato em andamento.")
	var duelo: Dictionary = _estado["duelo"]
	var proximo := int(duelo["indice"]) + 1
	if proximo >= duelo["ameacas"].size():
		return _falhar("Não há próximo turno neste ato.")
	duelo["indice"] = proximo
	duelo["pontos"] = PONTOS_POR_TURNO
	_notificar()
	turno_iniciado.emit(PONTOS_POR_TURNO)
	return OK


func registrar_cicatrizes(divida: int, alertas: int, reputacao: int) -> void:
	_estado["divida"] = maxi(0, int(_estado["divida"]) + divida)
	_estado["alertas_ignorados"] = maxi(0, int(_estado["alertas_ignorados"]) + alertas)
	_estado["reputacao"] = clampi(int(_estado["reputacao"]) + reputacao, 0, 100)
	_notificar()


func encerrar_ato() -> Error:
	if _estado["duelo"] == null:
		return _falhar("Não há ato em andamento.")
	var resumo: Dictionary = _estado["duelo"].duplicate(true)
	resumo["divida_ao_final"] = _estado["divida"]
	resumo["alertas_ao_final"] = _estado["alertas_ignorados"]
	resumo["reputacao_ao_final"] = _estado["reputacao"]
	_estado["duelos"].append(resumo)
	_estado["duelo"] = null
	_notificar()
	return OK


func _inteiro(valor: Variant, minimo: int, maximo: int) -> bool:
	if not (valor is int or valor is float):
		return false
	return is_finite(float(valor)) and float(valor) == floor(float(valor)) and valor >= minimo and valor <= maximo


func _validar_duelo(duelo: Variant, arquivado: bool) -> bool:
	if not duelo is Dictionary:
		return false
	for chave in ["nome", "ameacas", "indice", "integridade", "disponibilidade", "pontos", "agressividade", "historico"]:
		if not duelo.has(chave):
			return false
	if not duelo["nome"] is String or duelo["nome"].strip_edges().is_empty():
		return false
	if not duelo["ameacas"] is Array or duelo["ameacas"].is_empty() or not duelo["historico"] is Array:
		return false
	for identificador in duelo["ameacas"]:
		if not identificador is String or identificador.strip_edges().is_empty():
			return false
	if not _inteiro(duelo["indice"], 0, duelo["ameacas"].size() - 1):
		return false
	for chave in ["integridade", "disponibilidade"]:
		if not _inteiro(duelo[chave], 0, 100):
			return false
	if not _inteiro(duelo["pontos"], 0, PONTOS_POR_TURNO) or not _inteiro(duelo["agressividade"], 0, 10):
		return false
	if arquivado:
		for chave in ["divida_ao_final", "alertas_ao_final"]:
			if not duelo.has(chave) or not _inteiro(duelo[chave], 0, 1000000):
				return false
		if not duelo.has("reputacao_ao_final") or not _inteiro(duelo["reputacao_ao_final"], 0, 100):
			return false
	return true


func _validar_estado(valor: Variant) -> bool:
	if not valor is Dictionary:
		return false
	for chave in ["divida", "alertas_ignorados", "reputacao", "codex", "duelos", "duelo"]:
		if not valor.has(chave):
			return false
	if not _inteiro(valor["divida"], 0, 1000000) or not _inteiro(valor["alertas_ignorados"], 0, 1000000):
		return false
	if not _inteiro(valor["reputacao"], 0, 100):
		return false
	if not valor["codex"] is Array or not valor["duelos"] is Array:
		return false
	for termo in valor["codex"]:
		if not termo is String:
			return false
	for resumo in valor["duelos"]:
		if not _validar_duelo(resumo, true):
			return false
	return valor["duelo"] == null or _validar_duelo(valor["duelo"], false)


func _normalizar_duelo(duelo: Dictionary) -> void:
	for chave in ["indice", "integridade", "disponibilidade", "pontos", "agressividade",
			"divida_ao_final", "alertas_ao_final", "reputacao_ao_final"]:
		if duelo.has(chave):
			duelo[chave] = int(duelo[chave])


func _normalizar_estado(estado: Dictionary) -> void:
	for chave in ["divida", "alertas_ignorados", "reputacao"]:
		estado[chave] = int(estado[chave])
	for resumo in estado["duelos"]:
		_normalizar_duelo(resumo)
	if estado["duelo"] != null:
		_normalizar_duelo(estado["duelo"])


func salvar_campanha(caminho: String = CAMINHO_SAVE) -> Error:
	if not _validar_estado(_estado):
		return _falhar("Estado inválido; salvamento cancelado.")
	var temporario := caminho + ".tmp"
	var arquivo := FileAccess.open(temporario, FileAccess.WRITE)
	if arquivo == null:
		return _falhar("Não foi possível abrir o arquivo temporário de salvamento.", FileAccess.get_open_error())
	var gravou := arquivo.store_string(JSON.stringify({"versao": VERSAO_SAVE, "campanha": _estado}, "\t"))
	arquivo.close()
	if not gravou:
		return _falhar("Não foi possível gravar o salvamento temporário.", ERR_FILE_CANT_WRITE)
	var codigo := DirAccess.rename_absolute(temporario, caminho)
	if codigo != OK:
		return _falhar("Não foi possível substituir o salvamento anterior.", codigo)
	return OK


func carregar_campanha(caminho: String = CAMINHO_SAVE) -> Error:
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null:
		return _falhar("Não foi possível abrir o salvamento.", FileAccess.get_open_error())
	var texto := arquivo.get_as_text()
	arquivo.close()
	var json := JSON.new()
	var codigo := json.parse(texto)
	if codigo != OK:
		return _falhar("Salvamento inválido na linha %d: %s" % [json.get_error_line(), json.get_error_message()], codigo)
	var dados: Variant = json.data
	if not dados is Dictionary or not dados.has("versao") or not dados.has("campanha"):
		return _falhar("Formato de salvamento inválido.")
	if not _inteiro(dados["versao"], VERSAO_SAVE, VERSAO_SAVE) or not _validar_estado(dados["campanha"]):
		return _falhar("Salvamento incompatível ou com estado inválido.")
	_estado = dados["campanha"].duplicate(true)
	_normalizar_estado(_estado)
	_notificar()
	return OK
