class_name Fase
extends Node2D
## Raiz de toda fase. A cena da fase só precisa ter:
##   Terreno  (TileMapLayer com res://arte/tileset.tres e script res://scripts/terreno.gd)
##   Inicio   (Marker2D: onde a slime nasce)
##   Bandeira (instância de res://cenas/bandeira.tscn)
## O resto (rastro, efeitos, slime, câmera, fundo e HUD) nasce daqui.
##
## Todo terreno sólido onde a slime pintou a face de entrada e a face de saída
## pode ser atravessado com o botão Atravessar em qualquer das 8 direções (Portal de Gosma).
## A mira mostra um tracejado até a saída; com gosma só na entrada o portal não existe.

const RUNS := 3
const TILE := 16
const TELA := Vector2i(480, 270)
const MAX_COMPRIMENTO_PORTAL := 512.0
const VIZINHOS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

## Nome sem número: o número vem da posição do arquivo em fases/ (prefixo 01_, 02_, ...)
@export var nome_fase := ""
@export_group("Medalhas (tempo da run, em segundos)")
@export var tempo_ouro := 1.5
@export var tempo_prata := 2.5  ## acima disso é bronze: chega, mas não passa de fase
## Segundos a mais em todos os tempos enquanto a slime carrega o Pixel Perdido (o custo do desvio
## até ele). O pixel só fica com ouro: estourou o ouro + bônus, ele larga a slime e volta pro lugar.
@export var bonus_pixel := 2.0

## PIXEL_PERFEITO: chegou carregando o Pixel Dourado dentro de ouro + bonus_pixel (é o que coleta ele)
enum Medalha { PIXEL_PERFEITO, OURO, PRATA, BRONZE }
const NOMES_MEDALHA := ["PIXEL PERFEITO", "OURO", "PRATA", "BRONZE"]
const MEDALHA_PARA_PASSAR := Medalha.PRATA  ## prata ou melhor passa de fase; bronze recomeça

@onready var terreno: TileMapLayer = $Terreno
@onready var inicio: Marker2D = $Inicio

var rastro: Rastro
var efeitos: Efeitos
var slime: Slime
var camera: Camera2D
var hud: Hud
var run := 1
var tempo_total := 0.0  ## cronômetro da fase: zera quando as 3 runs acabam
var tempo_run := 0.0  ## cronômetro da run atual
var usou_debug_na_fase := false  ## se alguma trapaça do Modo Debug ficou ativa nesta fase (não grava save)
## Os dois só andam com a slime viva e depois do primeiro comando do jogador na run
var _posicao_retorno := Vector2.INF  # pixel voltando ao início entre runs (INF = sem animação)
var _trocando := false
var _tremor := 0.0
var _look_ahead := Vector2.ZERO
## Olhar o mapa (Q / R3 + direções, ou analógico direito): quanto a câmera saiu de perto da slime.
## Olhando, a câmera pode ir por todos os enquadramentos da fase; soltando, volta suave para a slime.
var _deslocamento_olhar := Vector2.ZERO
const VELOCIDADE_OLHAR := 240.0  ## px/s que a câmera anda olhando o mapa
const SUAVIDADE_VOLTA_OLHAR := 6.0  ## quanto maior, mais rápido a câmera volta para a slime
const ZOOM_NORMAL := 1.02  ## câmera 2% mais perto que o padrão
const ZOOM_CORRENDO := 1.0  ## correndo, afasta 2% para ver mais à frente

## Apresentação ao entrar na fase pela primeira vez: vai suave até a bandeira com zoom gentil e volta
## mais rápido para a slime. Pulável a qualquer momento apertando um comando; nunca repete ao reiniciar.
static var apresentar_ao_entrar := true  ## tools/teste.gd desliga para os testes fora da seção de abertura
const APRESENTACAO_PAUSA_INICIAL := 0.35
const APRESENTACAO_IDA := 1.65
const APRESENTACAO_FOCO_BANDEIRA := 0.65
const APRESENTACAO_VOLTA := 0.90
const APRESENTACAO_CARENCIA_PULO := 0.18
const ZOOM_APRESENTACAO_VIAGEM := 0.93
const ZOOM_APRESENTACAO_BANDEIRA := 1.12
var _em_apresentacao := false
var _tempo_apresentacao := 0.0
var _apresentacao_origem := Vector2.ZERO
var _apresentacao_alvo := Vector2.ZERO
var _apresentacao_zoom_viagem := ZOOM_APRESENTACAO_VIAGEM
## Enquadramentos (zonas de câmera): retângulos ReferenceRect filhos da fase. A câmera fica presa no
## enquadramento onde a slime está e desliza para o próximo quando ela troca de zona. Sair de todos
## eles pelos lados ou por baixo é queda. Sem nenhum, vale um enquadramento automático em volta do terreno.
var _enquadramentos: Array[Rect2] = []
var _enquadramento_atual := Rect2()
var _limites_camera := Rect2()  # limites em uso agora (deslizam até os do enquadramento atual)
const VELOCIDADE_TROCA_ENQUADRAMENTO := 6.0

## Pixel Perdido (colecionável): está seguindo a slime nesta run? Só fica salvo se ela chegar à bandeira.
var pixel_perdido: PixelPerdido
var pixel_na_run := false
var pixel_escapou_na_run := false  # passou do tempo para levar ele: foi embora, nesta run não pega mais
var pixel_foi_carregado := false  # pegou nesta run (o bônus do desvio vale mesmo depois que ele foi embora)
const MASSA_PIXEL_PERDIDO := 20.0  ## massa que o Pixel Perdido devolve ao ser pego
const DISTANCIA_LUPA_PIXEL := 64.0  ## perto assim do Pixel Perdido, a lupa mostra ele

## Chave e Blocos de Chave: pegando a chave, ela voa sozinha até a fechadura do bloco trancado mais
## perto e abre todos. A cada run nova a chave volta e os blocos trancam de novo.
var chave: Chave
## Conquista "Sem gosma grátis": hora (no relógio do rastro) em que a run começou e se a slime
## encostou em gosma pintada antes disso (rastro de runs anteriores)
var inicio_run_no_rastro := 0.0
var tocou_rastro_antigo := false
var blocos_chave: Array[BlocoChave] = []
var _celulas_trancadas := {}  # Vector2i -> true: células ocupadas por blocos ainda trancados
const CENA_BLOCO_CHAVE := preload("res://cenas/bloco_chave.tscn")
const INTERVALO_ABERTURA_BLOCOS := 0.08  ## segundos entre um bloco e o próximo abrindo em cascata

## Paredes Falsas: a camada ParedeFalsa vira um ParedeFalsa por trecho conectado; a slime entrando
## num trecho deixa ele oco (revelado) até a fase ser recarregada
var paredes_falsas: Array[ParedeFalsa] = []


