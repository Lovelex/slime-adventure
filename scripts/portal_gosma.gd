class_name PortalGosma
extends RefCounted
## Raycast do Portal de Gosma (estilo Jornada Mágica do Bardo, em 8 direções): todo terreno sólido
## com gosma na face de entrada e na face de saída pode ser
## atravessado. Só consulta a fase (terreno, rastro, blocos trancados,
## enquadramentos); efeitos e contagem de rastro antigo ficam em Fase.

const MAX_COMPRIMENTO := 512.0
const VIZINHOS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

var fase: Fase


func _init(fase_dona: Fase) -> void:
	fase = fase_dona


func buscar(origem: Vector2, direcao: Vector2, alcance_entrada := 16.0) -> Dictionary:
	if direcao.length_squared() < 0.01 or fase.rastro.faces.is_empty():
		return {}
	var direcao_normalizada := direcao.normalized()
	var perpendicular := Vector2(-direcao_normalizada.y, direcao_normalizada.x)
	# Testa o raio central, duas faixas internas (±4 px) e as pontas da caixa da slime (±5,9 px)
	# para não falhar quando ela está apoiada só por 1 pixel na beirada de um bloco.
	# Devolve o portal completo (tem "destino") ou, se
	# só a entrada tem gosma, a batida (sem "destino").
	var batida := {}
	for deslocamento: float in [0.0, 4.0, -4.0, 5.9, -5.9]:
		var resultado := _tracar(
			origem + perpendicular * deslocamento, direcao_normalizada, alcance_entrada
		)
		if resultado.has("destino"):
			return resultado
		if batida.is_empty():
			batida = resultado
	return batida


func _tracar(origem: Vector2, direcao: Vector2, alcance_entrada: float) -> Dictionary:
	var celula := fase.celula_de(origem)
	if not fase.vazio(celula):
		return {}

	var tamanho_tile := float(Fase.TILE)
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

	var limites := fase.terreno.get_used_rect().grow(2)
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
				if not fase.vazio(vizinho_x):
					usar_x = true
				elif not fase.vazio(vizinho_y):
					usar_x = false
			else:
				if fase.vazio(vizinho_x):
					usar_x = true
				elif fase.vazio(vizinho_y):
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
		if fase.trancada(celula):
			return {}

		if not dentro:
			if distancia_atual > alcance_entrada:
				return {}
			if not fase.vazio(celula):
				var ponto_entrada_atual := origem + direcao * distancia_atual
				if not _tem_rastro_perto(celula, lado_que_entra, ponto_entrada_atual, true):
					return {}
				dentro = true
				distancia_entrada = distancia_atual
				ponto_entrada = ponto_entrada_atual
				celula_entrada = celula
				lado_entrada = lado_que_entra
		else:
			var batida := {
				"entrada": ponto_entrada, "lado_entrada": lado_entrada, "direcao": direcao
			}
			if (
				distancia_atual - distancia_entrada > MAX_COMPRIMENTO
				or not limites.has_point(celula)
			):
				return batida
			if fase.vazio(celula):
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
	var rastro := fase.rastro
	if rastro.tem(celula, lado):
		return true
	var tamanho_tile := float(Fase.TILE)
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
	if caixa_livre(base):
		return base
	# Tenta pequenos ajustes tangenciais/diagonais para não enganchar no chão ou teto ao sair
	for deslocamento_tangente: float in [2.0, -2.0, 4.0, -4.0, 6.0, -6.0, 8.0, -8.0]:
		var candidato := base + tangente * deslocamento_tangente
		if caixa_livre(candidato):
			return candidato
	for avanco: float in [3.0, 6.0]:
		var candidato := base + direcao * avanco
		if caixa_livre(candidato):
			return candidato
		for deslocamento_tangente: float in [3.0, -3.0, 6.0, -6.0]:
			var candidato_ajustado := candidato + tangente * deslocamento_tangente
			if caixa_livre(candidato_ajustado):
				return candidato_ajustado
	return Vector2.INF


## A caixa da slime centrada aqui cabe sem tocar terreno, bloco trancado nem sair da fase
func caixa_livre(centro: Vector2) -> bool:
	var retangulo := Rect2(centro - Slime.TAMANHO * 0.5, Slime.TAMANHO).grow(-0.5)
	if fase.fora_da_fase(retangulo.position) or fase.fora_da_fase(retangulo.end):
		return false
	var tamanho_tile := float(Fase.TILE)
	for linha in range(
		floori(retangulo.position.y / tamanho_tile),
		floori((retangulo.end.y - 0.01) / tamanho_tile) + 1
	):
		for coluna in range(
			floori(retangulo.position.x / tamanho_tile),
			floori((retangulo.end.x - 0.01) / tamanho_tile) + 1
		):
			if not fase.vazio(Vector2i(coluna, linha)) or fase.trancada(Vector2i(coluna, linha)):
				return false
	return true
