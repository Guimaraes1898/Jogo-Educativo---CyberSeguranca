extends Control

const HIKARI = preload("res://assets/personagens/hikari_cyber_samurai.png")
const NEXO = preload("res://assets/personagens/nexo_cyber_samurai.png")
const INVASORES: Array[Texture2D] = [
	preload("res://assets/personagens/invasor_01.png"),
	preload("res://assets/personagens/invasor_02.png"),
	preload("res://assets/personagens/invasor_03.png"),
	preload("res://assets/personagens/invasor_04.png"),
	preload("res://assets/personagens/invasor_05.png")
]

@export var invasor := false

var chefe := false:
	set(valor):
		chefe = valor
		queue_redraw()

var expressao := "normal":
	set(valor):
		expressao = valor
		queue_redraw()

var respiracao := 0.0:
	set(valor):
		respiracao = valor
		queue_redraw()

var impulso := 0.0:
	set(valor):
		impulso = valor
		queue_redraw()

var _animacao_ataque: Tween
var _sentido_impulso := 1.0
var indice_invasor := 0
var _proximo_invasor := -1
var _troca_agendada := false


func _ready() -> void:
	resized.connect(queue_redraw)
	var animacao := create_tween().set_loops()
	animacao.tween_property(self, "respiracao", 2.0, 0.8)
	animacao.tween_property(self, "respiracao", 0.0, 0.8)


func atacar() -> void:
	_sentido_impulso = -1.0 if invasor else 1.0
	_animar_impulso()


func receber_golpe() -> void:
	_sentido_impulso = 1.0
	_animar_impulso()


func _animar_impulso() -> void:
	if _animacao_ataque != null and _animacao_ataque.is_running():
		_animacao_ataque.kill()
	_animacao_ataque = create_tween()
	_animacao_ataque.tween_property(self, "impulso", 12.0, 0.12)
	_animacao_ataque.tween_property(self, "impulso", 0.0, 0.35)
	_animacao_ataque.tween_callback(_finalizar_ataque)


func selecionar_invasor(indice: int) -> void:
	_proximo_invasor = indice
	if not _troca_agendada:
		_troca_agendada = true
		call_deferred("_aplicar_invasor")


func _aplicar_invasor() -> void:
	if _animacao_ataque != null and _animacao_ataque.is_running():
		return
	_troca_agendada = false
	visible = _proximo_invasor >= 0
	if visible:
		indice_invasor = _proximo_invasor % INVASORES.size()
		queue_redraw()


func _finalizar_ataque() -> void:
	_animacao_ataque = null
	if _troca_agendada:
		_aplicar_invasor()


func _draw() -> void:
	var textura: Texture2D = HIKARI
	if invasor:
		textura = NEXO if chefe else INVASORES[indice_invasor]
	if invasor and chefe:
		var centro := Vector2(size.x * 0.5, size.y * 0.43)
		var raio := minf(size.x, size.y) * 0.4
		draw_circle(centro, raio * 1.12, Color(0.7, 0.08, 0.4, 0.12))
		draw_arc(centro, raio, 0.0, TAU, 64, Color(0.95, 0.35, 0.7, 0.7), 3.0, true)
	var escala := minf(size.x / textura.get_width(), (size.y - 2.0) / textura.get_height())
	var dimensoes := textura.get_size() * escala
	var posicao := Vector2((size.x - dimensoes.x) / 2.0 + impulso * _sentido_impulso,
		size.y - dimensoes.y - respiracao)
	var cor := Color.WHITE
	if expressao == "critico":
		cor = Color(1.0, 0.72, 0.72)
	elif expressao == "tenso":
		cor = Color(0.82, 0.87, 1.0)
	draw_texture_rect(textura, Rect2(posicao, dimensoes), false, cor)