func _ready() -> void:
	rastro = Rastro.new()
	rastro.fase = self
	add_child(rastro)
	move_child(rastro, terreno.get_index() + 1)

	efeitos = Efeitos.new()
	add_child(efeitos)

	camera = Camera2D.new()
	camera.zoom = Vector2(ZOOM_NORMAL, ZOOM_NORMAL)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 7.5
	_montar_enquadramentos()
	add_child(camera)

	hud = Hud.new()
	hud.fase = self
	add_child(hud)

	var fundo := Fundo.new()
	fundo.camera = camera
	add_child(fundo)

	var bandeira := get_node_or_null("Bandeira")
	if bandeira:
		bandeira.body_entered.connect(_chegou)
	_criar_blocos_da_camada()
	_criar_paredes_falsas()
	for filho in get_children():
		if filho is Chave and chave == null:
			chave = filho
			chave.tocado.connect(_pegou_chave)
			chave.destrancou.connect(_abrir_blocos_chave)
		elif filho is BlocoChave:
			blocos_chave.append(filho)
	_atualizar_celulas_trancadas()
	for filho in get_children():
		if filho is PixelPerdido:
			pixel_perdido = filho
			pixel_perdido.tocado.connect(_pegou_pixel_perdido)
			var jogo := get_node_or_null("/root/Jogo")
			pixel_perdido.ja_achado = jogo != null and jogo.tem_pixel_perdido(scene_file_path)
			break
	var jogo_inicio := get_node_or_null("/root/Jogo")
	usou_debug_na_fase = jogo_inicio != null and jogo_inicio.debug_ativo()
	_nova_slime()
	if apresentar_ao_entrar:
		_iniciar_apresentacao(bandeira)


func em_apresentacao() -> bool:
	return _em_apresentacao


func _iniciar_apresentacao(bandeira: Node2D) -> void:
	if bandeira == null or camera == null or not is_instance_valid(slime):
		return
	var area_total := limites_da_camera(_area_de_todos_enquadramentos())
	var area_origem := limites_da_camera(_enquadramento_atual)
	var zona_bandeira: Variant = _enquadramento_em(bandeira.global_position)
	var area_destino := limites_da_camera(zona_bandeira if zona_bandeira != null else _area_de_todos_enquadramentos())
	var zoom_minimo_seguro := maxf(ZOOM_APRESENTACAO_VIAGEM, maxf(float(TELA.x) / maxf(1.0, area_total.size.x), float(TELA.y) / maxf(1.0, area_total.size.y)))
	_apresentacao_zoom_viagem = minf(ZOOM_NORMAL, zoom_minimo_seguro)
	camera.zoom = Vector2(ZOOM_NORMAL, ZOOM_NORMAL)
	_apresentacao_origem = _limitar_a_area(slime.global_position + _look_ahead, area_origem)
	_apresentacao_alvo = _limitar_a_area(bandeira.global_position + Vector2(0.0, -16.0), area_destino)
	_em_apresentacao = true
	_tempo_apresentacao = 0.0
	_limites_camera = area_total
	_aplicar_limites_camera()
	camera.position_smoothing_enabled = false
	camera.global_position = _apresentacao_origem.round()


func _encerrar_apresentacao(pulada: bool) -> void:
	if not _em_apresentacao:
		return
	_em_apresentacao = false
	camera.position_smoothing_enabled = true
	if not pulada and is_instance_valid(slime):
		camera.zoom = Vector2(ZOOM_NORMAL, ZOOM_NORMAL)
		_pular_para_enquadramento(slime.global_position)
		camera.global_position = (slime.global_position + _look_ahead).round()
		camera.reset_smoothing()


func _jogador_pulou_apresentacao() -> bool:
	for acao: String in ["pulo", "atravessar", "confirmar", "correr", "esquerda", "direita", "cima", "baixo"]:
		if InputMap.has_action(acao) and Input.is_action_just_pressed(acao):
			return true
	return false


func _atualizar_apresentacao(delta: float) -> void:
	_tempo_apresentacao += delta
	if _tempo_apresentacao >= APRESENTACAO_CARENCIA_PULO and _jogador_pulou_apresentacao():
		_encerrar_apresentacao(true)
		return
	var fim_pausa := APRESENTACAO_PAUSA_INICIAL
	var fim_ida := fim_pausa + APRESENTACAO_IDA
	var fim_foco := fim_ida + APRESENTACAO_FOCO_BANDEIRA
	var fim_volta := fim_foco + APRESENTACAO_VOLTA
	if _tempo_apresentacao >= fim_volta:
		_encerrar_apresentacao(false)
		return

	var posicao := _apresentacao_origem
	var zoom_alvo := ZOOM_NORMAL
	if _tempo_apresentacao < fim_pausa:
		posicao = _apresentacao_origem
		zoom_alvo = ZOOM_NORMAL
	elif _tempo_apresentacao < fim_ida:
		var progresso := clampf((_tempo_apresentacao - fim_pausa) / APRESENTACAO_IDA, 0.0, 1.0)
		var suave := progresso * progresso * (3.0 - 2.0 * progresso)
		posicao = _apresentacao_origem.lerp(_apresentacao_alvo, suave)
		var afastamento := sin(progresso * PI) * (ZOOM_NORMAL - _apresentacao_zoom_viagem)
		zoom_alvo = lerpf(ZOOM_NORMAL, ZOOM_APRESENTACAO_BANDEIRA, suave) - afastamento
	elif _tempo_apresentacao < fim_foco:
		var progresso_foco := clampf((_tempo_apresentacao - fim_ida) / APRESENTACAO_FOCO_BANDEIRA, 0.0, 1.0)
		var suave_foco := progresso_foco * progresso_foco * (3.0 - 2.0 * progresso_foco)
		posicao = _apresentacao_alvo
		zoom_alvo = lerpf(ZOOM_APRESENTACAO_BANDEIRA, ZOOM_APRESENTACAO_BANDEIRA + 0.03, suave_foco)
	else:
		var progresso_volta := clampf((_tempo_apresentacao - fim_foco) / APRESENTACAO_VOLTA, 0.0, 1.0)
		var suave_volta := progresso_volta * progresso_volta * (3.0 - 2.0 * progresso_volta)
		var desacelerado := 1.0 - pow(1.0 - progresso_volta, 3.0)
		var curva_volta := lerpf(suave_volta, desacelerado, 0.45)
		posicao = _apresentacao_alvo.lerp(_apresentacao_origem, curva_volta)
		zoom_alvo = lerpf(ZOOM_APRESENTACAO_BANDEIRA + 0.03, ZOOM_NORMAL, curva_volta)

	camera.zoom = Vector2(zoom_alvo, zoom_alvo)
	camera.global_position = _limitar_ao_mapa(posicao).round()


