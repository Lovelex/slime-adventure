class_name Hud
extends CanvasLayer
## HUD limpo em pixel art (480x270):
##   - 2 ícones de mini-slime em pílula escura (vidas extras: a slime em jogo não conta; 2, 1, 0);
##   - Lupa 4x com moldura escura nítida quando a slime está chegando ao último pixel;
##   - Cronômetros (total da fase e run atual) e meta de medalha em barra compacta;
##   - Placa moderna de resultado na chegada com medalha e slot do Pixel Perdido;
##   - Menu de pausa (Start/Esc/P) com acesso direto
## a Opções (volume, tela cheia, idioma e controles).

const Ralo := preload("res://scripts/ralo.gd")  ## lâmpada da placa de conclusão
const LUPA_ZOOM := 4
const LUPA_TAMANHO := Vector2i(72, 56)
const LUPA_POSICAO := Vector2(480 - 72 - 10, 10)
const INICIO_VOO_PIXEL := 0.25  ## segundos até o Pixel Perdido sair voando para o slot
const DURACAO_VOO_PIXEL := 0.6
const ACOES_MENU := [
	"cima", "baixo", "esquerda", "direita", "pulo", "confirmar", "pausar", "voltar_menu"
]
## REINICIAR ÚLTIMO PONTO = o mesmo que o Select (gasta
## a run, rastro mantido); desabilitado na última vida
const OPCOES_PAUSA := [
	"CONTINUAR", "REINICIAR ÚLTIMO PONTO", "REINICIAR FASE", "OPÇÕES", "MENU INICIAL"
]
const OPCAO_PAUSA_ULTIMO_PONTO := 1
const INTERVALO_ENCHER_VIDAS := 0.18  ## s entre cada mini-slime enchendo depois da lavagem
const ESCALA_LAMPADA := 3  ## lâmpada do ralo no lugar da medalha na placa de conclusão
const ATRASO_DICA_REINICIAR := 0.5  ## s depois da passagem fechar, sugere reiniciar no rodapé

var fase: Fase
var pausado := false

var _tela: Node2D
var _flash := 0.0
var _tempo_titulo := 2.4
var _lupa: SubViewportContainer
var _lupa_camera: Camera2D
var _recorde := INF  # melhores tempos da fase (sem e com o Pixel Prismático), lidos ao pausar
var _recorde_com_pixel := INF
var _opcao := 0
# {medalha, tempo, opcoes: [[texto, acao]]} enquanto a tela de conclusão aparece
var _resultado := {}
var _opcao_fim := 0
var _tempo_trava_fim := 0.0
var _aviso := ""  # chave (PT) do texto grande no meio da tela (vidas restantes / última chance)
var _aviso_numero := 0
var _tempo_aviso := 0.0
var _tempo_enchendo_vidas := -1.0  # desde que a fase foi lavada; negativo = vidas paradas
var _apertos := {}  # ação -> apertou neste quadro (borda calculada pela própria HUD)
var _segurando := {}
# a lupa está mostrando o Pixel Perdido (e não o último pixel da slime)
var _lupa_no_pixel_perdido := false
# desde que a placa de conclusão apareceu (anima o Pixel Perdido indo para o slot)
var _tempo_resultado := 0.0
# luz aditiva da lâmpada da placa de conclusão (o halo soma no fundo escuro, como no ralo)
var _luz_resultado: Node2D
var _centro_lampada := Vector2.INF  # topo da lâmpada da placa; INF = placa fechada
var _painel_opcoes := PainelOpcoes.new()
var _painel_debug := PainelDebug.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # o menu de pausa precisa rodar com a árvore pausada
	_tela = Node2D.new()
	_tela.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tela.draw.connect(_desenhar)
	add_child(_tela)
	_luz_resultado = Node2D.new()
	var material_luz := CanvasItemMaterial.new()
	material_luz.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_luz_resultado.material = material_luz
	_luz_resultado.draw.connect(_desenhar_luz_resultado)
	add_child(_luz_resultado)
	_criar_lupa()


func _criar_lupa() -> void:
	_lupa = SubViewportContainer.new()
	_lupa.position = LUPA_POSICAO
	_lupa.size = LUPA_TAMANHO
	_lupa.visible = false
	_lupa.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var viewport_lupa := SubViewport.new()
	viewport_lupa.size = LUPA_TAMANHO
	viewport_lupa.world_2d = fase.get_viewport().world_2d
	viewport_lupa.canvas_item_default_texture_filter = (
		Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	)
	viewport_lupa.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_lupa_camera = Camera2D.new()
	_lupa_camera.zoom = Vector2(LUPA_ZOOM, LUPA_ZOOM)
	viewport_lupa.add_child(_lupa_camera)
	_lupa.add_child(viewport_lupa)
	add_child(_lupa)


