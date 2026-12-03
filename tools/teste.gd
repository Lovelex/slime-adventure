extends SceneTree
## Suíte de testes sem janela:
##   - Sem espinhos, sem agarrar, tile único sólido e mapeamento Nintendo 8BitDo;
##   - Movimento, pulo variável, wall slide e wall jump estilo Super Meat Boy;
##   - Rastro gratuito na 2ª passagem e ciclo de 3 runs;
##   - Andar / correr com aceleração (sem dash);
##   - Atravessar (Portal de Gosma): brilha a até 12 px da gosma, atravessa de graça com gosma
##     na entrada E na saída (parede e quina em diagonal), sem gosma na saída não brilha nem deixa
##     atravessar, e abre coyote generoso para emendar pulo no ar;
##   - Pixel voltando ao início entre runs e cronômetros total/run.
## Uso: godot --headless --path . -s tools/teste.gd

const TILE := 16
var falhas := 0
const ARQUIVO_CONFIG_TESTE := "user://config_teste.cfg"


func _initialize() -> void:
	_preparar_jogo.call_deferred()


func _preparar_jogo() -> void:
	# O autoload Jogo pode já existir aqui; se não, cria um. Em todo caso, usa um save só de teste
	var jogo: Node = root.get_node_or_null("Jogo")
	if jogo == null:
		jogo = load("res://scripts/jogo.gd").new()
		jogo.name = "Jogo"
		root.add_child(jogo)
	jogo.arquivo_config = ARQUIVO_CONFIG_TESTE  # nunca mexe no save de verdade do jogador
	DirAccess.remove_absolute(ARQUIVO_CONFIG_TESTE)
	_rodar()


