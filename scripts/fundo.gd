class_name Fundo
extends CanvasLayer
## Fundo do Matagal em camadas de paralaxe pixel-perfect (480x270):
## céu ensolarado com faixas pontilhadas, nuvens blocadas, montanhas nevadas facetadas,
## serra azulada, colinas verdes e linha de mato. Cada camada é assada uma única vez
## numa textura repetível (PERIODO = 640 px) e deslocada em pixels inteiros.

const LARGURA_TELA := 480
const ALTURA_TELA := 270
const PERIODO := 640

var camera: Camera2D
var _tela: Node2D
var _tempo := 0.0
var _textura_ceu: ImageTexture
var _camadas: Array[Dictionary] = []  # {textura: ImageTexture, fator_x: float, fator_y: float}

const NUVENS := [
	Vector3i(24, 18, 52),
	Vector3i(150, 40, 34),
	Vector3i(274, 14, 62),
	Vector3i(408, 32, 42),
	Vector3i(538, 20, 50),
]


func _init() -> void:
	layer = -10


func _ready() -> void:
	_assar_camadas()
	_tela = Node2D.new()
	_tela.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tela.draw.connect(_desenhar)
	add_child(_tela)


func _process(delta: float) -> void:
	_tempo += delta
	_tela.queue_redraw()


func _hash(numero: int) -> float:
	var valor := (numero * 374761393) & 0x7fffffff
	valor = ((valor ^ (valor >> 13)) * 1274126177) & 0x7fffffff
	return float(valor ^ (valor >> 16)) / 2147483647.0


func _distancia_ciclica(x: int, pico_x: int) -> int:
	var distancia_x := (x - pico_x) % PERIODO
	if distancia_x > PERIODO / 2:
		distancia_x -= PERIODO
	elif distancia_x < -PERIODO / 2:
		distancia_x += PERIODO
	return distancia_x


func _assar_camadas() -> void:
	_textura_ceu = _pintar_ceu()
	var picos_longe := [
		Vector3(58, 56, 1.05),
		Vector3(176, 84, 1.32),
		Vector3(296, 42, 0.92),
		Vector3(442, 74, 1.15),
		Vector3(568, 58, 1.08),
	]
	var picos_meio := [
		Vector3(24, 108, 0.92),
		Vector3(142, 94, 0.86),
		Vector3(264, 118, 1.06),
		Vector3(382, 90, 0.84),
		Vector3(520, 106, 0.90),
	]
	_camadas = [
		{
			"textura": _pintar_montanhas(picos_longe, Paleta.MONTE_LONGE_LUZ, Paleta.MONTE_LONGE_SOMBRA, Paleta.NEVE_LUZ, Paleta.NEVE_SOMBRA, 20, 1),
			"fator_x": 0.08, "fator_y": 0.02,
		},
		{
			"textura": _pintar_montanhas(picos_meio, Paleta.MONTE_MEIO_LUZ, Paleta.MONTE_MEIO_SOMBRA, Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 2),
			"fator_x": 0.16, "fator_y": 0.04,
		},
		{
			"textura": _pintar_colinas(),
			"fator_x": 0.28, "fator_y": 0.07,
		},
		{
			"textura": _pintar_mato(),
			"fator_x": 0.44, "fator_y": 0.10,
		},
	]


func _pintar_ceu() -> ImageTexture:
	var imagem := Image.create(LARGURA_TELA, ALTURA_TELA, false, Image.FORMAT_RGBA8)
	for y in ALTURA_TELA:
		for x in LARGURA_TELA:
			var cor := Paleta.CEU_TOPO
			var xadrez_1px := (x + y) % 2 == 0
			if y >= 168:
				cor = Paleta.CEU_HORIZONTE
			elif y >= 162:
				cor = Paleta.CEU_HORIZONTE if xadrez_1px else Paleta.CEU_MEIO
			elif y >= 126:
				cor = Paleta.CEU_MEIO
			elif y >= 120:
				cor = Paleta.CEU_MEIO if xadrez_1px else Paleta.CEU_TOPO
			imagem.set_pixel(x, y, cor)
	return ImageTexture.create_from_image(imagem)


func _pintar_montanhas(
	picos: Array,
	cor_luz: Color,
	cor_sombra: Color,
	neve_luz: Color,
	neve_sombra: Color,
	profundidade_neve: int,
	degrau: int
) -> ImageTexture:
	var altura_imagem := ALTURA_TELA + 36
	var imagem := Image.create(PERIODO, altura_imagem, false, Image.FORMAT_RGBA8)
	for x in PERIODO:
		var melhor_y := float(altura_imagem)
		var melhor_pico := Vector3.ZERO
		var melhor_dx := 0
		var achou := false
		for pico: Vector3 in picos:
			var distancia_x := _distancia_ciclica(x, int(pico.x))
			var y := pico.y + absf(float(distancia_x)) * pico.z
			if y < melhor_y:
				melhor_y = y
				melhor_pico = pico
				melhor_dx = distancia_x
				achou = true
		if not achou:
			continue
		var y_topo := maxi(0, (floori(melhor_y) / degrau) * degrau)
		if y_topo >= altura_imagem:
			continue
		var ensolarado := melhor_dx <= 0
		var cor_base := cor_luz if ensolarado else cor_sombra
		for y in range(y_topo, altura_imagem):
			imagem.set_pixel(x, y, cor_base)
		if profundidade_neve > 0 and neve_luz.a > 0.0:
			var recorte := floori(_hash(x * 7 + int(melhor_pico.x)) * 5.0) - 1
			var fim_neve := int(melhor_pico.y) + profundidade_neve + recorte + (3 if ensolarado else 0)
			if y_topo < fim_neve:
				var cor_neve := neve_luz if ensolarado else neve_sombra
				for y in range(y_topo, mini(altura_imagem, maxi(y_topo + 1, fim_neve))):
					imagem.set_pixel(x, y, cor_neve)
	return ImageTexture.create_from_image(imagem)


