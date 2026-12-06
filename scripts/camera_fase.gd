class_name CameraFase
extends Camera2D
## Câmera de toda fase (Fase cria e chama atualizar() a cada quadro):
## - Enquadramentos (zonas de câmera): retângulos ReferenceRect filhos da fase. A
##   câmera fica presa no enquadramento onde a slime está e desliza para o próximo
##   quando ela troca de zona. Sair de todos eles pelos lados ou por baixo é
##   queda. Sem nenhum, vale um enquadramento automático em volta do terreno.
## - Look-ahead suave para onde a slime olha (e para
##   onde atravessa o portal), zoom que afasta correndo.
## - Olhar o mapa (Q / R3 + direções, ou analógico direito): a câmera pode ir por todos os
##   enquadramentos da fase; soltando, volta suave para a slime.
## - Apresentação ao entrar na fase pela primeira vez: vai suave até a bandeira com zoom gentil
##   e volta mais rápido para a slime. Pulável com o botão de Pulo; nunca repete ao reiniciar.
## - Tremor curto (pixel a pixel) para impactos.

const VELOCIDADE_OLHAR := 240.0  ## px/s que a câmera anda olhando o mapa
const SUAVIDADE_VOLTA_OLHAR := 6.0  ## quanto maior, mais rápido a câmera volta para a slime
const ZOOM_NORMAL := 1.02  ## câmera 2% mais perto que o padrão
const ZOOM_CORRENDO := 1.0  ## correndo, afasta 2% para ver mais à frente
const VELOCIDADE_TROCA_ENQUADRAMENTO := 6.0

const APRESENTACAO_PAUSA_INICIAL := 0.35
const APRESENTACAO_IDA := 1.65
const APRESENTACAO_FOCO_BANDEIRA := 0.65
const APRESENTACAO_VOLTA := 0.90
const APRESENTACAO_CARENCIA_PULO := 0.18
const ZOOM_APRESENTACAO_VIAGEM := 0.93
const ZOOM_APRESENTACAO_BANDEIRA := 1.12

var fase: Fase
var tremor := 0.0  ## segundos de tremor que ainda faltam
var look_ahead := Vector2.ZERO
## Olhar o mapa: quanto a câmera saiu de perto da slime
var deslocamento_olhar := Vector2.ZERO

var enquadramentos: Array[Rect2] = []
var enquadramento_atual := Rect2()
var tempo_apresentacao := 0.0

var _limites := Rect2()  # limites em uso agora (deslizam até os do enquadramento atual)

var _em_apresentacao := false
var _apresentacao_origem := Vector2.ZERO
var _apresentacao_alvo := Vector2.ZERO
var _apresentacao_zoom_viagem := ZOOM_APRESENTACAO_VIAGEM


func _init(fase_dona: Fase) -> void:
	fase = fase_dona
	zoom = Vector2(ZOOM_NORMAL, ZOOM_NORMAL)
	position_smoothing_enabled = true
	position_smoothing_speed = 7.5


## Chamada pela Fase a cada quadro, na mesma ordem de antes (antes de portal e paredes falsas)
func atualizar(delta: float, posicao_retorno: Vector2) -> void:
	var slime := fase.slime
	if _em_apresentacao:
		_atualizar_apresentacao(delta)
	elif posicao_retorno != Vector2.INF:
		_atualizar_enquadramento(posicao_retorno, delta)
		global_position = (posicao_retorno + Vector2(0.0, -16.0)).round()
	elif slime and is_instance_valid(slime):
		var alvo_olhar_adiante := Vector2(slime.olhar * 44.0, -16.0)
		if slime.estado == Slime.Estado.PORTAL:
			alvo_olhar_adiante = slime._direcao_portal * 52.0 + Vector2(0.0, -12.0)
		look_ahead = look_ahead.lerp(alvo_olhar_adiante, minf(1.0, delta * 4.5))
		var centro_normal := slime.global_position + look_ahead
		var olhando := _atualizar_olhar(centro_normal, delta)
		_atualizar_enquadramento(slime.global_position, delta, olhando)
		if olhando:
			# Parte de onde a tela realmente está (o centro normal pode estar além da borda do mapa)
			centro_normal = _limitar_ao_mapa(centro_normal)
		global_position = (centro_normal + deslocamento_olhar).round()
		# Zoom suave: perto andando/parada, afasta correndo (volta rápido se pulou a apresentação)
		var alvo_zoom := ZOOM_CORRENDO if slime.correndo_rapido() else ZOOM_NORMAL
		var velocidade_zoom := 0.45 if absf(zoom.x - alvo_zoom) > 0.03 else 0.05
		var zoom_atual := move_toward(zoom.x, alvo_zoom, delta * velocidade_zoom)
		zoom = Vector2(zoom_atual, zoom_atual)


