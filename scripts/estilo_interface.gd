class_name EstiloInterface
extends RefCounted
## Kit visual em pixel art (480x270) compartilhado entre todos os menus, conquistas,
## pausa, placar de chegada e avisos. Tudo segue a paleta quente do jogo (tinta escura,
## creme, Rosa-Amora e Ouro), com bordas chanfradas em pixels inteiros e ícones feitos à mão.

const ICONES := {
	"jogar":
	[
		".#.....",
		".###...",
		".#####.",
		".######",
		".#####.",
		".###...",
		".#.....",
	],
	"ajustes":
	[
		"..#.#..",
		".#####.",
		"##...##",
		"#..#..#",
		"##...##",
		".#####.",
		"..#.#..",
	],
	"som":
	[
		"...#...",
		"..##.#.",
		"####..#",
		"####..#",
		"####..#",
		"..##.#.",
		"...#...",
	],
	"mudo":
	[
		"...#...",
		"..##...",
		"####.#.",
		"####..#",
		"####.#.",
		"..##...",
		"...#...",
	],
	"tela_cheia":
	[
		"##...##",
		"#.....#",
		".......",
		".......",
		".......",
		"#.....#",
		"##...##",
	],
	"idioma":
	[
		".#####.",
		"##.#.##",
		"#..#..#",
		"#######",
		"#..#..#",
		"##.#.##",
		".#####.",
	],
	"controle":
	[
		".......",
		".#####.",
		"#######",
		"##.#.##",
		"#######",
		"##...##",
		".......",
	],
	"botoes":  # os quatro botões de ação do controle (losango)
	[
		"..###..",
		"..###..",
		"##...##",
		"##...##",
		"##...##",
		"..###..",
		"..###..",
	],
	"voltar":
	[
		"...#...",
		"..##...",
		".######",
		"#######",
		".######",
		"..##...",
		"...#...",
	],
	"restaurar":
	[
		".#####.",
		"#.....#",
		"#..###.",
		"#....#.",
		"#...##.",
		".###...",
		".......",
	],
	"bandeira":
	[
		"##.....",
		"#####..",
		"######.",
		"#####..",
		"#......",
		"#......",
		"#......",
	],
	"relogio":
	[
		"..###..",
		".#...#.",
		"#..#..#",
		"#..##.#",
		"#.....#",
		".#...#.",
		"..###..",
	],
	"cadeado":
	[
		"..###..",
		".#...#.",
		".#...#.",
		"#######",
		"###.###",
		"###.###",
		".#####.",
	],
	"checado":
	[
		"......#",
		".....##",
		"#...##.",
		"##.##..",
		".###...",
		"..#....",
		".......",
	],
	"estrela":
	[
		"...#...",
		"...#...",
		".#####.",
		"..###..",
		".##.##.",
		".#...#.",
		".......",
	],
	"debug":
	[
		".#...#.",
		"..###..",
		"#######",
		".#####.",
		"#######",
		".#...#.",
		"#.....#",
	],
	# Ícones exclusivos das 8 conquistas
	"primeiro_rastro":
	[
		".......",
		"..###..",
		".#####.",
		"#######",
		"#######",
		".#####.",
		"#######",
	],
	"ouro_puro":
	[
		".##.##.",
		"..###..",
		".#####.",
		"#######",
		"#######",
		".#####.",
		"..###..",
	],
	"perfeccionista":
	[
		"#..#..#",
		"##.#.##",
		"#######",
		"#######",
		"#######",
		".#####.",
		".......",
	],
	"na_primeira":
	[
		"...#...",
		"..##...",
		".###...",
		"...#...",
		"...#...",
		"...#...",
		".#####.",
	],
	"por_um_pixel":
	[
		".##.##.",
		"#######",
		"##.#.##",
		"#######",
		".##.##.",
		"...#...",
		".......",
	],
	"colecionador":
	[
		"...#...",
		"..###..",
		".#####.",
		"#######",
		".#####.",
		"..###..",
		"...#...",
	],
	"quem_precisa_de_chave":
	[
		".###...",
		"#...#..",
		".###...",
		"..#....",
		"..###..",
		"..#....",
		"..##...",
	],
}