func _input(evento: InputEvent) -> void:
	if not pausado:
		return
	var jogo := get_node_or_null("/root/Jogo")
	if _painel_opcoes.aberto:
		if _painel_opcoes.tratar_evento_bruto(evento, jogo):
			get_viewport().set_input_as_handled()
			return
		if _painel_opcoes.tratar_mouse(evento, jogo):
			get_viewport().set_input_as_handled()
	elif _painel_debug.aberto:
		if _painel_debug.tratar_mouse(evento, jogo):
			if jogo and jogo.debug_ativo():
				fase.usou_debug_na_fase = true
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	# Borda de aperto calculada aqui (independe da ordem dos nós e funciona com a árvore pausada)
	for acao: String in ACOES_MENU:
		var agora := Input.is_action_pressed(acao)
		_apertos[acao] = agora and not _segurando.get(acao, false)
		_segurando[acao] = agora
	_tempo_aviso = maxf(_tempo_aviso - delta, 0.0)
	if _tempo_enchendo_vidas >= 0.0:
		_tempo_enchendo_vidas += delta
		if _tempo_enchendo_vidas > INTERVALO_ENCHER_VIDAS * Fase.RUNS:
			_tempo_enchendo_vidas = -1.0
	_tempo_resultado += delta
	_painel_opcoes.atualizar(delta)
	_entrada_resultado(delta)
	_entrada_pausa()
	_flash = maxf(_flash - delta * 2.8, 0.0)
	if fase and fase.em_apresentacao():
		_tempo_titulo = maxf(_tempo_titulo, 1.4)
	else:
		_tempo_titulo = maxf(_tempo_titulo - delta, 0.0)
	var slime := fase.slime
	var mostrar_slime := (
		slime != null
		and is_instance_valid(slime)
		and (slime.quase_ultimo_pixel() or slime.motivo_fim == "massa")
	)
	# Perto do Pixel Perdido a lupa mostra ele (a não ser que a própria slime esteja no fim)
	var pixel_perdido := fase.pixel_perdido_perto()
	_lupa_no_pixel_perdido = not mostrar_slime and pixel_perdido != Vector2.INF
	_lupa.visible = (
		(mostrar_slime or _lupa_no_pixel_perdido) and not pausado and _resultado.is_empty()
	)
	if mostrar_slime:
		# Centro um pouco abaixo da slime: olhos inteiros em cima, o último pixel e o chão embaixo
		_lupa_camera.global_position = slime.global_position.round() + Vector2(0, 2)
	elif _lupa_no_pixel_perdido:
		_lupa_camera.global_position = pixel_perdido.round()
	_tela.queue_redraw()
	_luz_resultado.queue_redraw()


func piscar() -> void:
	_flash = 1.0


## estado_pixel: "nenhum" (fase sem Pixel Perdido), "vazio" (não tem), "ja_tinha" (de outra vez) ou
## "novo" (trouxe agora: voa de origem_pixel_na_tela até o slot) ou "escapou" (foi embora: não
## chegou a tempo; a placa mostra o prazo)
func mostrar_resultado(
	medalha: int,
	tempo: float,
	estado_pixel := "nenhum",
	origem_pixel_na_tela := Vector2.ZERO,
	com_debug := false
) -> void:
	# REINICIAR ÚLTIMO PONTO = o mesmo que o Select: gasta a run e volta com
	# a vida que sobrar (rastro mantido); na última vida fica desabilitado
	var opcoes := [
		["PRÓXIMA FASE", "proxima"],
		["REINICIAR ÚLTIMO PONTO", "run"],
		["REINICIAR FASE", "repetir"],
		["MENU INICIAL", "menu"]
	]
	if medalha > Fase.MEDALHA_PARA_PASSAR:
		opcoes = [
			["REINICIAR ÚLTIMO PONTO", "run"],
			["REINICIAR FASE", "repetir"],
			["MENU INICIAL", "menu"]
		]
	var desabilitadas: Array[bool] = []
	for opcao: Array in opcoes:
		desabilitadas.append(opcao[1] == "run" and _na_ultima_vida())
	_resultado = {
		"medalha": medalha,
		"tempo": tempo,
		"opcoes": opcoes,
		"desabilitadas": desabilitadas,
		"pixel_perdido": estado_pixel,
		"origem_pixel": origem_pixel_na_tela,
		"debug": com_debug
	}
	_tempo_resultado = 0.0
	_opcao_fim = _proxima_opcao(-1, 1, desabilitadas)
	_tempo_trava_fim = 0.5


func _entrada_resultado(delta: float) -> void:
	if _resultado.is_empty():
		return
	_tempo_trava_fim -= delta
	if _tempo_trava_fim > 0.0:
		return
	var jogo := get_node_or_null("/root/Jogo")
	var desabilitadas: Array[bool] = _resultado["desabilitadas"]
	if _apertou("cima") or _apertou("esquerda"):
		_opcao_fim = _proxima_opcao(_opcao_fim, -1, desabilitadas)
		_tocar_som(jogo, "mover")
	elif _apertou("baixo") or _apertou("direita"):
		_opcao_fim = _proxima_opcao(_opcao_fim, 1, desabilitadas)
		_tocar_som(jogo, "mover")
	elif _apertou("pulo") or _apertou("confirmar"):
		_tocar_som(jogo, "confirmar")
		fase.escolher_fim(_resultado["opcoes"][_opcao_fim][1])


## A passagem fechou há pelo menos ATRASO_DICA_REINICIAR e a slime segue viva na fase
func _sugerir_reinicio() -> bool:
	if not fase or not is_instance_valid(fase.slime) or fase.slime.chegou:
		return false
	if fase.slime.estado == Slime.Estado.MORTO or fase.medalha_atual() != Fase.Medalha.FECHADO:
		return false
	var fechou_em := fase.limite_medalha(Fase.Medalha.PRATA)
	return fase.tempo_run >= fechou_em + ATRASO_DICA_REINICIAR


func _na_ultima_vida() -> bool:
	var jogo := get_node_or_null("/root/Jogo")
	if jogo and jogo.debug_vidas_infinitas_ativas():
		return false
	return fase.run >= Fase.RUNS


## Próxima opção habilitada andando passo (+1/-1) a partir de atual, dando a volta na lista
static func _proxima_opcao(atual: int, passo: int, desabilitadas: Array[bool]) -> int:
	var indice := atual
	for tentativa in desabilitadas.size():
		indice = posmod(indice + passo, desabilitadas.size())
		if not desabilitadas[indice]:
			return indice
	return maxi(atual, 0)


func _opcoes_pausa_atuais() -> Array[String]:
	var lista: Array[String] = []
	for opcao: String in OPCOES_PAUSA:
		lista.append(opcao)
	var jogo := get_node_or_null("/root/Jogo")
	if jogo and jogo.debug_disponivel():
		lista.append("DEBUG")
	return lista


func _opcoes_pausa_desabilitadas() -> Array[bool]:
	var opcoes := _opcoes_pausa_atuais()
	var desabilitadas: Array[bool] = []
	for indice in opcoes.size():
		desabilitadas.append(indice == OPCAO_PAUSA_ULTIMO_PONTO and _na_ultima_vida())
	return desabilitadas


func mostrar_aviso(chave: String, numero: int, duracao: float) -> void:
	_aviso = chave
	_aviso_numero = numero
	_tempo_aviso = duracao


