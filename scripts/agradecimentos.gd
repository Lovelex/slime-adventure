extends Node2D
## Tela de agradecimentos (recompensa por fazer todas as conquistas): céu de laboratório
## com fogos de artifício em pixel, a Slime Real (dourada e de coroa) pulando de alegria
## e o recado de obrigado. Abre sozinha uma vez, na primeira troca de tela depois da
## última conquista (Jogo.abrir_agradecimentos_pendentes), e depois pelo painel de
## conquistas. Confirmar ou voltar segue para Jogo.destino_depois_agradecimentos.

const TELA := Vector2(480, 270)
const CHAO := 236  ## y do chão de pedra
const ESPERA_PARA_SAIR := 1.2  ## segundos antes de aceitar o botão (não pula a tela sem querer)
const INTERVALO_FOGUETES := Vector2(0.30, 0.75)  ## sorteio do tempo entre dois foguetes
const GRAVIDADE_FAISCAS := 40.0
const ESCALA_SLIME := 2.0  ## a Slime Real aparece no dobro do tamanho
const CORES_FOGOS := [
	[Color("fff5d6"), Color("f2c641"), Color("b57f22")],  # ouro
	[Color("ffd6e2"), Color("ff94b4"), Color("e85d88")],  # rosa da slime
	[Color("e3fbff"), Color("7fe0f2"), Color("3a8fb7")],  # ciano
	[Color("eaffd9"), Color("9be36b"), Color("4f9a3a")],  # verde de poção
	[Color("f3e3ff"), Color("c38bff"), Color("7d4bc4")],  # roxo de magia
]
const ESTRELAS := 70

var _tempo := 0.0
var _proximo_foguete := 0.2
# {posicao, velocidade, altura_estouro, cores, rastro: Array[Vector2]}
var _foguetes: Array[Dictionary] = []
var _faiscas: Array[Dictionary] = []  # {posicao, velocidade, vida, vida_maxima, cores}
var _estrelas: Array[Vector3] = []  # x, y, fase do brilho
var _sorteio := RandomNumberGenerator.new()
var _textura_slime: Texture2D
var _textura_olhos: Texture2D
var _saindo := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sorteio.randomize()
	_textura_slime = SlimeReal.textura(load("res://arte/slime.png"), true)
	_textura_olhos = load("res://arte/olhos.png")
	for indice in ESTRELAS:
		_estrelas.append(
			Vector3(
				_sorteio.randi_range(0, int(TELA.x) - 1),
				_sorteio.randi_range(0, 150),
				_sorteio.randf() * TAU
			)
		)
	# Abre com uma salva de três
	for indice in 3:
		_lancar_foguete(80.0 + indice * 160.0 + _sorteio.randf_range(-30.0, 30.0))


func _process(delta: float) -> void:
	_tempo += delta
	_proximo_foguete -= delta
	if _proximo_foguete <= 0.0:
		_proximo_foguete = _sorteio.randf_range(INTERVALO_FOGUETES.x, INTERVALO_FOGUETES.y)
		_lancar_foguete(_sorteio.randf_range(40.0, TELA.x - 40.0))
		if _sorteio.randf() < 0.3:
			_lancar_foguete(_sorteio.randf_range(40.0, TELA.x - 40.0))
	_atualizar_foguetes(delta)
	_atualizar_faiscas(delta)
	if _tempo > ESPERA_PARA_SAIR and not _saindo:
		if Input.is_action_just_pressed("confirmar") or Input.is_action_just_pressed("voltar_menu"):
			_sair()
	queue_redraw()


func _unhandled_input(evento: InputEvent) -> void:
	if (
		_tempo > ESPERA_PARA_SAIR
		and not _saindo
		and evento is InputEventMouseButton
		and evento.pressed
	):
		_sair()


