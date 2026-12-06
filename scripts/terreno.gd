# @tool faz o script rodar também DENTRO do editor (não só no jogo).
# É por isso que a grama aparece enquanto você pinta os tiles.
@tool
# class_name dá um nome global à classe: outros scripts podem usar "Terreno" como tipo.
class_name Terreno
# extends diz de qual nó do Godot este script herda. TileMapLayer = uma camada de tiles.
extends TileMapLayer
## Autotile visual do terreno único do Matagal (funciona no jogo e no editor Godot):
## grama viva pendurada no topo, bordas iluminadas/sombreadas na terra lisa e cantos internos.
## (Comentários com ## viram documentação no editor; com # são só anotações.)

# --- Constantes -------------------------------------------------------------
# const = valor fixo, nunca muda durante o jogo. ":=" deixa o Godot deduzir o tipo.
# Padrões de altura da laje de pedra no topo do bloco (16 colunas = 1 tile).
# Valores = profundidade da pedra em pixels; juntas verticais criam os blocos irregulares.
const LAJES_ALTURA := [
	[4, 4, 4, 4, 3, 4, 5, 5, 5, 4, 3, 4, 4, 5, 4, 4],
	[4, 5, 5, 4, 4, 3, 4, 4, 4, 5, 5, 4, 3, 4, 4, 4],
	[5, 4, 4, 3, 4, 4, 5, 4, 3, 4, 5, 5, 4, 4, 3, 4],
]
const LAJES_JUNTAS := [
	[4, 10],
	[5, 12],
	[3, 8, 14],
]
## Pedra desenhada fora do retângulo pintado (só visual, sem colisão): até esta distância, em tiles
const MARGEM_EXTERIOR := 24

# --- Variáveis ----------------------------------------------------------------
# var = valor que pode mudar. O "_" no começo é convenção para "uso interno
# deste script" (privado). ": Node2D" fixa o tipo (tipagem estática = menos bugs).
# Este nó filho é a "folha transparente" onde desenhamos a decoração por cima dos tiles.
var _decoracao: Node2D
# Pedra do exterior num nó próprio: é a parte mais cara (milhares de células em volta da fase) e
# quase nunca muda; revelar uma parede falsa só redesenha a _decoracao
var _exterior: Node2D
# Onde _desenhar_solido pinta agora (_decoracao ou _exterior)
var _alvo_desenho: CanvasItem
# Outras camadas de terreno da fase (ex.: ParedeFalsa) que contam como vizinhas no autotile: assim a
# parede falsa emenda com a terra de verdade sem borda
# nem grama no meio. Recalculada a cada desenho.
var _camadas_vizinhas: Array[Terreno] = []
# Retângulo pintado no momento do desenho (o exterior é tudo que fica fora dele)
var _retangulo_usado := Rect2i()


# _ready() é chamada UMA vez, quando o nó entra na cena (no jogo ou no editor).
# Padrão Godot: montar coisas e ligar sinais aqui.
func _ready() -> void:
	# NEAREST = sem suavização: cada pixel continua quadrado e nítido (essencial em pixel art).
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	# Criamos os nós de desenho por código, em vez de deixá-los salvos na cena.
	_exterior = Node2D.new()
	_exterior.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_exterior, false, Node.INTERNAL_MODE_FRONT)
	_exterior.draw.connect(_desenhar_pedra_exterior)
	_decoracao = Node2D.new()
	_decoracao.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# INTERNAL_MODE_FRONT = filho "interno": não aparece na árvore da cena nem é salvo no .tscn.
	add_child(_decoracao, false, Node.INTERNAL_MODE_FRONT)

	# Sinais (signals) são o jeito Godot de avisar "algo aconteceu".
	# "draw" dispara quando a _decoracao precisa se desenhar -> chamamos _desenhar.
	_decoracao.draw.connect(_desenhar)
	# "changed" dispara quando os tiles mudam (você pintou/apagou) -> pedimos um redesenho.
	# queue_redraw() agenda para o fim do quadro: por isso a grama surge um instante depois.
	changed.connect(_decoracao.queue_redraw)
	changed.connect(_exterior.queue_redraw)
	# No editor, quando uma camada vizinha muda (você pintou a parede falsa), esta redesenha as
	# bordas também. Só no editor: o TileMapLayer também emite "changed" quando muda de cor, e a
	# parede falsa sumindo (self_modulate animado) redesenharia o terreno inteiro a cada quadro.
	# No jogo, a Fase pede um redesenho só quando a parede é revelada.
	if Engine.is_editor_hint():
		_ligar_camadas_vizinhas.call_deferred()


