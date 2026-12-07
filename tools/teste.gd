extends SceneTree
## Suíte de testes sem janela:
##   - Sem espinhos, sem agarrar, tile único sólido e botões do controle por posição;
##   - Movimento, pulo variável, wall slide e wall jump estilo Super Meat Boy;
##   - Rastro gratuito na 2ª passagem e ciclo de 3 runs;
##   - Andar / correr com aceleração (sem dash);
##   - Atravessar (Portal de Gosma): brilha a até 12 px da gosma, atravessa de graça com gosma
##     na entrada E na saída (parede e quina em diagonal), sem gosma na saída não brilha nem deixa
##     atravessar, e abre coyote generoso para emendar pulo no ar;
##   - Pixel voltando ao início entre runs e cronômetros total/run.
## Uso: godot --headless --path . -s tools/teste.gd

const TILE := 16
const ARQUIVO_CONFIG_TESTE := "user://config_teste.cfg"
## Cenas que vários testes instanciam (carregadas na hora: o Jogo ainda não existe ao compilar)
const CENA_PIXEL_PERDIDO := "res://cenas/pixel_perdido.tscn"
const CENA_BLOCO_CHAVE := "res://cenas/bloco_chave.tscn"
const CENA_INICIO := "res://cenas/inicio.tscn"
## Script do autoload Jogo (sem class_name: o nome global é o do autoload, que não existe em -s)
const SCRIPT_JOGO := preload("res://scripts/jogo.gd")

var falhas := 0


func _initialize() -> void:
	_preparar_jogo.call_deferred()


func _preparar_jogo() -> void:
	# O autoload Jogo pode já existir aqui; se não, cria um. Em todo caso, usa um save só de teste
	var jogo: Node = root.get_node_or_null("Jogo")
	if jogo == null:
		jogo = SCRIPT_JOGO.new()
		jogo.name = "Jogo"
		root.add_child(jogo)
	jogo.arquivo_config = ARQUIVO_CONFIG_TESTE  # nunca mexe no save de verdade do jogador
	jogo.atualizar_slime_real()  # a Slime Dourada do save real não vale no teste
	jogo.desligar_todo_debug()  # ignora o que o autor deixou ligado no próprio save durante dev
	Slime.escala_congelamento = 0.0  # mede a física do portal sem as paradas (testadas à parte)
	Fase.apresentar_ao_entrar = false  # abertura da câmera testada à parte na seção 19
	DirAccess.remove_absolute(ARQUIVO_CONFIG_TESTE)
	_ignorar_controles_fisicos()
	_rodar()


## Um controle de verdade conectado (ou com o jogo aberto ao lado) mandava comandos para a slime
## no meio dos testes. Os eventos de controle das ações passam a valer só para um aparelho que não
## existe: os testes continuam vendo quais botões estão mapeados, mas
## nenhum controle real interfere. Jogo.aparelho_dos_controles mantém
## isso mesmo quando os testes de troca de botão recriam as ações.
func _ignorar_controles_fisicos() -> void:
	const APARELHO_INEXISTENTE := 7
	root.get_node("Jogo").aparelho_dos_controles = APARELHO_INEXISTENTE
	for acao in InputMap.get_actions():
		for evento in InputMap.action_get_events(acao):
			if evento is InputEventJoypadButton or evento is InputEventJoypadMotion:
				evento.device = APARELHO_INEXISTENTE


## Instancia a fase só com o terreno, o início e a bandeira: tira o que o autor montou nela (Chave,
## Pixel Perdido, Blocos de Chave, Paredes Falsas), para os testes não dependerem de como cada fase
## está desenhada hoje. Cada teste acrescenta o que precisa.
func _instanciar_sem_extras(caminho_fase: String) -> Fase:
	var fase_nova: Fase = load(caminho_fase).instantiate()
	for nome_camada in ["BlocosChave", "ParedeFalsa"]:
		var camada := fase_nova.get_node_or_null(nome_camada) as TileMapLayer
		if camada:
			camada.clear()
	for filho in fase_nova.get_children():
		if filho is Chave or filho is PixelPerdido or filho is BlocoChave:
			fase_nova.remove_child(filho)
			filho.free()
	return fase_nova


## Fase pronta para testar a chegada (com_bloco: um Bloco de Chave trancado no ar, longe de tudo)
func _fase_para_conquista(caminho_fase: String, com_bloco := false) -> Fase:
	var fase_nova: Fase = _instanciar_sem_extras(caminho_fase)
	if com_bloco:
		var bloco: BlocoChave = load(CENA_BLOCO_CHAVE).instantiate()
		bloco.position = Vector2(160, 0)
		fase_nova.add_child(bloco)
	root.add_child(fase_nova)
	await _frames(3)
	return fase_nova


func _ok(condicao: bool, mensagem: String) -> void:
	print(("  ok    " if condicao else "  FALHA ") + mensagem)
	if not condicao:
		falhas += 1


func _frames(quantidade: int) -> void:
	for indice in quantidade:
		await physics_frame


func _soltar() -> void:
	for acao in ["esquerda", "direita", "cima", "baixo", "pulo", "correr", "atravessar", "olhar"]:
		if InputMap.has_action(acao):
			Input.action_release(acao)


func _toque(acao: String) -> void:
	Input.action_press(acao)
	await _frames(1)
	Input.action_release(acao)


func _toque_menu(acao: String) -> void:
	# Menus leem a entrada em _process: aperta e solta em quadros de processo
	Input.action_press(acao)
	await process_frame
	await process_frame
	Input.action_release(acao)
	await process_frame


func _abrir(caminho: String) -> Fase:
	var fase: Fase = _instanciar_sem_extras(caminho)
	root.add_child(fase)
	await _frames(8)
	return fase


func _posicionar(fase: Fase, celula: Vector2i) -> void:
	fase.slime.global_position = Vector2(celula) * TILE + Vector2(TILE * 0.5, TILE - 6.0)
	fase.slime.velocity = Vector2.ZERO
	fase.slime.estado = Slime.Estado.NORMAL
	fase.slime.collision_mask = 1
	fase.slime.massa = fase.slime.massa_maxima
	await _frames(4)


func _tem_botao_controle(acao: String, indice_botao: int) -> bool:
	for evento in InputMap.action_get_events(acao):
		if evento is InputEventJoypadButton and evento.button_index == indice_botao:
			return true
	return false


