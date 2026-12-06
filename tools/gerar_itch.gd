extends Node
## Arte da página do itch.io com o desenho do próprio jogo (fonte, paleta, logo, teclas, slime):
## banner, títulos de seção, divisor, quadro dos controles e o ladrilho do fundo. Grava PNGs já
## ampliados (pixel inteiro, sem suavizar) em build/itch/. Precisa de janela (não roda em
## headless): godot --path . tools/gerar_itch.tscn

const PASTA := "res://build/itch/"
const ESCALA := 3
## Títulos das seções: [arquivo, texto, ícone]
const TITULOS := [
	["titulo_sobre", "ABOUT", "slime"],
	["titulo_como_jogar", "HOW IT WORKS", "primeiro_rastro"],
	["titulo_passagens", "THE PASSAGES", "prisma"],
	["titulo_controles", "CONTROLS", "controle"],
	["titulo_codigo", "OPEN SOURCE", "estrela"],
]
## Linhas do quadro dos controles: [ação, teclas do teclado, botões do controle (Xbox)]
const CONTROLES := [
	["MOVE", ["ARROWS", "WASD"], ["D-PAD", "LS"]],
	["JUMP", ["C", "Z", "SPACE"], ["A"]],
	["RUN (HOLD)", ["SHIFT"], ["X"]],
	["CROSS THE GOO", ["X"], ["RB", "LB"]],
	["LOOK AROUND", ["Q", "+ ARROWS"], ["RS"]],
	["RESTART RUN", ["R"], ["VIEW"]],
	["PAUSE", ["ESC"], ["MENU"]],
]
const CELULA_SLIME := 28
## Altura do corpo por estágio (igual a Slime: os olhos sobem e descem com ela)
const ALTURA_ESTAGIO := [1, 2, 4, 6, 7, 9, 11, 12, 14]
## Estágios mostrados encolhendo até o último pixel: [estágio, x do pé, pose dos olhos]
## (pose: 0 normal, 2 arregalado, 3 pânico, como na Slime)
const ENCOLHENDO := [[8, 16, 0], [6, 44, 0], [4, 68, 2], [2, 88, 2], [0, 106, 3]]
const LUPA := Rect2(142, 4, 72, 56)
const LUPA_ZOOM := 4
const LINHA_SLIME_CHEIA := 8  ## linha do spritesheet com a slime de massa cheia
const COLUNA_TECLADO := 96.0
const X_TEXTO_TITULO := 32.0
const COLUNA_CONTROLE := 188.0

var _textura_slime: Texture2D
var _textura_olhos: Texture2D


func _ready() -> void:
	_textura_slime = load("res://arte/slime.png")
	_textura_olhos = load("res://arte/olhos.png")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PASTA))
	await get_tree().process_frame
	await _gravar("banner", Vector2i(200, 78), _desenhar_banner)
	for titulo: Array in TITULOS:
		var largura := int(X_TEXTO_TITULO) + 2 + FontePixel.largura_linha(titulo[1], 2)
		await _gravar(titulo[0], Vector2i(largura, 28), _desenhar_titulo.bind(titulo[1], titulo[2]))
	await _gravar("divisor", Vector2i(220, 11), _desenhar_divisor)
	await _gravar("ultimo_pixel", Vector2i(224, 78), _desenhar_ultimo_pixel)
	await _gravar("controles", Vector2i(258, 24 + CONTROLES.size() * 17), _desenhar_controles)
	await _gravar("fundo", Vector2i(64, 64), _desenhar_fundo, false)
	print("arte do itch em ", ProjectSettings.globalize_path(PASTA))
	get_tree().quit()


## Desenha numa SubViewport do tamanho dado e grava ampliado; transparente fora do desenho
func _gravar(nome: String, tamanho: Vector2i, desenho: Callable, transparente := true) -> void:
	var tela := SubViewport.new()
	tela.size = tamanho
	tela.transparent_bg = transparente
	tela.render_target_update_mode = SubViewport.UPDATE_ONCE
	var quadro := Node2D.new()
	quadro.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # zoom da lupa sem borrar
	quadro.draw.connect(func() -> void: desenho.call(quadro))
	tela.add_child(quadro)
	add_child(tela)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var imagem := tela.get_texture().get_image()
	imagem.resize(tamanho.x * ESCALA, tamanho.y * ESCALA, Image.INTERPOLATE_NEAREST)
	imagem.save_png(ProjectSettings.globalize_path(PASTA + nome + ".png"))
	tela.queue_free()


