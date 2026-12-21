extends Control

const ARTE = preload("res://scripts/ui/ArtUtils.gd")
const FUNDO = preload("res://assets/arte/mapa.png")

func posicoes() -> Array[Vector2]:
	return [
		Vector2(size.x * 0.10, size.y * 0.64),
		Vector2(size.x * 0.30, size.y * 0.36),
		Vector2(size.x * 0.50, size.y * 0.64),
		Vector2(size.x * 0.70, size.y * 0.36),
		Vector2(size.x * 0.90, size.y * 0.64)
	]


func _draw() -> void:
	ARTE.preencher(self, FUNDO, size)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.025, 0.08, 0.28))

	var pontos := posicoes()
	for i in range(pontos.size() - 1):
		draw_line(pontos[i], pontos[i + 1], Color(0.35, 0.34, 0.9, 0.16), 24.0, true)
		draw_line(pontos[i], pontos[i + 1], Color("6c7dff"), 5.0, true)
		draw_line(pontos[i], pontos[i + 1], Color(0.57, 0.9, 1.0, 0.82), 1.5, true)

	var circuitos: Array[PackedVector2Array] = [
		PackedVector2Array([
			Vector2(size.x * 0.02, size.y * 0.29), Vector2(size.x * 0.08, size.y * 0.29),
			Vector2(size.x * 0.1, size.y * 0.33), Vector2(size.x * 0.17, size.y * 0.33)
		]),
		PackedVector2Array([
			Vector2(size.x * 0.23, size.y * 0.24), Vector2(size.x * 0.29, size.y * 0.24),
			Vector2(size.x * 0.31, size.y * 0.28), Vector2(size.x * 0.38, size.y * 0.28)
		]),
		PackedVector2Array([
			Vector2(size.x * 0.7, size.y * 0.78), Vector2(size.x * 0.76, size.y * 0.78),
			Vector2(size.x * 0.78, size.y * 0.74), Vector2(size.x * 0.85, size.y * 0.74)
		]),
		PackedVector2Array([
			Vector2(size.x * 0.96, size.y * 0.33), Vector2(size.x * 0.9, size.y * 0.33),
			Vector2(size.x * 0.88, size.y * 0.37), Vector2(size.x * 0.81, size.y * 0.37)
		])
	]
	for circuito in circuitos:
		draw_polyline(circuito, Color(0.36, 0.77, 0.95, 0.35), 1.5, true)
		draw_circle(circuito[circuito.size() - 1], 3.0, Color("7feaff"))

	for i in range(pontos.size()):
		var ponto := pontos[i]
		_desenhar_portal(ponto, i)


func _desenhar_portal(centro: Vector2, indice: int) -> void:
	var ciano := Color("ff9cbd") if indice == 4 else Color("71eaff")
	var violeta := Color("ed5b9e") if indice == 4 else Color("a68aff")
	var raio := 28.0
	draw_circle(centro, raio + 12.0, Color(0.22, 0.42, 0.92, 0.1))
	draw_arc(centro, raio + 7.0, 0.0, TAU, 48, Color(violeta.r, violeta.g, violeta.b, 0.55), 2.0)
	draw_arc(centro, raio, 0.0, TAU, 48, ciano, 3.0)
	draw_arc(centro, raio - 7.0, PI * 0.15, PI * 1.75, 36, Color(0.64, 0.8, 1.0, 0.68), 1.0)
	for i in range(8):
		var angulo := float(i) * TAU / 8.0
		var direcao := Vector2.from_angle(angulo)
		draw_line(centro + direcao * 32.0, centro + direcao * 38.0, ciano, 2.0)

	draw_line(centro + Vector2(-13, -3), centro + Vector2(13, -3), ciano, 2.0)
	draw_circle(centro, 3.0, Color("e6fcff"))


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()
