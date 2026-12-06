class_name PainelConquistas
extends RefCounted
## Navegador moderno de conquistas em grade 2x4 (480x270): barra de progresso,
## resumo de Pixels Perdidos e Ouros, ícones exclusivos em pixel art e faixa inferior
## com a descrição completa da conquista selecionada.

const RETANGULO := Rect2(26, 16, 428, 228)
const COLUNAS := 2
const LARGURA_CARTAO := 198.0
const ALTURA_CARTAO := 25.0
const ESPACO_HORIZONTAL := 8.0
const ESPACO_VERTICAL := 4.0
const SELECAO_VOLTAR := -1
## Com todas as conquistas feitas, a linha de cima ganha a recompensa: liga/desliga a Slime Real e
## reabre a tela de agradecimentos
const SELECAO_SLIME_REAL := -2
const SELECAO_AGRADECIMENTOS := -3
## Zerar as conquistas: botão embaixo do VOLTAR que abre uma confirmação já em CANCELAR
const SELECAO_ZERAR := -4
const CONFIRMACAO := Rect2(100, 84, 280, 100)
## Aviso da confirmação de ZERAR (chaves de tradução em idioma.gd)
const AVISO_ZERAR := (
	"APAGA CONQUISTAS, MEDALHAS, TEMPOS E PIXELS\nDOURADOS, E SÓ A FASE 1 FICA LIBERADA.\n"
	+ "NÃO DÁ PARA DESFAZER."
)
const AVISO_ZERAR_COM_SLIME_DOURADA := (
	"APAGA CONQUISTAS, MEDALHAS, TEMPOS E PIXELS\nDOURADOS, E A SLIME DOURADA VOLTA A FICAR\n"
	+ "TRANCADA. NÃO DÁ PARA DESFAZER."
)

var aberto := false
var _selecao := 0  # índice do cartão, ou SELECAO_VOLTAR quando o botão VOLTAR está selecionado
# cartão mostrado na faixa de detalhe (fica o último mesmo com VOLTAR selecionado)
var _ultimo_cartao := 0
var _desbloqueadas := {}
var _pixels_perdidos := Vector2i.ZERO
var _medalhas := {}  # Fase.Medalha -> quantas fases têm essa como melhor medalha
var _fases_vencidas := 0
var _total_fases := 0
var _tempo := 0.0
var _recompensa := false  # todas as conquistas feitas
var _slime_real_ligada := false
var _confirmando_zerar := false
var _confirmacao_selecao := 0  # 0 = CANCELAR (padrão), 1 = ZERAR


func abrir(jogo: Node) -> void:
	aberto = true
	_selecao = 0
	_ultimo_cartao = 0
	_confirmando_zerar = false
	_carregar(jogo)


func _carregar(jogo: Node) -> void:
	_desbloqueadas.clear()
	for conquista: Array in Conquistas.LISTA:
		if jogo.tem_conquista(conquista[0]):
			_desbloqueadas[conquista[0]] = true
	_pixels_perdidos = jogo.contar_pixels_perdidos()
	_medalhas = jogo.contar_medalhas()
	_fases_vencidas = jogo.contar_fases_vencidas()
	_total_fases = jogo.fases.size()
	_recompensa = jogo.slime_real_desbloqueada()
	_slime_real_ligada = jogo.slime_real_ligada()


func fechar() -> void:
	aberto = false


func atualizar(delta: float) -> void:
	_tempo += delta