## Tremor no fim de cada quadro (offset de 1-2 px); chamada depois de tudo que pode pedir tremor
func atualizar_tremor(delta: float) -> void:
	tremor = maxf(tremor - delta, 0.0)
	offset = Vector2(randi_range(-1, 1), randi_range(-1, 1)) * (2.0 if tremor > 0.0 else 0.0)


## Treme por pelo menos `segundos` (não encurta um tremor maior em andamento)
func tremer(segundos: float) -> void:
	tremor = maxf(tremor, segundos)


## Slime nova (ou fim da apresentação): câmera já no enquadramento e na posição dela, sem deslizar
func centralizar_na_slime(slime: Slime) -> void:
	deslocamento_olhar = Vector2.ZERO
	look_ahead = Vector2(slime.olhar * 44.0, -16.0)
	_pular_para_enquadramento(slime.global_position)
	global_position = (slime.global_position + look_ahead).round()
	reset_smoothing()


# --- Olhar o mapa -------------------------------------------------------------
## Move (ou devolve) a câmera do Olhar o mapa. Retorna
## se a câmera está longe da slime por causa dele.
func _atualizar_olhar(centro_normal: Vector2, delta: float) -> bool:
	var jogo := get_node_or_null("/root/Jogo")
	var vetor: Vector2 = jogo.vetor_olhar() if jogo else Vector2.ZERO
	if vetor != Vector2.ZERO:
		deslocamento_olhar += vetor * VELOCIDADE_OLHAR * delta
		# Não deixa o deslocamento passar do mapa: o centro
		# da tela fica dentro da área de todas as zonas
		var base := _limitar_ao_mapa(centro_normal)
		deslocamento_olhar = _limitar_ao_mapa(base + deslocamento_olhar) - base
	elif not Input.is_action_pressed("olhar"):
		deslocamento_olhar = deslocamento_olhar.lerp(
			Vector2.ZERO, minf(1.0, delta * SUAVIDADE_VOLTA_OLHAR)
		)
		if deslocamento_olhar.length() < 0.5:
			deslocamento_olhar = Vector2.ZERO
	return deslocamento_olhar != Vector2.ZERO


## Centro de tela mais perto de `centro` que não mostra nada fora de `area`
func _limitar_a_area(centro: Vector2, area: Rect2) -> Vector2:
	var meia_tela := Vector2(Fase.TELA) / zoom * 0.5
	return centro.clamp(
		area.position + meia_tela, (area.end - meia_tela).max(area.position + meia_tela)
	)


## Centro de tela mais perto de `centro` que não mostra nada fora da área de todos os enquadramentos
func _limitar_ao_mapa(centro: Vector2) -> Vector2:
	return _limitar_a_area(centro, limites_da_camera(area_de_todos_enquadramentos()))


# --- Enquadramentos -------------------------------------------------------------
func montar_enquadramentos() -> void:
	enquadramentos.clear()
	for filho in fase.get_children():
		if filho is ReferenceRect:
			enquadramentos.append((filho as ReferenceRect).get_global_rect())
	if enquadramentos.is_empty():
		# Automático: em volta dos tiles desenhados, com 6 tiles de céu acima do mais alto
		var retangulo_terreno := fase.terreno.get_used_rect()
		var esquerda := retangulo_terreno.position.x * Fase.TILE
		var direita := retangulo_terreno.end.x * Fase.TILE
		var baixo := retangulo_terreno.end.y * Fase.TILE
		var topo := mini((retangulo_terreno.position.y - 6) * Fase.TILE, baixo - Fase.TELA.y)
		# Já do tamanho da tela: fase estreita fica centralizada e dá para sair pelo céu dos lados
		enquadramentos.append(
			limites_da_camera(Rect2(esquerda, topo, direita - esquerda, baixo - topo))
		)
	enquadramento_atual = enquadramentos[0]
	_limites = limites_da_camera(enquadramento_atual)
	_aplicar_limites()


