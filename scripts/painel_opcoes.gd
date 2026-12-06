class_name PainelOpcoes
extends RefCounted
## Painel reutilizável de Opções e Controles (trocar botões, volume, tela cheia e idioma).
## Funciona tanto no menu inicial quanto no menu de pausa dentro das fases.

enum Pagina { PRINCIPAL, CONTROLES }

const RETANGULO_PRINCIPAL := Rect2(92, 34, 296, 198)
const RETANGULO_CONTROLES := Rect2(64, 18, 352, 226)
const LINHA_LETRAS := 3
const LINHA_CONTROLES := 4
const LINHA_VOLTAR := 5
## Nome de cada escolha de letras do controle (FamiliaControle; -1 = automático)
const NOMES_ROTULOS := {-1: "AUTO", 0: "XBOX", 1: "NINTENDO", 2: "PLAYSTATION"}

var aberto := false
var pagina := Pagina.PRINCIPAL

var _selecao := 0
var _tempo := 0.0
var _esperando_entrada := false
var _tempo_bloqueio := 0.0  # pequeno intervalo após capturar um botão novo
var _tempo_aviso_padrao := 0.0
var _ultimo_volume_antes_mudo := 8


func abrir() -> void:
	aberto = true
	pagina = Pagina.PRINCIPAL
	_selecao = 0
	_esperando_entrada = false
	_tempo_bloqueio = 0.0
	_tempo_aviso_padrao = 0.0


func fechar(jogo: Node) -> void:
	aberto = false
	_esperando_entrada = false
	if jogo:
		jogo.capturando_entrada = false


func atualizar(delta: float) -> void:
	_tempo += delta
	_tempo_bloqueio = maxf(_tempo_bloqueio - delta, 0.0)
	_tempo_aviso_padrao = maxf(_tempo_aviso_padrao - delta, 0.0)


func esta_capturando() -> bool:
	return _esperando_entrada or _tempo_bloqueio > 0.0


## Captura teclas ou botões de controle quando o jogador está remapeando uma ação.
## Retorna true se consumiu o evento.
func tratar_evento_bruto(evento: InputEvent, jogo: Node) -> bool:
	if not aberto or not _esperando_entrada:
		return false
	if evento is InputEventKey:
		if not evento.pressed or evento.echo:
			return true
		if evento.physical_keycode == KEY_ESCAPE:
			_encerrar_captura(jogo)
			_tocar(jogo, "voltar")
			return true
		# Impede capturar teclas puramente modificadoras inválidas (0) ou F11
		var codigo_tecla: int = evento.physical_keycode
		if codigo_tecla == 0:
			codigo_tecla = evento.keycode
		if codigo_tecla <= 0 or codigo_tecla == KEY_F11:
			return true
		var nome_acao: String = jogo.ACOES_REMAPEAVEIS[_selecao][0]
		jogo.definir_tecla_acao(nome_acao, codigo_tecla)
		_encerrar_captura(jogo)
		_tocar(jogo, "confirmar")
		return true

	if evento is InputEventJoypadButton:
		if not evento.pressed:
			return true
		if evento.button_index == JOY_BUTTON_START:
			_encerrar_captura(jogo)
			_tocar(jogo, "voltar")
			return true
		var nome_acao_botao: String = jogo.ACOES_REMAPEAVEIS[_selecao][0]
		jogo.definir_controle_acao(nome_acao_botao, "botao", evento.button_index)
		_encerrar_captura(jogo)
		_tocar(jogo, "confirmar")
		return true

	if evento is InputEventJoypadMotion:
		if (
			(evento.axis == JOY_AXIS_TRIGGER_LEFT or evento.axis == JOY_AXIS_TRIGGER_RIGHT)
			and evento.axis_value > 0.65
		):
			var nome_acao_eixo: String = jogo.ACOES_REMAPEAVEIS[_selecao][0]
			jogo.definir_controle_acao(nome_acao_eixo, "eixo", evento.axis)
			_encerrar_captura(jogo)
			_tocar(jogo, "confirmar")
			return true
		return false

	return false


