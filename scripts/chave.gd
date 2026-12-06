@tool
class_name Chave
extends Area2D
## Chave: chave dourada ornamentada que abre os Blocos de Chave da fase (a passagem até a bandeira).
## Para usar: arraste res://cenas/chave.tscn para dentro da fase e coloque Blocos de Chave
## (res://cenas/bloco_chave.tscn) fechando o caminho.
## Ao encostar, ela voa em arco luminoso até a fechadura do bloco trancado mais perto,
## encaixa, gira com clarão dourado e destranca todos os blocos em onda radial antes da slime
## chegar lá. Se a run acabar, a chave volta voando para o lugar e os blocos trancam de novo.

signal tocado(corpo: Node)
signal destrancou(bloco: Node2D)

enum Estado { NO_LUGAR, VOLTANDO, INDO_PARA_FECHADURA, GIRANDO, USADA }

## Desenho da chave dourada (16x8):
## K = contorno escuro, S = ouro escuro (sombra), G = ouro luz, L = brilho creme, . = vazio
const DESENHO := [
	"..KKKK..........",
	".KLGGGK.........",
	"KLGKKGGKKKKKKKK.",
	"KGK..KGLLGGGGGGK",
	"KSK..KGGSSSSSSSK",
	"KSSKKSSKKGKKKGGK",
	".KSSSSK.KSK.KSSK",
	"..KKKK..KKK.KKKK",
]
const VELOCIDADE_VOLTA := 320.0
## px/s médios do voo em arco até a fechadura (vence até o pulo pós-portal)
const VELOCIDADE_ATE_FECHADURA := 560.0
const DURACAO_VOO_MINIMA := 0.18
const DURACAO_VOO_MAXIMA := 0.34
const DURACAO_GIRO := 0.20  ## encaixe + giro suave com sobressalto + clique dourado na fechadura

const RAIO_AURA := 10  ## raio (px) do anel da aura em volta da chave parada
const LIMITE_RASTRO_VOO := 12  ## pontos do rastro dourado deixado atrás da chave voando

var estado := Estado.NO_LUGAR
var _tempo := 0.0
var _tempo_giro := 0.0
var _posicao_inicial := Vector2.ZERO
var _bloco_alvo: Node2D
var _espelhada := false  # chave apontando para a esquerda (fechadura à esquerda dela)
var _voo: Tween
var _origem_voo := Vector2.ZERO
var _controle_voo := Vector2.ZERO
var _destino_voo := Vector2.ZERO
var _angulo_voo := 0.0
var _rastro_voo: Array[Vector2] = []


func _init() -> void:
	collision_layer = 0
	collision_mask = 4  # só a slime
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 4
	var forma := CollisionShape2D.new()
	var retangulo := RectangleShape2D.new()
	retangulo.size = Vector2(16, 12)
	forma.shape = retangulo
	add_child(forma)
	body_entered.connect(func(corpo: Node) -> void: tocado.emit(corpo))


func _ready() -> void:
	_posicao_inicial = position


func _process(delta: float) -> void:
	_tempo += delta
	if not Engine.is_editor_hint():
		match estado:
			Estado.VOLTANDO:
				position = position.move_toward(_posicao_inicial, VELOCIDADE_VOLTA * delta)
				if position == _posicao_inicial:
					_ficar_no_lugar()
			Estado.INDO_PARA_FECHADURA:
				_rastro_voo.push_front(global_position)
				if _rastro_voo.size() > LIMITE_RASTRO_VOO:
					_rastro_voo.pop_back()
			Estado.GIRANDO:
				_tempo_giro += delta
				if not _rastro_voo.is_empty():
					_rastro_voo.pop_back()
				if _tempo_giro >= DURACAO_GIRO:
					estado = Estado.USADA
					_rastro_voo.clear()
					visible = false
					destrancou.emit(_bloco_alvo)
	queue_redraw()


