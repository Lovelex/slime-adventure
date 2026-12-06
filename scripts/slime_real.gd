class_name SlimeReal
extends RefCounted
## Recompensa por fazer todas as conquistas: a Slime Real (coroa dourada, corpo e rastro dourados).
## Liga sozinha ao completar a última conquista; dá para desligar no painel de conquistas
## (Jogo.definir_slime_real). Quem desenha rosa da slime passa a cor por SlimeReal.cor(), que só
## troca quando está ativa; o sprite passa por SlimeReal.textura().

## Escada do ouro, do contorno ao brilho (mesma ordem de luminância da escada rosa da slime)
const OURO := [Color("4d2a0a"), Color("b57f22"), Color("e0a82e"), Color("f2c641"), Color("fff5d6")]
const ROSA := [
	Paleta.SLIME_CONTORNO,
	Paleta.SLIME_SOMBRA,
	Paleta.SLIME_COR,
	Paleta.SLIME_LUZ,
	Paleta.SLIME_BRILHO
]
const JOIA := Color("e0434f")
const JOIA_BRILHO := Color("ff9aa0")

## Coroa 9x6 com contorno: K contorno, L luz, M meio, E escuro, J joia, B brilho da joia, . vazio
const COROA := [
	".K..K..K.",
	"KLKKLKKLK",
	"KMLMMMLMK",
	"KMJMBMJMK",
	"KEEEEEEEK",
	".KKKKKKK.",
]

static var ativa := false
static var _cores := {}  # Color rosa -> Color dourada
static var _texturas := {}  # Texture2D original -> dourada
# Rect2 da região do sprite da slime -> Vector2(meio x, y) do topo da cabeça
static var _topos := {}
static var _imagem_slime: Image


## A cor de sempre, ou a dourada equivalente se a Slime Real estiver ligada
static func cor(original: Color) -> Color:
	if not ativa:
		return original
	if not _cores.has(original):
		_cores[original] = dourar(original)
	return _cores[original]


## Leva a cor para a escada do ouro pela luminância (mantém a transparência)
static func dourar(original: Color) -> Color:
	var luz := original.get_luminance()
	var luzes: Array[float] = []
	for rosa: Color in ROSA:
		luzes.append(rosa.get_luminance())
	var resultado: Color = OURO[0]
	if luz <= luzes[0]:
		resultado = OURO[0]
	elif luz >= luzes[-1]:
		resultado = OURO[-1]
	else:
		for indice in luzes.size() - 1:
			if luz <= luzes[indice + 1]:
				var peso := inverse_lerp(luzes[indice], luzes[indice + 1], luz)
				resultado = (OURO[indice] as Color).lerp(OURO[indice + 1], peso)
				break
	resultado.a = original.a
	return resultado


## O sprite como está, ou uma cópia dourada (feita uma vez) se a Slime Real estiver ligada
## (ou sempre, com forcar: a tela de agradecimentos mostra a recompensa mesmo desligada)
static func textura(original: Texture2D, forcar := false) -> Texture2D:
	if not (ativa or forcar) or original == null:
		return original
	if not _texturas.has(original):
		var imagem := original.get_image()
		imagem.decompress()
		imagem.convert(Image.FORMAT_RGBA8)
		for y in imagem.get_height():
			for x in imagem.get_width():
				var pixel := imagem.get_pixel(x, y)
				if pixel.a > 0.0:
					imagem.set_pixel(x, y, dourar(pixel))
		_texturas[original] = ImageTexture.create_from_image(imagem)
	return _texturas[original]


## Meio x e y do topo do corpo numa região de arte/slime.png (primeira linha com pixel opaco),
## calculado uma vez por região: é onde a coroa se apoia
static func topo_da_cabeca(regiao: Rect2) -> Vector2:
	if _topos.has(regiao):
		return _topos[regiao]
	if _imagem_slime == null:
		_imagem_slime = (load("res://arte/slime.png") as Texture2D).get_image()
		_imagem_slime.decompress()
	var topo := regiao.size * 0.5
	for y in int(regiao.size.y):
		var primeiro := -1
		var ultimo := -1
		for x in int(regiao.size.x):
			if (
				_imagem_slime.get_pixel(int(regiao.position.x) + x, int(regiao.position.y) + y).a
				> 0.0
			):
				if primeiro < 0:
					primeiro = x
				ultimo = x
		if primeiro >= 0:
			topo = Vector2((primeiro + ultimo + 1) * 0.5, y)
			break
	_topos[regiao] = topo
	return topo


## Coroa com o meio da base em `base` (a base encosta no topo da cabeça)
static func desenhar_coroa(item: CanvasItem, base: Vector2, escala := 1.0) -> void:
	var largura := (COROA[0] as String).length()
	var altura := COROA.size()
	var origem := (base - Vector2(floorf(largura * 0.5), altura) * escala).round()
	var pixel := Vector2(escala, escala)
	var cores := {
		"K": Paleta.SLIME_CONTORNO,
		"L": OURO[3],
		"M": OURO[2],
		"E": OURO[1],
		"J": JOIA,
		"B": JOIA_BRILHO
	}
	for y in altura:
		for x in largura:
			var letra := _letra_coroa(x, y)
			if letra != ".":
				item.draw_rect(Rect2(origem + Vector2(x, y) * escala, pixel), cores[letra])


static func _letra_coroa(x: int, y: int) -> String:
	if y < 0 or y >= COROA.size() or x < 0 or x >= (COROA[y] as String).length():
		return "."
	return (COROA[y] as String)[x]
