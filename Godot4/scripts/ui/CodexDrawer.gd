extends Control

@onready var conteudo: RichTextLabel = %ConteudoCodex


func _ready() -> void:
	%FecharCodex.pressed.connect(hide)


func apresentar(entradas: Array) -> void:
	var linhas: Array[String] = ["[b]CODEX DA HIKARI[/b]", ""]
	if entradas.is_empty():
		linhas.append("Jogue cartas e enfrente crises para descobrir conceitos.")
	for entrada in entradas:
		linhas.append("[b]%s[/b]\n%s\n" % [entrada["titulo"], entrada["texto"]])
	conteudo.text = "\n".join(linhas)
	show()
