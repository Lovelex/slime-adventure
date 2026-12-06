extends SceneTree
## Gera as placas de tutorial em pixel art 60x47 (arte/placas/*.png), no tamanho em que aparecem
## na fase (escala 1: pixel art reduzida perde linhas). Moldura de madeira igual em todas, papel e
## ilustração montada com carimbos (grades de texto, espaço = transparente) e tracejados.
## Rodar: godot --headless --path . -s tools/gerar_placas.gd && godot --headless --path . --import

const LARGURA := 60
const ALTURA := 47
const CORES := {
	".": Color("2b1b12"),  # contorno
	"W": Color("8f5932"),
	"w": Color("59341d"),
	"H": Color("ba7d49"),  # madeira
	"e": Color("f2e5c4"),
	"f": Color("d9c498"),  # papel
	"k": Color("ff94b4"),
	"l": Color("e85d88"),
	"p": Color("b33660"),
	"g": Color("fffdf5"),  # slime
	"u": Color("ffd6e2"),
	"t": Color("9c7a86"),  # slime fantasma (onde ela vai sair)
	"h": Color("8eb0cb"),
	"i": Color("7ba3bf"),
	"j": Color("658ca9"),  # bloco de chave
	"m": Color("fff5d6"),
	"n": Color("f2c641"),
	"o": Color("b57f22"),  # ouro
	"q": Color("9388b5"),
	"s": Color("6a5f8a"),
	"r": Color("4b4166"),  # pedra da parede
	"D": Color("2e2840"),
	"F": Color("4b4366"),
	"L": Color("8a80ad"),  # ferro do ralo
	"v": Color("ff7b7b"),
	"A": Color("ffb86b"),
	"B": Color("fff27a"),
	"C": Color("8dff8f"),
	"E": Color("7be3ff"),
	"G": Color("d08bff"),  # arco-íris do Pixel Prismático
}

## Papel: área livre para a ilustração
const PAPEL := Rect2i(6, 6, 48, 26)
const CHAO := 29  ## linha do chão desenhado nas placas que têm chão

const SLIME := [
	"  ......  ",
	" .kkllll. ",
	".kgklllll.",
	".kl.ll.ll.",
	".l.g..g.l.",
	".ll.ll.lp.",
	".plllllpp.",
	" .pppppp. ",
	"  ......  ",
]
const SLIME_GRANDE := [
	"   ......   ",
	" ..kkllll.. ",
	" .kgkllllll.",
	".kkll.ll.ll.",
	".kll.g..g.l.",
	".llll.ll.lp.",
	".llllllllpp.",
	".pllllllppp.",
	" .pppppppp. ",
	"  ........  ",
]
const SLIME_PEQUENA := [
	"  ....  ",
	" .kkll. ",
	".kllll. ",
	".l.l.ll.",
	".g.g.lp.",
	".lllppp.",
	" ...... ",
]
## O último pixel: corpinho de 3 px com os olhões
const SLIME_PIXEL := [
	"... ...",
	".g. .g.",
	".......",
	" .lll. ",
	" .lpp. ",
	" ..... ",
]
const CHAVE := [
	"....      ",
	".mn.......",
	".n.mnnnnn.",
	".on...o.o.",
	"....  ... ",
]
const BLOCO := [
	"...........",
	".hhhh.hhhh.",
	".iiii.iiii.",
	".iiii.iiii.",
	".jjjj.jjjj.",
	"...........",
	".hhh...hhh.",
	".iii...iii.",
	".iiii.iiii.",
	".jjjj.jjjj.",
	"...........",
	".hhhhh.hhh.",
	".iiiii.iii.",
	".iiiii.iii.",
	".jjjjj.jjj.",
	"...........",
]
## Pixel Prismático: quadradinho em faixas de arco-íris com um brilho branco
const PIXEL_PRISMATICO := [
	"......",
	".gvAB.",
	".vABC.",
	".ABCE.",
	".BCEG.",
	"......",
]
const BRILHO := [
	" . ",
	".g.",
	" . ",
]
const GOTA := [
	" . ",
	".l.",
	" . ",
]
const LAMPADA := [
	" ... ",
	".mmn.",
	".mnn.",
	".nno.",
	" ... ",
]
## Binóculo visto de frente, por cima dos olhos da slime (lentes azuladas com brilho)
const BINOCULO := [
	" ... ... ",
	".hgh.hgh.",
	".ihi.ihi.",
	" ... ... ",
]
const FANTASMA := {".": "t", "k": "u", "l": "u", "p": "u"}


