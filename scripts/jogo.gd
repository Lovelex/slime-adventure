extends Node
## Autoload: controles (teclado + controle Nintendo/8BitDo), opções salvas (volume,
## tela cheia, idioma e remapeamento de botões), lista de fases e troca de fase.
## As fases são todas as cenas .tscn em res://fases/, em ordem alfabética
## (01_..., 02_..., ...). Para criar uma fase nova basta duplicar uma cena lá.

const PASTA_FASES := "res://fases/"
const CENA_FIM := "res://cenas/fim.tscn"
const CENA_PIXEL_PERDIDO := "res://cenas/pixel_perdido.tscn"

const VOLUME_PASSOS_MAXIMO := 10
const VOLUME_PASSOS_PADRAO := 8

## Ações que o jogador pode remapear na tela de Opções > Controles
const ACOES_REMAPEAVEIS := [
	["pulo", "PULO"],
	["correr", "CORRER"],
	["atravessar", "ATRAVESSAR"],
	["reiniciar_run", "REINICIAR RUN"],
]

const PADROES_TECLADO := {
	"pulo": [KEY_C, KEY_Z, KEY_SPACE, KEY_K],
	"correr": [KEY_SHIFT, KEY_J],
	"atravessar": [KEY_X, KEY_L],
	"reiniciar_run": [KEY_R],
}

const PADROES_CONTROLE_BOTOES := {
	"pulo": [JOY_BUTTON_A],
	"correr": [JOY_BUTTON_X],
	"atravessar": [JOY_BUTTON_Y, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_LEFT_SHOULDER],
	"reiniciar_run": [JOY_BUTTON_BACK],
}

const PADROES_CONTROLE_EIXOS := {
	"pulo": [],
	"correr": [[JOY_AXIS_TRIGGER_RIGHT, 1.0], [JOY_AXIS_TRIGGER_LEFT, 1.0]],
	"atravessar": [],
	"reiniciar_run": [],
}

const ZONAS_MORTAS := {
	"pulo": 0.25,
	"correr": 0.35,
	"atravessar": 0.25,
	"reiniciar_run": 0.25,
}

var fases: PackedStringArray = []
var arquivo_config := "user://config.cfg"  ## os testes trocam por outro arquivo para não mexer no save do jogador
var som_interface: SomInterface
var capturando_entrada := false  ## verdadeiro enquanto o jogador aperta um botão novo na tela de Controles

var _aviso_conquista: Node2D  # plaquinha de conquista (fica numa CanvasLayer acima de tudo)
var _volume_passos := VOLUME_PASSOS_PADRAO
var _tela_cheia := false
var _teclas_personalizadas := {}  # acao -> physical_keycode (int)
var _controles_personalizados := {}  # acao -> {tipo: "botao"|"eixo", codigo: int}


func _ready() -> void:
	Idioma.registrar()
	var configuracao := ConfigFile.new()
	configuracao.load(arquivo_config)
	TranslationServer.set_locale(configuracao.get_value("jogo", "idioma", Idioma.CODIGO_INGLES))
	_volume_passos = clampi(int(configuracao.get_value("jogo", "volume", VOLUME_PASSOS_PADRAO)), 0, VOLUME_PASSOS_MAXIMO)
	_aplicar_volume()
	_tela_cheia = bool(configuracao.get_value("jogo", "tela_cheia", false))
	if _tela_cheia and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_criar_controles()
	_carregar_controles_personalizados(configuracao)
	_listar_fases()

	som_interface = SomInterface.new()
	add_child(som_interface)

	# Aviso de conquista vive aqui no autoload: aparece por cima de qualquer cena e sobrevive à troca
	var camada_avisos := CanvasLayer.new()
	camada_avisos.layer = 100
	add_child(camada_avisos)
	_aviso_conquista = load("res://scripts/aviso_conquista.gd").new()
	camada_avisos.add_child(_aviso_conquista)


func _listar_fases() -> void:
	fases.clear()
	for arquivo in ResourceLoader.list_directory(PASTA_FASES):
		if arquivo.ends_with(".tscn"):
			fases.append(PASTA_FASES + arquivo)
	fases.sort()


func ir_para(indice: int) -> void:
	if indice < 0 or indice >= fases.size():
		get_tree().change_scene_to_file.call_deferred(CENA_FIM)
		return
	get_tree().change_scene_to_file.call_deferred(fases[indice])


func proxima_fase() -> void:
	var atual := get_tree().current_scene.scene_file_path
	ir_para(fases.find(atual) + 1)