## Voa em arco suave inclinando no trajeto até a fechadura, encaixa e gira com clarão dourado
func ir_para_fechadura(bloco: Node2D, centro_fechadura: Vector2) -> void:
	set_deferred("monitoring", false)
	_bloco_alvo = bloco
	estado = Estado.INDO_PARA_FECHADURA
	_espelhada = centro_fechadura.x < global_position.x
	_origem_voo = global_position
	var direcao_entrada := -1.0 if _espelhada else 1.0
	_destino_voo = centro_fechadura + Vector2(-3.0 * direcao_entrada, 0.0)
	var distancia := _origem_voo.distance_to(_destino_voo)
	var altura_arco := minf(distancia * 0.24, 36.0)
	_controle_voo = (_origem_voo + _destino_voo) * 0.5 + Vector2(0.0, -altura_arco)
	_angulo_voo = 0.0
	_rastro_voo.clear()
	_rastro_voo.append(global_position)
	var duracao := clampf(
		distancia / VELOCIDADE_ATE_FECHADURA, DURACAO_VOO_MINIMA, DURACAO_VOO_MAXIMA
	)
	_voo = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_voo.tween_method(_atualizar_voo, 0.0, 1.0, duracao)
	_voo.tween_callback(
		func() -> void:
			global_position = centro_fechadura
			_angulo_voo = 0.0
			estado = Estado.GIRANDO
			_tempo_giro = 0.0
	)


func _atualizar_voo(progresso: float) -> void:
	var inverso := 1.0 - progresso
	global_position = (
		inverso * inverso * _origem_voo
		+ 2.0 * inverso * progresso * _controle_voo
		+ progresso * progresso * _destino_voo
	)
	# Inclinação suave acompanhando a tangente do arco, nivelando na chegada à fechadura
	var tangente := (
		2.0 * inverso * (_controle_voo - _origem_voo)
		+ 2.0 * progresso * (_destino_voo - _controle_voo)
	)
	if tangente.length_squared() > 1.0:
		var inclinacao := clampf(atan2(tangente.y, maxf(absf(tangente.x), 24.0)), -0.45, 0.45)
		var fator_nivelamento := clampf((1.0 - progresso) / 0.25, 0.0, 1.0)
		_angulo_voo = inclinacao * fator_nivelamento * (-1.0 if _espelhada else 1.0)


func voltar(imediato := false) -> void:
	if _voo and _voo.is_valid():
		_voo.kill()
	_bloco_alvo = null
	_espelhada = false
	_angulo_voo = 0.0
	_rastro_voo.clear()
	visible = true
	if imediato:
		position = _posicao_inicial
		_ficar_no_lugar()
	else:
		estado = Estado.VOLTANDO


func esta_no_lugar() -> bool:
	return estado == Estado.NO_LUGAR


func _ficar_no_lugar() -> void:
	estado = Estado.NO_LUGAR
	_espelhada = false
	_angulo_voo = 0.0
	_rastro_voo.clear()
	set_deferred("monitoring", true)


