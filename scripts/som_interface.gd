class_name SomInterface
extends Node
## Sons sutis de navegação dos menus e avisos, sintetizados em memória (PCM 16-bit)
## e tocados no barramento Master — reagem imediatamente ao ajuste de Volume nas Opções.

const TAXA_AMOSTRAGEM := 22050

var _tocar_navegacao: AudioStreamPlayer
var _tocar_efeito: AudioStreamPlayer
var _som_mover: AudioStreamWAV
var _som_confirmar: AudioStreamWAV
var _som_voltar: AudioStreamWAV
var _som_ajuste: AudioStreamWAV
var _som_conquista: AudioStreamWAV


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_tocar_navegacao = AudioStreamPlayer.new()
	_tocar_navegacao.bus = &"Master"
	add_child(_tocar_navegacao)

	_tocar_efeito = AudioStreamPlayer.new()
	_tocar_efeito.bus = &"Master"
	add_child(_tocar_efeito)

	_som_mover = _criar_tom_deslizante(520.0, 640.0, 0.036, 0.16)
	_som_ajuste = _criar_tom_deslizante(660.0, 740.0, 0.030, 0.16)
	_som_voltar = _criar_tom_deslizante(440.0, 290.0, 0.068, 0.18)
	_som_confirmar = _criar_sequencia(
		[
			[587.33, 0.045, 0.18],
			[880.0, 0.075, 0.18],
		]
	)
	_som_conquista = _criar_sequencia(
		[
			[523.25, 0.055, 0.18],
			[659.25, 0.055, 0.18],
			[783.99, 0.060, 0.19],
			[1046.50, 0.130, 0.20],
		]
	)


func tocar_mover() -> void:
	_disparar(_tocar_navegacao, _som_mover)


func tocar_confirmar() -> void:
	_disparar(_tocar_efeito, _som_confirmar)


func tocar_voltar() -> void:
	_disparar(_tocar_efeito, _som_voltar)


func tocar_ajuste() -> void:
	_disparar(_tocar_navegacao, _som_ajuste)


func tocar_conquista() -> void:
	_disparar(_tocar_efeito, _som_conquista)


func _disparar(reprodutor: AudioStreamPlayer, fluxo: AudioStreamWAV) -> void:
	if reprodutor == null or fluxo == null or DisplayServer.get_name() == "headless":
		return
	reprodutor.stream = fluxo
	reprodutor.play()


## Onda triangular suave com rampa de ataque e decaimento para evitar estalos
func _criar_tom_deslizante(
	frequencia_inicial: float, frequencia_final: float, duracao: float, ganho: float
) -> AudioStreamWAV:
	var total_amostras := maxi(1, int(duracao * float(TAXA_AMOSTRAGEM)))
	var dados := PackedByteArray()
	dados.resize(total_amostras * 2)
	var fase_onda := 0.0
	for indice in total_amostras:
		var progresso := float(indice) / float(total_amostras)
		var frequencia := lerpf(frequencia_inicial, frequencia_final, progresso)
		fase_onda += frequencia / float(TAXA_AMOSTRAGEM)
		var fracao := fase_onda - floorf(fase_onda)
		var onda_triangular := 4.0 * absf(fracao - 0.5) - 1.0
		var ataque := minf(1.0, progresso * 14.0)
		var decaimento := pow(1.0 - progresso, 1.4)
		var amostra := clampf(onda_triangular * ganho * ataque * decaimento, -1.0, 1.0)
		dados.encode_s16(indice * 2, int(roundf(amostra * 32767.0)))
	return _empacotar_onda(dados)


## Sequência de notas curtas: cada item é [frequencia_hz, duracao_segundos, ganho]
func _criar_sequencia(notas: Array) -> AudioStreamWAV:
	var dados := PackedByteArray()
	for nota: Array in notas:
		var frequencia: float = nota[0]
		var duracao: float = nota[1]
		var ganho: float = nota[2]
		var total_amostras := maxi(1, int(duracao * float(TAXA_AMOSTRAGEM)))
		var inicio_bytes := dados.size()
		dados.resize(inicio_bytes + total_amostras * 2)
		var fase_onda := 0.0
		for indice in total_amostras:
			var progresso := float(indice) / float(total_amostras)
			fase_onda += frequencia / float(TAXA_AMOSTRAGEM)
			var fracao := fase_onda - floorf(fase_onda)
			var onda_triangular := 4.0 * absf(fracao - 0.5) - 1.0
			var onda_seno := sin(fase_onda * TAU)
			var timbre := onda_triangular * 0.65 + onda_seno * 0.35
			var ataque := minf(1.0, progresso * 16.0)
			var decaimento := pow(1.0 - progresso, 1.25)
			var amostra := clampf(timbre * ganho * ataque * decaimento, -1.0, 1.0)
			dados.encode_s16(inicio_bytes + indice * 2, int(roundf(amostra * 32767.0)))
	return _empacotar_onda(dados)


func _empacotar_onda(dados: PackedByteArray) -> AudioStreamWAV:
	var onda := AudioStreamWAV.new()
	onda.format = AudioStreamWAV.FORMAT_16_BITS
	onda.mix_rate = TAXA_AMOSTRAGEM
	onda.stereo = false
	onda.data = dados
	return onda