func _encerrar_captura(jogo: Node) -> void:
	_esperando_entrada = false
	_tempo_bloqueio = 0.16
	if jogo:
		jogo.capturando_entrada = false


## Processa navegação por comandos (cima, baixo, esquerda, direita, confirmar, voltar).
## Retorna true se o painel acabou de ser fechado.
func processar_comandos(apertos: Dictionary, jogo: Node) -> bool:
	if not aberto or _esperando_entrada or _tempo_bloqueio > 0.0:
		return false

	if pagina == Pagina.PRINCIPAL:
		return _comandos_principal(apertos, jogo)
	return _comandos_controles(apertos, jogo)


func _comandos_principal(apertos: Dictionary, jogo: Node) -> bool:
	var total := 6  # Volume, Tela cheia, Idioma, Letras do controle, Controles, Voltar
	if apertos.get("cima", false):
		_selecao = posmod(_selecao - 1, total)
		_tocar(jogo, "mover")
	elif apertos.get("baixo", false):
		_selecao = posmod(_selecao + 1, total)
		_tocar(jogo, "mover")
	elif apertos.get("esquerda", false):
		if _selecao == 0:
			jogo.definir_volume_passos(jogo.obter_volume_passos() - 1)
			_tocar(jogo, "ajuste")
		elif _selecao == 1:
			jogo.alternar_tela_cheia()
			_tocar(jogo, "ajuste")
		elif _selecao == 2:
			jogo.alternar_idioma()
			_tocar(jogo, "ajuste")
		elif _selecao == LINHA_LETRAS:
			jogo.alternar_rotulos_controle(-1)
			_tocar(jogo, "ajuste")
	elif apertos.get("direita", false):
		if _selecao == 0:
			jogo.definir_volume_passos(jogo.obter_volume_passos() + 1)
			_tocar(jogo, "ajuste")
		elif _selecao == 1:
			jogo.alternar_tela_cheia()
			_tocar(jogo, "ajuste")
		elif _selecao == 2:
			jogo.alternar_idioma()
			_tocar(jogo, "ajuste")
		elif _selecao == LINHA_LETRAS:
			jogo.alternar_rotulos_controle()
			_tocar(jogo, "ajuste")
	elif apertos.get("confirmar", false):
		match _selecao:
			0:
				var atual: int = jogo.obter_volume_passos()
				if atual > 0:
					_ultimo_volume_antes_mudo = atual
					jogo.definir_volume_passos(0)
				else:
					jogo.definir_volume_passos(maxi(1, _ultimo_volume_antes_mudo))
				_tocar(jogo, "ajuste")
			1:
				jogo.alternar_tela_cheia()
				_tocar(jogo, "ajuste")
			2:
				jogo.alternar_idioma()
				_tocar(jogo, "ajuste")
			LINHA_LETRAS:
				jogo.alternar_rotulos_controle()
				_tocar(jogo, "ajuste")
			LINHA_CONTROLES:
				pagina = Pagina.CONTROLES
				_selecao = 0
				_tocar(jogo, "confirmar")
			LINHA_VOLTAR:
				fechar(jogo)
				_tocar(jogo, "voltar")
				return true
	elif apertos.get("voltar", false):
		fechar(jogo)
		_tocar(jogo, "voltar")
		return true
	return false


func _comandos_controles(apertos: Dictionary, jogo: Node) -> bool:
	var quantidade_acoes: int = jogo.ACOES_REMAPEAVEIS.size()
	var total := quantidade_acoes + 2  # ações + Restaurar padrão + Voltar
	if apertos.get("cima", false):
		_selecao = posmod(_selecao - 1, total)
		_tocar(jogo, "mover")
	elif apertos.get("baixo", false):
		_selecao = posmod(_selecao + 1, total)
		_tocar(jogo, "mover")
	elif apertos.get("confirmar", false):
		if _selecao < quantidade_acoes:
			_esperando_entrada = true
			jogo.capturando_entrada = true
			_tocar(jogo, "ajuste")
		elif _selecao == quantidade_acoes:
			jogo.restaurar_controles_padrao()
			_tempo_aviso_padrao = 1.6
			_tocar(jogo, "ajuste")
		else:
			pagina = Pagina.PRINCIPAL
			_selecao = LINHA_CONTROLES
			_tocar(jogo, "voltar")
	elif apertos.get("voltar", false):
		pagina = Pagina.PRINCIPAL
		_selecao = LINHA_CONTROLES
		_tocar(jogo, "voltar")
	return false