func _process(delta: float) -> void:
	var jogo_quadro := get_node_or_null("/root/Jogo")
	if jogo_quadro and jogo_quadro.debug_ativo():
		usou_debug_na_fase = true
	var relogio_trancado: bool = jogo_quadro != null and jogo_quadro.debug_relogio_trancado()
	if not relogio_trancado and not _em_apresentacao and is_instance_valid(slime) and slime.comecou and slime.estado != Slime.Estado.MORTO and not slime.feliz and not slime.esta_congelada():
		tempo_total += delta
		tempo_run += delta
	if _em_apresentacao:
		_atualizar_apresentacao(delta)
	elif _posicao_retorno != Vector2.INF:
		_atualizar_enquadramento(_posicao_retorno, delta)
		camera.global_position = (_posicao_retorno + Vector2(0.0, -16.0)).round()
	elif slime and is_instance_valid(slime):
		var alvo_olhar_adiante := Vector2(slime.olhar * 44.0, -16.0)
		if slime.estado == Slime.Estado.PORTAL:
			alvo_olhar_adiante = slime._direcao_portal * 52.0 + Vector2(0.0, -12.0)
		_look_ahead = _look_ahead.lerp(alvo_olhar_adiante, minf(1.0, delta * 4.5))
		var centro_normal := slime.global_position + _look_ahead
		var olhando := _atualizar_olhar(centro_normal, delta)
		_atualizar_enquadramento(slime.global_position, delta, olhando)
		if olhando:
			# Parte de onde a tela realmente está (o centro normal pode estar além da borda do mapa)
			centro_normal = _limitar_ao_mapa(centro_normal)
		camera.global_position = (centro_normal + _deslocamento_olhar).round()
		# Zoom suave: perto andando/parada, afasta correndo (volta rápido se pulou a apresentação)
		var alvo_zoom := ZOOM_CORRENDO if slime.correndo_rapido() else ZOOM_NORMAL
		var velocidade_zoom := 0.45 if absf(camera.zoom.x - alvo_zoom) > 0.03 else 0.05
		var zoom_atual := move_toward(camera.zoom.x, alvo_zoom, delta * velocidade_zoom)
		camera.zoom = Vector2(zoom_atual, zoom_atual)
		_atualizar_preview_portal()
		_verificar_paredes_falsas()
	_verificar_ouro_do_pixel()
	_tremor = maxf(_tremor - delta, 0.0)
	camera.offset = Vector2(randi_range(-1, 1), randi_range(-1, 1)) * (2.0 if _tremor > 0.0 else 0.0)
	if Input.is_action_just_pressed("reiniciar_run") and not _trocando and not _em_apresentacao:
		reiniciar_run()


## Move (ou devolve) a câmera do Olhar o mapa. Retorna se a câmera está longe da slime por causa dele.
func _atualizar_olhar(centro_normal: Vector2, delta: float) -> bool:
	var jogo := get_node_or_null("/root/Jogo")
	var vetor: Vector2 = jogo.vetor_olhar() if jogo else Vector2.ZERO
	if vetor != Vector2.ZERO:
		_deslocamento_olhar += vetor * VELOCIDADE_OLHAR * delta
		# Não deixa o deslocamento passar do mapa: o centro da tela fica dentro da área de todas as zonas
		var base := _limitar_ao_mapa(centro_normal)
		_deslocamento_olhar = _limitar_ao_mapa(base + _deslocamento_olhar) - base
	elif not Input.is_action_pressed("olhar"):
		_deslocamento_olhar = _deslocamento_olhar.lerp(Vector2.ZERO, minf(1.0, delta * SUAVIDADE_VOLTA_OLHAR))
		if _deslocamento_olhar.length() < 0.5:
			_deslocamento_olhar = Vector2.ZERO
	return _deslocamento_olhar != Vector2.ZERO


## Centro de tela mais perto de `centro` que não mostra nada fora de `area`
func _limitar_a_area(centro: Vector2, area: Rect2) -> Vector2:
	var meia_tela := Vector2(TELA) / camera.zoom * 0.5
	return centro.clamp(area.position + meia_tela, (area.end - meia_tela).max(area.position + meia_tela))


## Centro de tela mais perto de `centro` que não mostra nada fora da área de todos os enquadramentos
func _limitar_ao_mapa(centro: Vector2) -> Vector2:
	return _limitar_a_area(centro, limites_da_camera(_area_de_todos_enquadramentos()))


func _area_de_todos_enquadramentos() -> Rect2:
	var area := _enquadramentos[0]
	for enquadramento in _enquadramentos:
		area = area.merge(enquadramento)
	return area


func _atualizar_preview_portal() -> void:
	if not efeitos:
		return
	# Tracejado da entrada até a saída na direção mirada (só aparece se o portal existe)
	if slime.estado != Slime.Estado.NORMAL:
		efeitos.definir_preview_portal({})
		return
	efeitos.definir_preview_portal(slime.mira_portal)


# --- Consultas de terreno ----------------------------------------------------

func tipo(celula: Vector2i) -> String:
	var dado := terreno.get_cell_tile_data(celula)
	return dado.get_custom_data("tipo") if dado else ""


func vazio(celula: Vector2i) -> bool:
	return tipo(celula) == ""


## Saiu da fase (conta como queda): sumiu inteira por um lado ou por baixo de todos os enquadramentos
## (o retângulo desenhado, não a tela: um enquadramento estreito é um poço com paredes de queda).
## Para cima não tem limite (pular alto nunca mata). Não há parede invisível: sair da tela é cair.
func fora_da_fase(posicao: Vector2) -> bool:
	var metade_slime := Slime.TAMANHO.x * 0.5
	for enquadramento in _enquadramentos:
		var dentro_na_horizontal := posicao.x >= enquadramento.position.x - metade_slime and posicao.x <= enquadramento.end.x + metade_slime
		if dentro_na_horizontal and posicao.y <= enquadramento.end.y + metade_slime:
			return false
	return true


# --- Enquadramentos da câmera -------------------------------------------------

func _montar_enquadramentos() -> void:
	_enquadramentos.clear()
	for filho in get_children():
		if filho is ReferenceRect:
			_enquadramentos.append((filho as ReferenceRect).get_global_rect())
	if _enquadramentos.is_empty():
		# Automático: em volta dos tiles desenhados, com 6 tiles de céu acima do mais alto
		var retangulo_terreno := terreno.get_used_rect()
		var esquerda := retangulo_terreno.position.x * TILE
		var direita := retangulo_terreno.end.x * TILE
		var baixo := retangulo_terreno.end.y * TILE
		var topo := mini((retangulo_terreno.position.y - 6) * TILE, baixo - TELA.y)
		# Já do tamanho da tela: fase estreita fica centralizada e dá para sair pelo céu dos lados
		_enquadramentos.append(limites_da_camera(Rect2(esquerda, topo, direita - esquerda, baixo - topo)))
	_enquadramento_atual = _enquadramentos[0]
	_limites_camera = limites_da_camera(_enquadramento_atual)
	_aplicar_limites_camera()


