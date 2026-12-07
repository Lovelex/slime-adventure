extends Node
## Autoload: controles (teclado + qualquer controle, com as dicas nas letras de Xbox, Nintendo
## ou PlayStation), opções salvas (volume, tela cheia, idioma e remapeamento de botões), lista de
## fases e troca de fase.
## As fases são todas as cenas .tscn em res://fases/, em ordem alfabética
## (01_..., 02_..., ...). Para criar uma fase nova basta duplicar uma cena lá.

## Família do controle em uso, para as dicas mostrarem as letras certas. Os botões são lidos pela
## posição (o de baixo pula em todos); só o nome muda. Sem reconhecer, vale Xbox.
enum FamiliaControle { XBOX, NINTENDO, PLAYSTATION }

const VERSAO_MEDALHAS := 2  ## ver _migrar_medalhas
const PASTA_FASES := "res://fases/"
const CENA_FIM := "res://cenas/fim.tscn"
const CENA_AGRADECIMENTOS := "res://cenas/agradecimentos.tscn"
const CENA_PIXEL_PERDIDO := "res://cenas/pixel_perdido.tscn"

const VOLUME_PASSOS_MAXIMO := 10
const FABRICANTE_SONY := 0x054C
const FABRICANTE_NINTENDO := 0x057E
const FABRICANTE_8BITDO := 0x2DC8  ## modo Switch/DInput com letras da Nintendo
## Rótulos por família: baixo, direita, esquerda, cima, ombros, gatilhos, select/start, sticks
const ROTULOS_CONTROLE := {
	FamiliaControle.XBOX: ["A", "B", "X", "Y", "LB", "RB", "LT", "RT", "VIEW", "MENU", "LS", "RS"],
	FamiliaControle.NINTENDO:
	["B", "A", "Y", "X", "L", "R", "ZL", "ZR", "SELECT", "START", "L3", "R3"],
	FamiliaControle.PLAYSTATION:
	["✕", "○", "□", "△", "L1", "R1", "L2", "R2", "SHARE", "OPTIONS", "L3", "R3"],
}
const VOLUME_PASSOS_PADRAO := 8
const ROTULOS_AUTOMATICO := -1  ## letras do controle seguem a detecção

## Ações que o jogador pode remapear na tela de Opções > Controles
const ACOES_REMAPEAVEIS := [
	["pulo", "PULO"],
	["correr", "CORRER"],
	["atravessar", "ATRAVESSAR"],
	["reiniciar_run", "REINICIAR RUN"],
	["olhar", "OLHAR O MAPA"],
]

const PADROES_TECLADO := {
	"pulo": [KEY_C, KEY_Z, KEY_SPACE, KEY_K],
	"correr": [KEY_SHIFT, KEY_J],
	"atravessar": [KEY_X, KEY_L],
	"reiniciar_run": [KEY_R],
	"olhar": [KEY_Q],
}

const PADROES_CONTROLE_BOTOES := {
	"pulo": [JOY_BUTTON_A],
	"correr": [JOY_BUTTON_X],
	# O primeiro é o principal (o que aparece nas dicas e nas placas): o ombro R
	"atravessar": [JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_Y],
	"reiniciar_run": [JOY_BUTTON_BACK],
	"olhar": [JOY_BUTTON_RIGHT_STICK],
}

const PADROES_CONTROLE_EIXOS := {
	"pulo": [],
	"correr": [[JOY_AXIS_TRIGGER_RIGHT, 1.0], [JOY_AXIS_TRIGGER_LEFT, 1.0]],
	"atravessar": [],
	"reiniciar_run": [],
	"olhar": [],
}

const ZONAS_MORTAS := {
	"pulo": 0.25,
	"correr": 0.35,
	"atravessar": 0.25,
	"reiniciar_run": 0.25,
	"olhar": 0.25,
}

## Seções do save apagadas por "ZERAR" no painel de conquistas (idioma, controles, volume e debug
## ficam)
const SECOES_DE_PROGRESSO := ["conquistas", "medalhas", "tempos", "pixels_perdidos"]

var fases: PackedStringArray = []
## os testes trocam por outro arquivo para não mexer no save do jogador
var arquivo_config := "user://config.cfg"
var som_interface: SomInterface
var som_jogo: SomJogo  ## efeitos da gameplay (scripts/som_jogo.gd)
## verdadeiro enquanto o jogador aperta um botão novo na tela de Controles
var capturando_entrada := false
## Último dispositivo usado: as dicas de tela mostram só as teclas dele (teclado/mouse ou controle)
var usando_controle := false
## Letras que as dicas mostram: a escolhida nas Opções ou, no automático, a do último controle
## usado (ou conectado ao abrir)
var familia_controle := FamiliaControle.XBOX
var rotulos_escolhidos := ROTULOS_AUTOMATICO  ## FamiliaControle ou ROTULOS_AUTOMATICO
## Aparelho de controle que as ações aceitam (-1 = qualquer um). tools/teste.gd troca para um
## que não existe, para um controle de verdade conectado não mexer na slime no meio dos testes.
var aparelho_dos_controles := -1

