class_name Rastro
extends Node2D
## Guarda e desenha as faces de terreno pintadas pela gosma Rosa-Amora da slime.
## Persiste entre as 3 runs da fase e só limpa quando a fase recomeça.
## Qualquer parede, chão ou quina com gosma na entrada e na saída vira portal no botão Atravessar.

enum { CIMA, DIREITA, BAIXO, ESQUERDA }
enum { NADA, NOVA, JA_TINHA }

const VIZINHO := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
## Centro de cada lado da célula, para a onda de lavagem medir a distância (CIMA, DIREITA, ...)
const CENTRO_DO_LADO := [Vector2(8, 0), Vector2(16, 8), Vector2(8, 16), Vector2(0, 8)]
const VELOCIDADE_LAVAGEM := 320.0  ## px/s da onda que lava o rastro no fim da 3ª run
const DURACAO_MAXIMA_LAVAGEM := 1.0  ## fase grande: a onda acelera para caber neste tempo

var fase: Fase
var faces := {}  # Vector3i(x, y, lado) -> tempo em que foi pintada
var _tempo := 0.0
var _lavagem := {}  # face -> instante (em _tempo) em que a gosma dela some na lavagem


func _init() -> void:
	z_index = 1
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	_tempo += delta
	if not _lavagem.is_empty():
		_avancar_lavagem()
	queue_redraw()


## Fim da 3ª run: a gosma some numa onda que sai de `origem` (onde a slime morreu), pingando gotas.
## Devolve quanto tempo (s) a onda leva para lavar tudo.
func lavar(origem: Vector2) -> float:
	_lavagem.clear()
	var maior_distancia := 0.0
	for face: Vector3i in faces:
		maior_distancia = maxf(maior_distancia, _centro_da_face(face).distance_to(origem))
	var velocidade := maxf(VELOCIDADE_LAVAGEM, maior_distancia / DURACAO_MAXIMA_LAVAGEM)
	for face: Vector3i in faces:
		_lavagem[face] = _tempo + _centro_da_face(face).distance_to(origem) / velocidade
	return maior_distancia / velocidade


func lavando() -> bool:
	return not _lavagem.is_empty()


func _avancar_lavagem() -> void:
	for face: Vector3i in _lavagem.keys():
		if _tempo < float(_lavagem[face]):
			continue
		_lavagem.erase(face)
		faces.erase(face)
		if fase and fase.efeitos:
			fase.efeitos.espirrar_gosma(_centro_da_face(face), Vector2.DOWN, 2, 40.0)


func _centro_da_face(face: Vector3i) -> Vector2:
	return Vector2(face.x, face.y) * float(Fase.TILE) + CENTRO_DO_LADO[face.z]


func pintar(celula: Vector2i, lado: int) -> int:
	if fase.vazio(celula):
		return NADA
	if not fase.vazio(celula + VIZINHO[lado]) or fase.trancada(celula + VIZINHO[lado]):
		return NADA  # face coberta por terreno ou por Bloco de Chave não pega gosma
	var face := Vector3i(celula.x, celula.y, lado)
	if faces.has(face):
		return JA_TINHA
	faces[face] = _tempo
	return NOVA


func tem(celula: Vector2i, lado: int) -> bool:
	return faces.has(Vector3i(celula.x, celula.y, lado))


func limpar() -> void:
	faces.clear()
	_lavagem.clear()