func _initialize() -> void:
	var placas := {
		"placa_chave": _ilustrar_chave,
		"placa_correr": _ilustrar_correr,
		"placa_olhar": _ilustrar_olhar,
		"placa_desfazendo": _ilustrar_desfazendo,
		"placa_pixel": _ilustrar_pixel,
		"placa_portal": _ilustrar_portal,
		"placa_pulo_portal": _ilustrar_pulo_portal,
		"placa_pulo_walljump": _ilustrar_pulo_walljump,
	}
	for nome: String in placas:
		var imagem := _moldura()
		(placas[nome] as Callable).call(imagem)
		var caminho := "res://arte/placas/%s.png" % nome
		imagem.save_png(caminho)
		print("gerada ", caminho)
	quit()


# ---------------------------------------------------------------- ilustrações


## Slime pega a chave, a chave voa até o bloco trancado
func _ilustrar_chave(imagem: Image) -> void:
	_carimbo(imagem, 8, 18, SLIME)
	_carimbo(imagem, 17, 21, CHAVE)
	_tracejado(imagem, _curva(Vector2(22, 18), Vector2(30, 4), Vector2(38, 14)))
	_ponta(imagem, 38, 15, Vector2i.DOWN)
	_carimbo(imagem, 41, 9, BLOCO)
	_carimbo(imagem, 37, 19, BRILHO)
	_carimbo(imagem, 48, 6, BRILHO)


## Correndo: slime esticada, linhas de vento e rastro no chão; seta tracejada em cima
func _ilustrar_correr(imagem: Image) -> void:
	_chao(imagem, 9, 50)
	_tracejado(imagem, _linha(Vector2i(22, 10), Vector2i(42, 10)), 3, 2)
	_ponta(imagem, 43, 10, Vector2i.RIGHT)
	# rastro no chão
	_retangulo(imagem, 12, 27, 20, 1, "l")
	_retangulo(imagem, 10, 28, 24, 1, "p")
	_retangulo(imagem, 12, 26, 6, 1, ".")
	_retangulo(imagem, 18, 26, 1, 1, "k")
	_retangulo(imagem, 19, 26, 9, 1, ".")
	_pintar(imagem, 11, 27, ".")
	_carimbo(
		imagem,
		28,
		19,
		[
			"     .......   ",
			"   ..kkllllll. ",
			"  .kgkllllllll.",
			" .kkllllll.l.l.",
			".klllllll.g.g..",
			".lllllllll.l.l.",
			".plllllllllllp.",
			" .ppppppppppp. ",
			"  ...........  ",
		]
	)
	# linhas de vento
	_retangulo(imagem, 17, 19, 8, 1, ".")
	_retangulo(imagem, 14, 22, 9, 1, ".")
	_retangulo(imagem, 20, 24, 5, 1, ".")


## Massa acabando: slime grande -> média -> pequena -> o último pixel, soltando gotas
func _ilustrar_desfazendo(imagem: Image) -> void:
	_chao(imagem, 8, 51)
	_carimbo(imagem, 8, 19, SLIME_GRANDE)
	_seta_curta(imagem, 21, 24)
	_carimbo(imagem, 27, 22, SLIME_PEQUENA)
	_seta_curta(imagem, 36, 25)
	_carimbo(imagem, 42, 23, SLIME_PIXEL)
	_carimbo(imagem, 44, 15, GOTA)
	_carimbo(imagem, 49, 18, GOTA)
	_carimbo(imagem, 40, 17, GOTA)
	_carimbo(imagem, 47, 10, GOTA)