func area_de_todos_enquadramentos() -> Rect2:
	var area := enquadramentos[0]
	for enquadramento in enquadramentos:
		area = area.merge(enquadramento)
	return area


## Limites que a câmera usa para um enquadramento: nunca menor que
## uma tela. Mais estreito que a tela fica centralizado (sobra céu
## igual dos dois lados); mais baixo que a tela fica apoiado embaixo.
static func limites_da_camera(enquadramento: Rect2) -> Rect2:
	var limites := enquadramento
	if limites.size.x < Fase.TELA.x:
		limites.position.x -= floorf((Fase.TELA.x - limites.size.x) * 0.5)
		limites.size.x = Fase.TELA.x
	if limites.size.y < Fase.TELA.y:
		limites.position.y = limites.end.y - Fase.TELA.y
		limites.size.y = Fase.TELA.y
	return limites


func enquadramento_em(posicao: Vector2) -> Variant:
	# Prefere continuar no atual enquanto a slime estiver nele (zonas podem se sobrepor)
	if enquadramento_atual.has_point(posicao):
		return enquadramento_atual
	for enquadramento in enquadramentos:
		if enquadramento.has_point(posicao):
			return enquadramento
	return null


func _atualizar_enquadramento(posicao: Vector2, delta: float, olhando_mapa := false) -> void:
	var encontrado: Variant = enquadramento_em(posicao)
	if encontrado != null:
		enquadramento_atual = encontrado
	# Olhando o mapa, a câmera solta da zona atual e pode ver a fase inteira
	var alvo := limites_da_camera(
		area_de_todos_enquadramentos() if olhando_mapa else enquadramento_atual
	)
	var peso := minf(1.0, delta * VELOCIDADE_TROCA_ENQUADRAMENTO)
	_limites = Rect2(
		_limites.position.lerp(alvo.position, peso), _limites.size.lerp(alvo.size, peso)
	)
	_aplicar_limites()


func _pular_para_enquadramento(posicao: Vector2) -> void:
	# Sem deslizar (nascimento da slime): a câmera já começa no enquadramento certo
	var encontrado: Variant = enquadramento_em(posicao)
	if encontrado != null:
		enquadramento_atual = encontrado
	_limites = limites_da_camera(enquadramento_atual)
	_aplicar_limites()


func _aplicar_limites() -> void:
	limit_left = roundi(_limites.position.x)
	limit_right = roundi(_limites.end.x)
	limit_top = roundi(_limites.position.y)
	limit_bottom = roundi(_limites.end.y)


# --- Apresentação ao entrar na fase -------------------------------------------
func em_apresentacao() -> bool:
	return _em_apresentacao


func iniciar_apresentacao(bandeira: Node2D) -> void:
	var slime := fase.slime
	if bandeira == null or not is_instance_valid(slime):
		return
	var area_total := limites_da_camera(area_de_todos_enquadramentos())
	var area_origem := limites_da_camera(enquadramento_atual)
	var zona_bandeira: Variant = enquadramento_em(bandeira.global_position)
	var area_destino := limites_da_camera(
		zona_bandeira if zona_bandeira != null else area_de_todos_enquadramentos()
	)
	var zoom_minimo_seguro := maxf(
		ZOOM_APRESENTACAO_VIAGEM,
		maxf(
			float(Fase.TELA.x) / maxf(1.0, area_total.size.x),
			float(Fase.TELA.y) / maxf(1.0, area_total.size.y)
		)
	)
	_apresentacao_zoom_viagem = minf(ZOOM_NORMAL, zoom_minimo_seguro)
	zoom = Vector2(ZOOM_NORMAL, ZOOM_NORMAL)
	_apresentacao_origem = _limitar_a_area(slime.global_position + look_ahead, area_origem)
	_apresentacao_alvo = _limitar_a_area(
		bandeira.global_position + Vector2(0.0, -16.0), area_destino
	)
	_em_apresentacao = true
	tempo_apresentacao = 0.0
	_limites = area_total
	_aplicar_limites()
	position_smoothing_enabled = false
	global_position = _apresentacao_origem.round()


