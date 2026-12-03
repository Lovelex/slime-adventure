class_name Rastro
extends Node2D
## Guarda e desenha as faces de terreno pintadas pela gosma Rosa-Amora da slime.
## Persiste entre as 3 runs da fase e só limpa quando a fase recomeça.
## Qualquer parede, chão ou quina com gosma na entrada e na saída vira portal no botão Atravessar.

enum { CIMA, DIREITA, BAIXO, ESQUERDA }
enum { NADA, NOVA, JA_TINHA }

const VIZINHO := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

var fase: Fase
var faces := {}  # Vector3i(x, y, lado) -> tempo em que foi pintada
var _tempo := 0.0


func _init() -> void:
	z_index = 1
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	_tempo += delta
	queue_redraw()


func pintar(celula: Vector2i, lado: int) -> int:
	if fase.vazio(celula):
		return NADA
	if not fase.vazio(celula + VIZINHO[lado]) or fase.trancada(celula + VIZINHO[lado]):
		return NADA  # face coberta por terreno ou por Bloco de Chave não pega gosma
	var face := Vector3i(celula.x, celula.y, lado)
	if faces.has(face):
		if float(faces[face]) < fase.inicio_run_no_rastro:
			fase.tocou_rastro_antigo = true  # encostou em gosma de outra run (conquista "Sem gosma grátis")
		return JA_TINHA
	faces[face] = _tempo
	return NOVA


func tem(celula: Vector2i, lado: int) -> bool:
	return faces.has(Vector3i(celula.x, celula.y, lado))


func limpar() -> void:
	faces.clear()


func _draw() -> void:
	var tamanho_tile := float(Fase.TILE)
	var passo_animacao := int(_tempo * 8.0)
	for face: Vector3i in faces:
		var origem := Vector2(face.x, face.y) * tamanho_tile
		var semente := absi(face.x * 73856093 ^ face.y * 19349663 ^ face.z * 83492791)
		var idade := clampf((_tempo - float(faces[face])) / 0.20, 0.0, 1.0)
		var grossura := roundf(lerpf(5.0, 3.0, idade))
		var posicao_brilho := posmod(semente + passo_animacao, 12)
		match face.z:
			CIMA:
				var esquerda_tem := tem(Vector2i(face.x - 1, face.y), CIMA)
				var direita_tem := tem(Vector2i(face.x + 1, face.y), CIMA)
				var x_inicio := 0.0 if esquerda_tem else 1.0
				var largura := tamanho_tile - x_inicio - (0.0 if direita_tem else 1.0)
				draw_rect(Rect2(origem.x + x_inicio, origem.y - 1, largura, grossura + 1), Paleta.SLIME_CONTORNO)
				draw_rect(Rect2(origem.x + x_inicio, origem.y - 1, largura, grossura), Paleta.SLIME_SOMBRA)
				draw_rect(Rect2(origem.x + x_inicio, origem.y - 1, largura, 2), Paleta.SLIME_COR)
				draw_rect(Rect2(origem.x + 2 + (semente % 8), origem.y - 1, 4, 1), Paleta.SLIME_LUZ)
				draw_rect(Rect2(origem.x + 2 + posicao_brilho, origem.y - 1, 2, 1), Paleta.SLIME_BRILHO)
				if semente % 4 == 0 and (passo_animacao + semente) % 14 < 5:
					var x_bolha := origem.x + 4 + (semente % 7)
					draw_rect(Rect2(x_bolha, origem.y - 3, 2, 2), Paleta.SLIME_CONTORNO)
					draw_rect(Rect2(x_bolha, origem.y - 2, 1, 1), Paleta.SLIME_BRILHO)
			BAIXO:
				var esquerda_tem := tem(Vector2i(face.x - 1, face.y), BAIXO)
				var direita_tem := tem(Vector2i(face.x + 1, face.y), BAIXO)
				var x_inicio := 0.0 if esquerda_tem else 1.0
				var largura := tamanho_tile - x_inicio - (0.0 if direita_tem else 1.0)
				draw_rect(Rect2(origem.x + x_inicio, origem.y + tamanho_tile - grossura, largura, grossura + 1), Paleta.SLIME_CONTORNO)
				draw_rect(Rect2(origem.x + x_inicio, origem.y + tamanho_tile - grossura + 1, largura, grossura - 1), Paleta.SLIME_SOMBRA)
				draw_rect(Rect2(origem.x + x_inicio, origem.y + tamanho_tile - 1, largura, 2), Paleta.SLIME_COR)
				if semente % 2 == 0:
					var pinga := float(((passo_animacao + semente) % 16) / 4)
					var x_pingo := origem.x + 4 + (semente % 8)
					draw_rect(Rect2(x_pingo, origem.y + tamanho_tile, 2, 2 + pinga), Paleta.SLIME_CONTORNO)
					draw_rect(Rect2(x_pingo, origem.y + tamanho_tile, 2, 1 + pinga), Paleta.SLIME_COR)
			DIREITA:
				var cima_tem := tem(Vector2i(face.x, face.y - 1), DIREITA)
				var baixo_tem := tem(Vector2i(face.x, face.y + 1), DIREITA)
				var y_inicio := 0.0 if cima_tem else 1.0
				var altura := tamanho_tile - y_inicio - (0.0 if baixo_tem else 1.0)
				draw_rect(Rect2(origem.x + tamanho_tile - grossura, origem.y + y_inicio, grossura + 1, altura), Paleta.SLIME_CONTORNO)
				draw_rect(Rect2(origem.x + tamanho_tile - grossura + 1, origem.y + y_inicio, grossura - 1, altura), Paleta.SLIME_SOMBRA)
				draw_rect(Rect2(origem.x + tamanho_tile - 1, origem.y + y_inicio, 2, altura), Paleta.SLIME_COR)
				draw_rect(Rect2(origem.x + tamanho_tile, origem.y + 2 + posicao_brilho, 1, 2), Paleta.SLIME_LUZ)
			ESQUERDA:
				var cima_tem := tem(Vector2i(face.x, face.y - 1), ESQUERDA)
				var baixo_tem := tem(Vector2i(face.x, face.y + 1), ESQUERDA)
				var y_inicio := 0.0 if cima_tem else 1.0
				var altura := tamanho_tile - y_inicio - (0.0 if baixo_tem else 1.0)
				draw_rect(Rect2(origem.x - 1, origem.y + y_inicio, grossura + 1, altura), Paleta.SLIME_CONTORNO)
				draw_rect(Rect2(origem.x - 1, origem.y + y_inicio, grossura, altura), Paleta.SLIME_SOMBRA)
				draw_rect(Rect2(origem.x - 1, origem.y + y_inicio, 2, altura), Paleta.SLIME_COR)
				draw_rect(Rect2(origem.x - 1, origem.y + 2 + posicao_brilho, 1, 2), Paleta.SLIME_BRILHO)