func _ligar_camadas_vizinhas() -> void:
	if not get_parent():
		return
	for irmao in get_parent().get_children():
		if irmao is Terreno and irmao != self and not irmao.changed.is_connected(redesenhar):
			irmao.changed.connect(redesenhar.bind(true))


## Pede um novo desenho da grama e das bordas (ex.: uma parede falsa vizinha foi revelada). A pedra
## do exterior só é refeita se pedida ou se uma camada vizinha encosta na borda do retângulo pintado
## (só aí ela muda a abertura para fora)
func redesenhar(com_exterior := false) -> void:
	if _decoracao:
		_decoracao.queue_redraw()
	if _exterior and (com_exterior or _vizinha_na_borda()):
		_exterior.queue_redraw()


func _vizinha_na_borda() -> bool:
	var retangulo := get_used_rect()
	for irmao in get_parent().get_children() if get_parent() else []:
		if not irmao is Terreno or irmao == self:
			continue
		for celula: Vector2i in (irmao as Terreno).get_used_cells():
			if (
				celula.x <= retangulo.position.x
				or celula.y <= retangulo.position.y
				or celula.x >= retangulo.end.x - 1
				or celula.y >= retangulo.end.y - 1
			):
				return true
	return false


## Se esta camada desenha o exterior como pedra maciça: tudo fora do retângulo pintado vira parede,
## menos o prolongamento de uma célula vazia na borda (um buraco no
## chão continua sendo poço para baixo, uma abertura no teto continua
## céu). Assim a fase não precisa de um anel de blocos em volta.
func preenche_exterior() -> bool:
	return true


## Se esta camada conta como terreno para o autotile das vizinhas (ParedeFalsa revelada não conta)
func conta_como_vizinho() -> bool:
	return true


# Pergunta simples: "tem tile nesta célula?". Vector2i = vetor de inteiros (coluna, linha).
# get_cell_source_id devolve -1 quando a célula está vazia.
func _tem_tile_proprio(celula: Vector2i) -> bool:
	return get_cell_source_id(celula) != -1


# Para o autotile vale o tile desta camada ou o de uma camada vizinha (terreno + parede falsa)
func _tem_tile(celula: Vector2i) -> bool:
	if _tem_tile_na_fase(celula):
		return true
	return preenche_exterior() and _exterior_solido(celula)


func _tem_tile_na_fase(celula: Vector2i) -> bool:
	if _tem_tile_proprio(celula):
		return true
	for camada in _camadas_vizinhas:
		if camada.get_cell_source_id(celula) != -1:
			return true
	return false


## Fora do retângulo pintado é pedra, a não ser que esteja na reta de uma célula vazia da borda
## (nos cantos, fora nas duas direções, é sempre pedra)
func _exterior_solido(celula: Vector2i) -> bool:
	if _retangulo_usado.has_point(celula) or _retangulo_usado.size == Vector2i.ZERO:
		return false
	var fora_x := celula.x < _retangulo_usado.position.x or celula.x >= _retangulo_usado.end.x
	var fora_y := celula.y < _retangulo_usado.position.y or celula.y >= _retangulo_usado.end.y
	if fora_x and fora_y:
		return true
	var borda := celula.clamp(_retangulo_usado.position, _retangulo_usado.end - Vector2i.ONE)
	return _tem_tile_na_fase(borda)