## Processa navegação na grade 2x4 com o botão VOLTAR acima dela (cima na 1ª linha chega nele,
## baixo na última volta para ele). Retorna true se o painel foi fechado.
func processar_comandos(apertos: Dictionary, jogo: Node) -> bool:
	if not aberto:
		return false
	var total := Conquistas.LISTA.size()
	var ultima_linha := (total - 1) / COLUNAS
	if _confirmando_zerar:
		_processar_confirmacao(apertos, jogo)
		return false
	var anterior := _selecao
	if _selecao == SELECAO_ZERAR:
		if apertos.get("cima", false):
			_selecao = SELECAO_VOLTAR
		elif apertos.get("baixo", false):
			_selecao = mini(COLUNAS - 1, total - 1)
		elif apertos.get("confirmar", false):
			_confirmando_zerar = true
			_confirmacao_selecao = 0
			if jogo and jogo.som_interface:
				jogo.som_interface.tocar_confirmar()
		elif apertos.get("voltar", false):
			return _fechar_com_som(jogo)
	elif _selecao < 0:
		var coluna := _ultimo_cartao % COLUNAS
		var itens := _itens_de_cima()
		var posicao := itens.find(_selecao)
		if apertos.get("baixo", false):
			_selecao = SELECAO_ZERAR if _selecao == SELECAO_VOLTAR else coluna
		elif apertos.get("cima", false):
			_selecao = mini(ultima_linha * COLUNAS + coluna, total - 1)
		elif apertos.get("esquerda", false):
			_selecao = itens[maxi(0, posicao - 1)]
		elif apertos.get("direita", false):
			_selecao = itens[mini(itens.size() - 1, posicao + 1)]
		elif apertos.get("confirmar", false):
			return _ativar(_selecao, jogo)
		elif apertos.get("voltar", false):
			return _fechar_com_som(jogo)
	elif apertos.get("esquerda", false):
		if _selecao % COLUNAS == 1:
			_selecao -= 1
	elif apertos.get("direita", false):
		if _selecao % COLUNAS == 0 and _selecao + 1 < total:
			_selecao += 1
	elif apertos.get("cima", false):
		if _selecao < COLUNAS:
			_selecao = SELECAO_ZERAR if _selecao % COLUNAS == COLUNAS - 1 else SELECAO_VOLTAR
		else:
			_selecao -= COLUNAS
	elif apertos.get("baixo", false):
		_selecao = (
			SELECAO_VOLTAR
			if _selecao / COLUNAS == ultima_linha
			else mini(_selecao + COLUNAS, total - 1)
		)
	elif apertos.get("voltar", false):
		return _fechar_com_som(jogo)

	if _selecao >= 0:
		_ultimo_cartao = _selecao
	if _selecao != anterior and jogo and jogo.som_interface:
		jogo.som_interface.tocar_mover()
	return false


## Janela "zerar as conquistas?": esquerda/direita escolhe, confirmar executa, voltar cancela
func _processar_confirmacao(apertos: Dictionary, jogo: Node) -> void:
	var anterior := _confirmacao_selecao
	if apertos.get("esquerda", false):
		_confirmacao_selecao = 0
	elif apertos.get("direita", false):
		_confirmacao_selecao = 1
	elif apertos.get("voltar", false):
		_fechar_confirmacao(false, jogo)
		return
	elif apertos.get("confirmar", false):
		_fechar_confirmacao(_confirmacao_selecao == 1, jogo)
		return
	if _confirmacao_selecao != anterior and jogo and jogo.som_interface:
		jogo.som_interface.tocar_mover()


func _fechar_confirmacao(zerar: bool, jogo: Node) -> void:
	_confirmando_zerar = false
	if jogo == null:
		return
	if zerar:
		jogo.zerar_progresso()
		_carregar(jogo)
		_selecao = SELECAO_ZERAR
	if jogo.som_interface:
		jogo.som_interface.tocar_voltar()


func _retangulo_zerar() -> Rect2:
	var voltar := _retangulo_voltar()
	return Rect2(voltar.position.x, voltar.end.y + 3.0, voltar.size.x, voltar.size.y)


func _retangulo_botao_confirmacao(indice: int) -> Rect2:
	return Rect2(
		CONFIRMACAO.position.x + 30.0 + float(indice) * 108.0, CONFIRMACAO.end.y - 28.0, 92.0, 18.0
	)


## Botões da linha de cima, da esquerda para a direita
func _itens_de_cima() -> Array[int]:
	if _recompensa:
		return [SELECAO_SLIME_REAL, SELECAO_AGRADECIMENTOS, SELECAO_VOLTAR]
	return [SELECAO_VOLTAR]


