extends SceneTree
## Gera os efeitos sonoros do jogo em res://arte/sons/*.wav (PCM 16 bits mono, 44,1 kHz),
## sintetizados do zero no estilo sfxr: vozes de onda com deslize de tom, envelope e vibrato,
## e ruído filtrado (filtro de variáveis de estado) para sopros e estalos.
## Quem toca é scripts/som_jogo.gd; os nomes dos arquivos são os nomes dos sons.
##
## Uso: godot --headless --path . -s tools/gerar_sons.gd
## Depois: godot --headless --path . --import  (para o Godot importar os .wav novos)

const TAXA_AMOSTRAGEM := 44100
const PASTA := "res://arte/sons/"

const DO_4 := 261.63
const MI_4 := 329.63
const FA_4 := 349.23
const FA_SUSTENIDO_4 := 369.99
const SOL_4 := 392.00
const LA_4 := 440.00
const SI_4 := 493.88
const DO_5 := 523.25
const RE_5 := 587.33
const MI_5 := 659.25
const SOL_5 := 783.99
const LA_5 := 880.00
const SI_5 := 987.77
const DO_6 := 1046.50
const RE_6 := 1174.66
const MI_6 := 1318.51
const SOL_6 := 1567.98
const DO_7 := 2093.00
const MI_7 := 2637.02
const SOL_7 := 3135.96

var _amostras := PackedFloat32Array()
var _gerador_aleatorio := RandomNumberGenerator.new()


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PASTA))
	_gerador_aleatorio.seed = 2026
	_gerar("pulo", 0.16, _pulo, 0.55)
	_gerar("atravessar", 0.42, _atravessar, 0.6)
	_gerar("chave", 0.42, _chave, 0.55)
	_gerar("pixel_pego", 0.6, _pixel_pego, 0.55)
	_gerar("pixel_fugindo", 1.75, _pixel_fugindo, 0.6)
	_gerar("cadeado", 0.62, _cadeado, 0.7)
	_gerar("fim_fechado", 1.3, _fim_fechado, 0.45)
	_gerar("fim_prata", 1.1, _fim_prata, 0.6)
	_gerar("fim_ouro", 1.6, _fim_ouro, 0.65)
	_gerar("fim_pixel_perfeito", 2.4, _fim_pixel_perfeito, 0.65)
	_gerar("fogos_subida", 0.55, _fogos_subida, 0.35)
	_gerar("fogos_estouro", 1.2, _fogos_estouro, 0.6)
	_gerar("morte", 0.24, _morte, 0.5)
	_gerar("passagem_fechando", 1.2, _passagem_fechando, 0.6)
	_gerar("passagem_descoberta", 1.5, _passagem_descoberta, 0.6)
	# sons novos entram no fim: o sorteio do ruído dos de cima continua igual
	_gerar("passagem_trocando", 0.3, _passagem_trocando, 0.4)
	_gerar("descarga", 1.4, _descarga, 0.55)
	quit()


func _gerar(nome: String, duracao: float, compor: Callable, pico: float) -> void:
	_amostras = PackedFloat32Array()
	_amostras.resize(int(duracao * TAXA_AMOSTRAGEM))
	compor.call()
	# Normaliza para o pico pedido (sons do jogo equilibrados entre si) com saturação suave
	var maior := 0.0001
	for amostra in _amostras:
		maior = maxf(maior, absf(amostra))
	var dados := PackedByteArray()
	dados.resize(_amostras.size() * 2)
	var total := _amostras.size()
	for indice in total:
		var amostra := tanh(_amostras[indice] / maior * 1.2) / tanh(1.2) * pico
		# Últimos 5 ms descem a zero: sem estalo no fim
		amostra *= minf(1.0, float(total - indice) / (0.005 * TAXA_AMOSTRAGEM))
		dados.encode_s16(indice * 2, int(roundf(clampf(amostra, -1.0, 1.0) * 32767.0)))
	var onda := AudioStreamWAV.new()
	onda.format = AudioStreamWAV.FORMAT_16_BITS
	onda.mix_rate = TAXA_AMOSTRAGEM
	onda.stereo = false
	onda.data = dados
	var caminho := PASTA + nome + ".wav"
	var erro := onda.save_to_wav(caminho)
	print("%s %s (%.2f s)" % ["gerado" if erro == OK else "ERRO ao gravar", caminho, duracao])