## Rótulo de uma dica só do dispositivo em uso (teclado ou controle): veja Jogo.rotulo_dica
## Melhores tempos da fase numa linha: relógio + tempo sem o Pixel Prismático | pixel + tempo
## com ele
## (só se a fase tem pixel). Sem tempo salvo (INF) aparece "-:--.--" apagado.
const DESLOCAMENTO_TEMPO_PIXEL := 68.0


## Painel retangular chanfrado em 1px com sombra projetada
## seca, filete superior e faixa opcional de acento
static func desenhar_painel(
	item: CanvasItem,
	retangulo: Rect2,
	cor_fundo := Paleta.INTERFACE_FUNDO,
	cor_borda := Paleta.INTERFACE_BORDA,
	cor_acento := Color(0, 0, 0, 0),
	com_sombra := true
) -> void:
	var caixa := Rect2(retangulo.position.round(), retangulo.size.round())
	if com_sombra:
		item.draw_rect(
			Rect2(caixa.position.x + 2, caixa.position.y + 3, caixa.size.x - 2, caixa.size.y - 1),
			Paleta.INTERFACE_SOMBRA
		)
		item.draw_rect(
			Rect2(caixa.position.x + 3, caixa.position.y + 2, caixa.size.x - 1, caixa.size.y - 2),
			Paleta.INTERFACE_SOMBRA
		)
	# Moldura chanfrada (cantos de 1px cortados)
	item.draw_rect(
		Rect2(caixa.position.x + 1, caixa.position.y, caixa.size.x - 2, caixa.size.y), cor_borda
	)
	item.draw_rect(
		Rect2(caixa.position.x, caixa.position.y + 1, caixa.size.x, caixa.size.y - 2), cor_borda
	)
	# Miolo
	item.draw_rect(
		Rect2(caixa.position.x + 1, caixa.position.y + 1, caixa.size.x - 2, caixa.size.y - 2),
		cor_fundo
	)
	# Filete superior sutil para dar relevo pixel-perfect sem gradiente
	item.draw_rect(
		Rect2(caixa.position.x + 2, caixa.position.y + 1, caixa.size.x - 4, 1),
		Paleta.INTERFACE_BORDA_LUZ
	)
	if cor_acento.a > 0.0:
		item.draw_rect(
			Rect2(caixa.position.x + 2, caixa.position.y + 1, caixa.size.x - 4, 2), cor_acento
		)


## Caixa rebaixada (para barras de progresso, detalhe inferior, células de estatística)
static func desenhar_rebaixado(
	item: CanvasItem,
	retangulo: Rect2,
	cor_fundo := Paleta.INTERFACE_SOMBRA,
	cor_borda := Paleta.INTERFACE_BORDA
) -> void:
	var caixa := Rect2(retangulo.position.round(), retangulo.size.round())
	item.draw_rect(
		Rect2(caixa.position.x + 1, caixa.position.y, caixa.size.x - 2, caixa.size.y), cor_borda
	)
	item.draw_rect(
		Rect2(caixa.position.x, caixa.position.y + 1, caixa.size.x, caixa.size.y - 2), cor_borda
	)
	item.draw_rect(
		Rect2(caixa.position.x + 1, caixa.position.y + 1, caixa.size.x - 2, caixa.size.y - 2),
		cor_fundo
	)


static func desenhar_divisor(
	item: CanvasItem, x: float, y: float, largura: float, cor := Paleta.INTERFACE_BORDA
) -> void:
	item.draw_rect(Rect2(roundf(x), roundf(y), roundf(largura), 1), cor)


