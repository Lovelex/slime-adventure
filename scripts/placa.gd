@tool
class_name Placa
extends Sprite2D
## Placa de madeira com ilustração tutorial em pixel art (60x47, gerada por tools/gerar_placas.gd).
## A origem (0, 0) fica no pé da estaca: basta apoiar no chão no editor do Godot.
## Fica atrás da slime, do rastro e dos colecionáveis (z_index = 0).


func _init() -> void:
	centered = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 0


func _ready() -> void:
	_alinhar_base()
	if not texture_changed.is_connected(_alinhar_base):
		texture_changed.connect(_alinhar_base)


func _alinhar_base() -> void:
	if texture == null:
		offset = Vector2.ZERO
		return
	var tamanho := texture.get_size()
	offset = Vector2(-floorf(tamanho.x * 0.5), -tamanho.y)
