extends SceneTree
## Gera todos os PNGs de pixel art do projeto em res://arte/:
##   - arte/slime.png  (9 estágios de peso/massa x 20
## poses fluidas x 2 paletas: com dash / sem dash)
##   - arte/olhos.png  (6 expressões que nunca encolhem:
## normal, piscando, arregalado, panico, feliz, triste)
##   - arte/tiles.png  (1 tile base 16x16: solido; grama e bordas vêm de terreno.gd)
##
## Poses (0..19, célula 28x28):
##   No chão (base apoiada no solo em y=24):
##     0: IDLE_1 (parada normal)
##     1: IDLE_2 (respiração baixa)
##     2: CORRE_IMPULSO (inclinada frente, saindo)
##     3: CORRE_ARCO (meio do passo, erguida)
##     4: CORRE_ESTICA (corrida veloz alongada)
##     5: POUSO (esmagada com peso no impacto)
##     6: FREIO (derrapando/invertendo contra o embalo)
##   No ar (100% redonda/gota com contorno completo 360°, SEM base achatada!):
##     7: PULO_SUBIDA (gota vertical subindo)
##     8: PULO_VELOZ (gota inclinada saltando com velocidade)
##     9: APICE_AR (esfera perfeitamente redonda no topo do pulo)
##    10: CAINDO (gota gordinha caindo com peso embaixo)
##    11: CAINDO_VELOZ (queda rápida alongada)
##   Parede, Dash e Portal:
##    12: PAREDE (achatada na parede à direita)
##    13: DASH_H (cometa aerodinâmico horizontal)
##    14: DASH_DIAG_CIMA (cometa diagonal -45°)
##    15: DASH_DIAG_BAIXO (cometa diagonal +45°)
##    16: PORTAL_ESFERA (orbe luminoso atravessando a parede)
##   Amortecimento de pouso (no chão, base apoiada em y=24):
##    17: POUSO_CONTATO (primeiro toque no solo, base alargando enquanto o topo ainda desce)
##    18: POUSO_PESADO (esmagamento fundo absorvendo queda alta)
##    19: POUSO_REBOTE (quique elástico pra cima antes de voltar ao normal)
##
## Uso: godot --headless --path . -s tools/gerar_arte.gd

const TILE := 16
const CELULA_SLIME := 28
const CENTRO_X := 14
const PE_Y := 24
const POSES := 20

# 9 estágios de peso: índice 0 = último pixel (1x1), índice 8 = cheia (16x14)
const ESTAGIOS := [
	Vector2i(1, 1),
	Vector2i(2, 2),
	Vector2i(4, 4),
	Vector2i(6, 6),
	Vector2i(8, 7),
	Vector2i(10, 9),
	Vector2i(12, 11),
	Vector2i(14, 12),
	Vector2i(16, 14),
]

const OLHOS_GRADE := [
	# 0: normal
	[".KK...KK.", "KWWK.KWWK", "KWKK.KWKK", "KWWK.KWWK", ".KK...KK."],
	# 1: piscando
	[".........", ".........", "KKK...KKK", ".KK...KK."],
	# 2: arregalado
	[".KKK...KKK.", "KWWWK.KWWWK", "KWWKK.KWWKK", "KWWKK.KWWKK", "KWWWK.KWWWK", ".KKK...KKK."],
	# 3: panico ("zoião" do último pixel)
	[
		".KKK...KKK.",
		"KWWWK.KWWWK",
		"KWWWK.KWWWK",
		"KWWKK.KWWKK",
		"KWWWK.KWWWK",
		"KWWWK.KWWWK",
		"KWWWK.KWWWK",
		".KKK...KKK."
	],
	# 4: feliz
	[".KK...KK.", "K..K.K..K", "K..K.K..K", "........."],
	# 5: triste (passagem fechada: olhos fechados caídos, a ponta de dentro mais alta)
	[".........", "..KK.KK..", "KK.....KK"],
]


func _init() -> void:
	_gerar_tiles()
	_gerar_slime()
	_gerar_olhos()
	_gerar_bloco_chave()
	print(
		"arte gerada com sucesso (tiles.png, slime.png 20 poses x 9 pesos, olhos.png, bloco_chave.png)"
	)
	quit()