## Limites que a câmera usa para um enquadramento: nunca menor que uma tela. Mais estreito que a tela
## fica centralizado (sobra céu igual dos dois lados); mais baixo que a tela fica apoiado embaixo.
func limites_da_camera(enquadramento: Rect2) -> Rect2:
	var limites := enquadramento
	if limites.size.x < TELA.x:
		limites.position.x -= floorf((TELA.x - limites.size.x) * 0.5)
		limites.size.x = TELA.x
	if limites.size.y < TELA.y:
		limites.position.y = limites.end.y - TELA.y
		limites.size.y = TELA.y
	return limites


func _enquadramento_em(posicao: Vector2) -> Variant:
	# Prefere continuar no atual enquanto a slime estiver nele (zonas podem se sobrepor)
	if _enquadramento_atual.has_point(posicao):
		return _enquadramento_atual
	for enquadramento in _enquadramentos:
		if enquadramento.has_point(posicao):
			return enquadramento
	return null


func _atualizar_enquadramento(posicao: Vector2, delta: float, olhando_mapa := false) -> void:
	var encontrado: Variant = _enquadramento_em(posicao)
	if encontrado != null:
		_enquadramento_atual = encontrado
	# Olhando o mapa, a câmera solta da zona atual e pode ver a fase inteira
	var alvo := limites_da_camera(_area_de_todos_enquadramentos() if olhando_mapa else _enquadramento_atual)
	var peso := minf(1.0, delta * VELOCIDADE_TROCA_ENQUADRAMENTO)
	_limites_camera = Rect2(
		_limites_camera.position.lerp(alvo.position, peso),
		_limites_camera.size.lerp(alvo.size, peso)
	)
	_aplicar_limites_camera()


func _pular_para_enquadramento(posicao: Vector2) -> void:
	# Sem deslizar (nascimento da slime): a câmera já começa no enquadramento certo
	var encontrado: Variant = _enquadramento_em(posicao)
	if encontrado != null:
		_enquadramento_atual = encontrado
	_limites_camera = limites_da_camera(_enquadramento_atual)
	_aplicar_limites_camera()


func _aplicar_limites_camera() -> void:
	camera.limit_left = roundi(_limites_camera.position.x)
	camera.limit_right = roundi(_limites_camera.end.x)
	camera.limit_top = roundi(_limites_camera.position.y)
	camera.limit_bottom = roundi(_limites_camera.end.y)


func _celula_de(posicao: Vector2) -> Vector2i:
	var tamanho_tile := float(TILE)
	return Vector2i(floori(posicao.x / tamanho_tile), floori(posicao.y / tamanho_tile))


# --- Portal de Gosma (estilo Jornada Mágica do Bardo em 8 direções) ----------

func buscar_portal(origem: Vector2, direcao: Vector2, alcance_entrada := 16.0) -> Dictionary:
	if direcao.length_squared() < 0.01 or rastro.faces.is_empty():
		return {}
	var direcao_normalizada := direcao.normalized()
	var perpendicular := Vector2(-direcao_normalizada.y, direcao_normalizada.x)
	# Testa o raio central, duas faixas internas (±4 px) e as pontas da caixa da slime (±5,9 px)
	# para não falhar quando ela está apoiada só por 1 pixel na beirada de um bloco.
	# Devolve o portal completo (tem "destino") ou, se só a entrada tem gosma, a batida (sem "destino").
	var batida := {}
	for deslocamento: float in [0.0, 4.0, -4.0, 5.9, -5.9]:
		var resultado := _tracar_portal(origem + perpendicular * deslocamento, direcao_normalizada, alcance_entrada)
		if resultado.has("destino"):
			return resultado
		if batida.is_empty():
			batida = resultado
	return batida


func _tracar_portal(origem: Vector2, direcao: Vector2, alcance_entrada: float) -> Dictionary:
	var celula := _celula_de(origem)
	if not vazio(celula):
		return {}

	var tamanho_tile := float(TILE)
	var passo_x := 1 if direcao.x > 0.0001 else (-1 if direcao.x < -0.0001 else 0)
	var passo_y := 1 if direcao.y > 0.0001 else (-1 if direcao.y < -0.0001 else 0)
	if passo_x == 0 and passo_y == 0:
		return {}

	var passo_borda_x := (tamanho_tile / absf(direcao.x)) if passo_x != 0 else 1e9
	var passo_borda_y := (tamanho_tile / absf(direcao.y)) if passo_y != 0 else 1e9
	var proxima_borda_x := 1e9
	var proxima_borda_y := 1e9
	if passo_x > 0:
		proxima_borda_x = (float(celula.x + 1) * tamanho_tile - origem.x) / direcao.x
	elif passo_x < 0:
		proxima_borda_x = (float(celula.x) * tamanho_tile - origem.x) / direcao.x
	if passo_y > 0:
		proxima_borda_y = (float(celula.y + 1) * tamanho_tile - origem.y) / direcao.y
	elif passo_y < 0:
		proxima_borda_y = (float(celula.y) * tamanho_tile - origem.y) / direcao.y

	var limites := terreno.get_used_rect().grow(2)
	var dentro := false
	var distancia_entrada := 0.0
	var ponto_entrada := Vector2.ZERO
	var celula_entrada := Vector2i.ZERO
	var lado_entrada := 0

	for _passo in 96:
		var celula_anterior := celula
		var distancia_atual := 0.0
		var lado_que_entra := 0
		var lado_que_sai := 0

		# Desempate limpo quando um raio diagonal 45° cruza exatamente um vértice da grade
		var usar_x := proxima_borda_x < proxima_borda_y
		if absf(proxima_borda_x - proxima_borda_y) < 0.01 and passo_x != 0 and passo_y != 0:
			var vizinho_x := Vector2i(celula.x + passo_x, celula.y)
			var vizinho_y := Vector2i(celula.x, celula.y + passo_y)
			if not dentro:
				if not vazio(vizinho_x):
					usar_x = true
				elif not vazio(vizinho_y):
					usar_x = false
			else:
				if vazio(vizinho_x):
					usar_x = true
				elif vazio(vizinho_y):
					usar_x = false

		if usar_x:
			distancia_atual = proxima_borda_x
			proxima_borda_x += passo_borda_x
			celula.x += passo_x
			lado_que_entra = Rastro.ESQUERDA if passo_x > 0 else Rastro.DIREITA
			lado_que_sai = Rastro.DIREITA if passo_x > 0 else Rastro.ESQUERDA
		else:
			distancia_atual = proxima_borda_y
			proxima_borda_y += passo_borda_y
			celula.y += passo_y
			lado_que_entra = Rastro.CIMA if passo_y > 0 else Rastro.BAIXO
			lado_que_sai = Rastro.BAIXO if passo_y > 0 else Rastro.CIMA

		# Bloco de Chave trancado no caminho: nenhum portal passa por ele
		if trancada(celula):
			return {}

		if not dentro:
			if distancia_atual > alcance_entrada:
				return {}
			if not vazio(celula):
				var ponto_entrada_atual := origem + direcao * distancia_atual
				if not _tem_rastro_perto(celula, lado_que_entra, ponto_entrada_atual, true):
					return {}
				dentro = true
				distancia_entrada = distancia_atual
				ponto_entrada = ponto_entrada_atual
				celula_entrada = celula
				lado_entrada = lado_que_entra
		else:
			var batida := {"entrada": ponto_entrada, "lado_entrada": lado_entrada, "direcao": direcao}
			if distancia_atual - distancia_entrada > MAX_COMPRIMENTO_PORTAL or not limites.has_point(celula):
				return batida
			if vazio(celula):
				var ponto_saida := origem + direcao * distancia_atual
				if ponto_entrada.distance_to(ponto_saida) < 2.0:
					return {}
				if not _tem_rastro_perto(celula_anterior, lado_que_sai, ponto_saida, true):
					return batida
				var destino := _destino_livre(ponto_saida, lado_que_sai, direcao)
				if destino == Vector2.INF:
					return batida
				return {
					"entrada": ponto_entrada,
					"saida": ponto_saida,
					"destino": destino,
					"celula_entrada": celula_entrada,
					"lado_entrada": lado_entrada,
					"celula_saida": celula_anterior,
					"lado_saida": lado_que_sai,
					"direcao": direcao,
				}
	return {}


