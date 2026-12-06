@tool
class_name PixelPerdido
extends Area2D
## Pixel Perdido: o colecionável escondido da fase (um por fase, normalmente num segredo).
## Para usar: arraste res://cenas/pixel_perdido.tscn para dentro da fase, como a Bandeira.
## Coleta no estilo Celeste: ao encostar, ele passa a voar acima da slime, seguindo com um pequeno
## atraso. Só é coletado de verdade (salvo) quando ela chega à bandeira. Se a run acabar antes,
## ele voa de volta para o lugar. Já achado numa partida anterior, aparece translúcido.
## Estourou o tempo para levar ele (ouro + bônus), ele vai embora da fase (treme, sobe em ziguezague
## deixando faíscas, pisca e some no céu) e só volta na run seguinte.
## Fora do lugar (seguindo a slime, voltando ou ido embora), deixa uma silhueta apagada onde estava.

signal tocado(corpo: Node)

enum Estado { NO_LUGAR, SEGUINDO, VOLTANDO, COLETADO, INDO_EMBORA }

## Cores do Pixel Prismático: o arco-íris claro, uma por vez (vermelho, laranja, amarelo, verde,
## ciano, azul, violeta)
const CORES := [
	Color("ff7b7b"),
	Color("ffb86b"),
	Color("fff27a"),
	Color("8dff8f"),
	Color("7be3ff"),
	Color("8aa5ff"),
	Color("d08bff"),
]
const ALTURA_ACIMA_DA_SLIME := 18.0  ## quantos px acima do centro da slime ele voa
const ATRASO_PARA_TRAS := 8.0  ## px para trás do lado em que a slime olha (fica "puxado" por ela)
const SUAVIDADE_SEGUIR := 7.0  ## quanto maior, menor o atraso para alcançar a slime
const VELOCIDADE_VOLTA := 260.0  ## px/s voando de volta para o lugar quando a run acaba
const TREMOR_EMBORA := 0.4  ## segundos tremendo antes de ir embora
const DURACAO_EMBORA := 1.6  ## segundos do tremor até sumir
const ACELERACAO_EMBORA := 420.0  ## px/s² subindo
const TAMANHO_RASTRO_EMBORA := 8  ## faíscas que ficam para trás

var ja_achado := false  ## achado numa partida anterior (fica translúcido, mas ainda dá para levar)
var estado := Estado.NO_LUGAR
var _tempo := 0.0
var _posicao_inicial := Vector2.ZERO
var _slime: Slime
var _tempo_embora := 0.0
var _origem_embora := Vector2.ZERO
var _rastro_embora: Array[Vector2] = []  # posições globais recentes enquanto sobe
# marca do lugar de origem; irmã (não filha) para continuar visível com ele escondido
var _silhueta: Node2D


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
	if Engine.is_editor_hint():
		return
	_silhueta = Node2D.new()
	_silhueta.name = "SilhuetaPixelPerdido"
	_silhueta.position = position
	# junto do rastro: atrás da slime e da parede falsa fechada (não entrega segredo)
	_silhueta.z_index = 1
	_silhueta.visible = false
	_silhueta.draw.connect(_desenhar_silhueta)
	get_parent().add_child.call_deferred(_silhueta)
	tree_exiting.connect(
		func() -> void:
			if is_instance_valid(_silhueta):
				_silhueta.queue_free()
	)