## Confirma um botão da linha de cima. Retorna true se o painel foi fechado.
func _ativar(botao: int, jogo: Node) -> bool:
	if botao == SELECAO_SLIME_REAL:
		_slime_real_ligada = not _slime_real_ligada
		if jogo:
			jogo.definir_slime_real(_slime_real_ligada)
			if jogo.som_interface:
				jogo.som_interface.tocar_ajuste()
		return false
	if botao == SELECAO_AGRADECIMENTOS:
		fechar()
		if jogo:
			if jogo.som_interface:
				jogo.som_interface.tocar_confirmar()
			jogo.abrir_agradecimentos(jogo.get_tree().current_scene.scene_file_path)
		return true
	return _fechar_com_som(jogo)


func _retangulo_botao_de_cima(botao: int) -> Rect2:
	var voltar := _retangulo_voltar()
	if botao == SELECAO_AGRADECIMENTOS:
		return Rect2(voltar.position.x - 60.0, voltar.position.y, 56.0, voltar.size.y)
	if botao == SELECAO_SLIME_REAL:
		return Rect2(voltar.position.x - 60.0 - 120.0, voltar.position.y, 116.0, voltar.size.y)
	return voltar


func _fechar_com_som(jogo: Node) -> bool:
	fechar()
	if jogo and jogo.som_interface:
		jogo.som_interface.tocar_voltar()
	return true


func tratar_mouse(evento: InputEvent, jogo: Node) -> bool:
	if not aberto:
		return false
	if _confirmando_zerar:
		# Com a janela aberta, só os dois botões dela reagem ao mouse
		if not evento is InputEventMouse:
			return false
		for indice in 2:
			if _retangulo_botao_confirmacao(indice).has_point(evento.position):
				if evento is InputEventMouseMotion and indice != _confirmacao_selecao:
					_confirmacao_selecao = indice
					if jogo and jogo.som_interface:
						jogo.som_interface.tocar_mover()
				elif (
					evento is InputEventMouseButton
					and evento.pressed
					and evento.button_index == MOUSE_BUTTON_LEFT
				):
					_fechar_confirmacao(indice == 1, jogo)
		return true
	if evento is InputEventMouseMotion:
		var indice := _indice_sob_mouse(evento.position)
		if indice < 0:
			indice = _botao_de_cima_sob_mouse(evento.position)
			if indice == 0:
				return false
		if indice != _selecao:
			_selecao = indice
			if indice >= 0:
				_ultimo_cartao = indice
			if jogo and jogo.som_interface:
				jogo.som_interface.tocar_mover()
			return true
	elif (
		evento is InputEventMouseButton
		and evento.pressed
		and evento.button_index == MOUSE_BUTTON_LEFT
	):
		var botao := _botao_de_cima_sob_mouse(evento.position)
		if botao == SELECAO_ZERAR:
			_selecao = botao
			_confirmando_zerar = true
			_confirmacao_selecao = 0
			return true
		if botao != 0:
			_selecao = botao
			_ativar(botao, jogo)
			return true
		var indice := _indice_sob_mouse(evento.position)
		if indice >= 0:
			_selecao = indice
			_ultimo_cartao = indice
			return true
	return false


## Botão da linha de cima sob o mouse, ou 0 se nenhum
func _botao_de_cima_sob_mouse(posicao: Vector2) -> int:
	for botao in _itens_de_cima():
		if _retangulo_botao_de_cima(botao).has_point(posicao):
			return botao
	if _retangulo_zerar().has_point(posicao):
		return SELECAO_ZERAR
	return 0


func _indice_sob_mouse(posicao: Vector2) -> int:
	for indice in Conquistas.LISTA.size():
		if _retangulo_cartao(indice).has_point(posicao):
			return indice
	return -1


func _retangulo_cartao(indice: int) -> Rect2:
	var coluna := indice % COLUNAS
	var linha := indice / COLUNAS
	var x := RETANGULO.position.x + 12.0 + float(coluna) * (LARGURA_CARTAO + ESPACO_HORIZONTAL)
	var y := RETANGULO.position.y + 52.0 + float(linha) * (ALTURA_CARTAO + ESPACO_VERTICAL)
	return Rect2(x, y, LARGURA_CARTAO, ALTURA_CARTAO)