func _tem_rastro_perto(celula: Vector2i, lado: int, ponto: Vector2, aceitar_quina := false) -> bool:
	if rastro.tem(celula, lado):
		return true
	var tamanho_tile := float(TILE)
	var tolerancia := 6.0
	if lado == Rastro.CIMA or lado == Rastro.BAIXO:
		var x_local := ponto.x - float(celula.x) * tamanho_tile
		if x_local <= tolerancia and rastro.tem(celula + Vector2i.LEFT, lado):
			return true
		if x_local >= tamanho_tile - tolerancia and rastro.tem(celula + Vector2i.RIGHT, lado):
			return true
		if aceitar_quina:
			if x_local <= tolerancia and rastro.tem(celula, Rastro.ESQUERDA):
				return true
			if x_local >= tamanho_tile - tolerancia and rastro.tem(celula, Rastro.DIREITA):
				return true
	else:
		var y_local := ponto.y - float(celula.y) * tamanho_tile
		if y_local <= tolerancia and rastro.tem(celula + Vector2i.UP, lado):
			return true
		if y_local >= tamanho_tile - tolerancia and rastro.tem(celula + Vector2i.DOWN, lado):
			return true
		if aceitar_quina:
			if y_local <= tolerancia and rastro.tem(celula, Rastro.CIMA):
				return true
			if y_local >= tamanho_tile - tolerancia and rastro.tem(celula, Rastro.BAIXO):
				return true
	return false


func _destino_livre(ponto_saida: Vector2, lado_que_sai: int, direcao: Vector2) -> Vector2:
	var normal := Vector2(VIZINHOS[lado_que_sai])
	var tangente := Vector2(-normal.y, normal.x)
	var base := ponto_saida + normal * 7.5
	if _caixa_livre(base):
		return base
	# Tenta pequenos ajustes tangenciais/diagonais para não enganchar no chão ou teto ao sair
	for deslocamento_tangente: float in [2.0, -2.0, 4.0, -4.0, 6.0, -6.0, 8.0, -8.0]:
		var candidato := base + tangente * deslocamento_tangente
		if _caixa_livre(candidato):
			return candidato
	for avanco: float in [3.0, 6.0]:
		var candidato := base + direcao * avanco
		if _caixa_livre(candidato):
			return candidato
		for deslocamento_tangente: float in [3.0, -3.0, 6.0, -6.0]:
			var candidato_ajustado := candidato + tangente * deslocamento_tangente
			if _caixa_livre(candidato_ajustado):
				return candidato_ajustado
	return Vector2.INF


func _caixa_livre(centro: Vector2) -> bool:
	var retangulo := Rect2(centro - Slime.TAMANHO * 0.5, Slime.TAMANHO).grow(-0.5)
	if fora_da_fase(retangulo.position) or fora_da_fase(retangulo.end):
		return false
	var tamanho_tile := float(TILE)
	for linha in range(floori(retangulo.position.y / tamanho_tile), floori((retangulo.end.y - 0.01) / tamanho_tile) + 1):
		for coluna in range(floori(retangulo.position.x / tamanho_tile), floori((retangulo.end.x - 0.01) / tamanho_tile) + 1):
			if not vazio(Vector2i(coluna, linha)) or trancada(Vector2i(coluna, linha)):
				return false
	return true


func registrar_portal_usado(info: Dictionary, duracao: float) -> void:
	# Portal aberto em gosma de outra run também conta como usar rastro antigo
	for lado_do_portal: Array in [["celula_entrada", "lado_entrada"], ["celula_saida", "lado_saida"]]:
		if info.has(lado_do_portal[0]):
			var celula: Vector2i = info[lado_do_portal[0]]
			var face := Vector3i(celula.x, celula.y, info[lado_do_portal[1]])
			if rastro.faces.has(face) and float(rastro.faces[face]) < inicio_run_no_rastro:
				tocou_rastro_antigo = true
	if efeitos:
		efeitos.adicionar_portal(info["entrada"], info["saida"], info["direcao"], duracao)
		efeitos.estouro_portal(info["entrada"], -info["direcao"], 7)
	_tremor = maxf(_tremor, 0.10)
	var jogo := get_node_or_null("/root/Jogo")
	if jogo:
		jogo.vibrar(0.25, 0.40, 0.08)


func registrar_saida_portal(posicao: Vector2, direcao: Vector2) -> void:
	if efeitos:
		efeitos.estouro_portal(posicao, direcao, 10)
	_tremor = maxf(_tremor, 0.12)
	hud.piscar()
	var jogo := get_node_or_null("/root/Jogo")
	if jogo:
		jogo.vibrar(0.35, 0.60, 0.09)


# --- Ciclo das 3 runs --------------------------------------------------------