func _process(delta: float) -> void:
	_tempo += delta
	if not Engine.is_editor_hint():
		match estado:
			Estado.SEGUINDO:
				if is_instance_valid(_slime):
					var alvo := (
						_slime.global_position
						+ Vector2(-_slime.olhar * ATRASO_PARA_TRAS, -ALTURA_ACIMA_DA_SLIME)
					)
					# Aproximação exponencial: anda uma fração
					# da distância por quadro (atraso suave)
					global_position = global_position.lerp(
						alvo, 1.0 - exp(-SUAVIDADE_SEGUIR * delta)
					)
			Estado.VOLTANDO:
				position = position.move_toward(_posicao_inicial, VELOCIDADE_VOLTA * delta)
				if position == _posicao_inicial:
					_ficar_no_lugar()
			Estado.INDO_EMBORA:
				_animar_ida(delta)
		if is_instance_valid(_silhueta):
			_silhueta.visible = mostra_silhueta()
			if _silhueta.visible:
				_silhueta.queue_redraw()
	queue_redraw()


## Fora do lugar e ainda na fase (coletado na bandeira não deixa marca)
func mostra_silhueta() -> bool:
	return estado != Estado.NO_LUGAR and estado != Estado.COLETADO


## Silhueta do lugar de origem: a moldura 3x3 vazia e os 4 raios em cruz, apagados e respirando
## devagar, com o prazo do Pixel Perfeito em cima (relógio + tempo no formato do cronômetro da run)
func _desenhar_silhueta() -> void:
	var opacidade := 0.35 + 0.15 * sin(_tempo * 2.5)
	var cor_contorno := Color(Paleta.MEDALHA_CONTORNO, opacidade)
	var cor_marca := Color(Paleta.cor_prisma(), opacidade * 0.7)
	for borda: Rect2 in [
		Rect2(-1, -1, 3, 1), Rect2(-1, 1, 3, 1), Rect2(-1, 0, 1, 1), Rect2(1, 0, 1, 1)
	]:
		_silhueta.draw_rect(borda, cor_contorno)
	for direcao: Vector2 in [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]:
		_silhueta.draw_rect(Rect2(direcao * 4.0, Vector2.ONE), cor_marca)
	var fase := get_parent() as Fase
	if not fase:
		return
	var prazo := EstiloInterface.texto_recorde(fase.limite_medalha(Fase.Medalha.PIXEL_PERFEITO))
	var largura_icone := 7.0
	var largura_total := largura_icone + 2.0 + float(FontePixel.largura_linha(prazo))
	var origem := Vector2(-floorf(largura_total * 0.5), -16.0)
	EstiloInterface.desenhar_icone(_silhueta, "relogio", origem, cor_marca)
	FontePixel.desenhar(
		_silhueta,
		prazo,
		origem + Vector2(largura_icone + 2.0, 0.0),
		cor_marca,
		1,
		HORIZONTAL_ALIGNMENT_LEFT,
		0.0,
		cor_contorno
	)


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


## O tempo para levar ele acabou: vai embora da fase (na run seguinte, Fase chama voltar(true)).
## discreto: some na hora, sem voo (escondido num segredo ainda fechado, não pode entregar o lugar)
func ir_embora(discreto := false) -> void:
	_slime = null
	estado = Estado.INDO_EMBORA
	visible = not discreto
	_tempo_embora = DURACAO_EMBORA if discreto else 0.0
	_origem_embora = global_position
	_rastro_embora.clear()
	set_deferred("monitoring", false)


func esta_indo_embora() -> bool:
	return estado == Estado.INDO_EMBORA


