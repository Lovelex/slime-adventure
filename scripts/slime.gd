class_name Slime
extends CharacterBody2D
## A slime:
##   - Andar / correr (segurando Correr) com aceleração, controle aéreo com embalo, pulo assimétrico
##     e wall slide / wall jump estilo Super Meat Boy (sem botão agarrar);
##   - Atravessar (Portal de Gosma): a até `folga_portal`
## px de uma face pintada, a slime brilha e o botão
##     Atravessar leva ela através do terreno em 8 direções.
## Sem gosma na face de saída o portal não existe:
##     não brilha e o botão não faz nada (a mira mostra o tracejado até a saída). Segurando o botão,
##     ela entra sozinha no primeiro portal que aparecer na mira.
##     Não gasta massa; a saída dá coyote generoso para emendar um pulo no ar;
##   - 9 estágios de pixel art esférica que rastejam
## até 1 pixel sustentando os dois olhões ("zoião").

signal acabou(motivo: String)  # "massa", "queda" ou "reinicio" (botão de reiniciar a run)
signal ultimo_pixel

enum Estado { NORMAL, PORTAL, MORTO }
enum Pose {
	IDLE_1,
	IDLE_2,
	CORRE_IMPULSO,
	CORRE_ARCO,
	CORRE_ESTICA,
	POUSO,
	FREIO,
	PULO_SUBIDA,
	PULO_VELOZ,
	APICE_AR,
	CAINDO,
	CAINDO_VELOZ,
	PAREDE,
	VELOZ_H,
	VELOZ_DIAG_CIMA,
	VELOZ_DIAG_BAIXO,
	PORTAL_ESFERA,
	POUSO_CONTATO,
	POUSO_PESADO,
	POUSO_REBOTE,
}

const TAMANHO := Vector2(12, 12)
const CELULA_SPRITE := 28
const ESTAGIOS_TOTAL := 9
const MINIMO_OLHAR_OLHOS := 8.0  ## px de câmera deslocada (Olhar o mapa) para os olhos seguirem
## Morte (menos por massa, que tem a do último pixel): achata e clareia por este tempo e estoura
## (Fase solta as gotas e o anel em Efeitos quando o tempo acaba)
const DURACAO_ESTOURO := 0.08

# olhos sem pupila: a pupila é desenhada por cima, olhando para a mira
static var _textura_olhos_branco: Texture2D
# pose -> Array de {area: Rect2i (miolo branco do olho), tamanho: Vector2i (pupila)}
static var _pupilas := {}
## tools/teste.gd zera para medir a física sem as paradas do portal
static var escala_congelamento := 1.0
static var _pixels_estagio: Array[int] = []  # pixels opacos do sprite (pose parada) em cada estágio

@export_group("Ritmo")
## Relógio da física da slime (1.0 = original). 0.8 = tudo 20% mais lento (andar, pulo, queda,
## parede, portal) com a MESMA altura e alcance de
## pulo; os números abaixo ficam em "tempo da slime".
@export var ritmo := 0.8

@export_group("Andar e correr (Super Meat Boy)")
@export var velocidade_andar := 150.0
@export var velocidade_correr := 225.0  ## segurando o botão Correr
@export var aceleracao := 1100.0  ## do zero até andar em ~0,14 s
@export var aceleracao_correr := 380.0  ## de andar até correr em ~0,2 s (embalo)
@export var freio := 1700.0  ## soltar ou virar: para em ~0,13 s correndo
@export var reducao := 820.0  ## no chão, perde o embalo acima da velocidade alvo
@export var reducao_ar := 160.0  ## no ar, quase conserva o embalo
@export var multiplicador_ar := 0.80  ## controle no ar com um pouco de inércia
@export var bonus_rastro := 1.22  ## velocidade andando sobre o próprio rastro

@export_group("Pulo (Super Meat Boy)")
@export var pulo := 276.0  ## 30% mais baixo que o original (330): altura ~ v², então v x 0,84
@export var pulo_impulso_horizontal := 36.0
@export var corte_pulo := 0.45  ## multiplicador imediato em vy ao soltar o botão na subida
@export var gravidade_subida := 980.0
@export var gravidade_queda := 1520.0
@export var meia_gravidade := 54.0  ## topo suave segurando o pulo
@export var queda_maxima := 420.0
@export var queda_rapida := 520.0
@export var coyote := 0.10
@export var coyote_portal := 0.25  ## janela generosa para dar outro pulo ao sair do portal
@export var buffer_pulo := 0.10
@export var canto := 6  ## correção de quina em px

@export_group("Parede (Super Meat Boy)")
@export var velocidade_deslize := 92.0  ## descida constante e controlada segurando contra a parede
@export var parede_alcance := 5.0
@export var parede_pulo_x := 191.0  ## coice da parede: 212 - 10% (original era 265)
@export var parede_pulo_y := 272.0
## blend curto: segurar p/ parede escala a mesma; p/ fora cruza o vão
@export var parede_trava := 0.09
@export var coyote_parede := 0.09  ## permite soltar a seta 1-4 frames antes do pulo sem cair

@export_group("Atravessar (Portal de Gosma)")
@export var folga_portal := 12.0  ## distância máxima (px) entre a slime e a face pintada
@export var buffer_atravessar := 0.10
@export var velocidade_portal := 520.0
@export var velocidade_saida_portal := 380.0
@export var portal_pulo_horizontal := 380.0
## Parada (hitstop) ao entrar e ao sair do portal; o cronômetro da fase para junto
@export var congelamento_entrada_portal := 0.05
@export var congelamento_saida_portal := 0.05

@export_group("Massa")
@export var massa_maxima := 100.0
@export var custo_face := 4.5
@export var custo_pulo := 1.5
@export var massa_ultimo_pixel := 8.0
@export var massa_lupa := 25.0  ## a lupa do último pixel já aparece abaixo desta massa

var fase: Fase
var massa := 100.0
var estado := Estado.NORMAL
var olhar := 1.0
var no_rastro := false
## chegou à bandeira: para o relógio e fica feliz (ou triste, se a medalha não passa de fase)
var chegou := false
var triste := false
var comecou := false  ## vira true no primeiro comando do jogador nesta run (liga os cronômetros)
var motivo_fim := ""
var deslizando_parede := 0  # -1 esquerda, 1 direita, 0 não
# portal completo (com "destino") na direção mirada; vazio = não brilha
var mira_portal: Dictionary = {}

var _chao_rastro := false  # chão sob a slime já tinha gosma quando ela chegou nele (pulo grátis)
var _parede_rastro := false  # idem para a parede do wall jump
var _tempo_chegou_chao := -1.0
var _tempo_chegou_parede := -1.0
var _tempo_triste := 0.0  # relógio da lágrima
var _tempo_morte := 0.0
var _regiao_morte := Rect2()
var _espelhar_morte := false