## Pixel Prismático vai atrás da slime e ela leva ele até o ralo
func _ilustrar_pixel(imagem: Image) -> void:
	_chao(imagem, 8, 51)
	_carimbo(imagem, 11, 8, PIXEL_PRISMATICO)
	for raio: Vector2i in [
		Vector2i(13, 6),
		Vector2i(14, 6),
		Vector2i(8, 10),
		Vector2i(8, 11),
		Vector2i(18, 10),
		Vector2i(18, 11),
		Vector2i(9, 7),
		Vector2i(17, 7),
		Vector2i(9, 14),
		Vector2i(17, 14)
	]:
		_pintar(imagem, raio.x, raio.y, ".")
	_tracejado(imagem, _curva(Vector2(18, 16), Vector2(19, 22), Vector2(23, 19)))
	_carimbo(imagem, 24, 20, SLIME)
	_ralo(imagem, 42)


## Olhar o mapa: a slime olha de binóculo e a vista ampliada (dois círculos) mostra o ralo longe
func _ilustrar_olhar(imagem: Image) -> void:
	_chao(imagem, 8, 22)
	_carimbo(imagem, 9, 20, SLIME)
	_carimbo(imagem, 9, 22, BINOCULO)
	# Zoom: duas linhas abrindo do binóculo até a vista
	_tracejado(imagem, _linha(Vector2i(19, 22), Vector2i(28, 12)), 1, 1)
	_tracejado(imagem, _linha(Vector2i(19, 25), Vector2i(28, 25)), 1, 1)
	_vista_binoculo(imagem)


## A vista do binóculo: dois círculos sobrepostos (contorno), com o chão, a grade e a lâmpada acesa
func _vista_binoculo(imagem: Image) -> void:
	for y in range(PAPEL.position.y, PAPEL.end.y):
		for x in range(PAPEL.position.x, PAPEL.end.x):
			if not _na_vista(x, y):
				continue
			var borda := false
			for vizinho: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if not _na_vista(x + vizinho.x, y + vizinho.y):
					borda = true
			if borda:
				_pintar(imagem, x, y, ".")
	# Dentro da vista: chão, ralo com luz subindo e o poste com a lâmpada
	for x in range(30, 52):
		if _na_vista(x, 23) and _na_vista(x - 1, 23) and _na_vista(x + 1, 23):
			_pintar(imagem, x, 23, ".")
	_retangulo(imagem, 34, 22, 9, 2, ".")
	for x in range(35, 42, 2):
		_pintar(imagem, x, 22, "L")
	_retangulo(imagem, 35, 23, 7, 1, "D")
	for luz: Vector2i in [Vector2i(36, 19), Vector2i(38, 17), Vector2i(40, 20), Vector2i(37, 15)]:
		_pintar(imagem, luz.x, luz.y, "n")
	_retangulo(imagem, 45, 16, 3, 7, ".")
	_retangulo(imagem, 46, 16, 1, 7, "L")
	_carimbo(imagem, 44, 12, LAMPADA)


func _na_vista(x: int, y: int) -> bool:
	for centro: Vector2i in [Vector2i(36, 18), Vector2i(45, 18)]:
		if Vector2(x - centro.x, y - centro.y).length() <= 8.4:
			return true
	return false


## Atravessar: slime entra na gosma de um lado da pedra e sai do outro
func _ilustrar_portal(imagem: Image) -> void:
	_carimbo(imagem, 12, 13, SLIME)
	_parede(imagem, 23, 7, 12, 24)
	_seta_amarela(imagem, 20, 37, 17)
	_carimbo(imagem, 43, 13, SLIME)
	for linha: Array in [
		[Vector2i(41, 10), Vector2i(-1, -1)],
		[Vector2i(51, 10), Vector2i(1, -1)],
		[Vector2i(41, 24), Vector2i(-1, 1)],
		[Vector2i(51, 24), Vector2i(1, 1)]
	]:
		var ponto: Vector2i = linha[0]
		var direcao: Vector2i = linha[1]
		_pintar(imagem, ponto.x, ponto.y, ".")
		_pintar(imagem, ponto.x + direcao.x, ponto.y + direcao.y, ".")
	_carimbo(imagem, 39, 8, GOTA)
	_carimbo(imagem, 39, 25, GOTA)