## Traço vertical entre os grupos da linha de resumo; devolve onde o próximo grupo começa
func _desenhar_separador_resumo(item: CanvasItem, x: float, y: float) -> float:
	item.draw_rect(Rect2(x, y - 2.0, 1, 11), Paleta.INTERFACE_BORDA)
	return x + 9.0


func _retangulo_voltar() -> Rect2:
	return Rect2(RETANGULO.end.x - 64.0, RETANGULO.position.y + 10.0, 52.0, 15.0)


func desenhar(item: CanvasItem) -> void:
	if not aberto:
		return
	item.draw_rect(Rect2(0, 0, 480, 270), Color(Paleta.INTERFACE_SOMBRA, 0.66))

	var caixa := RETANGULO
	EstiloInterface.desenhar_painel(
		item, caixa, Paleta.INTERFACE_FUNDO, Paleta.INTERFACE_BORDA, Paleta.OURO_LUZ, true
	)

	# Cabeçalho: Troféu + Título + Contagem + Mini barra + Ouros / Pixels Perdidos + Botão Voltar
	Conquistas.desenhar_trofeu(
		item, Vector2(caixa.position.x + 12.0, caixa.position.y + 13.0), true
	)
	var total := Conquistas.LISTA.size()
	var feitas := _desbloqueadas.size()
	var titulo_texto := item.tr("CONQUISTAS")
	FontePixel.desenhar(
		item,
		titulo_texto,
		Vector2(caixa.position.x + 23.0, caixa.position.y + 14.0),
		Paleta.INTERFACE_TEXTO,
		1,
		HORIZONTAL_ALIGNMENT_LEFT,
		0.0,
		Paleta.INTERFACE_SOMBRA
	)
	var x_contador := caixa.position.x + 29.0 + float(FontePixel.largura_linha(titulo_texto))
	FontePixel.desenhar(
		item,
		"%d/%d" % [feitas, total],
		Vector2(x_contador, caixa.position.y + 14.0),
		Paleta.OURO_LUZ
	)

	# Barra de progresso compacta
	var barra_x := x_contador + 26.0
	var barra_largura := 56.0
	EstiloInterface.desenhar_rebaixado(
		item,
		Rect2(barra_x, caixa.position.y + 14.0, barra_largura, 7.0),
		Paleta.INTERFACE_SOMBRA,
		Paleta.INTERFACE_BORDA
	)
	if feitas > 0:
		var preenchimento := roundf((barra_largura - 4.0) * float(feitas) / float(maxi(1, total)))
		item.draw_rect(
			Rect2(barra_x + 2.0, caixa.position.y + 16.0, preenchimento, 3.0), Paleta.OURO_LUZ
		)

	# Linha de resumo abaixo do título: bandeira com fases vencidas | quantas fases em ouro e prata
	# (melhor medalha de cada uma) | Pixels Perdidos
	var y_resumo := caixa.position.y + 29.0
	var x_resumo := caixa.position.x + 12.0
	if _total_fases > 0:
		EstiloInterface.desenhar_icone(
			item, "bandeira", Vector2(x_resumo, y_resumo), Paleta.SLIME_LUZ, Paleta.INTERFACE_SOMBRA
		)
		var texto_vencidas := "%d/%d" % [_fases_vencidas, _total_fases]
		FontePixel.desenhar(
			item, texto_vencidas, Vector2(x_resumo + 10.0, y_resumo), Paleta.INTERFACE_TEXTO_SUAVE
		)
		x_resumo += 18.0 + float(FontePixel.largura_linha(texto_vencidas))
		x_resumo = _desenhar_separador_resumo(item, x_resumo, y_resumo)
		for medalha: int in [Fase.Medalha.PIXEL_PERFEITO, Fase.Medalha.OURO, Fase.Medalha.PRATA]:
			EstiloInterface.desenhar_medalha(
				item, Vector2(x_resumo + 4.0, y_resumo + 3.0), medalha, 4
			)
			var texto_medalha := str(_medalhas.get(medalha, 0))
			FontePixel.desenhar(
				item,
				texto_medalha,
				Vector2(x_resumo + 12.0, y_resumo),
				Paleta.INTERFACE_TEXTO_SUAVE
			)
			x_resumo += 20.0 + float(FontePixel.largura_linha(texto_medalha))
	if _pixels_perdidos.y > 0:
		x_resumo = _desenhar_separador_resumo(item, x_resumo, y_resumo)
		var cor_pixel: Color = PixelPerdido.CORES[int(_tempo * 5.0) % PixelPerdido.CORES.size()]
		item.draw_rect(Rect2(x_resumo, y_resumo + 1.0, 5, 5), Paleta.MEDALHA_CONTORNO)
		item.draw_rect(Rect2(x_resumo + 1, y_resumo + 2.0, 3, 3), cor_pixel)
		FontePixel.desenhar(
			item,
			"%d/%d" % [_pixels_perdidos.x, _pixels_perdidos.y],
			Vector2(x_resumo + 9.0, y_resumo),
			Paleta.INTERFACE_TEXTO_SUAVE
		)

	# Botão compacto VOLTAR no canto superior direito (clicável e dica visual)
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

	if _recompensa:
		_desenhar_botoes_recompensa(item)
	var botao_zerar := _retangulo_zerar()
	var zerar_selecionado := _selecao == SELECAO_ZERAR
	EstiloInterface.desenhar_rebaixado(
		item,
		botao_zerar,
		Paleta.INTERFACE_SELECAO if zerar_selecionado else Paleta.INTERFACE_CARTAO,
		Paleta.SLIME_COR if zerar_selecionado else Paleta.INTERFACE_BORDA
	)
	FontePixel.desenhar(
		item,
		item.tr("ZERAR"),
		Vector2(botao_zerar.position.x, botao_zerar.position.y + 4.0),
		Paleta.INTERFACE_TEXTO if zerar_selecionado else Paleta.INTERFACE_TEXTO_APAGADO,
		1,
		HORIZONTAL_ALIGNMENT_CENTER,
		botao_zerar.size.x
	)

	EstiloInterface.desenhar_divisor(
		item, caixa.position.x + 12.0, caixa.position.y + 44.0, caixa.size.x - 24.0
	)

	# Grade 2x4 de conquistas
	for indice in total:
		var conquista: Array = Conquistas.LISTA[indice]
		var identificador: String = conquista[0]
		var desbloqueada := _desbloqueadas.has(identificador)
		var selecionada := indice == _selecao
		var cartao := _retangulo_cartao(indice)

		var cor_fundo := (
			Paleta.INTERFACE_SELECAO
			if selecionada
			else (Paleta.INTERFACE_CARTAO if desbloqueada else Paleta.INTERFACE_SOMBRA)
		)
		var cor_borda := (
			Paleta.SLIME_COR
			if selecionada
			else (Paleta.OURO_ESCURO if desbloqueada else Paleta.INTERFACE_BORDA)
		)
		EstiloInterface.desenhar_rebaixado(item, cartao, cor_fundo, cor_borda)
		if selecionada:
			item.draw_rect(
				Rect2(cartao.position.x + 1, cartao.position.y + 2, 2, cartao.size.y - 4),
				Paleta.SLIME_LUZ
			)

		# Medalhão do ícone à esquerda
		var quadro_icone := Rect2(cartao.position.x + 6.0, cartao.position.y + 4.0, 17.0, 17.0)
		EstiloInterface.desenhar_rebaixado(
			item,
			quadro_icone,
			Paleta.INTERFACE_FUNDO if desbloqueada else Paleta.INTERFACE_SOMBRA,
			Paleta.OURO_LUZ if desbloqueada else Paleta.INTERFACE_BORDA
		)
		EstiloInterface.desenhar_icone_conquista(
			item, identificador, quadro_icone.position + Vector2(5, 5), desbloqueada
		)

		var nome_conquista := item.tr(conquista[1])
		var cor_nome := (
			Paleta.INTERFACE_TEXTO
			if (desbloqueada or selecionada)
			else Paleta.INTERFACE_TEXTO_APAGADO
		)
		FontePixel.desenhar(
			item,
			nome_conquista,
			Vector2(cartao.position.x + 28.0, cartao.position.y + 9.0),
			cor_nome
		)

		if desbloqueada:
			EstiloInterface.desenhar_icone(
				item,
				"checado",
				Vector2(cartao.end.x - 12.0, cartao.position.y + 9.0),
				Paleta.GRAMA_TOPO
			)

	# Faixa inferior de detalhe da conquista selecionada (sem nunca cortar o texto)
	if _selecao == SELECAO_ZERAR:
		var detalhe_zerar := Rect2(
			caixa.position.x + 12.0, caixa.end.y - 54.0, caixa.size.x - 24.0, 44.0
		)
		EstiloInterface.desenhar_rebaixado(
			item, detalhe_zerar, Paleta.INTERFACE_CARTAO, Paleta.INTERFACE_BORDA
		)
		FontePixel.desenhar(
			item,
			item.tr("ZERAR PROGRESSO"),
			detalhe_zerar.position + Vector2(12.0, 9.0),
			Paleta.INTERFACE_TEXTO
		)
		FontePixel.desenhar(
			item,
			item.tr("RECOMEÇA DO ZERO: CONQUISTAS, MEDALHAS, TEMPOS E PIXELS DOURADOS"),
			detalhe_zerar.position + Vector2(12.0, 24.0),
			Paleta.INTERFACE_TEXTO_SUAVE
		)
		_desenhar_rodape_ou_confirmacao(
			item,
			[
				[EstiloInterface.rotulo_dica(item, "confirmar"), item.tr("ZERAR")],
				[EstiloInterface.rotulo_dica(item, "voltar"), item.tr("VOLTAR")],
			]
		)
		return
	if _selecao == SELECAO_SLIME_REAL or _selecao == SELECAO_AGRADECIMENTOS:
		_desenhar_detalhe_recompensa(item, caixa)
		(
			EstiloInterface
			. desenhar_rodape(
				item,
				[
					[
						EstiloInterface.rotulo_dica(item, "confirmar"),
						item.tr("ALTERNAR") if _selecao == SELECAO_SLIME_REAL else item.tr("ABRIR")
					],
					[EstiloInterface.rotulo_dica(item, "voltar"), item.tr("VOLTAR")],
				]
			)
		)
		return
	var conquista_ativa: Array = Conquistas.LISTA[_ultimo_cartao]
	var ativa_desbloqueada := _desbloqueadas.has(conquista_ativa[0])
	var detalhe := Rect2(caixa.position.x + 12.0, caixa.end.y - 54.0, caixa.size.x - 24.0, 44.0)
	EstiloInterface.desenhar_rebaixado(
		item,
		detalhe,
		Paleta.INTERFACE_CARTAO,
		Paleta.OURO_ESCURO if ativa_desbloqueada else Paleta.INTERFACE_BORDA
	)

	var icone_detalhe := Rect2(detalhe.position.x + 8.0, detalhe.position.y + 10.0, 24.0, 24.0)
	EstiloInterface.desenhar_rebaixado(
		item,
		icone_detalhe,
		Paleta.INTERFACE_FUNDO,
		Paleta.OURO_LUZ if ativa_desbloqueada else Paleta.INTERFACE_BORDA
	)
	EstiloInterface.desenhar_icone_conquista(
		item, conquista_ativa[0], icone_detalhe.position + Vector2(8.5, 8.5), ativa_desbloqueada
	)

	var nome_ativo := item.tr(conquista_ativa[1])
	FontePixel.desenhar(
		item,
		nome_ativo,
		Vector2(detalhe.position.x + 40.0, detalhe.position.y + 9.0),
		Paleta.OURO_LUZ if ativa_desbloqueada else Paleta.INTERFACE_TEXTO
	)

	var texto_estado := item.tr("DESBLOQUEADA") if ativa_desbloqueada else item.tr("BLOQUEADA")
	FontePixel.desenhar(
		item,
		texto_estado,
		Vector2(detalhe.position.x + 40.0, detalhe.position.y + 9.0),
		Paleta.GRAMA_TOPO if ativa_desbloqueada else Paleta.INTERFACE_TEXTO_APAGADO,
		1,
		HORIZONTAL_ALIGNMENT_RIGHT,
		detalhe.size.x - 50.0
	)

	var descricao := item.tr(conquista_ativa[2])
	FontePixel.desenhar(
		item,
		descricao,
		Vector2(detalhe.position.x + 40.0, detalhe.position.y + 24.0),
		Paleta.INTERFACE_TEXTO_SUAVE
	)

	(
		EstiloInterface
		. desenhar_rodape(
			item,
			[
				[EstiloInterface.rotulo_dica(item, "navegar"), item.tr("EXPLORAR")],
				[EstiloInterface.rotulo_dica(item, "voltar"), item.tr("VOLTAR")],
			]
		)
	)


