@tool
class_name BlocoChave
extends StaticBody2D
## Bloco de Chave: cofre de pedra e latão de 1 tile (16x16) com fechadura dourada,
## sólido como o terreno. A origem é o canto de cima à esquerda: com o ímã de 16
## no editor ele encaixa na grade. Empilhe vários fechando a passagem; a Chave
## destranca um e TODOS os da fase se abrem em onda radial. Não pega gosma e não
## deixa o Portal de Gosma passar por ele. A cada run nova, tranca de novo.

enum Estado { TRANCADO, ABRINDO, ABERTO }

const TAMANHO := 16
const DURACAO_CARGA := 0.11  ## tremor + fendas douradas saindo da fechadura antes de estourar
const DURACAO_ESTILHACOS := 0.44  ## anel de energia + lascas de pedra e faíscas douradas
const DURACAO_ANEL := 0.18  ## anel luminoso expandindo do miolo da fechadura
const DURACAO_ESTRELA := 0.12  ## clarão em cruz no centro da fechadura

## Desenho do bloco trancado (16x16), em camadas: [retângulo, cor]. Usado pelo bloco em jogo
## e por tools/gerar_arte.gd para o PNG do tile da
## camada BlocosChave (mesma cara no editor e no jogo).
const PEDRA := [
	# Moldura externa chanfrada de pedra/ferro do laboratório
	[Rect2(0, 0, 16, 16), Paleta.TERRA_CONTORNO],
	[Rect2(1, 1, 14, 14), Paleta.PEDRA_TOPO_MEIO],
	[Rect2(1, 1, 14, 1), Paleta.PEDRA_TOPO_LUZ],
	[Rect2(1, 1, 1, 14), Paleta.PEDRA_TOPO_LUZ],
	[Rect2(1, 14, 14, 1), Paleta.PEDRA_TOPO_SOMBRA],
	[Rect2(14, 1, 1, 14), Paleta.PEDRA_TOPO_SOMBRA],
	# Travas laterais em latão (alinham quando vários blocos formam um portão)
	[Rect2(6, 1, 4, 1), Paleta.OURO_ESCURO],
	[Rect2(7, 1, 2, 1), Paleta.OURO_LUZ],
	[Rect2(6, 14, 4, 1), Paleta.OURO_ESCURO],
	[Rect2(1, 6, 1, 4), Paleta.OURO_ESCURO],
	[Rect2(1, 7, 1, 2), Paleta.OURO_LUZ],
	[Rect2(14, 6, 1, 4), Paleta.OURO_ESCURO],
	# 4 rebites dourados nos cantos
	[Rect2(2, 2, 1, 1), Paleta.OURO_LUZ],
	[Rect2(13, 2, 1, 1), Paleta.OURO_LUZ],
	[Rect2(2, 13, 1, 1), Paleta.OURO_ESCURO],
	[Rect2(13, 13, 1, 1), Paleta.OURO_ESCURO],
	# Nicho interno rebaixado para a fechadura
	[Rect2(3, 3, 10, 10), Paleta.TERRA_CONTORNO],
	[Rect2(4, 4, 8, 8), Paleta.TERRA_ESCURA],
	[Rect2(4, 4, 8, 1), Paleta.TERRA_FUNDA],
	[Rect2(4, 4, 1, 8), Paleta.TERRA_FUNDA],
	[Rect2(5, 11, 7, 1), Paleta.TERRA_MEIO],
	[Rect2(11, 5, 1, 7), Paleta.TERRA_MEIO],
	# Escudo dourado da fechadura
	[Rect2(6, 4, 4, 1), Paleta.OURO_LUZ],
	[Rect2(7, 4, 1, 1), Paleta.PORTAL_NUCLEO],
	[Rect2(5, 5, 6, 3), Paleta.OURO_ESCURO],
	[Rect2(5, 5, 1, 2), Paleta.OURO_LUZ],
	[Rect2(6, 8, 4, 4), Paleta.OURO_ESCURO],
	[Rect2(6, 8, 1, 3), Paleta.OURO_LUZ],
	# Buraco da fechadura (topo redondo + fenda estreita embaixo)
	[Rect2(7, 5, 2, 1), Paleta.TERRA_CONTORNO],
	[Rect2(6, 6, 4, 2), Paleta.TERRA_CONTORNO],
	[Rect2(7, 8, 2, 3), Paleta.TERRA_CONTORNO],
]

