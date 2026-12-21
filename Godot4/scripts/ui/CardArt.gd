extends Control

const ARTE = preload("res://scripts/ui/ArtUtils.gd")
const FUNDO = preload("res://assets/arte/cartas.png")
var tipo := "prevencao":
	set(valor):
		tipo = valor
		queue_redraw()

var carta_id := "":
	set(valor):
		carta_id = valor
		queue_redraw()

var cor := Color("55d9c0"):
	set(valor):
		cor = valor
		queue_redraw()


func _ready() -> void:
	resized.connect(queue_redraw)


func _p(centro: Vector2, x: float, y: float, escala: float) -> Vector2:
	return centro + Vector2(x, y) * escala


func _draw() -> void:
	ARTE.preencher(self, FUNDO, size)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.04, 0.09, 0.48))
	var centro := size / 2.0
	var escala := minf(size.x / 104.0, size.y / 86.0)
	for x in range(0, int(size.x) + 1, 24):
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color(0.18, 0.53, 0.68, 0.12), 1.0)
	for y in range(0, int(size.y) + 1, 20):
		draw_line(Vector2(0, y), Vector2(size.x, y), Color(0.18, 0.53, 0.68, 0.1), 1.0)
	draw_circle(centro, minf(size.x, size.y) * 0.3, Color(cor.r, cor.g, cor.b, 0.08))
	draw_arc(centro, minf(size.x, size.y) * 0.36, 0.0, TAU, 48, Color(cor.r, cor.g, cor.b, 0.28), 1.2)
	_desenhar_rastreamento(centro, escala)
	match carta_id:
		"cofre":
			_desenhar_cofre(centro, escala)
		"rotacao":
			_desenhar_chave(centro, escala)
		"validacao", "mfa_projeto", "limite_projeto", "backup":
			_desenhar_shift_left(centro, escala)
		"filtro":
			_desenhar_filtro(centro, escala)
		"telemetria", "auditoria":
			_desenhar_telemetria(centro, escala)
		"resposta_rapida":
			_desenhar_corte(centro, escala)
		"mfa_defesa":
			_desenhar_identidade(centro, escala)
		"limite_defesa":
			_desenhar_limites(centro, escala)
		"refatoracao":
			_desenhar_circuito(centro, escala)
		"isolamento":
			_desenhar_contencao(centro, escala)
		_:
			_desenhar_simbolo_tipo(centro, escala)


func _desenhar_rastreamento(centro: Vector2, escala: float) -> void:
	var ciano := Color("48dff2")
	var rastreamentos: Array[PackedVector2Array] = [
		PackedVector2Array([Vector2(-50, -27), Vector2(-35, -27), Vector2(-27, -19)]),
		PackedVector2Array([Vector2(50, 26), Vector2(36, 26), Vector2(28, 18)]),
		PackedVector2Array([Vector2(-50, 28), Vector2(-41, 28), Vector2(-34, 21)])
	]
	for pontos in rastreamentos:
		var trilha := PackedVector2Array()
		for ponto in pontos:
			trilha.append(_p(centro, ponto.x, ponto.y, escala))
		draw_polyline(trilha, Color(ciano.r, ciano.g, ciano.b, 0.45), 1.5, true)
	for ponto in [Vector2(-50, -27), Vector2(50, 26), Vector2(-50, 28)]:
		draw_circle(_p(centro, ponto.x, ponto.y, escala), 2.2 * escala, ciano)


func _desenhar_cofre(centro: Vector2, escala: float) -> void:
	var contorno := Color("8af0df")
	draw_colored_polygon(PackedVector2Array([
		_p(centro, -24, -23, escala), _p(centro, 18, -23, escala),
		_p(centro, 28, -13, escala), _p(centro, 28, 18, escala),
		_p(centro, 18, 27, escala), _p(centro, -24, 27, escala),
		_p(centro, -30, 18, escala), _p(centro, -30, -15, escala)
	]), Color("102b3c"))
	draw_polyline(PackedVector2Array([
		_p(centro, -24, -23, escala), _p(centro, 18, -23, escala),
		_p(centro, 28, -13, escala), _p(centro, 28, 18, escala),
		_p(centro, 18, 27, escala), _p(centro, -24, 27, escala),
		_p(centro, -30, 18, escala), _p(centro, -30, -15, escala),
		_p(centro, -24, -23, escala)
	]), contorno, 2.5 * escala, true)
	draw_arc(_p(centro, 0, 0, escala), 10.0 * escala, PI, TAU, 24, contorno, 2.5 * escala)
	draw_rect(Rect2(_p(centro, -10, -1, escala), Vector2(20, 15) * escala), Color("162f48"))
	draw_circle(_p(centro, 0, 5, escala), 2.2 * escala, Color("c2fbff"))
	draw_line(_p(centro, 0, 7, escala), _p(centro, 0, 11, escala), Color("c2fbff"), 2.0 * escala)