# --- 1. TILES (1 tile único 16x16: terreno sólido do Matagal) ----------------


## Tile da camada BlocosChave: a mesma pedra com fechadura que o BlocoChave desenha em jogo
func _gerar_bloco_chave() -> void:
	var imagem := Image.create(TILE, TILE, false, Image.FORMAT_RGBA8)
	for item: Array in BlocoChave.PEDRA:
		imagem.fill_rect(Rect2i(item[0]), item[1])
	imagem.save_png("res://arte/bloco_chave.png")


func _gerar_tiles() -> void:
	var imagem := Image.create(TILE, TILE, false, Image.FORMAT_RGBA8)
	for y in TILE:
		for x in TILE:
			imagem.set_pixel(x, y, Paleta.TERRA_MEIO)
	imagem.save_png("res://arte/tiles.png")


# --- 2. SLIME (9 estágios x 17 poses x 2 paletas) ----------------------------


func _gerar_slime() -> void:
	var imagem := Image.create(
		CELULA_SLIME * POSES, CELULA_SLIME * ESTAGIOS.size() * 2, false, Image.FORMAT_RGBA8
	)
	var paleta_rosa := [
		Paleta.SLIME_CONTORNO,
		Paleta.SLIME_SOMBRA,
		Paleta.SLIME_COR,
		Paleta.SLIME_LUZ,
		Paleta.SLIME_BRILHO,
	]
	var paleta_azul := [
		Paleta.SEM_DASH_CONTORNO,
		Paleta.SEM_DASH_SOMBRA,
		Paleta.SEM_DASH_COR,
		Paleta.SEM_DASH_LUZ,
		Paleta.SEM_DASH_BRILHO,
	]

	for variante in 2:
		var cores := paleta_rosa if variante == 0 else paleta_azul
		for estagio in ESTAGIOS.size():
			var tamanho: Vector2i = ESTAGIOS[estagio]
			for pose in POSES:
				var origem_x := pose * CELULA_SLIME
				var origem_y := (variante * ESTAGIOS.size() + estagio) * CELULA_SLIME
				_pintar_pose(imagem, origem_x, origem_y, tamanho.x, tamanho.y, pose, cores)

	imagem.save_png("res://arte/slime.png")


func _pose_no_chao(pose: int) -> bool:
	return pose <= 6 or pose >= 17