var _textura_slime: Texture2D
var _textura_olhos: Texture2D
var _textura_silhueta: Texture2D  # sprite todo branco, para o contorno de luz do "pode atravessar"
var _direcao_portal := Vector2.ZERO
var _tempo_buffer_atravessar := 0.0
var _tempo_congelado := 0.0
var _tempo_coyote := 0.0
var _tempo_buffer_pulo := 0.0
var _pulando := false
var _tempo_minimo_pulo := 0.0
var _saiu_portal := false
var _tempo_forca := 0.0
var _forca_x := 0.0
var _ultimo_lado_parede := 0
var _tempo_coyote_parede := 0.0
var _distancia_rastejo := 0.0
var _tempo_parada := 0.0
var _tempo_pouso := 0.0
var _duracao_pouso := 0.16
var _forca_pouso := 0.0  # 0.0 = quedinha leve, 1.0 = queda forte com esmagamento fundo e rebote
var _tempo_piscar := 2.8
var _tempo_fantasma := 0.0
var _tempo_gota_parede := 0.0
var _tempo_efeito_velocidade := 0.0  # ritmo das silhuetas/poeira de velocidade correndo
# globos oculares deslizam pelo corpo para onde a slime olha (suavizado)
var _deslocamento_olhos := Vector2.ZERO
var _era_ultimo := false
var _no_chao_antes := false
var _portal_inicio := Vector2.ZERO
var _portal_fim := Vector2.ZERO
var _tempo_portal := 0.0
var _portal_duracao := 0.10
# onde a coroa da Slime Real se apoia (calculado ao desenhar o corpo)
var _topo_coroa := Vector2.ZERO


func _init() -> void:
	collision_layer = 4
	collision_mask = 1
	floor_snap_length = 0.0
	floor_block_on_wall = false
	safe_margin = 0.08
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var forma := CollisionShape2D.new()
	var retangulo_colisao := RectangleShape2D.new()
	retangulo_colisao.size = TAMANHO
	forma.shape = retangulo_colisao
	add_child(forma)
	z_index = 3
	_textura_slime = SlimeReal.textura(load("res://arte/slime.png"))
	_textura_olhos = load("res://arte/olhos.png")
	if _textura_olhos and _textura_olhos_branco == null:
		_preparar_pupilas()
	if _textura_slime:
		var imagem := _textura_slime.get_image()
		imagem.decompress()
		imagem.convert(Image.FORMAT_RGBA8)
		if _pixels_estagio.is_empty():
			for estagio in ESTAGIOS_TOTAL:
				var quantidade_pixels := 0
				for y in CELULA_SPRITE:
					for x in CELULA_SPRITE:
						if imagem.get_pixel(x, estagio * CELULA_SPRITE + y).a > 0.0:
							quantidade_pixels += 1
				_pixels_estagio.append(quantidade_pixels)
		for y in imagem.get_height():
			for x in imagem.get_width():
				if imagem.get_pixel(x, y).a > 0.0:
					imagem.set_pixel(x, y, Color.WHITE)
		_textura_silhueta = ImageTexture.create_from_image(imagem)


func _ready() -> void:
	massa = massa_maxima


func _physics_process(delta: float) -> void:
	if estado == Estado.MORTO:
		return
	var jogo := get_node_or_null("/root/Jogo")
	if jogo and jogo.debug_massa_infinita_ativa():
		massa = massa_maxima
	# A slime vive num relógio próprio, mais lento: toda a física e os timers dela usam este delta
	delta *= ritmo

	if fase and fase.em_apresentacao():
		# Durante a apresentação da câmera a slime só assenta no chão, sem receber comandos
		_tempo_buffer_pulo = 0.0
		_tempo_buffer_atravessar = 0.0
		velocity.x = 0.0
		velocity.y = move_toward(velocity.y, queda_maxima, gravidade_queda * delta)
		_mover(delta)
		_pintar(delta)
		return

	# Captura buffers mesmo durante frames de congelamento!
	if Input.is_action_just_pressed("pulo"):
		_tempo_buffer_pulo = buffer_pulo
	else:
		_tempo_buffer_pulo -= delta
	if Input.is_action_just_pressed("atravessar"):
		_tempo_buffer_atravessar = buffer_atravessar
	else:
		_tempo_buffer_atravessar -= delta

	if (
		not comecou
		and (
			_tempo_buffer_pulo > 0.0
			or _tempo_buffer_atravessar > 0.0
			or direcao_mira() != Vector2.ZERO
		)
	):
		comecou = true

	if _tempo_congelado > 0.0:
		_tempo_congelado -= delta
		return

	_tempo_minimo_pulo = maxf(_tempo_minimo_pulo - delta, 0.0)
	_tempo_pouso = maxf(_tempo_pouso - delta, 0.0)

	match estado:
		Estado.NORMAL:
			_normal(delta)
		Estado.PORTAL:
			_portal(delta)

	if estado == Estado.MORTO:
		return
	if estado != Estado.PORTAL:
		_pintar(delta)
	# Atravessando, o caminho pode cortar pedra fora dos enquadramentos (a saída já foi validada
	# por PortalGosma.caixa_livre): só conta queda fora do portal
	if estado != Estado.PORTAL and fase.fora_da_fase(global_position):
		morrer("queda")
		return
	# Não interrompe uma travessia de portal no meio
	if massa <= 0.0 and estado == Estado.NORMAL:
		massa = 0.0
		morrer("massa")
		return

	var ultimo := e_ultimo_pixel()
	if ultimo and not _era_ultimo:
		ultimo_pixel.emit()
	_era_ultimo = ultimo


func _process(delta: float) -> void:
	_tempo_parada += delta
	if estado == Estado.MORTO:
		_tempo_morte += delta
	# Globos oculares escorregam pelo corpo: sem mira, um pouco para o lado em que virou (mais
	# correndo); mirando, vão até 3 px para o lado e 2 px para cima/baixo, inclusive nas diagonais
	var alvo_olho := Vector2(
		olhar * (1.0 + clampf(absf(velocity.x) / velocidade_correr, 0.0, 1.0)), 0.0
	)
	var mira := (
		direcao_mira()
		if (estado != Estado.MORTO and (fase == null or not fase.em_apresentacao()))
		else Vector2.ZERO
	)
	if mira != Vector2.ZERO:
		alvo_olho = Vector2(
			signf(mira.x) * 3.0 if absf(mira.x) > 0.1 else olhar,
			signf(mira.y) * 2.0 if absf(mira.y) > 0.1 else 0.0
		)
	elif _olhando_o_mapa() != Vector2.ZERO:
		# Olhar o mapa: os olhos acompanham para onde a câmera foi (e voltam com ela)
		var para_onde := _olhando_o_mapa().normalized()
		alvo_olho = Vector2(
			signf(para_onde.x) * 3.0 if absf(para_onde.x) > 0.38 else 0.0,
			signf(para_onde.y) * 2.0 if absf(para_onde.y) > 0.38 else 0.0
		)
	if chegou and triste:
		alvo_olho = Vector2(0.0, 1.0)  # cabisbaixa: olhos descem e param de seguir a mira
		_tempo_triste += delta
	_deslocamento_olhos = _deslocamento_olhos.move_toward(alvo_olho, delta * 30.0)
	_tempo_piscar -= delta
	if _tempo_piscar < -0.11:
		_tempo_piscar = randf_range(2.2, 4.4)
	queue_redraw()