## Modo Debug: existe só em builds de desenvolvimento (OS.is_debug_build()); na build de lançamento
## todas as opções ficam indisponíveis e o botão nem aparece nos menus.
## debug_forcado: -1 = automático (OS.is_debug_build()),
## 0 = força lançamento, 1 = força dev (para testes).
var debug_forcado := -1
var debug_massa_infinita := false
var debug_vidas_infinitas := false
var debug_trancar_relogio := false
var debug_liberar_fases := false
var debug_slime_dourada := false  ## veste a Slime Dourada sem ter as conquistas
## Para onde a tela de agradecimentos vai quando o jogador sai dela
var destino_depois_agradecimentos := "res://cenas/inicio.tscn"

var _familia_detectada := FamiliaControle.XBOX

var _aviso_conquista: Node2D  # plaquinha de conquista (fica numa CanvasLayer acima de tudo)
var _volume_passos := VOLUME_PASSOS_PADRAO
var _tela_cheia := false
var _teclas_personalizadas := {}  # acao -> physical_keycode (int)
var _controles_personalizados := {}  # acao -> {tipo: "botao"|"eixo", codigo: int}


func _ready() -> void:
	Idioma.registrar()
	var configuracao := ConfigFile.new()
	configuracao.load(arquivo_config)
	_migrar_medalhas(configuracao)
	TranslationServer.set_locale(configuracao.get_value("jogo", "idioma", Idioma.CODIGO_INGLES))
	_volume_passos = clampi(
		int(configuracao.get_value("jogo", "volume", VOLUME_PASSOS_PADRAO)), 0, VOLUME_PASSOS_MAXIMO
	)
	_aplicar_volume()
	_tela_cheia = bool(configuracao.get_value("jogo", "tela_cheia", false))
	if _tela_cheia and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_criar_controles()
	_carregar_controles_personalizados(configuracao)
	if debug_disponivel():
		_carregar_debug(configuracao)
	usando_controle = not Input.get_connected_joypads().is_empty()
	if usando_controle:
		_familia_detectada = familia_do_aparelho(Input.get_connected_joypads()[0])
	rotulos_escolhidos = int(configuracao.get_value("jogo", "rotulos_controle", ROTULOS_AUTOMATICO))
	if not ROTULOS_CONTROLE.has(rotulos_escolhidos):
		rotulos_escolhidos = ROTULOS_AUTOMATICO
	_aplicar_rotulos()
	# window_input chega antes de qualquer nó tratar o evento (as telas marcam como tratado)
	get_window().window_input.connect(_detectar_dispositivo)
	# O controle costuma conectar um instante depois de abrir: as letras seguem quem chegou
	Input.joy_connection_changed.connect(_controle_conectado)
	_listar_fases()
	atualizar_slime_real()
	if OS.has_feature("web"):
		get_window().size_changed.connect(_ajustar_escala_na_web)
		_ajustar_escala_na_web()

	som_interface = SomInterface.new()
	add_child(som_interface)
	som_jogo = SomJogo.new()
	add_child(som_jogo)

	# Aviso de conquista vive aqui no autoload: aparece
	# por cima de qualquer cena e sobrevive à troca
	var camada_avisos := CanvasLayer.new()
	camada_avisos.layer = 100
	add_child(camada_avisos)
	_aviso_conquista = load("res://scripts/aviso_conquista.gd").new()
	camada_avisos.add_child(_aviso_conquista)


## No navegador o canvas pode vir 1 px menor que o múltiplo exato (iframe do itch.io), e a escala
## inteira cairia para 1x com faixas pretas enormes. Perto de um múltiplo inteiro usa ele (pixels
## iguais); longe, amplia fracionado para preencher a tela.
func _ajustar_escala_na_web() -> void:
	var tamanho := Vector2(get_window().size)
	var tamanho_jogo := Vector2(get_window().content_scale_size)
	if tamanho_jogo.x <= 0.0 or tamanho_jogo.y <= 0.0:
		return
	var fator := minf(tamanho.x / tamanho_jogo.x, tamanho.y / tamanho_jogo.y)
	var perto_do_inteiro := fator >= 1.0 and fator - floorf(fator) < 0.08
	get_window().content_scale_stretch = (
		Window.CONTENT_SCALE_STRETCH_INTEGER
		if perto_do_inteiro
		else Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	)


