@tool
class_name Placa
extends Sprite2D
## Placa de madeira com ilustração tutorial em pixel art (60x47, gerada por tools/gerar_placas.gd).
## A origem (0, 0) fica no pé da estaca: basta apoiar no chão no editor do Godot.
## Fica atrás da slime, do rastro e dos colecionáveis (z_index = 0).
## Com `acao` preenchida, mostra acima da placa as teclas que fazem a ação agora (do teclado ou do
## controle em uso, já com o remapeamento e as letras da família do controle).

const ESPACO_ACIMA := 3.0  ## px entre o topo da placa e as teclas
const ESPACO_ENTRE_TECLAS := 3.0

## Ação remapeável cujas teclas aparecem acima da placa: correr, atravessar, olhar (vazio = nada)
@export var acao := ""

var _teclas_desenhadas: Array[String] = []


func _init() -> void:
	centered = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 0


func _ready() -> void:
	_alinhar_base()
	set_process(not Engine.is_editor_hint() and not acao.is_empty())
	if not texture_changed.is_connected(_alinhar_base):
		texture_changed.connect(_alinhar_base)


func _alinhar_base() -> void:
	if texture == null:
		offset = Vector2.ZERO
		return
	var tamanho := texture.get_size()
	offset = Vector2(-floorf(tamanho.x * 0.5), -tamanho.y)


func _process(_delta: float) -> void:
	# Redesenha só quando as teclas mudam (trocou de teclado para controle, remapeou)
	var teclas := _teclas()
	if teclas != _teclas_desenhadas:
		_teclas_desenhadas = teclas
		queue_redraw()


## Teclas da ação agora; olhar o mapa no teclado é segurar a tecla e mover com as setas, e no
## controle basta mexer o analógico direito
func _teclas() -> Array[String]:
	var jogo := get_node_or_null("/root/Jogo")
	if jogo == null:
		return []
	if acao == "olhar":
		if jogo.usando_controle:  # analógico direito pelo nome curto da família (RS, R3)
			return [
				jogo.nome_botao_controle("botao", JOY_BUTTON_RIGHT_STICK, jogo.familia_controle)
			]
		return [jogo.rotulo_tecla_acao("olhar"), tr("SETAS")]
	return [jogo.rotulo_dica(acao)]


func _draw() -> void:
	if _teclas_desenhadas.is_empty() or texture == null:
		return
	var jogo := get_node_or_null("/root/Jogo")
	var estilo_controle: bool = jogo != null and jogo.usando_controle
	var larguras: Array[float] = []
	var largura_total := 0.0
	for tecla in _teclas_desenhadas:
		var largura := maxf(14.0, float(FontePixel.largura_linha(tecla)) + 8.0)
		larguras.append(largura)
		largura_total += largura
	var largura_mais := float(FontePixel.largura_linha("+")) + ESPACO_ENTRE_TECLAS * 2.0
	largura_total += largura_mais * (_teclas_desenhadas.size() - 1)
	var x := roundf(offset.x + texture.get_size().x * 0.5 - largura_total * 0.5)
	var y := offset.y - 13.0 - ESPACO_ACIMA
	for indice in _teclas_desenhadas.size():
		EstiloInterface.desenhar_tecla(
			self, _teclas_desenhadas[indice], Vector2(x, y), 14.0, false, estilo_controle
		)
		x += larguras[indice]
		if indice < _teclas_desenhadas.size() - 1:
			FontePixel.desenhar(
				self,
				"+",
				Vector2(x + ESPACO_ENTRE_TECLAS, y + 3.0),
				Paleta.INTERFACE_TEXTO,
				1,
				HORIZONTAL_ALIGNMENT_LEFT,
				0.0,
				Paleta.INTERFACE_SOMBRA
			)
			x += largura_mais