# Chamada pelo sinal "draw" da _decoracao. Percorre todos os tiles pintados e decora cada um.
func _desenhar() -> void:
	# Tamanho do tile em pixels (16). O "if ... else" numa linha é o operador ternário do GDScript:
	# se ainda não houver tileset (caso raro no editor), usa 16.
	var tamanho := float(tile_set.tile_size.x) if tile_set else 16.0
	_atualizar_vizinhas()
	_alvo_desenho = _decoracao
	# get_used_cells() = lista de todas as células que têm tile.
	for celula in get_used_cells():
		_desenhar_solido(celula, tamanho)


func _desenhar_pedra_exterior() -> void:
	if not preenche_exterior():
		return
	_atualizar_vizinhas()
	_alvo_desenho = _exterior
	_desenhar_exterior(float(tile_set.tile_size.x) if tile_set else 16.0)
	_alvo_desenho = _decoracao


func _atualizar_vizinhas() -> void:
	_camadas_vizinhas.clear()
	if get_parent():
		for irmao in get_parent().get_children():
			if irmao is Terreno and irmao != self and irmao.visible and irmao.conta_como_vizinho():
				_camadas_vizinhas.append(irmao)
	_retangulo_usado = get_used_rect()


# Pedra maciça em volta da fase (cor do tile + o mesmo autotile, para as bordas dos poços)
func _desenhar_exterior(tamanho: float) -> void:
	var area := _retangulo_usado.grow(MARGEM_EXTERIOR)
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var celula := Vector2i(x, y)
			if _exterior_solido(celula):
				_alvo_desenho.draw_rect(
					Rect2(Vector2(celula) * tamanho, Vector2(tamanho, tamanho)), Paleta.TERRA_MEIO
				)
				_desenhar_solido(celula, tamanho)


