@tool
class_name ParedeFalsa
extends Terreno
## Parede Falsa: pinte na camada ParedeFalsa de cada fase com o mesmo tile do Terreno. Ela tem a
## mesma cara da terra (e emenda com o Terreno sem costura), mas não tem colisão: a slime passa por
## dentro. Quando a slime entra, a terra falsa some e aparece o fundo de uma caverna (parede de
## terra escura atrás da slime), que fica até a fase ser recarregada. Esconde a zona secreta também
## do Olhar o mapa. No editor ela aparece levemente azulada, para você saber o que é falso.
## Em jogo, Fase divide a camada em trechos conectados (cada um revela sozinho).

signal foi_revelada

const DURACAO_REVELAR := 0.35
const COR_NO_EDITOR := Color(0.78, 0.88, 1.0, 0.9)
const INTERVALO_BRISA_MINIMO := 0.45
const INTERVALO_BRISA_MAXIMO := 1.0
## Luz verde de poção vazando pelas rachaduras da face falsa (pulsa devagar). Verde para não
## confundir com a gosma (magenta) nem com a pedra (violeta).
const COR_FRESTA := Paleta.LABORATORIO_POCAO_VERDE_LUZ
const COR_FRESTA_BRILHO := Color("c8ffd9")
const PULSO_FRESTA_VELOCIDADE := 2.4
const PULSO_FRESTA_MINIMO := 0.6
## Rachadura em zigue-zague a partir da borda: (para dentro, ao longo da face)
const RACHADURA := [
	Vector2i(0, 0),
	Vector2i(1, 0),
	Vector2i(2, 1),
	Vector2i(3, 1),
	Vector2i(4, 2),
	Vector2i(5, 2),
	Vector2i(6, 3),
	Vector2i(7, 4),
	Vector2i(8, 4),
	Vector2i(9, 5),
	Vector2i(5, 1),
	Vector2i(6, 0),
	Vector2i(7, -1),
]
## Quantos pixels da rachadura (a partir da borda) deixam a luz passar
const RACHADURA_PIXELS_COM_LUZ := 8

var revelada := false
var _caverna: Node2D  # fundo de caverna, desenhado atrás da slime depois de revelar
var _brisa: Node2D  # partículas sutis de poeira/folha escapando das faces de entrada
var _frestas: Node2D  # luz pulsante nas rachaduras da face falsa
var _pixels_fresta: Array[Vector2] = []
var _tempo_pulso := 0.0
var _entradas: Array[Dictionary] = []  # [{origem: Vector2, normal: Vector2, tamanho: float}]
var _particulas: Array[Dictionary] = []
var _tempo_proxima_particula := 0.6


func _ready() -> void:
	super()
	collision_enabled = false
	z_index = 5  # fechada, fica na frente da slime, do rastro, da chave e do Pixel Perdido
	if Engine.is_editor_hint():
		self_modulate = COR_NO_EDITOR
		return
	_caverna = Node2D.new()
	_caverna.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_caverna.z_as_relative = false
	# atrás do terreno de verdade (0), do rastro (1), dos efeitos (2) e da slime (3)
	_caverna.z_index = -1
	_caverna.modulate.a = 0.0
	_caverna.visible = false
	add_child(_caverna, false, Node.INTERNAL_MODE_FRONT)
	_caverna.draw.connect(_desenhar_caverna)

	_brisa = Node2D.new()
	_brisa.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_brisa.z_index = 1  # logo à frente da parede fechada (z=5 -> 6) para a poeira sair pro ar
	add_child(_brisa, false, Node.INTERNAL_MODE_FRONT)
	_brisa.draw.connect(_desenhar_brisa)

	_frestas = Node2D.new()
	_frestas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_frestas.z_index = 1
	add_child(_frestas, false, Node.INTERNAL_MODE_FRONT)
	_frestas.draw.connect(_desenhar_frestas)
	_tempo_proxima_particula = randf_range(0.3, INTERVALO_BRISA_MINIMO)


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _brisa == null:
		return
	if revelada:
		if not _particulas.is_empty():
			_particulas.clear()
			_brisa.queue_redraw()
		return
	_tempo_pulso += delta
	_frestas.modulate.a = lerpf(
		PULSO_FRESTA_MINIMO, 1.0, 0.5 + 0.5 * sin(_tempo_pulso * PULSO_FRESTA_VELOCIDADE)
	)
	if not _entradas.is_empty():
		_tempo_proxima_particula -= delta
		if _tempo_proxima_particula <= 0.0:
			_tempo_proxima_particula = randf_range(INTERVALO_BRISA_MINIMO, INTERVALO_BRISA_MAXIMO)
			_emitir_particula_brisa()
	if _particulas.is_empty():
		return
	for indice in range(_particulas.size() - 1, -1, -1):
		var particula: Dictionary = _particulas[indice]
		particula["idade"] = float(particula["idade"]) + delta
		if float(particula["idade"]) >= float(particula["duracao"]):
			_particulas.remove_at(indice)
			continue
		var direcao: Vector2 = particula["normal"]
		var tangente := Vector2(-direcao.y, direcao.x)
		var velocidade: float = particula["velocidade"]
		var balanco := sin(float(particula["idade"]) * 5.0 + float(particula["fase"])) * 6.0
		particula["posicao"] = (
			Vector2(particula["posicao"]) + (direcao * velocidade + tangente * balanco) * delta
		)
	_brisa.queue_redraw()