static func desenhar_icone(
	item: CanvasItem, nome_icone: String, origem: Vector2, cor: Color, sombra := Color(0, 0, 0, 0)
) -> void:
	var grade: Array = ICONES.get(nome_icone, [])
	if grade.is_empty():
		return
	var ponto := origem.round()
	for linha in grade.size():
		var texto_linha: String = grade[linha]
		for coluna in texto_linha.length():
			if texto_linha[coluna] != "#":
				continue
			if sombra.a > 0.0:
				item.draw_rect(Rect2(ponto.x + coluna + 1, ponto.y + linha + 1, 1, 1), sombra)
			item.draw_rect(Rect2(ponto.x + coluna, ponto.y + linha, 1, 1), cor)


static func desenhar_icone_conquista(
	item: CanvasItem, identificador: String, origem: Vector2, desbloqueada: bool
) -> void:
	var nome_icone := identificador if ICONES.has(identificador) else "estrela"
	if desbloqueada:
		desenhar_icone(item, nome_icone, origem, Paleta.OURO_LUZ, Paleta.TERRA_CONTORNO)
	else:
		desenhar_icone(
			item, "cadeado", origem, Paleta.INTERFACE_TEXTO_APAGADO, Paleta.INTERFACE_SOMBRA
		)


## Medalha pixel-perfect com aro, centro e brilho (substitui draw_circle suavizado em menus)
static func desenhar_medalha(item: CanvasItem, centro: Vector2, medalha: int, raio: int) -> void:
	var cores := Fase.cores_medalha(medalha)
	var fechado := medalha == Fase.Medalha.FECHADO
	var prisma := medalha == Fase.Medalha.PIXEL_PERFEITO
	var ponto := centro.round()
	var raio_quadrado_externo := float(raio + 1) * float(raio + 1)
	var raio_quadrado_meio := float(raio) * float(raio)
	var raio_quadrado_luz := float(maxi(1, raio - 1)) * float(maxi(1, raio - 1))
	for deslocamento_y in range(-raio - 1, raio + 2):
		for deslocamento_x in range(-raio - 1, raio + 2):
			var distancia_quadrada := float(
				deslocamento_x * deslocamento_x + deslocamento_y * deslocamento_y
			)
			if distancia_quadrada > raio_quadrado_externo + 0.5:
				continue
			var cor := Paleta.MEDALHA_CONTORNO
			if distancia_quadrada <= raio_quadrado_meio - 0.25:
				cor = cores[1]
				# Pixel Perfeito: disco de arco-íris pelo ângulo, girando com o tempo
				var tom := atan2(float(deslocamento_y), float(deslocamento_x)) / TAU
				if prisma:
					cor = Paleta.cor_prisma(tom, 0.75)
				var distancia_luz := float(
					(
						(deslocamento_x + 1) * (deslocamento_x + 1)
						+ (deslocamento_y + 1) * (deslocamento_y + 1)
					)
				)
				if distancia_luz <= raio_quadrado_luz - 0.5 and not fechado:
					cor = Paleta.cor_prisma(tom) if prisma else cores[0]
			item.draw_rect(Rect2(ponto.x + deslocamento_x, ponto.y + deslocamento_y, 1, 1), cor)
	# Ralo fechado não é medalha: disco apagado com um X vermelho (entrada bloqueada)
	if fechado:
		var braco := maxi(1, raio - 1 - raio / 4)
		var espessura := 1 if raio < 6 else 2
		for passo in range(-braco, braco + 1):
			for desvio in espessura:
				item.draw_rect(Rect2(ponto.x + passo + desvio, ponto.y + passo, 1, 1), cores[0])
				item.draw_rect(Rect2(ponto.x + passo + desvio, ponto.y - passo, 1, 1), cores[0])
		return
	# Pixel Perfeito: o prisma com um pixel branco no meio (a luz que ele separa em cores); nos
	# ícones pequenos o pixel cobriria o arco-íris, então fica só o disco
	if prisma and raio < 5:
		return
	if prisma:
		var cor_pixel := Color("fffdf5")
		var meio := maxi(1, raio / 4)
		item.draw_rect(
			Rect2(ponto - Vector2(meio + 1, meio + 1), Vector2(meio * 2 + 3, meio * 2 + 3)),
			Paleta.MEDALHA_CONTORNO
		)
		item.draw_rect(
			Rect2(ponto - Vector2(meio, meio), Vector2(meio * 2 + 1, meio * 2 + 1)), cor_pixel
		)
		return
	# Brilhinho de 1-2px no topo esquerdo em medalhas maiores
	if raio >= 6:
		item.draw_rect(
			Rect2(ponto.x - int(raio * 0.45), ponto.y - int(raio * 0.45), 2, 1), Paleta.NUVEM_LUZ
		)
		item.draw_rect(
			Rect2(ponto.x - int(raio * 0.45), ponto.y - int(raio * 0.45) + 1, 1, 1),
			Paleta.NUVEM_LUZ
		)