func _pintar_pose(
	imagem: Image, origem_x: int, origem_y: int, largura: int, altura: int, pose: int, cores: Array
) -> void:
	# Estágio 0 (1x1 px): último pixel!
	if largura == 1:
		if pose == 16:
			_pintar_portal_esfera(imagem, origem_x, origem_y, 2.5)
		else:
			var y_pixel := PE_Y if _pose_no_chao(pose) else PE_Y - 2
			imagem.set_pixel(origem_x + CENTRO_X, origem_y + y_pixel, cores[2])
		return

	# Estágio 1 (2x2 px): micro-gota responsiva
	if largura == 2:
		_pintar_micro_2px(imagem, origem_x, origem_y, pose, cores)
		return

	# Pose 16: orbe luminoso atravessando a parede (para todos os estágios)
	if pose == 16:
		var raio_orbe := clampf(float(largura + altura) * 0.24, 3.0, 6.2)
		_pintar_portal_esfera(imagem, origem_x, origem_y, raio_orbe)
		return

	var delta_largura := maxi(1, roundi(largura * 0.16))
	var delta_altura := maxi(1, roundi(altura * 0.16))
	var curto := maxi(1, delta_altura - 1)
	var raio_medio := float(largura + altura) * 0.25
	var centro_y_ar := float(PE_Y) - float(altura) * 0.5 + 0.5

	match pose:
		# --- NO CHÃO (base encostada em PE_Y, peso real no solo) ---
		0:  # IDLE_1: parada equilibrada
			_pintar_chao(
				imagem, origem_x, origem_y, float(largura), float(altura), 0.0, 0.08, cores
			)
		1:  # IDLE_2: respiração (sutilmente mais larga e baixa)
			_pintar_chao(
				imagem,
				origem_x,
				origem_y,
				float(largura + maxi(1, delta_largura / 2)),
				float(maxi(3, altura - 1)),
				0.0,
				0.16,
				cores
			)
		2:  # CORRE_IMPULSO: inclina para frente empurrando o corpo
			_pintar_chao(
				imagem,
				origem_x,
				origem_y,
				float(largura + delta_largura),
				float(maxi(3, altura - curto)),
				float(delta_largura) * 1.15,
				0.20,
				cores
			)
		3:  # CORRE_ARCO: contrai e sobe levemente no meio da passada
			_pintar_chao(
				imagem,
				origem_x,
				origem_y,
				float(maxi(4, largura - delta_largura)),
				float(altura + curto),
				float(delta_largura) * 0.35,
				0.02,
				cores
			)
		4:  # CORRE_ESTICA: corrida veloz (rastro) bem baixa e alongada pra frente
			_pintar_chao(
				imagem,
				origem_x,
				origem_y,
				float(largura + delta_largura + 2),
				float(maxi(3, altura - delta_altura)),
				float(delta_largura) * 1.6,
				0.26,
				cores
			)
		5:  # POUSO: esmagada com peso real contra o chão
			_pintar_chao(
				imagem,
				origem_x,
				origem_y,
				float(largura + delta_largura + 1),
				float(maxi(3, altura - delta_altura - 1)),
				0.0,
				0.24,
				cores,
				0.32
			)
		6:  # FREIO: derrapando para trás contra o embalo
			_pintar_chao(
				imagem,
				origem_x,
				origem_y,
				float(largura + delta_largura),
				float(maxi(3, altura - curto)),
				-float(delta_largura) * 1.4,
				0.22,
				cores
			)

		# --- NO AR (100% ORGÂNICA, CONTORNO COMPLETO 360°, SEM BASE RETA!) ---
		7:  # PULO_SUBIDA: gota esticada pra cima (topo redondo, ponta suave embaixo)
			_pintar_ar(
				imagem,
				origem_x,
				origem_y,
				centro_y_ar,
				raio_medio * 1.24,
				raio_medio * 0.80,
				-PI * 0.5,
				0.26,
				cores
			)
		8:  # PULO_VELOZ: gota inclinada ~35° acompanhando pulo correndo / wall jump
			_pintar_ar(
				imagem,
				origem_x,
				origem_y,
				centro_y_ar,
				raio_medio * 1.30,
				raio_medio * 0.78,
				-0.62,
				0.32,
				cores
			)
		9:  # APICE_AR: esfera perfeitamente redonda flutuando no topo do pulo!
			_pintar_ar(
				imagem,
				origem_x,
				origem_y,
				centro_y_ar,
				raio_medio * 0.98,
				raio_medio * 0.98,
				0.0,
				0.0,
				cores
			)
		10:  # CAINDO: gota com barriga pesada redonda embaixo e topo afinado
			_pintar_ar(
				imagem,
				origem_x,
				origem_y,
				centro_y_ar,
				raio_medio * 1.18,
				raio_medio * 0.86,
				PI * 0.5,
				0.26,
				cores
			)
		11:  # CAINDO_VELOZ: queda rápida inclinada pra frente/baixo
			_pintar_ar(
				imagem,
				origem_x,
				origem_y,
				centro_y_ar,
				raio_medio * 1.30,
				raio_medio * 0.78,
				1.12,
				0.34,
				cores
			)

		# --- PAREDE & DASH ---
		12:  # PAREDE: colada na parede à direita, escorrendo com gravidade
			var largura_parede := maxi(3, roundi(largura * 0.70))
			var altura_parede := maxi(4, roundi(altura * 1.22))
			_pintar_parede(imagem, origem_x, origem_y, largura_parede, altura_parede, cores)
		13:  # DASH_H: cometa horizontal veloz
			_pintar_ar(
				imagem,
				origem_x,
				origem_y,
				centro_y_ar,
				raio_medio * 1.44,
				raio_medio * 0.68,
				0.0,
				0.42,
				cores
			)
		14:  # DASH_DIAG_CIMA: cometa diagonal -45°
			_pintar_ar(
				imagem,
				origem_x,
				origem_y,
				centro_y_ar,
				raio_medio * 1.42,
				raio_medio * 0.70,
				-PI * 0.25,
				0.42,
				cores
			)
		15:  # DASH_DIAG_BAIXO: cometa diagonal +45°
			_pintar_ar(
				imagem,
				origem_x,
				origem_y,
				centro_y_ar,
				raio_medio * 1.42,
				raio_medio * 0.70,
				PI * 0.25,
				0.42,
				cores
			)

		# --- AMORTECIMENTO DE POUSO (transição orgânica da queda até o repouso) ---
		17:  # POUSO_CONTATO: base recém-encostada começa a alargar enquanto o topo ainda desce
			_pintar_chao(
				imagem,
				origem_x,
				origem_y,
				minf(19.0, float(largura) + 1.0),
				float(maxi(3, altura - 1)),
				0.0,
				0.22,
				cores,
				0.22
			)
		18:  # POUSO_PESADO: esmagamento máximo de queda alta, panqueca larga assentada no chão
			_pintar_chao(
				imagem,
				origem_x,
				origem_y,
				minf(22.0, float(largura + delta_largura + 3)),
				float(maxi(3, altura - delta_altura - 3)),
				0.0,
				0.16,
				cores,
				0.62
			)
		19:  # POUSO_REBOTE: quique elástico pra cima antes de assentar no chão
			_pintar_chao(
				imagem,
				origem_x,
				origem_y,
				float(maxi(3, largura - maxi(1, delta_largura))),
				float(altura + maxi(1, delta_altura)),
				0.0,
				0.04,
				cores
			)