func _sair() -> void:
	_saindo = true
	var jogo := get_node_or_null("/root/Jogo")
	if jogo and jogo.som_interface:
		jogo.som_interface.tocar_confirmar()
	var destino: String = jogo.destino_depois_agradecimentos if jogo else "res://cenas/inicio.tscn"
	get_tree().change_scene_to_file.call_deferred(destino)


# --- Fogos ----------------------------------------------------------------------


func _lancar_foguete(x: float) -> void:
	(
		_foguetes
		. append(
			{
				"posicao": Vector2(x, CHAO),
				"velocidade":
				Vector2(_sorteio.randf_range(-12.0, 12.0), _sorteio.randf_range(-215.0, -165.0)),
				"altura_estouro": _sorteio.randf_range(28.0, 95.0),
				"cores": CORES_FOGOS[_sorteio.randi_range(0, CORES_FOGOS.size() - 1)],
				"rastro": [] as Array[Vector2],
			}
		)
	)
	SomJogo.tocar(self, "fogos_subida", 0.15)


func _atualizar_foguetes(delta: float) -> void:
	for indice in range(_foguetes.size() - 1, -1, -1):
		var foguete := _foguetes[indice]
		var rastro: Array[Vector2] = foguete["rastro"]
		rastro.push_front(foguete["posicao"])
		if rastro.size() > 6:
			rastro.pop_back()
		foguete["velocidade"] += Vector2(0.0, 60.0) * delta
		foguete["posicao"] += foguete["velocidade"] * delta
		if foguete["posicao"].y <= foguete["altura_estouro"] or foguete["velocidade"].y > -40.0:
			_estourar(foguete["posicao"], foguete["cores"])
			_foguetes.remove_at(indice)


## Estouro: anel de faíscas (às vezes dois anéis, um dentro do outro) que caem e piscam no fim
func _estourar(centro: Vector2, cores: Array) -> void:
	var quantidade := _sorteio.randi_range(34, 52)
	var velocidade_anel := _sorteio.randf_range(80.0, 120.0)
	var dois_aneis := _sorteio.randf() < 0.35
	for indice in quantidade:
		var angulo := TAU * float(indice) / quantidade + _sorteio.randf_range(-0.08, 0.08)
		var velocidade := velocidade_anel * _sorteio.randf_range(0.85, 1.1)
		if dois_aneis and indice % 2 == 1:
			velocidade *= 0.5
		var vida := _sorteio.randf_range(1.0, 1.6)
		(
			_faiscas
			. append(
				{
					"posicao": centro,
					"velocidade": Vector2.from_angle(angulo) * velocidade,
					"vida": vida,
					"vida_maxima": vida,
					"cores": cores,
				}
			)
		)
	SomJogo.tocar(self, "fogos_estouro", 0.2)


func _atualizar_faiscas(delta: float) -> void:
	for indice in range(_faiscas.size() - 1, -1, -1):
		var faisca := _faiscas[indice]
		faisca["vida"] -= delta
		if faisca["vida"] <= 0.0:
			_faiscas.remove_at(indice)
			continue
		var velocidade: Vector2 = faisca["velocidade"]
		velocidade *= pow(0.35, delta)  # resistência do ar: abre rápido e quase para
		velocidade.y += GRAVIDADE_FAISCAS * delta
		faisca["velocidade"] = velocidade
		faisca["posicao"] += velocidade * delta


# --- Desenho --------------------------------------------------------------------


func _draw() -> void:
	_desenhar_ceu()
	_desenhar_fogos()
	_desenhar_chao()
	_desenhar_slime()
	_desenhar_textos()


func _desenhar_ceu() -> void:
	draw_rect(Rect2(Vector2.ZERO, TELA), Color("120c1f"))
	for faixa in 6:
		draw_rect(
			Rect2(0, 130 + faixa * 18, TELA.x, 18),
			Color("120c1f").lerp(Color("2a1f45"), float(faixa + 1) / 6.0)
		)
	for estrela: Vector3 in _estrelas:
		var brilho := 0.35 + 0.65 * (0.5 + 0.5 * sin(_tempo * 2.2 + estrela.z))
		draw_rect(Rect2(estrela.x, estrela.y, 1, 1), Color(Paleta.NUVEM_LUZ, brilho * 0.8))