## Botão em pílula escura com deslocamento suave e barra Rosa-Amora quando selecionado
static func desenhar_botao(
	item: CanvasItem,
	retangulo: Rect2,
	rotulo: String,
	selecionado: bool,
	tempo: float,
	nome_icone := "",
	distintivo := ""
) -> void:
	var deslocamento := 4.0 if selecionado else 0.0
	var caixa := Rect2(
		roundf(retangulo.position.x + deslocamento),
		roundf(retangulo.position.y),
		roundf(retangulo.size.x),
		roundf(retangulo.size.y)
	)
	var cor_fundo := Paleta.INTERFACE_SELECAO if selecionado else Paleta.INTERFACE_FUNDO
	var cor_borda := Paleta.SLIME_COR if selecionado else Paleta.INTERFACE_BORDA
	desenhar_painel(item, caixa, cor_fundo, cor_borda, Color(0, 0, 0, 0), true)

	if selecionado:
		# Barra vertical Rosa-Amora + filete claro no topo
		item.draw_rect(
			Rect2(caixa.position.x + 1, caixa.position.y + 2, 3, caixa.size.y - 4), Paleta.SLIME_COR
		)
		item.draw_rect(
			Rect2(caixa.position.x + 1, caixa.position.y + 2, 1, caixa.size.y - 4), Paleta.SLIME_LUZ
		)
		# Ponteiro animado à esquerda do botão
		var pulsar := 1.0 if int(tempo * 5.0) % 2 == 0 else 0.0
		var y_seta := caixa.position.y + floorf(caixa.size.y * 0.5) - 2.0
		item.draw_rect(Rect2(caixa.position.x - 7.0 + pulsar, y_seta, 2, 5), Paleta.SLIME_CONTORNO)
		item.draw_rect(
			Rect2(caixa.position.x - 5.0 + pulsar, y_seta + 1, 2, 3), Paleta.SLIME_CONTORNO
		)
		item.draw_rect(Rect2(caixa.position.x - 6.0 + pulsar, y_seta + 1, 1, 3), Paleta.SLIME_LUZ)
		item.draw_rect(
			Rect2(caixa.position.x - 5.0 + pulsar, y_seta + 2, 1, 1), Paleta.SLIME_BRILHO
		)

	var x_texto := caixa.position.x + (10.0 if selecionado else 9.0)
	var y_centro := caixa.position.y + floorf((caixa.size.y - 7.0) * 0.5)
	if not nome_icone.is_empty():
		var cor_icone := Paleta.SLIME_LUZ if selecionado else Paleta.INTERFACE_TEXTO_SUAVE
		desenhar_icone(
			item, nome_icone, Vector2(x_texto, y_centro), cor_icone, Paleta.INTERFACE_SOMBRA
		)
		x_texto += 12.0

	var cor_texto := Paleta.INTERFACE_TEXTO if selecionado else Paleta.INTERFACE_TEXTO_SUAVE
	FontePixel.desenhar(
		item,
		rotulo,
		Vector2(x_texto, y_centro),
		cor_texto,
		1,
		HORIZONTAL_ALIGNMENT_LEFT,
		0.0,
		Paleta.INTERFACE_SOMBRA
	)

	if not distintivo.is_empty():
		var largura_distintivo := float(FontePixel.largura_linha(distintivo)) + 8.0
		var caixa_distintivo := Rect2(
			caixa.end.x - largura_distintivo - 6.0,
			caixa.position.y + floorf((caixa.size.y - 13.0) * 0.5),
			largura_distintivo,
			13.0
		)
		desenhar_rebaixado(
			item,
			caixa_distintivo,
			Paleta.INTERFACE_SOMBRA,
			Paleta.OURO_ESCURO if selecionado else Paleta.INTERFACE_BORDA
		)
		FontePixel.desenhar(
			item,
			distintivo,
			Vector2(caixa_distintivo.position.x, caixa_distintivo.position.y + 3.0),
			Paleta.OURO_LUZ if selecionado else Paleta.INTERFACE_TEXTO_SUAVE,
			1,
			HORIZONTAL_ALIGNMENT_CENTER,
			caixa_distintivo.size.x
		)