## Fase lavada (fim da 3ª run): as vidas da pílula enchem uma por vez
func encher_vidas() -> void:
	_tempo_enchendo_vidas = 0.0


func esconder_resultado() -> void:
	_resultado = {}


func _entrada_pausa() -> void:
	if not _resultado.is_empty():
		return
	var jogo := get_node_or_null("/root/Jogo")
	# Start (ou P) com o jogo pausado volta para o jogo de onde estiver (opções, debug), menos no
	# meio de uma troca de botão, em que Start cancela a captura. Esc é pausar e voltar ao mesmo
	# tempo: nos submenus ele volta uma etapa
	var so_pausar := _apertou("pausar") and not _apertou("voltar_menu")
	if pausado and so_pausar and not _painel_opcoes.esta_capturando():
		_retomar(jogo)
		return
	if pausado and _painel_opcoes.aberto:
		var comandos := {
			"cima": _apertou("cima"),
			"baixo": _apertou("baixo"),
			"esquerda": _apertou("esquerda"),
			"direita": _apertou("direita"),
			"confirmar": _apertou("confirmar"),
			"voltar": _apertou("voltar_menu"),
		}
		_painel_opcoes.processar_comandos(comandos, jogo)
		return
	if pausado and _painel_debug.aberto:
		var comandos_debug := {
			"cima": _apertou("cima"),
			"baixo": _apertou("baixo"),
			"esquerda": _apertou("esquerda"),
			"direita": _apertou("direita"),
			"confirmar": _apertou("confirmar"),
			"voltar": _apertou("voltar_menu"),
		}
		_painel_debug.processar_comandos(comandos_debug, jogo)
		if jogo and jogo.debug_ativo():
			fase.usou_debug_na_fase = true
		return

	if _apertou("pausar"):
		pausado = not pausado
		_opcao = 0
		if pausado:
			_ler_recordes(jogo)
		_painel_opcoes.fechar(jogo)
		_painel_debug.fechar()
		get_tree().paused = pausado
		_tocar_som(jogo, "confirmar" if pausado else "voltar")
		return
	if not pausado:
		return
	if _apertou("voltar_menu"):  # voltar no primeiro nível da pausa = voltar para o jogo
		_retomar(jogo)
		return
	var opcoes := _opcoes_pausa_atuais()
	if _apertou("cima"):
		_opcao = _proxima_opcao(_opcao, -1, _opcoes_pausa_desabilitadas())
		_tocar_som(jogo, "mover")
	elif _apertou("baixo"):
		_opcao = _proxima_opcao(_opcao, 1, _opcoes_pausa_desabilitadas())
		_tocar_som(jogo, "mover")
	elif _apertou("pulo") or _apertou("confirmar"):
		var escolhida := opcoes[_opcao]
		if escolhida == "OPÇÕES":
			_painel_opcoes.abrir()
			_tocar_som(jogo, "confirmar")
			return
		if escolhida == "DEBUG":
			_painel_debug.abrir()
			_tocar_som(jogo, "confirmar")
			return
		pausado = false
		get_tree().paused = false
		_tocar_som(jogo, "confirmar" if _opcao != 0 else "voltar")
		match escolhida:
			"REINICIAR ÚLTIMO PONTO":
				fase.reiniciar_run()
			"REINICIAR FASE":
				fase.reiniciar_fase()
			"MENU INICIAL":
				get_tree().change_scene_to_file.call_deferred("res://cenas/inicio.tscn")


func _retomar(jogo: Node) -> void:
	pausado = false
	_painel_opcoes.fechar(jogo)
	_painel_debug.fechar()
	get_tree().paused = false
	_tocar_som(jogo, "voltar")


