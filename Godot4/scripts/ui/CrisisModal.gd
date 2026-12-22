extends Control

signal opcao_escolhida(id: String)

@onready var titulo: Label = $Centro/Painel/Margem/Conteudo/Titulo
@onready var descricao: Label = $Centro/Painel/Margem/Conteudo/Descricao
@onready var opcoes: VBoxContainer = $Centro/Painel/Margem/Conteudo/Opcoes


func apresentar(crise: Dictionary) -> void:
	titulo.text = crise["titulo"]
	descricao.text = crise["descricao"]
	for filho in opcoes.get_children():
		opcoes.remove_child(filho)
		filho.queue_free()
	for opcao in crise["opcoes"]:
		var botao := Button.new()
		var efeitos: Array[String] = []
		for metrica in opcao["efeitos"]:
			efeitos.append("%s: %+d" % [metrica.capitalize(), int(opcao["efeitos"][metrica])])
		botao.text = "%s\nImpactos: %s\nNa prática: %s\nEnergia afeta a próxima rodada, se houver." % [
			opcao["texto"], " | ".join(efeitos), opcao["aprendizado"]]
		botao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		botao.custom_minimum_size = Vector2(0, 118)
		botao.add_theme_font_size_override("font_size", 16)
		botao.pressed.connect(_selecionar.bind(opcao["id"]))
		opcoes.add_child(botao)
	show()
	if opcoes.get_child_count() > 0:
		opcoes.get_child(0).grab_focus()


func _selecionar(id: String) -> void:
	opcao_escolhida.emit(id)