## Linha selecionável dentro de cartões (Opções, Controles, Pausa)
static func desenhar_linha_opcao(
	item: CanvasItem, retangulo: Rect2, selecionada: bool, alerta := false
) -> void:
	var caixa := Rect2(retangulo.position.round(), retangulo.size.round())
	if not selecionada:
		return
	var cor_fundo := Paleta.SLIME_CONTORNO if alerta else Paleta.INTERFACE_SELECAO
	var cor_borda := Paleta.OURO_LUZ if alerta else Paleta.SLIME_COR
	item.draw_rect(
		Rect2(caixa.position.x + 1, caixa.position.y, caixa.size.x - 2, caixa.size.y), cor_borda
	)
	item.draw_rect(
		Rect2(caixa.position.x, caixa.position.y + 1, caixa.size.x, caixa.size.y - 2), cor_borda
	)
	item.draw_rect(
		Rect2(caixa.position.x + 1, caixa.position.y + 1, caixa.size.x - 2, caixa.size.y - 2),
		cor_fundo
	)
	item.draw_rect(
		Rect2(caixa.position.x + 1, caixa.position.y + 2, 2, caixa.size.y - 4),
		Paleta.OURO_LUZ if alerta else Paleta.SLIME_LUZ
	)


## Tecla/botão em miniatura com borda de relevo inferior
static func desenhar_tecla(
	item: CanvasItem,
	texto: String,
	posicao: Vector2,
	largura_minima := 16.0,
	destaque := false,
	estilo_controle := false
) -> float:
	var largura_texto := float(FontePixel.largura_linha(texto))
	var largura := maxf(largura_minima, largura_texto + 8.0)
	var caixa := Rect2(roundf(posicao.x), roundf(posicao.y), roundf(largura), 13.0)
	var cor_borda := (
		Paleta.SLIME_LUZ
		if destaque
		else (Paleta.OURO_ESCURO if estilo_controle else Paleta.INTERFACE_BORDA_LUZ)
	)
	var cor_fundo := Paleta.INTERFACE_SELECAO if destaque else Paleta.INTERFACE_CARTAO
	item.draw_rect(
		Rect2(caixa.position.x + 1, caixa.position.y, caixa.size.x - 2, caixa.size.y), cor_borda
	)
	item.draw_rect(
		Rect2(caixa.position.x, caixa.position.y + 1, caixa.size.x, caixa.size.y - 2), cor_borda
	)
	item.draw_rect(
		Rect2(caixa.position.x + 1, caixa.position.y + 1, caixa.size.x - 2, caixa.size.y - 3),
		cor_fundo
	)
	# Relevo na base da tecla
	item.draw_rect(
		Rect2(caixa.position.x + 1, caixa.end.y - 2, caixa.size.x - 2, 1), Paleta.INTERFACE_SOMBRA
	)
	var cor_texto := (
		Paleta.INTERFACE_TEXTO
		if destaque
		else (Paleta.OURO_LUZ if estilo_controle else Paleta.INTERFACE_TEXTO)
	)
	FontePixel.desenhar(
		item,
		texto,
		Vector2(caixa.position.x, caixa.position.y + 3.0),
		cor_texto,
		1,
		HORIZONTAL_ALIGNMENT_CENTER,
		caixa.size.x
	)
	return largura


