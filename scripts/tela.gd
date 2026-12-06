extends Node2D
## Menu inicial e tela final (480x270): paisagem calma do Matagal (sem gameplay),
## logo em pixel art, slime descansando na grama e cartões limpos para Jogar,
## Conquistas e Opções (volume, tela cheia, idioma e troca de botões).

const BOTOES_INICIO := 3  ## Começar (abre a lista de fases), Conquistas, Opções
## Tela final: caixa do resumo e o endereço do código (o jogo é aberto para quem quiser continuar)
const RETANGULO_FIM := Rect2(28.0, 6.0, 424.0, 222.0)
const ENDERECO_CODIGO := "GITHUB.COM/LOVELEX/SLIME-ADVENTURE"
const ENDERECO_ITCH := "LOVELEX.ITCH.IO"
## Links da tela final (selecionáveis com controle e clicáveis): índices depois dos 3 botões
const LINK_CODIGO := 3
const LINK_ITCH := 4
const LINKS := {
	LINK_CODIGO: "https://github.com/Lovelex/slime-adventure", LINK_ITCH: "https://lovelex.itch.io/"
}
const ACOES_NAVEGACAO := ["cima", "baixo", "esquerda", "direita", "confirmar", "voltar_menu"]

const FLORES := [
	Vector3i(48, 224, 0),
	Vector3i(118, 226, 1),
	Vector3i(214, 225, 2),
	Vector3i(274, 221, 0),
	Vector3i(422, 217, 1),
	Vector3i(454, 221, 2),
]

const PARTICULAS_SOL := [
	Vector3(64, 58, 0.35),
	Vector3(172, 92, 0.25),
	Vector3(286, 48, 0.42),
	Vector3(356, 126, 0.30),
	Vector3(418, 74, 0.38),
	Vector3(244, 152, 0.28),
]

@export_multiline var titulo := "SLIME ADVENTURE"
@export_multiline var subtitulo := "THE LAST PIXEL"
@export var fase_seguinte := 0
@export var mostrar_pixels_perdidos := false  ## verdadeiro na tela final (cenas/fim.tscn)

var _tempo := 0.0
var _textura_slime: Texture2D
var _textura_olhos: Texture2D
var _selecao := 0
var _apertos := {}
var _segurando := {}

var _painel_opcoes := PainelOpcoes.new()
var _painel_conquistas := PainelConquistas.new()
var _painel_fases := PainelFases.new()
var _painel_debug := PainelDebug.new()

var _pixels_perdidos := Vector2i.ZERO
var _conquistas_contagem := Vector2i.ZERO
var _ouros := 0
var _total_fases := 0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_textura_olhos = load("res://arte/olhos.png")
	var fundo := Fundo.new()
	add_child(fundo)
	_atualizar_resumo()
	# Evita disparar uma ação se alguma tecla ainda estava pressionada ao entrar na cena
	for acao: String in ACOES_NAVEGACAO:
		_segurando[acao] = Input.is_action_pressed(acao)


func _atualizar_resumo() -> void:
	# A slime do menu acompanha a Slime Real (pode ter
	# sido ligada/desligada no painel de conquistas)
	_textura_slime = SlimeReal.textura(load("res://arte/slime.png"))
	var jogo := get_node_or_null("/root/Jogo")
	if jogo == null:
		return
	if jogo.abrir_agradecimentos_pendentes(scene_file_path):
		return
	_conquistas_contagem = jogo.contar_conquistas()
	_pixels_perdidos = jogo.contar_pixels_perdidos()
	_ouros = jogo.contar_ouros()
	_total_fases = jogo.fases.size()