# --- Sons -----------------------------------------------------------------------


## Pulo: "blup" de gosma subindo, com um respingo curto no começo
func _pulo() -> void:
	_voz(0.0, 0.13, 210.0, 560.0, "seno", 1.0, 0.004, 1.6)
	_voz(0.0, 0.10, 420.0, 1100.0, "triangulo", 0.25, 0.004, 2.0)
	_ruido(0.0, 0.05, 2400.0, 900.0, 0.35, 2.5)


## Morte da slime: "splot" curto e molhado (tom caindo + ruído abafado), sem drama
func _morte() -> void:
	_voz(0.0, 0.16, 520.0, 120.0, "seno", 1.0, 0.003, 1.8)
	_voz(0.0, 0.08, 1040.0, 300.0, "triangulo", 0.2, 0.002, 2.2)
	_ruido(0.0, 0.12, 1800.0, 350.0, 0.45, 2.2)
	_voz(0.12, 0.10, 260.0, 90.0, "seno", 0.35, 0.002, 2.0)  # gotinhas caindo


## Atravessar o Portal de Gosma: sopro que sobe (ruído varrendo o filtro) + glissando borbulhante
func _atravessar() -> void:
	_ruido(0.0, 0.40, 350.0, 4200.0, 0.9, 0.9, 0.06)
	_voz(0.0, 0.36, 180.0, 900.0, "triangulo", 0.55, 0.03, 1.2, 0.12, 22.0)
	_voz(0.02, 0.30, 360.0, 1800.0, "seno", 0.25, 0.03, 1.4, 0.08, 31.0)
	_voz(0.30, 0.10, 700.0, 300.0, "seno", 0.35, 0.003, 2.0)  # "plop" da saída


## Chave pega: duas notas de moedinha + cintilado, uma oitava abaixo do agudo de moeda (o original
## soava fino demais)
func _chave() -> void:
	_voz(0.0, 0.08, SI_4, SI_4, "pulso", 0.5, 0.002, 0.6)
	_voz(0.07, 0.32, MI_5, MI_5, "pulso", 0.5, 0.002, 1.6)
	_voz(0.07, 0.32, MI_6, MI_6, "seno", 0.15, 0.002, 2.2)
	_voz(0.16, 0.20, SOL_6, SOL_6, "seno", 0.12, 0.002, 2.5)


## Pixel Prismático encostado: arpejo de sininhos subindo rápido
func _pixel_pego() -> void:
	var notas := [DO_6, MI_6, SOL_6, DO_7, MI_7]
	for indice in notas.size():
		var inicio := indice * 0.045
		_sino(inicio, 0.45 - inicio, notas[indice], 0.6)
	_voz(0.0, 0.12, 300.0, 900.0, "triangulo", 0.25, 0.003, 1.5)


## Pixel Prismático fugindo: tremor (trinado nervoso) e depois "uiii" subindo em ziguezague até
## sumir.
## Tocado na posição dele (estéreo): dá para ouvir de que lado da tela ele foi embora.
func _pixel_fugindo() -> void:
	# 0,40 s de tremor, como na animação (PixelPerdido.TREMOR_EMBORA)
	var passo := 0.04
	var tempo := 0.0
	var alto := false
	while tempo < 0.40:
		_voz(
			tempo,
			passo,
			SOL_6 if alto else MI_6,
			SOL_6 if alto else MI_6,
			"pulso",
			0.35,
			0.002,
			0.4
		)
		alto = not alto
		tempo += passo
	# Sobe acelerando com vibrato no ritmo do ziguezague (sin(subida * 14))
	_voz(0.40, 1.30, 700.0, 3200.0, "triangulo", 0.75, 0.02, 1.1, 0.10, 14.0 / TAU * 2.0)
	_voz(0.40, 1.30, 1400.0, 6400.0, "seno", 0.18, 0.02, 1.3, 0.10, 14.0 / TAU * 2.0)
	# Faíscas que ficam para trás
	for indice in 9:
		var inicio := 0.45 + indice * 0.12
		_sino(
			inicio,
			0.12,
			_gerador_aleatorio.randf_range(2500.0, 4200.0),
			0.18 * (1.0 - indice / 10.0)
		)


