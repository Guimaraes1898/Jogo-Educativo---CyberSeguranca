extends Control

@onready var conteudo: RichTextLabel = %ConteudoCodex
@onready var pergunta: Label = %PerguntaRevisao
@onready var resposta: RichTextLabel = %RespostaRevisao
@onready var revelar: Button = %RevelarResposta
@onready var proximo: Button = %ProximoConceito

var _entradas_revisao: Array = []
var _indice_revisao := 0


func _ready() -> void:
	%FecharCodex.pressed.connect(hide)
	revelar.pressed.connect(_alternar_resposta)
	proximo.pressed.connect(_proximo_conceito)


func apresentar(entradas: Array) -> void:
	_entradas_revisao = entradas.duplicate(true)
	_indice_revisao = 0
	var linhas: Array[String] = ["[b]CODEX DA HIKARI[/b]", ""]
	if entradas.is_empty():
		linhas.append("Jogue cartas e enfrente crises para descobrir conceitos.")
	for entrada in entradas:
		linhas.append("[b]%s[/b]\n%s\n" % [entrada["titulo"], entrada["texto"]])
	conteudo.text = "\n".join(linhas)
	_atualizar_revisao()
	show()


func _atualizar_revisao() -> void:
	if _entradas_revisao.is_empty():
		pergunta.text = "Desbloqueie conceitos para praticar a revisão."
		resposta.text = ""
		resposta.hide()
		revelar.disabled = true
		proximo.disabled = true
		return
	var entrada: Dictionary = _entradas_revisao[_indice_revisao]
	pergunta.text = "REVISÃO %d/%d · %s\n%s" % [
		_indice_revisao + 1, _entradas_revisao.size(), entrada["titulo"], entrada["pergunta"]]
	resposta.text = ""
	resposta.hide()
	revelar.text = "Revelar aplicação"
	revelar.disabled = false
	proximo.disabled = false


func _alternar_resposta() -> void:
	if _entradas_revisao.is_empty():
		return
	var mostrar := not resposta.visible
	resposta.visible = mostrar
	revelar.text = "Ocultar aplicação" if mostrar else "Revelar aplicação"
	if mostrar:
		var entrada: Dictionary = _entradas_revisao[_indice_revisao]
		resposta.text = "[b]Aplicação[/b]\n" + entrada["resposta"]


func _proximo_conceito() -> void:
	if _entradas_revisao.is_empty():
		return
	_indice_revisao = (_indice_revisao + 1) % _entradas_revisao.size()
	_atualizar_revisao()