# --- Opções: idioma, volume e tela cheia --------------------------------------

func alternar_idioma() -> void:
	# Inglês <-> português; fica salvo para a próxima vez
	var novo := Idioma.CODIGO_PORTUGUES if TranslationServer.get_locale().begins_with("en") else Idioma.CODIGO_INGLES
	TranslationServer.set_locale(novo)
	var configuracao := ConfigFile.new()
	configuracao.load(arquivo_config)
	configuracao.set_value("jogo", "idioma", novo)
	configuracao.save(arquivo_config)


func obter_volume_passos() -> int:
	return _volume_passos


func definir_volume_passos(passos: int) -> void:
	_volume_passos = clampi(passos, 0, VOLUME_PASSOS_MAXIMO)
	_aplicar_volume()
	var configuracao := ConfigFile.new()
	configuracao.load(arquivo_config)
	configuracao.set_value("jogo", "volume", _volume_passos)
	configuracao.save(arquivo_config)


func _aplicar_volume() -> void:
	var indice_mestre := AudioServer.get_bus_index("Master")
	if indice_mestre < 0:
		return
	if _volume_passos <= 0:
		AudioServer.set_bus_mute(indice_mestre, true)
	else:
		AudioServer.set_bus_mute(indice_mestre, false)
		AudioServer.set_bus_volume_db(indice_mestre, linear_to_db(float(_volume_passos) / float(VOLUME_PASSOS_MAXIMO)))


func esta_tela_cheia() -> bool:
	if DisplayServer.get_name() != "headless":
		_tela_cheia = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	return _tela_cheia


func definir_tela_cheia(ativada: bool) -> void:
	_tela_cheia = ativada
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if ativada else DisplayServer.WINDOW_MODE_WINDOWED)
	var configuracao := ConfigFile.new()
	configuracao.load(arquivo_config)
	configuracao.set_value("jogo", "tela_cheia", _tela_cheia)
	configuracao.save(arquivo_config)


func alternar_tela_cheia() -> void:
	definir_tela_cheia(not esta_tela_cheia())


# --- Remapeamento de controles (teclado e controle Nintendo/8BitDo) -----------

func _carregar_controles_personalizados(configuracao: ConfigFile) -> void:
	_teclas_personalizadas.clear()
	_controles_personalizados.clear()
	for entrada: Array in ACOES_REMAPEAVEIS:
		var nome_acao: String = entrada[0]
		if configuracao.has_section_key("controles_teclado", nome_acao):
			var codigo_tecla := int(configuracao.get_value("controles_teclado", nome_acao, 0))
			if codigo_tecla > 0:
				_teclas_personalizadas[nome_acao] = codigo_tecla
		if configuracao.has_section_key("controles_controle", nome_acao):
			var valor = configuracao.get_value("controles_controle", nome_acao, {})
			if valor is Dictionary and valor.has("tipo") and valor.has("codigo"):
				_controles_personalizados[nome_acao] = valor
	for entrada: Array in ACOES_REMAPEAVEIS:
		var nome_acao: String = entrada[0]
		if _teclas_personalizadas.has(nome_acao) or _controles_personalizados.has(nome_acao):
			_reconstruir_acao_remapeavel(nome_acao)


func definir_tecla_acao(nome_acao: String, codigo_tecla: int) -> void:
	if not PADROES_TECLADO.has(nome_acao) or codigo_tecla <= 0:
		return
	var tecla_anterior := obter_tecla_principal(nome_acao)
	# Se outra ação já usa essa tecla principal, troca as duas para evitar conflito
	for entrada: Array in ACOES_REMAPEAVEIS:
		var outra_acao: String = entrada[0]
		if outra_acao != nome_acao and obter_tecla_principal(outra_acao) == codigo_tecla:
			_teclas_personalizadas[outra_acao] = tecla_anterior
			_reconstruir_acao_remapeavel(outra_acao)
	_teclas_personalizadas[nome_acao] = codigo_tecla
	_reconstruir_acao_remapeavel(nome_acao)
	_salvar_controles_personalizados()