## Botões da recompensa ao lado do VOLTAR: interruptor da Slime Real e a tela de agradecimentos
func _desenhar_botoes_recompensa(item: CanvasItem) -> void:
	for botao: int in [SELECAO_SLIME_REAL, SELECAO_AGRADECIMENTOS]:
		var retangulo := _retangulo_botao_de_cima(botao)
		var selecionado := _selecao == botao
		EstiloInterface.desenhar_rebaixado(
			item,
			retangulo,
			Paleta.INTERFACE_SELECAO if selecionado else Paleta.INTERFACE_CARTAO,
			Paleta.SLIME_COR if selecionado else Paleta.OURO_ESCURO
		)
		var cor_texto := Paleta.INTERFACE_TEXTO if selecionado else Paleta.INTERFACE_TEXTO_SUAVE
		if botao == SELECAO_SLIME_REAL:
			SlimeReal.desenhar_coroa(item, retangulo.position + Vector2(9.0, 11.0))
			FontePixel.desenhar(
				item, item.tr("SLIME DOURADA"), retangulo.position + Vector2(17.0, 4.0), cor_texto
			)
			# Luzinha de ligado/desligado na ponta
			var luz := Rect2(retangulo.end.x - 8.0, retangulo.position.y + 5.0, 4.0, 5.0)
			item.draw_rect(luz.grow(1.0), Paleta.INTERFACE_SOMBRA)
			item.draw_rect(
				luz, Paleta.GRAMA_TOPO if _slime_real_ligada else Paleta.INTERFACE_TEXTO_APAGADO
			)
		else:
			FontePixel.desenhar(
				item,
				item.tr("OBRIGADO"),
				Vector2(retangulo.position.x, retangulo.position.y + 4.0),
				cor_texto,
				1,
				HORIZONTAL_ALIGNMENT_CENTER,
				retangulo.size.x
			)


