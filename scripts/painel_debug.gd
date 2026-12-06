class_name PainelDebug
extends RefCounted
## Painel reutilizável de Modo Debug (só disponível em builds de desenvolvimento).
## Funciona tanto no menu inicial quanto no menu de pausa, por controle, teclado ou mouse.
## Seleção: interruptores (OPCOES), as 2 telas lado a lado (TELAS), DESLIGAR TUDO e VOLTAR.

const RETANGULO := Rect2(72, 10, 336, 236)

const OPCOES := [
	["massa_infinita", "MASSA INFINITA", "primeiro_rastro"],
	["vidas_infinitas", "VIDAS INFINITAS", "restaurar"],
	["trancar_relogio", "TRANCAR RELÓGIO", "relogio"],
	["liberar_fases", "LIBERAR FASES", "cadeado"],
	["slime_dourada", "SLIME DOURADA", "ouro_puro"],
]
## Atalhos para ver as telas de fim: [cena, rótulo, ícone]
const TELAS := [
	[Jogo.CENA_FIM, "TELA FINAL", "bandeira"],
	[Jogo.CENA_AGRADECIMENTOS, "AGRADECIMENTOS", "estrela"],
]
const ALTURA_LINHA := 23.0

var aberto := false
var _selecao := 0


func abrir() -> void:
	aberto = true
	_selecao = 0


func fechar() -> void:
	aberto = false


## Processa navegação por comandos (cima, baixo, esquerda, direita, confirmar, voltar).
## Retorna true se o painel acabou de ser fechado.
func processar_comandos(apertos: Dictionary, jogo: Node) -> bool:
	if not aberto:
		return false
	var quantidade_chaves := OPCOES.size()
	var primeira_tela := quantidade_chaves
	var desligar := quantidade_chaves + TELAS.size()
	if apertos.get("cima", false) or apertos.get("baixo", false):
		var passo := -1 if apertos.get("cima", false) else 1
		var linha := posmod(_linha(_selecao) + passo, quantidade_chaves + 3)
		_selecao = _primeira_da_linha(linha)
		_tocar(jogo, "mover")
	elif apertos.get("esquerda", false) or apertos.get("direita", false):
		if _selecao < quantidade_chaves and jogo:
			jogo.alternar_debug(OPCOES[_selecao][0])
			_tocar(jogo, "ajuste")
		elif _selecao >= primeira_tela and _selecao < desligar:
			_selecao = primeira_tela + posmod(_selecao - primeira_tela + 1, TELAS.size())
			_tocar(jogo, "mover")
	elif apertos.get("confirmar", false):
		if _selecao < quantidade_chaves:
			if jogo:
				jogo.alternar_debug(OPCOES[_selecao][0])
			_tocar(jogo, "ajuste")
		elif _selecao < desligar:
			_tocar(jogo, "confirmar")
			fechar()
			if jogo:
				jogo.abrir_tela_debug(TELAS[_selecao - primeira_tela][0])
			return true
		elif _selecao == desligar:
			if jogo:
				jogo.desligar_todo_debug()
			_tocar(jogo, "ajuste")
		else:
			fechar()
			_tocar(jogo, "voltar")
			return true
	elif apertos.get("voltar", false):
		fechar()
		_tocar(jogo, "voltar")
		return true
	return false


func tratar_mouse(evento: InputEvent, jogo: Node) -> bool:
	if not aberto:
		return false
	if evento is InputEventMouseMotion:
		var indice_alvo := _indice_sob_mouse(evento.position)
		if indice_alvo >= 0 and indice_alvo != _selecao:
			_selecao = indice_alvo
			_tocar(jogo, "mover")
			return true
	elif (
		evento is InputEventMouseButton
		and evento.pressed
		and evento.button_index == MOUSE_BUTTON_LEFT
	):
		var indice_clicado := _indice_sob_mouse(evento.position)
		if indice_clicado < 0:
			return false
		_selecao = indice_clicado
		processar_comandos({"confirmar": true}, jogo)
		return true
	return false


## Linha na tela de cada seleção: as 2 telas dividem a mesma linha
func _linha(selecao: int) -> int:
	if selecao < OPCOES.size():
		return selecao
	if selecao < OPCOES.size() + TELAS.size():
		return OPCOES.size()
	return selecao - TELAS.size() + 1


