extends Node2D
## Aviso de conquista: cartão escuro compacto que sobe da base da tela com ícone exclusivo,
## brilhos dourados e o nome da conquista. Fica numa CanvasLayer do autoload Jogo.

const DURACAO := 2.8  ## segundos na tela, contando a subida e a descida
const DURACAO_DESLIZE := 0.22
const ALTURA := 28.0

var _fila: Array[String] = []  # identificadores esperando a vez
var _atual := ""
var _tempo := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # aparece mesmo com o jogo pausado
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func mostrar(identificador: String) -> void:
	_fila.append(identificador)


func _process(delta: float) -> void:
	if _atual.is_empty():
		if _fila.is_empty():
			return
		_atual = _fila.pop_front()
		_tempo = 0.0
	_tempo += delta
	if _tempo >= DURACAO:
		_atual = ""
	queue_redraw()


func _draw() -> void:
	if _atual.is_empty():
		return
	var titulo := tr("CONQUISTA!")
	var nome_conquista := tr(Conquistas.nome(_atual))
	var largura := (
		float(maxi(FontePixel.largura_linha(titulo), FontePixel.largura_linha(nome_conquista)))
		+ 38.0
	)
	var entrada := clampf(_tempo / DURACAO_DESLIZE, 0.0, 1.0)
	var saida := clampf((DURACAO - _tempo) / DURACAO_DESLIZE, 0.0, 1.0)
	var suavizado := entrada * entrada * (3.0 - 2.0 * entrada) if entrada < 1.0 else saida
	var y := roundf(270.0 - (ALTURA + 8.0) * suavizado)
	var placa := Rect2(roundf(240.0 - largura * 0.5), y, roundf(largura), ALTURA)

	EstiloInterface.desenhar_painel(
		self, placa, Paleta.INTERFACE_FUNDO, Paleta.OURO_ESCURO, Paleta.OURO_LUZ, true
	)
	# Medalhão do ícone da conquista à esquerda
	var quadro_icone := Rect2(placa.position + Vector2(6, 6), Vector2(17, 17))
	EstiloInterface.desenhar_rebaixado(self, quadro_icone, Paleta.INTERFACE_CARTAO, Paleta.OURO_LUZ)
	EstiloInterface.desenhar_icone_conquista(
		self, _atual, quadro_icone.position + Vector2(5, 5), true
	)

	if _tempo < 1.0 and int(_tempo * 10.0) % 3 == 0:
		draw_rect(Rect2(quadro_icone.position + Vector2(2, 2), Vector2.ONE), Paleta.PORTAL_NUCLEO)
		draw_rect(Rect2(quadro_icone.end - Vector2(3, 3), Vector2.ONE), Paleta.PORTAL_NUCLEO)

	FontePixel.desenhar(self, titulo, placa.position + Vector2(28, 6), Paleta.OURO_LUZ)
	FontePixel.desenhar(
		self, nome_conquista, placa.position + Vector2(28, 16), Paleta.INTERFACE_TEXTO
	)
