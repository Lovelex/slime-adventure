class_name Fase
extends Node2D
## Raiz de toda fase. A cena da fase só precisa ter:
##   Terreno  (TileMapLayer com res://arte/tileset.tres e script res://scripts/terreno.gd)
##   Inicio   (Marker2D: onde a slime nasce)
##   Bandeira (instância de res://cenas/bandeira.tscn)
## O resto (rastro, efeitos, slime, câmera, fundo e HUD) nasce daqui. A
## câmera (enquadramentos, olhar o mapa, apresentação) mora em
## scripts/camera_fase.gd e o raycast do portal em scripts/portal_gosma.gd.
##
## Todo terreno sólido onde a slime pintou a face de entrada e a face de saída
## pode ser atravessado com o botão Atravessar em qualquer das 8 direções (Portal de Gosma).
## A mira mostra um tracejado até a saída; com gosma só na entrada o portal não existe.

## PIXEL_PERFEITO: chegou carregando o Pixel Prismático
## dentro de ouro + bonus_pixel (é o que coleta ele)
## FECHADO não é medalha: passou da prata, o ralo se fecha (chega, mas não passa de fase)
enum Medalha { PIXEL_PERFEITO, OURO, PRATA, FECHADO }

const RUNS := 3
const ESPERA_DEPOIS_DA_LAVAGEM := 0.3  ## s depois da onda: as últimas gotas caem antes da slime
const TILE := 16
const TELA := Vector2i(480, 270)
const NOMES_MEDALHA := [
	"PASSAGEM PRISMÁTICA", "PASSAGEM DOURADA", "PASSAGEM NORMAL", "PASSAGEM FECHADA"
]
## SomJogo, na chegada
const SOM_DA_MEDALHA := ["fim_pixel_perfeito", "fim_ouro", "fim_prata", "fim_fechado"]
## Prata ou melhor passa de fase; passagem fechada recomeça
const MEDALHA_PARA_PASSAR := Medalha.PRATA
const MASSA_PIXEL_PERDIDO := 20.0  ## massa que o Pixel Perdido devolve ao ser pego
const DISTANCIA_LUPA_PIXEL := 64.0  ## perto assim do Pixel Perdido, a lupa mostra ele
const CENA_BLOCO_CHAVE := preload("res://cenas/bloco_chave.tscn")
## px/s da onda radial que destranca os blocos (rápida sem bloquear a slime, mas bem legível)
const VELOCIDADE_ONDA_BLOCOS := 520.0
const ATRASO_MAXIMO_BLOCOS := 0.16  ## limite de atraso mesmo se houver blocos distantes na fase

## tools/teste.gd desliga para os testes fora da seção
## de abertura (a apresentação mora em CameraFase)
static var apresentar_ao_entrar := true

## Nome sem número: o número vem da posição do arquivo em fases/ (prefixo 01_, 02_, ...)
@export var nome_fase := ""
@export_group("Medalhas (tempo da run, em segundos)")
@export var tempo_ouro := 1.5
@export var tempo_prata := 2.5  ## acima disso a passagem fecha: chega, mas não passa de fase
## Segundos a mais em todos os tempos enquanto a slime carrega o Pixel Perdido (o custo do desvio
## até ele). O pixel só fica com ouro: estourou o ouro + bônus, ele larga a slime e volta pro lugar.
@export var bonus_pixel := 2.0

var rastro: Rastro
var efeitos: Efeitos
var slime: Slime
var camera: CameraFase
var hud: Hud
var portal_gosma: PortalGosma
var run := 1
var tempo_total := 0.0  ## cronômetro da fase: zera quando as 3 runs acabam
var tempo_run := 0.0  ## cronômetro da run atual
## se alguma trapaça do Modo Debug ficou ativa nesta fase (não grava save)
var usou_debug_na_fase := false

## Pixel Perdido (colecionável): está seguindo a slime
## nesta run? Só fica salvo se ela chegar à bandeira.
var pixel_perdido: PixelPerdido
var pixel_na_run := false
# passou do tempo para levar ele: foi embora, nesta run não pega mais
var pixel_escapou_na_run := false
# pegou nesta run (o bônus do desvio vale mesmo depois que ele foi embora)
var pixel_foi_carregado := false

