extends Control

const ARQUIVO := "user://tutorial_hikari.cfg"
const PASSOS := [
	{"titulo": "MISSÃO // PROTEJA AS PESSOAS", "texto": "Você é Hikari. A integridade da EMPRESA é a vitalidade compartilhada da defesa: se chegar a zero, o ato termina. A barra do INVASOR mostra a vida dele."},
	{"titulo": "MÃO // CINCO ESCOLHAS", "texto": "A cada turno, receba cinco cartas sorteadas. Enquanto houver prevenções não preparadas, há pelo menos uma prevenção e uma defesa. Cartas preparadas continuam protegendo durante o ato e não voltam à mão."},
	{"titulo": "ENERGIA // PLANEJE A JOGADA", "texto": "Confira a ENERGIA disponível no alto e o custo EN em cada carta. Passe o mouse ou use o foco do teclado para ler o efeito e por que ele importa. Clique ou pressione Enter para jogar uma carta pronta."},
	{"titulo": "SHIFT-LEFT // AJA CEDO", "texto": "Prevenções permanecem durante o ato. Defesas e respostas atuam no turno e reduzem dano quando aplicáveis. ATQ mostra o dano ao invasor; DEF indica a redução potencial contra o alvo adequado."},
	{"titulo": "DUELO // DEFENDA A EMPRESA", "texto": "Ao zerar a vida do invasor, sua ameaça atual é neutralizada e o turno avança. Caso contrário, escolha Enfrentar ataque. Vírus, armadilhas e projéteis anteriores ainda podem agir."},
	{"titulo": "CRISE // ESCOLHAS E CONSEQUÊNCIAS", "texto": "Em crises, compare os custos e escolha uma resposta. Acompanhe integridade, energia e relatório. O botão Tutorial permite rever estas instruções quando quiser."}
]

var indice := 0
var _arquivo := ARQUIVO

@onready var titulo: Label = %TituloTutorial
@onready var texto: Label = %TextoTutorial
@onready var progresso: Label = %ProgressoTutorial
@onready var anterior: Button = %AnteriorTutorial
@onready var proximo: Button = %ProximoTutorial
@onready var pular: Button = %PularTutorial


func _ready() -> void:
	hide()
	anterior.pressed.connect(_anterior)
	proximo.pressed.connect(_proximo)
	pular.pressed.connect(_concluir)


func apresentar_automaticamente() -> void:
	var configuracao := ConfigFile.new()
	var erro := configuracao.load(_arquivo)
	if erro == ERR_FILE_NOT_FOUND:
		apresentar()
	elif erro != OK:
		_erro("Não foi possível ler a preferência do tutorial: " + error_string(erro))
		apresentar()
	else:
		var concluido: Variant = configuracao.get_value("tutorial", "concluido", false)
		if not concluido is bool:
			_erro("A preferência do tutorial é inválida.")
			apresentar()
		elif not concluido:
			apresentar()


func apresentar() -> void:
	indice = 0
	_atualizar()
	show()
	proximo.grab_focus()


func _atualizar() -> void:
	titulo.text = PASSOS[indice]["titulo"]
	texto.text = PASSOS[indice]["texto"]
	progresso.text = "%d / %d" % [indice + 1, PASSOS.size()]
	anterior.disabled = indice == 0
	pular.focus_next = pular.get_path_to(proximo if anterior.disabled else anterior)
	proximo.focus_previous = proximo.get_path_to(pular if anterior.disabled else anterior)
	proximo.text = "Começar" if indice == PASSOS.size() - 1 else "Próximo"


func _anterior() -> void:
	if indice > 0:
		indice -= 1
		_atualizar()


func _proximo() -> void:
	if indice == PASSOS.size() - 1:
		_concluir()
	else:
		indice += 1
		_atualizar()


func _concluir() -> void:
	var configuracao := ConfigFile.new()
	configuracao.set_value("tutorial", "concluido", true)
	var erro := configuracao.save(_arquivo)
	if erro != OK:
		_erro("Não foi possível salvar a preferência do tutorial: " + error_string(erro))
	hide()


func _erro(mensagem: String) -> void:
	push_error(mensagem)
	GameState.erro_ocorrido.emit(mensagem)
