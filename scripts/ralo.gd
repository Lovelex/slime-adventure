extends Area2D
## Ralo de fuga (bueiro no chão): o visual do fim de fase. Vive como filho só visual do nó Bandeira
## (bandeira.gd, visual_ralo = true por padrão), que continua detectando a chegada. Mesma
## interface dela: Area2D na camada da slime, origem (0, 0) no chão (topo do tile), e a cor
## da medalha que ainda dá para pegar (ouro -> passagem normal) na lâmpada e na luz que sobe da
## grade. Carregando o Pixel Prismático, a luz vira um arco-íris girando. Passou do tempo da
## passagem normal (não passa mais de fase), o ralo se fecha: a luz pisca e apaga, a sucção para
## e a lâmpada fica num vermelho fraco de entrada bloqueada. Para chamar atenção sem texto: poste
## alto com lâmpada piscando (a altura que a bandeira tinha), luz aditiva saindo da grade e
## poeira/gotas sendo sugadas o tempo todo.

const FERRO_CONTORNO := Color("120c1c")
const FERRO_ESCURO := Color("2e2840")
const FERRO := Color("4b4366")
const FERRO_LUZ := Color("8a80ad")
const FERRO_BRILHO := Color("c9c2e6")
const INTERIOR := Color("07040c")
## Luz por medalha (PIXEL_PERFEITO, OURO, PRATA, FECHADO): cores fortes, porque o ouro da paleta
## translúcido sobre o fundo roxo vira oliva ("fumaça"). O Pixel Perfeito é um arco-íris
## girando e o FECHADO é o ralo desligado (LUZ_BLOQUEADO)
const LUZ_MEDALHA := [Color("ffd23f"), Color("ffd23f"), Color("bfe4ff"), Color("ff3b3b")]
const LUZ_BLOQUEADO := Color("ff3b3b")  ## vermelho de alarme, fraco: entrada bloqueada
const BULBO_APAGADO := Color("3a3448")
const VELOCIDADE_RELIGAR := 1.6  ## por segundo: run nova, o ralo reacende em ~0,6 s
## Fechando: [até quando (s), força da luz] (pisca duas vezes, apaga no relé). Batem com o som
## "passagem_fechando" (tools/gerar_sons.gd)
const PISCADAS_FECHANDO := [[0.07, 0.15], [0.17, 1.0], [0.26, 0.1], [0.34, 0.9], [0.40, 0.05]]
const APAGANDO_FECHANDO := 0.3  ## depois do relé, o filamento esfria neste tempo
## Trocando para a passagem normal (passou do ouro): [até quando (s), força da luz]. A luz falha
## uma vez e volta já na cor nova; bate com o som "passagem_trocando"
const PISCADA_TROCANDO := [[0.05, 1.0], [0.10, 0.25]]
## Voltas do arco-íris por segundo (carregando o Pixel Prismático)
const VELOCIDADE_CORES_PIXEL := 0.6

const LARGURA_GRADE := 26
const CENTRO_SUCCAO := Vector2(0, 1)
const TOPO_POSTE := -46
const X_POSTE := -18  ## poste à esquerda: a chegada costuma ficar encostada na parede da direita
const TOTAL_PARTICULAS := 16
const RAIO_SUCCAO := 38.0
const DURACAO_PARTICULA := 1.1

var _tempo := 0.0
var _particulas: Array[Dictionary] = []  # {angulo, idade, duracao, gota}
var _sorteio := RandomNumberGenerator.new()
var _luz: Node2D  # filho com blend aditivo: a luz soma no fundo escuro em vez de virar cinza
# 0 = aceso, 1 = desligado (passagem fechada); anda devagar para piscar e apagar
var _desligado := 0.0
var _cintilacao := 1.0  # multiplicador da luz neste quadro (falhando enquanto fecha)
var _tempo_fechando := -1.0  # desde que a passagem fechou; negativo = aberta
# medalha que a luz mostra: segura a cor antiga até a piscada da troca para a passagem normal
var _medalha_mostrada := -1
var _tempo_trocando := -1.0  # desde que passou do ouro; negativo = sem troca em andamento


func _init() -> void:
	collision_layer = 0
	collision_mask = 4
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 2  # a grade é desenhada por cima do topo do tile do chão
	var forma := CollisionShape2D.new()
	var retangulo := RectangleShape2D.new()
	retangulo.size = Vector2(LARGURA_GRADE - 4, 20)
	forma.shape = retangulo
	forma.position = Vector2(0, -10)
	add_child(forma)
	_luz = Node2D.new()
	var material_luz := CanvasItemMaterial.new()
	material_luz.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_luz.material = material_luz
	_luz.draw.connect(_desenhar_luz)
	add_child(_luz)
	_sorteio.seed = 7
	for indice in TOTAL_PARTICULAS:
		_particulas.append(_nova_particula(_sorteio.randf() * DURACAO_PARTICULA))