## Cadeado destrancando: "tric-TRAC" metálico, baque da lingueta e um brilhinho de abertura
func _cadeado() -> void:
	_estalo_metal(0.0, 0.55)
	_estalo_metal(0.11, 1.0)
	_voz(0.11, 0.12, 180.0, 90.0, "seno", 0.7, 0.002, 2.0)  # baque
	_ruido(0.11, 0.05, 900.0, 400.0, 0.4, 2.0)
	_sino(0.24, 0.36, SOL_6, 0.35)
	_sino(0.30, 0.32, DO_7, 0.30)


## Fogos (tela de agradecimentos): assobio do foguete subindo, com chiado de pólvora
func _fogos_subida() -> void:
	_voz(0.0, 0.52, 900.0, 2600.0, "seno", 0.5, 0.04, 0.6, 0.015, 30.0)
	_ruido(0.0, 0.50, 3000.0, 6000.0, 0.35, 0.8, 0.03)


## Fogos: estouro grave e depois a chuva de estalinhos de faísca
func _fogos_estouro() -> void:
	_ruido(0.0, 0.35, 700.0, 120.0, 1.0, 2.2)
	_voz(0.0, 0.25, 140.0, 50.0, "seno", 0.9, 0.002, 2.0)
	for indice in 22:
		var inicio := 0.12 + _gerador_aleatorio.randf() * 0.95
		_ruido(inicio, 0.025, 5000.0, 3500.0, 0.35 * (1.0 - inicio * 0.6), 3.0)


## Passagem fechada (chegou tarde, não passa de fase): "ah, não deu" gentil, sem deboche. Três
## notas descendo em lá menor com timbre de sino suave (seno + triângulo uma oitava abaixo, sem onda
## quadrada) e a última soando mais com um vibrato leve
func _fim_fechado() -> void:
	var notas := [MI_5, DO_5]
	for indice in notas.size():
		_nota_suave(indice * 0.22, 0.40, notas[indice], 0.0)
	_nota_suave(0.44, 0.85, LA_4, 0.012)


## Nota de sino suave: ataque macio, queda longa e um triângulo grave por baixo dando corpo
func _nota_suave(inicio: float, duracao: float, frequencia: float, vibrato: float) -> void:
	_voz(inicio, duracao, frequencia, frequencia * 0.995, "seno", 0.6, 0.012, 1.6, vibrato, 5.0)
	var grave := frequencia * 0.5
	_voz(inicio, duracao, grave, grave, "triangulo", 0.3, 0.02, 1.8, vibrato, 5.0)


## Prata: fanfarra curta e simpática
func _fim_prata() -> void:
	_nota_fanfarra(0.0, 0.10, SOL_4)
	_nota_fanfarra(0.10, 0.10, DO_5)
	_nota_fanfarra(0.20, 0.10, MI_5)
	_nota_fanfarra(0.30, 0.75, RE_5, 0.7)
	_nota_fanfarra(0.30, 0.75, SOL_5, 0.8)
	_voz(0.30, 0.70, SOL_4 * 0.5, SOL_4 * 0.5, "triangulo", 0.55, 0.01, 1.2)


