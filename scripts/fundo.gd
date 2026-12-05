class_name Fundo
extends CanvasLayer
## Fundo ilustrado em pixel art do Laboratório Alquimista (480x270):
##   - Paralaxe apenas nos castelos e céu noturno através das janelas ogivais vazadas;
##   - Salão inteiro em camada única nítida (sem borrado de JPEG e sem paralaxe quebrado nos móveis);
##   - Sprites próprios animados em pixel art puro (zero círculos translúcidos):
##     * Lanterna com chama em 6 frames soprada pelo vento;
##     * Balões de poção roxa e verde com líquido se mexendo e bolhinhas em 6 frames;
##     * Caldeirão com borbulhas leves na superfície, brasa em pixels e fumaça roxa de pixels juntos e isolados;
##     * Bandeiras alquímicas balançando suavemente.

const LARGURA_TELA := 480
const ALTURA_TELA := 270
const PERIODO := 480

const FATOR_CASTELO_X := 0.08
const FATOR_CASTELO_Y := 0.02
const FATOR_SALAO_X := 0.14
const FATOR_SALAO_Y := 0.03

const QUADROS_LANTERNA := 6
const QUADROS_BALAO := 6

const POSICAO_CALDEIRAO := Vector2(240, 112)
const POSICOES_BANDEIRAS := [Vector2(194, 19), Vector2(345, 19)]
const POSICAO_LANTERNA := Vector2(148, 16)
const POSICAO_BALAO_ROXO := Vector2(44, 123)
const POSICAO_BALAO_VERDE := Vector2(368, 118)

## Padrões de fumaça em pixels juntos (próximo da boca) que se quebram em pixels isolados ao subir
const AGLOMERADOS_FUMACA := [
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, -1), Vector2i(0, 1)],
	[Vector2i(0, 0), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, 1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 1), Vector2i(1, -1)],
]

const PARTICULAS_MAGICAS := [
	Vector3(64, 116, 0.40),
	Vector3(122, 86, 0.30),
	Vector3(168, 108, 0.36),
	Vector3(268, 92, 0.48),
	Vector3(304, 78, 0.52),
	Vector3(362, 118, 0.34),
	Vector3(418, 84, 0.42),
	Vector3(452, 132, 0.28),
]

var camera: Camera2D
var _tela: Node2D
var _tempo := 0.0

var _textura_castelo: Texture2D
var _textura_salao: Texture2D
var _textura_caldeirao: Texture2D
var _textura_bandeira: Texture2D
var _textura_lanterna: Texture2D
var _textura_balao_roxo: Texture2D
var _textura_balao_verde: Texture2D


func _init() -> void:
	layer = -10


func _ready() -> void:
	_textura_castelo = load("res://arte/laboratorio/ceu_castelo.png")
	_textura_salao = load("res://arte/laboratorio/salao.png")
	_textura_caldeirao = load("res://arte/laboratorio/caldeirao.png")
	_textura_bandeira = load("res://arte/laboratorio/bandeira_alquimica.png")
	_textura_lanterna = load("res://arte/laboratorio/lanterna.png")
	_textura_balao_roxo = load("res://arte/laboratorio/balao_roxo.png")
	_textura_balao_verde = load("res://arte/laboratorio/balao_verde.png")

	_tela = Node2D.new()
	_tela.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tela.draw.connect(_desenhar)
	add_child(_tela)


func _process(delta: float) -> void:
	_tempo += delta
	_tela.queue_redraw()