func revelar() -> void:
	if revelada:
		return
	revelada = true
	_caverna.visible = true
	_caverna.queue_redraw()
	# A terra falsa (tiles + grama/bordas + pistas) some enquanto o fundo da caverna aparece
	var transicao := create_tween().set_parallel()
	transicao.tween_property(self, "self_modulate:a", 0.0, DURACAO_REVELAR)
	transicao.tween_property(_decoracao, "modulate:a", 0.0, DURACAO_REVELAR)
	if _brisa:
		transicao.tween_property(_brisa, "modulate:a", 0.0, DURACAO_REVELAR * 0.6)
	if _frestas:
		_frestas.visible = false
	transicao.tween_property(_caverna, "modulate:a", 1.0, DURACAO_REVELAR)
	# Som posicional saindo do meio do trecho revelado
	var tamanho := float(tile_set.tile_size.x) if tile_set else 16.0
	var centro := Vector2(get_used_rect().get_center()) * tamanho
	SomJogo.tocar_em(self, "passagem_descoberta", self, centro)
	foi_revelada.emit()


# --- Pistas sutis na boca da entrada (borda solta e brisa) --------------------


func _desenhar() -> void:
	super()
	_entradas.clear()
	_pixels_fresta.clear()
	if revelada:
		return
	var tamanho := float(tile_set.tile_size.x) if tile_set else 16.0
	for celula in get_used_cells():
		_desenhar_pistas_entrada(celula, tamanho)
	if _frestas:
		_frestas.queue_redraw()


func _desenhar_pistas_entrada(celula: Vector2i, tamanho: float) -> void:
	var origem := Vector2(celula) * tamanho
	var cima_livre := not _tem_tile(celula + Vector2i.UP)
	var baixo_livre := not _tem_tile(celula + Vector2i.DOWN)
	var esquerda_livre := not _tem_tile(celula + Vector2i.LEFT)
	var direita_livre := not _tem_tile(celula + Vector2i.RIGHT)
	if not (cima_livre or baixo_livre or esquerda_livre or direita_livre):
		return

	var semente := posmod(celula.x * 37 + celula.y * 89, 997)

	if esquerda_livre:
		_entradas.append(
			{
				"origem": origem + Vector2(0.0, tamanho * 0.5),
				"normal": Vector2.LEFT,
				"tamanho": tamanho
			}
		)
		_desenhar_pista_lateral(celula, origem, tamanho, -1, semente)
	if direita_livre:
		_entradas.append(
			{
				"origem": origem + Vector2(tamanho, tamanho * 0.5),
				"normal": Vector2.RIGHT,
				"tamanho": tamanho
			}
		)
		_desenhar_pista_lateral(celula, origem, tamanho, 1, semente + 17)
	if cima_livre:
		_entradas.append(
			{
				"origem": origem + Vector2(tamanho * 0.5, 0.0),
				"normal": Vector2.UP,
				"tamanho": tamanho
			}
		)
		_desenhar_pista_horizontal(celula, origem, tamanho, -1, semente + 31)
	if baixo_livre:
		_entradas.append(
			{
				"origem": origem + Vector2(tamanho * 0.5, tamanho),
				"normal": Vector2.DOWN,
				"tamanho": tamanho
			}
		)
		_desenhar_pista_horizontal(celula, origem, tamanho, 1, semente + 53)