## Medidor de volume em 10 segmentos pixelados + porcentagem
static func desenhar_barra_volume(
	item: CanvasItem, origem: Vector2, passos: int, maximo: int, selecionada: bool
) -> void:
	var x := roundf(origem.x)
	var y := roundf(origem.y)
	for indice in maximo:
		var cheio := indice < passos
		var barra := Rect2(x + indice * 6, y, 4, 9)
		item.draw_rect(barra, Paleta.INTERFACE_SOMBRA)
		if cheio:
			var cor := Paleta.SLIME_COR if selecionada else Paleta.SLIME_SOMBRA
			var cor_topo := Paleta.SLIME_LUZ if selecionada else Paleta.SLIME_COR
			item.draw_rect(
				Rect2(barra.position.x, barra.position.y + 1, barra.size.x, barra.size.y - 1), cor
			)
			item.draw_rect(Rect2(barra.position.x, barra.position.y, barra.size.x, 2), cor_topo)
		else:
			item.draw_rect(
				Rect2(barra.position.x, barra.position.y + 3, barra.size.x, 4),
				Paleta.INTERFACE_CARTAO
			)
	var rotulo := "%d%%" % (passos * 10)
	FontePixel.desenhar(
		item,
		rotulo,
		Vector2(x + maximo * 6 + 6, y + 1),
		Paleta.INTERFACE_TEXTO if selecionada else Paleta.INTERFACE_TEXTO_SUAVE,
		1,
		HORIZONTAL_ALIGNMENT_RIGHT,
		24.0
	)


## Interruptor ligado/desligado limpo
static func desenhar_interruptor(
	item: CanvasItem, origem: Vector2, ligado: bool, texto: String, selecionado: bool
) -> void:
	var x := roundf(origem.x)
	var y := roundf(origem.y)
	var trilho := Rect2(x, y, 22, 11)
	var cor_borda := Paleta.GRAMA_MEIO if ligado else Paleta.INTERFACE_BORDA
	if selecionado:
		cor_borda = Paleta.GRAMA_TOPO if ligado else Paleta.SLIME_LUZ
	desenhar_rebaixado(
		item, trilho, Paleta.GRAMA_CONTORNO if ligado else Paleta.INTERFACE_SOMBRA, cor_borda
	)
	var x_pino := x + (12 if ligado else 2)
	item.draw_rect(
		Rect2(x_pino, y + 2, 8, 7), Paleta.GRAMA_TOPO if ligado else Paleta.INTERFACE_TEXTO_APAGADO
	)
	item.draw_rect(
		Rect2(x_pino, y + 2, 8, 2), Paleta.NUVEM_LUZ if ligado else Paleta.INTERFACE_TEXTO_SUAVE
	)
	FontePixel.desenhar(
		item,
		texto,
		Vector2(x + 28, y + 2),
		(
			(Paleta.GRAMA_TOPO if ligado else Paleta.INTERFACE_TEXTO_SUAVE)
			if selecionado
			else Paleta.INTERFACE_TEXTO_SUAVE
		)
	)