func retangulo() -> Rect2:
	return Rect2(global_position - TAMANHO * 0.5, TAMANHO)


func e_ultimo_pixel() -> bool:
	return massa <= massa_ultimo_pixel


func pixels() -> int:
	## Quantos pixels a slime tem agora (contados no sprite do estágio atual)
	var estagio := _estagio_atual()
	return _pixels_estagio[estagio] if estagio < _pixels_estagio.size() else 1


func quase_ultimo_pixel() -> bool:
	return massa <= massa_lupa


func gastar(valor: float) -> void:
	var jogo := get_node_or_null("/root/Jogo")
	if jogo and jogo.debug_massa_infinita_ativa():
		return
	massa = maxf(0.0, massa - valor)


func morrer(motivo: String) -> void:
	if estado == Estado.MORTO:
		return
	_regiao_morte = _regiao_corpo(_estagio_atual(), _pose_corpo())
	_espelhar_morte = olhar < 0.0
	_tempo_morte = 0.0
	estado = Estado.MORTO
	motivo_fim = motivo
	deslizando_parede = 0
	velocity = Vector2.ZERO
	acabou.emit(motivo)


## Deslocamento da câmera pelo Olhar o mapa (zero se não está olhando ou se é pouca coisa)
func _olhando_o_mapa() -> Vector2:
	if fase == null or fase.camera == null or estado == Estado.MORTO:
		return Vector2.ZERO
	var deslocamento: Vector2 = fase.camera.deslocamento_olhar
	return deslocamento if deslocamento.length() > MINIMO_OLHAR_OLHOS else Vector2.ZERO


# --- Leitura de direção (8 setores angulares limpos para analógico e D-Pad) --
## Direção pressionada para andar/mirar. Segurando Olhar o mapa, as direções movem a câmera
## (Fase) e não a slime.
func _vetor_direcao() -> Vector2:
	if Input.is_action_pressed("olhar"):
		return Vector2.ZERO
	return Input.get_vector("esquerda", "direita", "cima", "baixo", 0.25)


func direcao_mira() -> Vector2:
	var vetor_entrada := _vetor_direcao()
	if vetor_entrada.length() < 0.25:
		return Vector2.ZERO
	# Quantiza para um dos 8 setores de 45° (impede diagonais acidentais no analógico!)
	var angulo := snappedf(vetor_entrada.angle(), PI * 0.25)
	var direcao := Vector2(cos(angulo), sin(angulo))
	if absf(direcao.x) < 0.1:
		direcao.x = 0.0
	if absf(direcao.y) < 0.1:
		direcao.y = 0.0
	return direcao.normalized()


func _eixo_x() -> float:
	var vetor_entrada := _vetor_direcao()
	if absf(vetor_entrada.x) < 0.25:
		return 0.0
	return signf(vetor_entrada.x)


func _eixo_y() -> float:
	var vetor_entrada := _vetor_direcao()
	if absf(vetor_entrada.y) < 0.35:
		return 0.0
	return signf(vetor_entrada.y)


# --- NORMAL (Movimento + Pulo + Parede estilo Super Meat Boy) ----------------
func _normal(delta: float) -> void:
	var entrada_x := _eixo_x()
	var entrada_y := _eixo_y()
	var no_chao := is_on_floor()

	if no_chao:
		_tempo_coyote = coyote
		_saiu_portal = false
		deslizando_parede = 0
		_tempo_coyote_parede = 0.0
	else:
		_tempo_coyote -= delta
		_tempo_coyote_parede -= delta

	# Blend curto pós-wall-jump: evita colar na parede no frame 1, mas devolve controle rápido
	var entrada_x_efetiva := entrada_x
	if _tempo_forca > 0.0:
		_tempo_forca -= delta
		entrada_x_efetiva = lerpf(
			entrada_x, _forca_x, clampf(_tempo_forca / parede_trava, 0.0, 1.0)
		)

	if entrada_x != 0.0 and deslizando_parede == 0:
		olhar = entrada_x

	# Andar/correr estilo SMB: arranca até andar, embala
	# até correr; virar derrapa; no ar conserva embalo
	var multiplicador := 1.0 if no_chao else multiplicador_ar
	var correndo := Input.is_action_pressed("correr")
	var velocidade_alvo := (
		(velocidade_correr if correndo else velocidade_andar)
		* (bonus_rastro if no_rastro and no_chao else 1.0)
	)
	var alvo := entrada_x_efetiva * velocidade_alvo
	if (
		entrada_x_efetiva == 0.0
		or (velocity.x != 0.0 and signf(velocity.x) != signf(entrada_x_efetiva))
	):
		velocity.x = move_toward(velocity.x, alvo, freio * multiplicador * delta)
	elif absf(velocity.x) > absf(alvo):
		velocity.x = move_toward(velocity.x, alvo, (reducao if no_chao else reducao_ar) * delta)
	elif absf(velocity.x) < velocidade_andar:
		velocity.x = move_toward(velocity.x, alvo, aceleracao * multiplicador * delta)
	else:
		velocity.x = move_toward(velocity.x, alvo, aceleracao_correr * multiplicador * delta)

	# Detecção de parede para Wall Slide e Coyote de Parede
	var encosto := _parede(1.5, 1.0)
	if encosto == 0:
		encosto = _parede(1.5, -1.0)
	if not no_chao and encosto != 0:
		_ultimo_lado_parede = encosto
		_tempo_coyote_parede = coyote_parede

	if (
		not no_chao
		and entrada_x != 0.0
		and _parede(1.8, entrada_x) != 0
		and velocity.y >= -15.0
		and _tempo_forca <= 0.0
	):
		deslizando_parede = int(entrada_x)
		olhar = -entrada_x
		_pulando = false
		move_and_collide(Vector2(entrada_x * 1.5, 0.0))
		velocity.x = 0.0
		if velocity.y > velocidade_deslize:
			velocity.y = move_toward(velocity.y, velocidade_deslize, 2400.0 * delta)
		else:
			velocity.y = move_toward(velocity.y, velocidade_deslize, 550.0 * delta)
		_tempo_gota_parede -= delta
		if _tempo_gota_parede <= 0.0 and fase.efeitos:
			_tempo_gota_parede = 0.14
			fase.efeitos.espirrar_gosma(
				global_position + Vector2(entrada_x * 5.0, 4.0), Vector2(-entrada_x, -0.5), 1, 35.0
			)
	else:
		deslizando_parede = 0
		# Corte seco do pulo ao soltar o botão na subida (assinatura SMB)
		if (
			_pulando
			and _tempo_minimo_pulo <= 0.0
			and velocity.y < 0.0
			and not Input.is_action_pressed("pulo")
		):
			velocity.y *= corte_pulo
			_pulando = false
		if velocity.y >= 0.0:
			_pulando = false

		var queda_limite := queda_rapida if (entrada_y > 0.0 and not no_chao) else queda_maxima
		var gravidade := gravidade_subida if velocity.y < 0.0 else gravidade_queda
		if absf(velocity.y) < meia_gravidade and Input.is_action_pressed("pulo"):
			gravidade *= 0.5
		velocity.y = move_toward(velocity.y, queda_limite, gravidade * delta)

	# Pulo / Pulo Pós-Portal / Wall Jump
	if _tempo_buffer_pulo > 0.0:
		if _tempo_coyote > 0.0:
			if _saiu_portal:
				_pulo_portal(entrada_x)
			else:
				_pular(entrada_x)
		else:
			var lado := _parede(parede_alcance, 1.0)
			if lado == 0:
				lado = _parede(parede_alcance, -1.0)
			if lado == 0 and _tempo_coyote_parede > 0.0:
				lado = _ultimo_lado_parede
			if lado != 0:
				_pulo_parede(-float(lado))

	# Atravessar (Portal de Gosma em 8 direções)
	_atualizar_mira_portal()
	# Segurar Atravessar também vale: entra sozinha no
	# primeiro portal que aparecer (encadeia embalo)
	if (
		(_tempo_buffer_atravessar > 0.0 or Input.is_action_pressed("atravessar"))
		and not mira_portal.is_empty()
	):
		_atravessar()
		return

	_mover(delta)
	_efeitos_velocidade(delta)
	if is_on_floor() and absf(velocity.x) > 5.0:
		_distancia_rastejo += absf(velocity.x) * delta
	elif is_on_floor():
		_distancia_rastejo = 0.0