## Suporte opcional a clique do mouse nas linhas do painel (desktop)
func tratar_mouse(evento: InputEvent, jogo: Node) -> bool:
	if not aberto or _esperando_entrada or _tempo_bloqueio > 0.0:
		return false
	if evento is InputEventMouseMotion:
		var indice_alvo := _indice_sob_mouse(evento.position, jogo)
		if indice_alvo >= 0 and indice_alvo != _selecao:
			_selecao = indice_alvo
			_tocar(jogo, "mover")
			return true
	elif (
		evento is InputEventMouseButton
		and evento.pressed
		and evento.button_index == MOUSE_BUTTON_LEFT
	):
		var indice_clicado := _indice_sob_mouse(evento.position, jogo)
		if indice_clicado < 0:
			return false
		_selecao = indice_clicado
		if pagina == Pagina.PRINCIPAL and indice_clicado == 0:
			# Clique direto na barra de volume ajusta o nível
			var x_barra := RETANGULO_PRINCIPAL.position.x + 178.0
			if evento.position.x >= x_barra - 4.0 and evento.position.x <= x_barra + 64.0:
				var passos := clampi(
					int(ceilf((evento.position.x - x_barra) / 6.0)), 0, jogo.VOLUME_PASSOS_MAXIMO
				)
				jogo.definir_volume_passos(passos)
				_tocar(jogo, "ajuste")
				return true
		processar_comandos({"confirmar": true}, jogo)
		return true
	return false


func _indice_sob_mouse(posicao: Vector2, jogo: Node) -> int:
	if pagina == Pagina.PRINCIPAL:
		for indice in LINHA_VOLTAR + 1:
			var linha := _retangulo_linha_principal(indice)
			if linha.has_point(posicao):
				return indice
	else:
		var total: int = jogo.ACOES_REMAPEAVEIS.size() + 2
		for indice in total:
			var linha := _retangulo_linha_controles(indice, jogo.ACOES_REMAPEAVEIS.size())
			if linha.has_point(posicao):
				return indice
	return -1


func _retangulo_linha_principal(indice: int) -> Rect2:
	var caixa := RETANGULO_PRINCIPAL
	var y_base := caixa.position.y + 40.0
	var extra := 8.0 if indice == LINHA_VOLTAR else 0.0
	return Rect2(caixa.position.x + 12.0, y_base + indice * 24.0 + extra, caixa.size.x - 24.0, 21.0)


## Escolha de letras atual; no automático, mostra também a família detectada que está valendo
static func nome_rotulos(jogo: Node, item: CanvasItem) -> String:
	var escolha: int = jogo.rotulos_escolhidos
	if escolha >= 0:
		return NOMES_ROTULOS[escolha]
	return item.tr("AUTO") + " (" + NOMES_ROTULOS[jogo.familia_controle] + ")"


func _retangulo_linha_controles(indice: int, quantidade_acoes: int) -> Rect2:
	var caixa := RETANGULO_CONTROLES
	var y_base := caixa.position.y + 48.0
	if indice < quantidade_acoes:
		return Rect2(caixa.position.x + 12.0, y_base + indice * 21.0, caixa.size.x - 24.0, 19.0)
	var indice_rodape := indice - quantidade_acoes
	return Rect2(
		caixa.position.x + 12.0,
		y_base + quantidade_acoes * 21.0 + 10.0 + indice_rodape * 21.0,
		caixa.size.x - 24.0,
		19.0
	)