## Pulo grátis na saída do portal: atravessa e pula de onde saiu
func _ilustrar_pulo_portal(imagem: Image) -> void:
	_carimbo(imagem, 6, 16, SLIME)
	_parede(imagem, 13, 11, 8, 19)
	_seta_amarela(imagem, 9, 28, 19)
	_carimbo(imagem, 30, 19, SLIME, FANTASMA)
	for traco_x in [30, 33, 36, 39]:
		_pintar(imagem, traco_x, 29, ".")
	_tracejado(imagem, _curva(Vector2(35, 17), Vector2(36, 11), Vector2(41, 12)))
	_ponta(imagem, 42, 12, Vector2i.RIGHT)
	_carimbo(imagem, 43, 8, SLIME)


## Wall jump: pula do chão na parede da direita e dela
## para a da esquerda, subindo entre duas paredes
func _ilustrar_pulo_walljump(imagem: Image) -> void:
	_bloco_pedra(imagem, 5, 5, 7, 28)
	_bloco_pedra(imagem, 48, 5, 7, 28)
	_bloco_pedra(imagem, 5, 28, 50, 5)
	_carimbo(imagem, 15, 19, SLIME)
	_tracejado(imagem, _curva(Vector2(24, 19), Vector2(36, 13), Vector2(42, 17)))
	_ponta(imagem, 46, 17, Vector2i.RIGHT)
	_tracejado(imagem, _curva(Vector2(45, 13), Vector2(36, 3), Vector2(27, 10)))
	_ponta(imagem, 23, 10, Vector2i.LEFT)
	_carimbo(imagem, 12, 6, SLIME)


# ---------------------------------------------------------------- peças


func _moldura() -> Image:
	var imagem := Image.create(LARGURA, ALTURA, false, Image.FORMAT_RGBA8)
	# Tábua
	_retangulo(imagem, 0, 0, LARGURA, 39, ".")
	_retangulo(imagem, 1, 1, LARGURA - 2, 37, "W")
	_retangulo(imagem, 1, 1, LARGURA - 2, 1, "H")
	_retangulo(imagem, 1, 1, 1, 37, "H")
	_retangulo(imagem, LARGURA - 2, 2, 1, 36, "w")
	_retangulo(imagem, 1, 37, LARGURA - 2, 1, "w")
	for veio: Vector3i in [
		Vector3i(4, 2, 8),
		Vector3i(28, 2, 10),
		Vector3i(46, 3, 7),
		Vector3i(12, 3, 7),
		Vector3i(50, 2, 5),
		Vector3i(5, 34, 9),
		Vector3i(25, 33, 7),
		Vector3i(36, 35, 10),
		Vector3i(15, 35, 7),
		Vector3i(48, 34, 6),
		Vector3i(2, 8, 2),
		Vector3i(2, 20, 3),
		Vector3i(55, 16, 2),
		Vector3i(55, 30, 3)
	]:
		_retangulo(imagem, veio.x, veio.y, veio.z, 1, "w")
	# Laterais em 3 tábuas
	for y in [12, 25]:
		_retangulo(imagem, 1, y, 4, 1, ".")
		_retangulo(imagem, 55, y, 4, 1, ".")
		_retangulo(imagem, 2, y + 1, 3, 1, "H")
		_retangulo(imagem, 55, y + 1, 3, 1, "H")
		_apagar(imagem, 0, y)
		_apagar(imagem, LARGURA - 1, y)
	for canto: Vector2i in [
		Vector2i(0, 0), Vector2i(LARGURA - 1, 0), Vector2i(0, 38), Vector2i(LARGURA - 1, 38)
	]:
		_apagar(imagem, canto.x, canto.y)
	# Papel com sombra à direita e embaixo, e pregos
	_retangulo(
		imagem, PAPEL.position.x - 1, PAPEL.position.y - 1, PAPEL.size.x + 2, PAPEL.size.y + 2, "."
	)
	_retangulo(imagem, PAPEL.position.x, PAPEL.position.y, PAPEL.size.x, PAPEL.size.y, "e")
	_retangulo(imagem, PAPEL.end.x - 1, PAPEL.position.y, 1, PAPEL.size.y, "f")
	_retangulo(imagem, PAPEL.position.x, PAPEL.end.y - 1, PAPEL.size.x, 1, "f")
	for prego: Vector2i in [Vector2i(8, 8), Vector2i(51, 8), Vector2i(8, 29), Vector2i(51, 29)]:
		_pintar(imagem, prego.x, prego.y, ".")
	# Estaca (o pé dela é a origem da placa)
	_retangulo(imagem, 26, 39, 8, 8, ".")
	_retangulo(imagem, 27, 39, 6, 7, "W")
	_retangulo(imagem, 27, 39, 6, 1, "w")
	_retangulo(imagem, 27, 40, 1, 6, "H")
	_retangulo(imagem, 32, 40, 1, 6, "w")
	_retangulo(imagem, 29, 41, 1, 3, "w")
	_apagar(imagem, 26, 46)
	_apagar(imagem, 33, 46)
	return imagem