func _listar_fases() -> void:
	fases.clear()
	for arquivo in ResourceLoader.list_directory(PASTA_FASES):
		if arquivo.ends_with(".tscn"):
			fases.append(PASTA_FASES + arquivo)
	fases.sort()


## Título "N. NOME" traduzido: N é a posição na lista (ordem dos arquivos em fases/, pelo prefixo
## 01_, 02_, ...) e NOME o nome_fase da raiz da cena, lido sem instanciar; sem nome, o do arquivo
func titulo_da_fase(indice: int) -> String:
	return "%d. %s" % [indice + 1, tr(nome_da_fase(indice))]


## Nome da fase sem número (nome_fase da raiz da cena),
## lido sem instanciar a fase; sem nome, o do arquivo
func nome_da_fase(indice: int) -> String:
	var cena := load(fases[indice]) as PackedScene
	if cena:
		var estado := cena.get_state()
		for propriedade in estado.get_node_property_count(0):
			if estado.get_node_property_name(0, propriedade) == "nome_fase":
				return str(estado.get_node_property_value(0, propriedade))
	return fases[indice].get_file().get_basename().to_upper()


func ir_para(indice: int) -> void:
	var destino := CENA_FIM if indice < 0 or indice >= fases.size() else String(fases[indice])
	if abrir_agradecimentos_pendentes(destino):
		return
	get_tree().change_scene_to_file.call_deferred(destino)


func proxima_fase() -> void:
	var atual := get_tree().current_scene.scene_file_path
	ir_para(fases.find(atual) + 1)


# --- Opções: idioma, volume e tela cheia --------------------------------------
func alternar_idioma() -> void:
	# Inglês <-> português; fica salvo para a próxima vez
	var novo := (
		Idioma.CODIGO_PORTUGUES
		if TranslationServer.get_locale().begins_with("en")
		else Idioma.CODIGO_INGLES
	)
	TranslationServer.set_locale(novo)
	var configuracao := ConfigFile.new()
	configuracao.load(arquivo_config)
	configuracao.set_value("jogo", "idioma", novo)
	configuracao.save(arquivo_config)


## Passa as letras do controle para a próxima opção (automático -> Xbox -> Nintendo ->
## PlayStation -> automático, ou para trás com sentido -1) e salva
func alternar_rotulos_controle(sentido := 1) -> void:
	var opcoes := [ROTULOS_AUTOMATICO] + ROTULOS_CONTROLE.keys()
	var atual := opcoes.find(rotulos_escolhidos)
	rotulos_escolhidos = opcoes[posmod(atual + sentido, opcoes.size())]
	_aplicar_rotulos()
	var configuracao := ConfigFile.new()
	configuracao.load(arquivo_config)
	configuracao.set_value("jogo", "rotulos_controle", rotulos_escolhidos)
	configuracao.save(arquivo_config)


func _controle_conectado(aparelho: int, conectado: bool) -> void:
	if conectado:
		_familia_detectada = familia_do_aparelho(aparelho)
		_aplicar_rotulos()


func _aplicar_rotulos() -> void:
	familia_controle = (
		_familia_detectada if rotulos_escolhidos == ROTULOS_AUTOMATICO else rotulos_escolhidos
	)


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
		AudioServer.set_bus_volume_db(
			indice_mestre, linear_to_db(float(_volume_passos) / float(VOLUME_PASSOS_MAXIMO))
		)


func esta_tela_cheia() -> bool:
	if DisplayServer.get_name() != "headless":
		_tela_cheia = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	return _tela_cheia


func definir_tela_cheia(ativada: bool) -> void:
	_tela_cheia = ativada
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if ativada else DisplayServer.WINDOW_MODE_WINDOWED
		)
	var configuracao := ConfigFile.new()
	configuracao.load(arquivo_config)
	configuracao.set_value("jogo", "tela_cheia", _tela_cheia)
	configuracao.save(arquivo_config)


func alternar_tela_cheia() -> void:
	definir_tela_cheia(not esta_tela_cheia())


# --- Remapeamento de controles (teclado e controle) ------------------------------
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
		configuracao.set_value(
			"controles_controle", nome_acao, _controles_personalizados[nome_acao]
		)
	configuracao.save(arquivo_config)