func correndo_rapido() -> bool:
	# Efeitos de velocidade só segurando Correr (embalo de wall jump/portal não conta)
	return Input.is_action_pressed("correr") and absf(velocity.x) > velocidade_andar * 1.05


func _efeitos_velocidade(delta: float) -> void:
	# Correndo acima da velocidade de andar: silhuetas
	# e respingos ficam para trás (sensação de embalo)
	if not correndo_rapido() or not fase.efeitos:
		_tempo_efeito_velocidade = 0.0
		return
	_tempo_efeito_velocidade -= delta
	if _tempo_efeito_velocidade > 0.0:
		return
	_tempo_efeito_velocidade = 0.05
	# opaco: rosa translúcido sobre o verde vira cinza
	_emitir_fantasma(Color(SlimeReal.cor(Paleta.SLIME_LUZ), 0.85))
	if is_on_floor():
		var sentido_tras := -signf(velocity.x)
		fase.efeitos.espirrar_gosma(
			global_position + Vector2(sentido_tras * 5.0, 5.0), Vector2(sentido_tras, -0.7), 1, 50.0
		)


func _pular(entrada_x: float) -> void:
	_tempo_buffer_pulo = 0.0
	_tempo_coyote = 0.0
	_tempo_pouso = 0.0
	_pulando = true
	deslizando_parede = 0
	velocity.y = -pulo
	velocity.x += entrada_x * pulo_impulso_horizontal
	if not _chao_rastro:
		gastar(custo_pulo)
	SomJogo.tocar(self, "pulo", 0.06)
	if fase.efeitos:
		fase.efeitos.espirrar_gosma(
			global_position + Vector2(0, 6), Vector2(-entrada_x * 0.4, -1.0), 3, 55.0
		)


func _pulo_portal(entrada_x: float) -> void:
	# Pulo no coyote pós-portal: conserva/impulsiona a horizontal
	_tempo_buffer_pulo = 0.0
	_tempo_coyote = 0.0
	_saiu_portal = false
	_pulando = true
	velocity.y = -pulo
	var direcao_horizontal := entrada_x if entrada_x != 0.0 else signf(velocity.x)
	var contra_embalo := (
		entrada_x != 0.0 and absf(velocity.x) > 1.0 and signf(entrada_x) != signf(velocity.x)
	)
	if contra_embalo:
		# Apertando o lado oposto ao embalo: não inverte a
		# velocidade; o controle aéreo freia normalmente
		olhar = entrada_x
	elif direcao_horizontal != 0.0:
		velocity.x = direcao_horizontal * maxf(absf(velocity.x), portal_pulo_horizontal)
		olhar = direcao_horizontal
	# Saída de portal sempre tem gosma: pulo grátis
	SomJogo.tocar(self, "pulo", 0.06)
	if fase.efeitos:
		fase.efeitos.estouro_portal(global_position + Vector2(0, 5), Vector2(0, 1), 7)


func _pulo_parede(direcao: float) -> void:
	_tempo_buffer_pulo = 0.0
	_tempo_coyote = 0.0
	_tempo_coyote_parede = 0.0
	deslizando_parede = 0
	_pulando = true
	_tempo_minimo_pulo = 0.07
	velocity = Vector2(direcao * parede_pulo_x, -parede_pulo_y)
	_tempo_forca = parede_trava
	_forca_x = direcao
	olhar = direcao
	if not _pintar_parede_do_pulo(-int(direcao)):
		gastar(custo_pulo)
	SomJogo.tocar(self, "pulo", 0.06)
	if fase.efeitos:
		fase.efeitos.espirrar_gosma(
			global_position + Vector2(-direcao * 5.0, 2.0), Vector2(direcao, -0.6), 4, 65.0
		)


## O wall jump vale com a parede a até `parede_alcance` px, mas _pintar só pinta encostada (<
## 1.5 px): aqui pinta a face da parede de onde a slime pulou (e cobra as faces novas). Devolve
## se o pulo é grátis (todas as faces tocadas já tinham gosma antes de ela chegar nessa parede).
func _pintar_parede_do_pulo(lado: int) -> bool:
	var retangulo_slime := retangulo()
	var tamanho_tile := float(Fase.TILE)
	var coluna: int
	var lado_face: int
	if lado > 0:
		coluna = floori((retangulo_slime.end.x + parede_alcance) / tamanho_tile)
		lado_face = Rastro.ESQUERDA
	else:
		coluna = ceili((retangulo_slime.position.x - parede_alcance) / tamanho_tile) - 1
		lado_face = Rastro.DIREITA
	var chegada := _tempo_chegou_parede if _tempo_chegou_parede >= 0.0 else fase.rastro._tempo
	var tocou := false
	var antiga := true
	var novas := 0
	for linha in _faixa(retangulo_slime.position.y, retangulo_slime.end.y):
		var resultado := fase.rastro.pintar(Vector2i(coluna, linha), lado_face)
		if resultado == Rastro.NADA:
			continue
		tocou = true
		if resultado == Rastro.NOVA:
			novas += 1
			antiga = false
		elif float(fase.rastro.faces[Vector3i(coluna, linha, lado_face)]) >= chegada:
			antiga = false
	if novas > 0:
		gastar(novas * custo_face)
	if not tocou:
		return _parede_rastro  # coyote de parede: já se afastou, vale o que foi pintado no contato
	return antiga