## Ouro: fanfarra cheia, acorde maior que fica soando, com brilho por cima
func _fim_ouro() -> void:
	var subida := [DO_5, MI_5, SOL_5]
	for indice in subida.size():
		_nota_fanfarra(indice * 0.09, 0.09, subida[indice])
	_nota_fanfarra(0.27, 0.09, SOL_5)
	_nota_fanfarra(0.38, 1.15, DO_6, 0.9)
	_nota_fanfarra(0.38, 1.15, SOL_5, 0.55)
	_nota_fanfarra(0.38, 1.15, MI_5, 0.5)
	_voz(0.38, 1.10, DO_4 * 0.5, DO_4 * 0.5, "triangulo", 0.7, 0.01, 1.0)
	_sino(0.42, 0.6, DO_7, 0.25)
	_sino(0.52, 0.6, SOL_7, 0.18)


## Pixel Perfeito: a fanfarra do ouro um tom acima, emendando num arpejo de sininhos do pixel
func _fim_pixel_perfeito() -> void:
	var tom := RE_5 / DO_5
	var subida := [DO_5, MI_5, SOL_5, DO_6]
	for indice in subida.size():
		_nota_fanfarra(indice * 0.08, 0.08, subida[indice] * tom)
	_nota_fanfarra(0.34, 1.5, DO_6 * tom, 0.9)
	_nota_fanfarra(0.34, 1.5, SOL_5 * tom, 0.55)
	_nota_fanfarra(0.34, 1.5, MI_5 * tom, 0.5)
	_voz(0.34, 1.5, RE_5 * 0.25, RE_5 * 0.25, "triangulo", 0.7, 0.01, 0.9)
	# Arpejo de Ré maior (a tonalidade da fanfarra) subindo duas oitavas
	var intervalos := [1.0, 1.26, 1.5, 2.0, 2.52, 3.0]
	for indice in intervalos.size():
		_sino(0.45 + indice * 0.07, 0.9, RE_6 * intervalos[indice], 0.28)
	for indice in 6:
		_sino(1.0 + indice * 0.09, 0.4, _gerador_aleatorio.randf_range(2800.0, 4600.0), 0.12)


# --- Instrumentos ---------------------------------------------------------------


## Nota de fanfarra: pulso de 8 bits com um triângulo uma oitava abaixo (corpo), quase sem queda
func _nota_fanfarra(inicio: float, duracao: float, frequencia: float, volume := 0.75) -> void:
	_voz(
		inicio,
		duracao,
		frequencia,
		frequencia,
		"pulso",
		volume * 0.45,
		0.004,
		0.5,
		0.004 if duracao > 0.3 else 0.0,
		6.0
	)
	_voz(inicio, duracao, frequencia * 0.5, frequencia * 0.5, "triangulo", volume * 0.5, 0.004, 0.6)


## Sininho: seno com harmônico inarmônico, ataque seco e queda longa
func _sino(inicio: float, duracao: float, frequencia: float, volume: float) -> void:
	_voz(inicio, duracao, frequencia, frequencia, "seno", volume, 0.001, 3.0)
	_voz(
		inicio,
		duracao * 0.6,
		frequencia * 2.76,
		frequencia * 2.76,
		"seno",
		volume * 0.3,
		0.001,
		4.0
	)


## Passagem fechando (o ralo desliga ao passar da prata): lâmpada de holofote falhando. Estalo, dois
## "zzt" de zumbido elétrico, e o relé desarmando com a energia caindo. Os tempos batem com a
## piscada do ralo (Ralo.PISCADAS_FECHANDO)
func _passagem_fechando() -> void:
	_estalo_eletrico(0.0, 0.5)
	_zumbido_eletrico(0.07, 0.10, 0.55)
	_estalo_eletrico(0.17, 0.6)
	_zumbido_eletrico(0.26, 0.08, 0.8)
	_estalo_eletrico(0.34, 0.4)
	# 0,40 s: relé desarmando ("TCHUNK") e a energia descendo até sumir
	_voz(0.40, 0.14, 110.0, 45.0, "seno", 1.0, 0.002, 2.0)
	_ruido(0.40, 0.08, 1800.0, 300.0, 0.6, 2.0)
	_estalo_eletrico(0.40, 0.8)
	_voz(0.42, 0.75, 120.0, 28.0, "quadrada", 0.16, 0.01, 1.6)
	_voz(0.42, 0.75, 240.0, 56.0, "seno", 0.18, 0.01, 1.8)
	# Filamento esfriando: chiadinho que some
	_ruido(0.45, 0.5, 4200.0, 2500.0, 0.06, 2.5)