func _primeira_da_linha(linha: int) -> int:
	if linha <= OPCOES.size():
		return linha
	return linha + TELAS.size() - 1


func _indice_sob_mouse(posicao: Vector2) -> int:
	var total := OPCOES.size() + TELAS.size() + 2
	for indice in total:
		if _retangulo_linha(indice).has_point(posicao):
			return indice
	return -1


func _retangulo_linha(indice: int) -> Rect2:
	var caixa := RETANGULO
	var y_base := caixa.position.y + 38.0
	var quantidade_chaves := OPCOES.size()
	var largura := caixa.size.x - 24.0
	if indice < quantidade_chaves:
		return Rect2(caixa.position.x + 12.0, y_base + float(indice) * ALTURA_LINHA, largura, 21.0)
	# Abaixo dos interruptores, depois de um divisor: telas (lado a lado), DESLIGAR TUDO, VOLTAR
	var y_rodape := y_base + float(quantidade_chaves) * ALTURA_LINHA + 8.0
	var linha_rodape := _linha(indice) - quantidade_chaves
	var retangulo := Rect2(
		caixa.position.x + 12.0, y_rodape + float(linha_rodape) * 24.0, largura, 21.0
	)
	if linha_rodape == 0:
		var coluna := indice - quantidade_chaves
		var largura_tela := (largura - 6.0) / float(TELAS.size())
		retangulo.position.x += float(coluna) * (largura_tela + 6.0)
		retangulo.size.x = largura_tela
	return retangulo