func _pintar_micro_2px(
	imagem: Image, origem_x: int, origem_y: int, pose: int, cores: Array
) -> void:
	if pose == 16:
		_pintar_portal_esfera(imagem, origem_x, origem_y, 3.0)
		return
	var y_base := PE_Y if _pose_no_chao(pose) else PE_Y - 2
	if pose == 5 or pose == 13 or pose == 18:
		# Achatada / dash horizontal: 3x1
		_pintar_pixel_seguro(imagem, origem_x + CENTRO_X - 1, origem_y + y_base, cores[3])
		_pintar_pixel_seguro(imagem, origem_x + CENTRO_X, origem_y + y_base, cores[2])
		_pintar_pixel_seguro(imagem, origem_x + CENTRO_X + 1, origem_y + y_base, cores[1])
	elif pose == 7 or pose == 11 or pose == 19:
		# Subindo / caindo rápido / rebote vertical: 1x3
		_pintar_pixel_seguro(imagem, origem_x + CENTRO_X, origem_y + y_base - 2, cores[3])
		_pintar_pixel_seguro(imagem, origem_x + CENTRO_X, origem_y + y_base - 1, cores[2])
		_pintar_pixel_seguro(imagem, origem_x + CENTRO_X, origem_y + y_base, cores[1])
	else:
		# 2x2 redondinha
		_pintar_pixel_seguro(imagem, origem_x + CENTRO_X - 1, origem_y + y_base - 1, cores[3])
		_pintar_pixel_seguro(imagem, origem_x + CENTRO_X, origem_y + y_base - 1, cores[2])
		_pintar_pixel_seguro(imagem, origem_x + CENTRO_X - 1, origem_y + y_base, cores[2])
		_pintar_pixel_seguro(imagem, origem_x + CENTRO_X, origem_y + y_base, cores[1])