func _input(evento: InputEvent) -> void:
	var jogo := get_node_or_null("/root/Jogo")
	if _painel_opcoes.aberto:
		if _painel_opcoes.tratar_evento_bruto(evento, jogo):
			get_viewport().set_input_as_handled()
			return
		if _painel_opcoes.tratar_mouse(evento, jogo):
			get_viewport().set_input_as_handled()
			return
		return
	if _painel_conquistas.aberto:
		if _painel_conquistas.tratar_mouse(evento, jogo):
			get_viewport().set_input_as_handled()
			return
		return
	if _painel_fases.aberto:
		if _painel_fases.tratar_mouse(evento, jogo):
			get_viewport().set_input_as_handled()
		return
	if _painel_debug.aberto:
		if _painel_debug.tratar_mouse(evento, jogo):
			get_viewport().set_input_as_handled()
		return
	if evento is InputEventMouseMotion:
		var indice_alvo := _indice_botao_sob_mouse(evento.position)
		if indice_alvo >= 0 and indice_alvo != _selecao:
			_selecao = indice_alvo
			if jogo and jogo.som_interface:
				jogo.som_interface.tocar_mover()
	elif (
		evento is InputEventMouseButton
		and evento.pressed
		and evento.button_index == MOUSE_BUTTON_LEFT
	):
		var indice_clicado := _indice_botao_sob_mouse(evento.position)
		if indice_clicado >= 0:
			_selecao = indice_clicado
			_executar_opcao_menu()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_tempo += delta
	_painel_opcoes.atualizar(delta)
	_painel_conquistas.atualizar(delta)
	_painel_fases.atualizar(delta)

	for acao: String in ACOES_NAVEGACAO:
		var agora := Input.is_action_pressed(acao)
		_apertos[acao] = agora and not _segurando.get(acao, false)
		_segurando[acao] = agora

	var comandos := {
		"cima": _apertos.get("cima", false),
		"baixo": _apertos.get("baixo", false),
		"esquerda": _apertos.get("esquerda", false),
		"direita": _apertos.get("direita", false),
		"confirmar": _apertos.get("confirmar", false),
		"voltar": _apertos.get("voltar_menu", false),
	}

	var jogo := get_node_or_null("/root/Jogo")
	if _painel_opcoes.aberto:
		_painel_opcoes.processar_comandos(comandos, jogo)
	elif _painel_conquistas.aberto:
		if _painel_conquistas.processar_comandos(comandos, jogo):
			_atualizar_resumo()
	elif _painel_fases.aberto:
		_painel_fases.processar_comandos(comandos, jogo)
	elif _painel_debug.aberto:
		_painel_debug.processar_comandos(comandos, jogo)
	else:
		_processar_menu_principal(comandos, jogo)

	queue_redraw()


func _processar_menu_principal(comandos: Dictionary, jogo: Node) -> void:
	if mostrar_pixels_perdidos:
		# Duas linhas: os links (GitHub, itch.io) em cima e os 3 botões embaixo
		var anterior := _selecao
		var nos_links := _selecao >= LINK_CODIGO
		if comandos["esquerda"]:
			_selecao = (
				(LINK_CODIGO if _selecao == LINK_ITCH else _selecao)
				if nos_links
				else maxi(0, _selecao - 1)
			)
		elif comandos["direita"]:
			_selecao = (
				(LINK_ITCH if _selecao == LINK_CODIGO else _selecao)
				if nos_links
				else mini(2, _selecao + 1)
			)
		elif comandos["cima"] and not nos_links:
			_selecao = LINK_CODIGO if _selecao == 0 else LINK_ITCH
		elif comandos["baixo"] and nos_links:
			_selecao = 0 if _selecao == LINK_CODIGO else 2
		elif comandos["confirmar"]:
			_executar_opcao_menu()
		if _selecao != anterior and jogo and jogo.som_interface:
			jogo.som_interface.tocar_mover()
	else:
		var quantidade_botoes := _quantidade_botoes_inicio(jogo)
		if _selecao >= quantidade_botoes:
			_selecao = 0
		if comandos["cima"]:
			_selecao = posmod(_selecao - 1, quantidade_botoes)
			if jogo and jogo.som_interface:
				jogo.som_interface.tocar_mover()
		elif comandos["baixo"]:
			_selecao = posmod(_selecao + 1, quantidade_botoes)
			if jogo and jogo.som_interface:
				jogo.som_interface.tocar_mover()
		elif comandos["confirmar"]:
			_executar_opcao_menu()


func _quantidade_botoes_inicio(jogo: Node) -> int:
	return BOTOES_INICIO + (1 if jogo != null and jogo.debug_disponivel() else 0)