func _pintar_colinas() -> ImageTexture:
	var altura_imagem := ALTURA_TELA + 36
	var imagem := Image.create(PERIODO, altura_imagem, false, Image.FORMAT_RGBA8)
	var morros := [
		Vector3(46, 98, 152),
		Vector3(204, 122, 146),
		Vector3(352, 84, 160),
		Vector3(484, 114, 150),
		Vector3(602, 82, 162),
	]
	for x in PERIODO:
		var melhor_y := float(altura_imagem)
		for morro: Vector3 in morros:
			var distancia_x := float(_distancia_ciclica(x, int(morro.x)))
			if absf(distancia_x) >= morro.y:
				continue
			var proporcao := distancia_x / morro.y
			var y := morro.z + (1.0 - sqrt(maxf(0.0, 1.0 - proporcao * proporcao))) * 56.0
			if y < melhor_y:
				melhor_y = y
		var y_topo := floori(melhor_y)
		if y_topo >= altura_imagem:
			continue
		for y in range(maxi(0, y_topo), altura_imagem):
			imagem.set_pixel(x, y, Paleta.COLINA_LUZ if y < y_topo + 2 else Paleta.COLINA)
	return ImageTexture.create_from_image(imagem)


func _pintar_mato() -> ImageTexture:
	var altura_imagem := ALTURA_TELA + 36
	var imagem := Image.create(PERIODO, altura_imagem, false, Image.FORMAT_RGBA8)
	var base := 204.0
	for x in PERIODO:
		var x_degrau := float((x / 2) * 2)
		var onda := sin(x_degrau * 0.075) * 4.0 + sin(x_degrau * 0.19 + 1.3) * 2.5
		var y_topo := roundi(base - 4.0 + onda)
		for y in range(maxi(0, y_topo), altura_imagem):
			var cor := Paleta.MATO
			if y == y_topo and ((x / 2) % 3 == 0):
				cor = Paleta.MATO_LUZ
			elif y >= y_topo + 10:
				cor = Paleta.MATO_ESCURO
			imagem.set_pixel(x, y, cor)
		if _hash(x * 3 + 11) > 0.74:
			var altura_capim := 2 + floori(_hash(x + 91) * 4.0)
			for y_capim in range(maxi(0, y_topo - altura_capim), y_topo):
				imagem.set_pixel(x, y_capim, Paleta.MATO_LUZ if y_capim == y_topo - altura_capim else Paleta.MATO)
	return ImageTexture.create_from_image(imagem)


func _desenhar() -> void:
	var centro_camera := camera.get_screen_center_position() if camera else Vector2(240, 135)
	_tela.draw_texture(_textura_ceu, Vector2.ZERO)
	_desenhar_nuvens(centro_camera.x)
	for camada: Dictionary in _camadas:
		var textura: ImageTexture = camada["textura"]
		var fator_x: float = camada["fator_x"]
		var fator_y: float = camada["fator_y"]
		var deslocamento_x := posmod(floori(centro_camera.x * fator_x), PERIODO)
		var deslocamento_y := clampf(roundf((135.0 - centro_camera.y) * fator_y), -24.0, 10.0)
		_tela.draw_texture(textura, Vector2(-deslocamento_x, deslocamento_y))
		if PERIODO - deslocamento_x < LARGURA_TELA:
			_tela.draw_texture(textura, Vector2(PERIODO - deslocamento_x, deslocamento_y))


func _desenhar_nuvens(camera_x: float) -> void:
	var deriva := floori(_tempo * 2.5)
	var periodo_nuvens := PERIODO
	for nuvem: Vector3i in NUVENS:
		var x_nuvem := posmod(nuvem.x - floori(camera_x * 0.04) - deriva, periodo_nuvens) - 70
		var y_nuvem := nuvem.y
		var largura_nuvem := nuvem.z
		if x_nuvem > LARGURA_TELA or x_nuvem + largura_nuvem < 0:
			continue
		var altura_nuvem := 10
		_tela.draw_rect(Rect2(x_nuvem, y_nuvem + altura_nuvem - 2, largura_nuvem, 2), Paleta.NUVEM_SOMBRA)
		_tela.draw_rect(Rect2(x_nuvem + 2, y_nuvem + 2, largura_nuvem - 4, altura_nuvem - 4), Paleta.NUVEM_LUZ)
		_tela.draw_rect(Rect2(x_nuvem, y_nuvem + 4, largura_nuvem, altura_nuvem - 6), Paleta.NUVEM_LUZ)
		_tela.draw_rect(Rect2(x_nuvem + int(largura_nuvem * 0.2), y_nuvem - 2, int(largura_nuvem * 0.36), 6), Paleta.NUVEM_LUZ)
		_tela.draw_rect(Rect2(x_nuvem + int(largura_nuvem * 0.52), y_nuvem, int(largura_nuvem * 0.30), 4), Paleta.NUVEM_LUZ)