func _draw() -> void:
	var ajuste_grade := global_position.round() - global_position
	var flutuar := roundf(sin(_tempo * 3.2) * 1.4) if estado == Estado.NO_LUGAR else 0.0
	var origem := ajuste_grade + Vector2(0.0, flutuar)
	# Rastro luminoso em cometa dourado enquanto voa até a fechadura
	if not _rastro_voo.is_empty():
		_desenhar_rastro_voo()
	if estado == Estado.NO_LUGAR:
		_desenhar_aura(ajuste_grade)
	elif estado == Estado.GIRANDO:
		_desenhar_efeito_destrancar(ajuste_grade)

	# Calcula posição, rotação, escala e brilho conforme o estado atual
	var deslocamento := origem
	var angulo := 0.0
	var escala := Vector2.ONE
	var intensidade_clarao := 0.0

	if estado == Estado.INDO_PARA_FECHADURA:
		angulo = _angulo_voo
	elif estado == Estado.GIRANDO:
		var progresso := clampf(_tempo_giro / DURACAO_GIRO, 0.0, 1.0)
		var direcao_entrada := -1.0 if _espelhada else 1.0
		if progresso < 0.25:
			# Tempo 1: encaixe deslizando 3 px para dentro da fechadura com leve impulso
			var etapa := progresso / 0.25
			var curva := 1.0 - pow(1.0 - etapa, 2.0)
			deslocamento += Vector2(lerpf(-3.0, 0.0, curva) * direcao_entrada, 0.0)
			escala = Vector2(lerpf(1.08, 0.94, etapa), lerpf(0.94, 1.06, etapa))
			intensidade_clarao = etapa * 0.25
		elif progresso < 0.80:
			# Tempo 2: giro mecânico suave de 0° a 90° com
			# sobressalto (overshoot) e brilho crescente
			var etapa := (progresso - 0.25) / 0.55
			var sobressalto := 1.0 + 2.1 * pow(etapa - 1.0, 3.0) + 1.1 * pow(etapa - 1.0, 2.0)
			angulo = sobressalto * (PI * 0.5) * direcao_entrada
			var pulso := sin(etapa * PI) * 0.14
			escala = Vector2(1.0 + pulso, 1.0 + pulso)
			intensidade_clarao = lerpf(0.25, 0.75, etapa)
		else:
			# Tempo 3: clique final luminoso (pop + dissipação rápida ao abrir o portão)
			var etapa := (progresso - 0.80) / 0.20
			angulo = (PI * 0.5) * direcao_entrada
			var fator_escala := lerpf(1.22, 0.55, etapa)
			escala = Vector2(fator_escala, fator_escala)
			intensidade_clarao = 1.0

	draw_set_transform(deslocamento, angulo, escala)
	_desenhar_corpo_chave(intensidade_clarao)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _desenhar_corpo_chave(intensidade_clarao: float) -> void:
	var brilho_corrente := int(_tempo * 12.0) % 24 if estado == Estado.NO_LUGAR else -1
	for linha in DESENHO.size():
		var texto_linha: String = DESENHO[linha]
		for coluna in texto_linha.length():
			var simbolo := texto_linha[coluna]
			if simbolo == ".":
				continue
			var cor := Paleta.MEDALHA_CONTORNO
			if simbolo == "S":
				cor = Paleta.OURO_ESCURO
			elif simbolo == "G":
				cor = Paleta.OURO_LUZ
			elif simbolo == "L":
				cor = Paleta.PORTAL_NUCLEO
			# Reflexo metálico correndo em diagonal pela chave parada
			if (
				estado == Estado.NO_LUGAR
				and simbolo != "K"
				and brilho_corrente >= 0
				and brilho_corrente < 18
			):
				if coluna + linha == brilho_corrente:
					cor = Paleta.PORTAL_NUCLEO
			# Clarão crescente no giro final na fechadura
			if intensidade_clarao > 0.0 and simbolo != "K":
				if intensidade_clarao >= 0.9:
					cor = Paleta.PORTAL_NUCLEO
				elif intensidade_clarao > 0.45 and simbolo == "G":
					cor = Paleta.PORTAL_NUCLEO
				elif intensidade_clarao > 0.35 and simbolo == "S":
					cor = Paleta.OURO_LUZ
			var x := coluna - 8
			var y := linha - 4
			if _espelhada:
				x = -x - 1
			draw_rect(Rect2(Vector2(x, y), Vector2.ONE), cor)


func _desenhar_rastro_voo() -> void:
	var total := _rastro_voo.size()
	for indice in total:
		var peso := 1.0 - float(indice) / float(maxi(total, 1))
		var deslocamento := (_rastro_voo[indice] - global_position).round()
		var tamanho := 2 if peso > 0.55 else 1
		var cor_base := (
			Paleta.PORTAL_NUCLEO
			if peso > 0.65
			else (Paleta.OURO_LUZ if peso > 0.25 else Paleta.OURO_ESCURO)
		)
		var ajuste_centro := Vector2(1.0, 1.0) if tamanho == 2 else Vector2.ZERO
		draw_rect(
			Rect2(deslocamento - ajuste_centro, Vector2(tamanho, tamanho)),
			Color(cor_base, peso * 0.9)
		)
		# Pequenas faíscas alternadas ladeando o rastro
		if indice % 3 == 1 and peso > 0.3:
			var desvio_y := -2.0 if indice % 2 == 0 else 2.0
			draw_rect(
				Rect2(deslocamento + Vector2(0.0, desvio_y), Vector2.ONE),
				Color(Paleta.PORTAL_NUCLEO, peso * 0.7)
			)