func definir_controle_acao(nome_acao: String, tipo: String, codigo: int) -> void:
	if not PADROES_CONTROLE_BOTOES.has(nome_acao):
		return
	var anterior := obter_controle_principal(nome_acao)
	for entrada: Array in ACOES_REMAPEAVEIS:
		var outra_acao: String = entrada[0]
		if outra_acao != nome_acao:
			var outro := obter_controle_principal(outra_acao)
			if outro["tipo"] == tipo and int(outro["codigo"]) == codigo:
				_controles_personalizados[outra_acao] = anterior
				_reconstruir_acao_remapeavel(outra_acao)
	_controles_personalizados[nome_acao] = {"tipo": tipo, "codigo": codigo}
	_reconstruir_acao_remapeavel(nome_acao)
	_salvar_controles_personalizados()


func restaurar_controles_padrao() -> void:
	_teclas_personalizadas.clear()
	_controles_personalizados.clear()
	for entrada: Array in ACOES_REMAPEAVEIS:
		_reconstruir_acao_remapeavel(entrada[0])
	var configuracao := ConfigFile.new()
	configuracao.load(arquivo_config)
	if configuracao.has_section("controles_teclado"):
		configuracao.erase_section("controles_teclado")
	if configuracao.has_section("controles_controle"):
		configuracao.erase_section("controles_controle")
	configuracao.save(arquivo_config)


func _salvar_controles_personalizados() -> void:
	var configuracao := ConfigFile.new()
	configuracao.load(arquivo_config)
	for nome_acao: String in _teclas_personalizadas:
		configuracao.set_value("controles_teclado", nome_acao, _teclas_personalizadas[nome_acao])
	for nome_acao: String in _controles_personalizados:
		configuracao.set_value("controles_controle", nome_acao, _controles_personalizados[nome_acao])
	configuracao.save(arquivo_config)


func _reconstruir_acao_remapeavel(nome_acao: String) -> void:
	if not InputMap.has_action(nome_acao):
		InputMap.add_action(nome_acao, float(ZONAS_MORTAS.get(nome_acao, 0.25)))
	else:
		InputMap.action_erase_events(nome_acao)

	var teclas: Array = [_teclas_personalizadas[nome_acao]] if _teclas_personalizadas.has(nome_acao) else PADROES_TECLADO[nome_acao]
	for tecla in teclas:
		var evento_tecla := InputEventKey.new()
		evento_tecla.physical_keycode = tecla
		InputMap.action_add_event(nome_acao, evento_tecla)

	if _controles_personalizados.has(nome_acao):
		var dados: Dictionary = _controles_personalizados[nome_acao]
		if dados["tipo"] == "eixo":
			var evento_eixo := InputEventJoypadMotion.new()
			evento_eixo.axis = int(dados["codigo"])
			evento_eixo.axis_value = 1.0
			InputMap.action_add_event(nome_acao, evento_eixo)
		else:
			var evento_botao := InputEventJoypadButton.new()
			evento_botao.button_index = int(dados["codigo"])
			InputMap.action_add_event(nome_acao, evento_botao)
	else:
		for botao in PADROES_CONTROLE_BOTOES[nome_acao]:
			var evento_botao := InputEventJoypadButton.new()
			evento_botao.button_index = botao
			InputMap.action_add_event(nome_acao, evento_botao)
		for eixo in PADROES_CONTROLE_EIXOS[nome_acao]:
			var evento_eixo := InputEventJoypadMotion.new()
			evento_eixo.axis = eixo[0]
			evento_eixo.axis_value = eixo[1]
			InputMap.action_add_event(nome_acao, evento_eixo)


func obter_tecla_principal(nome_acao: String) -> int:
	if _teclas_personalizadas.has(nome_acao):
		return int(_teclas_personalizadas[nome_acao])
	var lista: Array = PADROES_TECLADO.get(nome_acao, [])
	return int(lista[0]) if not lista.is_empty() else 0


func obter_controle_principal(nome_acao: String) -> Dictionary:
	if _controles_personalizados.has(nome_acao):
		return _controles_personalizados[nome_acao]
	var lista_botoes: Array = PADROES_CONTROLE_BOTOES.get(nome_acao, [])
	if not lista_botoes.is_empty():
		return {"tipo": "botao", "codigo": int(lista_botoes[0])}
	var lista_eixos: Array = PADROES_CONTROLE_EIXOS.get(nome_acao, [])
	if not lista_eixos.is_empty():
		return {"tipo": "eixo", "codigo": int(lista_eixos[0][0])}
	return {"tipo": "botao", "codigo": JOY_BUTTON_A}


func rotulo_tecla_acao(nome_acao: String) -> String:
	return nome_tecla(obter_tecla_principal(nome_acao))


func rotulo_controle_acao(nome_acao: String) -> String:
	var controle := obter_controle_principal(nome_acao)
	return nome_botao_controle(controle["tipo"], int(controle["codigo"]))


