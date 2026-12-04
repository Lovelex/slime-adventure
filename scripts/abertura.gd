extends Node2D
## Abertura do estúdio (cena principal): logo da Lovelex Ideas no fundo escuro dela, entra e sai
## esmaecendo (como no Kage Arena) e passa para o menu inicial. Qualquer tecla, botão ou clique pula.
## Só aqui a janela desenha na resolução real (sem a tela 480x270 ampliada), para o logo ficar
## nítido em tela cheia; ao sair, volta para o modo do jogo.

const LOGO := preload("res://arte/lovelex_ideas.png")
const LARGURA_NA_TELA := 0.7  # fração da largura da janela, como no Kage Arena (min(70vw, 720px))
const COR_FUNDO := Color("060213")  # o mesmo fundo da imagem do logo
const ENTRADA := 0.65
const PARADA := 1.3
const SAIDA := 0.65
const ESPERA_FINAL := 0.2  # tela escura antes do menu
const CENA_SEGUINTE := "res://cenas/inicio.tscn"

var _tempo := 0.0
var _saiu := false
var _modo_escala_do_jogo := Window.CONTENT_SCALE_MODE_VIEWPORT


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # o logo é reduzido conforme a janela
	_modo_escala_do_jogo = get_window().content_scale_mode
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED


func _exit_tree() -> void:
	get_window().content_scale_mode = _modo_escala_do_jogo


func _process(delta: float) -> void:
	_tempo += delta
	if _tempo >= ENTRADA + PARADA + SAIDA + ESPERA_FINAL:
		_ir_para_menu()
	queue_redraw()


func _input(evento: InputEvent) -> void:
	var apertou := (evento is InputEventKey or evento is InputEventJoypadButton or evento is InputEventMouseButton) \
		and evento.is_pressed() and not evento.is_echo()
	if apertou:
		get_viewport().set_input_as_handled()
		pular()


## Vai direto para a saída (esmaecendo a partir de onde o logo está agora)
func pular() -> void:
	var inicio_saida := ENTRADA + PARADA
	if _tempo < inicio_saida:
		_tempo = inicio_saida + SAIDA * (1.0 - _opacidade())


func _opacidade() -> float:
	if _tempo < ENTRADA:
		return _suave(_tempo / ENTRADA)
	if _tempo < ENTRADA + PARADA:
		return 1.0
	return _suave(1.0 - (_tempo - ENTRADA - PARADA) / SAIDA)


static func _suave(valor: float) -> float:
	var limitado := clampf(valor, 0.0, 1.0)
	return limitado * limitado * (3.0 - 2.0 * limitado)


func _ir_para_menu() -> void:
	if _saiu:
		return
	_saiu = true
	get_tree().change_scene_to_file.call_deferred(CENA_SEGUINTE)


func _draw() -> void:
	var tela := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, tela), COR_FUNDO)
	# Nunca maior que o tamanho original (em 1920 de largura fica 1:1)
	var largura := minf(tela.x * LARGURA_NA_TELA, LOGO.get_size().x)
	var tamanho := (LOGO.get_size() * largura / LOGO.get_size().x).round()
	var posicao := ((tela - tamanho) * 0.5).round()
	draw_texture_rect(LOGO, Rect2(posicao, tamanho), false, Color(1, 1, 1, _opacidade()))