func _reconstruir_acao_remapeavel(nome_acao: String) -> void:
	if not InputMap.has_action(nome_acao):
		InputMap.add_action(nome_acao, float(ZONAS_MORTAS.get(nome_acao, 0.25)))
	else:
		InputMap.action_erase_events(nome_acao)

	var teclas: Array = (
		[_teclas_personalizadas[nome_acao]]
		if _teclas_personalizadas.has(nome_acao)
		else PADROES_TECLADO[nome_acao]
	)
	for tecla in teclas:
		var evento_tecla := InputEventKey.new()
		evento_tecla.physical_keycode = tecla
		InputMap.action_add_event(nome_acao, evento_tecla)

	if _controles_personalizados.has(nome_acao):
		var dados: Dictionary = _controles_personalizados[nome_acao]
		if dados["tipo"] == "eixo":
			var evento_eixo := InputEventJoypadMotion.new()
			evento_eixo.device = aparelho_dos_controles
			evento_eixo.axis = int(dados["codigo"]) as JoyAxis
			evento_eixo.axis_value = 1.0
			InputMap.action_add_event(nome_acao, evento_eixo)
		else:
			var evento_botao := InputEventJoypadButton.new()
			evento_botao.device = aparelho_dos_controles
			evento_botao.button_index = int(dados["codigo"]) as JoyButton
			InputMap.action_add_event(nome_acao, evento_botao)
	else:
		for botao in PADROES_CONTROLE_BOTOES[nome_acao]:
			var evento_botao := InputEventJoypadButton.new()
			evento_botao.device = aparelho_dos_controles
			evento_botao.button_index = botao
			InputMap.action_add_event(nome_acao, evento_botao)
		for eixo in PADROES_CONTROLE_EIXOS[nome_acao]:
			var evento_eixo := InputEventJoypadMotion.new()
			evento_eixo.device = aparelho_dos_controles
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


func _detectar_dispositivo(evento: InputEvent) -> void:
	if (
		(evento is InputEventJoypadButton and evento.pressed)
		or (evento is InputEventJoypadMotion and absf(evento.axis_value) > 0.5)
	):
		usando_controle = true
		_familia_detectada = familia_do_aparelho(evento.device)
		_aplicar_rotulos()
	elif (
		(evento is InputEventKey and evento.pressed)
		or (evento is InputEventMouseButton and evento.pressed)
	):
		usando_controle = false


## Rótulo da tecla ou botão de uma dica de tela, só do dispositivo em uso. `nome` é uma ação
## remapeável (pulo, correr, atravessar, reiniciar_run) ou um comando de menu (navegar, ajustar,
## confirmar, voltar).
func rotulo_dica(nome: String) -> String:
	match nome:
		"navegar":
			return "D-PAD" if usando_controle else tr("SETAS")
		"ajustar":
			return "D-PAD" if usando_controle else "< >"
		"confirmar":
			return (
				nome_botao_controle("botao", JOY_BUTTON_A, familia_controle)
				if usando_controle
				else nome_tecla(KEY_ENTER)
			)
		"voltar":
			return (
				nome_botao_controle("botao", JOY_BUTTON_Y, familia_controle)
				if usando_controle
				else nome_tecla(KEY_ESCAPE)
			)
		"cancelar_captura":
			return (
				nome_botao_controle("botao", JOY_BUTTON_START, familia_controle)
				if usando_controle
				else nome_tecla(KEY_ESCAPE)
			)
		"mover":
			return (
				tr("D-PAD / ANALÓGICO ESQ.   CÂMERA: ANALÓGICO DIR.")
				if usando_controle
				else tr("SETAS / WASD")
			)
	return rotulo_controle_acao(nome) if usando_controle else rotulo_tecla_acao(nome)


func rotulo_tecla_acao(nome_acao: String) -> String:
	return nome_tecla(obter_tecla_principal(nome_acao))


func rotulo_controle_acao(nome_acao: String) -> String:
	var controle := obter_controle_principal(nome_acao)
	return nome_botao_controle(controle["tipo"], int(controle["codigo"]), familia_controle)


static func nome_tecla(codigo_tecla: int) -> String:
	match codigo_tecla:
		KEY_SPACE:
			return "SPACE"
		KEY_SHIFT:
			return "SHIFT"
		KEY_CTRL:
			return "CTRL"
		KEY_ALT:
			return "ALT"
		KEY_ENTER, KEY_KP_ENTER:
			return "ENTER"
		KEY_TAB:
			return "TAB"
		KEY_BACKSPACE:
			return "BKSP"
		KEY_ESCAPE:
			return "ESC"
		KEY_UP:
			return "UP"
		KEY_DOWN:
			return "DOWN"
		KEY_LEFT:
			return "LEFT"
		KEY_RIGHT:
			return "RIGHT"
	var texto := OS.get_keycode_string(codigo_tecla).to_upper()
	if texto.length() > 6:
		texto = texto.substr(0, 6)
	return texto if not texto.is_empty() else "?"


