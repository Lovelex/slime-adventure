@tool
class_name ParedeFalsa
extends Terreno
## Parede Falsa: pinte na camada ParedeFalsa de cada fase com o mesmo tile do Terreno. Ela tem a
## mesma cara da terra (e emenda com o Terreno sem costura), mas não tem colisão: a slime passa por
## dentro. Quando a slime entra, a terra falsa some e aparece o fundo de uma caverna (parede de
## terra escura atrás da slime), que fica até a fase ser recarregada. Esconde a zona secreta também
## do Olhar o mapa. No editor ela aparece levemente azulada, para você saber o que é falso.
## Em jogo, Fase divide a camada em trechos conectados (cada um revela sozinho).

signal foi_revelada

const DURACAO_REVELAR := 0.35
const COR_NO_EDITOR := Color(0.78, 0.88, 1.0, 0.9)

var revelada := false
var _caverna: Node2D  # fundo de caverna, desenhado atrás da slime depois de revelar


func _ready() -> void:
	super()
	collision_enabled = false
	z_index = 5  # fechada, fica na frente da slime, do rastro, da chave e do Pixel Perdido
	if Engine.is_editor_hint():
		self_modulate = COR_NO_EDITOR
		return
	_caverna = Node2D.new()
	_caverna.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_caverna.z_as_relative = false
	_caverna.z_index = -1  # atrás do terreno de verdade (0), do rastro (1), dos efeitos (2) e da slime (3)
	_caverna.modulate.a = 0.0
	_caverna.visible = false
	add_child(_caverna, false, Node.INTERNAL_MODE_FRONT)
	_caverna.draw.connect(_desenhar_caverna)


func revelar() -> void:
	if revelada:
		return
	revelada = true
	_caverna.visible = true
	_caverna.queue_redraw()
	# A terra falsa (tiles + grama/bordas) some enquanto o fundo da caverna aparece
	var transicao := create_tween().set_parallel()
	transicao.tween_property(self, "self_modulate:a", 0.0, DURACAO_REVELAR)
	transicao.tween_property(_decoracao, "modulate:a", 0.0, DURACAO_REVELAR)
	transicao.tween_property(_caverna, "modulate:a", 1.0, DURACAO_REVELAR)
	foi_revelada.emit()


func contem(celula: Vector2i) -> bool:
	return _tem_tile_proprio(celula)


## Depois de revelada, o Terreno em volta volta a desenhar as próprias bordas (a boca da caverna)
func conta_como_vizinho() -> bool:
	return not revelada


# --- Fundo da caverna ----------------------------------------------------------

func _desenhar_caverna() -> void:
	var tamanho := float(tile_set.tile_size.x) if tile_set else 16.0
	var camadas_solidas: Array[Terreno] = []
	for irmao in get_parent().get_children():
		if irmao is Terreno and irmao != self and irmao.visible and irmao.conta_como_vizinho():
			camadas_solidas.append(irmao)
	for celula in get_used_cells():
		if _solido(celula, camadas_solidas):
			continue  # terra de verdade pintada dentro da parede falsa: vira plataforma dentro da caverna
		_desenhar_celula_caverna(celula, tamanho, camadas_solidas)


func _solido(celula: Vector2i, camadas_solidas: Array[Terreno]) -> bool:
	for camada in camadas_solidas:
		if camada.get_cell_source_id(celula) != -1:
			return true
	return false


func _desenhar_celula_caverna(celula: Vector2i, tamanho: float, camadas_solidas: Array[Terreno]) -> void:
	var origem := Vector2(celula) * tamanho
	_caverna.draw_rect(Rect2(origem, Vector2(tamanho, tamanho)), Paleta.CAVERNA_FUNDO)

	# Pedrinhas e rachaduras fixas por célula (mesma célula = mesmo desenho, sem piscar)
	var semente := posmod(celula.x * 73 + celula.y * 151, 997)
	for indice in 2:
		var x_pedra := float(posmod(semente * (indice + 3) + indice * 5, int(tamanho) - 5)) + 1.0
		var y_pedra := float(posmod(semente * (indice + 7) + indice * 9, int(tamanho) - 4)) + 1.0
		_caverna.draw_rect(Rect2(origem + Vector2(x_pedra, y_pedra), Vector2(3, 2)), Paleta.CAVERNA_PEDRA)
		_caverna.draw_rect(Rect2(origem + Vector2(x_pedra, y_pedra), Vector2(2, 1)), Paleta.CAVERNA_PEDRA_LUZ)
		_caverna.draw_rect(Rect2(origem + Vector2(x_pedra, y_pedra + 2.0), Vector2(3, 1)), Paleta.TERRA_CONTORNO)
	if semente % 3 == 0:
		var x_rachadura := float(posmod(semente, int(tamanho) - 4)) + 2.0
		_caverna.draw_rect(Rect2(origem + Vector2(x_rachadura, 10), Vector2(1, 3)), Paleta.TERRA_CONTORNO)
		_caverna.draw_rect(Rect2(origem + Vector2(x_rachadura + 1.0, 12), Vector2(2, 1)), Paleta.TERRA_CONTORNO)

	# Sombra funda nas bordas em que a caverna encosta na terra de verdade (dá profundidade)
	var sombra := Color(Paleta.TERRA_CONTORNO, 0.75)
	var sombra_suave := Color(Paleta.TERRA_CONTORNO, 0.35)
	if _solido(celula + Vector2i.UP, camadas_solidas):
		_caverna.draw_rect(Rect2(origem, Vector2(tamanho, 3)), sombra)
		_caverna.draw_rect(Rect2(origem + Vector2(0, 3), Vector2(tamanho, 2)), sombra_suave)
	if _solido(celula + Vector2i.LEFT, camadas_solidas):
		_caverna.draw_rect(Rect2(origem, Vector2(2, tamanho)), sombra)
		_caverna.draw_rect(Rect2(origem + Vector2(2, 0), Vector2(1, tamanho)), sombra_suave)
	if _solido(celula + Vector2i.RIGHT, camadas_solidas):
		_caverna.draw_rect(Rect2(origem + Vector2(tamanho - 2, 0), Vector2(2, tamanho)), sombra)
		_caverna.draw_rect(Rect2(origem + Vector2(tamanho - 3, 0), Vector2(1, tamanho)), sombra_suave)
	if _solido(celula + Vector2i.DOWN, camadas_solidas):
		_caverna.draw_rect(Rect2(origem + Vector2(0, tamanho - 1), Vector2(tamanho, 1)), sombra_suave)