func _draw() -> void:
	var tamanho_tile := float(Fase.TILE)
	var passo_animacao := int(_tempo * 6.0)
	for face: Vector3i in faces:
		var origem := Vector2(face.x, face.y) * tamanho_tile
		var semente := absi(face.x * 73856093 ^ face.y * 19349663 ^ face.z * 83492791)
		var idade := clampf((_tempo - float(faces[face])) / 0.22, 0.0, 1.0)
		var grossura := roundf(lerpf(5.0, 3.0, idade))
		var posicao_brilho := posmod(semente + passo_animacao, 11)
		match face.z:
			CIMA:
				var esquerda_tem := tem(Vector2i(face.x - 1, face.y), CIMA)
				var direita_tem := tem(Vector2i(face.x + 1, face.y), CIMA)
				var x_inicio := 0.0 if esquerda_tem else 1.0
				var largura := tamanho_tile - x_inicio - (0.0 if direita_tem else 1.0)
				# Camada principal brilhante sobre a laje de pedra
				draw_rect(
					Rect2(origem.x + x_inicio, origem.y - 2, largura, grossura + 2),
					SlimeReal.cor(Paleta.RASTRO_CONTORNO)
				)
				draw_rect(
					Rect2(origem.x + x_inicio, origem.y - 1, largura, grossura),
					SlimeReal.cor(Paleta.RASTRO_ESCURO)
				)
				draw_rect(
					Rect2(origem.x + x_inicio, origem.y - 1, largura, 2),
					SlimeReal.cor(Paleta.RASTRO_MEIO)
				)
				draw_rect(
					Rect2(origem.x + x_inicio + 1, origem.y - 1, maxf(1.0, largura - 2), 1),
					SlimeReal.cor(Paleta.RASTRO_LUZ)
				)
				draw_rect(
					Rect2(origem.x + 2 + posicao_brilho, origem.y - 1, 2, 1),
					SlimeReal.cor(Paleta.RASTRO_BRILHO)
				)
				# Gotas orgânicas escorrendo pela frente da laje (como na poção derramada da referência)
				var balanco := 1.0 if ((passo_animacao / 3 + semente) % 5 == 0) else 0.0
				if semente % 2 == 0 or not esquerda_tem or not direita_tem:
					var x_gota_1 := origem.x + 2.0 + float(semente % 5)
					var altura_gota_1 := 4.0 + float((semente / 7) % 5) + balanco
					_desenhar_gota_vertical(x_gota_1, origem.y + 1.0, 2.0, altura_gota_1)
				if semente % 3 == 0:
					var x_gota_2 := origem.x + 9.0 + float((semente / 11) % 4)
					var altura_gota_2 := 3.0 + float((semente / 13) % 6)
					_desenhar_gota_vertical(x_gota_2, origem.y + 1.0, 2.0, altura_gota_2)
				# Bolhinha mágica subindo de leve na poça
				if semente % 4 == 0 and (passo_animacao + semente) % 14 < 5:
					var x_bolha := origem.x + 4.0 + float(semente % 7)
					draw_rect(
						Rect2(x_bolha, origem.y - 4, 2, 2), SlimeReal.cor(Paleta.RASTRO_CONTORNO)
					)
					draw_rect(
						Rect2(x_bolha, origem.y - 3, 1, 1), SlimeReal.cor(Paleta.RASTRO_BRILHO)
					)
			BAIXO:
				var esquerda_tem := tem(Vector2i(face.x - 1, face.y), BAIXO)
				var direita_tem := tem(Vector2i(face.x + 1, face.y), BAIXO)
				var x_inicio := 0.0 if esquerda_tem else 1.0
				var largura := tamanho_tile - x_inicio - (0.0 if direita_tem else 1.0)
				draw_rect(
					Rect2(
						origem.x + x_inicio,
						origem.y + tamanho_tile - grossura,
						largura,
						grossura + 2
					),
					SlimeReal.cor(Paleta.RASTRO_CONTORNO)
				)
				draw_rect(
					Rect2(
						origem.x + x_inicio,
						origem.y + tamanho_tile - grossura + 1,
						largura,
						grossura
					),
					SlimeReal.cor(Paleta.RASTRO_ESCURO)
				)
				draw_rect(
					Rect2(origem.x + x_inicio, origem.y + tamanho_tile - 1, largura, 2),
					SlimeReal.cor(Paleta.RASTRO_MEIO)
				)
				draw_rect(
					Rect2(origem.x + 2 + posicao_brilho, origem.y + tamanho_tile, 2, 1),
					SlimeReal.cor(Paleta.RASTRO_LUZ)
				)
				if semente % 2 == 0:
					var pinga := float(((passo_animacao + semente) % 16) / 4)
					var x_pingo := origem.x + 4.0 + float(semente % 8)
					_desenhar_gota_vertical(x_pingo, origem.y + tamanho_tile, 2.0, 2.0 + pinga)
			DIREITA:
				var cima_tem := tem(Vector2i(face.x, face.y - 1), DIREITA)
				var baixo_tem := tem(Vector2i(face.x, face.y + 1), DIREITA)
				var y_inicio := 0.0 if cima_tem else 1.0
				var altura := tamanho_tile - y_inicio - (0.0 if baixo_tem else 1.0)
				draw_rect(
					Rect2(
						origem.x + tamanho_tile - grossura,
						origem.y + y_inicio,
						grossura + 2,
						altura
					),
					SlimeReal.cor(Paleta.RASTRO_CONTORNO)
				)
				draw_rect(
					Rect2(
						origem.x + tamanho_tile - grossura + 1,
						origem.y + y_inicio,
						grossura,
						altura
					),
					SlimeReal.cor(Paleta.RASTRO_ESCURO)
				)
				draw_rect(
					Rect2(origem.x + tamanho_tile - 1, origem.y + y_inicio, 2, altura),
					SlimeReal.cor(Paleta.RASTRO_MEIO)
				)
				draw_rect(
					Rect2(origem.x + tamanho_tile, origem.y + 2 + posicao_brilho, 1, 3),
					SlimeReal.cor(Paleta.RASTRO_LUZ)
				)
				if semente % 2 == 0:
					var y_calo := origem.y + 3.0 + float(semente % 8)
					draw_rect(
						Rect2(origem.x + tamanho_tile + 1, y_calo, 2, 4),
						SlimeReal.cor(Paleta.RASTRO_CONTORNO)
					)
					draw_rect(
						Rect2(origem.x + tamanho_tile + 1, y_calo + 1, 1, 2),
						SlimeReal.cor(Paleta.RASTRO_MEIO)
					)
			ESQUERDA:
				var cima_tem := tem(Vector2i(face.x, face.y - 1), ESQUERDA)
				var baixo_tem := tem(Vector2i(face.x, face.y + 1), ESQUERDA)
				var y_inicio := 0.0 if cima_tem else 1.0
				var altura := tamanho_tile - y_inicio - (0.0 if baixo_tem else 1.0)
				draw_rect(
					Rect2(origem.x - 2, origem.y + y_inicio, grossura + 2, altura),
					SlimeReal.cor(Paleta.RASTRO_CONTORNO)
				)
				draw_rect(
					Rect2(origem.x - 1, origem.y + y_inicio, grossura, altura),
					SlimeReal.cor(Paleta.RASTRO_ESCURO)
				)
				draw_rect(
					Rect2(origem.x - 1, origem.y + y_inicio, 2, altura),
					SlimeReal.cor(Paleta.RASTRO_MEIO)
				)
				draw_rect(
					Rect2(origem.x - 1, origem.y + 2 + posicao_brilho, 1, 3),
					SlimeReal.cor(Paleta.RASTRO_BRILHO)
				)
				if semente % 2 == 1:
					var y_calo_esq := origem.y + 3.0 + float(semente % 8)
					draw_rect(
						Rect2(origem.x - 3, y_calo_esq, 2, 4), SlimeReal.cor(Paleta.RASTRO_CONTORNO)
					)
					draw_rect(
						Rect2(origem.x - 2, y_calo_esq + 1, 1, 2), SlimeReal.cor(Paleta.RASTRO_MEIO)
					)


## Gota arredondada escorrendo para baixo com contorno escuro, corpo magenta e brilho na ponta
func _desenhar_gota_vertical(x: float, y: float, largura: float, altura: float) -> void:
	draw_rect(Rect2(x - 1.0, y, largura + 2.0, altura), SlimeReal.cor(Paleta.RASTRO_CONTORNO))
	draw_rect(Rect2(x, y + altura, largura, 1.0), SlimeReal.cor(Paleta.RASTRO_CONTORNO))
	draw_rect(Rect2(x, y, largura, altura), SlimeReal.cor(Paleta.RASTRO_ESCURO))
	draw_rect(
		Rect2(x, y, maxf(1.0, largura - 1.0), maxf(1.0, altura - 1.0)),
		SlimeReal.cor(Paleta.RASTRO_MEIO)
	)
	if altura >= 4.0:
		draw_rect(Rect2(x, y + altura - 2.0, 1.0, 1.0), SlimeReal.cor(Paleta.RASTRO_LUZ))