## Chave e Blocos de Chave: pegando a chave, ela voa sozinha até a fechadura do bloco trancado mais
## perto e abre todos. A cada run nova a chave volta e os blocos trancam de novo.
var chave: Chave
var blocos_chave: Array[BlocoChave] = []

## Paredes Falsas: a camada ParedeFalsa vira um ParedeFalsa por trecho conectado; a slime entrando
## num trecho deixa ele oco (revelado) até a fase ser recarregada
var paredes_falsas: Array[ParedeFalsa] = []

## Os dois só andam com a slime viva e depois do primeiro comando do jogador na run
var _posicao_retorno := Vector2.INF  # pixel voltando ao início entre runs (INF = sem animação)
var _trocando := false
var _celulas_trancadas := {}  # Vector2i -> true: células ocupadas por blocos ainda trancados

@onready var terreno: TileMapLayer = $Terreno
@onready var inicio: Marker2D = $Inicio


func _ready() -> void:
	rastro = Rastro.new()
	rastro.fase = self
	add_child(rastro)
	move_child(rastro, terreno.get_index() + 1)

	efeitos = Efeitos.new()
	add_child(efeitos)

	portal_gosma = PortalGosma.new(self)

	camera = CameraFase.new(self)
	camera.montar_enquadramentos()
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
		camera.iniciar_apresentacao(bandeira)


func em_apresentacao() -> bool:
	return camera.em_apresentacao()


func _process(delta: float) -> void:
	var jogo_quadro := get_node_or_null("/root/Jogo")
	if jogo_quadro and jogo_quadro.debug_ativo():
		usou_debug_na_fase = true
	var relogio_trancado: bool = jogo_quadro != null and jogo_quadro.debug_relogio_trancado()
	var apresentando := camera.em_apresentacao()
	if (
		not relogio_trancado
		and not apresentando
		and is_instance_valid(slime)
		and slime.comecou
		and slime.estado != Slime.Estado.MORTO
		and not slime.chegou
		and not slime.esta_congelada()
	):
		tempo_total += delta
		tempo_run += delta
	camera.atualizar(delta, _posicao_retorno)
	if not apresentando and _posicao_retorno == Vector2.INF and is_instance_valid(slime):
		_atualizar_preview_portal()
		_verificar_paredes_falsas()
	_verificar_ouro_do_pixel()
	camera.atualizar_tremor(delta)
	if (
		Input.is_action_just_pressed("reiniciar_run")
		and not _trocando
		and not camera.em_apresentacao()
	):
		reiniciar_run()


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


## Saiu da fase (conta como queda): sumiu inteira por um lado ou por baixo de
## todos os enquadramentos (o retângulo desenhado, não a tela: um enquadramento
## estreito é um poço com paredes de queda). Para cima não tem limite (pular
## alto nunca mata). Não há parede invisível: sair da tela é cair.
func fora_da_fase(posicao: Vector2) -> bool:
	var metade_slime := Slime.TAMANHO.x * 0.5
	for enquadramento in camera.enquadramentos:
		var dentro_na_horizontal := (
			posicao.x >= enquadramento.position.x - metade_slime
			and posicao.x <= enquadramento.end.x + metade_slime
		)
		if dentro_na_horizontal and posicao.y <= enquadramento.end.y + metade_slime:
			return false
	return true


## Limites que a câmera usa para um enquadramento (ver CameraFase.limites_da_camera)
func limites_da_camera(enquadramento: Rect2) -> Rect2:
	return CameraFase.limites_da_camera(enquadramento)


func celula_de(posicao: Vector2) -> Vector2i:
	var tamanho_tile := float(TILE)
	return Vector2i(floori(posicao.x / tamanho_tile), floori(posicao.y / tamanho_tile))


# --- Portal de Gosma (raycast em scripts/portal_gosma.gd) ----------------------
func buscar_portal(origem: Vector2, direcao: Vector2, alcance_entrada := 16.0) -> Dictionary:
	return portal_gosma.buscar(origem, direcao, alcance_entrada)


func registrar_portal_usado(info: Dictionary, duracao: float) -> void:
	if efeitos:
		efeitos.adicionar_portal(info["entrada"], info["saida"], info["direcao"], duracao)
		efeitos.estouro_portal(info["entrada"], -info["direcao"], 7)
	camera.tremer(0.10)
	var jogo := get_node_or_null("/root/Jogo")
	if jogo:
		jogo.vibrar(0.25, 0.40, 0.08)