func _pintar_chao(
	imagem: Image,
	origem_x: int,
	origem_y: int,
	largura: float,
	altura: float,
	inclinacao: float,
	peso_base: float,
	cores: Array,
	achatamento_base := 0.14
) -> void:
	var altura_inteira := maxi(3, roundi(altura))
	var topo := PE_Y - altura_inteira + 1
	var achatamento := float(maxi(0, roundi(altura * achatamento_base)))
	var raio_x := largura * 0.5
	var raio_y := (altura + achatamento) * 0.5
	var centro_x := float(CENTRO_X) + (0.5 if roundi(largura) % 2 == 1 else 0.0)
	var centro_y := float(topo) + raio_y
	var mascara := {}

	for y in range(maxi(0, topo - 1), PE_Y + 1):
		var fracao_altura := clampf((float(PE_Y + 1 - y) - 0.5) / maxf(1.0, altura), 0.0, 1.0)
		var deslocamento := inclinacao * fracao_altura
		# A parte de baixo alarga um pouquinho conforme o peso (efeito "gelatina pesada" no solo)
		var fator_largura := 1.0 + peso_base * (1.0 - fracao_altura) * (1.0 - fracao_altura)
		var raio_x_local := raio_x * fator_largura
		for x in CELULA_SLIME:
			var normal_x := (float(x) + 0.5 - centro_x - deslocamento) / maxf(1.0, raio_x_local)
			var normal_y := (float(y) + 0.5 - centro_y) / maxf(1.0, raio_y)
			if normal_x * normal_x + normal_y * normal_y <= 0.97:
				mascara[Vector2i(x, y)] = true

	var luz_x := -0.45
	var luz_y := -0.60
	var luz_z := 0.66
	for ponto: Vector2i in mascara:
		var x := ponto.x
		var y := ponto.y
		var borda := not (
			mascara.has(Vector2i(x - 1, y))
			and mascara.has(Vector2i(x + 1, y))
			and mascara.has(Vector2i(x, y - 1))
			and (y == PE_Y or mascara.has(Vector2i(x, y + 1)))
		)
		var cor: Color
		if borda:
			cor = cores[0]
		elif y == PE_Y:
			# Base encostada no chão sem contorno preto para fundir com o solo/rastro
			cor = cores[1]
		else:
			var fracao_altura := clampf(
				(float(PE_Y + 1) - (float(y) + 0.5)) / maxf(1.0, altura), 0.0, 1.0
			)
			var normal_x := (
				(float(x) + 0.5 - centro_x - inclinacao * fracao_altura) / maxf(1.0, raio_x)
			)
			var normal_y := (float(y) + 0.5 - centro_y) / maxf(1.0, raio_y)
			var normal_z := sqrt(
				maxf(0.0, 1.0 - clampf(normal_x * normal_x + normal_y * normal_y, 0.0, 1.0))
			)
			var iluminacao := normal_x * luz_x + normal_y * luz_y + normal_z * luz_z
			if iluminacao > 0.70:
				cor = cores[3]
			elif iluminacao > 0.24:
				cor = cores[2]
			else:
				cor = cores[1]
			if normal_y > 0.55 and normal_x < -0.35 and altura >= 8.0:
				cor = cores[2]
		_pintar_pixel_seguro(imagem, origem_x + x, origem_y + y, cor)

	_pintar_brilho(
		imagem,
		origem_x,
		origem_y,
		centro_x - raio_x * 0.42 + inclinacao * 0.75,
		float(topo) + altura * 0.23,
		largura,
		altura,
		cores[4],
		mascara
	)


func _pintar_ar(
	imagem: Image,
	origem_x: int,
	origem_y: int,
	centro_y: float,
	raio_x: float,
	raio_y: float,
	angulo: float,
	afinamento: float,
	cores: Array
) -> void:
	# Corpo 100% livre no ar: esfera perfeita ou gota/cometa rotacionado com contorno completo 360°!
	var centro_x := float(CENTRO_X)
	var cosseno := cos(angulo)
	var seno := sin(angulo)
	var mascara := {}

	for y in CELULA_SLIME:
		for x in CELULA_SLIME:
			var distancia_x := (float(x) + 0.5) - centro_x
			var distancia_y := (float(y) + 0.5) - centro_y
			# Converte para eixo local (u = frente, v = lateral)
			var eixo_frente := distancia_x * cosseno + distancia_y * seno
			var eixo_lateral := -distancia_x * seno + distancia_y * cosseno
			var frente_normalizada := eixo_frente / maxf(1.2, raio_x)
			var fator_cauda := 1.0
			if frente_normalizada < 0.0 and afinamento > 0.0:
				fator_cauda = maxf(0.28, 1.0 - afinamento * clampf(-frente_normalizada, 0.0, 1.0))
			var lateral_normalizada := eixo_lateral / maxf(1.0, raio_y * fator_cauda)
			if (
				frente_normalizada * frente_normalizada + lateral_normalizada * lateral_normalizada
				<= 0.96
			):
				mascara[Vector2i(x, y)] = true

	var luz_x := -0.45
	var luz_y := -0.60
	var luz_z := 0.66
	var raio_referencia := maxf(1.5, maxf(raio_x, raio_y))
	for ponto: Vector2i in mascara:
		var x := ponto.x
		var y := ponto.y
		var borda := not (
			mascara.has(Vector2i(x - 1, y))
			and mascara.has(Vector2i(x + 1, y))
			and mascara.has(Vector2i(x, y - 1))
			and mascara.has(Vector2i(x, y + 1))
		)
		var cor: Color
		if borda:
			cor = cores[0]
		else:
			var normal_x := clampf(((float(x) + 0.5) - centro_x) / raio_referencia, -1.0, 1.0)
			var normal_y := clampf(((float(y) + 0.5) - centro_y) / raio_referencia, -1.0, 1.0)
			var normal_z := sqrt(
				maxf(0.0, 1.0 - clampf(normal_x * normal_x + normal_y * normal_y, 0.0, 1.0))
			)
			var iluminacao := normal_x * luz_x + normal_y * luz_y + normal_z * luz_z
			if iluminacao > 0.68:
				cor = cores[3]
			elif iluminacao > 0.22:
				cor = cores[2]
			else:
				cor = cores[1]
			if normal_y > 0.45 and normal_x < -0.30 and raio_referencia >= 4.0:
				cor = cores[2]
		_pintar_pixel_seguro(imagem, origem_x + x, origem_y + y, cor)

	var brilho_x := centro_x - raio_referencia * 0.32
	var brilho_y := centro_y - raio_referencia * 0.32
	_pintar_brilho(
		imagem,
		origem_x,
		origem_y,
		brilho_x,
		brilho_y,
		raio_x * 2.0,
		raio_y * 2.0,
		cores[4],
		mascara
	)