func _parede(distancia: float, direcao: float) -> int:
	if direcao == 0.0:
		return 0
	return int(direcao) if test_move(global_transform, Vector2(direcao * distancia, 0)) else 0


# --- ATRAVESSAR (Portal de Gosma em 8 direções) -----------------------------
func _direcao_atravessar() -> Vector2:
	var direcao := direcao_mira()
	if direcao == Vector2.ZERO:
		direcao = Vector2(olhar, 0.0)
	return direcao


func _atualizar_mira_portal() -> void:
	var direcao := _direcao_atravessar()
	# Distância do centro até a face, ao longo da direção, com a folga permitida
	var alcance := (TAMANHO.x * 0.5 + folga_portal) / maxf(absf(direcao.x), absf(direcao.y))
	var info := fase.buscar_portal(global_position, direcao, alcance)
	# Só existe portal com saída pintada: sem ela, nem
	# brilha nem deixa apertar (nada de morrer na parede)
	mira_portal = info if info.has("destino") else {}


func _atravessar() -> void:
	var info := mira_portal
	_tempo_buffer_atravessar = 0.0
	deslizando_parede = 0
	_pulando = false
	_saiu_portal = false
	_direcao_portal = info["direcao"]
	if absf(_direcao_portal.x) > 0.1:
		olhar = signf(_direcao_portal.x)
	_entrar_portal(info)


## Parada do portal em andamento (Fase não conta o cronômetro enquanto isso)
func esta_congelada() -> bool:
	return _tempo_congelado > 0.0


func _entrar_portal(info: Dictionary) -> void:
	estado = Estado.PORTAL
	mira_portal = {}
	_portal_inicio = global_position
	_portal_fim = info["destino"]
	var distancia := _portal_inicio.distance_to(_portal_fim)
	_portal_duracao = clampf(distancia / velocidade_portal, 0.08, 0.45)
	_tempo_portal = 0.0
	_tempo_congelado = congelamento_entrada_portal * escala_congelamento
	_tempo_fantasma = 0.0
	velocity = _direcao_portal * velocidade_portal
	fase.registrar_portal_usado(info, _portal_duracao)
	SomJogo.tocar(self, "atravessar", 0.04)


func _portal(delta: float) -> void:
	_tempo_fantasma -= delta
	if _tempo_fantasma <= 0.0:
		_tempo_fantasma = 0.03
		_emitir_fantasma(Paleta.PORTAL_NUCLEO)

	_tempo_portal += delta
	var progresso := clampf(_tempo_portal / _portal_duracao, 0.0, 1.0)
	global_position = _portal_inicio.lerp(_portal_fim, progresso)
	if progresso >= 1.0:
		_sair_portal()


func _sair_portal() -> void:
	global_position = _portal_fim
	estado = Estado.NORMAL
	_tempo_coyote = coyote_portal
	_saiu_portal = true
	_pulando = false
	_tempo_congelado = congelamento_saida_portal * escala_congelamento
	fase.registrar_saida_portal(global_position, _direcao_portal)
	velocity = _direcao_portal * velocidade_saida_portal
	if velocity.y < 0.0:
		velocity.y *= 0.75

	# Buffer na saída do portal: permite emendar pulo no ar
	if _tempo_buffer_pulo > 0.0:
		_pulo_portal(_eixo_x())


# --- Movimento com correção de quinas ----------------------------------------
func _mover(delta: float) -> void:
	var passo := velocity * delta
	# Subindo e raspando na quina de um teto: escorrega pelo canto
	if velocity.y < 0.0 and test_move(global_transform, Vector2(0, passo.y)):
		var ordem := [1, -1] if velocity.x >= 0.0 else [-1, 1]
		var feito := false
		for distancia_correcao in range(1, canto + 1):
			for sentido: int in ordem:
				var transformacao := global_transform.translated(
					Vector2(sentido * distancia_correcao, 0)
				)
				if (
					not test_move(global_transform, Vector2(sentido * distancia_correcao, 0))
					and not test_move(transformacao, Vector2(0, passo.y))
				):
					global_position.x += sentido * distancia_correcao
					feito = true
					break
			if feito:
				break
	var velocidade_y_antes := velocity.y
	# move_and_slide usa o delta real do motor: escala a velocidade para andar no relógio da slime
	velocity *= ritmo
	move_and_slide()
	velocity /= ritmo
	var no_chao := is_on_floor()
	if no_chao and not _no_chao_antes and velocidade_y_antes > 95.0:
		_forca_pouso = clampf((velocidade_y_antes - 95.0) / 290.0, 0.0, 1.0)
		_duracao_pouso = lerpf(0.15, 0.28, _forca_pouso)
		_tempo_pouso = _duracao_pouso
		if fase.efeitos:
			var gotas := (
				5 if velocidade_y_antes > 300.0 else (3 if velocidade_y_antes > 200.0 else 2)
			)
			fase.efeitos.espirrar_gosma(
				global_position + Vector2(0, 6), Vector2.UP, gotas, lerpf(42.0, 62.0, _forca_pouso)
			)
	_no_chao_antes = no_chao


# --- Pintura de rastro nas faces encostadas ----------------------------------
func _pintar(_delta: float) -> void:
	var retangulo_slime := retangulo()
	var tamanho_tile := float(Fase.TILE)
	var novas := 0
	var pisou := false
	var pisou_seco := false
	var tempo := fase.rastro._tempo

	if _encostado(retangulo_slime.end.y):
		if _tempo_chegou_chao < 0.0:
			_tempo_chegou_chao = tempo
		var linha := roundi(retangulo_slime.end.y / tamanho_tile)
		var antigo := true
		for coluna in _faixa(retangulo_slime.position.x, retangulo_slime.end.x):
			var resultado := fase.rastro.pintar(Vector2i(coluna, linha), Rastro.CIMA)
			if resultado != Rastro.NADA:
				pisou = true
			if resultado == Rastro.NOVA:
				novas += 1
				pisou_seco = true
			# Rastro = gosma que já estava lá quando a slime chegou neste chão
			if (
				resultado == Rastro.NOVA
				or (
					resultado == Rastro.JA_TINHA
					and (
						float(fase.rastro.faces[Vector3i(coluna, linha, Rastro.CIMA)])
						>= _tempo_chegou_chao
					)
				)
			):
				antigo = false
		_chao_rastro = pisou and antigo
	if not pisou and not is_on_floor():
		_tempo_chegou_chao = -1.0
	if _encostado(retangulo_slime.position.y):
		var linha := roundi(retangulo_slime.position.y / tamanho_tile) - 1
		for coluna in _faixa(retangulo_slime.position.x, retangulo_slime.end.x):
			novas += int(fase.rastro.pintar(Vector2i(coluna, linha), Rastro.BAIXO) == Rastro.NOVA)
	var tocou_parede := false
	var parede_antiga := true
	for lado_x: int in [Rastro.ESQUERDA, Rastro.DIREITA]:
		var borda := (
			retangulo_slime.end.x if lado_x == Rastro.ESQUERDA else retangulo_slime.position.x
		)
		if not _encostado(borda):
			continue
		if _tempo_chegou_parede < 0.0:
			_tempo_chegou_parede = tempo
		var coluna := roundi(borda / tamanho_tile) - (0 if lado_x == Rastro.ESQUERDA else 1)
		for linha in _faixa(retangulo_slime.position.y, retangulo_slime.end.y):
			var resultado := fase.rastro.pintar(Vector2i(coluna, linha), lado_x)
			if resultado == Rastro.NADA:
				continue
			tocou_parede = true
			if resultado == Rastro.NOVA:
				novas += 1
				parede_antiga = false
			elif float(fase.rastro.faces[Vector3i(coluna, linha, lado_x)]) >= _tempo_chegou_parede:
				parede_antiga = false
	if tocou_parede:
		_parede_rastro = parede_antiga
	elif deslizando_parede == 0 and _tempo_coyote_parede <= 0.0:
		_tempo_chegou_parede = -1.0
		_parede_rastro = false  # longe da parede: não carrega o "grátis" de uma parede anterior

	no_rastro = pisou and not pisou_seco
	if novas > 0:
		gastar(novas * custo_face)