func desenhar(item: CanvasItem, jogo: Node) -> void:
	if not aberto:
		return
	item.draw_rect(Rect2(0, 0, 480, 270), Color(Paleta.INTERFACE_SOMBRA, 0.66))
	var caixa := RETANGULO
	EstiloInterface.desenhar_painel(
		item, caixa, Paleta.INTERFACE_FUNDO, Paleta.INTERFACE_BORDA, Paleta.OURO_LUZ, true
	)

	# Cabeçalho
	EstiloInterface.desenhar_icone(
		item,
		"debug",
		Vector2(caixa.position.x + 14.0, caixa.position.y + 13.0),
		Paleta.OURO_LUZ,
		Paleta.INTERFACE_SOMBRA
	)
	FontePixel.desenhar(
		item,
		item.tr("MODO DEBUG"),
		Vector2(caixa.position.x + 26.0, caixa.position.y + 13.0),
		Paleta.INTERFACE_TEXTO,
		1,
		HORIZONTAL_ALIGNMENT_LEFT,
		0.0,
		Paleta.INTERFACE_SOMBRA
	)
	EstiloInterface.desenhar_divisor(
		item, caixa.position.x + 12.0, caixa.position.y + 29.0, caixa.size.x - 24.0
	)

	var quantidade_chaves := OPCOES.size()
	for indice in quantidade_chaves:
		var chave: String = OPCOES[indice][0]
		var rotulo: String = item.tr(OPCOES[indice][1])
		var icone: String = OPCOES[indice][2]
		var ligada: bool = jogo != null and jogo.obter_debug(chave)
		var selecionada := indice == _selecao
		var retangulo := _retangulo_linha(indice)
		EstiloInterface.desenhar_linha_opcao(item, retangulo, selecionada)

		var cor_texto := Paleta.INTERFACE_TEXTO if selecionada else Paleta.INTERFACE_TEXTO_SUAVE
		var cor_icone := (
			Paleta.OURO_LUZ if (selecionada or ligada) else Paleta.INTERFACE_TEXTO_APAGADO
		)
		var y_texto := retangulo.position.y + 7.0
		EstiloInterface.desenhar_icone(
			item,
			icone,
			Vector2(retangulo.position.x + 8.0, y_texto),
			cor_icone,
			Paleta.INTERFACE_SOMBRA
		)
		FontePixel.desenhar(item, rotulo, Vector2(retangulo.position.x + 20.0, y_texto), cor_texto)

		var texto_estado := item.tr("LIGADO") if ligada else item.tr("DESLIGADO")
		EstiloInterface.desenhar_interruptor(
			item,
			Vector2(caixa.end.x - 104.0, retangulo.position.y + 5.0),
			ligada,
			texto_estado,
			selecionada
		)

	# Divisor + telas de fim + Desligar tudo + Voltar
	var primeira_tela := _retangulo_linha(quantidade_chaves)
	EstiloInterface.desenhar_divisor(
		item, caixa.position.x + 16.0, primeira_tela.position.y - 5.0, caixa.size.x - 32.0
	)
	for indice_tela in TELAS.size():
		var indice := quantidade_chaves + indice_tela
		var retangulo_tela := _retangulo_linha(indice)
		var tela_selecionada := _selecao == indice
		EstiloInterface.desenhar_linha_opcao(item, retangulo_tela, tela_selecionada)
		EstiloInterface.desenhar_icone(
			item,
			TELAS[indice_tela][2],
			Vector2(retangulo_tela.position.x + 8.0, retangulo_tela.position.y + 7.0),
			Paleta.OURO_LUZ if tela_selecionada else Paleta.INTERFACE_TEXTO_APAGADO,
			Paleta.INTERFACE_SOMBRA
		)
		FontePixel.desenhar(
			item,
			item.tr(TELAS[indice_tela][1]),
			Vector2(retangulo_tela.position.x + 20.0, retangulo_tela.position.y + 7.0),
			Paleta.INTERFACE_TEXTO if tela_selecionada else Paleta.INTERFACE_TEXTO_SUAVE
		)

	var indice_desligar := quantidade_chaves + TELAS.size()
	var linha_desligar := _retangulo_linha(indice_desligar)

	var desligar_selecionado := _selecao == indice_desligar
	EstiloInterface.desenhar_linha_opcao(item, linha_desligar, desligar_selecionado)
	EstiloInterface.desenhar_icone(
		item,
		"restaurar",
		Vector2(linha_desligar.position.x + 8.0, linha_desligar.position.y + 7.0),
		Paleta.OURO_LUZ if desligar_selecionado else Paleta.INTERFACE_TEXTO_APAGADO,
		Paleta.INTERFACE_SOMBRA
	)
	FontePixel.desenhar(
		item,
		item.tr("DESLIGAR TUDO"),
		Vector2(linha_desligar.position.x + 20.0, linha_desligar.position.y + 7.0),
		Paleta.INTERFACE_TEXTO if desligar_selecionado else Paleta.INTERFACE_TEXTO_SUAVE
	)

	var linha_voltar := _retangulo_linha(indice_desligar + 1)
	var voltar_selecionado := _selecao == indice_desligar + 1
	EstiloInterface.desenhar_linha_opcao(item, linha_voltar, voltar_selecionado)
	EstiloInterface.desenhar_icone(
		item,
		"voltar",
		Vector2(linha_voltar.position.x + 8.0, linha_voltar.position.y + 7.0),
		Paleta.SLIME_LUZ if voltar_selecionado else Paleta.INTERFACE_TEXTO_APAGADO,
		Paleta.INTERFACE_SOMBRA
	)
	FontePixel.desenhar(
		item,
		item.tr("VOLTAR"),
		Vector2(linha_voltar.position.x + 20.0, linha_voltar.position.y + 7.0),
		Paleta.INTERFACE_TEXTO if voltar_selecionado else Paleta.INTERFACE_TEXTO_SUAVE
	)

	# Aviso sobre save no cabeçalho, à direita
	var aviso := item.tr("RECORDES NÃO SALVAM COM DEBUG LIGADO")
	FontePixel.desenhar(
		item,
		aviso,
		Vector2(
			caixa.end.x - 12.0 - float(FontePixel.largura_linha(aviso)), caixa.position.y + 13.0
		),
		Paleta.INTERFACE_TEXTO_APAGADO
	)

	(
		EstiloInterface
		. desenhar_rodape(
			item,
			[
				[EstiloInterface.rotulo_dica(item, "ajustar"), item.tr("AJUSTAR")],
				[EstiloInterface.rotulo_dica(item, "confirmar"), item.tr("OK")],
				[EstiloInterface.rotulo_dica(item, "voltar"), item.tr("VOLTAR")],
			]
		)
	)


func _tocar(jogo: Node, tipo: String) -> void:
	if jogo == null or jogo.som_interface == null:
		return
	match tipo:
		"mover":
			jogo.som_interface.tocar_mover()
		"confirmar":
			jogo.som_interface.tocar_confirmar()
		"voltar":
			jogo.som_interface.tocar_voltar()
		"ajuste":
			jogo.som_interface.tocar_ajuste()