## Logo em pixel art de SLIME ADVENTURE + selo da jam THE LAST PIXEL
static func desenhar_logo(item: CanvasItem, esquerda_x: float, topo_y: float, tempo: float) -> void:
	var x := roundf(esquerda_x)
	var y := roundf(topo_y)
	var linha_superior := "SLIME"
	var linha_inferior := "ADVENTURE"

	# "SLIME" em escala 3x com sombra firme, contorno grosso e brilho interno alinhado às hastes
	FontePixel.desenhar(
		item,
		linha_superior,
		Vector2(x + 2, y + 3),
		Paleta.INTERFACE_SOMBRA,
		3,
		HORIZONTAL_ALIGNMENT_LEFT,
		0.0,
		Paleta.INTERFACE_SOMBRA,
		true
	)
	FontePixel.desenhar(
		item,
		linha_superior,
		Vector2(x, y),
		Paleta.SLIME_COR,
		3,
		HORIZONTAL_ALIGNMENT_LEFT,
		0.0,
		Paleta.SLIME_CONTORNO,
		true
	)
	# Brilhos no topo exato das letras S, I e E (escala 3x: passo 18px por letra)
	for faixa_brilho: Vector2i in [Vector2i(4, 10), Vector2i(39, 9), Vector2i(73, 12)]:
		item.draw_rect(Rect2(x + faixa_brilho.x, y + 1, faixa_brilho.y, 2), Paleta.SLIME_LUZ)
		item.draw_rect(
			Rect2(x + faixa_brilho.x + 1, y + 1, mini(4, faixa_brilho.y - 2), 1),
			Paleta.SLIME_BRILHO
		)

	# Gotinhas de gosma penduradas sob as bases exatas de S, L e E
	var gota_animada := int(roundf(sin(tempo * 2.6) * 1.0))
	for gota: Vector3i in [
		Vector3i(6, 21, 4), Vector3i(27, 21, 6 + gota_animada), Vector3i(81, 21, 4)
	]:
		item.draw_rect(Rect2(x + gota.x - 1, y + gota.y, 4, gota.z + 1), Paleta.SLIME_CONTORNO)
		item.draw_rect(Rect2(x + gota.x, y + gota.y, 2, gota.z), Paleta.SLIME_COR)
		item.draw_rect(Rect2(x + gota.x, y + gota.y, 1, maxi(1, gota.z - 2)), Paleta.SLIME_LUZ)

	# "ADVENTURE" em escala 2x em creme quente com contorno firme
	var y_segunda := y + 29.0
	FontePixel.desenhar(
		item,
		linha_inferior,
		Vector2(x + 2, y_segunda + 2),
		Paleta.INTERFACE_SOMBRA,
		2,
		HORIZONTAL_ALIGNMENT_LEFT,
		0.0,
		Paleta.INTERFACE_SOMBRA,
		true
	)
	FontePixel.desenhar(
		item,
		linha_inferior,
		Vector2(x, y_segunda),
		Paleta.INTERFACE_TEXTO,
		2,
		HORIZONTAL_ALIGNMENT_LEFT,
		0.0,
		Paleta.SLIME_CONTORNO,
		true
	)

	# Selo da jam logo abaixo: "JAM" apagado + "THE LAST PIXEL" dourado (é a jam, não um subtítulo)
	var prefixo := "JAM "
	var etiqueta := "THE LAST PIXEL"
	var largura_prefixo := float(FontePixel.largura_linha(prefixo))
	var largura_etiqueta := largura_prefixo + float(FontePixel.largura_linha(etiqueta)) + 18.0
	var caixa_etiqueta := Rect2(x, y_segunda + 21.0, largura_etiqueta, 14.0)
	desenhar_painel(
		item, caixa_etiqueta, Paleta.INTERFACE_FUNDO, Paleta.OURO_ESCURO, Color(0, 0, 0, 0), true
	)
	# Pontinho pixel brilhando ao lado do selo
	var cor_ponto: Color = PixelPerdido.CORES[int(tempo * 4.5) % PixelPerdido.CORES.size()]
	item.draw_rect(
		Rect2(caixa_etiqueta.position.x + 5, caixa_etiqueta.position.y + 5, 3, 3), cor_ponto
	)
	FontePixel.desenhar(
		item,
		prefixo,
		Vector2(caixa_etiqueta.position.x + 12, caixa_etiqueta.position.y + 4),
		Paleta.INTERFACE_TEXTO_SUAVE
	)
	FontePixel.desenhar(
		item,
		etiqueta,
		Vector2(caixa_etiqueta.position.x + 12 + largura_prefixo, caixa_etiqueta.position.y + 4),
		Paleta.OURO_LUZ
	)


static func largura_recordes(mostrar_pixel: bool) -> float:
	var largura_tempo := float(FontePixel.largura_linha("0:00.00"))
	return DESLOCAMENTO_TEMPO_PIXEL + 9.0 + largura_tempo if mostrar_pixel else 11.0 + largura_tempo


