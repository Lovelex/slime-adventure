class_name Efeitos
extends Node2D
## Efeitos visuais chapados em pixel art:
##   - Gotas de gosma com contorno de 2-3 px;
##   - Rastro leve de luz do Portal de Gosma (esfera luminosa + risquinhos sutis de velocidade);
##   - Preview discreto nas bocas do portal quando a slime mira numa passagem pronta;
##   - Silhuetas de dash (célula 28x28).

const DURACAO_ANEL := 0.2

# gota: {posicao: Vector2, velocidade: Vector2, vida: float, vida_maxima:
# float, tamanho: int, cor: Color, contorno: Color, gravidade: float}
var _gotas: Array[Dictionary] = []
# fantasma: {posicao: Vector2, regiao: Rect2, espelhar:
# bool, vida: float, vida_maxima: float, cor: Color}
var _fantasmas: Array[Dictionary] = []
# portal: {entrada: Vector2, saida: Vector2, direcao: Vector2,
# idade: float, duracao_travessia: float, duracao: float}
var _portais: Array[Dictionary] = []
var _preview_portal: Dictionary = {}
# anel de estouro (morte): {posicao: Vector2, idade: float}
var _aneis: Array[Dictionary] = []
var _pixel_retorno := Vector2.INF
var _rastro_retorno: Array[Vector2] = []
var _tempo := 0.0
var _textura_slime: Texture2D


func _init() -> void:
	z_index = 2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Silhueta branca do sprite: os fantasmas saem chapados
	# na cor pedida (sem virar cinza sobre o fundo)
	var textura: Texture2D = load("res://arte/slime.png")
	if textura:
		var imagem := textura.get_image()
		imagem.decompress()
		imagem.convert(Image.FORMAT_RGBA8)
		for y in imagem.get_height():
			for x in imagem.get_width():
				if imagem.get_pixel(x, y).a > 0.0:
					imagem.set_pixel(x, y, Color.WHITE)
		_textura_slime = ImageTexture.create_from_image(imagem)


func limpar() -> void:
	_gotas.clear()
	_fantasmas.clear()
	_portais.clear()
	_aneis.clear()
	_preview_portal = {}
	definir_pixel_retorno(Vector2.INF)
	queue_redraw()


func definir_preview_portal(info: Dictionary) -> void:
	_preview_portal = info


func definir_pixel_retorno(posicao: Vector2) -> void:
	# Último pixel voando de volta ao início entre runs (INF apaga)
	_pixel_retorno = posicao
	if posicao == Vector2.INF:
		_rastro_retorno.clear()
	else:
		_rastro_retorno.push_front(posicao)
		if _rastro_retorno.size() > 8:
			_rastro_retorno.pop_back()
	queue_redraw()


func _process(delta: float) -> void:
	_tempo += delta
	var mudou := not _preview_portal.is_empty() or not _portais.is_empty()

	for indice in range(_gotas.size() - 1, -1, -1):
		var gota: Dictionary = _gotas[indice]
		var vida: float = float(gota["vida"]) - delta
		if vida <= 0.0:
			_gotas.remove_at(indice)
			mudou = true
			continue
		var vel: Vector2 = gota["velocidade"]
		vel.y += float(gota["gravidade"]) * delta
		gota["velocidade"] = vel
		gota["posicao"] = (gota["posicao"] as Vector2) + vel * delta
		gota["vida"] = vida
		mudou = true

	for indice in range(_fantasmas.size() - 1, -1, -1):
		var fantasma: Dictionary = _fantasmas[indice]
		var vida: float = float(fantasma["vida"]) - delta
		if vida <= 0.0:
			_fantasmas.remove_at(indice)
			mudou = true
			continue
		fantasma["vida"] = vida
		mudou = true

	for indice in range(_portais.size() - 1, -1, -1):
		var portal: Dictionary = _portais[indice]
		portal["idade"] = float(portal["idade"]) + delta
		if float(portal["idade"]) >= float(portal["duracao"]):
			_portais.remove_at(indice)
		mudou = true

	for indice in range(_aneis.size() - 1, -1, -1):
		var anel: Dictionary = _aneis[indice]
		anel["idade"] = float(anel["idade"]) + delta
		if float(anel["idade"]) >= DURACAO_ANEL:
			_aneis.remove_at(indice)
		mudou = true

	if mudou:
		queue_redraw()


