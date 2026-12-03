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
# Três padrões de "franja" de grama. Cada número é uma coluna de 1 pixel do tile
# (16 colunas) e diz quantos pixels a grama desce ali. Ter 3 variações evita
# que todos os tiles fiquem com a grama idêntica (repetição fica feia).
const FRANJAS := [
	[2, 3, 2, 1, 2, 4, 3, 2, 1, 2, 3, 2, 2, 4, 2, 1],
	[1, 2, 4, 3, 2, 1, 2, 3, 2, 4, 2, 1, 3, 2, 1, 2],
	[2, 1, 2, 3, 4, 2, 1, 2, 3, 2, 1, 3, 4, 2, 2, 3],
]

# --- Variáveis ----------------------------------------------------------------
# var = valor que pode mudar. O "_" no começo é convenção para "uso interno
# deste script" (privado). ": Node2D" fixa o tipo (tipagem estática = menos bugs).
# Este nó filho é a "folha transparente" onde desenhamos a decoração por cima dos tiles.
var _decoracao: Node2D
# Outras camadas de terreno da fase (ex.: ParedeFalsa) que contam como vizinhas no autotile: assim a
# parede falsa emenda com a terra de verdade sem borda nem grama no meio. Recalculada a cada desenho.
var _camadas_vizinhas: Array[Terreno] = []


# _ready() é chamada UMA vez, quando o nó entra na cena (no jogo ou no editor).
# Padrão Godot: montar coisas e ligar sinais aqui.
func _ready() -> void:
	# NEAREST = sem suavização: cada pixel continua quadrado e nítido (essencial em pixel art).
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	# Criamos o nó de decoração por código, em vez de deixá-lo salvo na cena.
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
	# Quando uma camada vizinha muda (você pintou a parede falsa), esta redesenha as bordas também
	_ligar_camadas_vizinhas.call_deferred()


func _ligar_camadas_vizinhas() -> void:
	if not get_parent():
		return
	for irmao in get_parent().get_children():
		if irmao is Terreno and irmao != self and not irmao.changed.is_connected(redesenhar):
			irmao.changed.connect(redesenhar)


## Pede um novo desenho da grama e das bordas (ex.: uma parede falsa vizinha foi revelada)
func redesenhar() -> void:
	if _decoracao:
		_decoracao.queue_redraw()


## Se esta camada conta como terreno para o autotile das vizinhas (ParedeFalsa revelada não conta)
func conta_como_vizinho() -> bool:
	return true


# Pergunta simples: "tem tile nesta célula?". Vector2i = vetor de inteiros (coluna, linha).
# get_cell_source_id devolve -1 quando a célula está vazia.
func _tem_tile_proprio(celula: Vector2i) -> bool:
	return get_cell_source_id(celula) != -1


# Para o autotile vale o tile desta camada ou o de uma camada vizinha (terreno + parede falsa)
func _tem_tile(celula: Vector2i) -> bool:
	if _tem_tile_proprio(celula):
		return true
	for camada in _camadas_vizinhas:
		if camada.get_cell_source_id(celula) != -1:
			return true
	return false