## Logo do jogo, a slime grande ao lado com a poça de gosma e o Pixel Prismático no ar
func _desenhar_banner(item: CanvasItem) -> void:
	EstiloInterface.desenhar_logo(item, 8.0, 10.0, 0.0)
	_desenhar_gosma(item, Vector2(142, 66), 50.0)
	_desenhar_slime(item, Vector2(164, 66))
	_desenhar_pixel_prismatico(item, Vector2(184, 30))


## Ícone + título em fonte do jogo (rosa da slime com contorno) + sublinhado de gosma pingando
func _desenhar_titulo(item: CanvasItem, texto: String, icone: String) -> void:
	var centro_icone := Vector2(13, 12)
	match icone:
		"slime":
			_desenhar_slime(item, Vector2(14, 26))
		"prisma":
			EstiloInterface.desenhar_medalha(item, centro_icone, Fase.Medalha.PIXEL_PERFEITO, 7)
		_:
			# Ícones da interface (7x7) em dobro, para ficarem do tamanho do título
			item.draw_set_transform(centro_icone - Vector2(7, 7), 0.0, Vector2(2, 2))
			EstiloInterface.desenhar_icone(
				item, icone, Vector2.ZERO, Paleta.SLIME_COR, Paleta.SLIME_CONTORNO
			)
			item.draw_set_transform(Vector2.ZERO)
	FontePixel.desenhar(
		item,
		texto,
		Vector2(X_TEXTO_TITULO, 5),
		Paleta.SLIME_COR,
		2,
		HORIZONTAL_ALIGNMENT_LEFT,
		0.0,
		Paleta.SLIME_CONTORNO,
		true
	)
	var largura := float(FontePixel.largura_linha(texto, 2))
	_desenhar_gosma(item, Vector2(X_TEXTO_TITULO, 23), largura)


## A premissa numa imagem: a slime encolhendo pelos estágios sobre a gosma até o último pixel, e
## a lupa do HUD (4x) mostrando o pixel com os olhões, que nunca encolhem
func _desenhar_ultimo_pixel(item: CanvasItem) -> void:
	var chao := 52.0
	_desenhar_gosma(item, Vector2(2, chao), 112.0)
	for estagio: Array in ENCOLHENDO:
		_desenhar_slime(item, Vector2(estagio[1], chao), estagio[0], estagio[2])
	# Linhas de zoom do último pixel até os cantos da lupa
	var alvo := Vector2(106, chao - 4)
	for canto: Vector2 in [LUPA.position, LUPA.position + Vector2(0, LUPA.size.y)]:
		var passos := int(alvo.distance_to(canto) / 3.0)
		for passo in passos:
			var ponto := alvo.lerp(canto, float(passo) / float(passos)).round()
			item.draw_rect(Rect2(ponto, Vector2.ONE), Color(Paleta.INTERFACE_BORDA_LUZ, 0.8))
	# Lupa: moldura escura, parede do laboratório e o pedaço ampliado em volta do último pixel
	item.draw_rect(LUPA.grow(2), Paleta.INTERFACE_SOMBRA)
	item.draw_rect(LUPA.grow(1), Paleta.SLIME_COR)
	item.draw_rect(LUPA, Paleta.LABORATORIO_PAREDE_FUNDO)
	var meio := LUPA.position + LUPA.size * 0.5
	item.draw_set_transform(meio, 0.0, Vector2.ONE * LUPA_ZOOM)
	var largura := LUPA.size.x / float(LUPA_ZOOM)
	_desenhar_gosma(item, Vector2(-largura * 0.5, 4), largura)
	_desenhar_slime(item, Vector2(0, 4), 0, 3)
	item.draw_set_transform(Vector2.ZERO)
	# Etiqueta embaixo, como a do HUD
	var etiqueta := Rect2(LUPA.position.x + 18, LUPA.end.y + 4, 36, 11)
	item.draw_rect(etiqueta.grow(1), Paleta.SLIME_COR)
	item.draw_rect(etiqueta, Paleta.INTERFACE_FUNDO)
	FontePixel.desenhar(
		item,
		"1 PX",
		Vector2(etiqueta.position.x, etiqueta.position.y + 2),
		Paleta.INTERFACE_TEXTO,
		1,
		HORIZONTAL_ALIGNMENT_CENTER,
		etiqueta.size.x
	)


