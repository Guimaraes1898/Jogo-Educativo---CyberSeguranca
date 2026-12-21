extends Node2D

const HIKARI = preload("res://assets/personagens/hikari_cyber_samurai.png")

var altura := 0.0:
	set(valor):
		altura = valor
		queue_redraw()


func _ready() -> void:
	var animacao := create_tween().set_loops()
	animacao.tween_property(self, "altura", 3.0, 0.45)
	animacao.tween_property(self, "altura", 0.0, 0.45)


func _draw() -> void:
	var dimensoes := Vector2(48.0, 72.0)
	draw_texture_rect(HIKARI, Rect2(Vector2(-dimensoes.x / 2.0, -dimensoes.y - altura),
		dimensoes), false)