# Chamada pelo sinal "draw" da _decoracao. Percorre todos os tiles pintados e decora cada um.
func _desenhar() -> void:
	# Tamanho do tile em pixels (16). O "if ... else" numa linha é o operador ternário do GDScript:
	# se ainda não houver tileset (caso raro no editor), usa 16.
	var tamanho := float(tile_set.tile_size.x) if tile_set else 16.0
	_camadas_vizinhas.clear()
	if get_parent():
		for irmao in get_parent().get_children():
			if irmao is Terreno and irmao != self and irmao.visible and irmao.conta_como_vizinho():
				_camadas_vizinhas.append(irmao)
	# get_used_cells() = lista de todas as células que têm tile.
	for celula in get_used_cells():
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

	# Base exposta: faixa de sombra funda + linha de contorno no último pixel.
	if baixo_livre:
		_decoracao.draw_rect(Rect2(origem + Vector2(0, tamanho - 3), Vector2(tamanho, 2)), Paleta.TERRA_FUNDA)
		_decoracao.draw_rect(Rect2(origem + Vector2(0, tamanho - 1), Vector2(tamanho, 1)), Paleta.TERRA_CONTORNO)
	# Lado esquerdo exposto: a luz vem da esquerda, então borda CLARA + contorno.
	if esquerda_livre:
		_decoracao.draw_rect(Rect2(origem + Vector2(1, 0), Vector2(1, tamanho)), Paleta.TERRA_LUZ)
		_decoracao.draw_rect(Rect2(origem, Vector2(1, tamanho)), Paleta.TERRA_CONTORNO)
	# Lado direito exposto: lado da sombra, borda ESCURA + contorno.
	if direita_livre:
		_decoracao.draw_rect(Rect2(origem + Vector2(tamanho - 2, 0), Vector2(1, tamanho)), Paleta.TERRA_ESCURA)
		_decoracao.draw_rect(Rect2(origem + Vector2(tamanho - 1, 0), Vector2(1, tamanho)), Paleta.TERRA_CONTORNO)

	# Topo exposto: desenha a grama pendurada, coluna por coluna de pixel.
	if cima_livre:
		# Escolhe uma das 3 franjas a partir da posição. Sem aleatoriedade de verdade:
		# o mesmo tile sempre ganha a mesma grama (não "pisca" a cada redesenho).
		# posmod = resto da divisão sempre positivo (funciona com coordenadas negativas).
		var indice_variacao := posmod(celula.x * 7 + celula.y * 3, FRANJAS.size())
		var padrao: Array = FRANJAS[indice_variacao]
		# Nas pontas expostas pulamos a coluna do contorno lateral.
		var x_inicio := 1 if esquerda_livre else 0
		var x_fim := int(tamanho) - (1 if direita_livre else 0)
		# Linha de contorno no topo do tile.
		_decoracao.draw_rect(Rect2(origem, Vector2(tamanho, 1)), Paleta.GRAMA_CONTORNO)
		# range(a, b) = de a até b-1. lx = coluna local (0..15) dentro do tile.
		for coluna in range(x_inicio, x_fim):
			var profundidade: int = padrao[coluna % padrao.size()]
			# Nas quinas a grama desce mais, para "abraçar" a borda do bloco.
			if esquerda_livre and coluna == 1:
				profundidade = maxi(profundidade, 3)
			if direita_livre and coluna == int(tamanho) - 2:
				profundidade = maxi(profundidade, 3)
			# Cada coluna é uma pilha de pixels: topo claro, miolo, sombra e terra escura.
			_decoracao.draw_rect(Rect2(origem.x + coluna, origem.y + 1, 1, 1), Paleta.GRAMA_TOPO)
			# De 3 em 3 colunas, 1 pixel extra de luz (textura, quebra a monotonia).
			var luz_extra := 1 if (coluna + indice_variacao) % 3 == 0 else 0
			if luz_extra > 0:
				_decoracao.draw_rect(Rect2(origem.x + coluna, origem.y + 2, 1, 1), Paleta.GRAMA_TOPO)
			_decoracao.draw_rect(Rect2(origem.x + coluna, origem.y + 2 + luz_extra, 1, profundidade - luz_extra + 1), Paleta.GRAMA_MEIO)
			_decoracao.draw_rect(Rect2(origem.x + coluna, origem.y + 3 + profundidade, 1, 1), Paleta.GRAMA_ESCURA)
			_decoracao.draw_rect(Rect2(origem.x + coluna, origem.y + 4 + profundidade, 1, 1), Paleta.TERRA_ESCURA)
		# Contorno lateral da grama nas pontas, para a grama não "vazar" para fora do bloco.
		if esquerda_livre:
			_decoracao.draw_rect(Rect2(origem, Vector2(1, 7)), Paleta.GRAMA_CONTORNO)
		if direita_livre:
			_decoracao.draw_rect(Rect2(origem + Vector2(tamanho - 1, 0), Vector2(1, 7)), Paleta.GRAMA_CONTORNO)

	# Cantos internos (quinas côncavas, em forma de "L"): os dois lados têm vizinho,
	# mas a diagonal está vazia. Um único pixel de contorno fecha o canto.
	if not cima_livre and not esquerda_livre and not _tem_tile(celula + Vector2i(-1, -1)):
		_decoracao.draw_rect(Rect2(origem, Vector2(1, 1)), Paleta.TERRA_CONTORNO)
	if not cima_livre and not direita_livre and not _tem_tile(celula + Vector2i(1, -1)):
		_decoracao.draw_rect(Rect2(origem + Vector2(tamanho - 1, 0), Vector2(1, 1)), Paleta.TERRA_CONTORNO)
	if not baixo_livre and not esquerda_livre and not _tem_tile(celula + Vector2i(-1, 1)):
		_decoracao.draw_rect(Rect2(origem + Vector2(0, tamanho - 1), Vector2(1, 1)), Paleta.TERRA_CONTORNO)
	if not baixo_livre and not direita_livre and not _tem_tile(celula + Vector2i(1, 1)):
		_decoracao.draw_rect(Rect2(origem + Vector2(tamanho - 1, tamanho - 1), Vector2(1, 1)), Paleta.TERRA_CONTORNO)