func _desenhar() -> void:
	var jogo := get_node_or_null("/root/Jogo")
	var vidas_infinitas: bool = jogo != null and jogo.debug_vidas_infinitas_ativas()
	var relogio_trancado: bool = jogo != null and jogo.debug_relogio_trancado()
	var mostrar_etiqueta_debug: bool = (
		jogo != null and jogo.debug_disponivel() and (jogo.debug_ativo() or fase.usou_debug_na_fase)
	)

	# 1. Pílula das vidas extras no canto superior esquerdo: a slime em jogo não conta, então mostra
	# 2, 1 e 0 mini-slimes cheias (as gastas ficam só no contorno)
	var vidas_extras_maximas := Fase.RUNS - 1
	var caixa_vidas := Rect2(6, 5, 8 + vidas_extras_maximas * 12, 15)
	EstiloInterface.desenhar_painel(
		_tela,
		caixa_vidas,
		Paleta.INTERFACE_FUNDO,
		Paleta.OURO_ESCURO if vidas_infinitas else Paleta.INTERFACE_BORDA,
		Color(0, 0, 0, 0),
		true
	)
	var vidas_extras := vidas_extras_maximas if vidas_infinitas else (Fase.RUNS - fase.run)
	if _tempo_enchendo_vidas >= 0.0:
		vidas_extras = mini(vidas_extras, int(_tempo_enchendo_vidas / INTERVALO_ENCHER_VIDAS))
	for indice in vidas_extras_maximas:
		_desenhar_mini_slime(Vector2(11 + indice * 12, 9), indice < vidas_extras)

	if mostrar_etiqueta_debug:
		var texto_debug := tr("DEBUG")
		var largura_debug := float(FontePixel.largura_linha(texto_debug)) + 10.0
		var caixa_debug := Rect2(caixa_vidas.end.x + 4.0, 5.0, largura_debug, 15.0)
		EstiloInterface.desenhar_painel(
			_tela, caixa_debug, Paleta.INTERFACE_FUNDO, Paleta.OURO_ESCURO, Color(0, 0, 0, 0), true
		)
		FontePixel.desenhar(
			_tela,
			texto_debug,
			Vector2(caixa_debug.position.x, caixa_debug.position.y + 4.0),
			Paleta.OURO_LUZ,
			1,
			HORIZONTAL_ALIGNMENT_CENTER,
			caixa_debug.size.x
		)

	# Nome discreto da fase ao entrar (abaixo das vidas para nunca colidir com os cronômetros)
	if _tempo_titulo > 0.0 and not fase.nome_fase.is_empty():
		var texto_fase := fase.titulo()
		var largura_titulo := float(FontePixel.largura_linha(texto_fase)) + 12.0
		var caixa_titulo := Rect2(6, 23, largura_titulo, 15)
		EstiloInterface.desenhar_painel(
			_tela,
			caixa_titulo,
			Paleta.INTERFACE_FUNDO,
			Paleta.INTERFACE_BORDA,
			Color(0, 0, 0, 0),
			true
		)
		FontePixel.desenhar(
			_tela,
			texto_fase,
			Vector2(caixa_titulo.position.x + 6, caixa_titulo.position.y + 4),
			Paleta.INTERFACE_TEXTO
		)

	# 2. Barra compacta no topo central: o tempo da run em destaque (é ele que dá a medalha), o
	# total da fase miúdo ao lado (fonte mini) e a meta da medalha embaixo
	var medalha := fase.medalha_atual()
	var limite := fase.limite_medalha(medalha)
	var nome_medalha := tr(Fase.NOMES_MEDALHA[medalha])
	var meta: String = (
		nome_medalha if limite == INF else tr("%s ATÉ %s") % [nome_medalha, _formatar(limite)]
	)
	var texto_run := _formatar(fase.tempo_run)
	var texto_total := _formatar(fase.tempo_total)
	var extra_cadeado := 10.0 if relogio_trancado else 0.0
	var largura_run := float(FontePixel.largura_linha(texto_run, 2))
	var largura_total := float(
		maxi(FontePixel.largura_mini("TOTAL"), FontePixel.largura_mini(texto_total))
	)
	var largura_tempos := extra_cadeado + largura_run + 6.0 + largura_total
	var largura_meta := float(FontePixel.largura_linha(meta)) + 12.0
	var largura_topo := maxf(120.0, maxf(largura_tempos, largura_meta) + 16.0)
	var caixa_topo := Rect2(roundf(240.0 - largura_topo * 0.5), 4, roundf(largura_topo), 32)
	EstiloInterface.desenhar_painel(
		_tela,
		caixa_topo,
		Paleta.INTERFACE_FUNDO,
		Paleta.OURO_ESCURO if relogio_trancado else Paleta.INTERFACE_BORDA,
		Color(0, 0, 0, 0),
		true
	)

	var x_tempos := roundf(240.0 - largura_tempos * 0.5)
	if relogio_trancado:
		EstiloInterface.desenhar_icone(_tela, "cadeado", Vector2(x_tempos, 11), Paleta.OURO_LUZ)
		x_tempos += extra_cadeado
	FontePixel.desenhar(
		_tela, texto_run, Vector2(x_tempos, 7), Paleta.SLIME_LUZ, 2, HORIZONTAL_ALIGNMENT_LEFT
	)
	var x_total := x_tempos + largura_run + 6.0
	var cor_total := Paleta.OURO_LUZ if relogio_trancado else Paleta.INTERFACE_TEXTO_APAGADO
	FontePixel.desenhar_mini(_tela, "TOTAL", Vector2(x_total, 8), cor_total)
	FontePixel.desenhar_mini(_tela, texto_total, Vector2(x_total, 15), cor_total)

	var x_meta := roundf(240.0 - largura_meta * 0.5)
	EstiloInterface.desenhar_medalha(_tela, Vector2(x_meta + 3.0, 28.0), medalha, 3)
	FontePixel.desenhar(_tela, meta, Vector2(x_meta + 10.0, 25.0), Fase.cores_medalha(medalha)[0])

	# 3. Lupa 4x em moldura escura limpa
	if _lupa.visible:
		var retangulo := Rect2(LUPA_POSICAO, Vector2(LUPA_TAMANHO))
		var moldura := retangulo.grow(3)
		EstiloInterface.desenhar_painel(
			_tela,
			moldura,
			Paleta.INTERFACE_FUNDO,
			Paleta.SLIME_COR if not _lupa_no_pixel_perdido else Paleta.OURO_LUZ,
			Color(0, 0, 0, 0),
			true
		)
		var slime := fase.slime
		var rotulo := "1 PX!"
		if _lupa_no_pixel_perdido:
			rotulo = tr("PIXEL PRISMÁTICO")
		elif is_instance_valid(slime) and slime.motivo_fim != "massa" and slime.pixels() > 1:
			rotulo = "%d PX" % slime.pixels()
		var largura_rotulo := maxf(
			float(LUPA_TAMANHO.x) + 6.0, float(FontePixel.largura_linha(rotulo)) + 10.0
		)
		var caixa_rotulo := Rect2(
			roundf(LUPA_POSICAO.x + float(LUPA_TAMANHO.x) * 0.5 - largura_rotulo * 0.5),
			LUPA_POSICAO.y + LUPA_TAMANHO.y + 4,
			roundf(largura_rotulo),
			13
		)
		EstiloInterface.desenhar_rebaixado(
			_tela,
			caixa_rotulo,
			Paleta.INTERFACE_FUNDO,
			Paleta.SLIME_COR if not _lupa_no_pixel_perdido else Paleta.OURO_LUZ
		)
		FontePixel.desenhar(
			_tela,
			rotulo,
			Vector2(caixa_rotulo.position.x, caixa_rotulo.position.y + 3),
			Paleta.OURO_LUZ if _lupa_no_pixel_perdido else Paleta.SLIME_BRILHO,
			1,
			HORIZONTAL_ALIGNMENT_CENTER,
			caixa_rotulo.size.x
		)

	# 4. Aviso de vidas restantes / última chance em faixa central limpa
	if _tempo_aviso > 0.0 and not _aviso.is_empty():
		var piscando := _tempo_aviso > 1.5 and int(_tempo_aviso * 12.0) % 2 == 0
		if not piscando:
			var ultima := _aviso_numero == 0
			var texto_aviso := tr(_aviso) % _aviso_numero if "%d" in _aviso else tr(_aviso)
			var largura_faixa := float(FontePixel.largura_linha(texto_aviso, 2)) + 28.0
			var caixa_aviso := Rect2(
				roundf(240.0 - largura_faixa * 0.5), 112, roundf(largura_faixa), 26
			)
			EstiloInterface.desenhar_painel(
				_tela,
				caixa_aviso,
				Paleta.INTERFACE_FUNDO,
				Paleta.OURO_LUZ if ultima else Paleta.SLIME_COR,
				Paleta.OURO_LUZ if ultima else Paleta.SLIME_COR,
				true
			)
			FontePixel.desenhar(
				_tela,
				texto_aviso,
				Vector2(caixa_aviso.position.x, caixa_aviso.position.y + 6),
				Paleta.OURO_LUZ if ultima else Paleta.INTERFACE_TEXTO,
				2,
				HORIZONTAL_ALIGNMENT_CENTER,
				caixa_aviso.size.x,
				Paleta.INTERFACE_SOMBRA
			)

	if not _resultado.is_empty():
		_desenhar_resultado()
	elif fase and fase.em_apresentacao() and not pausado:
		(
			EstiloInterface
			. desenhar_rodape(
				_tela,
				[
					[EstiloInterface.rotulo_dica(_tela, "pulo"), tr("PULAR")],
				]
			)
		)
	elif not pausado and _sugerir_reinicio():
		# Passagem fechada: não dá mais para passar de fase nesta run, sugere reiniciar
		var acao_reinicio := tr("REINICIAR FASE") if _na_ultima_vida() else tr("REINICIAR RUN")
		EstiloInterface.desenhar_rodape(
			_tela, [[EstiloInterface.rotulo_dica(_tela, "reiniciar_run"), acao_reinicio]]
		)
	if pausado:
		_desenhar_pausa()

	if _flash > 0.0:
		_tela.draw_rect(Rect2(0, 0, 480, 270), Color(Paleta.PORTAL_NUCLEO, _flash * 0.20))