## Luz do ralo trocando para a passagem normal (passou do ouro): piscada leve, o filamento falha
## uma vez e volta na cor nova. Só a lâmpada (estalos e zumbido), curto e discreto, sem o relé
## grave da passagem_fechando. Batidas com Ralo.PISCADA_TROCANDO (0,05 s falha, 0,10 s volta)
func _passagem_trocando() -> void:
	_estalo_eletrico(0.0, 0.18)
	_zumbido_eletrico(0.0, 0.05, 0.25)
	_estalo_eletrico(0.10, 0.25)
	_zumbido_eletrico(0.10, 0.10, 0.2)


## Fim da 3ª run, a fase é lavada: descarga do laboratório. Redemoinho de água descendo (ruído
## com o corte caindo em ondas), bolhas subindo no meio e um "glup" grave quando o ralo engole tudo
func _descarga() -> void:
	for indice in 12:
		var progresso := float(indice) / 12.0
		var corte := lerpf(2600.0, 500.0, progresso)
		_ruido(indice * 0.085, 0.2, corte, corte * 0.7, 0.55 * (1.0 - progresso * 0.5), 1.0, 0.04)
	for indice in 10:
		var inicio_bolha := 0.12 + indice * 0.09 + _gerador_aleatorio.randf_range(0.0, 0.04)
		var tom := _gerador_aleatorio.randf_range(380.0, 720.0) * (1.0 - indice * 0.04)
		_voz(inicio_bolha, 0.05, tom, tom * 1.9, "seno", 0.3, 0.002, 1.2)
	_voz(1.05, 0.16, 260.0, 120.0, "seno", 0.6, 0.006, 1.4)
	_voz(1.05, 0.16, 520.0, 240.0, "triangulo", 0.15, 0.006, 1.8)


## Passagem secreta descoberta (parede falsa revelada): a pedra falsa desmorona (estrondo grave com
## pedrinhas estalando) e um arpejo misterioso de "achou um segredo" sobe por cima
func _passagem_descoberta() -> void:
	_ruido(0.0, 0.55, 500.0, 140.0, 0.9, 1.4, 0.01)
	_voz(0.0, 0.5, 80.0, 48.0, "seno", 0.9, 0.006, 1.6)
	_voz(0.0, 0.35, 160.0, 90.0, "triangulo", 0.3, 0.006, 2.0)
	for pedrinha in 9:
		var inicio := 0.03 + _gerador_aleatorio.randf() * 0.5
		var corte := _gerador_aleatorio.randf_range(1800.0, 3600.0)
		_ruido(inicio, 0.02, corte, corte * 0.7, _gerador_aleatorio.randf_range(0.25, 0.5), 3.0)
	# Segredo: arpejo em mi menor com sétima, sinos suaves subindo
	var notas := [MI_5, SOL_5, SI_5, RE_6, MI_6]
	for indice in notas.size():
		_sino(0.28 + indice * 0.09, 0.9 - indice * 0.08, notas[indice], 0.32)


## Estalo elétrico seco (contato faiscando)
func _estalo_eletrico(inicio: float, volume: float) -> void:
	_ruido(inicio, 0.014, 5200.0, 2600.0, volume, 3.0)
	_voz(inicio, 0.02, 2300.0, 1700.0, "quadrada", volume * 0.2, 0.0005, 3.0)


## Zumbido de lâmpada acesa com mau contato: 120 Hz quadrado com harmônicos e chiado
func _zumbido_eletrico(inicio: float, duracao: float, volume: float) -> void:
	_voz(inicio, duracao, 120.0, 118.0, "quadrada", volume * 0.5, 0.003, 0.3)
	for harmonico: float in [2.0, 3.0, 5.0]:
		_voz(
			inicio,
			duracao,
			120.0 * harmonico,
			118.0 * harmonico,
			"seno",
			volume / harmonico,
			0.003,
			0.3
		)
	_ruido(inicio, duracao, 3500.0, 3000.0, volume * 0.3, 0.3)


