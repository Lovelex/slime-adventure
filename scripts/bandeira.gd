extends Area2D
## Bandeira / marco de madeira da chegada. A flâmula tem a cor da medalha que o jogador
## ainda consegue (ouro -> prata -> bronze) conforme o tempo da run passa (volta a ouro a cada run).
## A origem (0, 0) é o pé do mastro: basta encostar no chão da célula no editor.

## No jogo, troca o desenho da bandeira pelo Ralo (scripts/ralo.gd), o fim de fase padrão; a chegada é a mesma
@export var visual_ralo := true

var _tempo := 0.0


func _init() -> void:
	collision_layer = 0
	collision_mask = 4
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var forma := CollisionShape2D.new()
	var retangulo := RectangleShape2D.new()
	retangulo.size = Vector2(14, 28)
	forma.shape = retangulo
	forma.position = Vector2(2, -14)
	add_child(forma)


func _ready() -> void:
	if visual_ralo:
		# Chegada do tamanho da grade (a bandeira é mais estreita)
		var forma := get_child(0) as CollisionShape2D
		(forma.shape as RectangleShape2D).size = Vector2(22, 20)
		forma.position = Vector2(0, -10)
		var ralo: Area2D = load("res://scripts/ralo.gd").new()
		ralo.monitoring = false  # só visual: quem detecta a chegada continua sendo a Bandeira
		ralo.monitorable = false
		add_child(ralo)


func _process(delta: float) -> void:
	_tempo += delta
	queue_redraw()


func _draw() -> void:
	if visual_ralo:
		return
	# Base de pedra/madeira apoiada no chão
	draw_rect(Rect2(-5, -3, 10, 3), Paleta.MADEIRA_CONTORNO)
	draw_rect(Rect2(-4, -2, 8, 2), Paleta.MADEIRA_ESCURA)
	draw_rect(Rect2(-3, -2, 4, 1), Paleta.MADEIRA_LUZ)

	# Mastro de madeira com contorno pixelado
	draw_rect(Rect2(-2, -28, 4, 26), Paleta.MADEIRA_CONTORNO)
	draw_rect(Rect2(-1, -27, 2, 25), Paleta.MADEIRA_MEIO)
	draw_rect(Rect2(-1, -27, 1, 25), Paleta.MADEIRA_LUZ)

	# Pomo de ouro no topo
	draw_rect(Rect2(-2, -31, 4, 3), Paleta.MADEIRA_CONTORNO)
	draw_rect(Rect2(-1, -30, 2, 2), Paleta.OURO_LUZ)
	draw_rect(Rect2(0, -29, 1, 1), Paleta.OURO_ESCURO)

	# Cor da medalha em jogo (no editor, fora de uma Fase, fica ouro)
	var medalha := 0
	var fase := get_parent()
	if fase is Fase:
		medalha = (fase as Fase).medalha_atual()
	var cores := Fase.cores_medalha(medalha)
	var luz: Color = cores[0]
	var escura: Color = cores[1]
	var meio := escura.lerp(luz, 0.55)

	# Flâmula animada em degraus inteiros (sem polígono serrilhado fora da grade!)
	var quadro := int(_tempo * 6.0) % 4
	var onda: int = [0, 1, 0, -1][quadro]
	for coluna in 12:
		var deslocamento_y := 0
		if coluna >= 4 and coluna < 8:
			deslocamento_y = onda
		elif coluna >= 8:
			deslocamento_y = -onda
		var altura := maxi(2, 9 - (coluna * 2) / 3)
		var y_topo := -27 + deslocamento_y + coluna / 4
		var x := 2 + coluna
		draw_rect(Rect2(x, y_topo - 1, 1, altura + 2), Paleta.MEDALHA_CONTORNO)
		draw_rect(Rect2(x, y_topo, 1, altura), meio)
		if altura >= 4:
			draw_rect(Rect2(x, y_topo, 1, 1), luz)
			draw_rect(Rect2(x, y_topo + altura - 1, 1, 1), escura)
		if coluna >= 2 and coluna <= 5 and altura >= 5:
			draw_rect(Rect2(x, y_topo + 2, 1, 2), luz)