## Fendas douradas que rasgam o bloco a partir da fechadura durante a carga
const FENDAS_DOURADAS := [
	# Diagonal superior esquerda
	[Vector2(6, 6), Vector2(4, 4), Vector2(3, 3), Vector2(2, 1)],
	# Diagonal superior direita
	[Vector2(9, 6), Vector2(11, 4), Vector2(12, 3), Vector2(13, 1)],
	# Diagonal inferior esquerda
	[Vector2(6, 9), Vector2(4, 11), Vector2(3, 12), Vector2(1, 13)],
	# Diagonal inferior direita
	[Vector2(9, 9), Vector2(11, 11), Vector2(12, 12), Vector2(14, 13)],
]

var estado := Estado.TRANCADO
var _tempo_ocioso := 0.0
var _ultima_linha_brilho := -1
var _tempo_abrindo := 0.0
var _atraso := 0.0
var _forma: CollisionShape2D
## Estilhaços gerados ao começar a abrir: cada item
## guarda origem, velocidade, gravidade, tamanho e cor
var _estilhacos: Array[Dictionary] = []


func _init() -> void:
	collision_layer = 1  # mesma camada do terreno: a slime colide, escorrega e pula nele
	collision_mask = 0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 1
	_forma = CollisionShape2D.new()
	var retangulo := RectangleShape2D.new()
	retangulo.size = Vector2(TAMANHO, TAMANHO)
	_forma.shape = retangulo
	_forma.position = Vector2(TAMANHO, TAMANHO) * 0.5
	add_child(_forma)


func _process(delta: float) -> void:
	_tempo_ocioso += delta
	if estado == Estado.ABRINDO:
		_tempo_abrindo += delta
		if _tempo_abrindo >= _atraso and not _forma.disabled:
			# a passagem libera assim que este bloco começa a abrir
			_forma.set_deferred("disabled", true)
		if _tempo_abrindo >= _atraso + DURACAO_CARGA + DURACAO_ESTILHACOS:
			estado = Estado.ABERTO
			visible = false
		queue_redraw()
	elif estado == Estado.TRANCADO and not Engine.is_editor_hint():
		# Redesenha só quando a faixa do brilho ocioso
		# muda (sem redesenhar à toa nos frames parados)
		var linha_atual := _linha_brilho_ocioso()
		if linha_atual != _ultima_linha_brilho:
			_ultima_linha_brilho = linha_atual
			queue_redraw()


## Célula do tile que este bloco ocupa
func celula() -> Vector2i:
	return Vector2i(floori(global_position.x / TAMANHO), floori(global_position.y / TAMANHO))


func centro() -> Vector2:
	return global_position + Vector2(TAMANHO, TAMANHO) * 0.5


func trancado() -> bool:
	return estado == Estado.TRANCADO


## Começa a abrir depois de `atraso` segundos (onda radial a partir do bloco destrancado)
func abrir(atraso: float) -> void:
	estado = Estado.ABRINDO
	_atraso = maxf(0.0, atraso)
	_tempo_abrindo = 0.0
	_gerar_estilhacos()
	if _atraso <= 0.0:
		_forma.set_deferred("disabled", true)
	queue_redraw()


func trancar() -> void:
	estado = Estado.TRANCADO
	_tempo_abrindo = 0.0
	_atraso = 0.0
	_estilhacos.clear()
	visible = true
	_forma.set_deferred("disabled", false)
	queue_redraw()


## Gera lascas de pedra e faíscas douradas com variação determinística por célula
func _gerar_estilhacos() -> void:
	_estilhacos.clear()
	var gerador := RandomNumberGenerator.new()
	var posicao_celula := celula()
	gerador.seed = hash(Vector2i(posicao_celula.x * 73 + 17, posicao_celula.y * 131 + 29))
	# 6 lascas de pedra/ferro saindo em leque radial com gravidade suave
	for indice in 6:
		var angulo := (TAU * float(indice) / 6.0) + gerador.randf_range(-0.32, 0.32)
		var rapidez := gerador.randf_range(34.0, 68.0)
		var cor_miolo := Paleta.PEDRA_TOPO_LUZ if indice % 2 == 0 else Paleta.PEDRA_TOPO_MEIO
		(
			_estilhacos
			. append(
				{
					"origem":
					Vector2(8.0, 8.0) + Vector2.from_angle(angulo) * gerador.randf_range(2.0, 5.0),
					"velocidade": Vector2.from_angle(angulo) * rapidez + Vector2(0.0, -24.0),
					"gravidade": 240.0,
					"tamanho": 3 if indice % 2 == 0 else 2,
					"cor": cor_miolo,
					"contorno": Paleta.TERRA_CONTORNO,
					"vida": gerador.randf_range(0.26, DURACAO_ESTILHACOS),
				}
			)
		)
	# 5 faíscas mágicas douradas (algumas sobem levemente como poeira alquímica)
	for indice in 5:
		var angulo := (TAU * float(indice) / 5.0) + gerador.randf_range(-0.4, 0.4)
		var rapidez := gerador.randf_range(22.0, 56.0)
		var brilhante := indice % 2 == 0
		(
			_estilhacos
			. append(
				{
					"origem":
					Vector2(8.0, 8.0) + Vector2.from_angle(angulo) * gerador.randf_range(1.0, 4.0),
					"velocidade": Vector2.from_angle(angulo) * rapidez + Vector2(0.0, -18.0),
					"gravidade": -18.0 if brilhante else 55.0,
					"tamanho": 2 if brilhante else 1,
					"cor": Paleta.PORTAL_NUCLEO if brilhante else Paleta.OURO_LUZ,
					"contorno": Color(0, 0, 0, 0),
					"vida": gerador.randf_range(0.22, DURACAO_ESTILHACOS),
				}
			)
		)