func espirrar_gosma(
	posicao: Vector2, direcao: Vector2, quantidade := 4, velocidade := 65.0
) -> void:
	for indice in quantidade:
		var angulo := direcao.angle() + randf_range(-0.85, 0.85)
		var velocidade_inicial := randf_range(velocidade * 0.55, velocidade * 1.15)
		(
			_gotas
			. append(
				{
					"posicao": posicao + Vector2(randf_range(-3.0, 3.0), randf_range(-2.0, 2.0)),
					"velocidade": Vector2.from_angle(angulo) * velocidade_inicial,
					"vida": randf_range(0.20, 0.36),
					"vida_maxima": 0.36,
					"tamanho": 2 if indice % 2 == 0 else 1,
					"cor":
					(
						SlimeReal.cor(Paleta.SLIME_LUZ)
						if indice % 3 == 0
						else SlimeReal.cor(Paleta.SLIME_COR)
					),
					"contorno": SlimeReal.cor(Paleta.SLIME_CONTORNO),
					"gravidade": 360.0,
				}
			)
		)


## Anel curto de pixels que se abre e some (morte da slime)
func anel_estouro(posicao: Vector2) -> void:
	_aneis.append({"posicao": posicao, "idade": 0.0})
	queue_redraw()


func explodir_fim(posicao: Vector2) -> void:
	for indice in 12:
		var angulo := (TAU * float(indice)) / 12.0 + randf_range(-0.18, 0.18)
		var velocidade_inicial := randf_range(42.0, 105.0)
		(
			_gotas
			. append(
				{
					"posicao": posicao + Vector2(0, -3),
					"velocidade": Vector2.from_angle(angulo) * velocidade_inicial + Vector2(0, -35),
					"vida": randf_range(0.32, 0.55),
					"vida_maxima": 0.55,
					"tamanho": 3 if indice % 3 == 0 else 2,
					"cor":
					(
						SlimeReal.cor(Paleta.SLIME_BRILHO)
						if indice % 4 == 0
						else SlimeReal.cor(Paleta.SLIME_COR)
					),
					"contorno": SlimeReal.cor(Paleta.SLIME_CONTORNO),
					"gravidade": 340.0,
				}
			)
		)


func estouro_portal(posicao: Vector2, direcao: Vector2, quantidade := 10) -> void:
	var angulo_base := direcao.angle()
	for indice in quantidade:
		var angulo := angulo_base + randf_range(-1.15, 1.15)
		var velocidade_inicial := randf_range(55.0, 145.0)
		var cor_estouro: Color = Paleta.PORTAL_FAGULHAS[indice % Paleta.PORTAL_FAGULHAS.size()]
		(
			_gotas
			. append(
				{
					"posicao": posicao + Vector2(randf_range(-4.0, 4.0), randf_range(-4.0, 4.0)),
					"velocidade": Vector2.from_angle(angulo) * velocidade_inicial,
					"vida": randf_range(0.20, 0.36),
					"vida_maxima": 0.36,
					"tamanho": 2 if indice % 2 == 0 else 1,
					"cor": cor_estouro,
					"contorno": Paleta.PORTAL_FUNDO,
					"gravidade": 90.0,
				}
			)
		)