func _desenhar_mini_slime(posicao: Vector2, cheia: bool) -> void:
	const FORMA := [
		"..OOOO..",
		".OLLLLo.",
		"OLSMMMMO",
		"OMKWKWM0",
		"OMMMMMMO",
		".ODDDDO.",
	]
	for y in FORMA.size():
		var linha: String = FORMA[y]
		for x in linha.length():
			var caractere := linha[x]
			if caractere == ".":
				continue
			if not cheia:
				if (
					caractere == "O"
					or caractere == "o"
					or caractere == "0"
					or y == FORMA.size() - 1
				):
					_tela.draw_rect(
						Rect2(posicao.x + x, posicao.y + y, 1, 1), Paleta.INTERFACE_BORDA
					)
				continue
			var cor := Paleta.SLIME_COR
			match caractere:
				"O", "o", "0":
					cor = Paleta.SLIME_CONTORNO
				"L":
					cor = Paleta.SLIME_LUZ
				"S":
					cor = Paleta.SLIME_BRILHO
				"D":
					cor = Paleta.SLIME_SOMBRA
				"K":
					cor = Paleta.OLHO_CONTORNO
				"W":
					cor = Paleta.OLHO_BRANCO
			_tela.draw_rect(Rect2(posicao.x + x, posicao.y + y, 1, 1), cor)


static func _formatar(segundos: float) -> String:
	var centesimos := int(segundos * 100.0)
	return "%d:%02d.%02d" % [centesimos / 6000, (centesimos / 100) % 60, centesimos % 100]


## Vector2(desligado, cintilação) da lâmpada da placa desde que ela apareceu
func _estado_lampada() -> Vector2:
	var medalha: int = _resultado["medalha"]
	return Ralo.piscando(_tempo_resultado, medalha == Fase.Medalha.FECHADO)


## Halo aditivo da lâmpada da placa de conclusão (por cima do painel, como no ralo)
func _desenhar_luz_resultado() -> void:
	if _resultado.is_empty() or pausado or _centro_lampada == Vector2.INF:
		return
	var medalha: int = _resultado["medalha"]
	var estado := _estado_lampada()
	var luz := Ralo.cor_luz(medalha, _tempo_resultado, estado.x)
	var centro := _centro_lampada + Vector2(0.0, 6.0 * ESCALA_LAMPADA)
	var forca_luz := (1.0 - estado.x) * estado.y
	if forca_luz <= 0.0:
		var brilho_bloqueado := 0.10 + 0.08 * (0.5 + 0.5 * sin(_tempo_resultado * 2.0))
		Ralo.desenhar_halo(_luz_resultado, centro, Ralo.LUZ_BLOQUEADO, brilho_bloqueado, 5, 3)
		return
	var pulso := 0.5 + 0.5 * sin(_tempo_resultado * 5.0)
	var forca_halo := 0.55 + 0.25 * pulso
	Ralo.desenhar_halo(
		_luz_resultado, centro, luz * forca_luz, forca_halo, 10 + int(pulso), ESCALA_LAMPADA
	)


