class_name PainelFases
extends RefCounted
## Escolher fase (menu inicial > COMEÇAR JOGO): grade 2x5 com todas as fases. Dá para entrar nas já
## vencidas (prata ou melhor, Jogo.melhor_medalha) e na seguinte a uma vencida (a fase 1 sempre); as
## outras aparecem trancadas com cadeado. Abre na fase liberada mais adiantada. Cada cartão
## mostra o nome da fase, a melhor medalha e os melhores tempos (sem e com o Pixel
## Prismático, se a fase tem um). VOLTAR fica no canto de cima, como nas Conquistas.

const RETANGULO := Rect2(26, 16, 428, 228)
const COLUNAS := 2
const LARGURA_CARTAO := 198.0
const ALTURA_CARTAO := 32.0
const ESPACO_HORIZONTAL := 8.0
const ESPACO_VERTICAL := 4.0
const SELECAO_VOLTAR := -1

var aberto := false
var _selecao := 0  # índice da fase, ou SELECAO_VOLTAR
var _nomes: Array[String] = []
var _medalhas: Array[int] = []  # melhor medalha de cada fase (-1 = ainda não venceu)
var _tempos: Array[float] = []  # melhor tempo sem o Pixel Prismático (INF = nenhum)
var _tempos_com_pixel: Array[float] = []  # melhor tempo trazendo o Pixel Prismático (INF = nenhum)
var _tem_pixel: Array[bool] = []  # a fase tem Pixel Prismático
var _tempo := 0.0
var _tempo_recusa := 0.0  # balança o cartão trancado quando tenta entrar nele
var _todas_liberadas := false


func abrir(jogo: Node) -> void:
	aberto = true
	_todas_liberadas = jogo != null and jogo.debug_fases_liberadas()
	_nomes.clear()
	_medalhas.clear()
	_tempos.clear()
	_tempos_com_pixel.clear()
	_tem_pixel.clear()
	for indice in jogo.fases.size():
		var caminho: String = jogo.fases[indice]
		_nomes.append(jogo.titulo_da_fase(indice))
		_medalhas.append(jogo.melhor_medalha(caminho))
		_tempos.append(jogo.melhor_tempo(caminho, false))
		_tempos_com_pixel.append(jogo.melhor_tempo(caminho, true))
		_tem_pixel.append(jogo.fase_tem_pixel_perdido(caminho))
	# Começa na fase liberada mais adiantada (a próxima a jogar)
	_selecao = SELECAO_VOLTAR
	for indice in _medalhas.size():
		if _liberada_normalmente(indice):
			_selecao = indice


func fechar() -> void:
	aberto = false


func atualizar(delta: float) -> void:
	_tempo += delta
	_tempo_recusa = maxf(_tempo_recusa - delta, 0.0)


func _vencida(indice: int) -> bool:
	return indice >= 0 and indice < _medalhas.size() and _medalhas[indice] >= 0


func _liberada_normalmente(indice: int) -> bool:
	if indice < 0 or indice >= _medalhas.size():
		return false
	return indice == 0 or _vencida(indice) or _vencida(indice - 1)


func _liberada(indice: int) -> bool:
	if indice < 0 or indice >= _medalhas.size():
		return false
	return _todas_liberadas or _liberada_normalmente(indice)


func quantidade_vencidas() -> int:
	var quantidade := 0
	for indice in _medalhas.size():
		if _vencida(indice):
			quantidade += 1
	return quantidade


## Navegação na grade com o VOLTAR acima dela. Retorna true
## se o painel foi fechado (voltar ou fase escolhida).
func processar_comandos(apertos: Dictionary, jogo: Node) -> bool:
	if not aberto:
		return false
	var total := _nomes.size()
	if total == 0:
		if apertos.get("confirmar", false) or apertos.get("voltar", false):
			return _fechar_com_som(jogo)
		return false
	var ultima_linha := (total - 1) / COLUNAS
	var anterior := _selecao
	if _selecao == SELECAO_VOLTAR:
		if apertos.get("baixo", false):
			_selecao = 0
		elif apertos.get("cima", false):
			_selecao = mini(ultima_linha * COLUNAS, total - 1)
		elif apertos.get("confirmar", false) or apertos.get("voltar", false):
			return _fechar_com_som(jogo)
	elif apertos.get("esquerda", false):
		if _selecao % COLUNAS == 1:
			_selecao -= 1
	elif apertos.get("direita", false):
		if _selecao % COLUNAS == 0 and _selecao + 1 < total:
			_selecao += 1
	elif apertos.get("cima", false):
		_selecao = SELECAO_VOLTAR if _selecao < COLUNAS else _selecao - COLUNAS
	elif apertos.get("baixo", false):
		_selecao = (
			SELECAO_VOLTAR
			if _selecao / COLUNAS == ultima_linha
			else mini(_selecao + COLUNAS, total - 1)
		)
	elif apertos.get("confirmar", false):
		return _entrar(_selecao, jogo)
	elif apertos.get("voltar", false):
		return _fechar_com_som(jogo)

	if _selecao != anterior and jogo and jogo.som_interface:
		jogo.som_interface.tocar_mover()
	return false


