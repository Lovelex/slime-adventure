@tool
class_name PixelPerdido
extends Area2D
## Pixel Perdido: o colecionável escondido da fase (um por fase, normalmente num segredo).
## Para usar: arraste res://cenas/pixel_perdido.tscn para dentro da fase, como a Bandeira.
## Coleta no estilo Celeste: ao encostar, ele passa a voar acima da slime, seguindo com um pequeno
## atraso. Só é coletado de verdade (salvo) quando ela chega à bandeira. Se a run acabar antes,
## ele voa de volta para o lugar. Já achado numa partida anterior, aparece translúcido.

signal tocado(corpo: Node)

enum Estado { NO_LUGAR, SEGUINDO, VOLTANDO, COLETADO }

const CORES := [Paleta.OURO_LUZ, Paleta.SLIME_BRILHO, Paleta.PORTAL_NUCLEO, Paleta.NUVEM_LUZ]
const ALTURA_ACIMA_DA_SLIME := 18.0  ## quantos px acima do centro da slime ele voa
const ATRASO_PARA_TRAS := 8.0  ## px para trás do lado em que a slime olha (fica "puxado" por ela)
const SUAVIDADE_SEGUIR := 7.0  ## quanto maior, menor o atraso para alcançar a slime
const VELOCIDADE_VOLTA := 260.0  ## px/s voando de volta para o lugar quando a run acaba

var ja_achado := false  ## achado numa partida anterior (fica translúcido, mas ainda dá para levar)
var estado := Estado.NO_LUGAR
var _tempo := 0.0
var _posicao_inicial := Vector2.ZERO
var _slime: Slime


func _init() -> void:
	collision_layer = 0
	collision_mask = 4  # só a slime
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 4  # na frente da slime enquanto voa acima dela
	var forma := CollisionShape2D.new()
	var circulo := CircleShape2D.new()
	circulo.radius = 7.0
	forma.shape = circulo
	add_child(forma)
	body_entered.connect(func(corpo: Node) -> void: tocado.emit(corpo))


func _ready() -> void:
	_posicao_inicial = position


func _process(delta: float) -> void:
	_tempo += delta
	if not Engine.is_editor_hint():
		match estado:
			Estado.SEGUINDO:
				if is_instance_valid(_slime):
					var alvo := _slime.global_position + Vector2(-_slime.olhar * ATRASO_PARA_TRAS, -ALTURA_ACIMA_DA_SLIME)
					# Aproximação exponencial: anda uma fração da distância por quadro (atraso suave)
					global_position = global_position.lerp(alvo, 1.0 - exp(-SUAVIDADE_SEGUIR * delta))
			Estado.VOLTANDO:
				position = position.move_toward(_posicao_inicial, VELOCIDADE_VOLTA * delta)
				if position == _posicao_inicial:
					_ficar_no_lugar()
	queue_redraw()


## A slime encostou: passa a seguir ela (ainda não está coletado)
func seguir(slime: Slime) -> void:
	_slime = slime
	estado = Estado.SEGUINDO
	set_deferred("monitoring", false)


## A run acabou sem chegar à bandeira: volta voando (ou na hora, se imediato)
func voltar(imediato := false) -> void:
	_slime = null
	visible = true
	if imediato:
		position = _posicao_inicial
		_ficar_no_lugar()
	else:
		estado = Estado.VOLTANDO


## Chegou à bandeira: some daqui (a placa de conclusão mostra ele indo para o slot)
func coletar() -> void:
	_slime = null
	estado = Estado.COLETADO
	visible = false
	set_deferred("monitoring", false)


func esta_no_lugar() -> bool:
	return estado == Estado.NO_LUGAR


func _ficar_no_lugar() -> void:
	estado = Estado.NO_LUGAR
	set_deferred("monitoring", true)


func _draw() -> void:
	# Desenha alinhado à grade de pixels mesmo quando o nó está em posição quebrada (seguindo a slime)
	var ajuste_grade := global_position.round() - global_position
	# Parado, flutua 1 px para cima e para baixo em degraus inteiros
	var flutuar := (-1.0 if int(_tempo * 2.5) % 2 == 0 else 0.0) if estado == Estado.NO_LUGAR else 0.0
	var centro := ajuste_grade + Vector2(0.0, flutuar)
	var opacidade := 0.45 if ja_achado and estado == Estado.NO_LUGAR else 1.0
	var cor: Color = CORES[int(_tempo * 6.0) % CORES.size()]

	# Brilho em losango (pixel art) na cor do momento, pulsando: destaque de bônus, diferente do anel
	# dourado da Chave. Seguindo a slime fica menor, para não poluir a tela.
	var raio_brilho := 5 if estado == Estado.NO_LUGAR else 3
	if estado == Estado.NO_LUGAR and int(_tempo * 3.0) % 2 == 0:
		raio_brilho += 1
	for y in range(-raio_brilho, raio_brilho + 1):
		for x in range(-raio_brilho, raio_brilho + 1):
			var distancia := absi(x) + absi(y)
			if distancia < 2 or distancia > raio_brilho:
				continue
			var intensidade := 1.0 - float(distancia - 2) / float(maxi(1, raio_brilho - 1))
			draw_rect(Rect2(centro + Vector2(x, y), Vector2.ONE), Color(cor, (0.22 + 0.48 * intensidade) * opacidade))

	# Moldura escura de 3x3 e o pixel no meio, trocando de cor
	draw_rect(Rect2(centro - Vector2(1, 1), Vector2(3, 3)), Color(Paleta.MEDALHA_CONTORNO, opacidade))
	draw_rect(Rect2(centro, Vector2.ONE), Color(cor, opacidade))

	# Raios de 2 px que piscam alternando cruz e diagonal, mais longe quando parado
	var quadro := int(_tempo * 8.0) % 4
	var distancia_raio := 5.0 if estado == Estado.NO_LUGAR else 4.0
	var direcoes := [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)] if quadro < 2 \
		else [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	if quadro >= 2:
		distancia_raio -= 1.0  # diagonal: encosta 1 px para ficar com o mesmo alcance visual
	var cor_faisca := Color(Paleta.PORTAL_NUCLEO if quadro % 2 == 0 else cor, opacidade)
	for direcao: Vector2 in direcoes:
		draw_rect(Rect2(centro + direcao * distancia_raio, Vector2.ONE), cor_faisca)
		draw_rect(Rect2(centro + direcao * (distancia_raio + 1.0), Vector2.ONE), Color(cor, 0.7 * opacidade))