func desenhar(item: CanvasItem, jogo: Node) -> void:
	if not aberto:
		return
	item.draw_rect(Rect2(0, 0, 480, 270), Color(Paleta.INTERFACE_SOMBRA, 0.66))
	if pagina == Pagina.PRINCIPAL:
		_desenhar_principal(item, jogo)
	else:
		_desenhar_controles(item, jogo)


func _desenhar_principal(item: CanvasItem, jogo: Node) -> void:
	var caixa := RETANGULO_PRINCIPAL
	EstiloInterface.desenhar_painel(
		item, caixa, Paleta.INTERFACE_FUNDO, Paleta.INTERFACE_BORDA, Paleta.SLIME_COR, true
	)

	# Cabeçalho
	EstiloInterface.desenhar_icone(
		item,
		"ajustes",
		Vector2(caixa.position.x + 14.0, caixa.position.y + 13.0),
		Paleta.SLIME_LUZ,
		Paleta.INTERFACE_SOMBRA
	)
	FontePixel.desenhar(
		item,
		item.tr("OPÇÕES"),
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

	var volume: int = jogo.obter_volume_passos()
	var tela_cheia: bool = jogo.esta_tela_cheia()
	var nome_idioma := (
		"ENGLISH" if TranslationServer.get_locale().begins_with("en") else "PORTUGUÊS"
	)

	var linhas := [
		["mudo" if volume <= 0 else "som", item.tr("VOLUME")],
		["tela_cheia", item.tr("TELA CHEIA")],
		["idioma", item.tr("IDIOMA")],
		["botoes", item.tr("LETRAS DO CONTROLE")],
		["controle", item.tr("CONTROLES")],
		["voltar", item.tr("VOLTAR")],
	]

	for indice in linhas.size():
		var selecionada := indice == _selecao
		var retangulo := _retangulo_linha_principal(indice)
		if indice == LINHA_VOLTAR:
			EstiloInterface.desenhar_divisor(
				item, caixa.position.x + 16.0, retangulo.position.y - 5.0, caixa.size.x - 32.0
			)
		EstiloInterface.desenhar_linha_opcao(item, retangulo, selecionada)

		var cor_texto := Paleta.INTERFACE_TEXTO if selecionada else Paleta.INTERFACE_TEXTO_SUAVE
		var cor_icone := Paleta.SLIME_LUZ if selecionada else Paleta.INTERFACE_TEXTO_APAGADO
		var y_texto := retangulo.position.y + 8.0
		EstiloInterface.desenhar_icone(
			item,
			linhas[indice][0],
			Vector2(retangulo.position.x + 8.0, y_texto),
			cor_icone,
			Paleta.INTERFACE_SOMBRA
		)
		FontePixel.desenhar(
			item, linhas[indice][1], Vector2(retangulo.position.x + 20.0, y_texto), cor_texto
		)

		match indice:
			0:
				EstiloInterface.desenhar_barra_volume(
					item,
					Vector2(caixa.position.x + 178.0, retangulo.position.y + 7.0),
					volume,
					jogo.VOLUME_PASSOS_MAXIMO,
					selecionada
				)
			1:
				var texto_estado := item.tr("LIGADO") if tela_cheia else item.tr("DESLIGADO")
				EstiloInterface.desenhar_interruptor(
					item,
					Vector2(caixa.position.x + 188.0, retangulo.position.y + 6.0),
					tela_cheia,
					texto_estado,
					selecionada
				)
			2:
				var rotulo_idioma := "< " + nome_idioma + " >" if selecionada else nome_idioma
				FontePixel.desenhar(
					item,
					rotulo_idioma,
					Vector2(caixa.position.x + 150.0, y_texto),
					Paleta.OURO_LUZ if selecionada else Paleta.INTERFACE_TEXTO_SUAVE,
					1,
					HORIZONTAL_ALIGNMENT_RIGHT,
					124.0
				)
			LINHA_LETRAS:
				var nome_letras := nome_rotulos(jogo, item)
				FontePixel.desenhar(
					item,
					"< " + nome_letras + " >" if selecionada else nome_letras,
					Vector2(caixa.position.x + 150.0, y_texto),
					Paleta.OURO_LUZ if selecionada else Paleta.INTERFACE_TEXTO_SUAVE,
					1,
					HORIZONTAL_ALIGNMENT_RIGHT,
					124.0
				)
			LINHA_CONTROLES:
				FontePixel.desenhar(
					item,
					item.tr("TROCAR BOTÕES") + " >",
					Vector2(caixa.position.x + 140.0, y_texto),
					Paleta.SLIME_LUZ if selecionada else Paleta.INTERFACE_TEXTO_APAGADO,
					1,
					HORIZONTAL_ALIGNMENT_RIGHT,
					134.0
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


func _desenhar_controles(item: CanvasItem, jogo: Node) -> void:
	var caixa := RETANGULO_CONTROLES
	EstiloInterface.desenhar_painel(
		item, caixa, Paleta.INTERFACE_FUNDO, Paleta.INTERFACE_BORDA, Paleta.SLIME_COR, true
	)

	# Cabeçalho
	EstiloInterface.desenhar_icone(
		item,
		"controle",
		Vector2(caixa.position.x + 14.0, caixa.position.y + 13.0),
		Paleta.SLIME_LUZ,
		Paleta.INTERFACE_SOMBRA
	)
	FontePixel.desenhar(
		item,
		item.tr("CONTROLES"),
		Vector2(caixa.position.x + 26.0, caixa.position.y + 13.0),
		Paleta.INTERFACE_TEXTO,
		1,
		HORIZONTAL_ALIGNMENT_LEFT,
		0.0,
		Paleta.INTERFACE_SOMBRA
	)
	if _tempo_aviso_padrao > 0.0:
		FontePixel.desenhar(
			item,
			item.tr("PADRÃO RESTAURADO!"),
			Vector2(caixa.position.x + 120.0, caixa.position.y + 13.0),
			Paleta.GRAMA_TOPO,
			1,
			HORIZONTAL_ALIGNMENT_RIGHT,
			caixa.size.x - 134.0
		)
	EstiloInterface.desenhar_divisor(
		item, caixa.position.x + 12.0, caixa.position.y + 28.0, caixa.size.x - 24.0
	)

	# Títulos das colunas
	FontePixel.desenhar(
		item,
		item.tr("AÇÃO"),
		Vector2(caixa.position.x + 20.0, caixa.position.y + 35.0),
		Paleta.INTERFACE_TEXTO_APAGADO
	)
	FontePixel.desenhar(
		item,
		item.tr("TECLADO"),
		Vector2(caixa.position.x + 178.0, caixa.position.y + 35.0),
		Paleta.INTERFACE_TEXTO_APAGADO,
		1,
		HORIZONTAL_ALIGNMENT_CENTER,
		72.0
	)
	FontePixel.desenhar(
		item,
		item.tr("CONTROLE"),
		Vector2(caixa.position.x + 258.0, caixa.position.y + 35.0),
		Paleta.INTERFACE_TEXTO_APAGADO,
		1,
		HORIZONTAL_ALIGNMENT_CENTER,
		72.0
	)

	var quantidade_acoes: int = jogo.ACOES_REMAPEAVEIS.size()
	for indice in quantidade_acoes:
		var entrada: Array = jogo.ACOES_REMAPEAVEIS[indice]
		var nome_acao: String = entrada[0]
		var rotulo_acao: String = item.tr(entrada[1])
		var selecionada := indice == _selecao
		var capturando_esta := selecionada and _esperando_entrada
		var retangulo := _retangulo_linha_controles(indice, quantidade_acoes)
		EstiloInterface.desenhar_linha_opcao(item, retangulo, selecionada, capturando_esta)

		var y_texto := retangulo.position.y + 6.0
		FontePixel.desenhar(
			item,
			rotulo_acao,
			Vector2(retangulo.position.x + 8.0, y_texto),
			Paleta.INTERFACE_TEXTO if selecionada else Paleta.INTERFACE_TEXTO_SUAVE
		)

		if capturando_esta:
			var pisca := int(_tempo * 6.0) % 2 == 0
			FontePixel.desenhar(
				item,
				item.tr("APERTE TECLA OU BOTÃO..."),
				Vector2(caixa.position.x + 162.0, y_texto),
				Paleta.OURO_LUZ if pisca else Paleta.INTERFACE_TEXTO,
				1,
				HORIZONTAL_ALIGNMENT_CENTER,
				172.0
			)
		else:
			var texto_tecla: String = jogo.rotulo_tecla_acao(nome_acao)
			var texto_controle: String = jogo.rotulo_controle_acao(nome_acao)
			var largura_tecla := maxf(34.0, float(FontePixel.largura_linha(texto_tecla)) + 8.0)
			var largura_controle := maxf(
				34.0, float(FontePixel.largura_linha(texto_controle)) + 8.0
			)
			EstiloInterface.desenhar_tecla(
				item,
				texto_tecla,
				Vector2(caixa.position.x + 214.0 - largura_tecla * 0.5, retangulo.position.y + 3.0),
				34.0,
				selecionada,
				false
			)
			EstiloInterface.desenhar_tecla(
				item,
				texto_controle,
				Vector2(
					caixa.position.x + 294.0 - largura_controle * 0.5, retangulo.position.y + 3.0
				),
				34.0,
				selecionada,
				true
			)

	# Divisor + Restaurar padrão + Voltar
	var linha_restaurar := _retangulo_linha_controles(quantidade_acoes, quantidade_acoes)
	EstiloInterface.desenhar_divisor(
		item, caixa.position.x + 16.0, linha_restaurar.position.y - 5.0, caixa.size.x - 32.0
	)

	var restaurar_selecionado := _selecao == quantidade_acoes
	EstiloInterface.desenhar_linha_opcao(item, linha_restaurar, restaurar_selecionado)
	EstiloInterface.desenhar_icone(
		item,
		"restaurar",
		Vector2(linha_restaurar.position.x + 8.0, linha_restaurar.position.y + 6.0),
		Paleta.OURO_LUZ if restaurar_selecionado else Paleta.INTERFACE_TEXTO_APAGADO
	)
	FontePixel.desenhar(
		item,
		item.tr("RESTAURAR PADRÃO"),
		Vector2(linha_restaurar.position.x + 20.0, linha_restaurar.position.y + 6.0),
		Paleta.INTERFACE_TEXTO if restaurar_selecionado else Paleta.INTERFACE_TEXTO_SUAVE
	)

	var linha_voltar := _retangulo_linha_controles(quantidade_acoes + 1, quantidade_acoes)
	var voltar_selecionado := _selecao == quantidade_acoes + 1
	EstiloInterface.desenhar_linha_opcao(item, linha_voltar, voltar_selecionado)
	EstiloInterface.desenhar_icone(
		item,
		"voltar",
		Vector2(linha_voltar.position.x + 8.0, linha_voltar.position.y + 6.0),
		Paleta.SLIME_LUZ if voltar_selecionado else Paleta.INTERFACE_TEXTO_APAGADO
	)
	FontePixel.desenhar(
		item,
		item.tr("VOLTAR"),
		Vector2(linha_voltar.position.x + 20.0, linha_voltar.position.y + 6.0),
		Paleta.INTERFACE_TEXTO if voltar_selecionado else Paleta.INTERFACE_TEXTO_SUAVE
	)

	# Nota discreta de movimento na base do painel
	FontePixel.desenhar(
		item,
		item.tr("MOVER") + ": " + EstiloInterface.rotulo_dica(item, "mover"),
		Vector2(caixa.position.x, caixa.end.y - 12.0),
		Paleta.INTERFACE_TEXTO_APAGADO,
		1,
		HORIZONTAL_ALIGNMENT_CENTER,
		caixa.size.x
	)

	if _esperando_entrada:
		EstiloInterface.desenhar_rodape(
			item, [[EstiloInterface.rotulo_dica(item, "cancelar_captura"), item.tr("CANCELAR")]]
		)
	else:
		(
			EstiloInterface
			. desenhar_rodape(
				item,
				[
					[EstiloInterface.rotulo_dica(item, "confirmar"), item.tr("TROCAR")],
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