## Lado = -1 (parede voltada para a esquerda) ou +1 (voltada para a direita)
func _desenhar_pista_lateral(
	celula: Vector2i, origem: Vector2, tamanho: float, lado: int, semente: int
) -> void:
	var x_borda := origem.x if lado < 0 else origem.x + tamanho - 1.0
	var dentro := -float(lado)  # direção para dentro da parede (+1 na esquerda, -1 na direita)

	# Borda levemente solta: pequenas falhas de 1 px na
	# linha reta + emenda onde encosta na terra firme
	var y_falha_1 := 3.0 + float(posmod(semente, 4))
	var y_falha_2 := 10.0 + float(posmod(semente / 3, 4))
	_decoracao.draw_rect(Rect2(x_borda, origem.y + y_falha_1, 1.0, 2.0), Paleta.TERRA_FUNDA)
	_decoracao.draw_rect(
		Rect2(x_borda + dentro, origem.y + y_falha_1, 1.0, 2.0), Paleta.TERRA_CONTORNO
	)
	_decoracao.draw_rect(
		Rect2(x_borda + dentro, origem.y + y_falha_2, 1.0, 2.0), Paleta.TERRA_FUNDA
	)
	var y_rachadura := 4.0 + float(posmod(semente, 6))
	var sentido := 1.0 if semente % 2 == 0 else -1.0  # zigue-zague descendo ou subindo
	if sentido < 0.0:
		y_rachadura += 5.0
	_desenhar_rachadura(
		Vector2(x_borda, origem.y + y_rachadura), Vector2(dentro, 0.0), Vector2(0.0, sentido)
	)
	if not _tem_tile_proprio(celula + Vector2i.UP) and _tem_tile(celula + Vector2i.UP):
		_decoracao.draw_rect(Rect2(x_borda + dentro, origem.y, 1.0, 1.0), Paleta.TERRA_CONTORNO)
		_decoracao.draw_rect(Rect2(x_borda + dentro * 2.0, origem.y, 1.0, 1.0), Paleta.TERRA_FUNDA)
	if not _tem_tile_proprio(celula + Vector2i.DOWN) and _tem_tile(celula + Vector2i.DOWN):
		_decoracao.draw_rect(
			Rect2(x_borda + dentro, origem.y + tamanho - 1.0, 1.0, 1.0), Paleta.TERRA_CONTORNO
		)
		_decoracao.draw_rect(
			Rect2(x_borda + dentro * 2.0, origem.y + tamanho - 1.0, 1.0, 1.0), Paleta.TERRA_FUNDA
		)


## Lado = -1 (topo/chão exposto) ou +1 (base/teto exposto)
func _desenhar_pista_horizontal(
	celula: Vector2i, origem: Vector2, tamanho: float, lado: int, semente: int
) -> void:
	var y_borda := origem.y if lado < 0 else origem.y + tamanho - 1.0
	var dentro := -float(lado)
	var x_falha := 4.0 + float(posmod(semente, 8))

	# Borda solta / emenda lateral onde encontra o terreno sólido
	_decoracao.draw_rect(Rect2(origem.x + x_falha, y_borda, 2.0, 1.0), Paleta.CAVERNA_FUNDO)
	_decoracao.draw_rect(
		Rect2(origem.x + x_falha, y_borda + dentro, 1.0, 2.0), Paleta.TERRA_CONTORNO
	)
	_decoracao.draw_rect(
		Rect2(origem.x + x_falha + 1.0, y_borda + dentro * 2.0, 1.0, 1.0), Paleta.TERRA_FUNDA
	)
	# No topo a laje de pedra ocupa os primeiros pixels: a rachadura começa logo abaixo dela
	var profundidade_inicial := 6.0 if lado < 0 else 0.0
	var x_rachadura := 3.0 + float(posmod(semente / 5, 5))
	var sentido := 1.0 if semente % 2 == 0 else -1.0
	if sentido < 0.0:
		x_rachadura += 5.0
	_desenhar_rachadura(
		Vector2(origem.x + x_rachadura, y_borda + dentro * profundidade_inicial),
		Vector2(0.0, dentro),
		Vector2(sentido, 0.0)
	)
	if not _tem_tile_proprio(celula + Vector2i.LEFT) and _tem_tile(celula + Vector2i.LEFT):
		_decoracao.draw_rect(Rect2(origem.x, y_borda + dentro, 1.0, 2.0), Paleta.TERRA_CONTORNO)
	if not _tem_tile_proprio(celula + Vector2i.RIGHT) and _tem_tile(celula + Vector2i.RIGHT):
		_decoracao.draw_rect(
			Rect2(origem.x + tamanho - 1.0, y_borda + dentro, 1.0, 2.0), Paleta.TERRA_CONTORNO
		)