func _nova_particula(idade := 0.0) -> Dictionary:
	# Vêm de cima e dos lados (meia-lua acima da grade), nunca de dentro do chão
	return {
		"angulo": _sorteio.randf_range(PI * 1.08, PI * 1.92),
		"idade": idade,
		"duracao": DURACAO_PARTICULA * _sorteio.randf_range(0.7, 1.2),
		"gota": _sorteio.randf() < 0.35,
	}


func _process(delta: float) -> void:
	_tempo += delta
	_atualizar_fechamento(delta)
	_atualizar_troca(delta)
	for indice in _particulas.size():
		var particula := _particulas[indice]
		particula["idade"] += delta
		if particula["idade"] >= particula["duracao"]:
			_particulas[indice] = _nova_particula()
	queue_redraw()
	_luz.queue_redraw()


## Passou da prata: a lâmpada pisca duas vezes e apaga no relé (com o som posicional junto). Run
## nova (voltou a ouro): reacende devagar.
func _atualizar_fechamento(delta: float) -> void:
	_cintilacao = 1.0
	if _medalha() != Fase.Medalha.FECHADO:
		_tempo_fechando = -1.0
		_desligado = move_toward(_desligado, 0.0, delta * VELOCIDADE_RELIGAR)
		return
	if _tempo_fechando < 0.0:
		_tempo_fechando = 0.0
		SomJogo.tocar_em(self, "passagem_fechando", self)
	else:
		_tempo_fechando += delta
	var estado := piscando(_tempo_fechando, true)
	_desligado = estado.x
	_cintilacao = estado.y


## Passou do ouro (ou o Pixel Prismático foi embora): a luz pisca leve uma vez, com som, e volta na
## cor da passagem normal. Run nova (volta a ouro) troca sem piscar.
func _atualizar_troca(delta: float) -> void:
	var medalha := _medalha()
	var piorou_para_normal := (
		medalha == Fase.Medalha.PRATA
		and _medalha_mostrada >= 0
		and _medalha_mostrada < Fase.Medalha.PRATA
	)
	if piorou_para_normal and _tempo_trocando < 0.0:
		_tempo_trocando = 0.0
		SomJogo.tocar_em(self, "passagem_trocando", self)
	if _tempo_trocando < 0.0:
		_medalha_mostrada = medalha
		return
	_tempo_trocando += delta
	for piscada: Array in PISCADA_TROCANDO:
		if _tempo_trocando < piscada[0]:
			_cintilacao *= piscada[1]
			return
		_medalha_mostrada = medalha  # na falha a cor já virou
	_tempo_trocando = -1.0


## Piscadas da lâmpada desde `tempo` (s): Vector2(desligado, cintilação). Pisca duas vezes e, com
## `apagar`, desliga no relé (passagem fechada); sem, fica acesa (placa de resultado acendendo)
static func piscando(tempo: float, apagar: bool) -> Vector2:
	for piscada: Array in PISCADAS_FECHANDO:
		if tempo < piscada[0]:
			return Vector2(0.0, piscada[1])
	if not apagar:
		return Vector2(0.0, 1.0)
	var depois_do_rele: float = tempo - PISCADAS_FECHANDO.back()[0]
	return Vector2(minf(1.0, 0.6 + 0.4 * depois_do_rele / APAGANDO_FECHANDO), 1.0)


## Cor da luz de uma medalha: arco-íris girando no Pixel Perfeito e, na passagem fechada, indo
## para o vermelho fraco conforme desliga
static func cor_luz(medalha: int, tempo: float, desligado: float) -> Color:
	if medalha == Fase.Medalha.PIXEL_PERFEITO:
		return Color.from_hsv(fmod(tempo * VELOCIDADE_CORES_PIXEL, 1.0), 0.65, 1.0)
	if medalha == Fase.Medalha.FECHADO:
		return LUZ_MEDALHA[Fase.Medalha.PRATA].lerp(LUZ_BLOQUEADO, desligado)
	return LUZ_MEDALHA[medalha]