## Fagulhas douradas em 360° ao pegar a chave ou estourar a fechadura de um bloco
func estouro_chave(posicao: Vector2, quantidade := 14) -> void:
	var cores_ouro: Array[Color] = [Paleta.PORTAL_NUCLEO, Paleta.OURO_LUZ, Paleta.OURO_ESCURO]
	for indice in quantidade:
		var angulo := (TAU * float(indice) / float(maxi(quantidade, 1))) + randf_range(-0.24, 0.24)
		var velocidade_inicial := randf_range(42.0, 125.0)
		(
			_gotas
			. append(
				{
					"posicao": posicao + Vector2(randf_range(-3.0, 3.0), randf_range(-3.0, 3.0)),
					"velocidade":
					Vector2.from_angle(angulo) * velocidade_inicial + Vector2(0.0, -14.0),
					"vida": randf_range(0.18, 0.34),
					"vida_maxima": 0.34,
					"tamanho": 2 if indice % 2 == 0 else 1,
					"cor": cores_ouro[indice % cores_ouro.size()],
					"contorno": Paleta.MEDALHA_CONTORNO,
					"gravidade": 65.0,
				}
			)
		)


func adicionar_portal(
	entrada: Vector2, saida: Vector2, direcao: Vector2, duracao_travessia: float
) -> void:
	(
		_portais
		. append(
			{
				"entrada": entrada,
				"saida": saida,
				"direcao": direcao.normalized(),
				"idade": 0.0,
				"duracao_travessia": maxf(0.06, duracao_travessia),
				"duracao": duracao_travessia + 0.30,
			}
		)
	)


func adicionar_fantasma(posicao: Vector2, regiao: Rect2, espelhar: bool, cor: Color) -> void:
	(
		_fantasmas
		. append(
			{
				"posicao": posicao,
				"regiao": regiao,
				"espelhar": espelhar,
				"vida": 0.16,
				"vida_maxima": 0.16,
				"cor": cor,
			}
		)
	)