func _pintar_portal_esfera(imagem: Image, origem_x: int, origem_y: int, raio: float) -> void:
	# Esfera luminosa translúcida atravessando a parede (como no rascunho!)
	var centro_x := float(CENTRO_X)
	var centro_y := 19.0
	var mascara := {}
	for y in CELULA_SLIME:
		for x in CELULA_SLIME:
			var distancia_x := (float(x) + 0.5) - centro_x
			var distancia_y := (float(y) + 0.5) - centro_y
			if distancia_x * distancia_x + distancia_y * distancia_y <= raio * raio:
				mascara[Vector2i(x, y)] = true

	for ponto: Vector2i in mascara:
		var x := ponto.x
		var y := ponto.y
		var borda := not (
			mascara.has(Vector2i(x - 1, y))
			and mascara.has(Vector2i(x + 1, y))
			and mascara.has(Vector2i(x, y - 1))
			and mascara.has(Vector2i(x, y + 1))
		)
		var distancia := (
			Vector2((float(x) + 0.5) - centro_x, (float(y) + 0.5) - centro_y).length()
			/ maxf(1.0, raio)
		)
		var cor: Color
		if borda:
			cor = Paleta.SLIME_LUZ
		elif distancia < 0.55:
			cor = Paleta.PORTAL_NUCLEO
		else:
			cor = Paleta.SLIME_BRILHO
		_pintar_pixel_seguro(imagem, origem_x + x, origem_y + y, cor)


func _pintar_brilho(
	imagem: Image,
	origem_x: int,
	origem_y: int,
	foco_x: float,
	foco_y: float,
	largura: float,
	altura: float,
	cor: Color,
	mascara: Dictionary
) -> void:
	if altura < 5.5:
		return
	var brilho_x := floori(foco_x)
	var brilho_y := roundi(foco_y)
	var pontos: Array[Vector2i] = []
	if largura >= 12.0:
		pontos = [
			Vector2i(brilho_x, brilho_y),
			Vector2i(brilho_x + 1, brilho_y),
			Vector2i(brilho_x + 2, brilho_y - 1),
			Vector2i(brilho_x - 1, brilho_y + 1),
			Vector2i(brilho_x, brilho_y + 1),
			Vector2i(brilho_x - 1, brilho_y + 3),
		]
	elif largura >= 8.0:
		pontos = [
			Vector2i(brilho_x, brilho_y),
			Vector2i(brilho_x + 1, brilho_y),
			Vector2i(brilho_x, brilho_y + 1)
		]
	else:
		pontos = [Vector2i(brilho_x + 1, brilho_y)]
	for ponto_brilho: Vector2i in pontos:
		# Só pinta brilho no interior do corpo (nunca fora ou em cima do contorno escuro!)
		if (
			mascara.has(ponto_brilho)
			and mascara.has(ponto_brilho + Vector2i(-1, 0))
			and mascara.has(ponto_brilho + Vector2i(1, 0))
			and mascara.has(ponto_brilho + Vector2i(0, -1))
			and mascara.has(ponto_brilho + Vector2i(0, 1))
		):
			_pintar_pixel_seguro(imagem, origem_x + ponto_brilho.x, origem_y + ponto_brilho.y, cor)