func _desenhar() -> void:
	var centro_camera := camera.get_screen_center_position() if camera else Vector2(240, 135)
	_tela.draw_rect(Rect2(0, 0, LARGURA_TELA, ALTURA_TELA), Paleta.LABORATORIO_PAREDE_FUNDO)

	# 1. Céu noturno + castelos lá fora (paralaxe própria atrás das janelas vazadas)
	if _textura_castelo:
		_desenhar_repetido(_textura_castelo, centro_camera, FATOR_CASTELO_X, FATOR_CASTELO_Y)

	# 2. Salão inteiro em camada única firme + sprites animados presos às posições exatas dele
	var deslocamento_x := posmod(floori(centro_camera.x * FATOR_SALAO_X), PERIODO)
	var deslocamento_y := clampf(roundf((135.0 - centro_camera.y) * FATOR_SALAO_Y), -10.0, 10.0)

	for repeticao in 2:
		var x_origem := -float(deslocamento_x) + float(repeticao * PERIODO)
		if x_origem > float(LARGURA_TELA) or x_origem + float(PERIODO) < 0.0:
			continue
		var base := Vector2(x_origem, deslocamento_y)
		if _textura_salao:
			_tela.draw_texture(_textura_salao, base)
		_desenhar_elementos_animados(base)

	# 3. Poeirinhas mágicas em 1px flutuando devagar
	_desenhar_particulas_magicas()


func _desenhar_repetido(textura: Texture2D, centro_camera: Vector2, fator_x: float, fator_y: float) -> void:
	var largura := textura.get_width()
	if largura <= 0:
		return
	var deslocamento_x := posmod(floori(centro_camera.x * fator_x), largura)
	var deslocamento_y := clampf(roundf((135.0 - centro_camera.y) * fator_y), -12.0, 12.0)
	_tela.draw_texture(textura, Vector2(-float(deslocamento_x), deslocamento_y))
	if largura - deslocamento_x < LARGURA_TELA:
		_tela.draw_texture(textura, Vector2(float(largura - deslocamento_x), deslocamento_y))


func _desenhar_elementos_animados(base: Vector2) -> void:
	# --- Bandeiras alquímicas balançando de leve ao redor da haste superior ---
	if _textura_bandeira:
		var tamanho_bandeira := _textura_bandeira.get_size()
		for indice in POSICOES_BANDEIRAS.size():
			var posicao_bandeira: Vector2 = POSICOES_BANDEIRAS[indice]
			var origem_bandeira := base + posicao_bandeira
			var pivo := Vector2(roundf(origem_bandeira.x + tamanho_bandeira.x * 0.5), roundf(origem_bandeira.y + 2.0))
			var angulo := sin(_tempo * 1.35 + float(indice) * 1.9) * 0.022
			_tela.draw_set_transform(pivo, angulo, Vector2.ONE)
			_tela.draw_texture(_textura_bandeira, Vector2(-tamanho_bandeira.x * 0.5, -2.0))
		_tela.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# --- Lanterna com chama pixel art soprada pelo vento (6 frames, zero círculo translúcido) ---
	if _textura_lanterna:
		var largura_quadro := float(_textura_lanterna.get_width()) / float(QUADROS_LANTERNA)
		var altura_lanterna := float(_textura_lanterna.get_height())
		var quadro_atual := int(_tempo * 5.2) % QUADROS_LANTERNA
		var origem_lanterna := base + POSICAO_LANTERNA
		var pivo_lanterna := Vector2(roundf(origem_lanterna.x + largura_quadro * 0.5), roundf(origem_lanterna.y))
		var angulo_lanterna := sin(_tempo * 1.65) * 0.032
		_tela.draw_set_transform(pivo_lanterna, angulo_lanterna, Vector2.ONE)
		_tela.draw_texture_rect_region(
			_textura_lanterna,
			Rect2(-largura_quadro * 0.5, 0.0, largura_quadro, altura_lanterna),
			Rect2(float(quadro_atual) * largura_quadro, 0.0, largura_quadro, altura_lanterna)
		)
		_tela.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# --- Caldeirão central: fumaça em pixels juntos e isolados + borbulhas leves + brasa em pixels ---
	if _textura_caldeirao:
		var origem_caldeirao := (base + POSICAO_CALDEIRAO).round()
		var tamanho_caldeirao := _textura_caldeirao.get_size()
		var boca_caldeirao := origem_caldeirao + Vector2(tamanho_caldeirao.x * 0.5, 11.0)
		_desenhar_fumaca_pixels(boca_caldeirao)
		_tela.draw_texture(_textura_caldeirao, origem_caldeirao)
		_desenhar_borbulhas_caldeirao(boca_caldeirao)
		_desenhar_brasas_fornalha(origem_caldeirao + Vector2(tamanho_caldeirao.x * 0.5, tamanho_caldeirao.y - 10.0))

	# --- Balões de vidro de poção (roxo e verde): líquido se mexendo + bolhinhas nos 6 frames ---
	_desenhar_balao_animado(_textura_balao_roxo, base + POSICAO_BALAO_ROXO, 0.0)
	_desenhar_balao_animado(_textura_balao_verde, base + POSICAO_BALAO_VERDE, 2.5)


