extends Button

signal carta_escolhida(id: String)
signal carta_inspecionada(carta: Dictionary)
signal carta_desinspecionada(id: String)

const APRESENTACAO = preload("res://scripts/ui/CardPresentation.gd")

const NOMES_CURTOS := {
	"cofre": "Cofre", "rotacao": "Rotação", "validacao": "Validação",
	"filtro": "Filtro", "resposta_rapida": "Resposta", "telemetria": "Telemetria",
	"refatoracao": "Mutirão", "mfa_projeto": "Identidade", "mfa_defesa": "Verificação",
	"limite_projeto": "Capacidade", "limite_defesa": "Tráfego", "auditoria": "Auditoria",
	"backup": "Recuperar", "isolamento": "Contenção"
}

var _carta: Dictionary = {}
var _jogavel := false
var _animacao: Tween
var _sob_cursor := false

@onready var titulo: Label = $Titulo
@onready var custo: Label = $Custo
@onready var arte: Control = $Arte
@onready var poder: Label = $Faixa/Conteudo/Poder
@onready var disponibilidade: Label = $Faixa/Conteudo/Disponibilidade


func _ready() -> void:
	pressed.connect(_ao_clicar)
	mouse_entered.connect(_entrar_cursor)
	mouse_exited.connect(_sair_cursor)
	focus_entered.connect(_inspecionar)
	focus_exited.connect(_sair_foco)
	mouse_entered.connect(_animar_hover.bind(true))
	mouse_exited.connect(_animar_hover.bind(false))
	resized.connect(_ajustar_titulo)


func configurar(carta: Dictionary, _combos: Array) -> void:
	_carta = carta.duplicate(true)
	var cores := {
		"prevencao": Color("55d9c0"), "defesa": Color("69a9ff"),
		"resposta": Color("ff9f91"), "investigacao": Color("df9cff"),
		"engenharia": Color("ffc76c")
	}
	var estilo: StyleBoxFlat = get_theme_stylebox("normal").duplicate()
	estilo.border_color = cores[carta["tipo"]]
	add_theme_stylebox_override("normal", estilo)
	var destaque: StyleBoxFlat = estilo.duplicate()
	destaque.bg_color = Color("10304a")
	destaque.border_width_left = 2
	destaque.border_width_top = 2
	destaque.border_width_right = 2
	destaque.border_width_bottom = 2
	destaque.border_color = cores[carta["tipo"]].lightened(0.2)
	add_theme_stylebox_override("hover", destaque)
	add_theme_color_override("font_color", Color("e2f5ff"))
	add_theme_color_override("font_hover_color", Color("ffffff"))
	add_theme_color_override("font_pressed_color", Color("ffffff"))
	titulo.text = NOMES_CURTOS.get(carta["id"], carta["nome"])
	custo.text = "EN %d" % int(carta["custo"])
	poder.text = APRESENTACAO.efeito_curto(carta)
	arte.tipo = carta["tipo"]
	arte.carta_id = carta["id"]
	arte.cor = cores[carta["tipo"]]
	call_deferred("_ajustar_titulo")


func _ajustar_titulo() -> void:
	pivot_offset = size / 2.0
	var fonte := titulo.get_theme_font("font")
	var largura := maxf(1.0, size.x - 57.0)
	var tamanho := 12
	while tamanho > 6 and (fonte.get_string_size(titulo.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x > largura \
			or fonte.get_height(tamanho) > 24.0):
		tamanho -= 1
	titulo.add_theme_font_size_override("font_size", tamanho)
	var tamanho_custo := 13
	var fonte_custo := custo.get_theme_font("font")
	while tamanho_custo > 6 and fonte_custo.get_height(tamanho_custo) > 24.0:
		tamanho_custo -= 1
	custo.add_theme_font_size_override("font_size", tamanho_custo)
	var tamanho_poder := 13
	var fonte_poder := poder.get_theme_font("font")
	while tamanho_poder > 7 and fonte_poder.get_string_size(
			poder.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_poder).x > maxf(1.0, size.x - 14.0):
		tamanho_poder -= 1
	poder.add_theme_font_size_override("font_size", tamanho_poder)


func atualizar(estado: Dictionary) -> void:
	var situacao: String = APRESENTACAO.disponibilidade(_carta, estado)
	_jogavel = situacao == "PRONTA"
	disponibilidade.text = situacao
	disponibilidade.add_theme_color_override("font_color",
		Color("8bffd3") if _jogavel else Color("ffd093"))
	var dano: int = GameState.obter_dano_carta(_carta["id"])
	if _carta.has("reducao"):
		poder.text = "ATQ %d · DEF %d" % [dano, int(_carta["reducao"])]
	else:
		poder.text = "ATQ %d · %s" % [dano, APRESENTACAO.efeito_curto(_carta)]
	_ajustar_titulo()
	arte.modulate = Color.WHITE if _jogavel else Color(0.5, 0.5, 0.5, 1.0)


func _entrar_cursor() -> void:
	_sob_cursor = true
	_inspecionar()


func _sair_cursor() -> void:
	_sob_cursor = false
	carta_desinspecionada.emit(_carta["id"])


func _sair_foco() -> void:
	if not _sob_cursor:
		carta_desinspecionada.emit(_carta["id"])


func _inspecionar() -> void:
	carta_inspecionada.emit(_carta.duplicate(true))


func _animar_hover(ativo: bool) -> void:
	if _animacao != null and _animacao.is_running():
		_animacao.kill()
	z_index = 1 if ativo else 0
	_animacao = create_tween()
	_animacao.tween_property(self, "scale", Vector2(1.02, 1.02) if ativo else Vector2.ONE, 0.12)


func _ao_clicar() -> void:
	_inspecionar()
	if _jogavel:
		carta_escolhida.emit(_carta["id"])