static func nome_tecla(codigo_tecla: int) -> String:
	match codigo_tecla:
		KEY_SPACE: return "SPACE"
		KEY_SHIFT: return "SHIFT"
		KEY_CTRL: return "CTRL"
		KEY_ALT: return "ALT"
		KEY_ENTER, KEY_KP_ENTER: return "ENTER"
		KEY_TAB: return "TAB"
		KEY_BACKSPACE: return "BKSP"
		KEY_ESCAPE: return "ESC"
		KEY_UP: return "UP"
		KEY_DOWN: return "DOWN"
		KEY_LEFT: return "LEFT"
		KEY_RIGHT: return "RIGHT"
	var texto := OS.get_keycode_string(codigo_tecla).to_upper()
	if texto.length() > 6:
		texto = texto.substr(0, 6)
	return texto if not texto.is_empty() else "?"


static func nome_botao_controle(tipo: String, codigo: int) -> String:
	if tipo == "eixo":
		match codigo:
			JOY_AXIS_TRIGGER_LEFT: return "ZL"
			JOY_AXIS_TRIGGER_RIGHT: return "ZR"
		return "AXIS"
	# Rótulos no padrão Nintendo (8BitDo)
	match codigo:
		JOY_BUTTON_A: return "B"
		JOY_BUTTON_B: return "A"
		JOY_BUTTON_X: return "Y"
		JOY_BUTTON_Y: return "X"
		JOY_BUTTON_LEFT_SHOULDER: return "L"
		JOY_BUTTON_RIGHT_SHOULDER: return "R"
		JOY_BUTTON_BACK: return "SELECT"
		JOY_BUTTON_START: return "START"
		JOY_BUTTON_LEFT_STICK: return "L3"
		JOY_BUTTON_RIGHT_STICK: return "R3"
		JOY_BUTTON_DPAD_UP: return "D-UP"
		JOY_BUTTON_DPAD_DOWN: return "D-DOWN"
		JOY_BUTTON_DPAD_LEFT: return "D-LEFT"
		JOY_BUTTON_DPAD_RIGHT: return "D-RIGHT"
	return "BTN%d" % codigo


# --- Pixels Perdidos (colecionável salvo por fase) -----------------------------

func marcar_pixel_perdido(caminho_fase: String) -> void:
	var configuracao := ConfigFile.new()
	configuracao.load(arquivo_config)
	configuracao.set_value("pixels_perdidos", caminho_fase.get_file().get_basename(), true)
	configuracao.save(arquivo_config)


func tem_pixel_perdido(caminho_fase: String) -> bool:
	var configuracao := ConfigFile.new()
	configuracao.load(arquivo_config)
	return configuracao.get_value("pixels_perdidos", caminho_fase.get_file().get_basename(), false)


## Vector2i(achados, total): total = fases que têm um Pixel Perdido na cena
func contar_pixels_perdidos() -> Vector2i:
	var contagem := Vector2i.ZERO
	for caminho in fases:
		if _fase_tem_pixel_perdido(caminho):
			contagem.y += 1
			if tem_pixel_perdido(caminho):
				contagem.x += 1
	return contagem


func _fase_tem_pixel_perdido(caminho_fase: String) -> bool:
	# Lê a cena sem instanciar: procura uma instância de pixel_perdido.tscn entre os nós
	var cena: PackedScene = load(caminho_fase)
	var estado := cena.get_state()
	for indice in estado.get_node_count():
		var instancia := estado.get_node_instance(indice)
		if instancia and instancia.resource_path == CENA_PIXEL_PERDIDO:
			return true
	return false


# --- Conquistas e ouros (salvos no config) -------------------------------------

## Desbloqueia e mostra o aviso; se já tinha, não faz nada
func desbloquear(identificador: String) -> void:
	var configuracao := ConfigFile.new()
	configuracao.load(arquivo_config)
	if configuracao.get_value("conquistas", identificador, false):
		return
	configuracao.set_value("conquistas", identificador, true)
	configuracao.save(arquivo_config)
	if _aviso_conquista:
		_aviso_conquista.mostrar(identificador)
	if som_interface:
		som_interface.tocar_conquista()
	vibrar(0.20, 0.35, 0.12)


func tem_conquista(identificador: String) -> bool:
	var configuracao := ConfigFile.new()
	configuracao.load(arquivo_config)
	return configuracao.get_value("conquistas", identificador, false)