## Rachadura em zigue-zague entrando pela face: contorno escuro + realce de pedra embaixo, e os
## primeiros pixels guardados para a luz verde pulsante (desenhada por _desenhar_frestas)
func _desenhar_rachadura(inicio: Vector2, para_dentro: Vector2, ao_longo: Vector2) -> void:
	for indice in RACHADURA.size():
		var passo: Vector2i = RACHADURA[indice]
		var pixel := inicio + para_dentro * float(passo.x) + ao_longo * float(passo.y)
		_decoracao.draw_rect(Rect2(pixel, Vector2.ONE), Paleta.TERRA_CONTORNO)
		# pixel logo abaixo (lateral) ou à direita (topo/base)
		var realce := pixel + Vector2(absf(para_dentro.y), absf(para_dentro.x))
		_decoracao.draw_rect(Rect2(realce, Vector2.ONE), Paleta.TERRA_LUZ)
		if indice < RACHADURA_PIXELS_COM_LUZ:
			_pixels_fresta.append(pixel)
	# Redesenha o contorno por cima dos realces que caíram sobre a própria rachadura
	for passo: Vector2i in RACHADURA:
		_decoracao.draw_rect(
			Rect2(inicio + para_dentro * float(passo.x) + ao_longo * float(passo.y), Vector2.ONE),
			Paleta.TERRA_CONTORNO
		)


func _desenhar_frestas() -> void:
	for indice in _pixels_fresta.size():
		# O pixel da boca (mais perto da borda) brilha mais; o resto vai apagando para dentro
		var cor := COR_FRESTA_BRILHO if indice % RACHADURA_PIXELS_COM_LUZ == 0 else COR_FRESTA
		_frestas.draw_rect(Rect2(_pixels_fresta[indice], Vector2.ONE), cor)


# --- Poeirinha sutil saindo da entrada (corrente de ar) -----------------------


func _emitir_particula_brisa() -> void:
	if _entradas.is_empty():
		return
	var entrada: Dictionary = _entradas[randi() % _entradas.size()]
	var normal: Vector2 = entrada["normal"]
	var tangente := Vector2(-normal.y, normal.x)
	var deslocamento := randf_range(
		-float(entrada["tamanho"]) * 0.35, float(entrada["tamanho"]) * 0.35
	)
	var ponto: Vector2 = Vector2(entrada["origem"]) + tangente * deslocamento + normal * 1.0
	var poeira_clara := randf() < 0.4
	(
		_particulas
		. append(
			{
				"posicao": ponto,
				"normal": normal,
				"velocidade": randf_range(8.0, 14.0),
				"idade": 0.0,
				"duracao": randf_range(0.85, 1.35),
				"fase": randf() * TAU,
				"cor": Paleta.NUVEM_LUZ if poeira_clara else COR_FRESTA,
			}
		)
	)


func _desenhar_brisa() -> void:
	for particula: Dictionary in _particulas:
		var progresso := clampf(
			float(particula["idade"]) / maxf(0.01, float(particula["duracao"])), 0.0, 1.0
		)
		var opacidade := sin(progresso * PI) * 0.85
		var cor: Color = particula["cor"]
		_brisa.draw_rect(
			Rect2(Vector2(particula["posicao"]).round(), Vector2.ONE), Color(cor, opacidade)
		)


## A parede falsa nunca desenha o exterior (quem desenha é o Terreno de verdade)
func preenche_exterior() -> bool:
	return false


func contem(celula: Vector2i) -> bool:
	return _tem_tile_proprio(celula)