func _chao(imagem: Image, inicio_x: int, fim_x: int) -> void:
	_retangulo(imagem, inicio_x, CHAO, fim_x - inicio_x + 1, 1, ".")


## Parede de pedra com gosma nas duas faces (o portal)
func _parede(imagem: Image, x: int, y: int, largura: int, altura: int) -> void:
	_retangulo(imagem, x, y, largura, altura, ".")
	_retangulo(imagem, x + 1, y + 1, largura - 2, altura - 2, "s")
	_retangulo(imagem, x + 1, y + 1, largura - 2, 1, "q")
	_retangulo(imagem, x + 1, y + 1, 1, altura - 2, "q")
	_retangulo(imagem, x + largura - 2, y + 2, 1, altura - 3, "r")
	_retangulo(imagem, x + 2, y + altura - 2, largura - 3, 1, "r")
	for lado_x in [x - 3, x + largura]:
		_retangulo(imagem, lado_x, y + 2, 3, altura - 4, ".")
		_retangulo(imagem, lado_x + 1, y + 2, 1, altura - 4, "l")
		var face_x: int = lado_x + 2 if lado_x < x else lado_x
		_retangulo(imagem, face_x, y + 2, 1, altura - 4, "l")
		_pintar(imagem, lado_x + 1, y + 4, "k")
		_pintar(imagem, lado_x + 1, y + altura - 6, "k")


## Bloco de pedra lisa (parede/chão), sem gosma
func _bloco_pedra(imagem: Image, x: int, y: int, largura: int, altura: int) -> void:
	_retangulo(imagem, x, y, largura, altura, ".")
	_retangulo(imagem, x + 1, y + 1, largura - 2, altura - 2, "s")
	_retangulo(imagem, x + 1, y + 1, largura - 2, 1, "q")
	_retangulo(imagem, x + 1, y + altura - 2, largura - 2, 1, "r")
	for junta_y in range(y + 7, y + altura - 2, 7):
		_retangulo(imagem, x + 1, junta_y, largura - 2, 1, "r")
		_pintar(imagem, x + 1 + (junta_y / 7) % 3 + 1, junta_y + 1, "r")


## Seta amarela grossa (o caminho do Atravessar), por cima de tudo
func _seta_amarela(imagem: Image, inicio_x: int, fim_x: int, y: int) -> void:
	_retangulo(imagem, inicio_x, y - 1, fim_x - inicio_x, 4, ".")
	_retangulo(imagem, inicio_x + 1, y, fim_x - inicio_x - 1, 1, "m")
	_retangulo(imagem, inicio_x + 1, y + 1, fim_x - inicio_x - 1, 1, "n")
	for degrau in 4:
		var x := fim_x + degrau
		_retangulo(imagem, x, y - 3 + degrau, 1, 8 - degrau * 2, ".")
		if degrau < 3:
			_retangulo(imagem, x, y - 2 + degrau, 1, 6 - degrau * 2, "n")
	_retangulo(imagem, fim_x, y - 2, 1, 1, "m")


## Setinha "->" entre as etapas
func _seta_curta(imagem: Image, x: int, y: int) -> void:
	_retangulo(imagem, x, y, 4, 1, ".")
	_ponta(imagem, x + 4, y, Vector2i.RIGHT)


## Ponta de seta em V apontando para `direcao`, com o bico em (x, y)
func _ponta(imagem: Image, x: int, y: int, direcao: Vector2i) -> void:
	var lado := Vector2i(-direcao.y, direcao.x)
	_pintar(imagem, x, y, ".")
	for passo in [1, 2]:
		for sinal in [-1, 1]:
			var ponto: Vector2i = Vector2i(x, y) - direcao * passo + lado * passo * sinal
			_pintar(imagem, ponto.x, ponto.y, ".")