func registrar_saida_portal(posicao: Vector2, direcao: Vector2) -> void:
	if efeitos:
		efeitos.estouro_portal(posicao, direcao, 10)
	camera.tremer(0.12)
	hud.piscar()
	var jogo := get_node_or_null("/root/Jogo")
	if jogo:
		jogo.vibrar(0.35, 0.60, 0.09)


# --- Ciclo das 3 runs --------------------------------------------------------
func _nova_slime() -> void:
	slime = Slime.new()
	slime.fase = self
	slime.global_position = inicio.global_position
	slime.acabou.connect(_fim_da_run)
	slime.ultimo_pixel.connect(func() -> void: camera.tremer(0.12))
	tempo_run = 0.0
	# Run nova: o Pixel Perdido que não foi levado até a
	# bandeira já voltou (ou volta agora) para o lugar
	pixel_na_run = false
	pixel_escapou_na_run = false
	pixel_foi_carregado = false
	if (
		pixel_perdido
		and not pixel_perdido.esta_no_lugar()
		and pixel_perdido.estado != PixelPerdido.Estado.VOLTANDO
	):
		pixel_perdido.voltar(true)
	# A chave também volta e os blocos trancam de novo: toda run refaz a rota até a chave
	if chave and not chave.esta_no_lugar() and chave.estado != Chave.Estado.VOLTANDO:
		chave.voltar(true)
	for bloco in blocos_chave:
		bloco.trancar()
	_atualizar_celulas_trancadas()
	add_child(slime)
	camera.centralizar_na_slime(slime)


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
		_estourar_slime(motivo, slime.global_position)
	camera.tremor = 0.22 if motivo == "massa" else 0.12
	var jogo := get_node_or_null("/root/Jogo")
	if jogo:
		jogo.vibrar(0.45, 0.70, 0.16)
	var posicao_morte := slime.global_position
	await (
		get_tree()
		. create_timer(
			0.85 if motivo == "massa" else (0.25 if motivo == "reinicio" else 0.45), false
		)
		. timeout
	)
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
		# Acabaram as 3 runs: o laboratório lava o rastro em onda (com descarga) e a fase recomeça
		await _lavar_fase(posicao_morte)
		if not is_inside_tree() or not _trocando:
			return
	else:
		if not vidas_infinitas:
			# Ainda tem run: avisa quantas vidas extras sobram (igual à pílula do HUD, sem
			# contar a slime que vai nascer) e o último pixel volta voando até o início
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


## Efeito de morte: gotas + anel de pixels. Na queda o espirro sai da borda de baixo da tela (para
## cima, onde dá para ver); nas outras, espera a slime achatar (Slime.DURACAO_ESTOURO).
func _estourar_slime(motivo: String, posicao: Vector2) -> void:
	SomJogo.tocar(self, "morte", 0.05)
	if motivo == "queda":
		var limites := limites_da_camera(camera.enquadramento_atual)
		var borda := Vector2(
			clampf(posicao.x, limites.position.x + 8.0, limites.end.x - 8.0), limites.end.y - 2.0
		)
		efeitos.espirrar_gosma(borda, Vector2.UP, 8, 120.0)
		return
	if motivo != "massa":
		await get_tree().create_timer(Slime.DURACAO_ESTOURO, false).timeout
		if not is_inside_tree():
			return
	efeitos.explodir_fim(posicao)
	efeitos.anel_estouro(posicao + Vector2(0, -3))


func _animar_retorno(de: Vector2) -> void:
	var ate := inicio.global_position
	# Caiu do mapa: o pixel reaparece na borda de baixo da tela
	var limites := limites_da_camera(camera.enquadramento_atual)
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
		_posicao_retorno = (
			de.lerp(ate, suavizado) + Vector2(0.0, -altura * 4.0 * suavizado * (1.0 - suavizado))
		)
		efeitos.definir_pixel_retorno(_posicao_retorno)
	efeitos.definir_pixel_retorno(Vector2.INF)
	efeitos.estouro_portal(ate, Vector2.UP, 8)
	_posicao_retorno = Vector2.INF