## Estalo metálico: ruído agudo bem curto + parciais inarmônicas que somem rápido
func _estalo_metal(inicio: float, volume: float) -> void:
	_ruido(inicio, 0.03, 6000.0, 3000.0, volume, 3.0)
	for parcial: float in [1870.0, 2950.0, 4410.0]:
		_voz(inicio, 0.07, parcial, parcial * 0.98, "seno", volume * 0.35, 0.0005, 3.5)


# --- Síntese --------------------------------------------------------------------


## Uma voz de onda somada ao som: tom desliza (exponencial) de frequencia_inicial a
## frequencia_final, ataque linear e queda em potência (curva_queda baixa = sustenta
## mais), vibrato opcional. forma: "seno", "triangulo", "quadrada" ou "pulso" (25%)
func _voz(
	inicio: float,
	duracao: float,
	frequencia_inicial: float,
	frequencia_final: float,
	forma: String,
	volume: float,
	ataque: float,
	curva_queda: float,
	vibrato_profundidade := 0.0,
	vibrato_ritmo := 0.0
) -> void:
	var primeira := int(inicio * TAXA_AMOSTRAGEM)
	var total := int(duracao * TAXA_AMOSTRAGEM)
	var fase_onda := 0.0
	for indice in total:
		var destino := primeira + indice
		if destino >= _amostras.size():
			break
		var tempo := float(indice) / TAXA_AMOSTRAGEM
		var progresso := float(indice) / float(total)
		var frequencia := frequencia_inicial * pow(frequencia_final / frequencia_inicial, progresso)
		if vibrato_profundidade > 0.0:
			frequencia *= 1.0 + vibrato_profundidade * sin(TAU * vibrato_ritmo * tempo)
		fase_onda += frequencia / TAXA_AMOSTRAGEM
		var fracao := fase_onda - floorf(fase_onda)
		var valor := 0.0
		match forma:
			"seno":
				valor = sin(TAU * fracao)
			"triangulo":
				valor = 4.0 * absf(fracao - 0.5) - 1.0
			"quadrada":
				valor = 1.0 if fracao < 0.5 else -1.0
			"pulso":
				valor = 1.0 if fracao < 0.25 else -1.0
		var envelope := minf(1.0, tempo / maxf(ataque, 0.0001)) * pow(1.0 - progresso, curva_queda)
		_amostras[destino] += valor * volume * envelope


## Ruído branco passado num filtro passa-faixa cujo corte desliza de corte_inicial a corte_final
func _ruido(
	inicio: float,
	duracao: float,
	corte_inicial: float,
	corte_final: float,
	volume: float,
	curva_queda: float,
	ataque := 0.001
) -> void:
	var primeira := int(inicio * TAXA_AMOSTRAGEM)
	var total := int(duracao * TAXA_AMOSTRAGEM)
	var passa_baixa := 0.0
	var passa_faixa := 0.0
	var amortecimento := 0.9
	for indice in total:
		var destino := primeira + indice
		if destino >= _amostras.size():
			break
		var progresso := float(indice) / float(total)
		var corte := corte_inicial * pow(corte_final / corte_inicial, progresso)
		var coeficiente := 2.0 * sin(PI * minf(corte, TAXA_AMOSTRAGEM * 0.2) / TAXA_AMOSTRAGEM)
		var entrada := _gerador_aleatorio.randf_range(-1.0, 1.0)
		passa_baixa += coeficiente * passa_faixa
		var passa_alta := entrada - passa_baixa - amortecimento * passa_faixa
		passa_faixa += coeficiente * passa_alta
		var tempo := float(indice) / TAXA_AMOSTRAGEM
		var envelope := minf(1.0, tempo / maxf(ataque, 0.0001)) * pow(1.0 - progresso, curva_queda)
		_amostras[destino] += passa_faixa * volume * 2.0 * envelope