func _executar_opcao_menu() -> void:
	var jogo := get_node_or_null("/root/Jogo")
	if jogo == null:
		return
	if mostrar_pixels_perdidos:
		match _selecao:
			LINK_CODIGO, LINK_ITCH:
				if jogo.som_interface:
					jogo.som_interface.tocar_confirmar()
				OS.shell_open(LINKS[_selecao])
			0:
				if jogo.som_interface:
					jogo.som_interface.tocar_confirmar()
				jogo.ir_para(fase_seguinte)
			1:
				if jogo.som_interface:
					jogo.som_interface.tocar_confirmar()
				_painel_conquistas.abrir(jogo)
			2:
				if jogo.som_interface:
					jogo.som_interface.tocar_voltar()
				get_tree().change_scene_to_file.call_deferred("res://cenas/inicio.tscn")
	else:
		match _selecao:
			0:
				if jogo.som_interface:
					jogo.som_interface.tocar_confirmar()
				_painel_fases.abrir(jogo)
			1:
				if jogo.som_interface:
					jogo.som_interface.tocar_confirmar()
				_painel_conquistas.abrir(jogo)
			2:
				if jogo.som_interface:
					jogo.som_interface.tocar_confirmar()
				_painel_opcoes.abrir()
			3:
				if jogo.debug_disponivel():
					if jogo.som_interface:
						jogo.som_interface.tocar_confirmar()
					_painel_debug.abrir()


func _retangulo_botao_inicio(indice: int) -> Rect2:
	return Rect2(34.0, 114.0 + float(indice) * 30.0, 174.0, 24.0)


## Área do link na tela final (o texto com 2 px de folga)
func _retangulo_link(link: int) -> Rect2:
	var y := RETANGULO_FIM.position.y + 162.0
	var largura_total := float(FontePixel.largura_linha(ENDERECO_CODIGO + "   " + ENDERECO_ITCH))
	var x := RETANGULO_FIM.position.x + floorf((RETANGULO_FIM.size.x - largura_total) * 0.5)
	if link == LINK_ITCH:
		x += float(FontePixel.largura_linha(ENDERECO_CODIGO + "   "))
		return Rect2(x - 3.0, y - 3.0, float(FontePixel.largura_linha(ENDERECO_ITCH)) + 6.0, 13.0)
	return Rect2(x - 3.0, y - 3.0, float(FontePixel.largura_linha(ENDERECO_CODIGO)) + 6.0, 13.0)


func _retangulo_botao_fim(indice: int) -> Rect2:
	return Rect2(
		RETANGULO_FIM.position.x + 30.0 + float(indice) * 124.0,
		RETANGULO_FIM.end.y - 34.0,
		116.0,
		24.0
	)


func _indice_botao_sob_mouse(posicao: Vector2) -> int:
	var jogo := get_node_or_null("/root/Jogo")
	if mostrar_pixels_perdidos:
		for link: int in LINKS:
			if _retangulo_link(link).has_point(posicao):
				return link
	var quantidade := 3 if mostrar_pixels_perdidos else _quantidade_botoes_inicio(jogo)
	for indice in quantidade:
		var retangulo := (
			_retangulo_botao_fim(indice)
			if mostrar_pixels_perdidos
			else _retangulo_botao_inicio(indice)
		)
		if retangulo.has_point(posicao):
			return indice
	return -1


func _draw() -> void:
	_desenhar_cenario_calmo()

	if mostrar_pixels_perdidos:
		_desenhar_tela_final()
	else:
		_desenhar_menu_inicial()

	var jogo := get_node_or_null("/root/Jogo")
	if _painel_conquistas.aberto:
		_painel_conquistas.desenhar(self)
	elif _painel_fases.aberto:
		_painel_fases.desenhar(self)
	elif _painel_opcoes.aberto:
		_painel_opcoes.desenhar(self, jogo)
	elif _painel_debug.aberto:
		_painel_debug.desenhar(self, jogo)