static func desenhar_recordes(
	item: CanvasItem,
	origem: Vector2,
	tempo: float,
	tempo_com_pixel: float,
	mostrar_pixel: bool,
	tempo_animacao: float
) -> void:
	desenhar_icone(item, "relogio", origem, Paleta.INTERFACE_TEXTO_SUAVE)
	FontePixel.desenhar(
		item,
		texto_recorde(tempo),
		origem + Vector2(11, 0),
		Paleta.INTERFACE_TEXTO_SUAVE if tempo != INF else Paleta.INTERFACE_TEXTO_APAGADO
	)
	if not mostrar_pixel:
		return
	var x_pixel := origem.x + DESLOCAMENTO_TEMPO_PIXEL
	var tem_tempo := tempo_com_pixel != INF
	var cor_pixel: Color = (
		PixelPerdido.CORES[int(tempo_animacao * 5.0) % PixelPerdido.CORES.size()]
		if tem_tempo
		else Paleta.INTERFACE_BORDA
	)
	item.draw_rect(Rect2(x_pixel, origem.y + 1.0, 5, 5), Paleta.MEDALHA_CONTORNO)
	item.draw_rect(Rect2(x_pixel + 1.0, origem.y + 2.0, 3, 3), cor_pixel)
	FontePixel.desenhar(
		item,
		texto_recorde(tempo_com_pixel),
		Vector2(x_pixel + 9.0, origem.y),
		Paleta.OURO_LUZ if tem_tempo else Paleta.INTERFACE_TEXTO_APAGADO
	)


static func texto_recorde(segundos: float) -> String:
	return "-:--.--" if segundos == INF else Hud._formatar(segundos)


static func rotulo_dica(item: CanvasItem, nome: String) -> String:
	var jogo := item.get_node_or_null("/root/Jogo")
	return jogo.rotulo_dica(nome) if jogo else nome.to_upper()


## Faixa discreta de dicas no rodapé (cada item é [texto_tecla, rotulo])
static func desenhar_rodape(item: CanvasItem, dicas: Array, y := 253.0) -> void:
	var largura_total := 0.0
	var medidas: Array[Dictionary] = []
	for indice in dicas.size():
		var tecla: String = dicas[indice][0]
		var rotulo: String = dicas[indice][1]
		var largura_tecla := maxf(14.0, float(FontePixel.largura_linha(tecla)) + 8.0)
		var largura_rotulo := float(FontePixel.largura_linha(rotulo))
		medidas.append(
			{
				"tecla": tecla,
				"rotulo": rotulo,
				"largura_tecla": largura_tecla,
				"largura_rotulo": largura_rotulo
			}
		)
		largura_total += largura_tecla + 4.0 + largura_rotulo
		if indice < dicas.size() - 1:
			largura_total += 14.0

	var x := floorf((480.0 - largura_total) * 0.5)
	var fundo_rodape := Rect2(x - 8.0, y - 3.0, largura_total + 16.0, 17.0)
	item.draw_rect(
		Rect2(
			fundo_rodape.position.x + 1,
			fundo_rodape.position.y,
			fundo_rodape.size.x - 2,
			fundo_rodape.size.y
		),
		Color(Paleta.INTERFACE_SOMBRA, 0.78)
	)
	item.draw_rect(
		Rect2(
			fundo_rodape.position.x,
			fundo_rodape.position.y + 1,
			fundo_rodape.size.x,
			fundo_rodape.size.y - 2
		),
		Color(Paleta.INTERFACE_SOMBRA, 0.78)
	)
	for item_dica: Dictionary in medidas:
		desenhar_tecla(item, item_dica["tecla"], Vector2(x, y - 1.0), 14.0)
		x += float(item_dica["largura_tecla"]) + 4.0
		FontePixel.desenhar(
			item, item_dica["rotulo"], Vector2(x, y + 2.0), Paleta.INTERFACE_TEXTO_SUAVE
		)
		x += float(item_dica["largura_rotulo"]) + 14.0
