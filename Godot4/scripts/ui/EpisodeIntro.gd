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
const FALAS_CHEFE := [
	{"nome": "EPISÓDIO FINAL // NÚCLEO DA SOMBRA", "texto": "Os sinais nas empresas levavam ao mesmo lugar: uma rede de serviços conectados, onde decisões adiadas se transformaram em riscos compartilhados."},
	{"nome": "NEXO // ARQUITETO DO VAZIO", "texto": "Eu sou Nexo. Não precisei vencer cada defesa: esperei que vocês acreditassem que a segurança podia ficar para depois."},
	{"nome": "HIKARI", "texto": "Você confundiu pressa com esperança. Cada pessoa que depende desses serviços merece uma arquitetura que cuide dela desde o início!"},
	{"nome": "SISTEMA // ESCUDO ADAPTATIVO", "texto": "Nexo mantém 36 de vida entre turnos. Sem uma prevenção preparada, seu escudo reduz em 2 o dano de cada carta. Uma prevenção rompe o escudo para o resto do ato."},
	{"nome": "HIKARI", "texto": "Vamos proteger a rede e enfrentar a raiz do problema. Nexo, suas sombras não decidem o futuro!"}
]

var indice := 0
var falas: Array = FALAS

@onready var nome_fala: Label = %NomeFala
@onready var texto_fala: Label = %TextoFala
@onready var progresso: Label = %ProgressoFala
@onready var proximo: Button = %ProximaFala
@onready var pular: Button = %PularAbertura


func _ready() -> void:
	proximo.pressed.connect(_avancar)
	pular.pressed.connect(_concluir)
	if falas == FALAS_CHEFE:
		$Invasor.texture = load("res://assets/personagens/invasor_05.png")
	_atualizar()
	proximo.grab_focus()


func _atualizar() -> void:
	nome_fala.text = falas[indice]["nome"]
	texto_fala.text = falas[indice]["texto"]
	progresso.text = "%d / %d" % [indice + 1, falas.size()]
	proximo.text = "Começar duelo" if indice == falas.size() - 1 else "Continuar"


func _avancar() -> void:
	if indice == falas.size() - 1:
		_concluir()
	else:
		indice += 1
		_atualizar()


func _concluir() -> void:
	if not visible:
		return
	hide()
	concluido.emit()