## Cenário ilustrado fixo (sem gameplay rodando): piso de pedra do laboratório alquimista,
## faíscas mágicas lentas e a slime descansando sobre a poça de gosma brilhante com gotas.
func _desenhar_cenario_calmo() -> void:
	# Poeira mágica discreta flutuando no ar do laboratório
	for particula: Vector3 in PARTICULAS_SOL:
		var x_particula := fmod(particula.x + _tempo * (4.0 + particula.z * 8.0), 480.0)
		var y_particula := particula.y + sin(_tempo * 1.4 + particula.x * 0.1) * 3.0
		var cor_particula := (
			Paleta.LABORATORIO_MAGIA_LUZ if int(particula.x) % 2 == 0 else Paleta.OURO_LUZ
		)
		draw_rect(Rect2(roundf(x_particula), roundf(y_particula), 1, 1), Color(cor_particula, 0.72))

	# Piso de pedra do laboratório: mais baixo à esquerda (menu) e um degrau à direita (slime)
	for x in 480:
		var y_chao := _altura_chao(x)
		draw_rect(Rect2(x, y_chao, 1, 270 - y_chao), Paleta.TERRA_MEIO)
		var profundidade_sombra := y_chao + 20 + ((x * 3 + 7) % 4)
		if profundidade_sombra < 270:
			draw_rect(
				Rect2(x, profundidade_sombra, 1, 270 - profundidade_sombra), Paleta.TERRA_ESCURA
			)
		# Laje de pedra chanfrada no topo com juntas verticais irregulares
		var altura_laje := 4 + ((x / 6 + x / 13) % 2)
		var eh_junta := (x % 14 == 0) or (x % 23 == 7)
		draw_rect(Rect2(x, y_chao, 1, 1), Paleta.PEDRA_TOPO_CONTORNO)
		if eh_junta:
			draw_rect(Rect2(x, y_chao + 1, 1, altura_laje), Paleta.PEDRA_TOPO_CONTORNO)
			draw_rect(Rect2(x, y_chao + 1 + altura_laje, 1, 1), Paleta.PEDRA_TOPO_FUNDA)
		else:
			draw_rect(Rect2(x, y_chao + 1, 1, 1), Paleta.PEDRA_TOPO_LUZ)
			draw_rect(Rect2(x, y_chao + 2, 1, altura_laje - 2), Paleta.PEDRA_TOPO_MEIO)
			draw_rect(Rect2(x, y_chao + altura_laje, 1, 1), Paleta.PEDRA_TOPO_SOMBRA)
			draw_rect(Rect2(x, y_chao + altura_laje + 1, 1, 1), Paleta.PEDRA_TOPO_CONTORNO)
			draw_rect(Rect2(x, y_chao + altura_laje + 2, 1, 1), Paleta.PEDRA_TOPO_FUNDA)

	# Rastro de gosma alquímica brilhante com gotas escorrendo pela pedra atrás da slime
	var x_slime := 362 if not mostrar_pixels_perdidos else 442
	var y_slime_chao := _altura_chao(x_slime)
	var x_rastro_inicio := x_slime - (74 if not mostrar_pixels_perdidos else 44)
	for x_rastro in range(x_rastro_inicio, x_slime + 6):
		var y_local := _altura_chao(x_rastro)
		draw_rect(Rect2(x_rastro, y_local - 2, 1, 5), SlimeReal.cor(Paleta.RASTRO_CONTORNO))
		draw_rect(Rect2(x_rastro, y_local - 1, 1, 3), SlimeReal.cor(Paleta.RASTRO_ESCURO))
		draw_rect(Rect2(x_rastro, y_local - 1, 1, 2), SlimeReal.cor(Paleta.RASTRO_MEIO))
		draw_rect(Rect2(x_rastro, y_local - 1, 1, 1), SlimeReal.cor(Paleta.RASTRO_LUZ))
	for x_gota in range(x_rastro_inicio + 6, x_slime - 2, 14):
		var y_gota := _altura_chao(x_gota) + 1
		var altura_gota := 5 + ((x_gota * 7) % 6)
		draw_rect(Rect2(x_gota - 1, y_gota, 4, altura_gota), SlimeReal.cor(Paleta.RASTRO_CONTORNO))
		draw_rect(Rect2(x_gota, y_gota + altura_gota, 2, 1), SlimeReal.cor(Paleta.RASTRO_CONTORNO))
		draw_rect(Rect2(x_gota, y_gota, 2, altura_gota), SlimeReal.cor(Paleta.RASTRO_ESCURO))
		draw_rect(Rect2(x_gota, y_gota, 1, altura_gota - 1), SlimeReal.cor(Paleta.RASTRO_MEIO))
		draw_rect(Rect2(x_gota, y_gota + altura_gota - 2, 1, 1), SlimeReal.cor(Paleta.RASTRO_LUZ))
	var faixa_brilho := 58 if not mostrar_pixels_perdidos else 30
	var x_brilho := x_rastro_inicio + 6 + (int(_tempo * 12.0) % faixa_brilho)
	var y_brilho := _altura_chao(x_brilho)
	draw_rect(Rect2(x_brilho, y_brilho - 1, 5, 1), SlimeReal.cor(Paleta.RASTRO_BRILHO))

	# Slime parada na colina à direita: mesmo idle do jogo (Slime._pose_corpo e Slime._draw),
	# tamanho cheio, olhando para a direita (para onde andou deixando o rastro)
	if _textura_slime and _textura_olhos:
		var respirando := fmod(_tempo, 1.35) > 0.72
		var pose: int = Slime.Pose.IDLE_2 if respirando else Slime.Pose.IDLE_1
		var estagio_cheio := Slime.ESTAGIOS_TOTAL - 1
		var regiao := Rect2(
			pose * Slime.CELULA_SPRITE,
			estagio_cheio * Slime.CELULA_SPRITE,
			Slime.CELULA_SPRITE,
			Slime.CELULA_SPRITE
		)
		draw_texture_rect_region(
			_textura_slime,
			Rect2(x_slime - 14, y_slime_chao - 25, Slime.CELULA_SPRITE, Slime.CELULA_SPRITE),
			regiao
		)
		if SlimeReal.ativa:
			var topo := SlimeReal.topo_da_cabeca(regiao)
			SlimeReal.desenhar_coroa(
				self, Vector2(x_slime - 14 + topo.x, y_slime_chao - 25 + topo.y).round()
			)
		# Olhos como no jogo: centro 3 px acima do centro do corpo (6 px acima
		# do chão), 1 px para a frente, descendo 1 px junto na pose IDLE_2
		var piscando := fmod(_tempo, 3.4) > 3.29
		var indice_olho := 1 if piscando else (4 if mostrar_pixels_perdidos else 0)
		var centro_olhos := Vector2(x_slime + 1, y_slime_chao - 9 + (1 if respirando else 0))
		draw_texture_rect_region(
			_textura_olhos,
			Rect2(centro_olhos - Vector2(8, 5), Vector2(16, 10)),
			Rect2(indice_olho * 16, 0, 16, 10)
		)