func _desenhar_fogos() -> void:
	for foguete: Dictionary in _foguetes:
		var rastro: Array[Vector2] = foguete["rastro"]
		for indice in rastro.size():
			var cor: Color = (foguete["cores"] as Array)[mini(indice / 2, 2)]
			draw_rect(
				Rect2(rastro[indice].round(), Vector2.ONE),
				Color(cor, 1.0 - float(indice) / rastro.size())
			)
		draw_rect(
			Rect2((foguete["posicao"] as Vector2).round() - Vector2.ONE, Vector2(2, 2)), Color.WHITE
		)
	for faisca: Dictionary in _faiscas:
		var progresso := 1.0 - float(faisca["vida"]) / float(faisca["vida_maxima"])
		var cores: Array = faisca["cores"]
		var cor: Color = (
			cores[0] if progresso < 0.2 else (cores[1] if progresso < 0.6 else cores[2])
		)
		# No fim elas piscam (estalinhos)
		if progresso > 0.75 and int((_tempo + float(faisca["vida_maxima"])) * 20.0) % 2 == 0:
			continue
		var posicao := (faisca["posicao"] as Vector2).round()
		draw_rect(Rect2(posicao, Vector2(2, 2) if progresso < 0.3 else Vector2.ONE), cor)
		if progresso < 0.5:
			# Cauda curta na direção contrária ao movimento enquanto ainda está rápida
			var cauda := (posicao - (faisca["velocidade"] as Vector2).normalized() * 1.5).round()
			draw_rect(Rect2(cauda, Vector2.ONE), Color(cor, 0.6))


func _desenhar_chao() -> void:
	draw_rect(Rect2(0, CHAO, TELA.x, TELA.y - CHAO), Paleta.TERRA_MEIO)
	draw_rect(Rect2(0, CHAO, TELA.x, 1), Paleta.PEDRA_TOPO_CONTORNO)
	draw_rect(Rect2(0, CHAO + 1, TELA.x, 1), Paleta.PEDRA_TOPO_LUZ)
	draw_rect(Rect2(0, CHAO + 2, TELA.x, 3), Paleta.PEDRA_TOPO_MEIO)
	draw_rect(Rect2(0, CHAO + 5, TELA.x, 1), Paleta.PEDRA_TOPO_CONTORNO)
	for x in range(0, int(TELA.x), 23):
		draw_rect(Rect2(x + (x / 23 % 2) * 9, CHAO + 1, 1, 4), Paleta.PEDRA_TOPO_CONTORNO)
	# Poça de gosma dourada embaixo da slime
	var meio := TELA.x * 0.5
	draw_rect(Rect2(meio - 26, CHAO - 1, 52, 2), SlimeReal.OURO[0])
	draw_rect(Rect2(meio - 25, CHAO - 1, 50, 1), SlimeReal.OURO[2])
	draw_rect(Rect2(meio - 18, CHAO - 1, 10, 1), SlimeReal.OURO[3])


