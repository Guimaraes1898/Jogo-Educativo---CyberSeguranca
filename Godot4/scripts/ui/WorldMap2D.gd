extends Control

const ARENA := "res://scenes/BattleBoard2D.tscn"
const ABERTURA = preload("res://scenes/EpisodeIntro.tscn")

@onready var mapa: Control = %Mapa
@onready var hikari: Node2D = %Hikari
@onready var status: Label = %Status
@onready var entrar: Button = %Entrar
@onready var continuar: Button = %Continuar
@onready var confirmar: ConfirmationDialog = %ConfirmarNova
@onready var aviso: AcceptDialog = %AvisoErro
@onready var post_mortem: Control = %PostMortem
@onready var castelos: Array[Button] = [%Castelo0, %Castelo1, %Castelo2, %Castelo3, %Castelo4]

var _sessao_ativa := false
var _selecionado := 0
var _posicao_atual := 0
var _movimento: Tween
var _andando := false
var _abertura_ativa := false


func _ready() -> void:
	var estado: Dictionary = GameState.obter_estado()
	_sessao_ativa = estado["duelo"] != null or not estado["duelos"].is_empty()
	var ultimo := mini(castelos.size() - 1, estado["duelos"].size())
	_selecionado = ultimo
	_posicao_atual = maxi(0, ultimo - 1) if _sessao_ativa else 0
	%NovaCampanha.pressed.connect(_pedir_nova)
	continuar.pressed.connect(_continuar)
	entrar.pressed.connect(_entrar)
	%ReverRelatorio.pressed.connect(_rever_relatorio)
	confirmar.confirmed.connect(_nova_campanha)
	GameState.erro_ocorrido.connect(_mostrar_erro)
	GameState.post_mortem_disponivel.connect(_mostrar_post_mortem)
	post_mortem.proximo_ato.connect(post_mortem.hide)
	post_mortem.voltar_inicio.connect(post_mortem.hide)
	for i in range(castelos.size()):
		castelos[i].pressed.connect(_selecionar.bind(i))
	mapa.resized.connect(_posicionar)
	_posicionar()
	_atualizar()
	if _sessao_ativa and _posicao_atual != _selecionado:
		call_deferred("_mover", _selecionado)


func _posicionar() -> void:
	var pontos: Array[Vector2] = mapa.posicoes()
	for i in range(castelos.size()):
		castelos[i].position = pontos[i] + Vector2(-90, 28)
	if not _andando:
		hikari.position = pontos[_posicao_atual]


func _atualizar() -> void:
	var estado: Dictionary = GameState.obter_estado()
	var concluido: int = estado["duelos"].size()
	continuar.disabled = not GameState.tem_salvamento()
	%NovaCampanha.disabled = GameState.obter_atos().is_empty()
	for i in range(castelos.size()):
		castelos[i].disabled = not _sessao_ativa or i > concluido or _andando
	entrar.disabled = not _sessao_ativa or _andando or _selecionado != concluido or concluido >= castelos.size()
	%ReverRelatorio.disabled = not _sessao_ativa or _andando or _selecionado >= concluido
	if GameState.obter_atos().is_empty():
		status.text = "Não foi possível carregar a campanha. Confira os erros no painel Saída."
		return
	if not _sessao_ativa:
		status.text = "Escolha Nova campanha ou Continue um salvamento."
		return
	var nomes: Array[String] = []
	for castelo in castelos:
		nomes.append(castelo.text)
	if _selecionado < concluido:
		var relatorio: Dictionary = estado["duelos"][_selecionado]
		status.text = "%s — concluído | Integridade %d | Dívida %d | Alertas %d | Reputação %d" % [
			nomes[_selecionado], relatorio["integridade"], relatorio["divida_ao_final"],
			relatorio["alertas_ao_final"], relatorio["reputacao_ao_final"]]
	elif concluido == castelos.size():
		status.text = "Campanha concluída. Selecione um castelo para rever suas cicatrizes."
	else:
		var situacao := "duelo em andamento" if estado["duelo"] != null else "desbloqueado"
		status.text = "%s — %s | Dívida herdada %d | Alertas %d | Reputação %d" % [
			nomes[_selecionado], situacao, estado["divida"], estado["alertas_ignorados"], estado["reputacao"]]
	entrar.text = "Retomar duelo" if estado["duelo"] != null else "Entrar no castelo"


func _pedir_nova() -> void:
	if GameState.tem_salvamento():
		confirmar.popup_centered()
	else:
		_nova_campanha()


func _nova_campanha() -> void:
	GameState.nova_campanha()
	_sessao_ativa = true
	_selecionado = 0
	_posicao_atual = 0
	_posicionar()
	if GameState.salvar_campanha() == OK:
		_atualizar()


func _continuar() -> void:
	if GameState.carregar_campanha() != OK:
		return
	_sessao_ativa = true
	var estado: Dictionary = GameState.obter_estado()
	_selecionado = mini(castelos.size() - 1, estado["duelos"].size())
	_posicao_atual = _selecionado
	_posicionar()
	_atualizar()
	if estado["duelo"] != null:
		_trocar_cena(ARENA)


func _selecionar(indice: int) -> void:
	if not _sessao_ativa or _andando or indice > GameState.obter_estado()["duelos"].size():
		return
	_selecionado = indice
	_mover(indice)


func _mover(destino: int) -> void:
	if destino == _posicao_atual:
		_atualizar()
		return
	_andando = true
	_atualizar()
	var pontos: Array[Vector2] = mapa.posicoes()
	_movimento = create_tween()
	var passo := 1 if destino > _posicao_atual else -1
	for i in range(_posicao_atual + passo, destino + passo, passo):
		_movimento.tween_property(hikari, "position", pontos[i], 0.7)
	_movimento.tween_callback(_terminar_movimento.bind(destino))


func _terminar_movimento(destino: int) -> void:
	_posicao_atual = destino
	_andando = false
	_posicionar()
	_atualizar()


func _entrar() -> void:
	var estado: Dictionary = GameState.obter_estado()
	if not _sessao_ativa or _andando or _abertura_ativa or _selecionado != estado["duelos"].size():
		return
	if estado["duelo"] == null and (estado["duelos"].is_empty() \
			or not GameState.obter_atos()[_selecionado].get("chefe", {}).is_empty()):
		_abertura_ativa = true
		var abertura = ABERTURA.instantiate()
		if not estado["duelos"].is_empty():
			abertura.falas = abertura.FALAS_CHEFE
		add_child(abertura)
		abertura.concluido.connect(_iniciar_apos_abertura)
		return
	_iniciar_duelo()


func _iniciar_apos_abertura() -> void:
	_abertura_ativa = false
	_iniciar_duelo()


func _iniciar_duelo() -> void:
	var estado: Dictionary = GameState.obter_estado()
	if estado["duelo"] == null:
		if GameState.iniciar_proximo_ato() != OK:
			return
		if GameState.salvar_campanha() != OK:
			return
	_trocar_cena(ARENA)


func _rever_relatorio() -> void:
	if _sessao_ativa and not _andando and _selecionado < GameState.obter_estado()["duelos"].size():
		GameState.reabrir_post_mortem(_selecionado)


func _mostrar_post_mortem(dados: Dictionary) -> void:
	post_mortem.apresentar_dados(dados)


func _trocar_cena(caminho: String) -> void:
	var erro := get_tree().change_scene_to_file(caminho)
	if erro != OK:
		_mostrar_erro("Não foi possível abrir a cena: %s (%s)" % [caminho, error_string(erro)])


func _mostrar_erro(mensagem: String) -> void:
	aviso.dialog_text = mensagem
	aviso.popup_centered()