func _altura_chao(x: int) -> int:
	if x < 244:
		return 226
	if x < 292:
		var passo := (x - 244) / 6
		return 226 - passo
	return 218


func _desenhar_menu_inicial() -> void:
	EstiloInterface.desenhar_logo(self, 34.0, 26.0, _tempo)

	var rotulos := [
		[tr("COMEÇAR JOGO"), "jogar", ""],
		[tr("CONQUISTAS"), "estrela", "%d/%d" % [_conquistas_contagem.x, _conquistas_contagem.y]],
		[tr("OPÇÕES"), "ajustes", ""],
	]
	var jogo := get_node_or_null("/root/Jogo")
	if jogo and jogo.debug_disponivel():
		var ativas: int = jogo.contar_opcoes_debug_ativas()
		rotulos.append(
			[
				tr("DEBUG"),
				"debug",
				"%d/%d" % [ativas, PainelDebug.OPCOES.size()] if ativas > 0 else ""
			]
		)
	for indice in rotulos.size():
		var retangulo := _retangulo_botao_inicio(indice)
		EstiloInterface.desenhar_botao(
			self,
			retangulo,
			rotulos[indice][0],
			indice == _selecao and not _algum_painel_aberto(),
			_tempo,
			rotulos[indice][1],
			rotulos[indice][2]
		)

	if not _algum_painel_aberto():
		(
			EstiloInterface
			. desenhar_rodape(
				self,
				[
					[EstiloInterface.rotulo_dica(self, "navegar"), tr("NAVEGAR")],
					[EstiloInterface.rotulo_dica(self, "confirmar"), tr("SELECIONAR")],
				]
			)
		)


func _algum_painel_aberto() -> bool:
	return (
		_painel_opcoes.aberto
		or _painel_conquistas.aberto
		or _painel_fases.aberto
		or _painel_debug.aberto
	)