## Efeito visual enquanto a chave encaixa, gira e dá o clique final dentro da fechadura
func _desenhar_efeito_destrancar(centro: Vector2) -> void:
	var progresso := clampf(_tempo_giro / DURACAO_GIRO, 0.0, 1.0)
	# Halo suave dourado aquecendo em volta da fechadura
	var raio_disco := lerpf(4.0, 10.0, progresso)
	var alfa_disco := sin(progresso * PI) * 0.26
	for y in range(-10, 11):
		for x in range(-10, 11):
			if Vector2(x, y).length() <= raio_disco:
				draw_rect(
					Rect2(centro + Vector2(x, y), Vector2.ONE), Color(Paleta.OURO_LUZ, alfa_disco)
				)
	# Anel de faíscas girando junto com o movimento da chave
	var raio_anel := lerpf(5.0, 11.0, progresso)
	var alfa_anel := clampf(1.15 - progresso, 0.0, 1.0) * 0.95
	for indice in 12:
		var angulo := TAU * float(indice) / 12.0 + progresso * PI * 0.9
		var ponto := (centro + Vector2(cos(angulo), sin(angulo)) * raio_anel).round()
		var cor := Paleta.PORTAL_NUCLEO if indice % 3 == 0 else Paleta.OURO_LUZ
		draw_rect(Rect2(ponto, Vector2.ONE), Color(cor, alfa_anel))
	# Estrela em cruz no clique final (últimos 30% do giro)
	if progresso > 0.70:
		var etapa_estrela := (progresso - 0.70) / 0.30
		var alcance := int(roundf(lerpf(3.0, 11.0, sin(etapa_estrela * PI * 0.85))))
		var cor_estrela := Paleta.PORTAL_NUCLEO if etapa_estrela < 0.6 else Paleta.OURO_LUZ
		draw_rect(Rect2(centro.x - alcance, centro.y, alcance * 2 + 1, 1), cor_estrela)
		draw_rect(Rect2(centro.x, centro.y - alcance, 1, alcance * 2 + 1), cor_estrela)


## Aura circular em pixel art enquanto a chave espera ser pega: disco dourado bem suave, anel
## tracejado que gira devagar e "respira" 1 px, e 3 brilhos dando a volta.
func _desenhar_aura(centro: Vector2) -> void:
	var raio := RAIO_AURA + (1 if int(_tempo * 2.0) % 2 == 0 else 0)
	var passo_giro := int(_tempo * 4.0)
	for y in range(-raio - 1, raio + 2):
		for x in range(-raio - 1, raio + 2):
			var distancia := Vector2(x, y).length()
			if distancia < raio - 0.5:
				draw_rect(Rect2(centro + Vector2(x, y), Vector2.ONE), Color(Paleta.OURO_LUZ, 0.14))
			elif distancia < raio + 0.5:
				# Tracejado de 12 traços iguais que andam com o tempo (parece girar)
				var setor := int((atan2(y, x) + PI) / TAU * 24.0)
				if (setor + passo_giro) % 2 == 0:
					draw_rect(
						Rect2(centro + Vector2(x, y), Vector2.ONE), Color(Paleta.OURO_LUZ, 0.85)
					)
	for indice in 3:
		var angulo := _tempo * 1.6 + float(indice) * TAU / 3.0
		var ponto := (Vector2(cos(angulo), sin(angulo)) * float(raio)).round()
		draw_rect(Rect2(centro + ponto, Vector2.ONE), Paleta.PORTAL_NUCLEO)
