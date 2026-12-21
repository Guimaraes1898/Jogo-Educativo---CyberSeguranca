extends Control

const ARTE = preload("res://scripts/ui/ArtUtils.gd")
const FUNDO = preload("res://assets/arte/arena.png")

var impacto := 0.0:
	set(valor):
		impacto = valor
		queue_redraw()

var tremor := 0.0:
	set(valor):
		tremor = valor
		queue_redraw()

var integridade := 100:
	set(valor):
		integridade = clampi(valor, 0, 100)
		queue_redraw()

var escudo := false:
	set(valor):
		escudo = valor
		queue_redraw()

var projectile_progress := 0.0:
	set(valor):
		projectile_progress = clampf(valor, 0.0, 1.0)
		queue_redraw()

var projectile_target := "empresa"
var virus_active := false:
	set(valor):
		virus_active = valor
		queue_redraw()
var virus_target := "empresa"
var trap_armed := false:
	set(valor):
		trap_armed = valor
		queue_redraw()
var trap_target := "empresa"
var advance_pressure := 0:
	set(valor):
		advance_pressure = clampi(valor, 0, 2)
		queue_redraw()

var efeito_tipo := ""
var efeito_alvo := "empresa"
var efeito_progresso := 0.0:
	set(valor):
		efeito_progresso = clampf(valor, 0.0, 1.0)
		queue_redraw()
var _animacao_efeito: Tween


func _ready() -> void:
	resized.connect(queue_redraw)


func animar_efeito(tipo: String, alvo: String = "empresa") -> void:
	if _animacao_efeito != null and _animacao_efeito.is_running():
		_animacao_efeito.kill()
	efeito_tipo = tipo
	efeito_alvo = alvo
	efeito_progresso = 0.0
	_animacao_efeito = create_tween()
	_animacao_efeito.tween_property(self, "efeito_progresso", 1.0, 0.55)
	_animacao_efeito.tween_callback(func() -> void:
		efeito_tipo = ""
		queue_redraw())


func _draw() -> void:
	draw_set_transform(Vector2(tremor, 0))
	ARTE.preencher(self, FUNDO, size)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.02, 0.07, 0.16))
	if integridade < 70:
		draw_polyline(PackedVector2Array([
			Vector2(size.x * 0.36, size.y * 0.36), Vector2(size.x * 0.34, size.y * 0.43),
			Vector2(size.x * 0.37, size.y * 0.48), Vector2(size.x * 0.35, size.y * 0.57)
		]), Color("ff708f"), 3.0, true)
	if integridade < 30:
		draw_line(Vector2(size.x * 0.65, size.y * 0.3), Vector2(size.x * 0.61, size.y * 0.52),
			Color("ff708f"), 4.0, true)
	if escudo:
		var centro := Vector2(size.x * 0.5, size.y * 0.68)
		draw_arc(centro, size.y * 0.37, PI * 1.15, PI * 1.85, 48,
			Color(0.3, 0.88, 1.0, 0.2), 14.0, true)
		draw_arc(centro, size.y * 0.37, PI * 1.15, PI * 1.85, 48,
			Color(0.55, 0.94, 1.0, 0.85), 2.5, true)
	_desenhar_estado_inimigo()
	_desenhar_efeito()
	if impacto > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.5, 0.07, 0.2, impacto * 0.28))
	draw_set_transform(Vector2.ZERO)


func _alvo_visual(alvo: String) -> Vector2:
	if alvo == "hikari":
		return Vector2(size.x * 0.13, size.y * 0.64)
	if alvo == "invasor":
		return Vector2(size.x * 0.86, size.y * 0.58)
	return Vector2(size.x * 0.5, size.y * 0.58)