func _desenhar_resultado() -> void:
	var medalha: int = _resultado["medalha"]
	var cores := Fase.cores_medalha(medalha)
	_tela.draw_rect(Rect2(0, 0, 480, 270), Color(Paleta.INTERFACE_SOMBRA, 0.62))
	var estado_pixel: String = _resultado.get("pixel_perdido", "nenhum")
	var reprovou := medalha > Fase.MEDALHA_PARA_PASSAR
	var com_debug := bool(_resultado.get("debug", false))
	var opcoes: Array = _resultado["opcoes"]

	var altura := 112.0 + float(opcoes.size()) * 19.0
	if estado_pixel != "nenhum":
		altura += 22.0
	if estado_pixel == "escapou":
		altura += 12.0
	if reprovou:
		altura += 14.0
	if com_debug:
		altura += 12.0
	var retangulo := Rect2(124.0, roundf((270.0 - altura) * 0.5), 232.0, roundf(altura))
	EstiloInterface.desenhar_painel(
		_tela, retangulo, Paleta.INTERFACE_FUNDO, Paleta.INTERFACE_BORDA, cores[0], true
	)

	var y_cursor := retangulo.position.y + 11.0
	FontePixel.desenhar(
		_tela,
		tr("FASE CONCLUÍDA!") if not reprovou else tr("TEMPO ESGOTADO!"),
		Vector2(retangulo.position.x, y_cursor),
		Paleta.INTERFACE_TEXTO,
		1,
		HORIZONTAL_ALIGNMENT_CENTER,
		retangulo.size.x,
		Paleta.INTERFACE_SOMBRA
	)

	# Quadro da medalha e tempo da run
	var caixa_medalha := Rect2(
		retangulo.position.x + 14.0, y_cursor + 13.0, retangulo.size.x - 28.0, 56.0
	)
	EstiloInterface.desenhar_rebaixado(_tela, caixa_medalha, Paleta.INTERFACE_CARTAO, cores[1])
	# A lâmpada do ralo na cor da medalha, em escala 3: acende piscando duas vezes (na passagem
	# fechada, pisca e apaga em vermelho, como o ralo)
	_centro_lampada = caixa_medalha.position + Vector2(34.0, 6.0)
	var estado := _estado_lampada()
	Ralo.desenhar_lampada(
		_tela,
		_centro_lampada,
		ESCALA_LAMPADA,
		Ralo.cor_luz(medalha, _tempo_resultado, estado.x),
		(1.0 - estado.x) * estado.y,
		_tempo_resultado,
		3
	)

	var texto_medalha := tr(Fase.NOMES_MEDALHA[medalha]) + ("" if reprovou else "!")
	var largura_livre := caixa_medalha.size.x - 70.0
	var escala_medalha := 2 if FontePixel.largura_linha(texto_medalha) * 2 <= largura_livre else 1
	FontePixel.desenhar(
		_tela,
		texto_medalha,
		Vector2(
			caixa_medalha.position.x + 64.0,
			caixa_medalha.position.y + (14.0 if escala_medalha == 2 else 17.0)
		),
		cores[0],
		escala_medalha,
		HORIZONTAL_ALIGNMENT_LEFT,
		0.0,
		Paleta.INTERFACE_SOMBRA
	)
	FontePixel.desenhar(
		_tela,
		_formatar(float(_resultado["tempo"])),
		Vector2(caixa_medalha.position.x + 64.0, caixa_medalha.position.y + 36.0),
		Paleta.INTERFACE_TEXTO_SUAVE
	)

	y_cursor = caixa_medalha.end.y + 8.0
	if estado_pixel != "nenhum":
		_desenhar_slot_pixel_perdido(estado_pixel, retangulo, y_cursor)
		y_cursor += 22.0
	if estado_pixel == "escapou":
		var prazo := _formatar(fase.limite_medalha(Fase.Medalha.PIXEL_PERFEITO))
		FontePixel.desenhar(
			_tela,
			tr("NÃO CHEGOU A TEMPO (%s)") % prazo,
			Vector2(retangulo.position.x, y_cursor - 2.0),
			Paleta.INTERFACE_TEXTO_SUAVE,
			1,
			HORIZONTAL_ALIGNMENT_CENTER,
			retangulo.size.x
		)
		y_cursor += 12.0
	if reprovou:
		FontePixel.desenhar(
			_tela,
			tr("CHEGUE ANTES DA PASSAGEM FECHAR"),
			Vector2(retangulo.position.x, y_cursor + 1.0),
			Paleta.PRATA_LUZ,
			1,
			HORIZONTAL_ALIGNMENT_CENTER,
			retangulo.size.x
		)
		y_cursor += 14.0
	if com_debug:
		FontePixel.desenhar(
			_tela,
			tr("MODO DEBUG - NÃO SALVO"),
			Vector2(retangulo.position.x, y_cursor + 1.0),
			Paleta.OURO_LUZ,
			1,
			HORIZONTAL_ALIGNMENT_CENTER,
			retangulo.size.x
		)
		y_cursor += 12.0

	EstiloInterface.desenhar_divisor(
		_tela, retangulo.position.x + 14.0, y_cursor + 2.0, retangulo.size.x - 28.0
	)
	var textos: Array[String] = []
	for opcao: Array in opcoes:
		textos.append(tr(opcao[0]))
	_desenhar_opcoes(textos, _opcao_fim, retangulo, y_cursor + 10.0, _resultado["desabilitadas"])