func _desenhar_detalhe_recompensa(item: CanvasItem, caixa: Rect2) -> void:
	var detalhe := Rect2(caixa.position.x + 12.0, caixa.end.y - 54.0, caixa.size.x - 24.0, 44.0)
	EstiloInterface.desenhar_rebaixado(item, detalhe, Paleta.INTERFACE_CARTAO, Paleta.OURO_ESCURO)
	var icone := Rect2(detalhe.position.x + 8.0, detalhe.position.y + 10.0, 24.0, 24.0)
	EstiloInterface.desenhar_rebaixado(item, icone, Paleta.INTERFACE_FUNDO, Paleta.OURO_LUZ)
	SlimeReal.desenhar_coroa(item, icone.position + Vector2(12.0, 17.0), 2.0)
	if _selecao == SELECAO_SLIME_REAL:
		FontePixel.desenhar(
			item,
			item.tr("SLIME DOURADA"),
			Vector2(detalhe.position.x + 40.0, detalhe.position.y + 9.0),
			Paleta.OURO_LUZ
		)
		var estado := item.tr("LIGADA") if _slime_real_ligada else item.tr("DESLIGADA")
		FontePixel.desenhar(
			item,
			estado,
			Vector2(detalhe.position.x + 40.0, detalhe.position.y + 9.0),
			Paleta.GRAMA_TOPO if _slime_real_ligada else Paleta.INTERFACE_TEXTO_APAGADO,
			1,
			HORIZONTAL_ALIGNMENT_RIGHT,
			detalhe.size.x - 50.0
		)
		FontePixel.desenhar(
			item,
			item.tr("COROA, CORPO E RASTRO DOURADOS"),
			Vector2(detalhe.position.x + 40.0, detalhe.position.y + 24.0),
			Paleta.INTERFACE_TEXTO_SUAVE
		)
	else:
		FontePixel.desenhar(
			item,
			item.tr("OBRIGADO"),
			Vector2(detalhe.position.x + 40.0, detalhe.position.y + 9.0),
			Paleta.OURO_LUZ
		)
		FontePixel.desenhar(
			item,
			item.tr("VER DE NOVO A TELA DE AGRADECIMENTOS"),
			Vector2(detalhe.position.x + 40.0, detalhe.position.y + 24.0),
			Paleta.INTERFACE_TEXTO_SUAVE
		)


