extends SceneTree
## Monta res://arte/tileset.tres (1 único tile 16x16: solido — sem espinhos)
## e cria as cenas de fase em res://fases/ que ainda não existirem.
## Para recriar as fases de exemplo do zero, passe `-- --recriar` na linha de comando.
## Uso: godot --headless --path . -s tools/gerar_fases.gd

const TILE := 16

const FASES := {
	"01_rastro": {
		"medalhas": [3.3, 7.0],  # ouro, prata (segundos; acima da prata é bronze, não passa)
		"nome": "1. RASTRO NO MATAGAL",
		"largura": 38,
		"inicio": Vector2i(2, 11),
		"bandeira": Vector2i(34, 8),
		"mapa": [
			"......................................",
			"......................................",
			"......................................",
			"......................................",
			"......................................",
			"......................................",
			"......................................",
			"......................................",
			"......................................",
			"................................######",
			"..........######....########....######",
			"..........######....########....######",
			"################....########....######",
			"################....########....######",
			"################....########....######",
			"################....########....######",
			"################....########....######",
		],
	},
	"02_portal": {
		"medalhas": [4.0, 8.0],  # ouro, prata (segundos; acima da prata é bronze, não passa)
		"bonus_pixel": 2.4,  # Pixel Perfeito = ouro + bônus = 6.4 s
		"nome": "2. PORTAL DE GOSMA",
		"largura": 38,
		"inicio": Vector2i(2, 9),
		"bandeira": Vector2i(33, 7),
		"mapa": [
			"......................................",
			"......................................",
			"......................................",
			"......................................",
			"......................................",
			"......................................",
			"......................................",
			"...........##.........................",
			"...........##...............##########",
			"...........##...............##########",
			"###############.............##########",
			"###############.............##########",
			"###############.............##########",
			"###############....#####....##########",
			"###############....#####....##########",
			"###############....#####....##########",
			"###############....#####....##########",
		],
	},
	"03_parede": {
		"medalhas": [6.5, 9.0],  # ouro, prata (segundos; acima da prata é bronze, não passa)
		"bonus_pixel": 1.5,  # Pixel Perfeito = ouro + bônus = 8 s
		"nome": "3. VALE DAS PAREDES",
		"largura": 30,
		"inicio": Vector2i(2, 14),
		"bandeira": Vector2i(25, 4),
		"mapa": [
			"..............................",
			"..............................",
			"..............................",
			"..............................",
			"..............................",
			"..........###.....############",
			"#####.....###.....############",
			"#####.....###.....############",
			"#####.....###.....############",
			"#####.....###.....############",
			"#####.....###.....############",
			"#####.....###.....############",
			"#####.....###.....############",
			"..........###.....############",
			"..........###.....############",
			"#############.....############",
			"#############.....############",
			"#############.....############",
		],
	},
	"04_escada": {
		"medalhas": [2.5, 4.0],  # ouro, prata (segundos; acima da prata é bronze, não passa)
		"nome": "4. ESCADA DE GOSMA",
		"largura": 36,
		"inicio": Vector2i(2, 13),
		"bandeira": Vector2i(33, 7),
		"mapa": [
			"....................................",
			"....................................",
			"....................................",
			"....................................",
			"....................................",
			"....................................",
			"....................................",
			"....................................",
			"............................########",
			"............................########",
			"..............######..##############",
			"..............######..##############",
			"........############..##############",
			"........############..##############",
			"####################..##############",
			"####################..##############",
			"####################..##############",
		],
	},
	"05_poco": {
		"medalhas": [3.0, 5.0],  # ouro, prata (segundos; acima da prata é bronze, não passa)
		"nome": "5. POÇO DAS PAREDES",
		"largura": 20,
		"inicio": Vector2i(7, 26),
		"bandeira": Vector2i(16, 5),
		"mapa": [
			"....................",
			"....................",
			"....................",
			"....................",
			"....................",
			"....................",
			"######....##########",
			"######....##########",
			"######....##########",
			"######....##########",
			"######....##########",
			"######....##########",
			"######....##########",
			"######....##########",
			"######....##########",
			"######....##########",
			"######....##########",
			"######....##########",
			"######....##########",
			"######....##########",
			"######....##########",
			"######....##########",
			"######....##########",
			"######....##########",
			"######....##########",
			"######....##########",
			"######....##########",
			"####################",
			"####################",
			"####################",
		],
	},
	"06_buracos": {
		"medalhas": [3.0, 5.0],  # ouro, prata (segundos; acima da prata é bronze, não passa)
		"nome": "6. PONTE DE BURACOS",
		"largura": 44,
		"inicio": Vector2i(2, 11),
		"bandeira": Vector2i(41, 11),
		"mapa": [
			"............................................",
			"............................................",
			"............................................",
			"............................................",
			"............................................",
			"............................................",
			"............................................",
			"............................................",
			"............................................",
			"............................................",
			"............................................",
			"........................###.................",
			"########..#####...####..###...#####...######",
			"########..#####...####..###...#####...######",
			"########..#####...####..###...#####...######",
			"########..#####...####..###...#####...######",
			"########..#####...####..###...#####...######",
		],
	},
	"07_muralha": {
		"medalhas": [4.0, 6.5],  # ouro, prata (segundos; acima da prata é bronze, não passa)
		"nome": "7. MURALHA",
		"largura": 40,
		"inicio": Vector2i(2, 12),
		"bandeira": Vector2i(37, 12),
		"mapa": [
			"........................................",
			"........................................",
			"........................................",
			"..................####..................",
			"..................####..................",
			"...............#######..................",
			"..................####..................",
			"............###...####..................",
			"..................####..................",
			"........###.......####..................",
			"..................####..................",
			"............###...####..................",
			"..................####..................",
			"########################################",
			"########################################",
			"########################################",
			"########################################",
		],
	},
	"08_teto": {
		"medalhas": [2.5, 4.0],  # ouro, prata (segundos; acima da prata é bronze, não passa)
		"nome": "8. TETO BAIXO",
		"largura": 40,
		"inicio": Vector2i(2, 12),
		"bandeira": Vector2i(37, 12),
		"mapa": [
			"........############....########........",
			"........############....########........",
			"........############....########........",
			"........############....########........",
			"........############....########........",
			"........############....########........",
			"........############....########........",
			"........############....########........",
			"........############....########........",
			"........############....########........",
			"........#######.........########........",
			"........................................",
			"........................................",
			"################...#####################",
			"################...#####################",
			"################...#####################",
			"################...#####################",
		],
	},
	"09_torre": {
		"medalhas": [5.0, 8.0],  # ouro, prata (segundos; acima da prata é bronze, não passa)
		"nome": "9. TORRE",
		"largura": 24,
		"inicio": Vector2i(5, 30),
		"bandeira": Vector2i(19, 4),
		"mapa": [
			"##....................##",
			"##....................##",
			"##....................##",
			"##....................##",
			"##....................##",
			"##..........############",
			"##....................##",
			"###########...........##",
			"##....................##",
			"##...........###########",
			"##....................##",
			"###########...........##",
			"##....................##",
			"##...........###########",
			"##....................##",
			"###########...........##",
			"##....................##",
			"##...........###########",
			"##....................##",
			"###########...........##",
			"##....................##",
			"##...........###########",
			"##....................##",
			"###########...........##",
			"##....................##",
			"##...........###########",
			"##....................##",
			"###########...........##",
			"##....................##",
			"##...........###########",
			"##....................##",
			"########################",
			"########################",
			"########################",
		],
	},
	"10_ultimo_pixel": {
		"medalhas": [5.0, 8.0],  # ouro, prata (segundos; acima da prata é bronze, não passa)
		"nome": "10. O ÚLTIMO PIXEL",
		"largura": 60,
		"inicio": Vector2i(2, 12),
		"bandeira": Vector2i(57, 8),
		"mapa": [
			"............................................................",
			"............................................................",
			"............................................................",
			"............................................................",
			"............................................................",
			"............................................................",
			"............................................................",
			"............................................................",
			"............................................................",
			".....................................................#######",
			"....................######...#######.................#######",
			"....................######...#######.........######..#######",
			"............##############...#############...######..#######",
			"##########..##############...#############...######..#######",
			"##########..##############...#############...######..#######",
			"##########..##############...#############...######..#######",
			"##########..##############...#############...######..#######",
		],
	},
}


