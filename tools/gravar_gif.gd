extends Node
## Gravador de GIFs: abre uma fase e joga um roteiro sozinho (comandos e posições), para o Movie
## Maker do Godot gravar os quadros. Uso: tools/gravar_gifs.sh (grava todos ou os nomes dados);
## depois de "--" na linha de comando vêm o roteiro e a pasta dos quadros (ex.: -- chave
## build/gifs/quadros/chave); nela fica inicio.txt, o primeiro quadro que vale (antes disso a
## fase ainda está se arrumando). Usa um save temporário e fecha o jogo no fim do roteiro.

const ARQUIVO_CONFIG_GRAVACAO := "user://gravacao_gif.cfg"
const TILE := 16.0
const ROTEIROS := ["chave", "passagem", "pixel", "rastro", "atravessar"]

var _fase: Fase
var _jogo: Node
var _massa_cheia := true  ## a slime não encolhe (só o roteiro do rastro mostra ela gastando)
var _zoom := 0.0  ## acima de 0, fixa o zoom da câmera (objetos pequenos: pixel, ralo)
var _pasta_quadros := ""


func _ready() -> void:
	process_priority = 100  # depois da fase e da câmera, para o zoom fixo valer no quadro
	_jogo = get_node("/root/Jogo")
	_jogo.arquivo_config = ARQUIVO_CONFIG_GRAVACAO
	_jogo.desligar_todo_debug()
	_jogo.atualizar_slime_real()
	TranslationServer.set_locale(Idioma.CODIGO_INGLES)  # a página e a jam são em inglês
	Fase.apresentar_ao_entrar = false
	var argumentos := OS.get_cmdline_user_args()
	var roteiro: String = argumentos[0] if not argumentos.is_empty() else ROTEIROS[0]
	_pasta_quadros = argumentos[1] if argumentos.size() > 1 else ""
	if not roteiro in ROTEIROS:
		push_error("roteiro desconhecido: %s (use %s)" % [roteiro, ", ".join(ROTEIROS)])
		get_tree().quit(1)
		return
	await get_tree().process_frame  # a raiz ainda está montando os nós no _ready
	await call("_roteiro_" + roteiro)
	_soltar()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQUIVO_CONFIG_GRAVACAO))
	get_tree().quit()


## Fase 1: corre, pega a chave no pulo e segue até a tranca, que abre em cascata
func _roteiro_chave() -> void:
	await _abrir_fase("res://fases/01_rastro.tscn")
	await _posicionar(Vector2i(10, 11))
	await _esperar(0.2)
	_marcar_inicio()
	await _esperar(0.3)
	Input.action_press("direita")
	await _ate(func() -> bool: return _fase.slime.global_position.x >= 236.0, 3.0)
	Input.action_press("pulo")
	await _esperar(0.3)
	Input.action_release("pulo")
	# A placa de resultado abre assim que ela chega: corta na boca do ralo
	await _ate(func() -> bool: return _fase.slime.global_position.x >= 520.0, 6.0)
	await _esperar(0.05)


## Fase 1 ao lado do ralo, carregando o Pixel Prismático: a luz passa do prisma para a dourada,
## para a normal (branca) e por fim a passagem fecha. O relógio é adiantado entre um estado e
## outro (HUD escondido, para os saltos do cronômetro não aparecerem).
func _roteiro_passagem() -> void:
	await _abrir_fase("res://fases/01_rastro.tscn", ["BlocosChave"], true)
	_fase.hud.visible = false
	_zoom = 2.0
	await _posicionar(Vector2i(30, 11))
	_fase.pixel_perdido.global_position = _fase.slime.global_position + Vector2(0, -6)
	_fase.slime.comecou = true
	await _esperar(0.4)
	_fase.tempo_run = _fase.limite_medalha(Fase.Medalha.PIXEL_PERFEITO) - 3.2
	_marcar_inicio()
	await _esperar(0.4)
	Input.action_press("direita")
	await _esperar(0.2)
	_soltar()
	await _esperar(3.6)
	_fase.tempo_run = _fase.limite_medalha(Fase.Medalha.OURO) - 0.1
	await _esperar(1.8)
	_fase.tempo_run = _fase.limite_medalha(Fase.Medalha.PRATA) - 0.3
	await _esperar(2.6)