func _encostado(vetor_entrada: float) -> bool:
	var tamanho_tile := float(Fase.TILE)
	return absf(vetor_entrada - roundf(vetor_entrada / tamanho_tile) * tamanho_tile) < 1.5


func _faixa(de: float, ate: float) -> Array:
	var tamanho_tile := float(Fase.TILE)
	return range(floori((de + 0.6) / tamanho_tile), floori((ate - 0.6) / tamanho_tile) + 1)


# --- Desenho em Pixel Art (9 estágios esféricos + olhos expressivos) ---------
func _estagio_atual() -> int:
	if e_ultimo_pixel():
		return 0
	var fracao := clampf(
		(massa - massa_ultimo_pixel) / maxf(1.0, massa_maxima - massa_ultimo_pixel), 0.0, 1.0
	)
	return clampi(1 + floori(fracao * 7.99), 1, 8)


func _pose_corpo() -> int:
	if chegou and triste and is_on_floor():
		return Pose.POUSO  # murcha, achatada no chão
	if estado == Estado.PORTAL:
		return Pose.PORTAL_ESFERA
	if deslizando_parede != 0:
		return Pose.PAREDE
	if not is_on_floor():
		# No ar: 100% redonda no ápice, gota subindo/caindo e inclinada saltando com velocidade!
		if absf(velocity.y) < 75.0:
			if absf(velocity.x) > velocidade_correr * 1.15:
				return Pose.VELOZ_H
			return Pose.APICE_AR
		if velocity.y < 0.0:
			return Pose.PULO_VELOZ if absf(velocity.x) > 125.0 else Pose.PULO_SUBIDA
		return (
			Pose.CAINDO_VELOZ if (velocity.y > 240.0 or absf(velocity.x) > 155.0) else Pose.CAINDO
		)
	if _tempo_pouso > 0.0:
		var progresso_pouso := clampf(1.0 - _tempo_pouso / maxf(0.01, _duracao_pouso), 0.0, 1.0)
		# Se já está correndo rápido no fim da recuperação, devolve logo a animação de corrida
		var correndo_na_saida := absf(velocity.x) > 55.0 and progresso_pouso > 0.62
		if not correndo_na_saida:
			if _forca_pouso >= 0.55:
				if progresso_pouso < 0.16:
					return Pose.POUSO_CONTATO
				if progresso_pouso < 0.34:
					return Pose.POUSO
				if progresso_pouso < 0.64:
					return Pose.POUSO_PESADO
				if progresso_pouso < 0.80:
					return Pose.POUSO
				return Pose.POUSO_REBOTE
			if progresso_pouso < 0.24:
				return Pose.POUSO_CONTATO
			if progresso_pouso < 0.68:
				return Pose.POUSO
			return Pose.POUSO_REBOTE
	var entrada_x := _eixo_x()
	if entrada_x != 0.0 and absf(velocity.x) > 65.0 and signf(velocity.x) != signf(entrada_x):
		return Pose.FREIO
	if absf(velocity.x) > 12.0:
		var correndo := absf(velocity.x) > velocidade_andar * 1.08
		const CICLO_ANDAR := [Pose.CORRE_IMPULSO, Pose.CORRE_ARCO, Pose.IDLE_1, Pose.CORRE_ARCO]
		const CICLO_CORRER := [
			Pose.CORRE_ESTICA, Pose.CORRE_IMPULSO, Pose.CORRE_ARCO, Pose.CORRE_ESTICA
		]
		var ciclo := CICLO_CORRER if correndo else CICLO_ANDAR
		return ciclo[int(_distancia_rastejo / (8.5 if correndo else 7.5)) % ciclo.size()]
	return Pose.IDLE_2 if fmod(_tempo_parada, 1.35) > 0.72 else Pose.IDLE_1


func _regiao_corpo(estagio: int, pose: int) -> Rect2:
	var linha := estagio
	return Rect2(pose * CELULA_SPRITE, linha * CELULA_SPRITE, CELULA_SPRITE, CELULA_SPRITE)


func _emitir_fantasma(cor: Color) -> void:
	if not fase.efeitos:
		return
	var pose := _pose_corpo()
	var regiao := _regiao_corpo(_estagio_atual(), pose)
	var espelhado := (deslizando_parede == -1) if pose == Pose.PAREDE else (olhar < 0.0)
	fase.efeitos.adicionar_fantasma(global_position, regiao, espelhado, cor)


