extends Control

signal concluido

const FALAS := [
	{"nome": "EPISÓDIO 01 // VILA AURORA", "texto": "A Aurora está prestes a lançar um sistema de pagamentos. Pequenos negócios contam com ele para receber pelo seu trabalho."},
	{"nome": "EQUIPE AURORA", "texto": "Hikari, o lançamento está próximo. Queremos proteger os clientes, mas nossa equipe tem pouco tempo e energia."},
	{"nome": "HIKARI", "texto": "Por trás de cada sistema há pessoas reais. Se pensarmos na segurança desde o começo, podemos proteger sua confiança!"},
	{"nome": "SOMBRA", "texto": "Então mostre o que sua arquitetura vale. Será que suas defesas resistem quando a ameaça chegar?"},
	{"nome": "HIKARI", "texto": "Não precisamos esperar o incidente. Cada carta representa uma escolha: prevenção, defesa, investigação ou resposta."},
	{"nome": "SISTEMA // PRIMEIRO DUELO", "texto": "Você não precisa programar. Observe o custo EN e o efeito das cartas, prepare sua estratégia e escolha Enfrentar ataque."}
]

var indice := 0

@onready var nome_fala: Label = %NomeFala
@onready var texto_fala: Label = %TextoFala
@onready var progresso: Label = %ProgressoFala
@onready var proximo: Button = %ProximaFala
@onready var pular: Button = %PularAbertura


func _ready() -> void:
	proximo.pressed.connect(_avancar)
	pular.pressed.connect(_concluir)
	_atualizar()
	proximo.grab_focus()


func _atualizar() -> void:
	nome_fala.text = FALAS[indice]["nome"]
	texto_fala.text = FALAS[indice]["texto"]
	progresso.text = "%d / %d" % [indice + 1, FALAS.size()]
	proximo.text = "Começar duelo" if indice == FALAS.size() - 1 else "Continuar"


func _avancar() -> void:
	if indice == FALAS.size() - 1:
		_concluir()
	else:
		indice += 1
		_atualizar()


func _concluir() -> void:
	if not visible:
		return
	hide()
	concluido.emit()