## Fumaça roxa em pixel art puro: aglomerados de pixels juntos perto da boca que se partem em
## pixels isolados enquanto sobem e curvam suavemente no ar (sem draw_circle).
func _desenhar_fumaca_pixels(boca: Vector2) -> void:
	for indice in 10:
		var ciclo := fmod(_tempo * 0.30 + float(indice) * 0.10, 1.0)
		var deslocamento_base_x := float((indice * 11) % 30) - 15.0
		var curva_x := sin(ciclo * TAU * 0.9 + float(indice) * 1.7) * (3.0 + ciclo * 9.0)
		var centro := Vector2(roundf(boca.x + deslocamento_base_x + curva_x), roundf(boca.y - 3.0 - ciclo * 62.0))
		var padrao: Array = AGLOMERADOS_FUMACA[indice % AGLOMERADOS_FUMACA.size()]

		if ciclo < 0.45:
			# Perto da boca: pixels juntos formando pequenos cachos de vapor mágico (blocos de 2x2 e 1x1)
			var opacidade := clampf(ciclo / 0.14, 0.0, 1.0) * 0.78
			for passo in padrao.size():
				var offset_pixel: Vector2i = padrao[passo]
				var cor := Paleta.LABORATORIO_MAGIA_MEIO if passo < 2 else Paleta.LABORATORIO_MAGIA_ESCURA
				_tela.draw_rect(Rect2(centro + Vector2(offset_pixel) * 2.0, Vector2(2, 2)), Color(cor, opacidade))
		elif ciclo < 0.76:
			# Meio do caminho: o cacho se abre em 2-3 pixels menores se afastando
			var separacao := (ciclo - 0.45) / 0.31
			var opacidade_meio := (1.0 - separacao * 0.45) * 0.68
			for passo in 3:
				var offset_meio: Vector2i = padrao[passo]
				var espalho := Vector2(offset_meio) * (1.0 + separacao * 3.0)
				var cor_meio := Paleta.LABORATORIO_MAGIA_LUZ if passo == 0 else Paleta.LABORATORIO_MAGIA_MEIO
				var tamanho_pixel := 2.0 if passo == 0 and separacao < 0.45 else 1.0
				_tela.draw_rect(Rect2((centro + espalho).round(), Vector2(tamanho_pixel, tamanho_pixel)), Color(cor_meio, opacidade_meio))
		else:
			# Alto: pixels isolados de 1x1 sumindo devagar no ar
			var fim := (ciclo - 0.76) / 0.24
			var opacidade_fim := (1.0 - fim) * 0.62
			_tela.draw_rect(Rect2(centro, Vector2.ONE), Color(Paleta.LABORATORIO_MAGIA_LUZ, opacidade_fim))
			if indice % 2 == 0:
				var vizinho_isolado := centro + Vector2(3.0 + roundf(fim * 3.0), -2.0)
				_tela.draw_rect(Rect2(vizinho_isolado, Vector2.ONE), Color(Paleta.LABORATORIO_MAGIA_MEIO, opacidade_fim * 0.8))