## Linha fina da borda dos painéis do jogo, mais clara perto do meio, com uma gota de gosma de
## cada lado do Pixel Prismático
func _desenhar_divisor(item: CanvasItem) -> void:
	var meio := 110.0
	for lado: float in [-1.0, 1.0]:
		for passo in 92:
			var x := meio + lado * float(12 + passo)
			var cor := Paleta.INTERFACE_BORDA_LUZ if passo < 30 else Paleta.INTERFACE_BORDA
			item.draw_rect(Rect2(x, 5, 1, 1), cor)
		_desenhar_gota(item, Vector2(meio + lado * 8.0, 5))
	_desenhar_pixel_prismatico(item, Vector2(meio, 5))


## Gotinha de gosma (3x4) com brilho, de pé na linha `base`
func _desenhar_gota(item: CanvasItem, base: Vector2) -> void:
	item.draw_rect(Rect2(base.x - 1, base.y - 3, 3, 4), Paleta.RASTRO_CONTORNO)
	item.draw_rect(Rect2(base.x - 2, base.y - 1, 5, 2), Paleta.RASTRO_CONTORNO)
	item.draw_rect(Rect2(base.x - 1, base.y - 1, 3, 1), Paleta.RASTRO_MEIO)
	item.draw_rect(Rect2(base.x, base.y - 2, 1, 2), Paleta.RASTRO_MEIO)
	item.draw_rect(Rect2(base.x - 1, base.y - 1, 1, 1), Paleta.RASTRO_LUZ)


## Quadro com as ações e as teclas de teclado e de controle (letras de Xbox)
func _desenhar_controles(item: CanvasItem) -> void:
	var caixa := Rect2(Vector2.ZERO, item.get_viewport_rect().size)
	EstiloInterface.desenhar_painel(
		item, caixa, Paleta.INTERFACE_FUNDO, Paleta.INTERFACE_BORDA, Paleta.SLIME_COR, true
	)
	FontePixel.desenhar(
		item, "KEYBOARD", Vector2(COLUNA_TECLADO, 9), Paleta.INTERFACE_TEXTO_APAGADO
	)
	FontePixel.desenhar(
		item, "CONTROLLER", Vector2(COLUNA_CONTROLE, 9), Paleta.INTERFACE_TEXTO_APAGADO
	)
	for indice in CONTROLES.size():
		var linha: Array = CONTROLES[indice]
		var y := 22.0 + float(indice) * 17.0
		FontePixel.desenhar(item, linha[0], Vector2(9, y + 3), Paleta.INTERFACE_TEXTO)
		var x := COLUNA_TECLADO
		for tecla: String in linha[1]:
			if tecla.begins_with("+"):
				FontePixel.desenhar(item, tecla, Vector2(x, y + 3), Paleta.INTERFACE_TEXTO_SUAVE)
				x += float(FontePixel.largura_linha(tecla)) + 3.0
				continue
			x += EstiloInterface.desenhar_tecla(item, tecla, Vector2(x, y)) + 2.0
		x = COLUNA_CONTROLE
		for botao: String in linha[2]:
			x += EstiloInterface.desenhar_tecla(item, botao, Vector2(x, y), 16.0, false, true) + 2.0


## Ladrilho do fundo da página: tijolos do laboratório bem escuros com duas faíscas apagadas
## (repete sem emenda: os tijolos fecham nas bordas)
func _desenhar_fundo(item: CanvasItem) -> void:
	item.draw_rect(Rect2(0, 0, 64, 64), Paleta.LABORATORIO_MOLDURA)
	var tijolo := Paleta.LABORATORIO_PAREDE_FUNDO
	var tijolo_luz := Paleta.LABORATORIO_PAREDE_TIJOLO
	for fileira in 8:
		var deslocamento := 8 if fileira % 2 == 1 else 0
		for coluna in 5:
			var x := coluna * 16 - deslocamento
			var y := fileira * 8
			item.draw_rect(Rect2(x + 1, y + 1, 15, 7), tijolo)
			item.draw_rect(Rect2(x + 1, y + 1, 15, 1), tijolo_luz)
	# Faíscas apagadas de magia e de poção
	item.draw_rect(Rect2(52, 18, 1, 1), Color(Paleta.LABORATORIO_MAGIA_LUZ, 0.35))
	item.draw_rect(Rect2(20, 52, 1, 1), Color(Paleta.LABORATORIO_POCAO_VERDE_LUZ, 0.3))