func _entrar(indice: int, jogo: Node) -> bool:
	if not _liberada(indice):
		_tempo_recusa = 0.3
		if jogo:
			jogo.vibrar(0.2, 0.0, 0.08)
			if jogo.som_interface:
				jogo.som_interface.tocar_voltar()
		return false
	fechar()
	if jogo:
		if jogo.som_interface:
			jogo.som_interface.tocar_confirmar()
		jogo.ir_para(indice)
	return true


func _fechar_com_som(jogo: Node) -> bool:
	fechar()
	if jogo and jogo.som_interface:
		jogo.som_interface.tocar_voltar()
	return true


func tratar_mouse(evento: InputEvent, jogo: Node) -> bool:
	if not aberto:
		return false
	if evento is InputEventMouseMotion:
		var indice := _indice_sob_mouse(evento.position)
		if indice < 0:
			if not _retangulo_voltar().has_point(evento.position):
				return false
			indice = SELECAO_VOLTAR
		if indice != _selecao:
			_selecao = indice
			if jogo and jogo.som_interface:
				jogo.som_interface.tocar_mover()
			return true
	elif (
		evento is InputEventMouseButton
		and evento.pressed
		and evento.button_index == MOUSE_BUTTON_LEFT
	):
		if _retangulo_voltar().has_point(evento.position):
			_fechar_com_som(jogo)
			return true
		var indice := _indice_sob_mouse(evento.position)
		if indice >= 0:
			_selecao = indice
			_entrar(indice, jogo)
			return true
	return false


func _indice_sob_mouse(posicao: Vector2) -> int:
	for indice in _nomes.size():
		if _retangulo_cartao(indice).has_point(posicao):
			return indice
	return -1


func _retangulo_cartao(indice: int) -> Rect2:
	var coluna := indice % COLUNAS
	var linha := indice / COLUNAS
	var x := RETANGULO.position.x + 12.0 + float(coluna) * (LARGURA_CARTAO + ESPACO_HORIZONTAL)
	var y := RETANGULO.position.y + 40.0 + float(linha) * (ALTURA_CARTAO + ESPACO_VERTICAL)
	return Rect2(x, y, LARGURA_CARTAO, ALTURA_CARTAO)


func _retangulo_voltar() -> Rect2:
	return Rect2(RETANGULO.end.x - 64.0, RETANGULO.position.y + 10.0, 52.0, 15.0)