func _desenhar_chave(centro: Vector2, escala: float) -> void:
	var ciano := Color("64e4fa")
	draw_arc(_p(centro, -12, -3, escala), 15.0 * escala, 0.0, TAU, 32, ciano, 3.0 * escala)
	draw_circle(_p(centro, -12, -3, escala), 5.0 * escala, Color("071321"))
	draw_line(_p(centro, 2, 5, escala), _p(centro, 31, 25, escala), ciano, 5.0 * escala, true)
	draw_line(_p(centro, 21, 17, escala), _p(centro, 15, 25, escala), Color("b0f6ff"), 3.0 * escala)
	draw_line(_p(centro, 29, 22, escala), _p(centro, 23, 30, escala), Color("b0f6ff"), 3.0 * escala)
	draw_arc(centro, 37.0 * escala, -0.5, 2.7, 28, Color(0.48, 0.66, 1.0, 0.75), 2.0 * escala)
	draw_colored_polygon(PackedVector2Array([
		_p(centro, -35, -11, escala), _p(centro, -27, -18, escala),
		_p(centro, -28, -7, escala)
	]), Color("b0f6ff"))


func _desenhar_shift_left(centro: Vector2, escala: float) -> void:
	var ciano := Color("64e4fa")
	draw_colored_polygon(PackedVector2Array([
		_p(centro, 0, -31, escala), _p(centro, 27, -20, escala),
		_p(centro, 23, 11, escala), _p(centro, 0, 31, escala),
		_p(centro, -23, 11, escala), _p(centro, -27, -20, escala)
	]), Color("112c45"))
	draw_polyline(PackedVector2Array([
		_p(centro, 0, -31, escala), _p(centro, 27, -20, escala),
		_p(centro, 23, 11, escala), _p(centro, 0, 31, escala),
		_p(centro, -23, 11, escala), _p(centro, -27, -20, escala),
		_p(centro, 0, -31, escala)
	]), ciano, 2.5 * escala, true)
	draw_line(_p(centro, 13, -2, escala), _p(centro, -13, -2, escala), Color("d7fbff"), 3.0 * escala, true)
	draw_polyline(PackedVector2Array([
		_p(centro, -5, -11, escala), _p(centro, -14, -2, escala), _p(centro, -5, 7, escala)
	]), Color("d7fbff"), 3.0 * escala, true)
	draw_circle(_p(centro, 13, -2, escala), 3.0 * escala, Color("a99bff"))


func _desenhar_filtro(centro: Vector2, escala: float) -> void:
	var ciano := Color("64e4fa")
	draw_polyline(PackedVector2Array([
		_p(centro, -30, -24, escala), _p(centro, 30, -24, escala),
		_p(centro, 17, -8, escala), _p(centro, 8, 1, escala),
		_p(centro, 8, 23, escala), _p(centro, -8, 28, escala),
		_p(centro, -8, 1, escala), _p(centro, -17, -8, escala),
		_p(centro, -30, -24, escala)
	]), ciano, 3.0 * escala, true)
	for y in [-16, -8, 1, 10, 19]:
		draw_line(_p(centro, -20 + abs(y) * 0.35, y, escala),
			_p(centro, 20 - abs(y) * 0.35, y, escala), Color(0.52, 0.89, 0.96, 0.55), 1.5 * escala)


func _desenhar_telemetria(centro: Vector2, escala: float) -> void:
	var violeta := Color("c3a2ff")
	for raio in [13.0, 24.0, 35.0]:
		draw_arc(centro, raio * escala, 0.0, TAU, 36, Color(violeta.r, violeta.g, violeta.b, 0.7), 1.8 * escala)
	draw_line(centro, _p(centro, 23, -25, escala), Color("8df3ff"), 2.0 * escala)
	for ponto in [Vector2(-17, -12), Vector2(14, -4), Vector2(8, 18), Vector2(-24, 15)]:
		draw_circle(_p(centro, ponto.x, ponto.y, escala), 3.2 * escala, Color("a6f6ff"))