## Nome do botão/eixo na família do controle (Xbox se não informada)
static func nome_botao_controle(
	tipo: String, codigo: int, familia := FamiliaControle.XBOX
) -> String:
	var rotulos: Array = ROTULOS_CONTROLE[familia]
	if tipo == "eixo":
		match codigo:
			JOY_AXIS_TRIGGER_LEFT:
				return rotulos[6]
			JOY_AXIS_TRIGGER_RIGHT:
				return rotulos[7]
		return "AXIS"
	match codigo:
		JOY_BUTTON_A:
			return rotulos[0]
		JOY_BUTTON_B:
			return rotulos[1]
		JOY_BUTTON_X:
			return rotulos[2]
		JOY_BUTTON_Y:
			return rotulos[3]
		JOY_BUTTON_LEFT_SHOULDER:
			return rotulos[4]
		JOY_BUTTON_RIGHT_SHOULDER:
			return rotulos[5]
		JOY_BUTTON_BACK:
			return rotulos[8]
		JOY_BUTTON_START:
			return rotulos[9]
		JOY_BUTTON_LEFT_STICK:
			return rotulos[10]
		JOY_BUTTON_RIGHT_STICK:
			return rotulos[11]
		JOY_BUTTON_DPAD_UP:
			return "D-UP"
		JOY_BUTTON_DPAD_DOWN:
			return "D-DOWN"
		JOY_BUTTON_DPAD_LEFT:
			return "D-LEFT"
		JOY_BUTTON_DPAD_RIGHT:
			return "D-RIGHT"
	return "BTN%d" % codigo


func familia_do_aparelho(aparelho: int) -> FamiliaControle:
	var informacoes := Input.get_joy_info(aparelho)
	return familia_do_controle(
		Input.get_joy_name(aparelho) + " " + str(informacoes.get("raw_name", "")),
		int(informacoes.get("vendor_id", 0))
	)


## Família pelo nome e pelo fabricante (USB vendor id) que o sistema informa. 8BitDo vale Nintendo,
## menos no modo XInput, quando ele se apresenta como controle de Xbox.
static func familia_do_controle(nome: String, fabricante: int) -> FamiliaControle:
	var minusculo := nome.to_lower()
	if fabricante == FABRICANTE_SONY:
		return FamiliaControle.PLAYSTATION
	for marca in ["playstation", "dualshock", "dualsense", "ps3", "ps4", "ps5", "sony"]:
		if minusculo.contains(marca):
			return FamiliaControle.PLAYSTATION
	if minusculo.contains("xbox") or minusculo.contains("x-box") or minusculo.contains("xinput"):
		return FamiliaControle.XBOX
	if fabricante in [FABRICANTE_NINTENDO, FABRICANTE_8BITDO]:
		return FamiliaControle.NINTENDO
	for marca in ["nintendo", "switch", "pro controller", "joy-con", "8bitdo"]:
		if minusculo.contains(marca):
			return FamiliaControle.NINTENDO
	return FamiliaControle.XBOX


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
		if fase_tem_pixel_perdido(caminho):
			contagem.y += 1
			if tem_pixel_perdido(caminho):
				contagem.x += 1
	return contagem


func fase_tem_pixel_perdido(caminho_fase: String) -> bool:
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
	if contar_conquistas().x >= Conquistas.LISTA.size():
		# Última conquista: liga a Slime Real e a tela de
		# agradecimentos abre na próxima troca de tela
		configuracao.set_value("extras", "agradecimentos_pendentes", true)
		configuracao.save(arquivo_config)
		atualizar_slime_real()
	if _aviso_conquista:
		_aviso_conquista.mostrar(identificador)
	if som_interface:
		som_interface.tocar_conquista()
	vibrar(0.20, 0.35, 0.12)


func tem_conquista(identificador: String) -> bool:
	var configuracao := ConfigFile.new()
	configuracao.load(arquivo_config)
	return configuracao.get_value("conquistas", identificador, false)


# --- Slime Real e agradecimentos (recompensa por todas as conquistas) ----------
## Recomeço do zero (painel de conquistas > ZERAR, com confirmação): apaga conquistas, medalhas,
## tempos e Pixels Prismáticos (SECOES_DE_PROGRESSO). A Slime Dourada volta a ficar trancada e a
## lista de fases volta a liberar só a fase 1; idioma, controles e volume ficam.
func zerar_progresso() -> void:
	var configuracao := ConfigFile.new()
	configuracao.load(arquivo_config)
	for secao in SECOES_DE_PROGRESSO:
		if configuracao.has_section(secao):
			configuracao.erase_section(secao)
	if configuracao.has_section_key("extras", "agradecimentos_pendentes"):
		configuracao.erase_section_key("extras", "agradecimentos_pendentes")
	configuracao.save(arquivo_config)
	atualizar_slime_real()


func slime_real_desbloqueada() -> bool:
	return contar_conquistas().x >= Conquistas.LISTA.size()