## Slime Real pulando de alegria no meio do chão (pulinho a cada 1,1 s), no dobro do tamanho
func _desenhar_slime() -> void:
	if _textura_slime == null or _textura_olhos == null:
		return
	var ciclo := fmod(_tempo, 1.1)
	var no_ar := ciclo < 0.5
	var altura := roundf(sin(ciclo / 0.5 * PI) * 10.0) if no_ar else 0.0
	var pose: int = (
		Slime.Pose.PULO_SUBIDA
		if no_ar
		else (Slime.Pose.POUSO if ciclo < 0.62 else Slime.Pose.IDLE_1)
	)
	var regiao := Rect2(
		pose * Slime.CELULA_SPRITE,
		(Slime.ESTAGIOS_TOTAL - 1) * Slime.CELULA_SPRITE,
		Slime.CELULA_SPRITE,
		Slime.CELULA_SPRITE
	)
	# Desenha em escala 2 com a origem no pé da slime (pixel 14, 25 do sprite)
	draw_set_transform(
		Vector2(roundf(TELA.x * 0.5), CHAO - altura * ESCALA_SLIME),
		0.0,
		Vector2(ESCALA_SLIME, ESCALA_SLIME)
	)
	var destino := Rect2(-14.0, -25.0, Slime.CELULA_SPRITE, Slime.CELULA_SPRITE)
	draw_texture_rect_region(_textura_slime, destino, regiao)
	# Olhos acompanham o topo do corpo (no menu, parada, ficam 9 px acima do pé)
	var regiao_parada := Rect2(
		Slime.Pose.IDLE_1 * Slime.CELULA_SPRITE,
		regiao.position.y,
		Slime.CELULA_SPRITE,
		Slime.CELULA_SPRITE
	)
	var subida_do_topo := (
		SlimeReal.topo_da_cabeca(regiao).y - SlimeReal.topo_da_cabeca(regiao_parada).y
	)
	var centro_olhos := Vector2(1.0, -9.0 + roundf(subida_do_topo * 0.6))
	draw_texture_rect_region(
		_textura_olhos,
		Rect2(centro_olhos - Vector2(8, 5), Vector2(16, 10)),
		Rect2(4 * 16, 0, 16, 10)
	)
	var topo := SlimeReal.topo_da_cabeca(regiao)
	SlimeReal.desenhar_coroa(self, destino.position + topo)
	draw_set_transform(Vector2.ZERO)


func _desenhar_textos() -> void:
	var sombra := Paleta.INTERFACE_SOMBRA
	var pulso := 0.5 + 0.5 * sin(_tempo * 4.0)
	FontePixel.desenhar(
		self,
		tr("PARABÉNS!"),
		Vector2(0, 118),
		Paleta.OURO_LUZ.lerp(Color.WHITE, pulso * 0.4),
		3,
		HORIZONTAL_ALIGNMENT_CENTER,
		TELA.x,
		sombra,
		true
	)
	FontePixel.desenhar(
		self,
		tr("VOCÊ FEZ TODAS AS CONQUISTAS"),
		Vector2(0, 144),
		Paleta.INTERFACE_TEXTO,
		1,
		HORIZONTAL_ALIGNMENT_CENTER,
		TELA.x,
		sombra,
		true
	)
	FontePixel.desenhar(
		self,
		tr("OBRIGADO POR JOGAR!"),
		Vector2(0, 156),
		Paleta.SLIME_LUZ,
		1,
		HORIZONTAL_ALIGNMENT_CENTER,
		TELA.x,
		sombra,
		true
	)
	# Recompensa, à esquerda e à direita da slime
	FontePixel.desenhar(
		self,
		tr("SLIME DOURADA\nDESBLOQUEADA"),
		Vector2(24, 206),
		Paleta.OURO_LUZ,
		1,
		HORIZONTAL_ALIGNMENT_LEFT,
		0.0,
		sombra,
		true
	)
	FontePixel.desenhar(
		self,
		tr("COROA, CORPO E\nRASTRO DOURADOS"),
		Vector2(TELA.x - 24.0 - 150.0, 206),
		Paleta.INTERFACE_TEXTO_SUAVE,
		1,
		HORIZONTAL_ALIGNMENT_RIGHT,
		150.0,
		sombra,
		true
	)
	if _tempo > ESPERA_PARA_SAIR:
		EstiloInterface.desenhar_rodape(
			self, [[EstiloInterface.rotulo_dica(self, "confirmar"), tr("PROSSEGUIR")]], 256.0
		)