func _pintar_parede(
	imagem: Image,
	origem_x: int,
	origem_y: int,
	largura_parede: int,
	altura_parede: int,
	cores: Array
) -> void:
	# Encostada na parede à direita (x_dir = CX + 5 = 19, coincidindo com TAM.x/2 = 6)
	var x_parede := CENTRO_X + 5
	var centro_y := float(PE_Y - altura_parede / 2)
	var raio_x := float(largura_parede)
	var raio_y := altura_parede * 0.5
	var mascara := {}
	for y in range(roundi(centro_y - raio_y - 1), roundi(centro_y + raio_y + 2)):
		for x in range(x_parede - largura_parede - 1, x_parede + 1):
			if x < 0 or x >= CELULA_SLIME or y < 0 or y >= CELULA_SLIME:
				continue
			var normal_y := (float(y) - centro_y) / maxf(1.0, raio_y)
			# Gota levemente mais pesada na parte inferior ao deslizar na parede
			var peso_baixo := 1.0 + 0.16 * clampf(normal_y, 0.0, 1.0)
			var normal_x := (float(x_parede - x) - 0.5) / maxf(1.0, raio_x * peso_baixo)
			if normal_x >= 0.0 and normal_x * normal_x + normal_y * normal_y <= 0.98:
				mascara[Vector2i(x, y)] = true

	for ponto: Vector2i in mascara:
		var x := ponto.x
		var y := ponto.y
		var borda := not (
			mascara.has(Vector2i(x - 1, y))
			and (x == x_parede or mascara.has(Vector2i(x + 1, y)))
			and mascara.has(Vector2i(x, y - 1))
			and mascara.has(Vector2i(x, y + 1))
		)
		var cor: Color = cores[2]
		if borda:
			cor = cores[0]
		elif x == x_parede:
			cor = cores[1]  # face colada na parede sem contorno preto
		elif float(y) - centro_y < -raio_y * 0.25:
			cor = cores[3]
		elif float(y) - centro_y > raio_y * 0.35:
			cor = cores[1]
		_pintar_pixel_seguro(imagem, origem_x + x, origem_y + y, cor)

	if altura_parede >= 6:
		_pintar_pixel_seguro(
			imagem,
			origem_x + x_parede - maxi(2, largura_parede - 2),
			origem_y + roundi(centro_y - raio_y * 0.35),
			cores[4]
		)
		_pintar_pixel_seguro(
			imagem,
			origem_x + x_parede - maxi(2, largura_parede - 2),
			origem_y + roundi(centro_y - raio_y * 0.35) + 1,
			cores[4]
		)


func _pintar_pixel_seguro(imagem: Image, x: int, y: int, cor: Color) -> void:
	if x >= 0 and x < imagem.get_width() and y >= 0 and y < imagem.get_height():
		imagem.set_pixel(x, y, cor)


# --- 3. OLHOS (6 poses em células 16x10) -------------------------------------


func _gerar_olhos() -> void:
	var largura_celula := 16
	var altura_celula := 10
	var imagem := Image.create(
		largura_celula * OLHOS_GRADE.size(), altura_celula, false, Image.FORMAT_RGBA8
	)
	for indice in OLHOS_GRADE.size():
		var linhas: Array = OLHOS_GRADE[indice]
		var altura := linhas.size()
		var largura: int = (linhas[0] as String).length()
		var x_inicio := indice * largura_celula + 8 - largura / 2
		var y_inicio := 5 - altura / 2
		for y in altura:
			var linha: String = linhas[y]
			for x in largura:
				var caractere := linha[x]
				if caractere == "K":
					imagem.set_pixel(x_inicio + x, y_inicio + y, Paleta.OLHO_CONTORNO)
				elif caractere == "W":
					imagem.set_pixel(x_inicio + x, y_inicio + y, Paleta.OLHO_BRANCO)
	imagem.save_png("res://arte/olhos.png")