## Ligada por padrão assim que desbloqueia; o jogador pode desligar no painel de conquistas
func slime_real_ligada() -> bool:
	var configuracao := ConfigFile.new()
	configuracao.load(arquivo_config)
	if debug_disponivel() and debug_slime_dourada:
		return true
	return slime_real_desbloqueada() and bool(configuracao.get_value("extras", "slime_real", true))


func definir_slime_real(ligada: bool) -> void:
	var configuracao := ConfigFile.new()
	configuracao.load(arquivo_config)
	configuracao.set_value("extras", "slime_real", ligada)
	configuracao.save(arquivo_config)
	atualizar_slime_real()


func atualizar_slime_real() -> void:
	SlimeReal.ativa = slime_real_ligada()


## Se a última conquista acabou de sair, mostra os agradecimentos antes de ir para `destino`
## (uma vez só). Retorna true se trocou de cena.
func abrir_agradecimentos_pendentes(destino: String) -> bool:
	var configuracao := ConfigFile.new()
	configuracao.load(arquivo_config)
	if not configuracao.get_value("extras", "agradecimentos_pendentes", false):
		return false
	configuracao.set_value("extras", "agradecimentos_pendentes", false)
	configuracao.save(arquivo_config)
	abrir_agradecimentos(destino)
	return true


## Debug: abre a tela final da jornada ou a dos agradecimentos de onde estiver (até pausado numa
## fase); dos agradecimentos volta para a cena em que estava
func abrir_tela_debug(cena: String) -> void:
	get_tree().paused = false
	if cena == CENA_AGRADECIMENTOS:
		abrir_agradecimentos(get_tree().current_scene.scene_file_path)
		return
	get_tree().change_scene_to_file.call_deferred(cena)


func abrir_agradecimentos(destino: String) -> void:
	destino_depois_agradecimentos = destino
	get_tree().change_scene_to_file.call_deferred(CENA_AGRADECIMENTOS)


## Vector2i(desbloqueadas, total)
func contar_conquistas() -> Vector2i:
	var contagem := Vector2i(0, Conquistas.LISTA.size())
	for conquista: Array in Conquistas.LISTA:
		if tem_conquista(conquista[0]):
			contagem.x += 1
	return contagem


## Guarda a melhor medalha da fase (só prata ou melhor, que é o que vence a fase), em [medalhas]
## Melhor tempo de run da fase, em [tempos]: um sem o Pixel Prismático e outro trazendo ele
func marcar_tempo(caminho_fase: String, tempo: float, com_pixel: bool) -> void:
	if tempo >= melhor_tempo(caminho_fase, com_pixel):
		return
	var configuracao := ConfigFile.new()
	configuracao.load(arquivo_config)
	configuracao.set_value("tempos", _chave_tempo(caminho_fase, com_pixel), snappedf(tempo, 0.01))
	configuracao.save(arquivo_config)


## Melhor tempo salvo (INF se ainda não tem)
func melhor_tempo(caminho_fase: String, com_pixel: bool) -> float:
	var configuracao := ConfigFile.new()
	configuracao.load(arquivo_config)
	return float(configuracao.get_value("tempos", _chave_tempo(caminho_fase, com_pixel), INF))


func _chave_tempo(caminho_fase: String, com_pixel: bool) -> String:
	return caminho_fase.get_file().get_basename() + ("_com_pixel" if com_pixel else "")


func marcar_medalha(caminho_fase: String, medalha: int) -> void:
	if medalha > Fase.MEDALHA_PARA_PASSAR:
		return
	var melhor := melhor_medalha(caminho_fase)
	if melhor >= 0 and melhor <= medalha:
		return
	var configuracao := ConfigFile.new()
	configuracao.load(arquivo_config)
	configuracao.set_value("jogo", "versao_medalhas", VERSAO_MEDALHAS)
	configuracao.set_value("medalhas", caminho_fase.get_file().get_basename(), medalha)
	configuracao.save(arquivo_config)


func marcar_ouro(caminho_fase: String) -> void:
	marcar_medalha(caminho_fase, Fase.Medalha.OURO)


## Melhor medalha já tirada na fase (Fase.Medalha), ou -1 se ainda não venceu.
## Saves antigos só tinham [ouros]: valem como ouro.
func melhor_medalha(caminho_fase: String) -> int:
	var configuracao := ConfigFile.new()
	configuracao.load(arquivo_config)
	var nome_fase := caminho_fase.get_file().get_basename()
	if configuracao.has_section_key("medalhas", nome_fase):
		var medalha := int(configuracao.get_value("medalhas", nome_fase))
		# passagem fechada (bronze de saves antigos) não vence
		return medalha if medalha <= Fase.MEDALHA_PARA_PASSAR else -1
	if configuracao.get_value("ouros", nome_fase, false):
		return Fase.Medalha.OURO
	return -1


