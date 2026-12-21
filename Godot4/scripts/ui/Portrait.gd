extends Control

var expressao := "normal":
	set(valor):
		expressao = valor
		queue_redraw()


func _draw() -> void:
	var centro := Vector2(size.x / 2.0, size.y / 2.0)
	draw_circle(centro, 40.0, Color("284f7c"))
	draw_circle(centro + Vector2(0, 3), 28.0, Color("f6c6b0"))
	var cabelo := PackedVector2Array([
		centro + Vector2(-30, -10), centro + Vector2(-23, -34),
		centro + Vector2(-4, -40), centro + Vector2(20, -35),
		centro + Vector2(31, -15), centro + Vector2(13, -22),
		centro + Vector2(2, -12), centro + Vector2(-7, -22)
	])
	draw_colored_polygon(cabelo, Color("48d5dd"))
	var olhos := Color("315795")
	draw_circle(centro + Vector2(-11, 0), 4.0, olhos)
	draw_circle(centro + Vector2(11, 0), 4.0, olhos)
	var inclinacao := 3.0 if expressao in ["determinado", "critico"] else (-2.0 if expressao == "tenso" else 0.0)
	draw_line(centro + Vector2(-16, -9 - inclinacao), centro + Vector2(-6, -9 + inclinacao), olhos, 2.0)
	draw_line(centro + Vector2(6, -9 + inclinacao), centro + Vector2(16, -9 - inclinacao), olhos, 2.0)
	var boca := 2.0 if expressao in ["normal", "determinado"] else -2.0
	draw_line(centro + Vector2(-7, 17), centro + Vector2(0, 17 + boca), Color("9a4c59"), 2.0)
	draw_line(centro + Vector2(0, 17 + boca), centro + Vector2(7, 17), Color("9a4c59"), 2.0)