func _recomecar_fase() -> void:
	camera.encerrar_apresentacao(false)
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
	return Medalha.FECHADO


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
		Medalha.PIXEL_PERFEITO:  # prisma girando (não é ouro)
			return [Paleta.cor_prisma(), Paleta.cor_prisma(0.0, 0.55)]
		Medalha.OURO:
			return [Paleta.OURO_LUZ, Paleta.OURO_ESCURO]
		Medalha.PRATA:
			return [Paleta.PRATA_LUZ, Paleta.PRATA_ESCURA]
		Medalha.FECHADO:
			return [Paleta.FECHADO_LUZ, Paleta.FECHADO_ESCURO]
	return [Paleta.OURO_LUZ, Paleta.OURO_ESCURO]


func reiniciar_run() -> void:
	# Gasta a run atual como uma morte: o pixel volta ao início (ou a fase limpa, se era a 3ª)
	if _trocando or not is_instance_valid(slime) or slime.estado == Slime.Estado.MORTO:
		return
	slime.morrer("reinicio")


func reiniciar_fase() -> void:
	get_tree().paused = false
	_recomecar_fase()


## Fim da 3ª run, diferente do reinício normal: aviso FASE REINICIADA, som de descarga e a gosma
## sumindo em onda a partir de onde a slime morreu; depois limpa e as vidas enchem no HUD
func _lavar_fase(posicao_morte: Vector2) -> void:
	hud.mostrar_aviso("FASE REINICIADA", -1, 1.8)
	SomJogo.tocar(self, "descarga")
	var duracao := rastro.lavar(posicao_morte)
	await get_tree().create_timer(duracao + ESPERA_DEPOIS_DA_LAVAGEM, false).timeout
	if not is_inside_tree() or not _trocando:
		return
	_limpar()
	hud.encher_vidas()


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
	slime.velocity = Vector2.ZERO
	slime.set_physics_process(false)
	var jogo := get_node_or_null("/root/Jogo")
	var com_debug: bool = usou_debug_na_fase or (jogo != null and jogo.debug_ativo())
	var medalha := medalha_atual()
	slime.chegou = true
	slime.triste = medalha > MEDALHA_PARA_PASSAR  # passagem fechada não passa de fase: chega triste
	if not slime.triste:
		efeitos.estouro_portal(slime.global_position + Vector2(0, -6), Vector2.UP, 14)
	SomJogo.tocar(self, SOM_DA_MEDALHA[medalha])
	# Pixel Perdido: só aqui ele é coletado de verdade (salvo) e voa para o slot da placa
	var estado_pixel := "nenhum"  # a fase não tem Pixel Perdido
	var origem_pixel_na_tela := Vector2.ZERO
	if pixel_perdido:
		estado_pixel = "ja_tinha" if pixel_perdido.ja_achado else "vazio"
		if pixel_na_run and medalha == Medalha.PIXEL_PERFEITO:
			estado_pixel = "novo"
			origem_pixel_na_tela = (
				get_viewport().get_canvas_transform() * pixel_perdido.global_position
			)
			pixel_perdido.coletar()
			if not com_debug:
				pixel_perdido.ja_achado = true
				if jogo:
					jogo.marcar_pixel_perdido(scene_file_path)
		else:
			# Estourou o prazo (ouro + bônus): ele foi embora
			# antes, ou estourou no mesmo quadro da chegada
			var escapou := pixel_escapou_na_run or pixel_na_run
			if pixel_na_run:  # estourou no quadro da chegada: foge igual, com animação e som
				_pixel_foge(true)
			if escapou and not pixel_perdido.ja_achado:
				estado_pixel = "escapou"
	if not com_debug:
		_verificar_conquistas(medalha)
		# Melhor tempo da fase (só de quem passou), separado com e sem o Pixel Prismático
		if jogo and medalha <= MEDALHA_PARA_PASSAR:
			jogo.marcar_tempo(scene_file_path, tempo_run, estado_pixel == "novo")
	# Tela de conclusão: o jogador escolhe avançar ou repetir (passagem fechada só deixa repetir)
	hud.mostrar_resultado(medalha, tempo_run, estado_pixel, origem_pixel_na_tela, com_debug)


## O Pixel Prismático só fica dentro do prazo: estourou o tempo para levar ele (ouro + bônus),
## ele vai embora
## da fase, esteja com a slime ou ainda no lugar; nesta run não dá para pegar de novo
func _verificar_ouro_do_pixel() -> void:
	if (
		not pixel_perdido
		or pixel_escapou_na_run
		or _trocando
		or not is_instance_valid(slime)
		or slime.estado == Slime.Estado.MORTO
	):
		return
	if not (pixel_na_run or pixel_perdido.esta_no_lugar()):
		return
	if tempo_run <= limite_medalha(Medalha.PIXEL_PERFEITO):
		return
	_pixel_foge(pixel_na_run)


