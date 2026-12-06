class_name FontePixel
extends RefCounted
## Fonte bitmap 5x7 em pixel art (com acentuação PT-BR desenhada na grade),
## para títulos, avisos e cartões nítidos em 320x180 sem fonte suavizada de sistema.

const LARGURA := 5
const ALTURA := 7
const ESPACO_X := 1
const ESPACO_Y := 3

# Cada glifo usa até 9 linhas (linhas 0..1 para acentos
# acima de 7px, 2..8 corpo 5x7, ou 7 linhas padrão)
const GLIFOS := {
	"A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
	"B": ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
	"C": [".####", "#....", "#....", "#....", "#....", "#....", ".####"],
	"D": ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."],
	"E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
	"F": ["#####", "#....", "#....", "####.", "#....", "#....", "#...."],
	"G": [".####", "#....", "#....", "#..##", "#...#", "#...#", ".####"],
	"H": ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
	"I": [".###.", "..#..", "..#..", "..#..", "..#..", "..#..", ".###."],
	"J": ["..###", "...#.", "...#.", "...#.", "#..#.", "#..#.", ".##.."],
	"K": ["#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#"],
	"L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"],
	"M": ["#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"],
	"N": ["#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#", "#...#"],
	"O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
	"P": ["####.", "#...#", "#...#", "####.", "#....", "#....", "#...."],
	"Q": [".###.", "#...#", "#...#", "#...#", "#.#.#", "#..#.", ".##.#"],
	"R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
	"S": [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
	"T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
	"U": ["#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
	"V": ["#...#", "#...#", "#...#", "#...#", "#...#", ".#.#.", "..#.."],
	"W": ["#...#", "#...#", "#...#", "#.#.#", "#.#.#", "##.##", "#...#"],
	"X": ["#...#", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "#...#"],
	"Y": ["#...#", "#...#", ".#.#.", "..#..", "..#..", "..#..", "..#.."],
	"Z": ["#####", "....#", "...#.", "..#..", ".#...", "#....", "#####"],
	"0": [".###.", "#..##", "#.#.#", "#.#.#", "##..#", "#...#", ".###."],
	"1": ["..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###."],
	"2": [".###.", "#...#", "....#", "..##.", ".#...", "#....", "#####"],
	"3": ["####.", "....#", "....#", ".###.", "....#", "....#", "####."],
	"4": ["#...#", "#...#", "#...#", "#####", "....#", "....#", "....#"],
	"5": ["#####", "#....", "####.", "....#", "....#", "#...#", ".###."],
	"6": [".###.", "#....", "#....", "####.", "#...#", "#...#", ".###."],
	"7": ["#####", "....#", "...#.", "..#..", "..#..", "..#..", "..#.."],
	"8": [".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."],
	"9": [".###.", "#...#", "#...#", ".####", "....#", "....#", ".###."],
	".": [".....", ".....", ".....", ".....", ".....", "..#..", "..#.."],
	",": [".....", ".....", ".....", ".....", ".....", "..#..", ".#..."],
	":": [".....", "..#..", "..#..", ".....", "..#..", "..#..", "....."],
	";": [".....", "..#..", ".....", ".....", "..#..", "..#..", ".#..."],
	"!": ["..#..", "..#..", "..#..", "..#..", "..#..", ".....", "..#.."],
	"?": [".###.", "#...#", "....#", "..##.", "..#..", ".....", "..#.."],
	# Botões do PlayStation (dicas de controle): centrados na altura das maiúsculas
	"✕": [".....", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "....."],
	"○": [".....", ".###.", "#...#", "#...#", "#...#", ".###.", "....."],
	"□": [".....", "#####", "#...#", "#...#", "#...#", "#####", "....."],
	"△": [".....", "..#..", "..#..", ".#.#.", ".#.#.", "#####", "....."],
	"-": [".....", ".....", ".....", ".###.", ".....", ".....", "....."],
	"+": [".....", "..#..", "..#..", "#####", "..#..", "..#..", "....."],
	"/": ["....#", "...#.", "...#.", "..#..", ".#...", ".#...", "#...."],
	"(": ["...#.", "..#..", ".#...", ".#...", ".#...", "..#..", "...#."],
	")": [".#...", "..#..", "...#.", "...#.", "...#.", "..#..", ".#..."],
	"[": [".###.", ".#...", ".#...", ".#...", ".#...", ".#...", ".###."],
	"]": [".###.", "...#.", "...#.", "...#.", "...#.", "...#.", ".###."],
	"<": ["...#.", "..#..", ".#...", "#....", ".#...", "..#..", "...#."],
	">": [".#...", "..#..", "...#.", "....#", "...#.", "..#..", ".#..."],
	"%": ["##..#", "##.#.", "..#..", "..#..", ".#.##", "#..##", "....."],
	"_": [".....", ".....", ".....", ".....", ".....", ".....", "#####"],
	"'": ["..#..", "..#..", ".....", ".....", ".....", ".....", "....."],
	'"': [".#.#.", ".#.#.", ".....", ".....", ".....", ".....", "....."],
	" ": [".....", ".....", ".....", ".....", ".....", ".....", "....."],
}

# Acentos desenhados acima (ou cedilha abaixo) do glifo base
## Fonte mini 3x5 (ver desenhar_mini)
const ALTURA_MINI := 5
const GLIFOS_MINI := {
	"0": ["###", "#.#", "#.#", "#.#", "###"],
	"1": [".#.", "##.", ".#.", ".#.", "###"],
	"2": ["###", "..#", "###", "#..", "###"],
	"3": ["###", "..#", ".##", "..#", "###"],
	"4": ["#.#", "#.#", "###", "..#", "..#"],
	"5": ["###", "#..", "###", "..#", "###"],
	"6": ["###", "#..", "###", "#.#", "###"],
	"7": ["###", "..#", ".#.", ".#.", ".#."],
	"8": ["###", "#.#", "###", "#.#", "###"],
	"9": ["###", "#.#", "###", "..#", "###"],
	":": [".", "#", ".", "#", "."],
	".": [".", ".", ".", ".", "#"],
	" ": ["..", "..", "..", "..", ".."],
	"T": ["###", ".#.", ".#.", ".#.", ".#."],
	"O": ["###", "#.#", "#.#", "#.#", "###"],
	"A": [".#.", "#.#", "###", "#.#", "#.#"],
	"L": ["#..", "#..", "#..", "#..", "###"],
}
const ACENTOS := {
	"Á": ["A", ["...#.", "..#.."], []],
	"À": ["A", [".#...", "..#.."], []],
	"Â": ["A", ["..#..", ".#.#."], []],
	"Ã": ["A", [".#.#.", "#.#.."], []],
	"É": ["E", ["...#.", "..#.."], []],
	"Ê": ["E", ["..#..", ".#.#."], []],
	"Í": ["I", ["...#.", "..#.."], []],
	"Ó": ["O", ["...#.", "..#.."], []],
	"Ô": ["O", ["..#..", ".#.#."], []],
	"Õ": ["O", [".#.#.", "#.#.."], []],
	"Ú": ["U", ["...#.", "..#.."], []],
	"Ç": ["C", [], ["..#..", ".##.."]],
}


## Largura em px de um texto na fonte mini (3x5)
static func largura_mini(texto: String) -> int:
	var largura := 0
	for caractere in texto.to_upper():
		var grade: Array = GLIFOS_MINI.get(caractere, GLIFOS_MINI[" "])
		largura += (grade[0] as String).length() + 1
	return maxi(0, largura - 1)


## Fonte mini 3x5 (só números, ":", "." e as letras de TOTAL), para informação secundária
static func desenhar_mini(item: CanvasItem, texto: String, posicao: Vector2, cor: Color) -> void:
	var x_cursor := roundf(posicao.x)
	var y_base := roundf(posicao.y)
	for caractere in texto.to_upper():
		var grade: Array = GLIFOS_MINI.get(caractere, GLIFOS_MINI[" "])
		for linha in grade.size():
			var texto_linha: String = grade[linha]
			for coluna in texto_linha.length():
				if texto_linha[coluna] == "#":
					item.draw_rect(Rect2(x_cursor + coluna, y_base + linha, 1, 1), cor)
		x_cursor += (grade[0] as String).length() + 1


static func largura_linha(texto: String, escala := 1) -> int:
	if texto.is_empty():
		return 0
	return (texto.length() * (LARGURA + ESPACO_X) - ESPACO_X) * escala


static func desenhar(
	item: CanvasItem,
	texto: String,
	posicao: Vector2,
	cor: Color,
	escala := 1,
	alinhamento := HORIZONTAL_ALIGNMENT_LEFT,
	largura_caixa := 0.0,
	sombra := Color(0, 0, 0, 0),
	contorno_total := false
) -> void:
	var linhas := texto.to_upper().split("\n")
	var passo_y := (ALTURA + ESPACO_Y + 2) * escala
	for indice_linha in linhas.size():
		var linha := linhas[indice_linha]
		var largura := float(largura_linha(linha, escala))
		var x_inicio := posicao.x
		if alinhamento == HORIZONTAL_ALIGNMENT_CENTER:
			x_inicio = posicao.x + floorf((largura_caixa - largura) * 0.5)
		elif alinhamento == HORIZONTAL_ALIGNMENT_RIGHT:
			x_inicio = posicao.x + largura_caixa - largura
		var y_inicio := roundf(posicao.y + indice_linha * passo_y)
		if sombra.a > 0.0:
			if contorno_total:
				for deslocamento: Vector2 in [
					Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(1, 1)
				]:
					_desenhar_linha(
						item,
						linha,
						Vector2(x_inicio, y_inicio) + deslocamento * float(escala),
						sombra,
						escala
					)
			else:
				_desenhar_linha(
					item, linha, Vector2(x_inicio + escala, y_inicio + escala), sombra, escala
				)
		_desenhar_linha(item, linha, Vector2(x_inicio, y_inicio), cor, escala)


static func _desenhar_linha(
	item: CanvasItem, linha: String, posicao: Vector2, cor: Color, escala: int
) -> void:
	var tamanho_pixel := float(escala)
	var x_cursor := roundf(posicao.x)
	var y_base := roundf(posicao.y)
	for indice in linha.length():
		var caractere := linha[indice]
		var base := caractere
		var topo: Array = []
		var cauda: Array = []
		if ACENTOS.has(caractere):
			var dados_acento: Array = ACENTOS[caractere]
			base = dados_acento[0]
			topo = dados_acento[1]
			cauda = dados_acento[2]
		var grade: Array = GLIFOS.get(base, GLIFOS[" "])
		for linha_acento in topo.size():
			var texto_linha_acento: String = topo[linha_acento]
			for coluna_acento in LARGURA:
				if texto_linha_acento[coluna_acento] == "#":
					item.draw_rect(
						Rect2(
							x_cursor + coluna_acento * tamanho_pixel,
							y_base + (linha_acento - 3) * tamanho_pixel,
							tamanho_pixel,
							tamanho_pixel
						),
						cor
					)
		for linha_glifo in ALTURA:
			var texto_linha_glifo: String = grade[linha_glifo]
			for coluna_glifo in LARGURA:
				if texto_linha_glifo[coluna_glifo] == "#":
					item.draw_rect(
						Rect2(
							x_cursor + coluna_glifo * tamanho_pixel,
							y_base + linha_glifo * tamanho_pixel,
							tamanho_pixel,
							tamanho_pixel
						),
						cor
					)
		for linha_cauda in cauda.size():
			var texto_linha_cauda: String = cauda[linha_cauda]
			for coluna_cauda in LARGURA:
				if texto_linha_cauda[coluna_cauda] == "#":
					item.draw_rect(
						Rect2(
							x_cursor + coluna_cauda * tamanho_pixel,
							y_base + (ALTURA + linha_cauda) * tamanho_pixel,
							tamanho_pixel,
							tamanho_pixel
						),
						cor
					)
		x_cursor += (LARGURA + ESPACO_X) * escala