func _nova_slime() -> void:
	_deslocamento_olhar = Vector2.ZERO
	slime = Slime.new()
	slime.fase = self
	slime.global_position = inicio.global_position
	slime.acabou.connect(_fim_da_run)
	slime.ultimo_pixel.connect(func() -> void: _tremor = maxf(_tremor, 0.12))
	tempo_run = 0.0
	inicio_run_no_rastro = rastro._tempo
	tocou_rastro_antigo = false
	# Run nova: o Pixel Perdido que não foi levado até a bandeira já voltou (ou volta agora) para o lugar
	pixel_na_run = false
	pixel_escapou_na_run = false
	pixel_foi_carregado = false
	if pixel_perdido and not pixel_perdido.esta_no_lugar() and pixel_perdido.estado != PixelPerdido.Estado.VOLTANDO:
		pixel_perdido.voltar(true)
	# A chave também volta e os blocos trancam de novo: toda run refaz a rota até a chave
	if chave and not chave.esta_no_lugar() and chave.estado != Chave.Estado.VOLTANDO:
		chave.voltar(true)
	for bloco in blocos_chave:
		bloco.trancar()
	_atualizar_celulas_trancadas()
	add_child(slime)
	_look_ahead = Vector2(slime.olhar * 44.0, -16.0)
	_pular_para_enquadramento(slime.global_position)
	camera.global_position = (slime.global_position + _look_ahead).round()
	camera.reset_smoothing()


func _fim_da_run(motivo: String) -> void:
	if _trocando:
		return
	_trocando = true
	if pixel_na_run:
		pixel_perdido.voltar()  # não chegou à bandeira: o Pixel Perdido voa de volta para o lugar
	elif pixel_perdido and pixel_perdido.esta_indo_embora():
		pixel_perdido.voltar()  # já tinha ido embora: volta para o lugar para a run seguinte
	if chave and chave.estado in [Chave.Estado.INDO_PARA_FECHADURA, Chave.Estado.GIRANDO]:
		chave.voltar()
	if efeitos:
		efeitos.definir_preview_portal({})
		efeitos.explodir_fim(slime.global_position)
	_tremor = 0.22 if motivo == "massa" else 0.12
	var jogo := get_node_or_null("/root/Jogo")
	if jogo:
		jogo.vibrar(0.45, 0.70, 0.16)
	var posicao_morte := slime.global_position
	await get_tree().create_timer(0.85 if motivo == "massa" else (0.25 if motivo == "reinicio" else 0.45), false).timeout
	if not is_inside_tree():
		return
	var vidas_infinitas: bool = jogo != null and jogo.debug_vidas_infinitas_ativas()
	if vidas_infinitas:
		usou_debug_na_fase = true
	else:
		run += 1
	if is_instance_valid(slime):
		slime.queue_free()
	if not vidas_infinitas and run > RUNS:
		# Acabaram as 3 runs: fase limpa na hora, como antes
		_limpar()
	else:
		if not vidas_infinitas:
			# Ainda tem run: avisa quantas vidas extras sobram (igual à pílula do HUD, sem contar a slime
			# que vai nascer) e o último pixel volta voando até o início
			var vidas_extras := RUNS - run
			if vidas_extras == 0:
				hud.mostrar_aviso("ÚLTIMA CHANCE!", 0, 1.8)
			elif vidas_extras == 1:
				hud.mostrar_aviso("1 VIDA RESTANTE", 1, 1.8)
			else:
				hud.mostrar_aviso("%d VIDAS RESTANTES", vidas_extras, 1.8)
		await _animar_retorno(posicao_morte)
		if not is_inside_tree() or not _trocando:
			return
	_nova_slime()
	_trocando = false


func _animar_retorno(de: Vector2) -> void:
	var ate := inicio.global_position
	# Caiu do mapa: o pixel reaparece na borda de baixo da tela
	var limites := limites_da_camera(_enquadramento_atual)
	de.y = minf(de.y, limites.end.y - 8.0)
	de.x = clampf(de.x, limites.position.x + 8.0, limites.end.x - 8.0)
	var distancia := de.distance_to(ate)
	var duracao := clampf(distancia / 420.0, 0.45, 1.1)
	var altura := clampf(distancia * 0.35, 24.0, 90.0)
	var tempo_decorrido := 0.0
	_posicao_retorno = de
	while tempo_decorrido < duracao:
		await get_tree().process_frame
		if not is_inside_tree() or not _trocando:
			_posicao_retorno = Vector2.INF
			efeitos.definir_pixel_retorno(Vector2.INF)
			return
		if get_tree().paused:
			continue
		tempo_decorrido += get_process_delta_time()
		var progresso := clampf(tempo_decorrido / duracao, 0.0, 1.0)
		var suavizado := progresso * progresso * (3.0 - 2.0 * progresso)
		_posicao_retorno = de.lerp(ate, suavizado) + Vector2(0.0, -altura * 4.0 * suavizado * (1.0 - suavizado))
		efeitos.definir_pixel_retorno(_posicao_retorno)
	efeitos.definir_pixel_retorno(Vector2.INF)
	efeitos.estouro_portal(ate, Vector2.UP, 8)
	_posicao_retorno = Vector2.INF


func _recomecar_fase() -> void:
	if _em_apresentacao:
		_encerrar_apresentacao(false)
	_trocando = false
	if pixel_perdido:
		pixel_perdido.voltar(true)
	if chave:
		chave.voltar(true)
	if hud:
		hud.esconder_resultado()
	if is_instance_valid(slime):
		slime.queue_free()
	_limpar()
	_nova_slime()


# --- Medalhas, reinício da run e da fase --------------------------------------

func medalha_atual() -> int:
	# Conta pelo cronômetro da run: cada run nova volta a valer ouro
	return medalha_para(tempo_run)


func medalha_para(tempo: float) -> int:
	# Carregando o pixel é tudo ou nada: dentro do tempo é Pixel Perfeito; estourou, ele vai embora
	if pixel_na_run and tempo <= limite_medalha(Medalha.PIXEL_PERFEITO):
		return Medalha.PIXEL_PERFEITO
	for medalha in [Medalha.OURO, Medalha.PRATA]:
		if tempo <= limite_medalha(medalha):
			return medalha
	return Medalha.BRONZE


## Tempo máximo da medalha nesta run (com o bônus do Pixel Perdido se a slime está com ele)
func limite_medalha(medalha: int) -> float:
	# O bônus paga o desvio até o pixel: vale desde que pegou, mesmo se ele escapou depois
	var bonus := bonus_pixel if (pixel_na_run or pixel_foi_carregado) else 0.0
	match medalha:
		Medalha.PIXEL_PERFEITO:
			return tempo_ouro + bonus_pixel
		Medalha.OURO:
			return tempo_ouro + bonus
		Medalha.PRATA:
			return tempo_prata + bonus
	return INF


## Tempo da medalha como configurado na fase, sem o bônus do pixel da run atual (tabela da pausa)
func tempo_base_medalha(medalha: int) -> float:
	match medalha:
		Medalha.PIXEL_PERFEITO:
			return tempo_ouro + bonus_pixel
		Medalha.OURO:
			return tempo_ouro
		Medalha.PRATA:
			return tempo_prata
	return INF