## Quantas fases (das que existem hoje) têm cada melhor
## medalha: {PIXEL_PERFEITO: n, OURO: n, PRATA: n}
func contar_medalhas() -> Dictionary:
	var contagem := {Fase.Medalha.PIXEL_PERFEITO: 0, Fase.Medalha.OURO: 0, Fase.Medalha.PRATA: 0}
	for caminho in fases:
		var medalha := melhor_medalha(caminho)
		if contagem.has(medalha):
			contagem[medalha] += 1
	return contagem


## Quantas fases (das que existem hoje) já tiveram ouro (Pixel Perfeito também conta)
func contar_ouros() -> int:
	var contagem := contar_medalhas()
	return contagem[Fase.Medalha.PIXEL_PERFEITO] + contagem[Fase.Medalha.OURO]


## [medalhas] guarda o número de Fase.Medalha. Versão 1 (sem versao_medalhas) não tinha o Pixel
## Perfeito na frente: ouro era 0 e prata 1. Ao abrir um save desses, empurra tudo uma posição; e
## fase com o pixel já coletado era ouro com ele (só dava para levar com ouro): vira Pixel Perfeito.
func _migrar_medalhas(configuracao: ConfigFile) -> void:
	if not configuracao.has_section("medalhas"):
		return
	if int(configuracao.get_value("jogo", "versao_medalhas", 1)) >= VERSAO_MEDALHAS:
		return
	for nome_fase in configuracao.get_section_keys("medalhas"):
		var medalha := int(configuracao.get_value("medalhas", nome_fase)) + 1
		if (
			medalha == Fase.Medalha.OURO
			and configuracao.get_value("pixels_perdidos", nome_fase, false)
		):
			medalha = Fase.Medalha.PIXEL_PERFEITO
		configuracao.set_value("medalhas", nome_fase, medalha)
	configuracao.set_value("jogo", "versao_medalhas", VERSAO_MEDALHAS)
	configuracao.save(arquivo_config)


## Quantas fases (das que existem hoje) já foram vencidas (prata ou melhor)
func contar_fases_vencidas() -> int:
	var total := 0
	for quantidade: int in contar_medalhas().values():
		total += quantidade
	return total


## Olhar o mapa: para onde o jogador está empurrando a câmera agora. Segurando Olhar (Q / R3), as
## direções de andar movem a câmera; o analógico direito
## move sempre. Vector2.ZERO = não está olhando.
func vetor_olhar() -> Vector2:
	var vetor := Input.get_vector(
		"camera_esquerda", "camera_direita", "camera_cima", "camera_baixo", 0.3
	)
	if Input.is_action_pressed("olhar"):
		vetor += Input.get_vector("esquerda", "direita", "cima", "baixo", 0.25)
	return vetor.limit_length(1.0)


func vibrar(fraca := 0.25, forte := 0.45, duracao := 0.08) -> void:
	if OS.has_feature("web"):
		# No navegador o Godot não implementa vibração de controle (start_joy_vibration não faz
		# nada): vai direto na API de Gamepad (Chrome e Edge; no Firefox fica sem vibrar)
		JavaScriptBridge.eval(codigo_vibracao_web(fraca, forte, duracao))
		return
	for dispositivo in Input.get_connected_joypads():
		Input.start_joy_vibration(dispositivo, fraca, forte, duracao)


## JavaScript que vibra todos os controles conectados no navegador (vibrationActuator "dual-rumble")
static func codigo_vibracao_web(fraca: float, forte: float, duracao: float) -> String:
	return (
		(
			"(function(){var controles=navigator.getGamepads?navigator.getGamepads():[];"
			+ "for(var i=0;i<controles.length;i++){var controle=controles[i];"
			+ "if(controle&&controle.vibrationActuator&&controle.vibrationActuator.playEffect){"
			+ 'controle.vibrationActuator.playEffect("dual-rumble",{duration:%d,'
			+ "weakMagnitude:%.3f,strongMagnitude:%.3f}).catch(function(){});}}})();"
		)
		% [roundi(duracao * 1000.0), clampf(fraca, 0.0, 1.0), clampf(forte, 0.0, 1.0)]
	)


# --- Modo Debug (só em builds de desenvolvimento) ----------------------------
func debug_disponivel() -> bool:
	if debug_forcado >= 0:
		return debug_forcado > 0
	return OS.is_debug_build()


func debug_massa_infinita_ativa() -> bool:
	return debug_disponivel() and debug_massa_infinita


func debug_vidas_infinitas_ativas() -> bool:
	return debug_disponivel() and debug_vidas_infinitas


func debug_relogio_trancado() -> bool:
	return debug_disponivel() and debug_trancar_relogio


func debug_fases_liberadas() -> bool:
	return debug_disponivel() and debug_liberar_fases