func _draw() -> void:
	# 1. Preview leve do portal quando a mira aponta para uma passagem pronta
	if not _preview_portal.is_empty():
		_desenhar_preview_portal(_preview_portal)

	# 2. Risquinhos sutis de luz/energia acompanhando a bolinha no Portal de Gosma
	for portal: Dictionary in _portais:
		_desenhar_risquinhos_portal(portal)

	# 3. Silhuetas do dash por trás da slime (célula 28x28)
	if _textura_slime:
		for fantasma: Dictionary in _fantasmas:
			var razao := clampf(float(fantasma["vida"]) / float(fantasma["vida_maxima"]), 0.0, 1.0)
			var cor_original: Color = fantasma["cor"]
			# cor com alfa < 1 define a opacidade do fantasma
			var base := cor_original.a if cor_original.a < 0.99 else 0.50
			var alfa := base if razao > 0.45 else base * (0.45 if cor_original.a >= 0.99 else 0.7)
			var posicao: Vector2 = (fantasma["posicao"] as Vector2).round()
			var regiao: Rect2 = fantasma["regiao"]
			var espelhado: bool = fantasma["espelhar"]
			var cor_fantasma: Color = fantasma["cor"]
			var destino := Rect2(posicao - Vector2(14, 19), Vector2(28, 28))
			if espelhado:
				destino.size.x = -28.0
			draw_texture_rect_region(
				_textura_slime,
				destino,
				regiao,
				Color(cor_fantasma.r, cor_fantasma.g, cor_fantasma.b, alfa)
			)

	# 4. Último pixel voltando ao início (rastro curto + pixel com contorno)
	if _pixel_retorno != Vector2.INF:
		for indice in range(_rastro_retorno.size() - 1, 0, -1):
			var ponto_rastro := _rastro_retorno[indice].round()
			draw_rect(
				Rect2(ponto_rastro, Vector2.ONE),
				Color(SlimeReal.cor(Paleta.SLIME_LUZ), 0.8 * (1.0 - float(indice) / 8.0))
			)
		var centro_pixel := _pixel_retorno.round()
		draw_rect(
			Rect2(centro_pixel.x - 1, centro_pixel.y - 1, 3, 3),
			SlimeReal.cor(Paleta.SLIME_CONTORNO)
		)
		var cor_pisca := (
			SlimeReal.cor(Paleta.SLIME_BRILHO)
			if int(_tempo * 16.0) % 2 == 0
			else Paleta.PORTAL_NUCLEO
		)
		draw_rect(Rect2(centro_pixel.x, centro_pixel.y, 1, 1), cor_pisca)

	# 5. Anel de estouro: 16 pixels num círculo que abre rápido e apaga
	for anel: Dictionary in _aneis:
		var progresso := clampf(float(anel["idade"]) / DURACAO_ANEL, 0.0, 1.0)
		var raio := lerpf(5.0, 17.0, 1.0 - (1.0 - progresso) * (1.0 - progresso))
		var cor_anel := Color(
			(
				SlimeReal.cor(Paleta.SLIME_BRILHO)
				if progresso < 0.5
				else SlimeReal.cor(Paleta.SLIME_LUZ)
			),
			1.0 - progresso * progresso
		)
		for indice in 16:
			var ponto := (
				(
					(anel["posicao"] as Vector2)
					+ Vector2.from_angle(TAU * float(indice) / 16.0) * raio
				)
				. round()
			)
			draw_rect(Rect2(ponto, Vector2.ONE * (2.0 if progresso < 0.35 else 1.0)), cor_anel)

	# 6. Gotas e fagulhas de pixel art com contorno externo
	for gota: Dictionary in _gotas:
		var razao := clampf(float(gota["vida"]) / float(gota["vida_maxima"]), 0.0, 1.0)
		var tamanho := int(gota["tamanho"])
		if razao < 0.32 and tamanho > 1:
			tamanho -= 1
		var posicao := (gota["posicao"] as Vector2).round()
		var contorno: Color = gota["contorno"]
		var cor: Color = gota["cor"]
		if tamanho >= 2:
			draw_rect(Rect2(posicao.x - 1, posicao.y - 1, tamanho + 2, tamanho), contorno)
			draw_rect(Rect2(posicao.x, posicao.y - 2, tamanho, tamanho + 2), contorno)
			draw_rect(Rect2(posicao.x, posicao.y - 1, tamanho, tamanho), cor)
			if tamanho >= 3:
				draw_rect(Rect2(posicao.x, posicao.y - 1, 1, 1), SlimeReal.cor(Paleta.SLIME_BRILHO))
		else:
			draw_rect(Rect2(posicao.x, posicao.y, 2, 2), contorno)
			draw_rect(Rect2(posicao.x, posicao.y, 1, 1), cor)


func _desenhar_preview_portal(info: Dictionary) -> void:
	# Tracejado da mira: da boca de entrada, atravessando o terreno, até a saída (8 direções)
	if not info.has("entrada") or not info.has("saida") or not info.has("direcao"):
		return
	var entrada: Vector2 = info["entrada"]
	var saida: Vector2 = info["saida"]
	var direcao: Vector2 = (info["direcao"] as Vector2).normalized()
	var perpendicular := Vector2(-direcao.y, direcao.x)
	var pulso := 0.55 + 0.30 * sin(_tempo * 10.0)
	var cor := Color(Paleta.PORTAL_NUCLEO, pulso)

	# Traços de 3 px com vão de 2 px, correndo da entrada para a saída
	var dist := entrada.distance_to(saida)
	var deslocamento := fposmod(_tempo * 18.0, 5.0)
	var posicao_traco := deslocamento - 5.0
	while posicao_traco < dist:
		var inicio := maxf(posicao_traco, 0.0)
		var fim := minf(posicao_traco + 3.0, dist)
		if fim > inicio:
			_linha_pixel(entrada + direcao * inicio, entrada + direcao * fim, cor)
		posicao_traco += 5.0

	# Bocas: risquinhos para fora na entrada e marca em cruz na saída
	for deslocamento_lateral: float in [-3.0, 0.0, 3.0]:
		var comprimento := 5.0 if deslocamento_lateral == 0.0 else 3.0
		_linha_pixel(
			entrada - direcao * 1.0 + perpendicular * deslocamento_lateral,
			entrada - direcao * (1.0 + comprimento) + perpendicular * deslocamento_lateral,
			cor
		)
	var centro_saida := (saida + direcao * 3.0).round()
	var cor_saida := Color(Paleta.OURO_LUZ, pulso)
	_linha_pixel(centro_saida - perpendicular * 4.0, centro_saida + perpendicular * 4.0, cor_saida)
	_linha_pixel(centro_saida - direcao * 2.0, centro_saida + direcao * 2.0, cor_saida)