## Lâmpada 9x12 (gaiola + bulbo na cor da luz) com o topo central em `origem`, cada pixel virando
## `escala` px; `aceso` 0 = vidro escuro com fio vermelho. `haste` = pixels do poste embaixo
static func desenhar_lampada(
	item: CanvasItem,
	origem: Vector2,
	escala: int,
	luz: Color,
	aceso: float,
	tempo: float,
	haste := 0
) -> void:
	var pulso := 0.5 + 0.5 * sin(tempo * 5.0)
	var bloco := func(x: int, y: int, largura: int, altura: int, cor: Color) -> void:
		item.draw_rect(
			Rect2(origem + Vector2(x, y) * escala, Vector2(largura, altura) * escala), cor
		)
	if haste > 0:
		bloco.call(-1, 12, 3, haste, FERRO_CONTORNO)
		bloco.call(0, 12, 1, haste, FERRO_LUZ)
	bloco.call(-3, 0, 7, 2, FERRO_CONTORNO)
	bloco.call(-4, 1, 9, 11, FERRO_CONTORNO)
	# Bulbo: aceso na cor da luz; desligando, apaga para o vidro escuro com um fio vermelho
	var vidro_apagado := BULBO_APAGADO.lerp(LUZ_BLOQUEADO, 0.4 + 0.15 * sin(tempo * 2.0))
	var vidro := vidro_apagado.lerp(luz.darkened(0.45 - 0.35 * pulso), aceso)
	var brilho := vidro_apagado.lerp(luz.lerp(Color.WHITE, 0.2 + 0.5 * pulso), aceso)
	bloco.call(-3, 2, 7, 9, vidro)
	bloco.call(-2, 3, 4, 4, brilho)
	bloco.call(-3, 6, 7, 1, FERRO)
	bloco.call(0, 2, 1, 9, FERRO)
	bloco.call(-1, 0, 3, 1, FERRO_LUZ)


## Halo da lâmpada (desenhar num item com blend aditivo), com a força no centro e o raio dados,
## em blocos de `escala` px
static func desenhar_halo(
	item: CanvasItem, centro: Vector2, luz: Color, forca: float, raio_halo: int, escala := 1
) -> void:
	for y in range(-raio_halo, raio_halo + 1):
		for x in range(-raio_halo, raio_halo + 1):
			var distancia := Vector2(x, y).length()
			if distancia <= raio_halo:
				var forca_halo := forca * pow(1.0 - distancia / raio_halo, 1.3)
				item.draw_rect(
					Rect2(centro + Vector2(x, y) * escala, Vector2.ONE * escala),
					Color(luz * forca_halo, 1.0)
				)


func _medalha() -> int:
	var no := get_parent()
	while no != null and not no is Fase:  # pode estar direto na fase ou dentro da Bandeira
		no = no.get_parent()
	if no is Fase:
		return (no as Fase).medalha_atual()
	return Fase.Medalha.OURO


## Cor da luz agora: a da medalha, arco-íris quando a slime está com o Pixel Prismático, e indo
## para o vermelho fraco conforme o ralo desliga
func _luz_da_medalha() -> Color:
	var medalha := _medalha() if _medalha_mostrada < 0 else _medalha_mostrada
	return cor_luz(medalha, _tempo, _desligado)


## Força da luz (coluna, frestas e poeira): some com o ralo desligado e falha enquanto desliga
func _forca_luz() -> float:
	return (1.0 - _desligado) * _cintilacao


func _pulso() -> float:
	return 0.5 + 0.5 * sin(_tempo * 5.0)


func _draw() -> void:
	var luz := _luz_da_medalha()
	_desenhar_particulas(luz)
	_desenhar_poste(luz)
	_desenhar_grade()


## Luz aditiva: coluna saindo da grade (faixas subindo), brilho nas frestas e halo da lâmpada
func _desenhar_luz() -> void:
	var luz := _luz_da_medalha()
	var pulso := _pulso()
	var meia_grade := LARGURA_GRADE / 2
	var forca_luz := _forca_luz()
	# Desligado: só um brilho vermelho fraco e lento na lâmpada (entrada bloqueada)
	if forca_luz <= 0.0:
		_desenhar_halo(LUZ_BLOQUEADO, 0.10 + 0.08 * (0.5 + 0.5 * sin(_tempo * 2.0)), 7)
		return
	luz = luz * forca_luz
	for linha in 26:
		var y := -1 - linha
		var meia_largura := meia_grade - 1 - linha / 5
		var forca := (0.40 + 0.15 * pulso) * pow(1.0 - float(linha) / 26.0, 1.6)
		if (linha + int(_tempo * 16.0)) % 5 == 0:
			forca += 0.22 * (1.0 - float(linha) / 26.0)  # faixa clara subindo (corrente de ar)
		_luz.draw_rect(Rect2(-meia_largura, y, meia_largura * 2, 1), Color(luz * forca, 1.0))
	# Frestas da grade acesas por dentro
	for x in range(-meia_grade + 2, meia_grade - 1, 3):
		_luz.draw_rect(Rect2(x, 1, 2, 3), Color(luz * (0.5 + 0.3 * pulso), 1.0))
	_desenhar_halo(luz, 0.18 + 0.22 * pulso, 11 + int(pulso * 2.0))