## Vector2i(desbloqueadas, total)
func contar_conquistas() -> Vector2i:
	var contagem := Vector2i(0, Conquistas.LISTA.size())
	for conquista: Array in Conquistas.LISTA:
		if tem_conquista(conquista[0]):
			contagem.x += 1
	return contagem


func marcar_ouro(caminho_fase: String) -> void:
	var configuracao := ConfigFile.new()
	configuracao.load(arquivo_config)
	configuracao.set_value("ouros", caminho_fase.get_file().get_basename(), true)
	configuracao.save(arquivo_config)


## Quantas fases (das que existem hoje) já tiveram ouro
func contar_ouros() -> int:
	var configuracao := ConfigFile.new()
	configuracao.load(arquivo_config)
	var contagem := 0
	for caminho in fases:
		if configuracao.get_value("ouros", caminho.get_file().get_basename(), false):
			contagem += 1
	return contagem


func vibrar(fraca := 0.25, forte := 0.45, duracao := 0.08) -> void:
	for dispositivo in Input.get_connected_joypads():
		Input.start_joy_vibration(dispositivo, fraca, forte, duracao)


func _criar_controles() -> void:
	# Direções: setas / WASD / D-Pad / Analógico esquerdo (deadzone 0.25)
	_acao("esquerda", [KEY_LEFT, KEY_A], [JOY_BUTTON_DPAD_LEFT], [[JOY_AXIS_LEFT_X, -1.0]], 0.25)
	_acao("direita", [KEY_RIGHT, KEY_D], [JOY_BUTTON_DPAD_RIGHT], [[JOY_AXIS_LEFT_X, 1.0]], 0.25)
	_acao("cima", [KEY_UP, KEY_W], [JOY_BUTTON_DPAD_UP], [[JOY_AXIS_LEFT_Y, -1.0]], 0.25)
	_acao("baixo", [KEY_DOWN, KEY_S], [JOY_BUTTON_DPAD_DOWN], [[JOY_AXIS_LEFT_Y, 1.0]], 0.25)

	# Padrão Nintendo (8BitDo SN30 Pro / Pro 2 / Ultimate / Switch):
	# No SDL/Godot os nomes são posicionais: A=baixo(B Nintendo), B=direita(A Nintendo),
	# X=esquerda(Y Nintendo), Y=cima(X Nintendo).
	# Sem botão de agarrar: parede é automática no estilo Super Meat Boy!
	for entrada: Array in ACOES_REMAPEAVEIS:
		var nome_acao: String = entrada[0]
		_acao(
			nome_acao,
			PADROES_TECLADO[nome_acao],
			PADROES_CONTROLE_BOTOES[nome_acao],
			PADROES_CONTROLE_EIXOS[nome_acao],
			float(ZONAS_MORTAS.get(nome_acao, 0.25))
		)

	_acao("pausar", [KEY_ESCAPE, KEY_P], [JOY_BUTTON_START], [], 0.25)
	_acao("voltar_menu", [KEY_ESCAPE, KEY_BACKSPACE], [JOY_BUTTON_BACK], [], 0.25)
	# Troca rápida de idioma
	_acao("idioma", [KEY_TAB], [JOY_BUTTON_BACK], [], 0.25)
	_acao(
		"confirmar",
		[KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_C, KEY_Z],
		[JOY_BUTTON_START, JOY_BUTTON_B, JOY_BUTTON_A],
		[],
		0.25
	)
	_acao("tela_cheia", [KEY_F11], [], [], 0.25)


func _unhandled_input(evento: InputEvent) -> void:
	if capturando_entrada:
		return
	if evento.is_action_pressed("tela_cheia"):
		alternar_tela_cheia()


func _acao(nome: String, teclas: Array, botoes: Array, eixos: Array, zona_morta := 0.25) -> void:
	if InputMap.has_action(nome):
		return
	InputMap.add_action(nome, zona_morta)
	for tecla in teclas:
		var evento_tecla := InputEventKey.new()
		evento_tecla.physical_keycode = tecla
		InputMap.action_add_event(nome, evento_tecla)
	for botao in botoes:
		var evento_botao := InputEventJoypadButton.new()
		evento_botao.button_index = botao
		InputMap.action_add_event(nome, evento_botao)
	for eixo in eixos:
		var evento_eixo := InputEventJoypadMotion.new()
		evento_eixo.axis = eixo[0]
		evento_eixo.axis_value = eixo[1]
		InputMap.action_add_event(nome, evento_eixo)