# Decora UM tile olhando seus vizinhos. É a ideia central de todo "autotile":
# a aparência de um tile depende de quem está ao redor dele.
func _desenhar_solido(celula: Vector2i, tamanho: float) -> void:
	# Canto superior esquerdo do tile em pixels (célula * tamanho do tile).
	var origem := Vector2(celula) * tamanho

	# Para cada lado: true se o lado está "exposto" (sem vizinho), ou seja, é borda visível.
	var cima_livre := not _tem_tile(celula + Vector2i.UP)
	var baixo_livre := not _tem_tile(celula + Vector2i.DOWN)
	var esquerda_livre := not _tem_tile(celula + Vector2i.LEFT)
	var direita_livre := not _tem_tile(celula + Vector2i.RIGHT)

	# Ordem importa: o que é desenhado depois fica POR CIMA (como camadas de tinta).
	# Por isso as bordas de terra vêm antes e a grama do topo cobre tudo no fim.

	# Hash espalhado (soma linear desenhava diagonais visíveis nas áreas grandes de pedra)
	var semente := posmod((celula.x * 73856093) ^ (celula.y * 19349663), 997)

	# Base exposta: faixa de sombra funda + linha de contorno no último pixel.
	if baixo_livre:
		_alvo_desenho.draw_rect(
			Rect2(origem + Vector2(0, tamanho - 3), Vector2(tamanho, 2)), Paleta.TERRA_FUNDA
		)
		_alvo_desenho.draw_rect(
			Rect2(origem + Vector2(0, tamanho - 1), Vector2(tamanho, 1)), Paleta.TERRA_CONTORNO
		)
	# Lado esquerdo exposto: borda de pedra levemente iluminada + contorno.
	if esquerda_livre:
		_alvo_desenho.draw_rect(
			Rect2(origem + Vector2(1, 0), Vector2(1, tamanho)), Paleta.TERRA_LUZ
		)
		_alvo_desenho.draw_rect(Rect2(origem, Vector2(1, tamanho)), Paleta.TERRA_CONTORNO)
		if semente % 4 == 0:
			var y_rachadura := 6.0 + float(semente % 6)
			_alvo_desenho.draw_rect(
				Rect2(origem + Vector2(2, y_rachadura), Vector2(2, 1)), Paleta.TERRA_CONTORNO
			)
			_alvo_desenho.draw_rect(
				Rect2(origem + Vector2(3, y_rachadura + 1), Vector2(2, 1)), Paleta.TERRA_ESCURA
			)
	# Lado direito exposto: lado da sombra, borda escura + contorno.
	if direita_livre:
		_alvo_desenho.draw_rect(
			Rect2(origem + Vector2(tamanho - 2, 0), Vector2(1, tamanho)), Paleta.TERRA_ESCURA
		)
		_alvo_desenho.draw_rect(
			Rect2(origem + Vector2(tamanho - 1, 0), Vector2(1, tamanho)), Paleta.TERRA_CONTORNO
		)
		if semente % 4 == 2:
			var y_rachadura_dir := 6.0 + float(semente % 6)
			_alvo_desenho.draw_rect(
				Rect2(origem + Vector2(tamanho - 4, y_rachadura_dir), Vector2(2, 1)),
				Paleta.TERRA_CONTORNO
			)
			_alvo_desenho.draw_rect(
				Rect2(origem + Vector2(tamanho - 5, y_rachadura_dir + 1), Vector2(2, 1)),
				Paleta.TERRA_ESCURA
			)

	# Pedra interior: textura bem discreta em poucos tiles para dar alvenaria sem poluir
	if not cima_livre and not baixo_livre and not esquerda_livre and not direita_livre:
		if semente % 9 == 0:
			var x_pedra := 3.0 + float(semente % 7)
			var y_pedra := 4.0 + float((semente / 7) % 7)
			_alvo_desenho.draw_rect(
				Rect2(origem + Vector2(x_pedra, y_pedra), Vector2(4, 1)), Paleta.TERRA_ESCURA
			)
			_alvo_desenho.draw_rect(
				Rect2(origem + Vector2(x_pedra + 1, y_pedra + 1), Vector2(3, 1)), Paleta.TERRA_FUNDA
			)

	# Topo exposto: laje de pedra alquímica chanfrada com blocos irregulares e sombra projetada.
	if cima_livre:
		var indice_variacao := posmod(celula.x * 7 + celula.y * 3, LAJES_ALTURA.size())
		var alturas: Array = LAJES_ALTURA[indice_variacao]
		var juntas: Array = LAJES_JUNTAS[indice_variacao]
		var x_inicio := 1 if esquerda_livre else 0
		var x_fim := int(tamanho) - (1 if direita_livre else 0)
		# Contorno escuro no topo da laje.
		_alvo_desenho.draw_rect(Rect2(origem, Vector2(tamanho, 1)), Paleta.PEDRA_TOPO_CONTORNO)
		for coluna in range(x_inicio, x_fim):
			var profundidade: int = alturas[coluna % alturas.size()]
			if esquerda_livre and coluna <= 2:
				profundidade = maxi(profundidade, 5)
			if direita_livre and coluna >= int(tamanho) - 3:
				profundidade = maxi(profundidade, 5)
			var eh_junta := juntas.has(coluna)
			if eh_junta:
				# Fresta vertical entre duas pedras da laje
				_alvo_desenho.draw_rect(
					Rect2(origem.x + coluna, origem.y + 1, 1, profundidade),
					Paleta.PEDRA_TOPO_CONTORNO
				)
				_alvo_desenho.draw_rect(
					Rect2(origem.x + coluna, origem.y + 1 + profundidade, 1, 1),
					Paleta.PEDRA_TOPO_FUNDA
				)
				continue
			# Chanfro iluminado no topo, miolo lilás-ardósia, sombra inferior e contorno da laje
			var luz_extra := 1 if (coluna + indice_variacao) % 4 == 0 else 0
			_alvo_desenho.draw_rect(
				Rect2(origem.x + coluna, origem.y + 1, 1, 1 + luz_extra), Paleta.PEDRA_TOPO_LUZ
			)
			var altura_meio := maxi(1, profundidade - 2 - luz_extra)
			_alvo_desenho.draw_rect(
				Rect2(origem.x + coluna, origem.y + 2 + luz_extra, 1, altura_meio),
				Paleta.PEDRA_TOPO_MEIO
			)
			_alvo_desenho.draw_rect(
				Rect2(origem.x + coluna, origem.y + profundidade, 1, 1), Paleta.PEDRA_TOPO_SOMBRA
			)
			_alvo_desenho.draw_rect(
				Rect2(origem.x + coluna, origem.y + profundidade + 1, 1, 1),
				Paleta.PEDRA_TOPO_CONTORNO
			)
			_alvo_desenho.draw_rect(
				Rect2(origem.x + coluna, origem.y + profundidade + 2, 1, 1), Paleta.PEDRA_TOPO_FUNDA
			)
		# Contorno lateral da laje + rachadura característica na quina (igual à referência)
		if esquerda_livre:
			_alvo_desenho.draw_rect(Rect2(origem, Vector2(1, 7)), Paleta.PEDRA_TOPO_CONTORNO)
			_alvo_desenho.draw_rect(
				Rect2(origem + Vector2(2, 8), Vector2(2, 1)), Paleta.TERRA_CONTORNO
			)
			_alvo_desenho.draw_rect(
				Rect2(origem + Vector2(4, 9), Vector2(1, 2)), Paleta.TERRA_CONTORNO
			)
			_alvo_desenho.draw_rect(
				Rect2(origem + Vector2(3, 11), Vector2(2, 1)), Paleta.TERRA_ESCURA
			)
		if direita_livre:
			_alvo_desenho.draw_rect(
				Rect2(origem + Vector2(tamanho - 1, 0), Vector2(1, 7)), Paleta.PEDRA_TOPO_CONTORNO
			)
			_alvo_desenho.draw_rect(
				Rect2(origem + Vector2(tamanho - 4, 8), Vector2(2, 1)), Paleta.TERRA_CONTORNO
			)
			_alvo_desenho.draw_rect(
				Rect2(origem + Vector2(tamanho - 5, 9), Vector2(1, 2)), Paleta.TERRA_CONTORNO
			)
			_alvo_desenho.draw_rect(
				Rect2(origem + Vector2(tamanho - 5, 11), Vector2(2, 1)), Paleta.TERRA_ESCURA
			)

	# Cantos internos (quinas côncavas, em forma de "L"): os dois lados têm vizinho,
	# mas a diagonal está vazia. Um único pixel de contorno fecha o canto.
	if not cima_livre and not esquerda_livre and not _tem_tile(celula + Vector2i(-1, -1)):
		_alvo_desenho.draw_rect(Rect2(origem, Vector2(1, 1)), Paleta.TERRA_CONTORNO)
	if not cima_livre and not direita_livre and not _tem_tile(celula + Vector2i(1, -1)):
		_alvo_desenho.draw_rect(
			Rect2(origem + Vector2(tamanho - 1, 0), Vector2(1, 1)), Paleta.TERRA_CONTORNO
		)
	if not baixo_livre and not esquerda_livre and not _tem_tile(celula + Vector2i(-1, 1)):
		_alvo_desenho.draw_rect(
			Rect2(origem + Vector2(0, tamanho - 1), Vector2(1, 1)), Paleta.TERRA_CONTORNO
		)
	if not baixo_livre and not direita_livre and not _tem_tile(celula + Vector2i(1, 1)):
		_alvo_desenho.draw_rect(
			Rect2(origem + Vector2(tamanho - 1, tamanho - 1), Vector2(1, 1)), Paleta.TERRA_CONTORNO
		)
