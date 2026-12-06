extends SceneTree
## Mede a altura do pulo pós-portal saindo reto (horizontal), na diagonal e para cima.
## Uso: godot --headless --path . -s tools/medir_pulo_portal.gd

var fase: Fase
var slime: Slime


func _initialize() -> void:
	_rodar.call_deferred()


func _frames(quantidade: int) -> void:
	for indice in quantidade:
		await physics_frame


## Sai do portal na direção dada; pula depois de atraso_quadros (-1 = não pula). Segura o pulo.
## Devolve a subida máxima (px) em relação ao ponto de saída.
func _medir(direcao: Vector2, atraso_quadros: int) -> float:
	slime.estado = Slime.Estado.NORMAL
	slime.collision_mask = 0  # no céu, sem bater em nada
	slime.global_position = Vector2(200, -400)
	slime.velocity = Vector2.ZERO
	slime.massa = slime.massa_maxima
	Input.action_release("pulo")
	await _frames(2)
	slime._portal_fim = slime.global_position
	slime._direcao_portal = direcao.normalized()
	slime._tempo_buffer_pulo = 0.0
	if atraso_quadros == 0:
		Input.action_press("pulo")
		slime._tempo_buffer_pulo = slime.buffer_pulo
	var y_saida := slime.global_position.y
	slime._sair_portal()
	var y_minimo := y_saida
	for quadro in 120:
		if quadro == atraso_quadros and atraso_quadros > 0:
			Input.action_press("pulo")
			slime._tempo_buffer_pulo = slime.buffer_pulo
		await physics_frame
		y_minimo = minf(y_minimo, slime.global_position.y)
		if slime.velocity.y > 0.0 and quadro > atraso_quadros + 2:
			break
	Input.action_release("pulo")
	return y_saida - y_minimo


func _melhor_atraso(direcao: Vector2) -> Array:
	var melhor := 0.0
	var melhor_quadro := 0
	for atraso in range(0, 40):
		var altura := await _medir(direcao, atraso)
		if slime._tempo_coyote > 0.0 or altura > melhor:
			pass
		if altura > melhor:
			melhor = altura
			melhor_quadro = atraso
	return [melhor, melhor_quadro]


func _rodar() -> void:
	var jogo: Node = root.get_node_or_null("Jogo")
	if jogo == null:
		jogo = load("res://scripts/jogo.gd").new()
		jogo.name = "Jogo"
		root.add_child(jogo)
	jogo.arquivo_config = "user://medir_pulo_portal.cfg"
	fase = load("res://tools/fase_portal_teste.tscn").instantiate()
	root.add_child(fase)
	await _frames(8)
	slime = fase.slime
	print(
		(
			"ritmo %.2f, pulo %.0f, saída do portal %.0f px/s, coyote pós-portal %.2f s, física %d Hz"
			% [
				slime.ritmo,
				slime.pulo,
				slime.velocidade_saida_portal,
				slime.coyote_portal,
				Engine.physics_ticks_per_second
			]
		)
	)
	var quadro_em_segundos := slime.ritmo / float(Engine.physics_ticks_per_second)
	for caso: Array in [
		["reta (horizontal)", Vector2(1, 0)],
		["diagonal (pra cima)", Vector2(1, -1)],
		["vertical (pra cima)", Vector2(0, -1)]
	]:
		var sem_pulo := await _medir(caso[1], -1)
		var linha := "%-20s sem pular %5.1f px |" % [caso[0], sem_pulo]
		for atraso in range(1, 25):
			linha += " %d:%.0f" % [atraso, await _medir(caso[1], atraso)]
		print(linha)
	print(
		(
			"(quadros depois da saída: altura máxima em px; 1 quadro = %.3f s no relógio da slime)"
			% quadro_em_segundos
		)
	)
	quit()