## Rodapé normal, ou a janela de confirmação por cima de tudo (com o rodapé dela)
func _desenhar_rodape_ou_confirmacao(item: CanvasItem, dicas: Array) -> void:
	if not _confirmando_zerar:
		EstiloInterface.desenhar_rodape(item, dicas)
		return
	item.draw_rect(Rect2(0, 0, 480, 270), Color(Paleta.INTERFACE_SOMBRA, 0.6))
	EstiloInterface.desenhar_painel(
		item, CONFIRMACAO, Paleta.INTERFACE_FUNDO, Paleta.INTERFACE_BORDA, Paleta.SLIME_COR, true
	)
	FontePixel.desenhar(
		item,
		item.tr("ZERAR TODO O PROGRESSO?"),
		Vector2(CONFIRMACAO.position.x, CONFIRMACAO.position.y + 12.0),
		Paleta.INTERFACE_TEXTO,
		1,
		HORIZONTAL_ALIGNMENT_CENTER,
		CONFIRMACAO.size.x
	)
	var aviso := item.tr(AVISO_ZERAR_COM_SLIME_DOURADA if _recompensa else AVISO_ZERAR)
	FontePixel.desenhar(
		item,
		aviso,
		Vector2(CONFIRMACAO.position.x, CONFIRMACAO.position.y + 26.0),
		Paleta.INTERFACE_TEXTO_SUAVE,
		1,
		HORIZONTAL_ALIGNMENT_CENTER,
		CONFIRMACAO.size.x
	)
	for indice in 2:
		var retangulo := _retangulo_botao_confirmacao(indice)
		var selecionado := indice == _confirmacao_selecao
		var cor_borda := Paleta.INTERFACE_BORDA
		if selecionado:
			cor_borda = Paleta.SLIME_COR if indice == 0 else SlimeReal.JOIA
		EstiloInterface.desenhar_rebaixado(
			item,
			retangulo,
			Paleta.INTERFACE_SELECAO if selecionado else Paleta.INTERFACE_CARTAO,
			cor_borda
		)
		FontePixel.desenhar(
			item,
			item.tr("CANCELAR") if indice == 0 else item.tr("ZERAR"),
			Vector2(retangulo.position.x, retangulo.position.y + 6.0),
			Paleta.INTERFACE_TEXTO if selecionado else Paleta.INTERFACE_TEXTO_SUAVE,
			1,
			HORIZONTAL_ALIGNMENT_CENTER,
			retangulo.size.x
		)
	(
		EstiloInterface
		. desenhar_rodape(
			item,
			[
				[EstiloInterface.rotulo_dica(item, "navegar"), item.tr("ESCOLHER")],
				[EstiloInterface.rotulo_dica(item, "confirmar"), item.tr("CONFIRMAR")],
			]
		)
	)