func encerrar_apresentacao(pulada: bool) -> void:
	if not _em_apresentacao:
		return
	_em_apresentacao = false
	position_smoothing_enabled = true
	var slime := fase.slime
	if not pulada and is_instance_valid(slime):
		zoom = Vector2(ZOOM_NORMAL, ZOOM_NORMAL)
		_pular_para_enquadramento(slime.global_position)
		global_position = (slime.global_position + look_ahead).round()
		reset_smoothing()


## Só o botão de Pulo (B no Nintendo, X no PlayStation, remapeável) pula a apresentação: mexer,
## correr ou atravessar não cortam a câmera sem querer
func _jogador_pulou_apresentacao() -> bool:
	return InputMap.has_action("pulo") and Input.is_action_just_pressed("pulo")


func _atualizar_apresentacao(delta: float) -> void:
	tempo_apresentacao += delta
	if tempo_apresentacao >= APRESENTACAO_CARENCIA_PULO and _jogador_pulou_apresentacao():
		encerrar_apresentacao(true)
		return
	var fim_pausa := APRESENTACAO_PAUSA_INICIAL
	var fim_ida := fim_pausa + APRESENTACAO_IDA
	var fim_foco := fim_ida + APRESENTACAO_FOCO_BANDEIRA
	var fim_volta := fim_foco + APRESENTACAO_VOLTA
	if tempo_apresentacao >= fim_volta:
		encerrar_apresentacao(false)
		return

	var posicao := _apresentacao_origem
	var zoom_alvo := ZOOM_NORMAL
	if tempo_apresentacao < fim_pausa:
		posicao = _apresentacao_origem
		zoom_alvo = ZOOM_NORMAL
	elif tempo_apresentacao < fim_ida:
		var progresso := clampf((tempo_apresentacao - fim_pausa) / APRESENTACAO_IDA, 0.0, 1.0)
		var suave := progresso * progresso * (3.0 - 2.0 * progresso)
		posicao = _apresentacao_origem.lerp(_apresentacao_alvo, suave)
		var afastamento := sin(progresso * PI) * (ZOOM_NORMAL - _apresentacao_zoom_viagem)
		zoom_alvo = lerpf(ZOOM_NORMAL, ZOOM_APRESENTACAO_BANDEIRA, suave) - afastamento
	elif tempo_apresentacao < fim_foco:
		var progresso_foco := clampf(
			(tempo_apresentacao - fim_ida) / APRESENTACAO_FOCO_BANDEIRA, 0.0, 1.0
		)
		var suave_foco := progresso_foco * progresso_foco * (3.0 - 2.0 * progresso_foco)
		posicao = _apresentacao_alvo
		zoom_alvo = lerpf(ZOOM_APRESENTACAO_BANDEIRA, ZOOM_APRESENTACAO_BANDEIRA + 0.03, suave_foco)
	else:
		var progresso_volta := clampf(
			(tempo_apresentacao - fim_foco) / APRESENTACAO_VOLTA, 0.0, 1.0
		)
		var suave_volta := progresso_volta * progresso_volta * (3.0 - 2.0 * progresso_volta)
		var desacelerado := 1.0 - pow(1.0 - progresso_volta, 3.0)
		var curva_volta := lerpf(suave_volta, desacelerado, 0.45)
		posicao = _apresentacao_alvo.lerp(_apresentacao_origem, curva_volta)
		zoom_alvo = lerpf(ZOOM_APRESENTACAO_BANDEIRA + 0.03, ZOOM_NORMAL, curva_volta)

	zoom = Vector2(zoom_alvo, zoom_alvo)
	global_position = _limitar_ao_mapa(posicao).round()