func _desenhar_corte(centro: Vector2, escala: float) -> void:
	draw_line(_p(centro, -25, 22, escala), _p(centro, 24, -28, escala),
		Color(0.45, 0.68, 1.0, 0.3), 12.0 * escala, true)
	draw_line(_p(centro, -25, 22, escala), _p(centro, 24, -28, escala),
		Color("c1f8ff"), 4.0 * escala, true)
	draw_line(_p(centro, -33, 17, escala), _p(centro, -20, 30, escala),
		Color("a99bff"), 7.0 * escala, true)
	for i in range(3):
		draw_line(_p(centro, -22 + i * 10, 19 - i * 10, escala),
			_p(centro, -12 + i * 10, 24 - i * 10, escala),
			Color(0.43, 0.83, 1.0, 0.48), 1.5 * escala)


func _desenhar_identidade(centro: Vector2, escala: float) -> void:
	var ciano := Color("6ae6f8")
	draw_circle(_p(centro, 0, -10, escala), 9.0 * escala, ciano)
	draw_arc(_p(centro, 0, 22, escala), 20.0 * escala, PI, TAU, 24, ciano, 4.0 * escala)
	draw_arc(_p(centro, 0, 22, escala), 28.0 * escala, PI, TAU, 24, Color("a99bff"), 2.0 * escala)
	draw_line(_p(centro, -27, 24, escala), _p(centro, -27, 30, escala), ciano, 2.0 * escala)
	draw_line(_p(centro, 27, 24, escala), _p(centro, 27, 30, escala), ciano, 2.0 * escala)


func _desenhar_limites(centro: Vector2, escala: float) -> void:
	for i in range(4):
		var y := -22.0 + i * 14.0
		var largura := 14.0 + i * 6.0
		draw_line(_p(centro, -largura, y, escala), _p(centro, largura, y, escala),
			Color("71e6ee") if i < 3 else Color("a99bff"), 2.5 * escala, true)
		draw_circle(_p(centro, -largura, y, escala), 2.2 * escala, Color("d2fbff"))
		draw_circle(_p(centro, largura, y, escala), 2.2 * escala, Color("d2fbff"))


func _desenhar_circuito(centro: Vector2, escala: float) -> void:
	var ciano := Color("79eafa")
	var circuitos: Array[PackedVector2Array] = [
		PackedVector2Array([Vector2(-31, -15), Vector2(-16, -15), Vector2(-8, -7), Vector2(14, -7)]),
		PackedVector2Array([Vector2(31, 12), Vector2(17, 12), Vector2(9, 20), Vector2(-14, 20)]),
		PackedVector2Array([Vector2(0, -29), Vector2(0, -18), Vector2(8, -10)])
	]
	for pontos in circuitos:
		var trilha := PackedVector2Array()
		for ponto in pontos:
			trilha.append(_p(centro, ponto.x, ponto.y, escala))
		draw_polyline(trilha, ciano, 2.5 * escala, true)
	for ponto in [Vector2(14, -7), Vector2(-14, 20), Vector2(0, -29)]:
		draw_circle(_p(centro, ponto.x, ponto.y, escala), 4.0 * escala, Color("a99bff"))


func _desenhar_contencao(centro: Vector2, escala: float) -> void:
	var ciano := Color("70e8f4")
	draw_polyline(PackedVector2Array([
		_p(centro, -29, -17, escala), _p(centro, -16, -29, escala),
		_p(centro, 16, -29, escala), _p(centro, 29, -17, escala),
		_p(centro, 29, 17, escala), _p(centro, 16, 29, escala),
		_p(centro, -16, 29, escala), _p(centro, -29, 17, escala),
		_p(centro, -29, -17, escala)
	]), ciano, 3.0 * escala, true)
	draw_circle(centro, 12.0 * escala, Color("a99bff"))
	draw_line(_p(centro, -7, 0, escala), _p(centro, 7, 0, escala), Color("efffff"), 2.5 * escala)
	draw_line(_p(centro, 0, -7, escala), _p(centro, 0, 7, escala), Color("efffff"), 2.5 * escala)


func _desenhar_simbolo_tipo(centro: Vector2, escala: float) -> void:
	match tipo:
		"prevencao":
			_desenhar_shift_left(centro, escala)
		"investigacao":
			_desenhar_telemetria(centro, escala)
		"resposta":
			_desenhar_corte(centro, escala)
		_:
			_desenhar_circuito(centro, escala)