## Halo da lâmpada (aditivo), com a força no centro e o raio dados
func _desenhar_halo(luz: Color, forca: float, raio_halo: int) -> void:
	desenhar_halo(_luz, Vector2(X_POSTE, TOPO_POSTE + 6), luz, forca, raio_halo)


## Poeira e gotas espiralando para dentro da grade, acelerando no fim
func _desenhar_particulas(luz: Color) -> void:
	var forca_luz := _forca_luz()
	if forca_luz <= 0.0:
		return  # desligado: nada é sugado
	for particula: Dictionary in _particulas:
		var progresso: float = particula["idade"] / particula["duracao"]
		var aproximacao := progresso * progresso  # começa devagar, cai rápido no ralo
		var angulo: float = particula["angulo"] + aproximacao * 1.4  # gira um pouco (redemoinho)
		var raio := RAIO_SUCCAO * (1.0 - aproximacao)
		var ponto := (CENTRO_SUCCAO + Vector2(cos(angulo), sin(angulo) * 0.8) * raio).round()
		var opacidade := minf(1.0, progresso * 4.0) * forca_luz
		if particula["gota"]:
			draw_rect(
				Rect2(ponto, Vector2(1, 2)), Color(Paleta.LABORATORIO_POCAO_VERDE_LUZ, opacidade)
			)
		else:
			draw_rect(Rect2(ponto, Vector2.ONE), Color(luz.lerp(Color.WHITE, 0.5), opacidade))


## Poste de ferro alto ao lado da grade, com lâmpada
## de laboratório (gaiola + bulbo na cor da medalha)
func _desenhar_poste(luz: Color) -> void:
	# Base chumbada no chão
	draw_rect(Rect2(X_POSTE - 3, -3, 7, 3), FERRO_CONTORNO)
	draw_rect(Rect2(X_POSTE - 2, -2, 5, 1), FERRO_LUZ)
	# Haste
	draw_rect(Rect2(X_POSTE - 1, TOPO_POSTE + 12, 3, -TOPO_POSTE - 15), FERRO_CONTORNO)
	draw_rect(Rect2(X_POSTE, TOPO_POSTE + 12, 1, -TOPO_POSTE - 15), FERRO_LUZ)
	var aceso := (1.0 - _desligado) * _cintilacao
	desenhar_lampada(self, Vector2(X_POSTE, TOPO_POSTE), 1, luz, aceso, _tempo)


## Bueiro: moldura de ferro rente ao chão e a grade escura entrando no tile
func _desenhar_grade() -> void:
	var meia := LARGURA_GRADE / 2
	# Buraco (desenhado por cima do topo do tile do chão)
	draw_rect(Rect2(-meia, 0, LARGURA_GRADE, 6), FERRO_CONTORNO)
	draw_rect(Rect2(-meia + 1, 0, LARGURA_GRADE - 2, 5), INTERIOR)
	# Barras da grade
	for x in range(-meia + 1, meia, 3):
		draw_rect(Rect2(x, 0, 1, 5), FERRO)
		draw_rect(Rect2(x, 0, 1, 1), FERRO_LUZ)
	# Moldura levantada 2 px, mais larga que o buraco
	draw_rect(Rect2(-meia - 3, -3, LARGURA_GRADE + 6, 4), FERRO_CONTORNO)
	draw_rect(Rect2(-meia - 2, -2, LARGURA_GRADE + 4, 2), FERRO)
	draw_rect(Rect2(-meia - 2, -2, LARGURA_GRADE + 4, 1), FERRO_LUZ)
	draw_rect(Rect2(-meia + 1, -1, LARGURA_GRADE - 2, 2), INTERIOR)  # vão da moldura
	for x in range(-meia + 1, meia, 3):
		draw_rect(Rect2(x, -1, 1, 2), FERRO)
	for x in [-meia - 1, meia]:
		draw_rect(Rect2(x, -2, 1, 1), FERRO_BRILHO)  # parafusos