## Linha do Pixel Perdido na placa: slot + nome. Vazio fica só o slot; trazido agora, o pixel voa
## de onde estava na tela até o slot e preenche com faíscas.
func _desenhar_slot_pixel_perdido(estado_pixel: String, placa: Rect2, y_linha: float) -> void:
	var faixa := Rect2(placa.position.x + 14.0, y_linha, placa.size.x - 28.0, 17.0)
	EstiloInterface.desenhar_rebaixado(
		_tela, faixa, Paleta.INTERFACE_SOMBRA, Paleta.INTERFACE_BORDA
	)
	# A linha fica centrada pelo texto mais longo, para o slot não pular quando o pixel chega
	var texto_capturado := tr("PIXEL PRISMÁTICO CAPTURADO")
	if estado_pixel == "ja_tinha":
		texto_capturado = tr("PIXEL PRISMÁTICO JÁ CAPTURADO")
	var largura_texto := FontePixel.largura_linha(texto_capturado)
	var centro_slot := Vector2(
		roundf(240.0 - (largura_texto + 16.0) * 0.5) + 5.0, faixa.position.y + 8.0
	)
	var chegou := estado_pixel == "ja_tinha"
	if estado_pixel == "novo":
		var progresso := clampf((_tempo_resultado - INICIO_VOO_PIXEL) / DURACAO_VOO_PIXEL, 0.0, 1.0)
		chegou = progresso >= 1.0
		if not chegou:
			var origem: Vector2 = _resultado.get("origem_pixel", centro_slot)
			var suavizado := progresso * progresso * (3.0 - 2.0 * progresso)
			for passo_atras in range(3, 0, -1):
				var anterior := maxf(0.0, suavizado - 0.06 * passo_atras)
				var ponto := (
					origem.lerp(centro_slot, anterior)
					+ Vector2(0.0, -40.0 * 4.0 * anterior * (1.0 - anterior))
				)
				_tela.draw_rect(
					Rect2(ponto.round(), Vector2.ONE),
					Color(Paleta.OURO_LUZ, 1.0 - 0.25 * passo_atras)
				)
			var posicao := (
				origem.lerp(centro_slot, suavizado)
				+ Vector2(0.0, -40.0 * 4.0 * suavizado * (1.0 - suavizado))
			)
			_desenhar_pixel_perdido_solto(posicao.round())

	_tela.draw_rect(Rect2(centro_slot - Vector2(5, 5), Vector2(11, 11)), Paleta.INTERFACE_BORDA)
	_tela.draw_rect(Rect2(centro_slot - Vector2(4, 4), Vector2(9, 9)), Paleta.INTERFACE_FUNDO)
	if chegou:
		var cor: Color = PixelPerdido.CORES[
			int(Time.get_ticks_msec() / 160) % PixelPerdido.CORES.size()
		]
		_tela.draw_rect(Rect2(centro_slot - Vector2(2, 2), Vector2(5, 5)), Paleta.MEDALHA_CONTORNO)
		_tela.draw_rect(Rect2(centro_slot - Vector2(1, 1), Vector2(3, 3)), cor)
		var desde_que_chegou := _tempo_resultado - INICIO_VOO_PIXEL - DURACAO_VOO_PIXEL
		if estado_pixel == "novo" and desde_que_chegou < 0.4:
			var raio := 6.0 + desde_que_chegou * 20.0
			for direcao: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				_tela.draw_rect(
					Rect2((centro_slot + direcao * raio).round(), Vector2.ONE), Paleta.OURO_LUZ
				)
	var texto := texto_capturado if chegou else tr("PIXEL PRISMÁTICO")
	if estado_pixel == "ja_tinha":  # capturado numa vez anterior, não agora
		texto = tr("PIXEL PRISMÁTICO JÁ CAPTURADO")
	var cor_texto := Paleta.OURO_LUZ if chegou else Paleta.INTERFACE_TEXTO_APAGADO
	if estado_pixel == "escapou":
		texto = tr("PIXEL PRISMÁTICO ESCAPOU")
		cor_texto = Paleta.INTERFACE_TEXTO
	FontePixel.desenhar(
		_tela, texto, Vector2(centro_slot.x + 10.0, faixa.position.y + 5.0), cor_texto, 1
	)


func _desenhar_pixel_perdido_solto(centro: Vector2) -> void:
	var cor: Color = PixelPerdido.CORES[
		int(Time.get_ticks_msec() / 160) % PixelPerdido.CORES.size()
	]
	_tela.draw_rect(Rect2(centro - Vector2(2, 2), Vector2(5, 5)), Paleta.MEDALHA_CONTORNO)
	_tela.draw_rect(Rect2(centro - Vector2(1, 1), Vector2(3, 3)), cor)


func _ler_recordes(jogo: Node) -> void:
	_recorde = INF
	_recorde_com_pixel = INF
	if jogo and not fase.scene_file_path.is_empty():
		_recorde = jogo.melhor_tempo(fase.scene_file_path, false)
		_recorde_com_pixel = jogo.melhor_tempo(fase.scene_file_path, true)