## Borbulhas leves estourando na superfície roxa do caldeirão (só pixels 1x1, sem círculos lisos)
func _desenhar_borbulhas_caldeirao(boca: Vector2) -> void:
	const POSICOES_X := [-18.0, -9.0, 0.0, 10.0, 17.0]
	for indice in POSICOES_X.size():
		var ciclo := fmod(_tempo * 0.85 + float(indice) * 0.23, 1.0)
		var x_bolha := roundf(boca.x + POSICOES_X[indice])
		var y_bolha := roundf(boca.y - 2.0 - ciclo * 3.0)
		if ciclo < 0.35:
			# Bolhinha nascendo (2x2 pixel com pontinho de luz)
			_tela.draw_rect(Rect2(x_bolha, y_bolha, 2, 2), Paleta.LABORATORIO_MAGIA_MEIO)
			_tela.draw_rect(Rect2(x_bolha, y_bolha, 1, 1), Paleta.LABORATORIO_MAGIA_BRILHO)
		elif ciclo < 0.68:
			# Bolha cheia (3x3 pixel em cruz/aro com reflexo branco)
			_tela.draw_rect(Rect2(x_bolha, y_bolha - 1, 2, 1), Paleta.LABORATORIO_MAGIA_LUZ)
			_tela.draw_rect(Rect2(x_bolha - 1, y_bolha, 1, 2), Paleta.LABORATORIO_MAGIA_LUZ)
			_tela.draw_rect(Rect2(x_bolha + 2, y_bolha, 1, 2), Paleta.LABORATORIO_MAGIA_MEIO)
			_tela.draw_rect(Rect2(x_bolha, y_bolha + 2, 2, 1), Paleta.LABORATORIO_MAGIA_ESCURA)
			_tela.draw_rect(Rect2(x_bolha, y_bolha, 1, 1), Paleta.LABORATORIO_MAGIA_BRILHO)
		elif ciclo < 0.82:
			# Estourou: 3 pixels minúsculos se espalhando
			_tela.draw_rect(Rect2(x_bolha - 1, y_bolha - 1, 1, 1), Paleta.LABORATORIO_MAGIA_BRILHO)
			_tela.draw_rect(Rect2(x_bolha + 2, y_bolha - 1, 1, 1), Paleta.LABORATORIO_MAGIA_LUZ)
			_tela.draw_rect(Rect2(x_bolha + 1, y_bolha + 1, 1, 1), Paleta.LABORATORIO_MAGIA_MEIO)


## Brasinhas 1x1 piscando discretamente dentro da fornalha sob o caldeirão
func _desenhar_brasas_fornalha(centro_fornalha: Vector2) -> void:
	for indice in 4:
		var fase := int(_tempo * 6.0 + float(indice) * 2.0) % 5
		if fase >= 3:
			continue
		var x_brasa := roundf(centro_fornalha.x - 6.0 + float(indice) * 4.0)
		var y_brasa := roundf(centro_fornalha.y - float(fase % 2))
		var cor_brasa := Paleta.OURO_LUZ if fase == 0 else Paleta.LABORATORIO_BRASA
		_tela.draw_rect(Rect2(x_brasa, y_brasa, 1, 1), cor_brasa)


func _desenhar_balao_animado(textura: Texture2D, origem: Vector2, atraso: float) -> void:
	if textura == null:
		return
	var largura_quadro := float(textura.get_width()) / float(QUADROS_BALAO)
	var altura_balao := float(textura.get_height())
	var quadro_atual := int((_tempo + atraso) * 3.8) % QUADROS_BALAO
	var posicao := origem.round()
	_tela.draw_texture_rect_region(
		textura,
		Rect2(posicao.x, posicao.y, largura_quadro, altura_balao),
		Rect2(float(quadro_atual) * largura_quadro, 0.0, largura_quadro, altura_balao),
		Color(0.92, 0.90, 0.96, 1.0)
	)


func _desenhar_particulas_magicas() -> void:
	for particula: Vector3 in PARTICULAS_MAGICAS:
		var x_particula := fmod(particula.x + _tempo * (2.5 + particula.z * 4.0), float(LARGURA_TELA))
		var y_particula := particula.y + sin(_tempo * 1.5 + particula.x * 0.08) * 4.0
		var opacidade := 0.30 + 0.35 * sin(_tempo * 2.2 + particula.y)
		var cor := Paleta.LABORATORIO_MAGIA_LUZ if int(particula.x) % 2 == 0 else Paleta.OURO_LUZ
		_tela.draw_rect(Rect2(roundf(x_particula), roundf(y_particula), 1, 1), Color(cor, opacidade))