## Depois de revelada, o Terreno em volta volta a desenhar as próprias bordas (a boca da caverna)
func conta_como_vizinho() -> bool:
	return not revelada


# --- Fundo da caverna ----------------------------------------------------------


func _desenhar_caverna() -> void:
	var tamanho := float(tile_set.tile_size.x) if tile_set else 16.0
	var camadas_solidas: Array[Terreno] = []
	for irmao in get_parent().get_children():
		if irmao is Terreno and irmao != self and irmao.visible and irmao.conta_como_vizinho():
			camadas_solidas.append(irmao)
	for celula in get_used_cells():
		if _solido(celula, camadas_solidas):
			# terra de verdade pintada dentro da parede falsa: vira plataforma dentro da caverna
			continue
		_desenhar_celula_caverna(celula, tamanho, camadas_solidas)


func _solido(celula: Vector2i, camadas_solidas: Array[Terreno]) -> bool:
	for camada in camadas_solidas:
		if camada.get_cell_source_id(celula) != -1:
			return true
	return false


func _desenhar_celula_caverna(
	celula: Vector2i, tamanho: float, camadas_solidas: Array[Terreno]
) -> void:
	var origem := Vector2(celula) * tamanho
	_caverna.draw_rect(Rect2(origem, Vector2(tamanho, tamanho)), Paleta.CAVERNA_FUNDO)

	# Pedrinhas e rachaduras fixas por célula (mesma célula = mesmo desenho, sem piscar)
	var semente := posmod(celula.x * 73 + celula.y * 151, 997)
	for indice in 2:
		var x_pedra := float(posmod(semente * (indice + 3) + indice * 5, int(tamanho) - 5)) + 1.0
		var y_pedra := float(posmod(semente * (indice + 7) + indice * 9, int(tamanho) - 4)) + 1.0
		_caverna.draw_rect(
			Rect2(origem + Vector2(x_pedra, y_pedra), Vector2(3, 2)), Paleta.CAVERNA_PEDRA
		)
		_caverna.draw_rect(
			Rect2(origem + Vector2(x_pedra, y_pedra), Vector2(2, 1)), Paleta.CAVERNA_PEDRA_LUZ
		)
		_caverna.draw_rect(
			Rect2(origem + Vector2(x_pedra, y_pedra + 2.0), Vector2(3, 1)), Paleta.TERRA_CONTORNO
		)
	if semente % 3 == 0:
		var x_rachadura := float(posmod(semente, int(tamanho) - 4)) + 2.0
		_caverna.draw_rect(
			Rect2(origem + Vector2(x_rachadura, 10), Vector2(1, 3)), Paleta.TERRA_CONTORNO
		)
		_caverna.draw_rect(
			Rect2(origem + Vector2(x_rachadura + 1.0, 12), Vector2(2, 1)), Paleta.TERRA_CONTORNO
		)

	# Sombra funda nas bordas em que a caverna encosta na terra de verdade (dá profundidade)
	var sombra := Color(Paleta.TERRA_CONTORNO, 0.75)
	var sombra_suave := Color(Paleta.TERRA_CONTORNO, 0.35)
	if _solido(celula + Vector2i.UP, camadas_solidas):
		_caverna.draw_rect(Rect2(origem, Vector2(tamanho, 3)), sombra)
		_caverna.draw_rect(Rect2(origem + Vector2(0, 3), Vector2(tamanho, 2)), sombra_suave)
	if _solido(celula + Vector2i.LEFT, camadas_solidas):
		_caverna.draw_rect(Rect2(origem, Vector2(2, tamanho)), sombra)
		_caverna.draw_rect(Rect2(origem + Vector2(2, 0), Vector2(1, tamanho)), sombra_suave)
	if _solido(celula + Vector2i.RIGHT, camadas_solidas):
		_caverna.draw_rect(Rect2(origem + Vector2(tamanho - 2, 0), Vector2(2, tamanho)), sombra)
		_caverna.draw_rect(
			Rect2(origem + Vector2(tamanho - 3, 0), Vector2(1, tamanho)), sombra_suave
		)
	if _solido(celula + Vector2i.DOWN, camadas_solidas):
		_caverna.draw_rect(
			Rect2(origem + Vector2(0, tamanho - 1), Vector2(tamanho, 1)), sombra_suave
		)
