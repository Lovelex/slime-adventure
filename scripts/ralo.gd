extends Area2D
## Ralo de fuga (bueiro no chão): o visual do fim de fase. Vive como filho só visual do nó Bandeira
## (bandeira.gd, visual_ralo = true por padrão), que continua detectando a chegada. Mesma
## interface dela: Area2D na camada da slime, origem (0, 0) no chão (topo do tile), e a cor
## da medalha que ainda dá para pegar (ouro -> prata -> bronze) na lâmpada e na luz que sobe
## da grade. Para chamar atenção sem texto: poste alto com lâmpada piscando (a altura que a
## bandeira tinha), luz aditiva saindo da grade e poeira/gotas sendo sugadas o tempo todo.

const FERRO_CONTORNO := Color("120c1c")
const FERRO_ESCURO := Color("2e2840")
const FERRO := Color("4b4366")
const FERRO_LUZ := Color("8a80ad")
const FERRO_BRILHO := Color("c9c2e6")
const INTERIOR := Color("07040c")
## Luz por medalha (PIXEL_PERFEITO, OURO, PRATA, BRONZE): cores fortes, porque o bronze/ouro da
## paleta translúcidos sobre o fundo roxo viram marrom/oliva ("fumaça")
const LUZ_MEDALHA := [Color("ffd23f"), Color("ffd23f"), Color("bfe4ff"), Color("ff7a2e")]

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
	for indice in _particulas.size():
		var particula := _particulas[indice]
		particula["idade"] += delta
		if particula["idade"] >= particula["duracao"]:
			_particulas[indice] = _nova_particula()
	queue_redraw()
	_luz.queue_redraw()


func _luz_da_medalha() -> Color:
	var no := get_parent()
	while no != null and not no is Fase:  # pode estar direto na fase ou dentro da Bandeira
		no = no.get_parent()
	if no is Fase:
		return LUZ_MEDALHA[(no as Fase).medalha_atual()]
	return LUZ_MEDALHA[1]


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
	# Halo da lâmpada
	var centro := Vector2(X_POSTE, TOPO_POSTE + 6)
	var raio_halo := 11 + int(pulso * 2.0)
	for y in range(-raio_halo, raio_halo + 1):
		for x in range(-raio_halo, raio_halo + 1):
			var distancia := Vector2(x, y).length()
			if distancia <= raio_halo:
				var forca_halo := (0.18 + 0.22 * pulso) * pow(1.0 - distancia / raio_halo, 1.3)
				_luz.draw_rect(
					Rect2(centro + Vector2(x, y), Vector2.ONE), Color(luz * forca_halo, 1.0)
				)


## Poeira e gotas espiralando para dentro da grade, acelerando no fim
func _desenhar_particulas(luz: Color) -> void:
	for particula: Dictionary in _particulas:
		var progresso: float = particula["idade"] / particula["duracao"]
		var aproximacao := progresso * progresso  # começa devagar, cai rápido no ralo
		var angulo: float = particula["angulo"] + aproximacao * 1.4  # gira um pouco (redemoinho)
		var raio := RAIO_SUCCAO * (1.0 - aproximacao)
		var ponto := (CENTRO_SUCCAO + Vector2(cos(angulo), sin(angulo) * 0.8) * raio).round()
		var opacidade := minf(1.0, progresso * 4.0)
		if particula["gota"]:
			draw_rect(
				Rect2(ponto, Vector2(1, 2)), Color(Paleta.LABORATORIO_POCAO_VERDE_LUZ, opacidade)
			)
		else:
			draw_rect(Rect2(ponto, Vector2.ONE), Color(luz.lerp(Color.WHITE, 0.5), opacidade))


## Poste de ferro alto ao lado da grade, com lâmpada
## de laboratório (gaiola + bulbo na cor da medalha)
func _desenhar_poste(luz: Color) -> void:
	var pulso := _pulso()
	# Base chumbada no chão
	draw_rect(Rect2(X_POSTE - 3, -3, 7, 3), FERRO_CONTORNO)
	draw_rect(Rect2(X_POSTE - 2, -2, 5, 1), FERRO_LUZ)
	# Haste
	draw_rect(Rect2(X_POSTE - 1, TOPO_POSTE + 12, 3, -TOPO_POSTE - 15), FERRO_CONTORNO)
	draw_rect(Rect2(X_POSTE, TOPO_POSTE + 12, 1, -TOPO_POSTE - 15), FERRO_LUZ)
	# Lâmpada 9x11: tampa, bulbo, gaiola em cruz e brilho
	var topo := TOPO_POSTE
	draw_rect(Rect2(X_POSTE - 3, topo, 7, 2), FERRO_CONTORNO)
	draw_rect(Rect2(X_POSTE - 4, topo + 1, 9, 11), FERRO_CONTORNO)
	draw_rect(Rect2(X_POSTE - 3, topo + 2, 7, 9), luz.darkened(0.45 - 0.35 * pulso))
	draw_rect(Rect2(X_POSTE - 2, topo + 3, 4, 4), luz.lerp(Color.WHITE, 0.2 + 0.5 * pulso))
	draw_rect(Rect2(X_POSTE - 3, topo + 6, 7, 1), FERRO)
	draw_rect(Rect2(X_POSTE, topo + 2, 1, 9), FERRO)
	draw_rect(Rect2(X_POSTE - 1, topo, 3, 1), FERRO_LUZ)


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