func _draw() -> void:
	if estado == Estado.ABERTO:
		return
	var tempo_proprio := _tempo_abrindo - _atraso
	if estado == Estado.ABRINDO and tempo_proprio >= DURACAO_CARGA:
		_desenhar_estouro(tempo_proprio - DURACAO_CARGA)
		return
	var tremor := Vector2.ZERO
	if estado == Estado.ABRINDO and tempo_proprio >= 0.0:
		var passo_tremor := int(tempo_proprio * 75.0)
		tremor = Vector2(-1.0 if passo_tremor % 2 == 0 else 1.0, 0.0)
	_desenhar_pedra(tremor)
	if estado == Estado.ABRINDO and tempo_proprio >= 0.0:
		_desenhar_carga_dourada(tempo_proprio, tremor)
	elif estado == Estado.TRANCADO and not Engine.is_editor_hint():
		_desenhar_brilho_ocioso()


func _desenhar_pedra(deslocamento: Vector2) -> void:
	for item: Array in PEDRA:
		var retangulo: Rect2 = item[0]
		draw_rect(Rect2(retangulo.position + deslocamento, retangulo.size), item[1])


## Linha vertical (4..11) onde o brilho ocioso está agora, ou -1 fora da janela de brilho
func _linha_brilho_ocioso() -> int:
	var posicao_celula := celula()
	var fase_onda := float(posicao_celula.x + posicao_celula.y) * 0.16
	var ciclo := fposmod(_tempo_ocioso + fase_onda, 2.6)
	if ciclo >= 0.42:
		return -1
	return int(lerpf(4.0, 11.0, ciclo / 0.42))


## Reflexo dourado sutil que percorre o aro da fechadura
## de tempos em tempos (em onda entre vizinhos)
func _desenhar_brilho_ocioso() -> void:
	var linha_brilho := _linha_brilho_ocioso()
	if linha_brilho >= 4 and linha_brilho <= 11:
		var coluna_esquerda := 5 if (linha_brilho >= 5 and linha_brilho <= 7) else 6
		var coluna_direita := 10 if (linha_brilho >= 5 and linha_brilho <= 7) else 9
		draw_rect(Rect2(coluna_esquerda, linha_brilho, 1, 1), Paleta.PORTAL_NUCLEO)
		draw_rect(Rect2(coluna_direita, linha_brilho, 1, 1), Paleta.OURO_LUZ)