## O Pixel Prismático vai embora (estourou o ouro + bônus): voa para cima com som e estouro
func _pixel_foge(estava_com_a_slime: bool) -> void:
	pixel_na_run = false
	pixel_escapou_na_run = true
	# Num segredo ainda fechado ele some quieto: voar dali entregaria onde fica
	var discreto := not estava_com_a_slime and escondida(celula_de(pixel_perdido.global_position))
	pixel_perdido.ir_embora(discreto)
	if not discreto:
		efeitos.estouro_portal(pixel_perdido.global_position, Vector2.UP, 6)
		# acompanha ele subindo: ouve-se o lado
		SomJogo.tocar_em(self, "pixel_fugindo", pixel_perdido)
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
	SomJogo.tocar(self, "pixel_pego")
	pixel_perdido.seguir(slime)  # ainda não é coletado: só segue a slime até a bandeira
	camera.tremer(0.10)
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
	# "vencer" = chegar com medalha que deixa passar de fase
	var passou := medalha <= MEDALHA_PARA_PASSAR
	if slime.e_ultimo_pixel():
		jogo.desbloquear("por_um_pixel")
	if passou:
		if jogo.fases.find(scene_file_path) == 0:
			jogo.desbloquear("primeiro_rastro")
		if run == 1:
			jogo.desbloquear("na_primeira")
		if (
			not blocos_chave.is_empty()
			and blocos_chave.all(func(bloco: BlocoChave) -> bool: return bloco.trancado())
		):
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
	efeitos.estouro_chave(chave.global_position, 10)
	SomJogo.tocar(self, "chave")
	# Vai direto para a fechadura do bloco trancado mais perto dela
	var bloco_mais_perto: BlocoChave = null
	for bloco in blocos_chave:
		if (
			bloco.trancado()
			and (
				bloco_mais_perto == null
				or (
					bloco.centro().distance_to(chave.global_position)
					< bloco_mais_perto.centro().distance_to(chave.global_position)
				)
			)
		):
			bloco_mais_perto = bloco
	if bloco_mais_perto:
		chave.ir_para_fechadura(bloco_mais_perto, bloco_mais_perto.centro())


func _abrir_blocos_chave(bloco_destrancado: Node2D) -> void:
	# Onda radial rápida: o bloco destrancado abre na hora e os vizinhos acompanham pela distância
	var origem := (bloco_destrancado as BlocoChave).centro()
	for bloco in blocos_chave:
		var distancia := bloco.centro().distance_to(origem)
		var atraso := clampf(distancia / VELOCIDADE_ONDA_BLOCOS, 0.0, ATRASO_MAXIMO_BLOCOS)
		bloco.abrir(atraso)
	_celulas_trancadas.clear()
	efeitos.estouro_chave(origem, 16)
	SomJogo.tocar_em(
		self, "cadeado", bloco_destrancado, Vector2(BlocoChave.TAMANHO, BlocoChave.TAMANHO) * 0.5
	)
	camera.tremer(0.14)
	var jogo := get_node_or_null("/root/Jogo")
	if jogo:
		jogo.vibrar(0.30, 0.55, 0.12)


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
			parede.set_cell(
				celula,
				camada.get_cell_source_id(celula),
				camada.get_cell_atlas_coords(celula),
				camada.get_cell_alternative_tile(celula)
			)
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
		celula_de(retangulo_slime.position),
		celula_de(retangulo_slime.end - Vector2.ONE),
		celula_de(Vector2(retangulo_slime.end.x - 1.0, retangulo_slime.position.y)),
		celula_de(Vector2(retangulo_slime.position.x, retangulo_slime.end.y - 1.0)),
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
	if escondida(celula_de(pixel_perdido.global_position)):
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
			# REINICIAR ÚLTIMO PONTO, igual ao Select: a slime que chegou "morre", gasta a
			# run e volta com a vida que sobrar (a placa desabilita a opção na última vida)
			_trocando = false
			if is_instance_valid(slime):
				slime.morrer("reinicio")
		"repetir":
			_recomecar_fase()
		"menu":
			get_tree().change_scene_to_file.call_deferred("res://cenas/inicio.tscn")
