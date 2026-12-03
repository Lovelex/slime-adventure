@tool
class_name Chave
extends Area2D
## Chave: abre os Blocos de Chave da fase (a passagem até a bandeira).
## Para usar: arraste res://cenas/chave.tscn para dentro da fase e coloque Blocos de Chave
## (res://cenas/bloco_chave.tscn) fechando o caminho.
## Ao encostar, ela voa sozinha até a fechadura do bloco trancado mais perto (ease in/out), gira e
## destranca: todos os blocos da fase se abrem. Se a run acabar, a chave volta voando para o lugar e
## os blocos trancam de novo.

signal tocado(corpo: Node)
signal destrancou(bloco: Node2D)

enum Estado { NO_LUGAR, VOLTANDO, INDO_PARA_FECHADURA, GIRANDO, USADA }

## Desenho da chave (11x5): K = contorno, G = ouro, L = brilho, . = vazio (inclusive o furo da argola)
const DESENHO := [
	".KKK.......",
	"KLGGKKKKKKK",
	"KG.GLLGGGGK",
	"KGGGKKKGKGK",
	".KKK..KKKK.",
]
const VELOCIDADE_VOLTA := 260.0
const VELOCIDADE_ATE_FECHADURA := 160.0  ## px/s médios do voo até a fechadura
const DURACAO_GIRO := 0.4

var estado := Estado.NO_LUGAR
var _tempo := 0.0
var _tempo_giro := 0.0
var _posicao_inicial := Vector2.ZERO
var _bloco_alvo: Node2D
var _espelhada := false  # chave apontando para a esquerda (fechadura à esquerda dela)
var _voo: Tween


func _init() -> void:
	collision_layer = 0
	collision_mask = 4  # só a slime
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 4
	var forma := CollisionShape2D.new()
	var retangulo := RectangleShape2D.new()
	retangulo.size = Vector2(14, 10)
	forma.shape = retangulo
	add_child(forma)
	body_entered.connect(func(corpo: Node) -> void: tocado.emit(corpo))


func _ready() -> void:
	_posicao_inicial = position


func _process(delta: float) -> void:
	_tempo += delta
	if not Engine.is_editor_hint():
		match estado:
			Estado.VOLTANDO:
				position = position.move_toward(_posicao_inicial, VELOCIDADE_VOLTA * delta)
				if position == _posicao_inicial:
					_ficar_no_lugar()
			Estado.GIRANDO:
				_tempo_giro += delta
				if _tempo_giro >= DURACAO_GIRO:
					estado = Estado.USADA
					visible = false
					destrancou.emit(_bloco_alvo)
	queue_redraw()


## Voa sozinha até a fechadura do bloco, acelerando e freando (ease in/out), e depois gira
func ir_para_fechadura(bloco: Node2D, centro_fechadura: Vector2) -> void:
	set_deferred("monitoring", false)
	_bloco_alvo = bloco
	estado = Estado.INDO_PARA_FECHADURA
	_espelhada = centro_fechadura.x < global_position.x
	var duracao := clampf(global_position.distance_to(centro_fechadura) / VELOCIDADE_ATE_FECHADURA, 0.35, 0.9)
	_voo = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_voo.tween_property(self, "global_position", centro_fechadura, duracao)
	_voo.tween_callback(func() -> void:
		estado = Estado.GIRANDO
		_tempo_giro = 0.0)


func voltar(imediato := false) -> void:
	if _voo and _voo.is_valid():
		_voo.kill()
	_bloco_alvo = null
	visible = true
	if imediato:
		position = _posicao_inicial
		_ficar_no_lugar()
	else:
		estado = Estado.VOLTANDO


func esta_no_lugar() -> bool:
	return estado == Estado.NO_LUGAR


func _ficar_no_lugar() -> void:
	estado = Estado.NO_LUGAR
	_espelhada = false
	set_deferred("monitoring", true)


func _draw() -> void:
	var ajuste_grade := global_position.round() - global_position
	var flutuar := (-1.0 if int(_tempo * 2.5) % 2 == 0 else 0.0) if estado == Estado.NO_LUGAR else 0.0
	var origem := ajuste_grade + Vector2(0.0, flutuar)
	# Girando na fechadura: na segunda metade do giro a chave fica de pé (90°, sem sair da grade)
	var de_pe := estado == Estado.GIRANDO and _tempo_giro > DURACAO_GIRO * 0.5
	for linha in DESENHO.size():
		var texto_linha: String = DESENHO[linha]
		for coluna in texto_linha.length():
			var simbolo := texto_linha[coluna]
			if simbolo == ".":
				continue
			var cor := Paleta.MEDALHA_CONTORNO
			if simbolo == "G":
				cor = Paleta.OURO_LUZ
			elif simbolo == "L":
				cor = Paleta.PORTAL_NUCLEO
			var x := coluna - 5
			var y := linha - 2
			if _espelhada:
				x = -x
			var ponto := Vector2(-y, x) if de_pe else Vector2(x, y)
			draw_rect(Rect2(origem + ponto, Vector2.ONE), cor)
	# Brilho que corre pela haste, para chamar atenção parada
	if estado == Estado.NO_LUGAR:
		var brilho := int(_tempo * 10.0) % 16
		if brilho < 6:
			var x_brilho := (brilho - 1) * (-1 if _espelhada else 1)
			draw_rect(Rect2(origem + Vector2(x_brilho, -1), Vector2.ONE), Paleta.PORTAL_NUCLEO)