func _init() -> void:
	var recriar := "--recriar" in OS.get_cmdline_user_args()
	# O tileset só é regravado com --recriar: regravar à toa apaga o uid que as fases usam para achá-lo
	if recriar or not FileAccess.file_exists("res://arte/tileset.tres"):
		ResourceSaver.save(_tileset(), "res://arte/tileset.tres")
		print("arte/tileset.tres gerado (tile único solido)")
	if recriar or not FileAccess.file_exists("res://arte/blocos_chave.tres"):
		ResourceSaver.save(_tileset_blocos_chave(), "res://arte/blocos_chave.tres")
		print("arte/blocos_chave.tres gerado (tile do Bloco de Chave)")
	var tileset: TileSet = load("res://arte/tileset.tres")
	for nome in FASES:
		var caminho := "res://fases/%s.tscn" % nome
		if FileAccess.file_exists(caminho) and not recriar:
			print("mantida (já existe): ", caminho)
			continue
		_salvar_fase(caminho, FASES[nome], tileset)
		print("criada: ", caminho)
	quit()


func _tileset() -> TileSet:
	var novo_tileset := TileSet.new()
	novo_tileset.tile_size = Vector2i(TILE, TILE)
	novo_tileset.add_physics_layer()
	novo_tileset.set_physics_layer_collision_layer(0, 1)  # camada 1: sólido
	novo_tileset.set_physics_layer_collision_mask(0, 0)
	novo_tileset.add_custom_data_layer()
	novo_tileset.set_custom_data_layer_name(0, "tipo")
	novo_tileset.set_custom_data_layer_type(0, TYPE_STRING)

	var fonte := TileSetAtlasSource.new()
	fonte.texture = load("res://arte/tiles.png")
	fonte.texture_region_size = Vector2i(TILE, TILE)
	novo_tileset.add_source(fonte, 0)
	var meio_tile := TILE * 0.5
	var quadrado := PackedVector2Array([Vector2(-meio_tile, -meio_tile), Vector2(meio_tile, -meio_tile), Vector2(meio_tile, meio_tile), Vector2(-meio_tile, meio_tile)])
	var coordenada_atlas := Vector2i(0, 0)
	fonte.create_tile(coordenada_atlas)
	var dado := fonte.get_tile_data(coordenada_atlas, 0)
	dado.set_custom_data("tipo", "solido")
	dado.add_collision_polygon(0)
	dado.set_collision_polygon_points(0, 0, quadrado)
	return novo_tileset