func _draw() -> void:
	var ajuste_subpixel := global_position.round() - global_position
	var y_pe := TAMANHO.y * 0.5
	if estado == Estado.MORTO:
		if motivo_fim == "massa":
			_desenhar_olhos(
				1 if _tempo_piscar < 0.0 else 3,
				ajuste_subpixel + Vector2(0, y_pe - 4.0),
				olhar < 0.0
			)
		elif motivo_fim != "queda" and _tempo_morte < DURACAO_ESTOURO and _textura_slime:
			# Achata contra o pé e clareia até estourar
			var progresso := clampf(_tempo_morte / DURACAO_ESTOURO, 0.0, 1.0)
			var escala := Vector2(1.0 + 0.45 * progresso, 1.0 - 0.5 * progresso)
			draw_set_transform(ajuste_subpixel + Vector2(0.0, y_pe), 0.0, escala)
			var destino := Rect2(
				Vector2(-14.0, -19.0 - y_pe), Vector2(CELULA_SPRITE, CELULA_SPRITE)
			)
			if _espelhar_morte:
				destino.size.x = -float(CELULA_SPRITE)
			var clarear := 1.0 + 1.2 * progresso
			draw_texture_rect_region(
				_textura_slime, destino, _regiao_morte, Color(clarear, clarear, clarear, 1.0)
			)
			draw_set_transform(Vector2.ZERO)
		return

	var estagio := _estagio_atual()
	var pose := _pose_corpo()
	var espelhar_corpo := (deslizando_parede == -1) if pose == Pose.PAREDE else (olhar < 0.0)
	if pose == Pose.PULO_VELOZ or pose == Pose.CAINDO_VELOZ or pose == Pose.VELOZ_H:
		if absf(velocity.x) > 25.0:
			espelhar_corpo = velocity.x < 0.0
	elif pose == Pose.FREIO and absf(velocity.x) > 10.0:
		espelhar_corpo = velocity.x < 0.0

	if _textura_slime:
		var regiao := _regiao_corpo(estagio, pose)
		# y=-19 alinha o pixel PE_Y=24 do sprite 28x28 exatamente no chão (y_pe=+6)
		var destino := Rect2(
			ajuste_subpixel + Vector2(-14.0, -19.0), Vector2(CELULA_SPRITE, CELULA_SPRITE)
		)
		if espelhar_corpo:
			destino.size.x = -float(CELULA_SPRITE)
		var cor_modulada := Color.WHITE
		if estado != Estado.PORTAL and not mira_portal.is_empty():
			# Pode atravessar: contorno de luz pulsante em volta do corpo + corpo mais claro
			var pulso := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.018)
			var halo := Paleta.PORTAL_NUCLEO.lerp(Paleta.OURO_LUZ, pulso)
			if _textura_silhueta:
				for deslocamento: Vector2 in [
					Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)
				]:
					draw_texture_rect_region(
						_textura_silhueta,
						Rect2(destino.position + deslocamento, destino.size),
						regiao,
						halo
					)
			cor_modulada = Color(1.0 + 0.25 * pulso, 1.0 + 0.25 * pulso, 1.0 + 0.25 * pulso, 1.0)
		draw_texture_rect_region(_textura_slime, destino, regiao, cor_modulada)
		if SlimeReal.ativa:
			var topo := SlimeReal.topo_da_cabeca(regiao)
			var meio_x := (
				destino.position.x + (CELULA_SPRITE - topo.x if espelhar_corpo else topo.x)
			)
			_topo_coroa = Vector2(meio_x, destino.position.y + topo.y)

	# Atravessando a parede: esfera luminosa limpa e fluida (como no rascunho!)
	if estado == Estado.PORTAL:
		return

	# Linhas de velocidade atrás do corpo correndo
	if correndo_rapido():
		var sentido_tras := -signf(velocity.x)
		var forca := clampf(
			(absf(velocity.x) - velocidade_andar) / maxf(1.0, velocidade_correr - velocidade_andar),
			0.3,
			1.0
		)
		var tique := int(Time.get_ticks_msec() / 50)
		for indice in 3:
			var y := y_pe - 3.0 - float(indice) * 3.0
			var comprimento := roundf((4.0 + float((tique + indice * 2) % 3) * 2.0) * forca)
			var x_inicio := sentido_tras * (8.0 + float((tique + indice) % 2))
			var cor := Color(Paleta.NUVEM_LUZ, 0.75 if indice == 1 else 0.5)
			var inicio_linha := minf(x_inicio, x_inicio + sentido_tras * comprimento)
			draw_rect(
				Rect2(ajuste_subpixel + Vector2(inicio_linha, y), Vector2(comprimento, 1.0)), cor
			)

	# No estágio de 1 pixel, destaca o último pixel com brilho vivo (mesmo sobre o rastro rosa!)
	if estagio == 0:
		var cor_ultimo_pixel := (
			Paleta.SLIME_BRILHO if int(Time.get_ticks_msec() / 120) % 2 == 0 else Paleta.SLIME_COR
		)
		var y_ultimo_pixel := y_pe - 2.0 if is_on_floor() else y_pe - 4.0
		draw_rect(
			Rect2(ajuste_subpixel + Vector2(-1.0, y_ultimo_pixel), Vector2(3.0, 2.0)),
			Paleta.SLIME_CONTORNO
		)
		draw_rect(
			Rect2(ajuste_subpixel + Vector2(0.0, y_ultimo_pixel), Vector2(1.0, 1.0)),
			cor_ultimo_pixel
		)

	# Posição dinâmica dos olhos por estágio e pose (nunca encolhem!)
	const ALTURA_ESTAGIO := [1, 2, 4, 6, 7, 9, 11, 12, 14]
	var altura := float(ALTURA_ESTAGIO[estagio])
	var deslocamento_x_olhos := 0.0
	var deslocamento_y_olhos := y_pe - altura * 0.55 - 1.0
	if estagio <= 1:
		deslocamento_y_olhos = y_pe - 6.0
	elif estagio <= 3:
		deslocamento_y_olhos = y_pe - altura - 2.0

	match pose:
		Pose.IDLE_2:
			deslocamento_y_olhos += 1.0
		Pose.CORRE_IMPULSO:
			deslocamento_x_olhos = olhar * 1.0
		Pose.CORRE_ARCO:
			deslocamento_y_olhos -= 1.0
		Pose.CORRE_ESTICA:
			deslocamento_x_olhos = olhar * 2.0
			deslocamento_y_olhos += 1.0
		Pose.POUSO_CONTATO:
			deslocamento_y_olhos += 1.0
		Pose.POUSO:
			deslocamento_y_olhos += 2.0
		Pose.POUSO_PESADO:
			deslocamento_y_olhos += 3.0
		Pose.POUSO_REBOTE:
			deslocamento_y_olhos -= 1.5
		Pose.FREIO:
			deslocamento_x_olhos = -signf(velocity.x) * 1.0 if absf(velocity.x) > 10.0 else 0.0
		Pose.PULO_SUBIDA:
			deslocamento_y_olhos -= 1.0
		Pose.PULO_VELOZ:
			deslocamento_x_olhos = (1.0 if not espelhar_corpo else -1.0) * 1.5
			deslocamento_y_olhos -= 1.0
		Pose.APICE_AR:
			deslocamento_y_olhos -= 0.5
		Pose.CAINDO:
			deslocamento_y_olhos += 1.0
		Pose.CAINDO_VELOZ:
			deslocamento_x_olhos = (1.0 if not espelhar_corpo else -1.0) * 1.0
			deslocamento_y_olhos += 1.5
		Pose.PAREDE:
			deslocamento_x_olhos = float(deslizando_parede) * 1.0
			deslocamento_y_olhos = -1.0
		Pose.VELOZ_H:
			deslocamento_x_olhos = (1.0 if not espelhar_corpo else -1.0) * 2.0

	var pose_olho := 0  # 0 normal, 1 piscando, 2 arregalado, 3 panico, 4 feliz, 5 triste
	if chegou:
		pose_olho = 5 if triste else 4
	elif _tempo_piscar < 0.0:
		pose_olho = 1
	elif estagio <= 1:
		pose_olho = 3
	elif pose == Pose.POUSO_PESADO:
		pose_olho = 1
	elif estagio <= 4:
		pose_olho = 2

	# Olhos olham e deslizam para o lado que o jogador virou (1 px parado, até 2 px correndo)
	var olhos_espelhados := olhar < 0.0
	if pose != Pose.PAREDE:
		deslocamento_x_olhos = _deslocamento_olhos.x
		deslocamento_y_olhos += _deslocamento_olhos.y
	# Arredonda só o deslocamento: `ajuste_subpixel` já alinha
	# a slime à grade (arredondar junto fazia o olho tremer)
	var centro_olhos := (
		ajuste_subpixel + Vector2(deslocamento_x_olhos, deslocamento_y_olhos).round()
	)
	_desenhar_olhos(pose_olho, centro_olhos, olhos_espelhados)
	if chegou and triste:
		_desenhar_lagrima(centro_olhos)
	if SlimeReal.ativa and _textura_slime:
		# Coroa em cima da cabeça, ou dos olhos quando eles ficam acima do corpo (estágios pequenos)
		var base_coroa := Vector2(_topo_coroa.x, minf(_topo_coroa.y, centro_olhos.y - 4.0))
		SlimeReal.desenhar_coroa(self, base_coroa.round())