func _rodar() -> void:
	print("1. regras simples, tile único e controle (botões por posição, rótulos por família)")
	_ok(not InputMap.has_action("agarrar"), "não existe botão de agarrar (parede automática SMB)")
	_ok(_tem_botao_controle("pulo", JOY_BUTTON_A), "controle: botão de baixo mapeado para pulo")
	_ok(not InputMap.has_action("dash"), "não existe mais dash")
	_ok(
		_tem_botao_controle("correr", JOY_BUTTON_X),
		"controle: botão da esquerda mapeado para correr"
	)
	_ok(
		(
			_tem_botao_controle("atravessar", JOY_BUTTON_Y)
			and _tem_botao_controle("atravessar", JOY_BUTTON_RIGHT_SHOULDER)
		),
		"controle: botão de cima e ombro direito mapeados para atravessar"
	)
	_ok(
		(
			_tem_botao_controle("confirmar", JOY_BUTTON_A)
			and not _tem_botao_controle("confirmar", JOY_BUTTON_B)
			and not _tem_botao_controle("confirmar", JOY_BUTTON_START)
			and _tem_botao_controle("voltar_menu", JOY_BUTTON_Y)
			and not _tem_botao_controle("voltar_menu", JOY_BUTTON_BACK)
			and not _tem_botao_controle("idioma", JOY_BUTTON_BACK)
		),
		"menus no controle: baixo seleciona, cima volta; direita, Start e Select não mexem neles"
	)
	_ok(_tem_botao_controle("reiniciar_run", JOY_BUTTON_BACK), "controle: Select reinicia a run")
	_ok(_tem_botao_controle("pausar", JOY_BUTTON_START), "controle: Start pausa")
	_ok(
		(
			SCRIPT_JOGO.PADROES_CONTROLE_BOTOES["atravessar"][0] == JOY_BUTTON_RIGHT_SHOULDER
			and (
				SCRIPT_JOGO.nome_botao_controle(
					"botao", JOY_BUTTON_RIGHT_SHOULDER, SCRIPT_JOGO.FamiliaControle.NINTENDO
				)
				== "R"
			)
		),
		"dica de atravessar no controle mostra o ombro R"
	)
	# Rótulos: detecta a família pelo nome/fabricante (Xbox se não reconhecer)
	var familias := SCRIPT_JOGO.FamiliaControle
	_ok(
		(
			SCRIPT_JOGO.familia_do_controle("Xbox Wireless Controller", 0x045E) == familias.XBOX
			and SCRIPT_JOGO.familia_do_controle("Generic USB Gamepad", 0) == familias.XBOX
			and (
				SCRIPT_JOGO.familia_do_controle("Wireless Controller", 0x054C)
				== familias.PLAYSTATION
			)
			and (
				SCRIPT_JOGO.familia_do_controle("DualSense Wireless Controller", 0)
				== familias.PLAYSTATION
			)
			and (
				SCRIPT_JOGO.familia_do_controle("Nintendo Switch Pro Controller", 0x057E)
				== familias.NINTENDO
			)
			and (
				SCRIPT_JOGO.familia_do_controle("8BitDo Ultimate Wireless", 0x2DC8)
				== familias.NINTENDO
			)
			and (
				SCRIPT_JOGO.familia_do_controle("8BitDo Ultimate (Xbox mode)", 0x2DC8)
				== familias.XBOX
			)
		),
		"controle: reconhece Xbox (padrão), PlayStation e Nintendo/8BitDo"
	)
	_ok(
		(
			SCRIPT_JOGO.nome_botao_controle("botao", JOY_BUTTON_A, familias.XBOX) == "A"
			and SCRIPT_JOGO.nome_botao_controle("botao", JOY_BUTTON_A, familias.NINTENDO) == "B"
			and SCRIPT_JOGO.nome_botao_controle("botao", JOY_BUTTON_A, familias.PLAYSTATION) == "✕"
			and SCRIPT_JOGO.nome_botao_controle("botao", JOY_BUTTON_Y, familias.PLAYSTATION) == "△"
			and (
				SCRIPT_JOGO.nome_botao_controle("eixo", JOY_AXIS_TRIGGER_RIGHT, familias.XBOX)
				== "RT"
			)
			and (
				SCRIPT_JOGO.nome_botao_controle("eixo", JOY_AXIS_TRIGGER_RIGHT, familias.NINTENDO)
				== "ZR"
			)
		),
		"controle: botão de baixo vira A (Xbox), B (Nintendo) e ✕ (PlayStation)"
	)
	var jogo_rotulos: Node = root.get_node("Jogo")
	var familia_antes: int = jogo_rotulos.familia_controle
	var usando_antes: bool = jogo_rotulos.usando_controle
	jogo_rotulos.usando_controle = true
	var confirmar_por_familia := []
	for familia in [familias.XBOX, familias.NINTENDO, familias.PLAYSTATION]:
		jogo_rotulos.familia_controle = familia
		confirmar_por_familia.append(jogo_rotulos.rotulo_dica("confirmar"))
	jogo_rotulos.familia_controle = familia_antes
	jogo_rotulos.usando_controle = usando_antes
	_ok(
		confirmar_por_familia == ["A", "B", "✕"],
		(
			"dica de confirmar: A no Xbox, B no Nintendo, ✕ no PlayStation (%s)"
			% [confirmar_por_familia]
		)
	)
	# Escolha manual das letras (Opções): fixa a família mesmo com outro controle detectado
	var escolha_antes: int = jogo_rotulos.rotulos_escolhidos
	var detectada_antes: int = jogo_rotulos._familia_detectada
	jogo_rotulos._familia_detectada = familias.XBOX
	jogo_rotulos.rotulos_escolhidos = SCRIPT_JOGO.ROTULOS_AUTOMATICO
	var sequencia := []
	for indice in 4:
		jogo_rotulos.alternar_rotulos_controle()
		sequencia.append(jogo_rotulos.familia_controle)
	var configuracao_letras := ConfigFile.new()
	configuracao_letras.load(jogo_rotulos.arquivo_config)
	jogo_rotulos.alternar_rotulos_controle(-1)
	var voltou_playstation: bool = jogo_rotulos.familia_controle == familias.PLAYSTATION
	jogo_rotulos._familia_detectada = detectada_antes
	jogo_rotulos.rotulos_escolhidos = escolha_antes
	jogo_rotulos._aplicar_rotulos()
	_ok(
		(
			sequencia == [familias.XBOX, familias.NINTENDO, familias.PLAYSTATION, familias.XBOX]
			and voltou_playstation
			and int(configuracao_letras.get_value("jogo", "rotulos_controle", 99)) == -1
		),
		"letras do controle: automático -> Xbox -> Nintendo -> PlayStation, salvo no config"
	)
	_ok(
		(
			FontePixel.GLIFOS.has("✕")
			and FontePixel.GLIFOS.has("○")
			and FontePixel.GLIFOS.has("□")
			and FontePixel.GLIFOS.has("△")
		),
		"fonte tem os símbolos do PlayStation"
	)
	# Daqui em diante o teste não pode ouvir um controle
	# de verdade conectado (o jogador pode estar jogando)
	for acao in InputMap.get_actions():
		for evento in InputMap.action_get_events(acao):
			if evento is InputEventJoypadButton or evento is InputEventJoypadMotion:
				InputMap.action_erase_event(acao, evento)

	for caminho in [
		"res://fases/01_rastro.tscn", "res://fases/04_parede.tscn", "res://fases/03_portal.tscn"
	]:
		var fase_teste: Fase = load(caminho).instantiate()
		root.add_child(fase_teste)
		await _frames(2)
		var somente_solido := true
		for celula in fase_teste.terreno.get_used_cells():
			if fase_teste.tipo(celula) != "solido":
				somente_solido = false
		_ok(
			somente_solido,
			"somente tile solido (sem espinho/bloco Celeste) em %s" % caminho.get_file()
		)
		fase_teste.queue_free()
		await _frames(2)

	print("2. corrida SMB, rastro gratuito e pulo variável (fase 01)")
	var fase := await _abrir("res://fases/01_rastro.tscn")
	var slime := fase.slime
	_ok(slime.is_on_floor(), "nasce apoiada no chão")
	var x_inicial := slime.global_position.x
	Input.action_press("direita")
	await _frames(2)
	_ok(
		slime.velocity.x > 0.0 and slime.velocity.x < 60.0,
		"arranca com aceleração, sem velocidade cheia na hora (vx=%.0f)" % slime.velocity.x
	)
	await _frames(ceili(18 / slime.ritmo))  # mesmo tempo no relógio da slime
	var dist_ida := slime.global_position.x - x_inicial
	_ok(
		dist_ida > 35.0 and slime.velocity.x <= slime.velocidade_andar * slime.bonus_rastro + 1.0,
		"andar sem o botão Correr fica na velocidade de andar (vx=%.0f)" % slime.velocity.x
	)
	var faces_pintadas := fase.rastro.faces.size()
	var massa_apos_ida := slime.massa
	_ok(
		faces_pintadas >= 4 and massa_apos_ida < 100.0,
		"pinta o chão (%d faces) e gasta massa (%.1f)" % [faces_pintadas, massa_apos_ida]
	)
	_soltar()
	await _frames(8)

	var massa_antes_volta := slime.massa
	Input.action_press("esquerda")
	await _frames(15)
	_soltar()
	_ok(
		is_equal_approx(slime.massa, massa_antes_volta),
		(
			"andar sobre o próprio rastro não gasta massa (%.1f -> %.1f)"
			% [massa_antes_volta, slime.massa]
		)
	)
	await _frames(10)

	await _posicionar(fase, Vector2i(3, 11))
	var y_inicial := slime.global_position.y
	Input.action_press("pulo")
	var topo_alto := y_inicial
	for indice in 36:
		await physics_frame
		topo_alto = minf(topo_alto, slime.global_position.y)
	_soltar()
	await _frames(36)

	await _posicionar(fase, Vector2i(3, 11))
	await _toque("pulo")
	var topo_curto := y_inicial
	for indice in 30:
		await physics_frame
		topo_curto = minf(topo_curto, slime.global_position.y)
	_ok(
		y_inicial - topo_alto > 36.0,
		"pulo cheio vence 2 blocos com folga (subiu %.0f px)" % (y_inicial - topo_alto)
	)
	_ok(
		(y_inicial - topo_alto) - (y_inicial - topo_curto) > 22.0,
		"soltar o pulo corta a subida na hora (curto: %.0f px)" % (y_inicial - topo_curto)
	)

	await _posicionar(fase, Vector2i(1, 11))
	Input.action_press("direita")
	Input.action_press("correr")
	await _frames(30)
	_ok(
		slime.velocity.x > slime.velocidade_andar + 30.0,
		"segurar Correr embala acima de andar (vx=%.0f)" % slime.velocity.x
	)
	_soltar()
	fase.queue_free()
	await _frames(2)

	print("3. wall slide e wall jump estilo Super Meat Boy (fase 02)")
	fase = await _abrir("res://fases/04_parede.tscn")
	slime = fase.slime
	slime.global_position = Vector2(10 * TILE - 8.0, 9 * TILE + 5.0)
	slime.velocity = Vector2(120.0, 180.0)
	slime._tempo_coyote = 0.0
	Input.action_press("direita")
	await _frames(10)
	_ok(slime.deslizando_parede == 1, "segurar contra a parede entra em wall slide automático")
	_ok(
		slime.velocity.y <= slime.velocidade_deslize + 5.0 and slime.velocity.y > 40.0,
		"velocidade de deslize controlada (vy = %.0f px/s)" % slime.velocity.y
	)
	await _toque("pulo")
	await _frames(2)
	_ok(
		(
			slime.velocity.x < -slime.parede_pulo_x * 0.9
			and slime.velocity.y < -slime.parede_pulo_y * 0.9
		),
		(
			"wall jump chuta para fora e para cima (vx=%.0f, vy=%.0f)"
			% [slime.velocity.x, slime.velocity.y]
		)
	)
	_soltar()

	slime.global_position = Vector2(10 * TILE - 6.0 - 4.0, 9 * TILE + 5.0)
	slime.velocity = Vector2(0, 40.0)
	slime._tempo_coyote = 0.0
	slime._tempo_coyote_parede = 0.0
	slime._tempo_forca = 0.0
	await _frames(2)
	Input.action_press("pulo")
	await _frames(2)
	_ok(
		(
			slime.velocity.x < -slime.parede_pulo_x * 0.9
			and slime.velocity.y < -slime.parede_pulo_y * 0.9
		),
		(
			"wall jump aceita margem de 4 px da parede (vx=%.0f, vy=%.0f)"
			% [slime.velocity.x, slime.velocity.y]
		)
	)
	_soltar()

	# Wall jump de longe (fora do alcance da pintura) numa parede seca: pinta a face e gasta massa
	fase.rastro.limpar()
	slime._parede_rastro = true  # como se tivesse acabado de sair de uma parede com gosma
	slime.global_position = Vector2(10 * TILE - 6.0 - 4.0, 9 * TILE + 5.0)
	slime.velocity = Vector2(0, 40.0)
	slime.massa = slime.massa_maxima
	slime._tempo_coyote = 0.0
	slime._tempo_coyote_parede = 0.0
	slime._tempo_forca = 0.0
	slime._tempo_chegou_parede = -1.0
	await _frames(2)
	var massa_antes_pulo_longe := slime.massa
	Input.action_press("pulo")
	await _frames(2)
	_ok(
		slime.velocity.y < -slime.parede_pulo_y * 0.9,
		"wall jump de longe aconteceu (vy=%.0f)" % slime.velocity.y
	)
	_ok(
		fase.rastro.tem(Vector2i(10, 9), Rastro.ESQUERDA),
		"wall jump de longe pinta a face da parede"
	)
	_ok(
		slime.massa < massa_antes_pulo_longe - slime.custo_pulo + 0.01,
		(
			"wall jump de longe em parede seca gasta massa (%.1f -> %.1f)"
			% [massa_antes_pulo_longe, slime.massa]
		)
	)
	_soltar()
	fase.queue_free()
	await _frames(2)

	print(
		"4. Atravessar (Portal de Gosma): brilho, parede, batida, quina e combo (fase de teste do portal)"
	)
	# Fase fixa só para o teste (layout antigo da 03): a 03 do jogo pode ser editada à vontade
	fase = await _abrir("res://tools/fase_portal_teste.tscn")
	slime = fase.slime

	# 4A. Sem gosma nenhuma: não brilha e o botão não faz nada
	# (sem segurar a seta: encostar na parede já pintaria a face; a slime mira para onde olha)
	slime.global_position = Vector2(11 * TILE - 6.0 - 3.0, 8 * TILE + 8.0)
	slime.velocity = Vector2.ZERO
	await _frames(2)
	_ok(slime.mira_portal.is_empty(), "parede seca não brilha")
	await _toque("atravessar")
	await _frames(4)
	_ok(slime.estado == Slime.Estado.NORMAL, "parede seca: Atravessar não faz nada")

	# 4B. Gosma só do lado de cá: sem saída o portal não existe (não brilha, não mata)
	fase.rastro.pintar(Vector2i(11, 8), Rastro.ESQUERDA)
	slime.global_position = Vector2(11 * TILE - 6.0 - 5.0, 8 * TILE + 8.0)
	slime.velocity = Vector2.ZERO
	await _frames(2)
	_ok(slime.mira_portal.is_empty(), "gosma só na entrada: não brilha")
	await _toque("atravessar")
	await _frames(4)
	_ok(
		slime.estado == Slime.Estado.NORMAL,
		"gosma só na entrada: Atravessar não faz nada (não morre)"
	)
	await _frames(8)  # deixa o buffer do Atravessar expirar

	# 4C. Pintando o lado de lá também: brilha a até 12 px e atravessa de graça
	slime = fase.slime
	fase.rastro.pintar(Vector2i(12, 8), Rastro.DIREITA)
	slime.global_position = Vector2(11 * TILE - 6.0 - 15.0, 8 * TILE + 8.0)
	slime.velocity = Vector2.ZERO
	await _frames(2)
	_ok(slime.mira_portal.is_empty(), "a 15 px da gosma ainda não brilha")
	slime.global_position = Vector2(11 * TILE - 6.0 - 11.0, 8 * TILE + 8.0)
	await _frames(2)
	_ok(
		slime.mira_portal.has("destino") and slime.mira_portal.has("saida"),
		"a 11 px já brilha e a mira conhece a saída (tracejado)"
	)
	slime.global_position = Vector2(11 * TILE - 6.0 - 4.0, 8 * TILE + 8.0)
	slime.velocity = Vector2.ZERO
	slime.massa = 100.0
	await _frames(2)
	var massa_antes := slime.massa
	Input.action_press("direita")
	Input.action_press("correr")
	await _toque("atravessar")
	var entrou_portal := false
	var saiu_portal := false
	for indice in 45:
		await physics_frame
		if slime.estado == Slime.Estado.PORTAL:
			entrou_portal = true
		elif entrou_portal and slime.estado == Slime.Estado.NORMAL:
			saiu_portal = true
			break
	_ok(
		entrou_portal and saiu_portal and slime.global_position.x > 13 * TILE,
		"entrada + saída pintadas: atravessa a parede (x=%.0f)" % slime.global_position.x
	)
	_ok(
		massa_antes - slime.massa < 0.01,
		"atravessar não gasta massa (%.1f -> %.1f)" % [massa_antes, slime.massa]
	)

	# Coyote generoso: pula no ar depois de sair e, correndo, voa longe sem perder altura
	# (mede o alcance acima da altura da saída: não depende do desenho da fase de teste)
	await _frames(6)
	var y_saida := slime.global_position.y
	var x_salto := slime.global_position.x
	Input.action_press("pulo")
	await _frames(2)
	_ok(slime.velocity.y < -250.0, "coyote generoso permite pular no ar após sair do portal")
	var alcance_salto := 0.0
	for indice in 70:
		await physics_frame
		if slime.global_position.y <= y_saida:
			alcance_salto = maxf(alcance_salto, slime.global_position.x - x_salto)
		elif slime.velocity.y > 0.0:
			break
	_ok(
		alcance_salto >= 11 * TILE,
		(
			"Atravessar + pulo pós-portal correndo voa 11 tiles sem perder altura (%.0f px)"
			% alcance_salto
		)
	)
	_soltar()

	# 4C1. Pulo pós-portal apertando o lado OPOSTO: freia (não inverte o embalo)
	for sentido: float in [1.0, -1.0]:
		fase._recomecar_fase()
		await _frames(4)
		slime = fase.slime
		fase.rastro.pintar(Vector2i(11, 8), Rastro.ESQUERDA)
		fase.rastro.pintar(Vector2i(12, 8), Rastro.DIREITA)
		slime.global_position = Vector2(11 * TILE - 6.0 - 4.0, 8 * TILE + 8.0)
		slime.velocity = Vector2.ZERO
		await _frames(1)
		Input.action_press("direita")
		await _toque("atravessar")
		for indice in 45:
			await physics_frame
			if slime._saiu_portal:
				break
		await _frames(6)  # afasta da parede (senão apertar pro lado oposto vira wall slide)
		var velocidade_x_saida := slime.velocity.x
		Input.action_release("direita")
		Input.action_press("esquerda" if sentido < 0.0 else "direita")
		Input.action_press("pulo")
		for indice in 8:
			await physics_frame
			if slime.velocity.y < -slime.pulo * 0.8:
				break
		var velocidade_x_pulo := slime.velocity.x
		_ok(
			slime.velocity.y < -slime.pulo * 0.8,
			"pulou no coyote pós-portal (vy %.0f)" % slime.velocity.y
		)
		_soltar()
		if sentido > 0.0:
			_ok(
				velocidade_x_pulo >= slime.portal_pulo_horizontal - 1.0,
				(
					"pulo pós-portal no mesmo sentido mantém o embalo (vx %.0f -> %.0f)"
					% [velocidade_x_saida, velocidade_x_pulo]
				)
			)
		else:
			_ok(
				velocidade_x_pulo > 0.0 and velocidade_x_pulo <= velocidade_x_saida,
				(
					"pulo pós-portal pro lado oposto freia, sem inverter o embalo (vx %.0f -> %.0f)"
					% [velocidade_x_saida, velocidade_x_pulo]
				)
			)
		await _frames(30)

	# 4C2. Segurando Atravessar: entra sozinha quando o portal fica ao alcance
	fase._recomecar_fase()
	await _frames(4)
	slime = fase.slime
	fase.rastro.pintar(Vector2i(11, 8), Rastro.ESQUERDA)
	fase.rastro.pintar(Vector2i(12, 8), Rastro.DIREITA)
	slime.global_position = Vector2(11 * TILE - 6.0 - 40.0, 8 * TILE + 8.0)
	slime.velocity = Vector2.ZERO
	await _frames(1)
	Input.action_press("atravessar")
	Input.action_press("direita")
	var entrou_segurando := false
	for indice in 60:
		await physics_frame
		if slime.estado == Slime.Estado.PORTAL:
			entrou_segurando = true
			break
	_soltar()
	_ok(
		entrou_segurando,
		"segurar Atravessar andando até a gosma entra no portal sem apertar de novo"
	)
	await _frames(20)

	# 4D. Quina pintada (topo + parede direita): diagonal pra baixo corta a quina
	fase._recomecar_fase()
	await _frames(4)
	slime = fase.slime
	fase.rastro.pintar(Vector2i(13, 10), Rastro.CIMA)
	fase.rastro.pintar(Vector2i(14, 10), Rastro.CIMA)
	fase.rastro.pintar(Vector2i(14, 10), Rastro.DIREITA)
	fase.rastro.pintar(Vector2i(14, 11), Rastro.DIREITA)
	await _posicionar(fase, Vector2i(14, 9))
	Input.action_press("direita")
	Input.action_press("baixo")
	await _frames(1)
	await _toque("atravessar")
	var entrou_quina := false
	var saiu_quina := false
	for indice in 45:
		await physics_frame
		if slime.estado == Slime.Estado.PORTAL:
			entrou_quina = true
		elif entrou_quina and slime.estado == Slime.Estado.NORMAL:
			saiu_quina = true
			break
	_soltar()
	_ok(
		(
			entrou_quina
			and saiu_quina
			and slime.global_position.x > 15 * TILE
			and slime.global_position.y > 10 * TILE
		),
		(
			"diagonal pra baixo corta a quina com gosma e sai do outro lado (%.0f, %.0f)"
			% [slime.global_position.x, slime.global_position.y]
		)
	)

	# 4E. Persistência entre runs e limpeza ao reiniciar
	var massa_salva := slime.massa
	slime.massa = slime.massa_lupa
	var pixels_lupa := slime.pixels()
	slime.massa = slime.massa_ultimo_pixel
	_ok(
		pixels_lupa > 1 and slime.pixels() == 1,
		"lupa conta os pixels (%d px ao aparecer, 1 px no fim)" % pixels_lupa
	)
	slime.massa = massa_salva
	var quantidade_rastro := fase.rastro.faces.size()
	var total_antes := fase.tempo_total
	_ok(slime.comecou and total_antes > 0.0, "cronômetros andam depois que o jogador se mexe")
	slime.morrer("massa")
	var viu_retorno := false
	for indice in 240:
		await process_frame
		if fase._posicao_retorno != Vector2.INF:
			viu_retorno = true
		if fase.slime != slime and is_instance_valid(fase.slime):
			break
	await _frames(4)
	_ok(viu_retorno, "com run sobrando, o pixel volta voando até o início")
	_ok(
		fase.hud._aviso == "1 VIDA RESTANTE",
		"morrer na 1ª run avisa 1 vida restante (vidas extras, igual à pílula do HUD)"
	)
	_ok(
		fase.run == 2 and fase.rastro.faces.size() >= quantidade_rastro,
		"run 2 começa mantendo todo o rastro da run 1"
	)
	_ok(
		(
			not fase.slime.comecou
			and fase.tempo_run == 0.0
			and absf(fase.tempo_total - total_antes) < 0.001
		),
		"nova run: cronômetros parados (run zerada, total mantido) até o jogador se mexer"
	)
	await _toque("direita")
	await _frames(3)
	_ok(
		fase.tempo_run > 0.0 and fase.tempo_total > total_antes,
		"primeiro comando da nova run religa os cronômetros"
	)
	# Última run: o rastro é lavado em onda com o aviso FASE REINICIADA (o pixel não volta voando);
	# depois a fase recomeça limpa, os dois cronômetros zeram e as vidas enchem no HUD
	fase.run = Fase.RUNS
	slime = fase.slime
	var faces_antes_da_lavagem := fase.rastro.faces.size()
	slime.morrer("queda")
	viu_retorno = false
	var viu_lavagem_pela_metade := false
	var viu_aviso_de_reinicio := false
	var inicio_espera := Time.get_ticks_msec()
	while Time.get_ticks_msec() - inicio_espera < 4000:
		await process_frame
		if fase._posicao_retorno != Vector2.INF:
			viu_retorno = true
		var faces_agora := fase.rastro.faces.size()
		if fase.rastro.lavando() and faces_agora > 0 and faces_agora < faces_antes_da_lavagem:
			viu_lavagem_pela_metade = true
		if fase.hud._aviso == "FASE REINICIADA" and fase.hud._tempo_aviso > 0.0:
			viu_aviso_de_reinicio = true
		if fase.slime != slime and is_instance_valid(fase.slime):
			break
	_ok(
		faces_antes_da_lavagem > 1 and viu_lavagem_pela_metade and viu_aviso_de_reinicio,
		"fim da 3ª run: aviso FASE REINICIADA e o rastro some em onda, não de uma vez"
	)
	_ok(
		(
			not viu_retorno
			and fase.run == 1
			and fase.tempo_total < 0.3
			and fase.hud._tempo_enchendo_vidas >= 0.0
		),
		"depois da lavagem: run 1, cronômetro total zerado e as vidas enchendo no HUD"
	)
	# Sem parede invisível: sair inteira por um lado da tela é queda
	fase._recomecar_fase()
	await _frames(3)
	slime = fase.slime
	var motivo_lado := [""]
	slime.acabou.connect(func(motivo: String) -> void: motivo_lado[0] = motivo)
	slime.global_position = Vector2(
		fase.limites_da_camera(fase.camera.enquadramento_atual).end.x + 12.0,
		slime.global_position.y
	)
	await _frames(3)
	_ok(
		motivo_lado[0] == "queda",
		"sair da tela pelo lado acaba a run como queda (motivo: %s)" % motivo_lado[0]
	)
	await _frames(90)
	fase._recomecar_fase()
	await _frames(3)
	_ok(
		(
			fase.run == 1
			and not fase.rastro.tem(Vector2i(14, 10), Rastro.DIREITA)
			and fase.rastro.faces.size() <= 1
		),
		(
			"recomeçar fase limpa o rastro anterior (restou só onde a slime nasceu: %d)"
			% fase.rastro.faces.size()
		)
	)

	fase.queue_free()
	await _frames(2)

	print("5. pulo grátis sobre o rastro (fase 01)")
	fase = await _abrir("res://fases/01_rastro.tscn")
	slime = fase.slime
	await _frames(20)
	slime.massa = slime.massa_ultimo_pixel
	for indice in 6:
		Input.action_press("pulo")
		await _frames(3)
		Input.action_release("pulo")
		await _frames(60)
	_ok(
		(
			slime.estado == Slime.Estado.NORMAL
			and slime.massa >= slime.massa_ultimo_pixel - slime.custo_pulo - 0.01
		),
		"com 1 px, pular parada no próprio rastro não mata (massa %.1f)" % slime.massa
	)
	slime.massa = slime.massa_maxima
	Input.action_press("direita")
	await _frames(25)
	Input.action_release("direita")
	await _frames(10)
	var massa_seco := slime.massa
	Input.action_press("pulo")
	await _frames(3)
	Input.action_release("pulo")
	await _frames(2)
	_ok(
		slime.massa < massa_seco - 0.01,
		"pular de chão recém-pintado ainda gasta massa (%.1f -> %.1f)" % [massa_seco, slime.massa]
	)
	_soltar()
	fase.queue_free()  # cada seção usa a própria fase: duas no mesmo mundo físico se atrapalham
	await _frames(2)

	print("8. enquadramentos de câmera e zona de queda (fase 02 com zonas desenhadas)")
	var cena_zonas: Fase = _instanciar_sem_extras("res://fases/04_parede.tscn")
	# Zona principal: só a parte de cima. Zona secreta: um poço estreito embaixo dela
	var zona_principal := ReferenceRect.new()
	zona_principal.position = Vector2(0, -64)
	zona_principal.size = Vector2(480, 224)
	cena_zonas.add_child(zona_principal)
	var zona_secreta := ReferenceRect.new()
	zona_secreta.position = Vector2(160, 160)
	zona_secreta.size = Vector2(64, 200)
	cena_zonas.add_child(zona_secreta)
	root.add_child(cena_zonas)
	await _frames(8)
	_ok(
		cena_zonas.camera.limit_bottom == 160,
		"câmera começa presa na zona principal (fundo %d)" % cena_zonas.camera.limit_bottom
	)
	_ok(
		cena_zonas.fora_da_fase(Vector2(40, 175)),
		"abaixo da zona principal e fora da secreta é queda"
	)
	_ok(
		not cena_zonas.fora_da_fase(Vector2(190, 300)),
		"dentro da zona secreta, abaixo da principal, não é queda"
	)
	_ok(not cena_zonas.fora_da_fase(Vector2(40, -400)), "pular muito alto nunca é queda")
	slime = cena_zonas.slime
	slime.global_position = Vector2(190, 300)
	await _frames(60)
	_ok(
		(
			cena_zonas.camera.enquadramento_atual == Rect2(160, 160, 64, 200)
			and cena_zonas.camera.limit_bottom > 300
		),
		"entrar na zona secreta leva a câmera para lá (fundo %d)" % cena_zonas.camera.limit_bottom
	)
	cena_zonas.queue_free()
	await _frames(2)

	print("9. Pixel Perdido: pega, volta se a run acaba, só salva chegando na bandeira")
	var fase_pixel: Fase = _instanciar_sem_extras("res://fases/04_parede.tscn")
	var pixel: PixelPerdido = load(CENA_PIXEL_PERDIDO).instantiate()
	# no ar, longe de qualquer parede (pintar não gasta a massa do bônus)
	pixel.position = Vector2(120, 40)
	fase_pixel.add_child(pixel)
	root.add_child(fase_pixel)
	await _frames(8)
	var no_jogo_pixel: Node = root.get_node("Jogo")
	slime = fase_pixel.slime
	slime.massa = 50.0
	slime.global_position = pixel.global_position
	await _frames(4)
	slime.set_physics_process(false)  # parada no ar: dá para medir onde o pixel se acomoda
	await _frames(40)
	var distancia_seguindo := pixel.global_position.distance_to(
		slime.global_position + Vector2(0, -PixelPerdido.ALTURA_ACIMA_DA_SLIME)
	)
	_ok(
		(
			fase_pixel.pixel_na_run
			and pixel.estado == PixelPerdido.Estado.SEGUINDO
			and pixel.visible
			and distancia_seguindo < 16.0
			and not no_jogo_pixel.tem_pixel_perdido(fase_pixel.scene_file_path)
		),
		(
			"encostar faz o Pixel Perdido voar acima da slime (a %.0f px), ainda sem coletar"
			% distancia_seguindo
		)
	)
	_ok(slime.massa > 50.0, "pegar o Pixel Perdido devolve massa (%.0f)" % slime.massa)
	var silhueta: Node2D = fase_pixel.get_node_or_null("SilhuetaPixelPerdido")
	_ok(
		silhueta != null and silhueta.visible and silhueta.position == Vector2(120, 40),
		"seguindo a slime, fica uma silhueta no lugar de origem do pixel"
	)
	slime.set_physics_process(true)
	slime.morrer("reinicio")
	for indice in 240:
		await process_frame
		if fase_pixel.slime != slime and is_instance_valid(fase_pixel.slime):
			break
	for indice in 120:
		await process_frame
		if pixel.esta_no_lugar():
			break
	_ok(
		(
			not fase_pixel.pixel_na_run
			and pixel.esta_no_lugar()
			and pixel.position == Vector2(120, 40)
			and not no_jogo_pixel.tem_pixel_perdido(fase_pixel.scene_file_path)
		),
		"run acabou sem chegar à bandeira: o pixel voa de volta para o lugar e não fica salvo"
	)
	await process_frame
	_ok(not silhueta.visible, "pixel de volta no lugar: a silhueta some")
	slime = fase_pixel.slime
	slime.global_position = pixel.global_position
	await _frames(4)
	fase_pixel._chegou(slime)
	await process_frame
	_ok(
		(
			no_jogo_pixel.tem_pixel_perdido(fase_pixel.scene_file_path)
			and fase_pixel.hud._resultado.get("pixel_perdido") == "novo"
			and pixel.estado == PixelPerdido.Estado.COLETADO
		),
		"chegou à bandeira com ele: só agora é coletado (salvo) e voa para o slot da placa"
	)
	_ok(
		int(fase_pixel.hud._resultado["medalha"]) == Fase.Medalha.PIXEL_PERFEITO,
		"chegar com o pixel dentro do tempo dá a medalha Pixel Perfeito"
	)
	fase_pixel.queue_free()
	await _frames(2)

	# Pixel só com ouro: carregando, os tempos ganham o bônus do desvio; estourou o ouro, ele escapa
	var fase_ouro_pixel: Fase = _instanciar_sem_extras("res://fases/04_parede.tscn")
	var pixel_ouro: PixelPerdido = load(CENA_PIXEL_PERDIDO).instantiate()
	pixel_ouro.position = Vector2(120, 40)
	fase_ouro_pixel.add_child(pixel_ouro)
	root.add_child(fase_ouro_pixel)
	await _frames(8)
	var ouro_sem_pixel := fase_ouro_pixel.limite_medalha(Fase.Medalha.OURO)
	fase_ouro_pixel.slime.global_position = pixel_ouro.global_position
	await _frames(4)
	fase_ouro_pixel.slime.set_physics_process(false)
	_ok(
		(
			fase_ouro_pixel.pixel_na_run
			and is_equal_approx(
				fase_ouro_pixel.limite_medalha(Fase.Medalha.OURO),
				ouro_sem_pixel + fase_ouro_pixel.bonus_pixel
			)
		),
		(
			"carregando o pixel, o ouro ganha o bônus do desvio (%.1f -> %.1f s)"
			% [ouro_sem_pixel, fase_ouro_pixel.limite_medalha(Fase.Medalha.OURO)]
		)
	)
	fase_ouro_pixel.tempo_run = fase_ouro_pixel.limite_medalha(Fase.Medalha.OURO) + 0.05
	await _frames(3)
	_ok(
		(
			not fase_ouro_pixel.pixel_na_run
			and fase_ouro_pixel.pixel_escapou_na_run
			and pixel_ouro.esta_indo_embora()
		),
		"passou do tempo com o pixel: ele larga a slime e vai embora da fase"
	)
	_ok(
		is_equal_approx(
			fase_ouro_pixel.limite_medalha(Fase.Medalha.PRATA),
			fase_ouro_pixel.tempo_prata + fase_ouro_pixel.bonus_pixel
		),
		"o bônus do desvio continua valendo para a prata depois que ele foi embora"
	)
	var altura_antes := pixel_ouro.global_position.y
	await create_timer(PixelPerdido.DURACAO_EMBORA + 0.1).timeout
	_ok(
		pixel_ouro.global_position.y < altura_antes - 40.0 and not pixel_ouro.visible,
		"a animação de ida sobe e some"
	)
	fase_ouro_pixel.slime.global_position = pixel_ouro._posicao_inicial
	await _frames(3)
	_ok(
		not fase_ouro_pixel.pixel_na_run,
		"na mesma run não dá para pegar de novo o pixel que foi embora"
	)
	pixel_ouro.ja_achado = false  # o save do teste anterior já tem o pixel desta fase
	fase_ouro_pixel._chegou(fase_ouro_pixel.slime)
	await process_frame
	_ok(
		fase_ouro_pixel.hud._resultado.get("pixel_perdido") == "escapou",
		"passou sem o pixel porque ele escapou: a placa avisa que não chegou a tempo"
	)
	fase_ouro_pixel.queue_free()
	await _frames(2)

	# Estourou o tempo no mesmo quadro da chegada: o pixel foge com animação (não volta quieto)
	var fase_chegada_pixel: Fase = _instanciar_sem_extras("res://fases/04_parede.tscn")
	var pixel_chegada: PixelPerdido = load(CENA_PIXEL_PERDIDO).instantiate()
	pixel_chegada.position = Vector2(120, 40)
	fase_chegada_pixel.add_child(pixel_chegada)
	root.add_child(fase_chegada_pixel)
	await _frames(8)
	fase_chegada_pixel.slime.global_position = pixel_chegada.global_position
	await _frames(4)
	fase_chegada_pixel.slime.set_physics_process(false)
	pixel_chegada.ja_achado = false
	var carregava := fase_chegada_pixel.pixel_na_run
	fase_chegada_pixel.tempo_run = (
		fase_chegada_pixel.limite_medalha(Fase.Medalha.PIXEL_PERFEITO) + 0.05
	)
	fase_chegada_pixel._chegou(fase_chegada_pixel.slime)
	await process_frame
	_ok(
		(
			carregava
			and pixel_chegada.esta_indo_embora()
			and fase_chegada_pixel.hud._resultado.get("pixel_perdido") == "escapou"
		),
		"chegou com o pixel depois do prazo: ele foge com animação e a placa avisa"
	)
	fase_chegada_pixel.queue_free()
	await _frames(2)

	# Sem pegar: estourou o tempo para levar o pixel (ouro + bônus), ele vai embora do lugar
	var fase_pixel_parado: Fase = _instanciar_sem_extras("res://fases/04_parede.tscn")
	var pixel_parado: PixelPerdido = load(CENA_PIXEL_PERDIDO).instantiate()
	pixel_parado.position = Vector2(120, 40)
	fase_pixel_parado.add_child(pixel_parado)
	root.add_child(fase_pixel_parado)
	await _frames(8)
	fase_pixel_parado.tempo_run = (
		fase_pixel_parado.tempo_ouro + fase_pixel_parado.bonus_pixel - 0.05
	)
	await _frames(2)
	var ficou := pixel_parado.esta_no_lugar()
	fase_pixel_parado.tempo_run = (
		fase_pixel_parado.tempo_ouro + fase_pixel_parado.bonus_pixel + 0.05
	)
	await _frames(2)
	_ok(
		(
			ficou
			and pixel_parado.esta_indo_embora()
			and not fase_pixel_parado.pixel_foi_carregado
			and is_equal_approx(
				fase_pixel_parado.limite_medalha(Fase.Medalha.OURO), fase_pixel_parado.tempo_ouro
			)
		),
		"sem pegar: o pixel vai embora do lugar quando não dá mais para levar (e o ouro fica sem bônus)"
	)
	var slime_parado := fase_pixel_parado.slime
	slime_parado.morrer("reinicio")
	for indice in 240:
		await process_frame
		if fase_pixel_parado.slime != slime_parado and is_instance_valid(fase_pixel_parado.slime):
			break
	await _frames(2)
	_ok(
		(
			pixel_parado.esta_no_lugar()
			and pixel_parado.visible
			and pixel_parado.position == Vector2(120, 40)
		),
		"run seguinte: o pixel que foi embora está de volta no lugar"
	)
	fase_pixel_parado.queue_free()
	await _frames(2)

	# Parada do portal: a slime congela ao entrar e o cronômetro da run para junto
	var fase_parada: Fase = _instanciar_sem_extras("res://tools/fase_portal_teste.tscn")
	root.add_child(fase_parada)
	await _frames(8)
	Slime.escala_congelamento = 1.0
	var slime_parada := fase_parada.slime
	slime_parada.congelamento_entrada_portal = 0.5  # longa o bastante para medir com folga
	slime_parada.comecou = true
	fase_parada.rastro.pintar(Vector2i(11, 8), Rastro.ESQUERDA)
	fase_parada.rastro.pintar(Vector2i(12, 8), Rastro.DIREITA)
	slime_parada.global_position = Vector2(11 * TILE - 6.0 - 4.0, 8 * TILE + 8.0)
	slime_parada.velocity = Vector2.ZERO
	await _frames(2)
	Input.action_press("direita")
	await _toque("atravessar")
	Input.action_release("direita")
	await _frames(2)
	var tempo_na_parada := fase_parada.tempo_run
	await create_timer(slime_parada.congelamento_entrada_portal * 0.5).timeout
	_ok(
		slime_parada.esta_congelada() and is_equal_approx(fase_parada.tempo_run, tempo_na_parada),
		(
			"entrar no portal congela a slime e o cronômetro da run (%.2f s de parada)"
			% slime_parada.congelamento_entrada_portal
		)
	)
	Slime.escala_congelamento = 0.0
	fase_parada.queue_free()
	await _frames(2)

	print(
		(
			"10. Chave e Blocos de Chave: pegou, voa sozinha até a fechadura, abre todos e tranca "
			+ "de novo na run nova"
		)
	)
	var fase_chave: Fase = _instanciar_sem_extras("res://fases/04_parede.tscn")
	var chave: Chave = load("res://cenas/chave.tscn").instantiate()
	chave.position = Vector2(120, 40)  # no ar, longe das paredes
	fase_chave.add_child(chave)
	var blocos: Array[BlocoChave] = []
	for linha in 2:
		var bloco: BlocoChave = load(CENA_BLOCO_CHAVE).instantiate()
		# coluna 7, linhas 4 e 5, logo abaixo da chave
		bloco.position = Vector2(112, 64 + linha * 16)
		fase_chave.add_child(bloco)
		blocos.append(bloco)
	root.add_child(fase_chave)
	await _frames(8)
	_ok(
		fase_chave.trancada(Vector2i(7, 4)) and fase_chave.trancada(Vector2i(7, 5)),
		"blocos trancados ocupam suas células"
	)
	_ok(
		not fase_chave.portal_gosma.caixa_livre(Vector2(120, 72)),
		"saída de portal não pode cair dentro de bloco trancado"
	)
	slime = fase_chave.slime
	slime.global_position = Vector2(120, 40)  # encosta na chave
	slime.set_physics_process(false)
	var abriu := false
	var foi_sozinha := false
	# voo + giro + cascata levam ~1,5 s de tempo real
	var limite_espera := Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < limite_espera:
		await process_frame
		if chave.estado == Chave.Estado.INDO_PARA_FECHADURA:
			foi_sozinha = true
		if blocos.all(
			func(bloco: BlocoChave) -> bool: return bloco.estado == BlocoChave.Estado.ABERTO
		):
			abriu = true
			break
	slime.set_physics_process(true)
	_ok(
		foi_sozinha and abriu and chave.estado == Chave.Estado.USADA,
		"encostar na chave faz ela voar sozinha até a fechadura e abrir todos os blocos"
	)
	_ok(
		not fase_chave.trancada(Vector2i(7, 4)) and blocos[0].get_child(0).disabled,
		"blocos abertos liberam a passagem (sem colisão)"
	)
	slime.morrer("reinicio")
	for indice in 240:
		await process_frame
		if fase_chave.slime != slime and is_instance_valid(fase_chave.slime):
			break
	await _frames(3)
	_ok(
		(
			blocos.all(func(bloco: BlocoChave) -> bool: return bloco.trancado() and bloco.visible)
			and fase_chave.trancada(Vector2i(7, 4))
			and (chave.esta_no_lugar() or chave.estado == Chave.Estado.VOLTANDO)
		),
		"run nova: blocos trancam de novo e a chave volta para o lugar"
	)
	fase_chave.queue_free()
	await _frames(2)

	print("11. camada BlocosChave: tiles pintados viram Blocos de Chave em jogo")
	var todas_com_camada := true
	for caminho_fase in DirAccess.get_files_at("res://fases"):
		if caminho_fase.ends_with(".tscn"):
			var instancia: Node = load("res://fases/" + caminho_fase).instantiate()
			if not instancia.get_node_or_null("BlocosChave") is TileMapLayer:
				todas_com_camada = false
				print("    sem camada BlocosChave: ", caminho_fase)
			instancia.free()
	_ok(todas_com_camada, "toda fase tem a camada BlocosChave pronta para pintar")
	var fase_camada: Fase = _instanciar_sem_extras("res://fases/04_parede.tscn")
	var camada: TileMapLayer = fase_camada.get_node("BlocosChave")
	for linha in 3:
		camada.set_cell(Vector2i(7, 3 + linha), 0, Vector2i(0, 0))
	root.add_child(fase_camada)
	await _frames(3)
	_ok(
		(
			fase_camada.blocos_chave.size() == 3
			and not camada.visible
			and fase_camada.trancada(Vector2i(7, 3))
			and fase_camada.trancada(Vector2i(7, 5))
			and fase_camada.blocos_chave[0].position == Vector2(112, 48)
		),
		"3 tiles pintados = 3 blocos trancados nas mesmas células (camada some no jogo)"
	)
	fase_camada.queue_free()
	await _frames(2)

	print("12. placa de fase vencida: TENTAR DE NOVO gasta a run como o Select")
	var fase_vencida: Fase = _instanciar_sem_extras("res://fases/04_parede.tscn")
	root.add_child(fase_vencida)
	await _frames(3)
	var slime_vencedora := fase_vencida.slime
	# um pouco de rastro para ver se fica
	fase_vencida.rastro.faces[Vector3i(3, 15, Rastro.CIMA)] = true
	fase_vencida._chegou(slime_vencedora)
	var tem_opcao_run: bool = (fase_vencida.hud._resultado["opcoes"] as Array).any(
		func(opcao: Array) -> bool: return opcao[1] == "run"
	)
	fase_vencida.escolher_fim("run")
	for indice in 240:
		await process_frame
		if fase_vencida.slime != slime_vencedora and is_instance_valid(fase_vencida.slime):
			break
	_ok(
		(
			tem_opcao_run
			and fase_vencida.run == 2
			and fase_vencida.hud._resultado.is_empty()
			and fase_vencida.rastro.faces.has(Vector3i(3, 15, Rastro.CIMA))
		),
		"TENTAR DE NOVO: vai para a run 2 com o rastro mantido (run %d)" % fase_vencida.run
	)
	fase_vencida.queue_free()
	await _frames(2)

	print("13. conquistas: cada condição desbloqueia (e só ela), salva no config e avisa na tela")
	var jogo_conquistas: Node = root.get_node("Jogo")
	DirAccess.remove_absolute(ARQUIVO_CONFIG_TESTE)
	# Fase 2, run 1, ouro, chegando no último pixel
	var fase_conquista := await _fase_para_conquista("res://fases/04_parede.tscn")
	fase_conquista.tempo_run = 0.1
	fase_conquista.slime.massa = fase_conquista.slime.massa_ultimo_pixel
	fase_conquista._chegou(fase_conquista.slime)
	_ok(
		(
			jogo_conquistas.tem_conquista("na_primeira")
			and jogo_conquistas.tem_conquista("ouro_puro")
			and jogo_conquistas.tem_conquista("por_um_pixel")
		),
		"vencer na 1ª run com ouro e no último pixel: NA PRIMEIRA, OURO PURO, POR UM PIXEL"
	)
	_ok(
		(
			not jogo_conquistas.tem_conquista("primeiro_rastro")
			and not jogo_conquistas.tem_conquista("quem_precisa_de_chave")
			and not jogo_conquistas.tem_conquista("perfeccionista")
		),
		"as outras continuam travadas (fase 2 não é a 1, run 1, sem blocos, falta ouro nas outras)"
	)
	_ok(
		not (
			jogo_conquistas._aviso_conquista._fila.is_empty()
			and jogo_conquistas._aviso_conquista._atual.is_empty()
		),
		"desbloquear mostra o aviso de conquista"
	)
	fase_conquista.queue_free()
	await _frames(2)

	# Passagem aberta não vale; trancada vale
	for aberta in [true, false]:
		fase_conquista = await _fase_para_conquista("res://fases/04_parede.tscn", true)
		if aberta:
			fase_conquista.blocos_chave[0].abrir(0.0)
		fase_conquista.tempo_run = fase_conquista.tempo_prata
		fase_conquista._chegou(fase_conquista.slime)
		_ok(
			jogo_conquistas.tem_conquista("quem_precisa_de_chave") != aberta,
			(
				"vencer com a passagem %s: QUEM PRECISA DE CHAVE? %s"
				% ["aberta" if aberta else "trancada", "não" if aberta else "sim"]
			)
		)
		fase_conquista.queue_free()
		await _frames(2)

	# Slime Real: só com todas as conquistas; a última liga
	# a Slime Real e deixa os agradecimentos pendentes
	_ok(
		not jogo_conquistas.slime_real_desbloqueada() and not SlimeReal.ativa,
		"Slime Real travada sem todas as conquistas"
	)
	for conquista: Array in Conquistas.LISTA:
		jogo_conquistas.desbloquear(conquista[0])
	var configuracao_real := ConfigFile.new()
	configuracao_real.load(jogo_conquistas.arquivo_config)
	_ok(
		(
			jogo_conquistas.slime_real_ligada()
			and SlimeReal.ativa
			and configuracao_real.get_value("extras", "agradecimentos_pendentes", false)
		),
		"todas as conquistas: Slime Real ligada e agradecimentos pendentes"
	)
	_ok(
		(
			SlimeReal.cor(Paleta.SLIME_COR) != Paleta.SLIME_COR
			and SlimeReal.cor(Paleta.SLIME_COR).a == 1.0
		),
		"Slime Real ligada: o rosa da slime vira dourado"
	)
	# Zerar = recomeço do zero: progresso some, preferências (idioma, volume) ficam
	var fase_zerar: String = jogo_conquistas.fases[0]
	jogo_conquistas.marcar_medalha(fase_zerar, Fase.Medalha.OURO)
	jogo_conquistas.marcar_tempo(fase_zerar, 3.0, false)
	jogo_conquistas.marcar_pixel_perdido(fase_zerar)
	var configuracao_zerar := ConfigFile.new()
	configuracao_zerar.load(jogo_conquistas.arquivo_config)
	configuracao_zerar.set_value("jogo", "volume", 3)
	configuracao_zerar.save(jogo_conquistas.arquivo_config)
	var painel_antes_de_zerar := PainelFases.new()
	painel_antes_de_zerar.abrir(jogo_conquistas)
	_ok(
		painel_antes_de_zerar._liberada(1) and painel_antes_de_zerar._selecao >= 1,
		"antes de zerar: fase 1 vencida libera a fase 2 e a lista não abre na 1"
	)
	jogo_conquistas.zerar_progresso()
	_ok(
		(
			jogo_conquistas.contar_conquistas().x == 0
			and not jogo_conquistas.slime_real_desbloqueada()
			and not SlimeReal.ativa
		),
		"zerar progresso: apaga as conquistas e tranca a Slime Dourada de novo"
	)
	configuracao_zerar.load(jogo_conquistas.arquivo_config)
	_ok(
		(
			jogo_conquistas.melhor_medalha(fase_zerar) < 0
			and jogo_conquistas.melhor_tempo(fase_zerar, false) == INF
			and jogo_conquistas.contar_pixels_perdidos().x == 0
			and jogo_conquistas.contar_fases_vencidas() == 0
			and configuracao_zerar.get_value("jogo", "volume", -1) == 3
		),
		"zerar progresso: apaga medalhas, tempos e Pixels Prismáticos e mantém as preferências"
	)
	# Acesso às fases vem das medalhas: depois de zerar, só a fase 1 abre e a lista começa nela
	var painel_zerado := PainelFases.new()
	painel_zerado.abrir(jogo_conquistas)
	var outras_trancadas := true
	for indice in range(1, jogo_conquistas.fases.size()):
		outras_trancadas = outras_trancadas and not painel_zerado._liberada(indice)
	_ok(
		(
			painel_zerado._selecao == 0
			and painel_zerado._liberada(0)
			and outras_trancadas
			and painel_zerado.quantidade_vencidas() == 0
		),
		"zerar progresso: lista de fases volta a liberar só a fase 1 e abre nela"
	)
	for conquista: Array in Conquistas.LISTA:
		jogo_conquistas.desbloquear(conquista[0])
	jogo_conquistas.definir_slime_real(false)
	_ok(
		not SlimeReal.ativa and SlimeReal.cor(Paleta.SLIME_COR) == Paleta.SLIME_COR,
		"Slime Real desligada no painel: volta o rosa"
	)
	configuracao_real.load(jogo_conquistas.arquivo_config)
	configuracao_real.erase_section("conquistas")
	configuracao_real.erase_section("extras")
	configuracao_real.save(jogo_conquistas.arquivo_config)
	jogo_conquistas.atualizar_slime_real()

	# Melhor medalha por fase: passagem fechada não conta, prata sobe para ouro, ouro não
	# cai para prata
	# nenhuma outra parte do teste marca esta
	var fase_medalha := "res://fases/fase_so_para_teste_de_medalha.tscn"
	jogo_conquistas.marcar_medalha(fase_medalha, Fase.Medalha.FECHADO)
	var sem_medalha: int = jogo_conquistas.melhor_medalha(fase_medalha)
	jogo_conquistas.marcar_medalha(fase_medalha, Fase.Medalha.PRATA)
	var depois_prata: int = jogo_conquistas.melhor_medalha(fase_medalha)
	jogo_conquistas.marcar_medalha(fase_medalha, Fase.Medalha.OURO)
	jogo_conquistas.marcar_medalha(fase_medalha, Fase.Medalha.PRATA)
	_ok(
		(
			sem_medalha == -1
			and depois_prata == Fase.Medalha.PRATA
			and jogo_conquistas.melhor_medalha(fase_medalha) == Fase.Medalha.OURO
		),
		"melhor medalha da fase: passagem fechada não vence, prata fica salva, ouro não cai para prata"
	)

	# Pixel Perfeito fica acima do ouro e conta como ouro
	jogo_conquistas.marcar_medalha(fase_medalha, Fase.Medalha.PIXEL_PERFEITO)
	_ok(
		jogo_conquistas.melhor_medalha(fase_medalha) == Fase.Medalha.PIXEL_PERFEITO,
		"Pixel Perfeito substitui o ouro como melhor medalha"
	)

	# Save antigo (sem versão): ouro era 0 e prata 1; ao abrir, vira ouro e prata da ordem nova
	var save_antigo := ConfigFile.new()
	save_antigo.set_value("medalhas", "fase_a", 0)
	save_antigo.set_value("medalhas", "fase_b", 1)
	save_antigo.set_value("medalhas", "fase_c", 0)
	save_antigo.set_value("pixels_perdidos", "fase_c", true)
	save_antigo.save(ARQUIVO_CONFIG_TESTE + ".antigo")
	var configuracao_atual: String = jogo_conquistas.arquivo_config
	jogo_conquistas.arquivo_config = ARQUIVO_CONFIG_TESTE + ".antigo"
	var save_para_migrar := ConfigFile.new()
	save_para_migrar.load(jogo_conquistas.arquivo_config)
	jogo_conquistas._migrar_medalhas(save_para_migrar)
	jogo_conquistas._migrar_medalhas(save_para_migrar)  # segunda vez não pode empurrar de novo
	_ok(
		(
			jogo_conquistas.melhor_medalha("res://fases/fase_a.tscn") == Fase.Medalha.OURO
			and jogo_conquistas.melhor_medalha("res://fases/fase_b.tscn") == Fase.Medalha.PRATA
			and (
				jogo_conquistas.melhor_medalha("res://fases/fase_c.tscn")
				== Fase.Medalha.PIXEL_PERFEITO
			)
		),
		(
			"save antigo migra: ouro e prata continuam, ouro com pixel coletado vira Pixel "
			+ "Perfeito (uma vez só)"
		)
	)
	jogo_conquistas.arquivo_config = configuracao_atual
	DirAccess.remove_absolute(ARQUIVO_CONFIG_TESTE + ".antigo")

	# Melhor tempo por fase, separado sem e com o Pixel Prismático; só melhora
	jogo_conquistas.marcar_tempo(fase_medalha, 6.5, false)
	jogo_conquistas.marcar_tempo(fase_medalha, 7.0, false)
	jogo_conquistas.marcar_tempo(fase_medalha, 8.25, true)
	_ok(
		(
			is_equal_approx(jogo_conquistas.melhor_tempo(fase_medalha, false), 6.5)
			and is_equal_approx(jogo_conquistas.melhor_tempo(fase_medalha, true), 8.25)
			and jogo_conquistas.melhor_tempo("res://fases/sem_tempo.tscn", false) == INF
		),
		"melhor tempo da fase: sem e com Pixel Prismático guardados à parte, tempo pior não substitui"
	)

	# Fase 1 e ouro em todas
	for caminho_fase in jogo_conquistas.fases:
		jogo_conquistas.marcar_ouro(caminho_fase)
	fase_conquista = await _fase_para_conquista(jogo_conquistas.fases[0])
	fase_conquista.tempo_run = 0.1
	fase_conquista._chegou(fase_conquista.slime)
	_ok(
		(
			jogo_conquistas.tem_conquista("primeiro_rastro")
			and jogo_conquistas.tem_conquista("perfeccionista")
		),
		"vencer a fase 1 com ouro em todas: PRIMEIRO RASTRO e PERFECCIONISTA"
	)
	fase_conquista.queue_free()
	await _frames(2)
	DirAccess.remove_absolute(ARQUIVO_CONFIG_TESTE)

	print("7. idioma: inglês padrão, português opcional")
	var no_jogo: Node = root.get_node("Jogo")
	var idioma_antes := TranslationServer.get_locale()
	TranslationServer.set_locale(Idioma.CODIGO_INGLES)
	_ok(
		(
			TranslationServer.translate("CONTINUAR") == "RESUME"
			and TranslationServer.translate("%d VIDAS RESTANTES") % 2 == "2 LIVES LEFT"
		),
		"em inglês os textos saem traduzidos"
	)
	no_jogo.alternar_idioma()
	_ok(
		(
			TranslationServer.get_locale().begins_with("pt")
			and TranslationServer.translate("CONTINUAR") == "CONTINUAR"
		),
		"alternar idioma vai para português (%s)" % TranslationServer.get_locale()
	)
	no_jogo.alternar_idioma()
	TranslationServer.set_locale(idioma_antes)

	print("6. medalhas, reiniciar a run e pausa (fase 01)")
	fase = await _abrir("res://fases/01_rastro.tscn")
	_ok(
		(
			fase.medalha_para(fase.tempo_ouro) == Fase.Medalha.OURO
			and fase.medalha_para(fase.tempo_ouro + 0.01) == Fase.Medalha.PRATA
			and fase.medalha_para(fase.tempo_prata) == Fase.Medalha.PRATA
			and fase.medalha_para(fase.tempo_prata + 0.01) == Fase.Medalha.FECHADO
			and fase.medalha_para(fase.tempo_prata + 60.0) == Fase.Medalha.FECHADO
		),
		"medalhas por tempo da run: ouro, prata e passagem fechada em qualquer tempo acima da prata"
	)
	slime = fase.slime
	fase.reiniciar_run()
	for indice in 240:
		await process_frame
		if fase.slime != slime and is_instance_valid(fase.slime):
			break
	await _frames(2)
	_ok(fase.run == 2, "botão de reiniciar a run gasta a run (run %d)" % fase.run)
	# Start dentro das Opções da pausa volta direto para o jogo; voltar na pausa também
	await _toque_menu("pausar")
	fase.hud._opcao = Hud.OPCOES_PAUSA.find("OPÇÕES")
	await _toque_menu("confirmar")
	var opcoes_abriram: bool = fase.hud._painel_opcoes.aberto
	await _toque_menu("pausar")
	_ok(
		(
			opcoes_abriram
			and not paused
			and not fase.hud.pausado
			and not fase.hud._painel_opcoes.aberto
		),
		"Start nas Opções da pausa volta direto para o jogo"
	)
	await _toque_menu("pausar")
	await _toque_menu("voltar_menu")
	_ok(not paused and not fase.hud.pausado, "voltar no menu de pausa volta para o jogo")
	await _toque_menu("pausar")
	_ok(paused and fase.hud.pausado, "Start pausa o jogo")
	# Pausa > REINICIAR ÚLTIMO PONTO gasta a run como o Select
	slime = fase.slime
	await _toque_menu("baixo")
	await _toque_menu("confirmar")
	for indice in 240:
		await process_frame
		if fase.slime != slime and is_instance_valid(fase.slime):
			break
	await _frames(2)
	_ok(
		not paused and fase.run == 3,
		"pausa > reiniciar último ponto gasta a run (run %d)" % fase.run
	)
	# Na última vida a opção fica desabilitada: descer pula direto para REINICIAR FASE
	await _toque_menu("pausar")
	_ok(
		fase.hud._opcoes_pausa_desabilitadas()[Hud.OPCAO_PAUSA_ULTIMO_PONTO],
		"na última vida, reiniciar último ponto fica desabilitado na pausa"
	)
	await _toque_menu("baixo")
	_ok(
		Hud.OPCOES_PAUSA[fase.hud._opcao] == "REINICIAR FASE", "navegação pula a opção desabilitada"
	)
	await _toque_menu("confirmar")
	await _frames(3)
	_ok(not paused and fase.run == 1, "pausa > reiniciar fase volta para a run 1 com as 3 vidas")
	# Passou do ouro: a luz do ralo segura o dourado, pisca leve uma vez (com som) e volta na cor
	# da passagem normal
	var script_ralo := load("res://scripts/ralo.gd")
	var e_ralo := func(no: Node) -> bool: return no.get_script() == script_ralo
	var ralo_troca: Node = fase.find_children("*", "Area2D", true, false).filter(e_ralo)[0]
	fase.slime.comecou = true
	fase.tempo_run = 0.0
	await _frames(2)
	var mostrava_ouro: bool = ralo_troca._medalha_mostrada == Fase.Medalha.OURO
	fase.tempo_run = fase.tempo_ouro + 0.5
	await _frames(2)
	var segurou_dourado: bool = (
		ralo_troca._medalha_mostrada == Fase.Medalha.OURO and ralo_troca._tempo_trocando >= 0.0
	)
	await create_timer(0.2).timeout
	_ok(
		(
			mostrava_ouro
			and segurou_dourado
			and ralo_troca._medalha_mostrada == Fase.Medalha.PRATA
			and ralo_troca._tempo_trocando < 0.0
		),
		"passou do ouro: a luz do ralo pisca uma vez e fica na cor da passagem normal"
	)
	# Ralo fechado: chega à bandeira, mas não passa de fase
	slime = fase.slime
	slime.comecou = true
	fase.tempo_run = fase.tempo_prata + 1.0
	fase._chegou(slime)
	await process_frame
	_ok(
		(
			not fase.hud._resultado.is_empty()
			and int(fase.hud._resultado["medalha"]) == Fase.Medalha.FECHADO
		),
		"chegada com a passagem fechada mostra a placa"
	)
	_ok(
		(
			(
				fase.hud._resultado["opcoes"].map(func(opcao): return opcao[1])
				== ["run", "repetir", "menu"]
			)
			and not fase.hud._resultado["opcoes"].any(func(opcao): return opcao[1] == "proxima")
		),
		"passagem fechada: tela de conclusão sem a opção de avançar"
	)
	await create_timer(0.6).timeout
	await _toque_menu("baixo")
	await _toque_menu("confirmar")
	await _frames(3)
	_ok(
		(
			fase.run == 1
			and fase.tempo_total < 0.5
			and fase.slime != slime
			and fase.hud._resultado.is_empty()
		),
		"passagem fechada > repetir fase: recomeça limpa"
	)
	# Prata ou melhor: tela oferece avançar e repetir
	slime = fase.slime
	fase.tempo_run = fase.tempo_ouro * 0.5
	fase._chegou(slime)
	await process_frame
	_ok(
		(
			fase.hud._resultado["opcoes"].map(func(opcao): return opcao[1])
			== ["proxima", "run", "repetir", "menu"]
		),
		"ouro: tela de conclusão com próxima fase, último ponto, reiniciar fase e menu inicial"
	)
	await create_timer(0.6).timeout
	await _toque_menu("baixo")
	await _toque_menu("baixo")
	await _toque_menu("confirmar")
	await _frames(3)
	_ok(
		fase.run == 1 and fase.slime != slime and fase.hud._resultado.is_empty(),
		"repetir fase depois de passar recomeça a fase"
	)
	# Placa na última vida: REINICIAR ÚLTIMO PONTO desabilitado e a seleção começa em outra opção
	slime = fase.slime
	fase.run = Fase.RUNS
	fase.tempo_run = fase.tempo_prata + 1.0
	fase._chegou(slime)
	await process_frame
	var desabilitadas: Array = fase.hud._resultado["desabilitadas"]
	_ok(
		(
			desabilitadas[0]
			and fase.hud._opcao_fim == 1
			and fase.hud._resultado["opcoes"][1][1] == "repetir"
		),
		"placa na última vida: reiniciar último ponto desabilitado, começa em reiniciar fase"
	)
	fase.escolher_fim("repetir")
	await _frames(3)
	_soltar()
	fase.queue_free()
	await _frames(2)

	print("14. menu inicial, opções (volume, tela cheia, idioma, trocar botões) e conquistas")
	var jogo_menu: Node = root.get_node("Jogo")
	jogo_menu.definir_volume_passos(0)
	var indice_mestre := AudioServer.get_bus_index("Master")
	_ok(
		jogo_menu.obter_volume_passos() == 0 and AudioServer.is_bus_mute(indice_mestre),
		"volume 0 deixa o barramento Master mudo"
	)
	jogo_menu.definir_volume_passos(6)
	_ok(
		jogo_menu.obter_volume_passos() == 6 and not AudioServer.is_bus_mute(indice_mestre),
		"ajustar volume para 60% desmuta e aplica no Master"
	)

	var codigo_vibracao: String = jogo_menu.codigo_vibracao_web(0.45, 0.7, 0.16)
	_ok(
		(
			codigo_vibracao.contains('playEffect("dual-rumble",{duration:160,')
			and codigo_vibracao.contains("weakMagnitude:0.450,strongMagnitude:0.700}")
		),
		"vibração na web: JavaScript do dual-rumble com duração em ms e forças"
	)
	var cheia_antes: bool = jogo_menu.esta_tela_cheia()
	jogo_menu.alternar_tela_cheia()
	_ok(jogo_menu.esta_tela_cheia() != cheia_antes, "alternar tela cheia muda o estado salvo")
	jogo_menu.definir_tela_cheia(false)

	# Remapeamento de botões com troca automática em conflito e restauração do padrão
	jogo_menu.definir_tecla_acao("pulo", KEY_SPACE)
	_ok(
		(
			jogo_menu.obter_tecla_principal("pulo") == KEY_SPACE
			and jogo_menu.rotulo_tecla_acao("pulo") == "SPACE"
		),
		"trocar tecla de pulo atualiza ação e rótulo"
	)
	jogo_menu.definir_tecla_acao("atravessar", KEY_SPACE)
	_ok(
		(
			jogo_menu.obter_tecla_principal("atravessar") == KEY_SPACE
			and jogo_menu.obter_tecla_principal("pulo") == KEY_X
		),
		"conflito de tecla troca automaticamente as duas ações"
	)
	jogo_menu.definir_controle_acao("pulo", "botao", JOY_BUTTON_B)
	var familia_menu: int = jogo_menu.familia_controle
	jogo_menu.familia_controle = SCRIPT_JOGO.FamiliaControle.NINTENDO
	var rotulo_nintendo: String = jogo_menu.rotulo_controle_acao("pulo")
	jogo_menu.familia_controle = SCRIPT_JOGO.FamiliaControle.XBOX
	var rotulo_xbox: String = jogo_menu.rotulo_controle_acao("pulo")
	_ok(
		rotulo_nintendo == "A" and rotulo_xbox == "B",
		"trocar botão do controle mostra o rótulo da família (Nintendo A, Xbox B)"
	)
	jogo_menu.restaurar_controles_padrao()
	jogo_menu.familia_controle = SCRIPT_JOGO.FamiliaControle.NINTENDO
	var rotulo_restaurado: String = jogo_menu.rotulo_controle_acao("pulo")
	jogo_menu.familia_controle = familia_menu
	_ok(
		jogo_menu.obter_tecla_principal("pulo") == KEY_C and rotulo_restaurado == "B",
		"restaurar padrão devolve teclado e controle originais"
	)

	var cena_inicio: Node = load(CENA_INICIO).instantiate()
	root.add_child(cena_inicio)
	await _frames(3)
	# COMEÇAR JOGO abre a lista de fases: vencidas (prata
	# ou melhor) e a seguinte entram; as outras recusam
	jogo_menu.marcar_medalha(jogo_menu.fases[0], Fase.Medalha.PRATA)
	await _toque_menu("confirmar")
	var painel_fases: PainelFases = cena_inicio._painel_fases
	_ok(
		(
			painel_fases.aberto
			and painel_fases._selecao == 1
			and painel_fases.quantidade_vencidas() == 1
			and painel_fases._liberada(1)
			and not painel_fases._liberada(2)
			and painel_fases._nomes[0] == "1. " + jogo_menu.tr(jogo_menu.nome_da_fase(0))
			and not painel_fases._nomes[0].is_empty()
		),
		(
			"COMEÇAR JOGO abre a lista na próxima fase (a seguinte à vencida), numerada pela ordem "
			+ "dos arquivos"
		)
	)
	await _toque_menu("baixo")
	await _toque_menu("confirmar")
	_ok(
		painel_fases.aberto and painel_fases._selecao == 3,
		"fase trancada não entra (continua na lista)"
	)
	await _toque_menu("voltar_menu")
	_ok(not painel_fases.aberto, "ESC / voltar fecha a lista de fases")
	await _toque_menu("baixo")
	await _toque_menu("confirmar")
	_ok(
		cena_inicio._painel_conquistas.aberto,
		"menu inicial > CONQUISTAS abre o painel de conquistas"
	)
	await _toque_menu("voltar_menu")
	_ok(not cena_inicio._painel_conquistas.aberto, "ESC / voltar fecha o painel de conquistas")
	await _toque_menu("baixo")
	await _toque_menu("confirmar")
	_ok(
		(
			cena_inicio._painel_opcoes.aberto
			and cena_inicio._painel_opcoes.pagina == PainelOpcoes.Pagina.PRINCIPAL
		),
		"menu inicial > OPÇÕES abre o painel de opções"
	)
	await _toque_menu("direita")
	_ok(jogo_menu.obter_volume_passos() == 7, "seta direita no item Volume aumenta para 70%")
	await _toque_menu("voltar_menu")
	_ok(not cena_inicio._painel_opcoes.aberto, "ESC / voltar fecha o painel de opções")
	cena_inicio.queue_free()
	await _frames(2)

	print("15. amortecimento de queda da slime (contato -> esmagamento -> rebote)")
	var fase_pouso := await _abrir("res://fases/01_rastro.tscn")
	var slime_pouso := fase_pouso.slime
	slime_pouso.global_position = Vector2(3 * TILE + 8.0, 5 * TILE)
	slime_pouso.velocity = Vector2(0.0, 360.0)
	slime_pouso._no_chao_antes = false
	var poses_pouso := {}
	for quadro in 45:
		await physics_frame
		if slime_pouso.is_on_floor():
			poses_pouso[slime_pouso._pose_corpo()] = true
	_ok(
		(
			poses_pouso.has(Slime.Pose.POUSO_CONTATO)
			and poses_pouso.has(Slime.Pose.POUSO)
			and poses_pouso.has(Slime.Pose.POUSO_PESADO)
			and poses_pouso.has(Slime.Pose.POUSO_REBOTE)
		),
		"queda forte passa por contato, pouso, esmagamento pesado e rebote elástico"
	)
	fase_pouso.queue_free()
	await _frames(2)

	print("16. olhar o mapa: Q/R3 + direções ou analógico direito movem a câmera, soltou volta")
	var fase_olhar := await _abrir("res://fases/04_parede.tscn")
	var slime_olhar := fase_olhar.slime
	await _frames(45)  # deixa a slime assentar no chão antes de medir que ela não anda
	var camera_antes := fase_olhar.camera.global_position
	var posicao_slime_antes := slime_olhar.global_position
	Input.action_press("olhar")
	Input.action_press("direita")
	await _frames(30)
	_ok(
		fase_olhar.camera.global_position.x > camera_antes.x + 40.0,
		(
			"segurar Olhar + direita leva a câmera para a direita (%.0f -> %.0f)"
			% [camera_antes.x, fase_olhar.camera.global_position.x]
		)
	)
	_ok(
		(
			absf(slime_olhar.global_position.x - posicao_slime_antes.x) < 1.0
			and not slime_olhar.comecou
		),
		(
			"olhando, a slime não anda e o cronômetro não começa (andou %.1f px, começou: %s)"
			% [slime_olhar.global_position.x - posicao_slime_antes.x, slime_olhar.comecou]
		)
	)
	_soltar()
	await _frames(90)
	_ok(fase_olhar.camera.deslocamento_olhar == Vector2.ZERO, "soltou: a câmera volta para a slime")
	# para cima: a câmera já está no fundo do mapa nesta fase
	Input.action_press("camera_cima", 1.0)
	await _frames(20)
	_ok(
		fase_olhar.camera.deslocamento_olhar.y < -10.0,
		(
			"analógico direito move a câmera sem segurar nada (%.0f px)"
			% fase_olhar.camera.deslocamento_olhar.y
		)
	)
	Input.action_release("camera_cima")
	fase_olhar.queue_free()
	await _frames(2)

	print("17. parede falsa: mesma cara da terra, sem colisão, fica oca quando a slime entra")
	var todas_com_parede_falsa := true
	for arquivo_fase in DirAccess.get_files_at("res://fases"):
		if arquivo_fase.ends_with(".tscn"):
			var instancia_fase: Node = load("res://fases/" + arquivo_fase).instantiate()
			var camada_falsa := instancia_fase.get_node_or_null("ParedeFalsa") as TileMapLayer
			if not camada_falsa is ParedeFalsa or camada_falsa.collision_enabled:
				todas_com_parede_falsa = false
				print("    sem camada ParedeFalsa sem colisão: ", arquivo_fase)
			instancia_fase.free()
	_ok(
		todas_com_parede_falsa,
		"toda fase tem a camada ParedeFalsa (sem colisão) pronta para pintar"
	)
	var fase_falsa: Fase = _instanciar_sem_extras("res://fases/04_parede.tscn")
	var camada_parede: TileMapLayer = fase_falsa.get_node("ParedeFalsa")
	for celula_falsa in [
		Vector2i(6, 13), Vector2i(7, 13), Vector2i(6, 14), Vector2i(7, 14), Vector2i(8, 10)
	]:
		camada_parede.set_cell(celula_falsa, 0, Vector2i(0, 0))
	root.add_child(fase_falsa)
	await _frames(8)
	_ok(
		fase_falsa.paredes_falsas.size() == 2 and not camada_parede.visible,
		"trechos separados viram paredes falsas separadas (%d)" % fase_falsa.paredes_falsas.size()
	)
	_ok(
		fase_falsa.vazio(Vector2i(6, 13)) and fase_falsa.escondida(Vector2i(8, 10)),
		"parede falsa não é terreno (sem gosma, sem portal) e esconde o que está atrás"
	)
	Input.action_press("direita")
	await _frames(90)
	_soltar()
	var trecho_atravessado: ParedeFalsa = (
		fase_falsa.paredes_falsas[0]
		if fase_falsa.paredes_falsas[0].contem(Vector2i(6, 13))
		else fase_falsa.paredes_falsas[1]
	)
	var trecho_longe: ParedeFalsa = (
		fase_falsa.paredes_falsas[1]
		if trecho_atravessado == fase_falsa.paredes_falsas[0]
		else fase_falsa.paredes_falsas[0]
	)
	_ok(
		fase_falsa.slime.global_position.x > 8 * TILE + 4.0,
		"a slime atravessa a parede falsa andando (x=%.0f)" % fase_falsa.slime.global_position.x
	)
	_ok(
		trecho_atravessado.revelada and not trecho_longe.revelada,
		"entrar revela só o trecho em que entrou"
	)
	_ok(
		not fase_falsa.escondida(Vector2i(6, 13)) and fase_falsa.escondida(Vector2i(8, 10)),
		"revelado deixa de esconder; o outro trecho continua escondendo"
	)
	fase_falsa.queue_free()
	await _frames(2)

	print(
		(
			"18. modo debug: só em dev, menu inicial/pausa, massa/vidas infinitas, relógio "
			+ "trancado e save protegido"
		)
	)
	var jogo_debug: Node = root.get_node("Jogo")
	jogo_debug.desligar_todo_debug()
	# Simula build de lançamento: botão e opções somem completamente
	jogo_debug.debug_forcado = 0
	jogo_debug.debug_massa_infinita = true
	_ok(
		not jogo_debug.debug_disponivel() and not jogo_debug.debug_massa_infinita_ativa(),
		"build de lançamento: modo debug indisponível mesmo se flag estiver marcada"
	)
	var inicio_lancamento: Node = load(CENA_INICIO).instantiate()
	root.add_child(inicio_lancamento)
	await _frames(2)
	_ok(
		inicio_lancamento._quantidade_botoes_inicio(jogo_debug) == 3,
		"build de lançamento: menu inicial sem botão DEBUG"
	)
	inicio_lancamento.queue_free()
	await _frames(2)
	var fase_lancamento := await _abrir("res://fases/01_rastro.tscn")
	_ok(
		not fase_lancamento.hud._opcoes_pausa_atuais().has("DEBUG"),
		"build de lançamento: menu de pausa sem botão DEBUG"
	)
	fase_lancamento.queue_free()
	await _frames(2)

	# Build de desenvolvimento: menu inicial e pausa têm DEBUG, chaves funcionam
	jogo_debug.desligar_todo_debug()
	jogo_debug.debug_forcado = 1
	var inicio_dev: Node = load(CENA_INICIO).instantiate()
	root.add_child(inicio_dev)
	await _frames(3)
	_ok(
		inicio_dev._quantidade_botoes_inicio(jogo_debug) == 4,
		"build de dev: menu inicial tem botão DEBUG"
	)
	# Navega até DEBUG (índice 3) e liga todas as chaves pelo controle/teclado
	await _toque_menu("cima")
	await _toque_menu("confirmar")
	_ok(inicio_dev._painel_debug.aberto, "menu inicial > DEBUG abre o painel de debug")
	await _toque_menu("direita")  # massa infinita
	await _toque_menu("baixo")
	await _toque_menu("confirmar")  # vidas infinitas
	await _toque_menu("baixo")
	await _toque_menu("direita")  # trancar relógio
	await _toque_menu("baixo")
	await _toque_menu("confirmar")  # liberar fases
	_ok(
		(
			jogo_debug.debug_massa_infinita_ativa()
			and jogo_debug.debug_vidas_infinitas_ativas()
			and jogo_debug.debug_relogio_trancado()
			and jogo_debug.debug_fases_liberadas()
		),
		"chaves do painel de debug ligam por controle/teclado"
	)
	# Slime Dourada pelo debug: veste sem as conquistas e desliga junto com o resto
	await _toque_menu("baixo")
	await _toque_menu("confirmar")
	_ok(
		jogo_debug.obter_debug("slime_dourada") and SlimeReal.ativa,
		"debug SLIME DOURADA veste a Slime Dourada sem as conquistas"
	)
	# Linha das telas: baixo cai na TELA FINAL, direita vai para AGRADECIMENTOS, baixo segue
	await _toque_menu("baixo")
	var painel_debug: PainelDebug = inicio_dev._painel_debug
	var primeira_tela := PainelDebug.OPCOES.size()
	_ok(painel_debug._selecao == primeira_tela, "debug: baixo depois das chaves cai na TELA FINAL")
	await _toque_menu("direita")
	_ok(
		painel_debug._selecao == primeira_tela + 1,
		"debug: direita na linha das telas vai para AGRADECIMENTOS"
	)
	await _toque_menu("baixo")
	_ok(
		painel_debug._selecao == primeira_tela + PainelDebug.TELAS.size(),
		"debug: baixo na linha das telas vai para DESLIGAR TUDO"
	)
	await _toque_menu("cima")
	_ok(painel_debug._selecao == primeira_tela, "debug: cima volta para a linha das telas")
	for indice in 3:
		await _toque_menu("cima")
	# Persistência: opções salvas em [debug] são recarregadas em dev e ignoradas em lançamento
	var configuracao_debug := ConfigFile.new()
	configuracao_debug.load(ARQUIVO_CONFIG_TESTE)
	jogo_debug.debug_massa_infinita = false
	jogo_debug.debug_vidas_infinitas = false
	jogo_debug.debug_trancar_relogio = false
	jogo_debug.debug_liberar_fases = false
	jogo_debug.debug_slime_dourada = false
	jogo_debug._carregar_debug(configuracao_debug)
	_ok(
		(
			jogo_debug.debug_massa_infinita_ativa()
			and jogo_debug.debug_vidas_infinitas_ativas()
			and jogo_debug.debug_relogio_trancado()
			and jogo_debug.debug_fases_liberadas()
			and jogo_debug.obter_debug("slime_dourada")
		),
		"opções de debug ficam salvas e voltam ao abrir o jogo em dev"
	)
	jogo_debug.desligar_todo_debug()
	_ok(not SlimeReal.ativa, "desligar tudo no debug tira a Slime Dourada")
	jogo_debug._carregar_debug(configuracao_debug)
	jogo_debug.debug_forcado = 0
	_ok(
		not jogo_debug.debug_massa_infinita_ativa() and not jogo_debug.debug_fases_liberadas(),
		"build de lançamento ignora opções de debug mesmo salvas no config.cfg"
	)
	jogo_debug.debug_forcado = 1
	await _toque_menu("voltar_menu")
	_ok(not inicio_dev._painel_debug.aberto, "voltar fecha o painel de debug")
	# Com LIBERAR FASES ligado, todas as fases ficam abertas no painel de fases
	inicio_dev._painel_fases.abrir(jogo_debug)
	_ok(
		inicio_dev._painel_fases._liberada(jogo_debug.fases.size() - 1),
		"debug LIBERAR FASES abre a última fase no seletor"
	)
	inicio_dev._painel_fases.fechar()
	inicio_dev.queue_free()
	await _frames(2)

	# Dentro da fase: pausa abre debug, massa infinita não gasta, relógio trancado não anda,
	# vidas infinitas mantém gosma e não perde vida, e o save fica protegido
	DirAccess.remove_absolute(ARQUIVO_CONFIG_TESTE)
	var fase_debug := await _abrir("res://fases/01_rastro.tscn")
	_ok(
		fase_debug.hud._opcoes_pausa_atuais().has("DEBUG"),
		"build de dev: menu de pausa tem opção DEBUG"
	)
	await _toque_menu("pausar")
	await _toque_menu("cima")
	await _toque_menu("confirmar")
	_ok(fase_debug.hud._painel_debug.aberto, "pausa > DEBUG abre o painel de debug")
	await _toque_menu("voltar_menu")
	await _toque_menu("pausar")
	await _frames(2)
	Input.action_press("direita")
	await _frames(35)
	_soltar()
	_ok(
		(
			fase_debug.slime.comecou
			and fase_debug.rastro.faces.size() > 0
			and is_equal_approx(fase_debug.slime.massa, fase_debug.slime.massa_maxima)
		),
		(
			"massa infinita: pinta rastro normalmente sem perder massa (massa=%.1f, faces=%d)"
			% [fase_debug.slime.massa, fase_debug.rastro.faces.size()]
		)
	)
	_ok(
		is_equal_approx(fase_debug.tempo_run, 0.0) and is_equal_approx(fase_debug.tempo_total, 0.0),
		(
			"trancar relógio: cronômetros ficam parados mesmo com a slime andando (run=%.2f, total=%.2f)"
			% [fase_debug.tempo_run, fase_debug.tempo_total]
		)
	)
	var faces_antes_reinicio := fase_debug.rastro.faces.size()
	var slime_antes_reinicio := fase_debug.slime
	fase_debug.run = Fase.RUNS
	_ok(
		not fase_debug.hud._na_ultima_vida(),
		"vidas infinitas: opção de reiniciar último ponto segue habilitada mesmo na run 3"
	)
	fase_debug.reiniciar_run()
	for quadro_espera in 240:
		await process_frame
		if fase_debug.slime != slime_antes_reinicio and is_instance_valid(fase_debug.slime):
			break
	await _frames(2)
	_ok(
		fase_debug.run == Fase.RUNS and fase_debug.rastro.faces.size() >= faces_antes_reinicio,
		(
			(
				"vidas infinitas: repetir run mantém a gosma e não gasta vida nem limpa a fase "
				+ "(run=%d, faces=%d)"
			)
			% [fase_debug.run, fase_debug.rastro.faces.size()]
		)
	)
	fase_debug._chegou(fase_debug.slime)
	await process_frame
	_ok(
		(
			bool(fase_debug.hud._resultado.get("debug", false))
			and jogo_debug.melhor_medalha(fase_debug.scene_file_path) == -1
			and jogo_debug.melhor_tempo(fase_debug.scene_file_path, false) == INF
		),
		"chegada com debug ativo avisa na placa e não grava medalha nem recorde no save"
	)
	fase_debug.queue_free()
	await _frames(2)
	jogo_debug.desligar_todo_debug()
	jogo_debug.debug_forcado = -1

	print(
		"19. apresentação da câmera ao entrar na fase (zoom até a bandeira, volta mais rápido, pulável)"
	)
	Fase.apresentar_ao_entrar = true
	var fase_abertura: Fase = _instanciar_sem_extras("res://fases/04_parede.tscn")
	root.add_child(fase_abertura)
	await _frames(3)
	_ok(fase_abertura.em_apresentacao(), "ao entrar na fase, a apresentação da câmera começa ativa")
	var posicao_inicial_camera := fase_abertura.camera.global_position
	# Avança até o foco na bandeira (pausa inicial + ida + metade do foco)
	fase_abertura.camera._atualizar_apresentacao(
		(
			CameraFase.APRESENTACAO_PAUSA_INICIAL
			+ CameraFase.APRESENTACAO_IDA
			+ CameraFase.APRESENTACAO_FOCO_BANDEIRA * 0.5
		)
	)
	_ok(
		(
			fase_abertura.camera.global_position.distance_to(posicao_inicial_camera) > 40.0
			and fase_abertura.camera.zoom.x > CameraFase.ZOOM_NORMAL + 0.05
		),
		(
			"apresentação leva a câmera até a bandeira com zoom gentil (zoom=%.2f)"
			% fase_abertura.camera.zoom.x
		)
	)
	_ok(
		not fase_abertura.slime.comecou and is_equal_approx(fase_abertura.tempo_run, 0.0),
		"durante a apresentação, o cronômetro fica zerado e a slime aguarda"
	)
	# Avança o restante até terminar a volta
	fase_abertura.camera._atualizar_apresentacao(
		CameraFase.APRESENTACAO_FOCO_BANDEIRA + CameraFase.APRESENTACAO_VOLTA
	)
	await _frames(2)
	_ok(
		(
			not fase_abertura.em_apresentacao()
			and is_equal_approx(fase_abertura.camera.zoom.x, CameraFase.ZOOM_NORMAL)
			and (
				fase_abertura.camera.get_screen_center_position().distance_to(
					posicao_inicial_camera
				)
				< 4.0
			)
		),
		"ao terminar, devolve o controle na slime com o zoom normal"
	)
	fase_abertura.reiniciar_fase()
	await _frames(2)
	_ok(not fase_abertura.em_apresentacao(), "reiniciar fase não repete a apresentação")
	fase_abertura.queue_free()
	await _frames(2)

	var fase_pular: Fase = _instanciar_sem_extras("res://fases/01_rastro.tscn")
	root.add_child(fase_pular)
	await _frames(3)
	fase_pular.camera.tempo_apresentacao = CameraFase.APRESENTACAO_CARENCIA_PULO + 0.1
	await _toque_menu("direita")
	_ok(fase_pular.em_apresentacao(), "mexer (direita) não pula a apresentação")
	await _toque_menu("pulo")
	_ok(not fase_pular.em_apresentacao(), "o botão de Pulo pula a apresentação imediatamente")
	fase_pular.queue_free()
	await _frames(2)
	Fase.apresentar_ao_entrar = false

	# Portal na beirada (1 px apoiado na quina do bloco): centro fora do bloco, mas pé ainda em cima
	var fase_beirada := await _abrir("res://tools/fase_portal_teste.tscn")
	# Coluna 14..16, linha 10 é o bloco isolado (ou parede): pinta topo e face esquerda de (26, 13)
	var celula_beirada := Vector2i(26, 13)
	fase_beirada.terreno.set_cell(celula_beirada, 0, Vector2i(0, 0))
	fase_beirada.terreno.set_cell(celula_beirada + Vector2i.DOWN, -1)
	fase_beirada.rastro.pintar(celula_beirada, Rastro.CIMA)
	fase_beirada.rastro.pintar(celula_beirada, Rastro.ESQUERDA)
	var origem_beirada := Vector2(
		float(celula_beirada.x * TILE) - 5.0, float(celula_beirada.y * TILE) - 6.0
	)
	var portal_beirada := fase_beirada.buscar_portal(origem_beirada, Vector2.DOWN, 18.0)
	_ok(
		portal_beirada.has("destino"),
		"apoiada só por 1 px na beirada do bloco ainda encontra o portal para baixo"
	)
	fase_beirada.queue_free()
	await _frames(2)

	# Portal diagonal cujo caminho corta pedra fora de todos os enquadramentos (fase 1: do chão de
	# cima até a sala de baixo): a travessia não conta como queda
	var fase_diagonal := await _abrir("res://fases/01_rastro.tscn")
	var usado_diagonal := fase_diagonal.terreno.get_used_rect()
	for x in range(usado_diagonal.position.x, usado_diagonal.end.x):
		for y in range(usado_diagonal.position.y, usado_diagonal.end.y):
			for lado in 4:
				fase_diagonal.rastro.pintar(Vector2i(x, y), lado)
	var slime_diagonal := fase_diagonal.slime
	slime_diagonal.global_position = Vector2(24, 186)
	var portal_diagonal := fase_diagonal.buscar_portal(
		slime_diagonal.global_position, Vector2(1, 1).normalized(), 20.0
	)
	var passa_por_fora := false
	for amostra in 32:
		var ponto_caminho: Vector2 = slime_diagonal.global_position.lerp(
			portal_diagonal.get("destino", slime_diagonal.global_position), float(amostra) / 31.0
		)
		passa_por_fora = passa_por_fora or fase_diagonal.fora_da_fase(ponto_caminho)
	_ok(
		portal_diagonal.has("destino") and passa_por_fora,
		"fase 1: portal diagonal passa por fora dos enquadramentos"
	)
	if portal_diagonal.has("destino"):
		slime_diagonal._direcao_portal = portal_diagonal["direcao"]
		slime_diagonal._entrar_portal(portal_diagonal)
		await _frames(40)
		_ok(
			is_instance_valid(slime_diagonal) and slime_diagonal.estado != Slime.Estado.MORTO,
			"atravessar por fora dos enquadramentos não mata (só a saída conta)"
		)
	fase_diagonal.queue_free()
	await _frames(2)

	DirAccess.remove_absolute(ARQUIVO_CONFIG_TESTE)
	print("\n%s" % ("TUDO OK" if falhas == 0 else "%d FALHA(S)" % falhas))
	quit(falhas)