func desenhar(item: CanvasItem) -> void:
	if not aberto:
		return
	item.draw_rect(Rect2(0, 0, 480, 270), Color(Paleta.INTERFACE_SOMBRA, 0.66))
	var caixa := RETANGULO
	EstiloInterface.desenhar_painel(
		item, caixa, Paleta.INTERFACE_FUNDO, Paleta.INTERFACE_BORDA, Paleta.SLIME_COR, true
	)

	# Cabeçalho: bandeira + FASES + quantas já vencidas + VOLTAR
	EstiloInterface.desenhar_icone(
		item,
		"bandeira",
		Vector2(caixa.position.x + 12.0, caixa.position.y + 14.0),
		Paleta.SLIME_LUZ,
		Paleta.INTERFACE_SOMBRA
	)
	var titulo := item.tr("FASES")
	FontePixel.desenhar(
		item,
		titulo,
		Vector2(caixa.position.x + 23.0, caixa.position.y + 14.0),
		Paleta.INTERFACE_TEXTO,
		1,
		HORIZONTAL_ALIGNMENT_LEFT,
		0.0,
		Paleta.INTERFACE_SOMBRA
	)
	FontePixel.desenhar(
		item,
		"%d/%d" % [quantidade_vencidas(), _nomes.size()],
		Vector2(
			caixa.position.x + 29.0 + float(FontePixel.largura_linha(titulo)),
			caixa.position.y + 14.0
		),
		Paleta.OURO_LUZ
	)

	var botao_voltar := _retangulo_voltar()
	var voltar_selecionado := _selecao == SELECAO_VOLTAR
	EstiloInterface.desenhar_rebaixado(
		item,
		botao_voltar,
		Paleta.INTERFACE_SELECAO if voltar_selecionado else Paleta.INTERFACE_CARTAO,
		Paleta.SLIME_COR if voltar_selecionado else Paleta.INTERFACE_BORDA
	)
	FontePixel.desenhar(
		item,
		item.tr("VOLTAR"),
		Vector2(botao_voltar.position.x, botao_voltar.position.y + 4.0),
		Paleta.INTERFACE_TEXTO if voltar_selecionado else Paleta.INTERFACE_TEXTO_SUAVE,
		1,
		HORIZONTAL_ALIGNMENT_CENTER,
		botao_voltar.size.x
	)

	EstiloInterface.desenhar_divisor(
		item, caixa.position.x + 12.0, caixa.position.y + 32.0, caixa.size.x - 24.0
	)

	for indice in _nomes.size():
		_desenhar_cartao(item, indice)

	(
		EstiloInterface
		. desenhar_rodape(
			item,
			[
				[EstiloInterface.rotulo_dica(item, "navegar"), item.tr("ESCOLHER")],
				[EstiloInterface.rotulo_dica(item, "confirmar"), item.tr("JOGAR")],
				[EstiloInterface.rotulo_dica(item, "voltar"), item.tr("VOLTAR")],
			]
		)
	)


func _desenhar_cartao(item: CanvasItem, indice: int) -> void:
	var liberada := _liberada(indice)
	var selecionada := indice == _selecao
	var cartao := _retangulo_cartao(indice)
	if selecionada and _tempo_recusa > 0.0:
		cartao.position.x += 2.0 if int(_tempo_recusa * 40.0) % 2 == 0 else -2.0  # "não" balançando
	var cor_fundo := (
		Paleta.INTERFACE_SELECAO
		if selecionada
		else (Paleta.INTERFACE_CARTAO if liberada else Paleta.INTERFACE_SOMBRA)
	)
	var cor_borda := (
		Paleta.SLIME_COR
		if selecionada
		else (Paleta.INTERFACE_BORDA if liberada else Paleta.INTERFACE_SOMBRA)
	)
	EstiloInterface.desenhar_rebaixado(item, cartao, cor_fundo, cor_borda)
	if selecionada:
		item.draw_rect(
			Rect2(cartao.position.x + 1, cartao.position.y + 2, 2, cartao.size.y - 4),
			Paleta.SLIME_LUZ
		)

	var cor_nome := Paleta.INTERFACE_TEXTO if liberada else Paleta.INTERFACE_TEXTO_APAGADO
	FontePixel.desenhar(
		item, _nomes[indice], Vector2(cartao.position.x + 10.0, cartao.position.y + 8.0), cor_nome
	)
	var centro_direita := Vector2(cartao.end.x - 14.0, cartao.position.y + cartao.size.y * 0.5)
	if liberada and not _vencida(indice):
		FontePixel.desenhar(
			item,
			item.tr("NOVA!"),
			Vector2(cartao.position.x + 10.0, cartao.position.y + 19.0),
			Paleta.SLIME_LUZ
		)
	elif liberada:
		EstiloInterface.desenhar_medalha(item, centro_direita, _medalhas[indice], 5)
		EstiloInterface.desenhar_recordes(
			item,
			Vector2(cartao.position.x + 10.0, cartao.position.y + 19.0),
			_tempos[indice],
			_tempos_com_pixel[indice],
			_tem_pixel[indice],
			_tempo
		)
	else:
		EstiloInterface.desenhar_icone(
			item, "cadeado", centro_direita - Vector2(3, 3), Paleta.INTERFACE_TEXTO_APAGADO
		)
		FontePixel.desenhar(
			item,
			item.tr("TRANCADA"),
			Vector2(cartao.position.x + 10.0, cartao.position.y + 19.0),
			Paleta.INTERFACE_BORDA
		)