## Fase 4: pega o Pixel Prismático no pulo, ele segue a slime e foge quando o prazo estoura
func _roteiro_pixel() -> void:
	await _abrir_fase("res://fases/04_parede.tscn")
	_fase.hud.visible = false
	_zoom = 2.0
	await _posicionar(Vector2i(4, 5))
	await _esperar(0.2)
	_marcar_inicio()
	await _esperar(0.4)
	Input.action_press("esquerda")
	await _esperar(0.12)
	Input.action_press("pulo")
	await _ate(func() -> bool: return _fase.pixel_na_run, 2.0)
	Input.action_release("pulo")
	await _esperar(0.25)
	Input.action_release("esquerda")
	await _esperar(0.3)
	Input.action_press("direita")
	await _esperar(0.35)
	_soltar()
	_fase.slime.comecou = true
	_fase.tempo_run = _fase.limite_medalha(Fase.Medalha.PIXEL_PERFEITO) - 1.2
	await _esperar(3.0)


## Fase 1 desde o início: corre e pula deixando o rastro de gosma no chão
func _roteiro_rastro() -> void:
	_massa_cheia = false
	await _abrir_fase("res://fases/01_rastro.tscn", [], true)
	await _esperar(0.2)
	_marcar_inicio()
	await _esperar(0.3)
	Input.action_press("direita")
	await _esperar(0.5)
	Input.action_press("correr")
	for pulo_x: float in [90.0, 200.0]:
		await _ate(func() -> bool: return _fase.slime.global_position.x >= pulo_x, 3.0)
		Input.action_press("pulo")
		await _esperar(0.2)
		Input.action_release("pulo")
	await _ate(func() -> bool: return _fase.slime.global_position.x >= 330.0, 4.0)
	_soltar()
	await _esperar(0.4)


## Fase 2: o paredão já tem gosma do outro lado (de uma run anterior); a slime encosta, o
## portal acende e ela atravessa
func _roteiro_atravessar() -> void:
	await _abrir_fase("res://fases/02_escada.tscn")
	for linha in range(6, 10):
		_fase.rastro.pintar(Vector2i(21, linha), Rastro.DIREITA)
	for coluna in range(22, 25):
		_fase.rastro.pintar(Vector2i(coluna, 10), Rastro.CIMA)
	await _posicionar(Vector2i(16, 9))
	await _esperar(0.2)
	_marcar_inicio()
	await _esperar(0.2)
	Input.action_press("direita")
	await _ate(func() -> bool: return _fase.slime.global_position.x >= 300.0, 3.0)
	await _esperar(0.35)
	Input.action_press("atravessar")
	await _esperar(0.15)
	Input.action_release("atravessar")
	await _esperar(0.9)
	_soltar()
	await _esperar(0.3)


## Abre a fase como cena atual; camadas_limpas some com essas camadas (ex.: a tranca) e sem_chave
## tira a Chave
func _abrir_fase(caminho: String, camadas_limpas: Array = [], sem_chave := false) -> void:
	_fase = load(caminho).instantiate()
	for nome_camada: String in camadas_limpas:
		(_fase.get_node(nome_camada) as TileMapLayer).clear()
	if sem_chave:
		for filho in _fase.get_children():
			if filho is Chave:
				_fase.remove_child(filho)
				filho.free()
	get_tree().root.add_child(_fase)
	get_tree().current_scene = _fase
	await _esperar(0.1)


func _process(_delta: float) -> void:
	if _zoom > 0.0 and is_instance_valid(_fase):
		_fase.camera.zoom = Vector2(_zoom, _zoom)


func _physics_process(_delta: float) -> void:
	if _massa_cheia and is_instance_valid(_fase) and is_instance_valid(_fase.slime):
		_fase.slime.massa = _fase.slime.massa_maxima


## Guarda em inicio.txt o quadro atual: a montagem do GIF começa dele
func _marcar_inicio() -> void:
	if _pasta_quadros.is_empty():
		return
	var arquivo := FileAccess.open(_pasta_quadros.path_join("inicio.txt"), FileAccess.WRITE)
	if arquivo:
		arquivo.store_line(str(Engine.get_frames_drawn()))


func _posicionar(celula: Vector2i) -> void:
	_fase.slime.global_position = Vector2(celula) * TILE + Vector2(TILE * 0.5, TILE - 6.0)
	_fase.slime.velocity = Vector2.ZERO
	await get_tree().physics_frame
	_fase.camera.reset_smoothing()


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout


## Espera a condição valer (ou o tempo limite acabar, avisando no console)
func _ate(condicao: Callable, limite: float) -> void:
	var decorrido := 0.0
	while not condicao.call():
		if decorrido >= limite:
			push_warning("roteiro: condição não aconteceu em %.1f s" % limite)
			return
		await get_tree().physics_frame
		decorrido += get_physics_process_delta_time()
	print("roteiro: condição em %.2f s, slime em %s" % [decorrido, _fase.slime.global_position])


func _soltar() -> void:
	for acao in ["esquerda", "direita", "cima", "baixo", "pulo", "correr", "atravessar"]:
		Input.action_release(acao)