## Fase 1 da abertura: fechadura acende em luz dourada e fendas correm do centro até os cantos
func _desenhar_carga_dourada(tempo_carga: float, deslocamento: Vector2) -> void:
	var progresso := clampf(tempo_carga / DURACAO_CARGA, 0.0, 1.0)
	# Miolo da fechadura acende inteiro em creme luminoso
	draw_rect(Rect2(Vector2(7, 5) + deslocamento, Vector2(2, 1)), Paleta.PORTAL_NUCLEO)
	draw_rect(Rect2(Vector2(6, 6) + deslocamento, Vector2(4, 2)), Paleta.PORTAL_NUCLEO)
	draw_rect(Rect2(Vector2(7, 8) + deslocamento, Vector2(2, 3)), Paleta.PORTAL_NUCLEO)
	# Fendas douradas avançando do centro até os 4 cantos
	var passos_visiveis := int(ceilf(progresso * 4.0))
	for fenda: Array in FENDAS_DOURADAS:
		for indice in mini(passos_visiveis, fenda.size()):
			var ponto: Vector2 = fenda[indice]
			var cor_fenda := (
				Paleta.PORTAL_NUCLEO if indice < 2 or progresso > 0.65 else Paleta.OURO_LUZ
			)
			draw_rect(Rect2(ponto + deslocamento, Vector2.ONE), cor_fenda)
	# Borda externa ganha pulso dourado no pico antes de quebrar
	if progresso > 0.45:
		var alfa := lerpf(0.25, 0.75, (progresso - 0.45) / 0.55)
		var cor_pulso := Color(Paleta.OURO_LUZ, alfa)
		draw_rect(Rect2(Vector2(1, 1) + deslocamento, Vector2(14, 1)), cor_pulso)
		draw_rect(Rect2(Vector2(1, 14) + deslocamento, Vector2(14, 1)), cor_pulso)
		draw_rect(Rect2(Vector2(1, 2) + deslocamento, Vector2(1, 12)), cor_pulso)
		draw_rect(Rect2(Vector2(14, 2) + deslocamento, Vector2(1, 12)), cor_pulso)


## Fase 2 da abertura: anel luminoso, estrela no centro e estilhaços que encolhem suavemente
func _desenhar_estouro(tempo_estouro: float) -> void:
	var centro_bloco := Vector2(8.0, 8.0)

	# 1. Estrela em cruz bem viva no instante do estouro
	if tempo_estouro < DURACAO_ESTRELA:
		var progresso_estrela := tempo_estouro / DURACAO_ESTRELA
		var alcance := int(roundf(lerpf(7.0, 1.0, progresso_estrela)))
		var cor_bracos := Paleta.PORTAL_NUCLEO if progresso_estrela < 0.5 else Paleta.OURO_LUZ
		draw_rect(
			Rect2(centro_bloco.x - alcance, centro_bloco.y - 1.0, alcance * 2 + 1, 2), cor_bracos
		)
		draw_rect(
			Rect2(centro_bloco.x - 1.0, centro_bloco.y - alcance, 2, alcance * 2 + 1), cor_bracos
		)
		draw_rect(Rect2(centro_bloco.x - 2.0, centro_bloco.y - 2.0, 4, 4), Paleta.PORTAL_NUCLEO)

	# 2. Anel de energia pixelado expandindo e dissipando
	if tempo_estouro < DURACAO_ANEL:
		var progresso_anel := tempo_estouro / DURACAO_ANEL
		var raio := lerpf(4.0, 12.5, 1.0 - pow(1.0 - progresso_anel, 2.0))
		var alfa_anel := (1.0 - progresso_anel) * 0.9
		var cor_anel := Paleta.PORTAL_NUCLEO if progresso_anel < 0.35 else Paleta.OURO_LUZ
		var cor_final := Color(cor_anel, alfa_anel)
		var quantidade_pontos := 16
		for indice in quantidade_pontos:
			var angulo := TAU * float(indice) / float(quantidade_pontos)
			var ponto := (centro_bloco + Vector2(cos(angulo), sin(angulo)) * raio).round()
			draw_rect(Rect2(ponto, Vector2.ONE), cor_final)

	# 3. Estilhaços de pedra e faíscas douradas diminuindo de tamanho até sumir
	for item: Dictionary in _estilhacos:
		var vida: float = item["vida"]
		if tempo_estouro >= vida:
			continue
		var progresso := tempo_estouro / vida
		var origem: Vector2 = item["origem"]
		var velocidade: Vector2 = item["velocidade"]
		var gravidade: float = item["gravidade"]
		var posicao := (
			(
				origem
				+ velocidade * tempo_estouro
				+ Vector2(0.0, 0.5 * gravidade * tempo_estouro * tempo_estouro)
			)
			. round()
		)
		var tamanho_inicial: int = item["tamanho"]
		var tamanho_atual := maxi(1, int(ceilf(float(tamanho_inicial) * (1.0 - progresso * 0.85))))
		var alfa := clampf(1.0 - maxf(0.0, (progresso - 0.65) / 0.35), 0.0, 1.0)
		var contorno: Color = item["contorno"]
		var cor: Color = item["cor"]
		if contorno.a > 0.0:
			draw_rect(
				Rect2(posicao - Vector2.ONE, Vector2(tamanho_atual + 2, tamanho_atual + 2)),
				Color(contorno, alfa)
			)
		draw_rect(Rect2(posicao, Vector2(tamanho_atual, tamanho_atual)), Color(cor, alfa))