## Slime parada com os olhos, pé em `pe`, no tamanho do jogo (1 pixel do sprite = 1 pixel da
## arte, como o logo e os títulos). Corpo, último pixel e altura dos olhos seguem a Slime.
func _desenhar_slime(item: CanvasItem, pe: Vector2, estagio := 8, pose_olhos := 0) -> void:
	var origem := pe - Vector2(0, 6)  # a origem da Slime fica 6 px acima do pé
	if estagio == 0:
		item.draw_rect(Rect2(origem + Vector2(-1, 4), Vector2(3, 2)), Paleta.SLIME_CONTORNO)
		item.draw_rect(Rect2(origem + Vector2(0, 4), Vector2.ONE), Paleta.SLIME_BRILHO)
	else:
		item.draw_texture_rect_region(
			_textura_slime,
			Rect2(origem - Vector2(14, 19), Vector2(CELULA_SLIME, CELULA_SLIME)),
			Rect2(0, estagio * CELULA_SLIME, CELULA_SLIME, CELULA_SLIME)
		)
	var altura := float(ALTURA_ESTAGIO[estagio])
	var altura_olhos := 6.0 - altura * 0.55 - 1.0
	if estagio <= 1:
		altura_olhos = 0.0
	elif estagio <= 3:
		altura_olhos = 6.0 - altura - 2.0
	var centro_olhos := (origem + Vector2(0, altura_olhos)).round()
	item.draw_texture_rect_region(
		_textura_olhos,
		Rect2(centro_olhos - Vector2(8, 5), Vector2(16, 10)),
		Rect2(pose_olhos * 16, 0, 16, 10)
	)


## Faixa de gosma (rastro) com topo claro e gotas penduradas, começando em `inicio`
func _desenhar_gosma(item: CanvasItem, inicio: Vector2, largura: float) -> void:
	item.draw_rect(Rect2(inicio + Vector2(0, -1), Vector2(largura, 4)), Paleta.RASTRO_CONTORNO)
	item.draw_rect(Rect2(inicio, Vector2(largura, 2)), Paleta.RASTRO_MEIO)
	item.draw_rect(Rect2(inicio, Vector2(largura, 1)), Paleta.RASTRO_LUZ)
	var passo := 0
	var x := 5.0
	while x < largura - 3.0:
		var altura: int = [3, 5, 2, 6, 4][passo % 5]
		item.draw_rect(Rect2(inicio.x + x - 1, inicio.y + 2, 4, altura + 1), Paleta.RASTRO_CONTORNO)
		item.draw_rect(Rect2(inicio.x + x, inicio.y + 2, 2, altura), Paleta.RASTRO_MEIO)
		item.draw_rect(Rect2(inicio.x + x, inicio.y + 2, 1, maxi(1, altura - 2)), Paleta.RASTRO_LUZ)
		x += float([11, 17, 9, 14, 20][passo % 5])
		passo += 1


## Pixel Prismático: quadradinho em arco-íris com os 4 raios em cruz
func _desenhar_pixel_prismatico(item: CanvasItem, centro: Vector2) -> void:
	item.draw_rect(Rect2(centro - Vector2(3, 3), Vector2(7, 7)), Paleta.MEDALHA_CONTORNO)
	var cores: Array = PixelPerdido.CORES
	for linha in 5:
		for coluna in 5:
			var cor: Color = cores[(linha + coluna) % cores.size()]
			item.draw_rect(Rect2(centro + Vector2(coluna - 2, linha - 2), Vector2.ONE), cor)
	item.draw_rect(Rect2(centro + Vector2(-1, -1), Vector2.ONE), Paleta.OLHO_BRANCO)
	for direcao: Vector2 in [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]:
		item.draw_rect(Rect2(centro + direcao * 6.0, Vector2.ONE), Paleta.OLHO_BRANCO)
		item.draw_rect(Rect2(centro + direcao * 8.0, Vector2.ONE), Color(Paleta.OLHO_BRANCO, 0.5))