func _animar_ida(delta: float) -> void:
	if not visible:
		return
	_tempo_embora += delta
	if _tempo_embora < TREMOR_EMBORA:
		# Treme no lugar, cada vez mais forte ("vai fugir")
		var forca := ceilf(2.0 * _tempo_embora / TREMOR_EMBORA)
		global_position = (
			_origem_embora + Vector2(forca if int(_tempo_embora * 30.0) % 2 == 0 else -forca, 0.0)
		)
		return
	# Sobe acelerando em ziguezague, deixando faíscas para trás
	var subida := _tempo_embora - TREMOR_EMBORA
	var altura := 0.5 * ACELERACAO_EMBORA * subida * subida + 30.0 * subida
	var ziguezague := sin(subida * 14.0) * minf(10.0, subida * 24.0)
	global_position = _origem_embora + Vector2(ziguezague, -altura)
	_rastro_embora.push_front(global_position)
	if _rastro_embora.size() > TAMANHO_RASTRO_EMBORA:
		_rastro_embora.pop_back()
	if _tempo_embora >= DURACAO_EMBORA:
		visible = false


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
	# Indo embora: no fim pisca até sumir; as faíscas do rastro ficam para trás, apagando
	if estado == Estado.INDO_EMBORA:
		for indice in _rastro_embora.size():
			if indice % 2 == 1:
				continue
			var faisca := (_rastro_embora[indice] - global_position).round()
			var cor_rastro: Color = CORES[(indice / 2 + int(_tempo * 10.0)) % CORES.size()]
			draw_rect(
				Rect2(faisca, Vector2.ONE),
				Color(cor_rastro, 1.0 - float(indice) / float(TAMANHO_RASTRO_EMBORA))
			)
		if _tempo_embora > DURACAO_EMBORA - 0.5 and int(_tempo_embora * 16.0) % 2 == 0:
			return
	# Desenha alinhado à grade de pixels mesmo quando
	# o nó está em posição quebrada (seguindo a slime)
	var ajuste_grade := global_position.round() - global_position
	# Parado, flutua 1 px para cima e para baixo em degraus inteiros
	var flutuar := (
		(-1.0 if int(_tempo * 2.5) % 2 == 0 else 0.0) if estado == Estado.NO_LUGAR else 0.0
	)
	var centro := ajuste_grade + Vector2(0.0, flutuar)
	var opacidade := 0.45 if ja_achado and estado == Estado.NO_LUGAR else 1.0
	var cor: Color = CORES[int(_tempo * 6.0) % CORES.size()]

	# Brilho em losango (pixel art) na cor do momento, pulsando: destaque de bônus, diferente
	# do anel dourado da Chave. Seguindo a slime fica menor, para não poluir a tela.
	var raio_brilho := 5 if estado == Estado.NO_LUGAR else 3
	if estado == Estado.NO_LUGAR and int(_tempo * 3.0) % 2 == 0:
		raio_brilho += 1
	for y in range(-raio_brilho, raio_brilho + 1):
		for x in range(-raio_brilho, raio_brilho + 1):
			var distancia := absi(x) + absi(y)
			if distancia < 2 or distancia > raio_brilho:
				continue
			var intensidade := 1.0 - float(distancia - 2) / float(maxi(1, raio_brilho - 1))
			draw_rect(
				Rect2(centro + Vector2(x, y), Vector2.ONE),
				Color(cor, (0.22 + 0.48 * intensidade) * opacidade)
			)

	# Moldura escura de 3x3 e o pixel no meio, trocando de cor
	draw_rect(
		Rect2(centro - Vector2(1, 1), Vector2(3, 3)), Color(Paleta.MEDALHA_CONTORNO, opacidade)
	)
	draw_rect(Rect2(centro, Vector2.ONE), Color(cor, opacidade))

	# Raios de 2 px que piscam alternando cruz e diagonal, mais longe quando parado
	var quadro := int(_tempo * 8.0) % 4
	var distancia_raio := 5.0 if estado == Estado.NO_LUGAR else 4.0
	var direcoes := (
		[Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]
		if quadro < 2
		else [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	)
	if quadro >= 2:
		distancia_raio -= 1.0  # diagonal: encosta 1 px para ficar com o mesmo alcance visual
	var cor_faisca := Color(Paleta.PORTAL_NUCLEO if quadro % 2 == 0 else cor, opacidade)
	for direcao: Vector2 in direcoes:
		draw_rect(Rect2(centro + direcao * distancia_raio, Vector2.ONE), cor_faisca)
		draw_rect(
			Rect2(centro + direcao * (distancia_raio + 1.0), Vector2.ONE),
			Color(cor, 0.7 * opacidade)
		)