## Fase pronta para testar a chegada (com_bloco: um Bloco de Chave trancado no ar, longe de tudo)
func _fase_para_conquista(caminho_fase: String, com_bloco := false) -> Fase:
	var fase_nova: Fase = load(caminho_fase).instantiate()
	if com_bloco:
		var bloco: BlocoChave = load("res://cenas/bloco_chave.tscn").instantiate()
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
	for acao in ["esquerda", "direita", "cima", "baixo", "pulo", "correr", "atravessar"]:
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
	var fase: Fase = load(caminho).instantiate()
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
	print("1. regras simples, tile único e controles Nintendo 8BitDo")
	_ok(not InputMap.has_action("agarrar"), "não existe botão de agarrar (parede automática SMB)")
	_ok(_tem_botao_controle("pulo", JOY_BUTTON_A), "controle 8BitDo: B (baixo) mapeado para pulo")
	_ok(not InputMap.has_action("dash"), "não existe mais dash")
	_ok(_tem_botao_controle("correr", JOY_BUTTON_X), "controle 8BitDo: Y (esquerda) mapeado para correr")
	_ok(_tem_botao_controle("atravessar", JOY_BUTTON_Y) and _tem_botao_controle("atravessar", JOY_BUTTON_RIGHT_SHOULDER), "controle 8BitDo: X e R mapeados para atravessar")
	_ok(_tem_botao_controle("confirmar", JOY_BUTTON_START) and _tem_botao_controle("confirmar", JOY_BUTTON_B), "controle 8BitDo: Start e A confirmam telas")
	_ok(_tem_botao_controle("reiniciar_run", JOY_BUTTON_BACK), "controle 8BitDo: Select reinicia a run")
	_ok(_tem_botao_controle("pausar", JOY_BUTTON_START), "controle 8BitDo: Start pausa")
	# Daqui em diante o teste não pode ouvir um controle de verdade conectado (o jogador pode estar jogando)
	for acao in InputMap.get_actions():
		for evento in InputMap.action_get_events(acao):
			if evento is InputEventJoypadButton or evento is InputEventJoypadMotion:
				InputMap.action_erase_event(acao, evento)

	for caminho in ["res://fases/01_rastro.tscn", "res://fases/02_parede.tscn", "res://fases/03_portal.tscn"]:
		var fase_teste: Fase = load(caminho).instantiate()
		root.add_child(fase_teste)
		await _frames(2)
		var somente_solido := true
		for celula in fase_teste.terreno.get_used_cells():
			if fase_teste.tipo(celula) != "solido":
				somente_solido = false
		_ok(somente_solido, "somente tile solido (sem espinho/bloco Celeste) em %s" % caminho.get_file())
		fase_teste.queue_free()
		await _frames(2)

	print("2. corrida SMB, rastro gratuito e pulo variável (fase 01)")
	var fase := await _abrir("res://fases/01_rastro.tscn")
	var slime := fase.slime
	_ok(slime.is_on_floor(), "nasce apoiada no chão")
	var x_inicial := slime.global_position.x
	Input.action_press("direita")
	await _frames(2)
	_ok(slime.velocity.x > 0.0 and slime.velocity.x < 60.0, "arranca com aceleração, sem velocidade cheia na hora (vx=%.0f)" % slime.velocity.x)
	await _frames(ceili(18 / slime.ritmo))  # mesmo tempo no relógio da slime
	var dist_ida := slime.global_position.x - x_inicial
	_ok(dist_ida > 35.0 and slime.velocity.x <= slime.velocidade_andar * slime.bonus_rastro + 1.0, "andar sem o botão Correr fica na velocidade de andar (vx=%.0f)" % slime.velocity.x)
	var faces_pintadas := fase.rastro.faces.size()
	var massa_apos_ida := slime.massa
	_ok(faces_pintadas >= 4 and massa_apos_ida < 100.0, "pinta o chão (%d faces) e gasta massa (%.1f)" % [faces_pintadas, massa_apos_ida])
	_soltar()
	await _frames(8)

	var massa_antes_volta := slime.massa
	Input.action_press("esquerda")
	await _frames(15)
	_soltar()
	_ok(is_equal_approx(slime.massa, massa_antes_volta), "andar sobre o próprio rastro não gasta massa (%.1f -> %.1f)" % [massa_antes_volta, slime.massa])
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
	_ok(y_inicial - topo_alto > 36.0, "pulo cheio vence 2 blocos com folga (subiu %.0f px)" % (y_inicial - topo_alto))
	_ok((y_inicial - topo_alto) - (y_inicial - topo_curto) > 22.0, "soltar o pulo corta a subida na hora (curto: %.0f px)" % (y_inicial - topo_curto))

	await _posicionar(fase, Vector2i(1, 11))
	Input.action_press("direita")
	Input.action_press("correr")
	await _frames(30)
	_ok(slime.velocity.x > slime.velocidade_andar + 30.0, "segurar Correr embala acima de andar (vx=%.0f)" % slime.velocity.x)
	_soltar()
	fase.queue_free()
	await _frames(2)

	print("3. wall slide e wall jump estilo Super Meat Boy (fase 02)")
	fase = await _abrir("res://fases/02_parede.tscn")
	slime = fase.slime
	slime.global_position = Vector2(10 * TILE - 8.0, 9 * TILE + 5.0)
	slime.velocity = Vector2(120.0, 180.0)
	slime._tempo_coyote = 0.0
	Input.action_press("direita")
	await _frames(10)
	_ok(slime.deslizando_parede == 1, "segurar contra a parede entra em wall slide automático")
	_ok(slime.velocity.y <= slime.velocidade_deslize + 5.0 and slime.velocity.y > 40.0, "velocidade de deslize controlada (vy = %.0f px/s)" % slime.velocity.y)
	await _toque("pulo")
	await _frames(2)
	_ok(slime.velocity.x < -slime.parede_pulo_x * 0.9 and slime.velocity.y < -slime.parede_pulo_y * 0.9, "wall jump chuta para fora e para cima (vx=%.0f, vy=%.0f)" % [slime.velocity.x, slime.velocity.y])
	_soltar()

	slime.global_position = Vector2(10 * TILE - 6.0 - 4.0, 9 * TILE + 5.0)
	slime.velocity = Vector2(0, 40.0)
	slime._tempo_coyote = 0.0
	slime._tempo_coyote_parede = 0.0
	slime._tempo_forca = 0.0
	await _frames(2)
	Input.action_press("pulo")
	await _frames(2)
	_ok(slime.velocity.x < -slime.parede_pulo_x * 0.9 and slime.velocity.y < -slime.parede_pulo_y * 0.9, "wall jump aceita margem de 4 px da parede (vx=%.0f, vy=%.0f)" % [slime.velocity.x, slime.velocity.y])
	_soltar()
	fase.queue_free()
	await _frames(2)

	print("4. Atravessar (Portal de Gosma): brilho, parede, batida, quina e combo (fase 03)")
	fase = await _abrir("res://fases/03_portal.tscn")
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
	_ok(slime.estado == Slime.Estado.NORMAL, "gosma só na entrada: Atravessar não faz nada (não morre)")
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
	_ok(slime.mira_portal.has("destino") and slime.mira_portal.has("saida"), "a 11 px já brilha e a mira conhece a saída (tracejado)")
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
	_ok(entrou_portal and saiu_portal and slime.global_position.x > 13 * TILE, "entrada + saída pintadas: atravessa a parede (x=%.0f)" % slime.global_position.x)
	_ok(massa_antes - slime.massa < 0.01, "atravessar não gasta massa (%.1f -> %.1f)" % [massa_antes, slime.massa])

	# Coyote generoso: pula no ar depois de sair e, correndo, alcança a ilha da bandeira
	await _frames(6)
	Input.action_press("pulo")
	await _frames(2)
	_ok(slime.velocity.y < -250.0, "coyote generoso permite pular no ar após sair do portal")
	var alcancou_ilha := false
	for indice in 70:
		await physics_frame
		if slime.global_position.x >= 28 * TILE and slime.is_on_floor():
			alcancou_ilha = true
			break
	_ok(alcancou_ilha, "Atravessar + pulo pós-portal correndo alcança a ilha da bandeira (x=%.0f)" % slime.global_position.x)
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
		_ok(slime.velocity.y < -slime.pulo * 0.8, "pulou no coyote pós-portal (vy %.0f)" % slime.velocity.y)
		_soltar()
		if sentido > 0.0:
			_ok(velocidade_x_pulo >= slime.portal_pulo_horizontal - 1.0, "pulo pós-portal no mesmo sentido mantém o embalo (vx %.0f -> %.0f)" % [velocidade_x_saida, velocidade_x_pulo])
		else:
			_ok(velocidade_x_pulo > 0.0 and velocidade_x_pulo <= velocidade_x_saida, "pulo pós-portal pro lado oposto freia, sem inverter o embalo (vx %.0f -> %.0f)" % [velocidade_x_saida, velocidade_x_pulo])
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
	_ok(entrou_segurando, "segurar Atravessar andando até a gosma entra no portal sem apertar de novo")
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
		entrou_quina and saiu_quina and slime.global_position.x > 15 * TILE and slime.global_position.y > 10 * TILE,
		"diagonal pra baixo corta a quina com gosma e sai do outro lado (%.0f, %.0f)" % [slime.global_position.x, slime.global_position.y]
	)

	# 4E. Persistência entre runs e limpeza ao reiniciar
	var massa_salva := slime.massa
	slime.massa = slime.massa_lupa
	var pixels_lupa := slime.pixels()
	slime.massa = slime.massa_ultimo_pixel
	_ok(pixels_lupa > 1 and slime.pixels() == 1, "lupa conta os pixels (%d px ao aparecer, 1 px no fim)" % pixels_lupa)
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
	_ok(fase.hud._aviso == "%d VIDAS RESTANTES" and fase.hud._aviso_numero == 2, "morrer na 1ª run avisa 2 vidas restantes")
	_ok(fase.run == 2 and fase.rastro.faces.size() >= quantidade_rastro, "run 2 começa mantendo todo o rastro da run 1")
	_ok(not fase.slime.comecou and fase.tempo_run == 0.0 and absf(fase.tempo_total - total_antes) < 0.001,
		"nova run: cronômetros parados (run zerada, total mantido) até o jogador se mexer")
	await _toque("direita")
	await _frames(3)
	_ok(fase.tempo_run > 0.0 and fase.tempo_total > total_antes, "primeiro comando da nova run religa os cronômetros")
	# Última run: sem animação, fase limpa e os dois cronômetros zeram
	fase.run = Fase.RUNS
	slime = fase.slime
	slime.morrer("queda")
	viu_retorno = false
	for indice in 120:
		await process_frame
		if fase._posicao_retorno != Vector2.INF:
			viu_retorno = true
		if fase.slime != slime and is_instance_valid(fase.slime):
			break
	_ok(not viu_retorno and fase.run == 1 and fase.tempo_total < 0.3, "fim da 3ª run: reseta direto, cronômetro total zerado")
	# Sem parede invisível: sair inteira por um lado da tela é queda
	fase._recomecar_fase()
	await _frames(3)
	slime = fase.slime
	var motivo_lado := [""]
	slime.acabou.connect(func(motivo: String) -> void: motivo_lado[0] = motivo)
	slime.global_position = Vector2(fase.limites_da_camera(fase._enquadramento_atual).end.x + 12.0, slime.global_position.y)
	await _frames(3)
	_ok(motivo_lado[0] == "queda", "sair da tela pelo lado acaba a run como queda (motivo: %s)" % motivo_lado[0])
	await _frames(90)
	fase._recomecar_fase()
	await _frames(3)
	_ok(
		fase.run == 1 and not fase.rastro.tem(Vector2i(14, 10), Rastro.DIREITA) and fase.rastro.faces.size() <= 1,
		"recomeçar fase limpa o rastro anterior (restou só onde a slime nasceu: %d)" % fase.rastro.faces.size()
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
	_ok(slime.estado == Slime.Estado.NORMAL and slime.massa >= slime.massa_ultimo_pixel - slime.custo_pulo - 0.01,
		"com 1 px, pular parada no próprio rastro não mata (massa %.1f)" % slime.massa)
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
	_ok(slime.massa < massa_seco - 0.01, "pular de chão recém-pintado ainda gasta massa (%.1f -> %.1f)" % [massa_seco, slime.massa])
	_soltar()
	fase.queue_free()  # cada seção usa a própria fase: duas no mesmo mundo físico se atrapalham
	await _frames(2)

	print("8. enquadramentos de câmera e zona de queda (fase 02 com zonas desenhadas)")
	var cena_zonas: Fase = load("res://fases/02_parede.tscn").instantiate()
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
	_ok(cena_zonas.camera.limit_bottom == 160, "câmera começa presa na zona principal (fundo %d)" % cena_zonas.camera.limit_bottom)
	_ok(cena_zonas.fora_da_fase(Vector2(40, 175)), "abaixo da zona principal e fora da secreta é queda")
	_ok(not cena_zonas.fora_da_fase(Vector2(190, 300)), "dentro da zona secreta, abaixo da principal, não é queda")
	_ok(not cena_zonas.fora_da_fase(Vector2(40, -400)), "pular muito alto nunca é queda")
	slime = cena_zonas.slime
	slime.global_position = Vector2(190, 300)
	await _frames(60)
	_ok(cena_zonas._enquadramento_atual == Rect2(160, 160, 64, 200) and cena_zonas.camera.limit_bottom > 300,
		"entrar na zona secreta leva a câmera para lá (fundo %d)" % cena_zonas.camera.limit_bottom)
	cena_zonas.queue_free()
	await _frames(2)

	print("9. Pixel Perdido: pega, volta se a run acaba, só salva chegando na bandeira")
	var fase_pixel: Fase = load("res://fases/02_parede.tscn").instantiate()
	var pixel: PixelPerdido = load("res://cenas/pixel_perdido.tscn").instantiate()
	pixel.position = Vector2(120, 40)  # no ar, longe de qualquer parede (pintar não gasta a massa do bônus)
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
	var distancia_seguindo := pixel.global_position.distance_to(slime.global_position + Vector2(0, -PixelPerdido.ALTURA_ACIMA_DA_SLIME))
	_ok(fase_pixel.pixel_na_run and pixel.estado == PixelPerdido.Estado.SEGUINDO and pixel.visible and distancia_seguindo < 16.0
		and not no_jogo_pixel.tem_pixel_perdido(fase_pixel.scene_file_path),
		"encostar faz o Pixel Perdido voar acima da slime (a %.0f px), ainda sem coletar" % distancia_seguindo)
	_ok(slime.massa > 50.0, "pegar o Pixel Perdido devolve massa (%.0f)" % slime.massa)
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
	_ok(not fase_pixel.pixel_na_run and pixel.esta_no_lugar() and pixel.position == Vector2(120, 40)
		and not no_jogo_pixel.tem_pixel_perdido(fase_pixel.scene_file_path),
		"run acabou sem chegar à bandeira: o pixel voa de volta para o lugar e não fica salvo")
	slime = fase_pixel.slime
	slime.global_position = pixel.global_position
	await _frames(4)
	fase_pixel._chegou(slime)
	await process_frame
	_ok(no_jogo_pixel.tem_pixel_perdido(fase_pixel.scene_file_path) and fase_pixel.hud._resultado.get("pixel_perdido") == "novo"
		and pixel.estado == PixelPerdido.Estado.COLETADO,
		"chegou à bandeira com ele: só agora é coletado (salvo) e voa para o slot da placa")
	fase_pixel.queue_free()
	await _frames(2)

	print("10. Chave e Blocos de Chave: pegou, voa sozinha até a fechadura, abre todos e tranca de novo na run nova")
	var fase_chave: Fase = load("res://fases/02_parede.tscn").instantiate()
	var chave: Chave = load("res://cenas/chave.tscn").instantiate()
	chave.position = Vector2(120, 40)  # no ar, longe das paredes
	fase_chave.add_child(chave)
	var blocos: Array[BlocoChave] = []
	for linha in 2:
		var bloco: BlocoChave = load("res://cenas/bloco_chave.tscn").instantiate()
		bloco.position = Vector2(112, 64 + linha * 16)  # coluna 7, linhas 4 e 5, logo abaixo da chave
		fase_chave.add_child(bloco)
		blocos.append(bloco)
	root.add_child(fase_chave)
	await _frames(8)
	_ok(fase_chave.trancada(Vector2i(7, 4)) and fase_chave.trancada(Vector2i(7, 5)), "blocos trancados ocupam suas células")
	_ok(not fase_chave._caixa_livre(Vector2(120, 72)), "saída de portal não pode cair dentro de bloco trancado")
	slime = fase_chave.slime
	slime.global_position = Vector2(120, 40)  # encosta na chave
	slime.set_physics_process(false)
	var abriu := false
	var foi_sozinha := false
	var limite_espera := Time.get_ticks_msec() + 4000  # voo + giro + cascata levam ~1,5 s de tempo real
	while Time.get_ticks_msec() < limite_espera:
		await process_frame
		if chave.estado == Chave.Estado.INDO_PARA_FECHADURA:
			foi_sozinha = true
		if blocos.all(func(bloco: BlocoChave) -> bool: return bloco.estado == BlocoChave.Estado.ABERTO):
			abriu = true
			break
	slime.set_physics_process(true)
	_ok(foi_sozinha and abriu and chave.estado == Chave.Estado.USADA, "encostar na chave faz ela voar sozinha até a fechadura e abrir todos os blocos")
	_ok(not fase_chave.trancada(Vector2i(7, 4)) and blocos[0].get_child(0).disabled, "blocos abertos liberam a passagem (sem colisão)")
	slime.morrer("reinicio")
	for indice in 240:
		await process_frame
		if fase_chave.slime != slime and is_instance_valid(fase_chave.slime):
			break
	await _frames(3)
	_ok(blocos.all(func(bloco: BlocoChave) -> bool: return bloco.trancado() and bloco.visible) and fase_chave.trancada(Vector2i(7, 4))
		and (chave.esta_no_lugar() or chave.estado == Chave.Estado.VOLTANDO),
		"run nova: blocos trancam de novo e a chave volta para o lugar")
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
	var fase_camada: Fase = load("res://fases/02_parede.tscn").instantiate()
	var camada: TileMapLayer = fase_camada.get_node("BlocosChave")
	for linha in 3:
		camada.set_cell(Vector2i(7, 3 + linha), 0, Vector2i(0, 0))
	root.add_child(fase_camada)
	await _frames(3)
	_ok(fase_camada.blocos_chave.size() == 3 and not camada.visible
		and fase_camada.trancada(Vector2i(7, 3)) and fase_camada.trancada(Vector2i(7, 5))
		and fase_camada.blocos_chave[0].position == Vector2(112, 48),
		"3 tiles pintados = 3 blocos trancados nas mesmas células (camada some no jogo)")
	fase_camada.queue_free()
	await _frames(2)

	print("12. placa de fase vencida: TENTAR DE NOVO gasta a run como o Select")
	var fase_vencida: Fase = load("res://fases/02_parede.tscn").instantiate()
	root.add_child(fase_vencida)
	await _frames(3)
	var slime_vencedora := fase_vencida.slime
	fase_vencida.rastro.faces[Vector3i(3, 15, Rastro.CIMA)] = true  # um pouco de rastro para ver se fica
	fase_vencida._chegou(slime_vencedora)
	var tem_opcao_run: bool = (fase_vencida.hud._resultado["opcoes"] as Array).any(func(opcao: Array) -> bool: return opcao[1] == "run")
	fase_vencida.escolher_fim("run")
	for indice in 240:
		await process_frame
		if fase_vencida.slime != slime_vencedora and is_instance_valid(fase_vencida.slime):
			break
	_ok(tem_opcao_run and fase_vencida.run == 2 and fase_vencida.hud._resultado.is_empty()
		and fase_vencida.rastro.faces.has(Vector3i(3, 15, Rastro.CIMA)),
		"TENTAR DE NOVO: vai para a run 2 com o rastro mantido (run %d)" % fase_vencida.run)
	fase_vencida.queue_free()
	await _frames(2)

	print("13. conquistas: cada condição desbloqueia (e só ela), salva no config e avisa na tela")
	var jogo_conquistas: Node = root.get_node("Jogo")
	DirAccess.remove_absolute(ARQUIVO_CONFIG_TESTE)
	# Fase 2, run 1, ouro, chegando no último pixel
	var fase_conquista := await _fase_para_conquista("res://fases/02_parede.tscn")
	fase_conquista.tempo_run = 0.1
	fase_conquista.slime.massa = fase_conquista.slime.massa_ultimo_pixel
	fase_conquista._chegou(fase_conquista.slime)
	_ok(jogo_conquistas.tem_conquista("na_primeira") and jogo_conquistas.tem_conquista("ouro_puro")
		and jogo_conquistas.tem_conquista("por_um_pixel"), "vencer na 1ª run com ouro e no último pixel: NA PRIMEIRA, OURO PURO, POR UM PIXEL")
	_ok(not jogo_conquistas.tem_conquista("primeiro_rastro") and not jogo_conquistas.tem_conquista("sem_gosma_gratis")
		and not jogo_conquistas.tem_conquista("quem_precisa_de_chave") and not jogo_conquistas.tem_conquista("perfeccionista"),
		"as outras continuam travadas (fase 2 não é a 1, run 1, sem blocos, falta ouro nas outras)")
	_ok(not (jogo_conquistas._aviso_conquista._fila.is_empty() and jogo_conquistas._aviso_conquista._atual.is_empty()),
		"desbloquear mostra o aviso de conquista")
	fase_conquista.queue_free()
	await _frames(2)

	# Run 2: encostar em gosma de outra run tira o SEM GOSMA GRÁTIS; sem encostar, ganha
	fase_conquista = await _fase_para_conquista("res://fases/02_parede.tscn")
	fase_conquista.rastro.faces[Vector3i(3, 15, Rastro.CIMA)] = 0.0  # gosma pintada "antes" desta run
	fase_conquista.inicio_run_no_rastro = 5.0
	fase_conquista.tocou_rastro_antigo = false
	fase_conquista.rastro.pintar(Vector2i(3, 15), Rastro.CIMA)
	var tocou := fase_conquista.tocou_rastro_antigo
	fase_conquista.run = 2
	fase_conquista.tempo_run = fase_conquista.tempo_prata
	fase_conquista._chegou(fase_conquista.slime)
	_ok(tocou and not jogo_conquistas.tem_conquista("sem_gosma_gratis"), "run 2 encostando em rastro antigo: sem SEM GOSMA GRÁTIS")
	fase_conquista.queue_free()
	await _frames(2)
	fase_conquista = await _fase_para_conquista("res://fases/02_parede.tscn")
	fase_conquista.run = 2
	fase_conquista.tempo_run = fase_conquista.tempo_prata
	fase_conquista._chegou(fase_conquista.slime)
	_ok(jogo_conquistas.tem_conquista("sem_gosma_gratis"), "run 2 sem encostar em rastro antigo: SEM GOSMA GRÁTIS")
	fase_conquista.queue_free()
	await _frames(2)

	# Passagem aberta não vale; trancada vale
	for aberta in [true, false]:
		fase_conquista = await _fase_para_conquista("res://fases/02_parede.tscn", true)
		if aberta:
			fase_conquista.blocos_chave[0].abrir(0.0)
		fase_conquista.tempo_run = fase_conquista.tempo_prata
		fase_conquista._chegou(fase_conquista.slime)
		_ok(jogo_conquistas.tem_conquista("quem_precisa_de_chave") != aberta,
			"vencer com a passagem %s: QUEM PRECISA DE CHAVE? %s" % ["aberta" if aberta else "trancada", "não" if aberta else "sim"])
		fase_conquista.queue_free()
		await _frames(2)

	# Fase 1 e ouro em todas
	for caminho_fase in jogo_conquistas.fases:
		jogo_conquistas.marcar_ouro(caminho_fase)
	fase_conquista = await _fase_para_conquista(jogo_conquistas.fases[0])
	fase_conquista.tempo_run = 0.1
	fase_conquista._chegou(fase_conquista.slime)
	_ok(jogo_conquistas.tem_conquista("primeiro_rastro") and jogo_conquistas.tem_conquista("perfeccionista"),
		"vencer a fase 1 com ouro em todas: PRIMEIRO RASTRO e PERFECCIONISTA")
	fase_conquista.queue_free()
	await _frames(2)
	DirAccess.remove_absolute(ARQUIVO_CONFIG_TESTE)

	print("7. idioma: inglês padrão, português opcional")
	var no_jogo: Node = root.get_node("Jogo")
	var idioma_antes := TranslationServer.get_locale()
	TranslationServer.set_locale(Idioma.CODIGO_INGLES)
	_ok(TranslationServer.translate("CONTINUAR") == "RESUME" and TranslationServer.translate("%d VIDAS RESTANTES") % 2 == "2 LIVES LEFT",
		"em inglês os textos saem traduzidos")
	no_jogo.alternar_idioma()
	_ok(TranslationServer.get_locale().begins_with("pt") and TranslationServer.translate("CONTINUAR") == "CONTINUAR", "alternar idioma vai para português (%s)" % TranslationServer.get_locale())
	no_jogo.alternar_idioma()
	TranslationServer.set_locale(idioma_antes)

	print("6. medalhas, reiniciar a run e pausa (fase 01)")
	fase = await _abrir("res://fases/01_rastro.tscn")
	_ok(fase.medalha_para(fase.tempo_ouro) == Fase.Medalha.OURO and fase.medalha_para(fase.tempo_ouro + 0.01) == Fase.Medalha.PRATA
		and fase.medalha_para(fase.tempo_bronze) == Fase.Medalha.BRONZE and fase.medalha_para(fase.tempo_bronze + 0.01) == Fase.Medalha.COBRE,
		"medalhas por tempo da run: ouro/prata/bronze e cobre acima do bronze")
	slime = fase.slime
	fase.reiniciar_run()
	for indice in 240:
		await process_frame
		if fase.slime != slime and is_instance_valid(fase.slime):
			break
	await _frames(2)
	_ok(fase.run == 2, "botão de reiniciar a run gasta a run (run %d)" % fase.run)
	await _toque_menu("pausar")
	_ok(paused and fase.hud.pausado, "Start pausa o jogo")
	await _toque_menu("baixo")
	await _toque_menu("confirmar")
	await _frames(3)
	_ok(not paused and fase.run == 1, "pausa > reiniciar fase volta para a run 1 com as 3 vidas")
	# Cobre: chega à bandeira, mas a fase recomeça limpa
	slime = fase.slime
	slime.comecou = true
	fase.tempo_run = fase.tempo_bronze + 5.0
	fase._chegou(slime)
	await process_frame
	_ok(not fase.hud._resultado.is_empty() and int(fase.hud._resultado["medalha"]) == Fase.Medalha.COBRE, "chegada mostra a placa com a medalha (cobre)")
	_ok(fase.hud._resultado["opcoes"].map(func(opcao): return opcao[1]) == ["run", "repetir", "menu"]
		and not fase.hud._resultado["opcoes"].any(func(opcao): return opcao[1] == "proxima"), "cobre: tela de conclusão sem a opção de avançar")
	await create_timer(0.6).timeout
	await _toque_menu("baixo")
	await _toque_menu("confirmar")
	await _frames(3)
	_ok(fase.run == 1 and fase.tempo_total < 0.5 and fase.slime != slime and fase.hud._resultado.is_empty(), "cobre > repetir fase: recomeça limpa")
	# Bronze ou melhor: tela oferece avançar e repetir
	slime = fase.slime
	fase.tempo_run = fase.tempo_ouro * 0.5
	fase._chegou(slime)
	await process_frame
	_ok(fase.hud._resultado["opcoes"].map(func(opcao): return opcao[1]) == ["proxima", "run", "repetir"], "ouro: tela de conclusão com próxima fase, tentar de novo e repetir")
	await create_timer(0.6).timeout
	await _toque_menu("baixo")
	await _toque_menu("baixo")
	await _toque_menu("confirmar")
	await _frames(3)
	_ok(fase.run == 1 and fase.slime != slime and fase.hud._resultado.is_empty(), "repetir fase depois de passar recomeça a fase")
	_soltar()
	fase.queue_free()
	await _frames(2)

	print("14. menu inicial, opções (volume, tela cheia, idioma, trocar botões) e conquistas")
	var jogo_menu: Node = root.get_node("Jogo")
	jogo_menu.definir_volume_passos(0)
	var indice_mestre := AudioServer.get_bus_index("Master")
	_ok(jogo_menu.obter_volume_passos() == 0 and AudioServer.is_bus_mute(indice_mestre), "volume 0 deixa o barramento Master mudo")
	jogo_menu.definir_volume_passos(6)
	_ok(jogo_menu.obter_volume_passos() == 6 and not AudioServer.is_bus_mute(indice_mestre), "ajustar volume para 60% desmuta e aplica no Master")

	var cheia_antes: bool = jogo_menu.esta_tela_cheia()
	jogo_menu.alternar_tela_cheia()
	_ok(jogo_menu.esta_tela_cheia() != cheia_antes, "alternar tela cheia muda o estado salvo")
	jogo_menu.definir_tela_cheia(false)

	# Remapeamento de botões com troca automática em conflito e restauração do padrão
	jogo_menu.definir_tecla_acao("pulo", KEY_SPACE)
	_ok(jogo_menu.obter_tecla_principal("pulo") == KEY_SPACE and jogo_menu.rotulo_tecla_acao("pulo") == "SPACE", "trocar tecla de pulo atualiza ação e rótulo")
	jogo_menu.definir_tecla_acao("atravessar", KEY_SPACE)
	_ok(jogo_menu.obter_tecla_principal("atravessar") == KEY_SPACE and jogo_menu.obter_tecla_principal("pulo") == KEY_X,
		"conflito de tecla troca automaticamente as duas ações")
	jogo_menu.definir_controle_acao("pulo", "botao", JOY_BUTTON_B)
	_ok(jogo_menu.rotulo_controle_acao("pulo") == "A", "trocar botão do controle usa rótulo Nintendo (8BitDo)")
	jogo_menu.restaurar_controles_padrao()
	_ok(jogo_menu.obter_tecla_principal("pulo") == KEY_C and jogo_menu.rotulo_controle_acao("pulo") == "B",
		"restaurar padrão devolve teclado e controle originais")

	var cena_inicio: Node = load("res://cenas/inicio.tscn").instantiate()
	root.add_child(cena_inicio)
	await _frames(3)
	await _toque_menu("baixo")
	await _toque_menu("confirmar")
	_ok(cena_inicio._painel_conquistas.aberto, "menu inicial > CONQUISTAS abre o painel de conquistas")
	await _toque_menu("voltar_menu")
	_ok(not cena_inicio._painel_conquistas.aberto, "ESC / voltar fecha o painel de conquistas")
	await _toque_menu("baixo")
	await _toque_menu("confirmar")
	_ok(cena_inicio._painel_opcoes.aberto and cena_inicio._painel_opcoes.pagina == PainelOpcoes.Pagina.PRINCIPAL,
		"menu inicial > OPÇÕES abre o painel de opções")
	await _toque_menu("direita")
	_ok(jogo_menu.obter_volume_passos() == 7, "seta direita no item Volume aumenta para 70%")
	await _toque_menu("voltar_menu")
	_ok(not cena_inicio._painel_opcoes.aberto, "ESC / voltar fecha o painel de opções")
	cena_inicio.queue_free()
	await _frames(2)

	DirAccess.remove_absolute(ARQUIVO_CONFIG_TESTE)
	print("\n%s" % ("TUDO OK" if falhas == 0 else "%d FALHA(S)" % falhas))
	quit(falhas)