## Qualquer auxílio de jogabilidade ativo (bloqueia gravar medalhas, tempos e conquistas no save)
func debug_ativo() -> bool:
	return (
		debug_massa_infinita_ativa() or debug_vidas_infinitas_ativas() or debug_relogio_trancado()
	)


## Quantas opções do painel Debug estão ligadas agora (para o distintivo no menu)
func contar_opcoes_debug_ativas() -> int:
	if not debug_disponivel():
		return 0
	var total := 0
	for ligada: bool in [
		debug_massa_infinita,
		debug_vidas_infinitas,
		debug_trancar_relogio,
		debug_liberar_fases,
		debug_slime_dourada,
	]:
		if ligada:
			total += 1
	return total


func obter_debug(chave: String) -> bool:
	if not debug_disponivel():
		return false
	match chave:
		"massa_infinita":
			return debug_massa_infinita
		"vidas_infinitas":
			return debug_vidas_infinitas
		"trancar_relogio":
			return debug_trancar_relogio
		"liberar_fases":
			return debug_liberar_fases
		"slime_dourada":
			return debug_slime_dourada
	return false


func alternar_debug(chave: String) -> void:
	if not debug_disponivel():
		return
	match chave:
		"massa_infinita":
			debug_massa_infinita = not debug_massa_infinita
		"vidas_infinitas":
			debug_vidas_infinitas = not debug_vidas_infinitas
		"trancar_relogio":
			debug_trancar_relogio = not debug_trancar_relogio
		"liberar_fases":
			debug_liberar_fases = not debug_liberar_fases
		"slime_dourada":
			debug_slime_dourada = not debug_slime_dourada
	_salvar_debug()
	atualizar_slime_real()


func desligar_todo_debug() -> void:
	debug_massa_infinita = false
	debug_vidas_infinitas = false
	debug_trancar_relogio = false
	debug_liberar_fases = false
	debug_slime_dourada = false
	_salvar_debug()
	atualizar_slime_real()


func _carregar_debug(configuracao: ConfigFile) -> void:
	debug_massa_infinita = bool(configuracao.get_value("debug", "massa_infinita", false))
	debug_vidas_infinitas = bool(configuracao.get_value("debug", "vidas_infinitas", false))
	debug_trancar_relogio = bool(configuracao.get_value("debug", "trancar_relogio", false))
	debug_liberar_fases = bool(configuracao.get_value("debug", "liberar_fases", false))
	debug_slime_dourada = bool(configuracao.get_value("debug", "slime_dourada", false))


func _salvar_debug() -> void:
	if not debug_disponivel():
		return
	var configuracao := ConfigFile.new()
	configuracao.load(arquivo_config)
	configuracao.set_value("debug", "massa_infinita", debug_massa_infinita)
	configuracao.set_value("debug", "vidas_infinitas", debug_vidas_infinitas)
	configuracao.set_value("debug", "trancar_relogio", debug_trancar_relogio)
	configuracao.set_value("debug", "liberar_fases", debug_liberar_fases)
	configuracao.set_value("debug", "slime_dourada", debug_slime_dourada)
	configuracao.save(arquivo_config)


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

	# Analógico direito move a câmera direto (Olhar o mapa), sem precisar segurar nada
	_acao("camera_esquerda", [], [], [[JOY_AXIS_RIGHT_X, -1.0]], 0.3)
	_acao("camera_direita", [], [], [[JOY_AXIS_RIGHT_X, 1.0]], 0.3)
	_acao("camera_cima", [], [], [[JOY_AXIS_RIGHT_Y, -1.0]], 0.3)
	_acao("camera_baixo", [], [], [[JOY_AXIS_RIGHT_Y, 1.0]], 0.3)

	# Menus no controle (letras Nintendo): B (baixo) seleciona, X (cima) volta uma etapa, Start
	# só pausa/despausa; A (direita) e Select não fazem nada nos menus
	_acao("pausar", [KEY_ESCAPE, KEY_P], [JOY_BUTTON_START], [], 0.25)
	_acao("voltar_menu", [KEY_ESCAPE, KEY_BACKSPACE], [JOY_BUTTON_Y], [], 0.25)
	# Troca rápida de idioma (só teclado)
	_acao("idioma", [KEY_TAB], [], [], 0.25)
	_acao("confirmar", [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_C, KEY_Z], [JOY_BUTTON_A], [], 0.25)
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
		evento_botao.device = aparelho_dos_controles
		evento_botao.button_index = botao
		InputMap.action_add_event(nome, evento_botao)
	for eixo in eixos:
		var evento_eixo := InputEventJoypadMotion.new()
		evento_eixo.device = aparelho_dos_controles
		evento_eixo.axis = eixo[0]
		evento_eixo.axis_value = eixo[1]
		InputMap.action_add_event(nome, evento_eixo)