## Ralo de chegada: grade no chão e poste com lâmpada dourada (a medalha), luz subindo da grade
func _ralo(imagem: Image, centro_x: int) -> void:
	_retangulo(imagem, centro_x - 5, CHAO - 1, 11, 2, ".")
	for x in range(centro_x - 4, centro_x + 5, 2):
		_pintar(imagem, x, CHAO - 1, "L")
	_retangulo(imagem, centro_x - 4, CHAO, 9, 1, "D")
	for x in range(centro_x - 4, centro_x + 5, 2):
		_pintar(imagem, x, CHAO, "F")
	for luz: Vector2i in [
		Vector2i(-3, -4), Vector2i(0, -6), Vector2i(3, -3), Vector2i(-1, -9), Vector2i(2, -8)
	]:
		_pintar(imagem, centro_x + luz.x, CHAO + luz.y, "n")
	var poste_x := centro_x + 8
	_retangulo(imagem, poste_x - 1, 14, 3, CHAO - 14, ".")
	_retangulo(imagem, poste_x, 15, 1, CHAO - 15, "L")
	_retangulo(imagem, poste_x - 2, CHAO - 1, 5, 1, ".")
	_carimbo(imagem, poste_x - 2, 10, LAMPADA)
	for raio: Vector2i in [
		Vector2i(-4, 1), Vector2i(4, 1), Vector2i(-3, -2), Vector2i(3, -2), Vector2i(0, -3)
	]:
		_pintar(imagem, poste_x + raio.x, 12 + raio.y, ".")


# ---------------------------------------------------------------- primitivas


func _pintar(imagem: Image, x: int, y: int, letra: String) -> void:
	if x >= 0 and y >= 0 and x < imagem.get_width() and y < imagem.get_height():
		imagem.set_pixel(x, y, CORES[letra])


func _apagar(imagem: Image, x: int, y: int) -> void:
	imagem.set_pixel(x, y, Color(0, 0, 0, 0))


func _retangulo(imagem: Image, x: int, y: int, largura: int, altura: int, letra: String) -> void:
	for linha in altura:
		for coluna in largura:
			_pintar(imagem, x + coluna, y + linha, letra)


## Grade de texto: cada letra uma cor de CORES, espaço não pinta. troca: letra -> outra letra
func _carimbo(imagem: Image, x: int, y: int, grade: Array, troca := {}) -> void:
	for linha in grade.size():
		var texto: String = grade[linha]
		for coluna in texto.length():
			var letra := texto[coluna]
			if letra != " ":
				_pintar(imagem, x + coluna, y + linha, troca.get(letra, letra))


## Pontos de uma curva de Bézier quadrática, 1 px por passo, sem cantos em L (traço pixel perfect)
func _curva(inicio: Vector2, controle: Vector2, fim: Vector2) -> Array[Vector2i]:
	var pontos: Array[Vector2i] = []
	var passos := 200
	for passo in passos + 1:
		var tempo := float(passo) / passos
		var ponto := inicio.lerp(controle, tempo).lerp(controle.lerp(fim, tempo), tempo)
		var pixel := Vector2i(roundi(ponto.x), roundi(ponto.y))
		if pontos.is_empty() or pontos[-1] != pixel:
			pontos.append(pixel)
	var limpos: Array[Vector2i] = []
	for indice in pontos.size():
		if not limpos.is_empty() and indice < pontos.size() - 1:
			var anterior := limpos[-1]
			var seguinte := pontos[indice + 1]
			if absi(anterior.x - seguinte.x) == 1 and absi(anterior.y - seguinte.y) == 1:
				continue
		limpos.append(pontos[indice])
	return limpos


func _linha(inicio: Vector2i, fim: Vector2i) -> Array[Vector2i]:
	return _curva(Vector2(inicio), (Vector2(inicio) + Vector2(fim)) * 0.5, Vector2(fim))


func _tracejado(imagem: Image, pontos: Array[Vector2i], ligado := 2, desligado := 2) -> void:
	for indice in pontos.size():
		if indice % (ligado + desligado) < ligado:
			_pintar(imagem, pontos[indice].x, pontos[indice].y, ".")