func _desenhar_tela_final() -> void:
	var caixa := RETANGULO_FIM
	EstiloInterface.desenhar_painel(
		self, caixa, Paleta.INTERFACE_FUNDO, Paleta.INTERFACE_BORDA, Paleta.OURO_LUZ, true
	)

	# Agradecimento, a fuga e o selo da jam
	FontePixel.desenhar(
		self,
		tr(titulo),
		Vector2(caixa.position.x, caixa.position.y + 12.0),
		Paleta.SLIME_COR,
		2,
		HORIZONTAL_ALIGNMENT_CENTER,
		caixa.size.x,
		Paleta.SLIME_CONTORNO,
		true
	)
	FontePixel.desenhar(
		self,
		tr(subtitulo),
		Vector2(caixa.position.x, caixa.position.y + 32.0),
		Paleta.OURO_LUZ,
		1,
		HORIZONTAL_ALIGNMENT_CENTER,
		caixa.size.x
	)
	FontePixel.desenhar(
		self,
		tr("UM JOGO FEITO PARA A JAM THE LAST PIXEL"),
		Vector2(caixa.position.x, caixa.position.y + 44.0),
		Paleta.INTERFACE_TEXTO_SUAVE,
		1,
		HORIZONTAL_ALIGNMENT_CENTER,
		caixa.size.x
	)
	EstiloInterface.desenhar_divisor(
		self, caixa.position.x + 18.0, caixa.position.y + 56.0, caixa.size.x - 36.0
	)

	# 3 cartões de estatísticas da jornada
	var estatisticas := [
		[
			"pixel",
			tr("PIXELS DOURADOS"),
			"%d/%d" % [_pixels_perdidos.x, _pixels_perdidos.y],
			_pixels_perdidos.y > 0 and _pixels_perdidos.x == _pixels_perdidos.y
		],
		[
			"ouro",
			tr("OUROS"),
			"%d/%d" % [_ouros, _total_fases],
			_total_fases > 0 and _ouros == _total_fases
		],
		[
			"trofeu",
			tr("CONQUISTAS"),
			"%d/%d" % [_conquistas_contagem.x, _conquistas_contagem.y],
			_conquistas_contagem.y > 0 and _conquistas_contagem.x == _conquistas_contagem.y
		],
	]
	var largura_bloco := 122.0
	var espaco_blocos := 10.0
	var inicio_x := (
		caixa.position.x + floorf((caixa.size.x - largura_bloco * 3.0 - espaco_blocos * 2.0) * 0.5)
	)
	for indice in estatisticas.size():
		var dados: Array = estatisticas[indice]
		var completo: bool = dados[3]
		var bloco := Rect2(
			inicio_x + float(indice) * (largura_bloco + espaco_blocos),
			caixa.position.y + 62.0,
			largura_bloco,
			36.0
		)
		EstiloInterface.desenhar_rebaixado(
			self,
			bloco,
			Paleta.INTERFACE_CARTAO,
			Paleta.OURO_ESCURO if completo else Paleta.INTERFACE_BORDA
		)
		var centro_icone := Vector2(bloco.position.x + 16.0, bloco.position.y + 18.0)
		match dados[0]:
			"pixel":
				var cor_pixel: Color = PixelPerdido.CORES[
					int(_tempo * 5.0) % PixelPerdido.CORES.size()
				]
				draw_rect(
					Rect2(centro_icone - Vector2(3, 3), Vector2(7, 7)), Paleta.MEDALHA_CONTORNO
				)
				draw_rect(Rect2(centro_icone - Vector2(2, 2), Vector2(5, 5)), cor_pixel)
			"ouro":
				EstiloInterface.desenhar_medalha(self, centro_icone, Fase.Medalha.OURO, 5)
			"trofeu":
				Conquistas.desenhar_trofeu(self, centro_icone - Vector2(3.5, 4.0), true)
		FontePixel.desenhar(
			self,
			dados[2],
			Vector2(bloco.position.x + 28.0, bloco.position.y + 8.0),
			Paleta.OURO_LUZ if completo else Paleta.INTERFACE_TEXTO
		)
		FontePixel.desenhar(
			self,
			dados[1],
			Vector2(bloco.position.x + 28.0, bloco.position.y + 21.0),
			Paleta.INTERFACE_TEXTO_APAGADO
		)

	# Próximo passo: todas as conquistas liberam a slime dourada (ou ela já está liberada)
	var todas := _conquistas_contagem.y > 0 and _conquistas_contagem.x >= _conquistas_contagem.y
	var texto_desafio := (
		tr("SLIME DOURADA LIBERADA! LIGUE OU DESLIGUE EM CONQUISTAS.")
		if todas
		else tr("PRÓXIMO DESAFIO: TODAS AS CONQUISTAS LIBERAM A SLIME DOURADA!")
	)
	var largura_desafio := float(FontePixel.largura_linha(texto_desafio)) + 14.0
	var x_desafio := caixa.position.x + floorf((caixa.size.x - largura_desafio) * 0.5)
	SlimeReal.desenhar_coroa(self, Vector2(x_desafio + 4.0, caixa.position.y + 114.0))
	var brilho_desafio := 0.5 + 0.5 * sin(_tempo * 3.0)
	FontePixel.desenhar(
		self,
		texto_desafio,
		Vector2(x_desafio + 14.0, caixa.position.y + 107.0),
		Paleta.OURO_LUZ.lerp(Color.WHITE if not todas else Paleta.OURO_LUZ, brilho_desafio * 0.5)
	)
	EstiloInterface.desenhar_divisor(
		self, caixa.position.x + 18.0, caixa.position.y + 121.0, caixa.size.x - 36.0
	)

	# Código aberto: quem quiser pode continuar o projeto, só dando os créditos
	FontePixel.desenhar(
		self,
		tr(
			(
				"O JOGO É CÓDIGO ABERTO: FAÇA UM FORK E CONTINUE O PROJETO,\nÉ SÓ DAR OS "
				+ "CRÉDITOS. SIGA A LOVELEX IDEAS NO ITCH.IO\nPARA ACOMPANHAR OS PRÓXIMOS "
				+ "LANÇAMENTOS!"
			)
		),
		Vector2(caixa.position.x, caixa.position.y + 128.0),
		Paleta.INTERFACE_TEXTO_SUAVE,
		1,
		HORIZONTAL_ALIGNMENT_CENTER,
		caixa.size.x
	)
	# Links: selecionável com controle e clicável (abre o
	# navegador); selecionado ganha moldura e sublinhado
	for link: int in LINKS:
		var area := _retangulo_link(link)
		var selecionado := link == _selecao and not _painel_conquistas.aberto
		var cor_link := Paleta.SLIME_LUZ if link == LINK_CODIGO else Paleta.OURO_LUZ
		if selecionado:
			EstiloInterface.desenhar_rebaixado(
				self, area, Paleta.INTERFACE_SELECAO, Paleta.SLIME_COR
			)
			cor_link = Paleta.INTERFACE_TEXTO
		FontePixel.desenhar(
			self,
			ENDERECO_CODIGO if link == LINK_CODIGO else ENDERECO_ITCH,
			area.position + Vector2(3.0, 3.0),
			cor_link
		)
		if not selecionado:
			draw_rect(
				Rect2(area.position.x + 3.0, area.end.y - 2.0, area.size.x - 6.0, 1.0),
				Color(cor_link, 0.45)
			)

	# 3 botões limpos na base do resumo
	var opcoes_fim := [tr("JOGAR DE NOVO"), tr("CONQUISTAS"), tr("MENU INICIAL")]
	for indice in opcoes_fim.size():
		var retangulo := _retangulo_botao_fim(indice)
		var selecionado := indice == _selecao and not _painel_conquistas.aberto
		var cor_fundo := Paleta.INTERFACE_SELECAO if selecionado else Paleta.INTERFACE_CARTAO
		var cor_borda := Paleta.SLIME_COR if selecionado else Paleta.INTERFACE_BORDA
		EstiloInterface.desenhar_rebaixado(self, retangulo, cor_fundo, cor_borda)
		if selecionado:
			draw_rect(
				Rect2(retangulo.position.x + 2, retangulo.position.y + 1, retangulo.size.x - 4, 2),
				Paleta.SLIME_LUZ
			)
		FontePixel.desenhar(
			self,
			opcoes_fim[indice],
			Vector2(retangulo.position.x, retangulo.position.y + 9.0),
			Paleta.INTERFACE_TEXTO if selecionado else Paleta.INTERFACE_TEXTO_SUAVE,
			1,
			HORIZONTAL_ALIGNMENT_CENTER,
			retangulo.size.x
		)

	if not _painel_conquistas.aberto:
		(
			EstiloInterface
			. desenhar_rodape(
				self,
				[
					[EstiloInterface.rotulo_dica(self, "navegar"), tr("NAVEGAR")],
					[EstiloInterface.rotulo_dica(self, "confirmar"), tr("SELECIONAR")],
				]
			)
		)
