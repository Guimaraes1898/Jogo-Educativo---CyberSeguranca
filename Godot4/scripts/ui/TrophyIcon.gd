extends Control

const OURO := Color("#f5c451")
const BRILHO := Color("#fff0ad")


func _draw() -> void:
	draw_polyline(PackedVector2Array([
		Vector2(15, 11), Vector2(7, 11), Vector2(7, 21), Vector2(17, 26)
	]), OURO, 4.0, true)
	draw_polyline(PackedVector2Array([
		Vector2(45, 11), Vector2(53, 11), Vector2(53, 21), Vector2(43, 26)
	]), OURO, 4.0, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(15, 7), Vector2(45, 7), Vector2(42, 27),
		Vector2(36, 36), Vector2(24, 36), Vector2(18, 27)
	]), OURO)
	draw_colored_polygon(PackedVector2Array([
		Vector2(27, 36), Vector2(33, 36), Vector2(35, 46), Vector2(25, 46)
	]), OURO)
	draw_colored_polygon(PackedVector2Array([
		Vector2(20, 47), Vector2(40, 47), Vector2(45, 54), Vector2(15, 54)
	]), OURO)
	draw_colored_polygon(PackedVector2Array([
		Vector2(30, 12), Vector2(32, 18), Vector2(38, 19),
		Vector2(33, 23), Vector2(34, 29), Vector2(30, 26),
		Vector2(26, 29), Vector2(27, 23), Vector2(22, 19), Vector2(28, 18)
	]), BRILHO)