func _desenhar_efeito() -> void:
	if efeito_tipo.is_empty():
		return
	var t := efeito_progresso
	var opacidade := 1.0 - t
	var centro := _alvo_visual(efeito_alvo)
	var inimigo := efeito_tipo in ["virus_dot", "trap_armed", "advance", "inimigo_interceptado"]
	var cor := Color(1.0, 0.28, 0.45, opacidade) if inimigo else Color(0.45, 0.9, 1.0, opacidade)
	match efeito_tipo:
		"resposta":
			var inicio := _alvo_visual("hikari")
			var ponta := inicio.lerp(_alvo_visual("invasor"), t)
			draw_line(inicio, ponta, Color(0.3, 0.7, 1.0, opacidade * 0.25), 18.0, true)
			draw_line(inicio, ponta, cor, 4.0, true)
			draw_arc(ponta, 26.0 + t * 32.0, PI * 1.08, PI * 1.85, 28, cor, 4.0, true)
		"investigacao":
			draw_arc(centro, 15.0 + t * 100.0, 0.0, TAU, 48, cor, 3.0, true)
			draw_line(centro, centro + Vector2.from_angle(t * TAU) * 90.0, cor, 2.0, true)
		"virus_dot":
			for i in range(6):
				var angulo := float(i) * TAU / 6.0 + t * 2.0
				var ponto := centro + Vector2.from_angle(angulo) * (18.0 + t * 55.0)
				draw_line(centro, ponto, Color(cor.r, cor.g, cor.b, opacidade * 0.5), 2.0)
				draw_circle(ponto, 6.0 * (1.0 - t * 0.5), cor)
			draw_arc(centro, 30.0 + t * 50.0, 0.0, TAU, 36, cor, 3.0, true)
		"trap_armed":
			for i in range(4):
				var deslocamento := float(i - 2) * 20.0
				draw_line(centro + Vector2(-60, deslocamento + 25 * t),
					centro + Vector2(60, deslocamento - 25 * t), cor, 2.0, true)
			draw_arc(centro, 25.0 + t * 45.0, 0.0, TAU, 32, cor, 3.0, true)
		"advance":
			for i in range(3):
				var x := size.x * (0.85 - t * 0.32) + i * 18.0
				draw_polyline(PackedVector2Array([Vector2(x + 16, centro.y - 20),
					Vector2(x, centro.y), Vector2(x + 16, centro.y + 20)]), cor, 4.0, true)
		_:
			draw_arc(centro, 35.0 + t * 80.0, PI * 1.1, PI * 1.9, 36, cor, 4.0, true)
			draw_arc(centro, 45.0 + t * 80.0, PI * 1.18, PI * 1.82, 36,
				Color(cor.r, cor.g, cor.b, opacidade * 0.3), 9.0, true)


func _desenhar_estado_inimigo() -> void:
	var origem := _alvo_visual("invasor")
	if projectile_progress > 0.0:
		var destino := _alvo_visual(projectile_target)
		var ponto := origem.lerp(destino, projectile_progress)
		var cauda := origem.lerp(destino, maxf(0.0, projectile_progress - 0.18))
		draw_line(cauda, ponto, Color(1.0, 0.23, 0.45, 0.23), 22.0, true)
		draw_line(cauda, ponto, Color("ff6d9d"), 6.0, true)
		draw_line(cauda, ponto, Color("fff3ff"), 2.0, true)
		draw_circle(ponto, 7.0, Color("ffe6f4"))
	if virus_active:
		var centro := _alvo_visual(virus_target) + Vector2(0, -42)
		draw_arc(centro, 24.0, 0.0, TAU, 28, Color("c095ff"), 4.0, true)
		draw_circle(centro, 8.0, Color("9c7dff"))
		for i in range(6):
			var direcao := Vector2.from_angle(float(i) * TAU / 6.0)
			draw_line(centro + direcao * 12.0, centro + direcao * 21.0, Color("e4d8ff"), 2.0)
	if trap_armed:
		var centro := _alvo_visual(trap_target) + Vector2(0, 24)
		draw_polyline(PackedVector2Array([centro + Vector2(-22, 12), centro + Vector2(-11, -9),
			centro + Vector2(-4, 12), centro + Vector2(5, -15), centro + Vector2(13, 12),
			centro + Vector2(23, -2)]), Color("ff668e"), 4.0, true)
		draw_arc(centro, 27.0, PI, TAU, 24, Color("79dcff"), 2.0, true)
	for indice in range(3):
		var cor := Color("ff668e") if indice < advance_pressure else Color(0.38, 0.54, 0.7, 0.5)
		draw_circle(Vector2(size.x * 0.86 + indice * 15, size.y * 0.72), 5.0, cor)