## Tileset da camada BlocosChave: só visual (sem colisão); em jogo cada célula vira um BlocoChave
func _tileset_blocos_chave() -> TileSet:
	var novo_tileset := TileSet.new()
	novo_tileset.tile_size = Vector2i(TILE, TILE)
	var fonte := TileSetAtlasSource.new()
	fonte.texture = load("res://arte/bloco_chave.png")
	fonte.texture_region_size = Vector2i(TILE, TILE)
	novo_tileset.add_source(fonte, 0)
	fonte.create_tile(Vector2i(0, 0))
	return novo_tileset


func _salvar_fase(caminho: String, definicao: Dictionary, tileset: TileSet) -> void:
	var raiz := Node2D.new()
	raiz.name = "Fase"
	raiz.set_script(load("res://scripts/fase.gd"))
	raiz.set("nome_fase", definicao.get("nome", ""))
	var medalhas: Array = definicao.get("medalhas", [1.5, 2.5])
	raiz.set("tempo_ouro", medalhas[0])
	raiz.set("tempo_prata", medalhas[1])
	if definicao.has("bonus_pixel"):
		raiz.set("bonus_pixel", definicao["bonus_pixel"])

	var terreno: TileMapLayer = load("res://scripts/terreno.gd").new()
	terreno.name = "Terreno"
	terreno.tile_set = tileset
	raiz.add_child(terreno)
	terreno.owner = raiz
	var mapa: Array = definicao["mapa"]
	var largura: int = definicao["largura"]
	for y in mapa.size():
		var linha: String = mapa[y]
		if linha.length() < largura:
			linha = linha + ".".repeat(largura - 1 - linha.length()) + "#"
		for x in linha.length():
			if linha[x] == "#":
				terreno.set_cell(Vector2i(x, y), 0, Vector2i(0, 0))

	# Camada vazia, pronta para pintar Blocos de Chave no editor
	var blocos_chave := TileMapLayer.new()
	blocos_chave.name = "BlocosChave"
	blocos_chave.tile_set = load("res://arte/blocos_chave.tres")
	raiz.add_child(blocos_chave)
	blocos_chave.owner = raiz

	# Camada vazia, pronta para pintar Paredes Falsas (mesmo tile do Terreno, sem colisão)
	var parede_falsa: TileMapLayer = load("res://scripts/parede_falsa.gd").new()
	parede_falsa.name = "ParedeFalsa"
	parede_falsa.tile_set = terreno.tile_set
	parede_falsa.collision_enabled = false
	raiz.add_child(parede_falsa)
	parede_falsa.owner = raiz

	var inicio := Marker2D.new()
	inicio.name = "Inicio"
	inicio.position = Vector2(definicao["inicio"]) * TILE + Vector2(TILE * 0.5, TILE - 6.0)
	raiz.add_child(inicio)
	inicio.owner = raiz

	var bandeira: Node2D = load("res://cenas/bandeira.tscn").instantiate()
	bandeira.name = "Bandeira"
	bandeira.position = Vector2(definicao["bandeira"]) * TILE + Vector2(TILE * 0.5, TILE)
	raiz.add_child(bandeira)
	bandeira.owner = raiz

	var cena := PackedScene.new()
	cena.pack(raiz)
	ResourceSaver.save(cena, caminho)
	raiz.free()