static func cores_medalha(medalha: int) -> Array[Color]:
	match medalha:
		Medalha.PIXEL_PERFEITO, Medalha.OURO:
			return [Paleta.OURO_LUZ, Paleta.OURO_ESCURO]
		Medalha.PRATA:
			return [Paleta.PRATA_LUZ, Paleta.PRATA_ESCURA]
		Medalha.BRONZE:
			return [Paleta.BRONZE_LUZ, Paleta.BRONZE_ESCURO]
	return [Paleta.OURO_LUZ, Paleta.OURO_ESCURO]


func reiniciar_run() -> void:
	# Gasta a run atual como uma morte: o pixel volta ao início (ou a fase limpa, se era a 3ª)
	if _trocando or not is_instance_valid(slime) or slime.estado == Slime.Estado.MORTO:
		return
	slime.morrer("reinicio")


func reiniciar_fase() -> void:
	get_tree().paused = false
	_recomecar_fase()


func _limpar() -> void:
	run = 1
	tempo_total = 0.0
	var jogo := get_node_or_null("/root/Jogo")
	usou_debug_na_fase = jogo != null and jogo.debug_ativo()
	_posicao_retorno = Vector2.INF
	rastro.limpar()
	efeitos.limpar()


func _chegou(corpo: Node) -> void:
	if corpo != slime or _trocando:
		return
	_trocando = true
	slime.feliz = true
	slime.velocity = Vector2.ZERO
	slime.set_physics_process(false)
	var jogo := get_node_or_null("/root/Jogo")
	var com_debug: bool = usou_debug_na_fase or (jogo != null and jogo.debug_ativo())
	var medalha := medalha_atual()
	efeitos.estouro_portal(slime.global_position + Vector2(0, -6), Vector2.UP, 14)
	# Pixel Perdido: só aqui ele é coletado de verdade (salvo) e voa para o slot da placa
	var estado_pixel := "nenhum"  # a fase não tem Pixel Perdido
	var origem_pixel_na_tela := Vector2.ZERO
	if pixel_perdido:
		estado_pixel = "ja_tinha" if pixel_perdido.ja_achado else "vazio"
		if pixel_na_run and medalha == Medalha.PIXEL_PERFEITO:
			estado_pixel = "novo"
			origem_pixel_na_tela = get_viewport().get_canvas_transform() * pixel_perdido.global_position
			pixel_perdido.coletar()
			if not com_debug:
				pixel_perdido.ja_achado = true
				if jogo:
					jogo.marcar_pixel_perdido(scene_file_path)
		else:
			# Estourou o prazo (ouro + bônus): ele foi embora antes, ou estourou no mesmo quadro da chegada
			var escapou := pixel_escapou_na_run or pixel_na_run
			if pixel_na_run:
				pixel_perdido.voltar()
			if escapou and not pixel_perdido.ja_achado:
				estado_pixel = "escapou"
	if not com_debug:
		_verificar_conquistas(medalha)
		# Melhor tempo da fase (só de quem passou), separado com e sem o Pixel Dourado
		if jogo and medalha <= MEDALHA_PARA_PASSAR:
			jogo.marcar_tempo(scene_file_path, tempo_run, estado_pixel == "novo")
	# Tela de conclusão: o jogador escolhe avançar ou repetir (bronze só deixa repetir)
	hud.mostrar_resultado(medalha, tempo_run, estado_pixel, origem_pixel_na_tela, com_debug)


## O Pixel Dourado só fica com ouro: estourou o tempo para levar ele (ouro + bônus), ele vai embora
## da fase, esteja com a slime ou ainda no lugar; nesta run não dá para pegar de novo
func _verificar_ouro_do_pixel() -> void:
	if not pixel_perdido or pixel_escapou_na_run or _trocando or not is_instance_valid(slime) or slime.estado == Slime.Estado.MORTO:
		return
	if not (pixel_na_run or pixel_perdido.esta_no_lugar()):
		return
	if tempo_run <= limite_medalha(Medalha.PIXEL_PERFEITO):
		return
	var estava_com_a_slime := pixel_na_run
	pixel_na_run = false
	pixel_escapou_na_run = true
	# Num segredo ainda fechado ele some quieto: voar dali entregaria onde fica
	var discreto := not estava_com_a_slime and escondida(_celula_de(pixel_perdido.global_position))
	pixel_perdido.ir_embora(discreto)
	if not discreto:
		efeitos.estouro_portal(pixel_perdido.global_position, Vector2.UP, 6)
	var jogo := get_node_or_null("/root/Jogo")
	if jogo and estava_com_a_slime:
		jogo.vibrar(0.2, 0.1, 0.12)


func _pegou_pixel_perdido(corpo: Node) -> void:
	if corpo != slime or pixel_na_run or pixel_escapou_na_run or slime.estado == Slime.Estado.MORTO:
		return
	pixel_na_run = true
	pixel_foi_carregado = true
	slime.massa = minf(slime.massa_maxima, slime.massa + MASSA_PIXEL_PERDIDO)
	efeitos.estouro_portal(pixel_perdido.global_position, Vector2.UP, 8)
	pixel_perdido.seguir(slime)  # ainda não é coletado: só segue a slime até a bandeira
	_tremor = maxf(_tremor, 0.10)
	var jogo := get_node_or_null("/root/Jogo")
	if jogo:
		jogo.vibrar(0.30, 0.50, 0.10)


## "N. NOME" traduzido, com N pela ordem dos arquivos em fases/; fora da lista, só o nome
func titulo() -> String:
	if nome_fase.is_empty():
		return ""
	var jogo := get_node_or_null("/root/Jogo")
	var indice: int = jogo.fases.find(scene_file_path) if jogo else -1
	if indice < 0:
		return tr(nome_fase)
	return "%d. %s" % [indice + 1, tr(nome_fase)]


# --- Conquistas da chegada (lista em scripts/conquistas.gd) --------------------

func _verificar_conquistas(medalha: int) -> void:
	var jogo := get_node_or_null("/root/Jogo")
	if not jogo:
		return
	var passou := medalha <= MEDALHA_PARA_PASSAR  # "vencer" = chegar com medalha que deixa passar de fase
	if slime.e_ultimo_pixel():
		jogo.desbloquear("por_um_pixel")
	if passou:
		if jogo.fases.find(scene_file_path) == 0:
			jogo.desbloquear("primeiro_rastro")
		if run == 1:
			jogo.desbloquear("na_primeira")
		if run >= 2 and not tocou_rastro_antigo:
			jogo.desbloquear("sem_gosma_gratis")
		if not blocos_chave.is_empty() and blocos_chave.all(func(bloco: BlocoChave) -> bool: return bloco.trancado()):
			jogo.desbloquear("quem_precisa_de_chave")
	jogo.marcar_medalha(scene_file_path, medalha)
	if medalha <= Medalha.OURO:  # Pixel Perfeito também é ouro
		jogo.desbloquear("ouro_puro")
		if jogo.contar_ouros() >= jogo.fases.size():
			jogo.desbloquear("perfeccionista")
	var pixels_perdidos: Vector2i = jogo.contar_pixels_perdidos()
	if pixels_perdidos.y > 0 and pixels_perdidos.x == pixels_perdidos.y:
		jogo.desbloquear("colecionador")