func _desenhar_pausa() -> void:
	var jogo := get_node_or_null("/root/Jogo")
	if _painel_opcoes.aberto:
		_painel_opcoes.desenhar(_tela, jogo)
		return
	if _painel_debug.aberto:
		_painel_debug.desenhar(_tela, jogo)
		return

	_tela.draw_rect(Rect2(0, 0, 480, 270), Color(Paleta.INTERFACE_SOMBRA, 0.64))
	var opcoes_pausa := _opcoes_pausa_atuais()
	var opcoes_extras := opcoes_pausa.size() - OPCOES_PAUSA.size()
	var tem_pixel := fase.pixel_perdido != null
	var tem_nome := not fase.nome_fase.is_empty()
	var altura := (
		199.0
		+ float(opcoes_extras) * 19.0
		+ (12.0 if tem_nome else 0.0)
		+ (18.0 if tem_pixel else 0.0)
	)
	var retangulo := Rect2(114.0, roundf((270.0 - altura) * 0.5), 252.0, roundf(altura))
	EstiloInterface.desenhar_painel(
		_tela, retangulo, Paleta.INTERFACE_FUNDO, Paleta.INTERFACE_BORDA, Paleta.SLIME_COR, true
	)

	var y_cursor := retangulo.position.y + 11.0
	FontePixel.desenhar(
		_tela,
		tr("PAUSA"),
		Vector2(retangulo.position.x, y_cursor),
		Paleta.INTERFACE_TEXTO,
		1,
		HORIZONTAL_ALIGNMENT_CENTER,
		retangulo.size.x,
		Paleta.INTERFACE_SOMBRA
	)
	y_cursor += 12.0
	if tem_nome:
		FontePixel.desenhar(
			_tela,
			fase.titulo(),
			Vector2(retangulo.position.x, y_cursor),
			Paleta.SLIME_LUZ,
			1,
			HORIZONTAL_ALIGNMENT_CENTER,
			retangulo.size.x
		)
		y_cursor += 12.0

	# Faixa de metas das 3 medalhas da fase
	var caixa_metas := Rect2(
		retangulo.position.x + 12.0, y_cursor + 2.0, retangulo.size.x - 24.0, 20.0
	)
	EstiloInterface.desenhar_rebaixado(
		_tela, caixa_metas, Paleta.INTERFACE_CARTAO, Paleta.INTERFACE_BORDA
	)
	# Só Pixel Perfeito (se a fase tem pixel), ouro e prata têm tempo (acima da prata a passagem fecha)
	var medalhas_com_tempo: Array[int] = [Fase.Medalha.OURO, Fase.Medalha.PRATA]
	if tem_pixel:
		medalhas_com_tempo.push_front(Fase.Medalha.PIXEL_PERFEITO)
	var largura_coluna := caixa_metas.size.x / float(medalhas_com_tempo.size())
	for coluna in medalhas_com_tempo.size():
		var medalha := medalhas_com_tempo[coluna]
		var tempo_texto := _formatar(fase.tempo_base_medalha(medalha)).trim_suffix(".00")
		var x_coluna := caixa_metas.position.x + float(coluna) * largura_coluna
		var largura_conteudo := 10.0 + float(FontePixel.largura_linha(tempo_texto))
		var x_inicio := roundf(x_coluna + (largura_coluna - largura_conteudo) * 0.5)
		EstiloInterface.desenhar_medalha(
			_tela, Vector2(x_inicio + 3.0, caixa_metas.position.y + 10.0), medalha, 3
		)
		FontePixel.desenhar(
			_tela,
			tempo_texto,
			Vector2(x_inicio + 10.0, caixa_metas.position.y + 7.0),
			Fase.cores_medalha(medalha)[0]
		)
	y_cursor = caixa_metas.end.y + 3.0

	# Melhores tempos da fase: RECORDE + sem o Pixel Prismático | com ele
	var faixa_recordes := Rect2(
		retangulo.position.x + 12.0, y_cursor, retangulo.size.x - 24.0, 15.0
	)
	EstiloInterface.desenhar_rebaixado(
		_tela, faixa_recordes, Paleta.INTERFACE_SOMBRA, Paleta.INTERFACE_BORDA
	)
	var titulo_recordes := tr("RECORDE")
	var largura_titulo := float(FontePixel.largura_linha(titulo_recordes))
	var largura_recordes := largura_titulo + 8.0 + EstiloInterface.largura_recordes(tem_pixel)
	var x_recordes := roundf(
		faixa_recordes.position.x + (faixa_recordes.size.x - largura_recordes) * 0.5
	)
	FontePixel.desenhar(
		_tela,
		titulo_recordes,
		Vector2(x_recordes, faixa_recordes.position.y + 4.0),
		Paleta.INTERFACE_TEXTO_APAGADO
	)
	EstiloInterface.desenhar_recordes(
		_tela,
		Vector2(x_recordes + largura_titulo + 8.0, faixa_recordes.position.y + 4.0),
		_recorde,
		_recorde_com_pixel,
		tem_pixel,
		float(Time.get_ticks_msec()) / 1000.0
	)
	y_cursor = faixa_recordes.end.y + 3.0

	if tem_pixel:
		var achado := fase.pixel_perdido.ja_achado
		var faixa_pixel := Rect2(
			retangulo.position.x + 12.0, y_cursor, retangulo.size.x - 24.0, 15.0
		)
		EstiloInterface.desenhar_rebaixado(
			_tela,
			faixa_pixel,
			Paleta.INTERFACE_SOMBRA,
			Paleta.OURO_ESCURO if achado else Paleta.INTERFACE_BORDA
		)
		FontePixel.desenhar(
			_tela,
			tr("PIXEL PRISMÁTICO: CAPTURADO") if achado else tr("PIXEL PRISMÁTICO: FALTA"),
			Vector2(faixa_pixel.position.x, faixa_pixel.position.y + 4.0),
			Paleta.OURO_LUZ if achado else Paleta.INTERFACE_TEXTO_APAGADO,
			1,
			HORIZONTAL_ALIGNMENT_CENTER,
			faixa_pixel.size.x
		)
		y_cursor = faixa_pixel.end.y + 6.0

	EstiloInterface.desenhar_divisor(
		_tela, retangulo.position.x + 12.0, y_cursor, retangulo.size.x - 24.0
	)
	var textos: Array[String] = []
	var quantidade_debug: int = jogo.contar_opcoes_debug_ativas() if jogo else 0
	for opcao: String in opcoes_pausa:
		if opcao == "DEBUG" and quantidade_debug > 0:
			textos.append("%s (%d)" % [tr(opcao), quantidade_debug])
		else:
			textos.append(tr(opcao))
	_desenhar_opcoes(textos, _opcao, retangulo, y_cursor + 7.0, _opcoes_pausa_desabilitadas())

	# Dica de reiniciar a run com a tecla atual do jogador, só do dispositivo em uso
	var dica_run := (
		"%s: %s" % [EstiloInterface.rotulo_dica(_tela, "reiniciar_run"), tr("REINICIA SÓ A RUN")]
	)
	FontePixel.desenhar(
		_tela,
		dica_run,
		Vector2(retangulo.position.x, retangulo.end.y - 13.0),
		Paleta.INTERFACE_TEXTO_APAGADO,
		1,
		HORIZONTAL_ALIGNMENT_CENTER,
		retangulo.size.x
	)


## desabilitadas: opções que aparecem apagadas e que a navegação pula
func _desenhar_opcoes(
	textos: Array[String],
	indice_selecionado: int,
	placa: Rect2,
	y_inicio: float,
	desabilitadas: Array[bool] = []
) -> void:
	for indice in textos.size():
		var desabilitada := indice < desabilitadas.size() and desabilitadas[indice]
		var selecionada := indice == indice_selecionado and not desabilitada
		var linha := Rect2(
			placa.position.x + 14.0, y_inicio + float(indice) * 19.0, placa.size.x - 28.0, 17.0
		)
		EstiloInterface.desenhar_linha_opcao(_tela, linha, selecionada)
		var cor := Paleta.INTERFACE_TEXTO if selecionada else Paleta.INTERFACE_TEXTO_SUAVE
		if desabilitada:
			cor = Paleta.INTERFACE_BORDA
		FontePixel.desenhar(
			_tela,
			textos[indice],
			Vector2(linha.position.x, linha.position.y + 5.0),
			cor,
			1,
			HORIZONTAL_ALIGNMENT_CENTER,
			linha.size.x
		)


func _apertou(acao: String) -> bool:
	return _apertos.get(acao, false)


func _tocar_som(jogo: Node, tipo: String) -> void:
	if jogo == null or jogo.som_interface == null:
		return
	match tipo:
		"mover":
			jogo.som_interface.tocar_mover()
		"confirmar":
			jogo.som_interface.tocar_confirmar()
		"voltar":
			jogo.som_interface.tocar_voltar()