func _desenhar_risquinhos_portal(portal: Dictionary) -> void:
	# Visual fiel ao rascunho: NENHUM retângulo/barra grossa — apenas risquinhos finos de 1 px
	# irradiando dos lados da bolinha luminosa e das bordas da parede!
	var entrada: Vector2 = portal["entrada"]
	var saida: Vector2 = portal["saida"]
	var direcao: Vector2 = portal["direcao"]
	var perpendicular := Vector2(-direcao.y, direcao.x)
	var idade: float = float(portal["idade"])
	var duracao_travessia: float = float(portal["duracao_travessia"])
	var duracao: float = float(portal["duracao"])
	var esmaecer := clampf(
		1.0 - maxf(0.0, idade - duracao_travessia) / maxf(0.05, duracao - duracao_travessia),
		0.0,
		1.0
	)
	var fracao_orbe := clampf(idade / duracao_travessia, 0.0, 1.0)
	var centro_orbe := entrada.lerp(saida, fracao_orbe)

	var cor_forte := Color(Paleta.PORTAL_NUCLEO, 0.85 * esmaecer)
	var cor_suave := Color(SlimeReal.cor(Paleta.SLIME_LUZ), 0.65 * esmaecer)
	var cor_rosa := Color(SlimeReal.cor(Paleta.SLIME_BRILHO), 0.72 * esmaecer)

	# 1. Risquinhos leves de velocidade saindo dos dois lados da bolinha dentro da parede
	var oscilacao := sin(idade * 40.0) * 1.5
	for indice in 3:
		var deslocamento_lateral := float(indice - 1) * 3.0
		var comprimento_tras := (10.0 if indice == 1 else 6.0) + oscilacao
		var comprimento_frente := (6.0 if indice == 1 else 4.0) - oscilacao * 0.5
		var cor_risco := cor_forte if indice == 1 else cor_suave
		_linha_pixel(
			centro_orbe - direcao * 5.0 + perpendicular * deslocamento_lateral,
			centro_orbe - direcao * (5.0 + comprimento_tras) + perpendicular * deslocamento_lateral,
			cor_risco
		)
		_linha_pixel(
			centro_orbe + direcao * 5.0 + perpendicular * deslocamento_lateral,
			(
				centro_orbe
				+ direcao * (5.0 + comprimento_frente)
				+ perpendicular * deslocamento_lateral
			),
			cor_suave
		)

	# 2. Risquinhos leves escapando para fora da parede na entrada e na saída
	for indice in 3:
		var deslocamento_lateral := float(indice - 1) * 3.0
		var comprimento := 7.0 if indice == 1 else 4.0
		_linha_pixel(
			entrada - direcao * 1.0 + perpendicular * deslocamento_lateral,
			entrada - direcao * (1.0 + comprimento) + perpendicular * deslocamento_lateral,
			cor_rosa
		)
		_linha_pixel(
			saida + direcao * 1.0 + perpendicular * deslocamento_lateral,
			saida + direcao * (1.0 + comprimento) + perpendicular * deslocamento_lateral,
			cor_rosa
		)


func _linha_pixel(de: Vector2, ate: Vector2, cor: Color) -> void:
	var passos := maxi(1, int(ceilf(de.distance_to(ate))))
	for indice in range(passos + 1):
		var ponto := de.lerp(ate, float(indice) / float(passos)).round()
		draw_rect(Rect2(ponto.x, ponto.y, 1, 1), cor)
