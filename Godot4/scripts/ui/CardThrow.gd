extends Control

var progresso := 0.0:
	set(valor):
		progresso = valor
		queue_redraw()

var dano := 0
var _animacao: Tween


func lancar(valor: int) -> void:
	if _animacao != null and _animacao.is_running():
		_animacao.kill()
	dano = valor
	progresso = 0.0
	show()
	_animacao = create_tween()
	_animacao.tween_property(self, "progresso", 1.0, 0.48)
	_animacao.tween_callback(hide)


func _draw() -> void:
	var origem := Vector2(size.x * 0.17, size.y * 0.63)
	var destino := Vector2(size.x * 0.84, size.y * 0.57)
	var ponto := origem.lerp(destino, progresso)
	ponto.y -= sin(progresso * PI) * size.y * 0.12
	var cauda := origem.lerp(destino, maxf(0.0, progresso - 0.09))
	cauda.y -= sin(maxf(0.0, progresso - 0.09) * PI) * size.y * 0.12
	draw_line(cauda, ponto, Color(0.32, 0.76, 1.0, 0.2), 21.0, true)
	draw_line(cauda, ponto, Color(0.68, 0.96, 1.0, 0.9), 3.0, true)
	draw_set_transform(ponto, progresso * TAU * 2.0)
	var borda := PackedVector2Array([
		Vector2(-14, -21), Vector2(14, -21), Vector2(14, 21),
		Vector2(-14, 21), Vector2(-14, -21)
	])
	draw_colored_polygon(borda.slice(0, 4), Color("142c55"))
	draw_polyline(borda, Color("a6f6ff"), 2.5, true)
	draw_polyline(PackedVector2Array([
		Vector2(0, -13), Vector2(8, 0), Vector2(0, 13),
		Vector2(-8, 0), Vector2(0, -13)
	]), Color("a78cff"), 2.0, true)
	draw_set_transform(Vector2.ZERO)
	if progresso > 0.72:
		var brilho := (1.0 - progresso) / 0.28
		draw_arc(destino, 18.0 + (progresso - 0.72) * 100.0,
			0.0, TAU, 32, Color(0.65, 0.94, 1.0, brilho), 3.0, true)
		draw_string(ThemeDB.fallback_font, destino + Vector2(-18, -38),
			"-%d" % dano, HORIZONTAL_ALIGNMENT_LEFT, -1, 24,
			Color(0.92, 0.98, 1.0, brilho))