## Lágrima de 1x2 px escorrendo do canto de fora do olho esquerdo da tela, em loop, apagando no fim
func _desenhar_lagrima(centro_olhos: Vector2) -> void:
	const DURACAO_LAGRIMA := 0.9
	const QUEDA_LAGRIMA := 6.0
	var progresso := fmod(_tempo_triste, DURACAO_LAGRIMA) / DURACAO_LAGRIMA
	var ponto := centro_olhos + Vector2(-4.0, 2.0 + floorf(progresso * QUEDA_LAGRIMA))
	draw_rect(Rect2(ponto, Vector2(1.0, 2.0)), Color(Paleta.CEU_MEIO, 1.0 - progresso * progresso))


func _preparar_pupilas() -> void:
	# Acha, em cada pose de olho, o miolo branco e a
	# pupila escura dentro dele; gera a versão sem pupila
	var imagem := _textura_olhos.get_image()
	imagem.decompress()
	imagem.convert(Image.FORMAT_RGBA8)
	var branco := Paleta.OLHO_BRANCO
	for pose in imagem.get_width() / 16:
		var olhos := []
		for metade in 2:
			var x_inicio := pose * 16 + metade * 8
			var area := Rect2i()
			var achou := false
			for y in imagem.get_height():
				for x in range(x_inicio, x_inicio + 8):
					var cor_pixel := imagem.get_pixel(x, y)
					if cor_pixel.a > 0.0 and cor_pixel.get_luminance() > 0.5:
						if achou:
							area = area.expand(Vector2i(x, y))
						else:
							area = Rect2i(x, y, 0, 0)
							achou = true
			if not achou:
				continue
			area.size += Vector2i.ONE
			var pupila_minimo := Vector2i(99, 99)
			var pupila_maximo := Vector2i(-1, -1)
			for y in range(area.position.y, area.end.y):
				for x in range(area.position.x, area.end.x):
					var cor_pixel := imagem.get_pixel(x, y)
					if cor_pixel.a > 0.0 and cor_pixel.get_luminance() <= 0.5:
						pupila_minimo = pupila_minimo.min(Vector2i(x, y))
						pupila_maximo = pupila_maximo.max(Vector2i(x, y))
						imagem.set_pixel(x, y, branco)
			if pupila_maximo.x < 0:
				continue
			area.position.x -= pose * 16
			olhos.append({"area": area, "tamanho": pupila_maximo - pupila_minimo + Vector2i.ONE})
		if not olhos.is_empty():
			_pupilas[pose] = olhos
	_textura_olhos_branco = ImageTexture.create_from_image(imagem)


func _mira_pupila() -> Vector2:
	# Direção para onde as pupilas olham, no referencial do sprite (x+ = para frente)
	var direcao := direcao_mira()
	if direcao == Vector2.ZERO and _olhando_o_mapa() != Vector2.ZERO:
		# Olhar o mapa: as pupilas olham para onde a câmera foi (8 setores, como a mira)
		var para_onde := _olhando_o_mapa().normalized()
		direcao = Vector2(
			signf(para_onde.x) if absf(para_onde.x) > 0.38 else 0.0,
			signf(para_onde.y) if absf(para_onde.y) > 0.38 else 0.0
		)
	if direcao == Vector2.ZERO:
		return Vector2(1.0, 0.0)
	var frente := -1.0 if olhar < 0.0 else 1.0
	return Vector2(signf(direcao.x) * frente, signf(direcao.y))


func _desenhar_olhos(indice_pose: int, centro: Vector2, espelhar: bool) -> void:
	if not _textura_olhos:
		return
	var origem := centro - Vector2(8.0, 5.0)
	if not _pupilas.has(indice_pose) or estado == Estado.MORTO:
		var destino := Rect2(origem, Vector2(16.0, 10.0))
		if espelhar:
			destino.size.x = -16.0
		draw_texture_rect_region(_textura_olhos, destino, Rect2(indice_pose * 16, 0, 16, 10))
		return
	# Cada olho desenhado à parte: olhando de lado, o olho de trás chega 1 px para perto do
	# da frente (efeito de perfil). Pupila posicionada na direção pressionada (8 direções).
	var mira := _mira_pupila()
	var lado_tela := -mira.x if espelhar else mira.x  # +1 = olhando para a direita da tela
	var olhos: Array = _pupilas[indice_pose]
	for metade in 2:
		var tela := (1 - metade) if espelhar else metade  # metade 0 = olho esquerdo da tela
		var x_tela := float(tela * 8)
		if lado_tela > 0.0 and tela == 0:
			x_tela += 1.0
		elif lado_tela < 0.0 and tela == 1:
			x_tela -= 1.0
		var destino := Rect2(origem + Vector2(x_tela, 0.0), Vector2(8.0, 10.0))
		if espelhar:
			destino.size.x = -8.0
		draw_texture_rect_region(
			_textura_olhos_branco, destino, Rect2(indice_pose * 16 + metade * 8, 0, 8, 10)
		)
		for olho: Dictionary in olhos:
			var area: Rect2i = olho["area"]
			if area.position.x / 8 != metade:
				continue
			var tamanho_pupila: Vector2i = olho["tamanho"]
			var folga := area.size - tamanho_pupila
			var x_pupila := (
				area.position.x - metade * 8 + roundi(float(folga.x) * (mira.x + 1.0) * 0.5)
			)
			var y_pupila := area.position.y + roundi(float(folga.y) * (mira.y + 1.0) * 0.5)
			if espelhar:
				x_pupila = 8 - x_pupila - tamanho_pupila.x
			draw_rect(
				Rect2(origem + Vector2(x_tela + x_pupila, y_pupila), Vector2(tamanho_pupila)),
				Paleta.OLHO_CONTORNO
			)