# --- Chave e Blocos de Chave --------------------------------------------------

func _pegou_chave(corpo: Node) -> void:
	if corpo != slime or not chave.esta_no_lugar() or slime.estado == Slime.Estado.MORTO:
		return
	efeitos.estouro_portal(chave.global_position, Vector2.UP, 8)
	# Vai direto para a fechadura do bloco trancado mais perto dela
	var bloco_mais_perto: BlocoChave = null
	for bloco in blocos_chave:
		if bloco.trancado() and (bloco_mais_perto == null
				or bloco.centro().distance_to(chave.global_position) < bloco_mais_perto.centro().distance_to(chave.global_position)):
			bloco_mais_perto = bloco
	if bloco_mais_perto:
		chave.ir_para_fechadura(bloco_mais_perto, bloco_mais_perto.centro())


func _abrir_blocos_chave(bloco_destrancado: Node2D) -> void:
	# Cascata: o bloco destrancado abre primeiro, depois os outros do mais perto ao mais longe
	var origem := (bloco_destrancado as BlocoChave).centro()
	var ordem := blocos_chave.duplicate()
	ordem.sort_custom(func(a: BlocoChave, b: BlocoChave) -> bool:
		return a.centro().distance_to(origem) < b.centro().distance_to(origem))
	for indice in ordem.size():
		(ordem[indice] as BlocoChave).abrir(indice * INTERVALO_ABERTURA_BLOCOS)
	_celulas_trancadas.clear()
	efeitos.estouro_portal(origem, Vector2.UP, 14)
	_tremor = maxf(_tremor, 0.18)
	var jogo := get_node_or_null("/root/Jogo")
	if jogo:
		jogo.vibrar(0.35, 0.60, 0.14)


## Camada BlocosChave (TileMapLayer pintado no editor): cada célula vira um BlocoChave de verdade
## (sólido, com fechadura e animação); a camada em si some no jogo.
func _criar_blocos_da_camada() -> void:
	var camada_blocos := get_node_or_null("BlocosChave") as TileMapLayer
	if not camada_blocos:
		return
	for celula in camada_blocos.get_used_cells():
		var bloco: BlocoChave = CENA_BLOCO_CHAVE.instantiate()
		var centro_celula := camada_blocos.to_global(camada_blocos.map_to_local(celula))
		bloco.position = to_local(centro_celula - Vector2(TILE, TILE) * 0.5)
		add_child(bloco)
	camada_blocos.visible = false


func _atualizar_celulas_trancadas() -> void:
	_celulas_trancadas.clear()
	for bloco in blocos_chave:
		if bloco.trancado():
			_celulas_trancadas[bloco.celula()] = true


## Célula ocupada por um Bloco de Chave trancado (sólido, mas sem gosma e sem portal)
func trancada(celula: Vector2i) -> bool:
	return _celulas_trancadas.has(celula)


## Divide a camada ParedeFalsa em trechos conectados (4 vizinhos), cada um numa ParedeFalsa própria
func _criar_paredes_falsas() -> void:
	var camada := get_node_or_null("ParedeFalsa") as TileMapLayer
	if not camada:
		return
	camada.visible = false
	camada.collision_enabled = false
	var sobrando := {}
	for celula in camada.get_used_cells():
		sobrando[celula] = true
	while not sobrando.is_empty():
		var inicio_trecho: Vector2i = sobrando.keys()[0]
		var parede := ParedeFalsa.new()
		parede.name = "ParedeFalsaTrecho"
		parede.tile_set = camada.tile_set
		parede.position = camada.position
		var pendentes: Array[Vector2i] = [inicio_trecho]
		sobrando.erase(inicio_trecho)
		while not pendentes.is_empty():
			var celula: Vector2i = pendentes.pop_back()
			parede.set_cell(celula, camada.get_cell_source_id(celula), camada.get_cell_atlas_coords(celula), camada.get_cell_alternative_tile(celula))
			for vizinho in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if sobrando.has(celula + vizinho):
					sobrando.erase(celula + vizinho)
					pendentes.append(celula + vizinho)
		add_child(parede)
		parede.foi_revelada.connect(_parede_falsa_revelada)
		paredes_falsas.append(parede)
	terreno.redesenhar()


## A slime entrou num trecho de parede falsa ainda fechado: revela
func _verificar_paredes_falsas() -> void:
	if paredes_falsas.is_empty():
		return
	var retangulo_slime := slime.retangulo()
	var celulas_da_slime := [
		_celula_de(retangulo_slime.position), _celula_de(retangulo_slime.end - Vector2.ONE),
		_celula_de(Vector2(retangulo_slime.end.x - 1.0, retangulo_slime.position.y)),
		_celula_de(Vector2(retangulo_slime.position.x, retangulo_slime.end.y - 1.0)),
	]
	for parede in paredes_falsas:
		if parede.revelada:
			continue
		for celula: Vector2i in celulas_da_slime:
			if parede.contem(celula):
				parede.revelar()
				break


func _parede_falsa_revelada() -> void:
	# A terra em volta e os outros trechos redesenham as bordas sem a parede revelada
	terreno.redesenhar()
	for parede in paredes_falsas:
		parede.redesenhar()
	var jogo := get_node_or_null("/root/Jogo")
	if jogo:
		jogo.vibrar(0.15, 0.2, 0.06)


## Célula escondida atrás de uma parede falsa ainda fechada
func escondida(celula: Vector2i) -> bool:
	for parede in paredes_falsas:
		if not parede.revelada and parede.contem(celula):
			return true
	return false


## Posição do Pixel Perdido se a slime está perto dele (para a lupa); INF se não
func pixel_perdido_perto() -> Vector2:
	if not pixel_perdido or not pixel_perdido.esta_no_lugar() or not is_instance_valid(slime):
		return Vector2.INF
	if escondida(_celula_de(pixel_perdido.global_position)):
		return Vector2.INF  # a lupa não entrega o segredo atrás da parede falsa
	if slime.global_position.distance_to(pixel_perdido.global_position) > DISTANCIA_LUPA_PIXEL:
		return Vector2.INF
	return pixel_perdido.global_position


func escolher_fim(acao: String) -> void:
	hud.esconder_resultado()
	match acao:
		"proxima":
			get_node("/root/Jogo").proxima_fase()
		"run":
			# REINICIAR ÚLTIMO PONTO, igual ao Select: a slime que chegou "morre", gasta a run e volta com
			# a vida que sobrar (a placa desabilita a opção na última vida)
			_trocando = false
			if is_instance_valid(slime):
				slime.morrer("reinicio")
		"repetir":
			_recomecar_fase()
		"menu":
			get_tree().change_scene_to_file.call_deferred("res://cenas/inicio.tscn")
