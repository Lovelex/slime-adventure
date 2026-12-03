@tool
class_name BlocoChave
extends StaticBody2D
## Bloco de Chave: pedra de 1 tile (16x16) com fechadura, sólida como o terreno.
## A origem é o canto de cima à esquerda: com o ímã de 16 no editor ele encaixa na grade.
## Empilhe vários fechando a passagem; a Chave destranca um e TODOS os da fase se abrem em sequência.
## Não pega gosma e não deixa o Portal de Gosma passar por ele. A cada run nova, tranca de novo.

enum Estado { TRANCADO, ABRINDO, ABERTO }

const TAMANHO := 16
const DURACAO_CLARAO := 0.10
const DURACAO_PEDACOS := 0.45
## Desenho da pedra com fechadura (16x16), em camadas: [retângulo, cor]. Usado pelo bloco em jogo
## e por tools/gerar_arte.gd para o PNG do tile da camada BlocosChave (mesma cara no editor e no jogo).
const PEDRA := [
	[Rect2(0, 0, 16, 16), Paleta.TERRA_CONTORNO],
	[Rect2(1, 1, 14, 14), Paleta.MONTE_MEIO_LUZ],
	[Rect2(1, 1, 14, 1), Paleta.MONTE_LONGE_LUZ],
	[Rect2(1, 1, 1, 14), Paleta.MONTE_LONGE_LUZ],
	[Rect2(1, 14, 14, 1), Paleta.MONTE_MEIO_SOMBRA],
	[Rect2(14, 1, 1, 14), Paleta.MONTE_MEIO_SOMBRA],
	# Rachadurinhas de pedra
	[Rect2(3, 4, 2, 1), Paleta.MONTE_MEIO_SOMBRA],
	[Rect2(11, 11, 2, 1), Paleta.MONTE_MEIO_SOMBRA],
	# Fechadura: aro de ouro, buraco redondo e a fenda embaixo
	[Rect2(6, 4, 4, 1), Paleta.OURO_ESCURO],
	[Rect2(5, 5, 6, 3), Paleta.OURO_ESCURO],
	[Rect2(6, 8, 4, 4), Paleta.OURO_ESCURO],
	[Rect2(6, 5, 4, 3), Paleta.MEDALHA_CONTORNO],
	[Rect2(7, 8, 2, 3), Paleta.MEDALHA_CONTORNO],
	[Rect2(6, 4, 2, 1), Paleta.OURO_LUZ],
]

var estado := Estado.TRANCADO
var _tempo_abrindo := 0.0
var _atraso := 0.0
var _forma: CollisionShape2D


func _init() -> void:
	collision_layer = 1  # mesma camada do terreno: a slime colide, escorrega e pula nele
	collision_mask = 0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 1
	_forma = CollisionShape2D.new()
	var retangulo := RectangleShape2D.new()
	retangulo.size = Vector2(TAMANHO, TAMANHO)
	_forma.shape = retangulo
	_forma.position = Vector2(TAMANHO, TAMANHO) * 0.5
	add_child(_forma)


func _process(delta: float) -> void:
	if estado == Estado.ABRINDO:
		_tempo_abrindo += delta
		if _tempo_abrindo >= _atraso and not _forma.disabled:
			_forma.set_deferred("disabled", true)  # a passagem libera assim que este bloco começa a quebrar
		if _tempo_abrindo >= _atraso + DURACAO_CLARAO + DURACAO_PEDACOS:
			estado = Estado.ABERTO
			visible = false
		queue_redraw()


## Célula do tile que este bloco ocupa
func celula() -> Vector2i:
	return Vector2i(floori(global_position.x / TAMANHO), floori(global_position.y / TAMANHO))


func centro() -> Vector2:
	return global_position + Vector2(TAMANHO, TAMANHO) * 0.5


func trancado() -> bool:
	return estado == Estado.TRANCADO


## Começa a abrir depois de `atraso` segundos (os blocos abrem em cascata a partir do destrancado)
func abrir(atraso: float) -> void:
	estado = Estado.ABRINDO
	_atraso = atraso
	_tempo_abrindo = 0.0


func trancar() -> void:
	estado = Estado.TRANCADO
	visible = true
	_forma.set_deferred("disabled", false)
	queue_redraw()


func _draw() -> void:
	var tempo_proprio := _tempo_abrindo - _atraso
	if estado == Estado.ABRINDO and tempo_proprio >= DURACAO_CLARAO:
		_desenhar_pedacos(tempo_proprio - DURACAO_CLARAO)
		return
	_desenhar_pedra(Vector2.ZERO, Rect2(0, 0, TAMANHO, TAMANHO))
	if estado == Estado.ABRINDO and tempo_proprio >= 0.0:
		draw_rect(Rect2(1, 1, TAMANHO - 2, TAMANHO - 2), Color(Paleta.PORTAL_NUCLEO, 0.85))  # clarão antes de quebrar


func _desenhar_pedra(deslocamento: Vector2, recorte: Rect2) -> void:
	# Pedra entalhada: contorno, miolo azulado, luz em cima/esquerda, sombra embaixo/direita e fechadura
	for item: Array in PEDRA:
		var retangulo: Rect2 = (item[0] as Rect2).intersection(recorte)
		if retangulo.has_area():
			draw_rect(Rect2(retangulo.position + deslocamento, retangulo.size), item[1])


func _desenhar_pedacos(tempo_quebrando: float) -> void:
	# Quebra em 4 pedaços de 8x8 que saltam para fora e caem, piscando no fim
	var progresso := clampf(tempo_quebrando / DURACAO_PEDACOS, 0.0, 1.0)
	if progresso > 0.7 and int(tempo_quebrando * 30.0) % 2 == 0:
		return
	for quarto in 4:
		var canto := Vector2((quarto % 2) * 8, (quarto / 2) * 8)
		var direcao_x := -1.0 if quarto % 2 == 0 else 1.0
		var salto := Vector2(direcao_x * 30.0 * tempo_quebrando, -40.0 * tempo_quebrando + 260.0 * tempo_quebrando * tempo_quebrando)
		_desenhar_pedra(salto.round(), Rect2(canto, Vector2(8, 8)))
