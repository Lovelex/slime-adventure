class_name SomJogo
extends Node
## Efeitos sonoros da gameplay (pulo, portal, chave, cadeado, Pixel Prismático, passagens e
## chegada com medalha).
## Os .wav vêm de tools/gerar_sons.gd (sintetizados, em res://arte/sons/). Vive no autoload Jogo;
## quem toca usa as funções estáticas, que não fazem nada sem o Jogo (scripts -s) ou em headless.
## Sons posicionais (AudioStreamPlayer2D) ficam pendurados num nó da cena: tocam de que lado da tela
## está a origem e acompanham ela se ela se mexer (Pixel Prismático fugindo).

const SONS := {
	"pulo": preload("res://arte/sons/pulo.wav"),
	"atravessar": preload("res://arte/sons/atravessar.wav"),
	"chave": preload("res://arte/sons/chave.wav"),
	"pixel_pego": preload("res://arte/sons/pixel_pego.wav"),
	"pixel_fugindo": preload("res://arte/sons/pixel_fugindo.wav"),
	"cadeado": preload("res://arte/sons/cadeado.wav"),
	"fim_fechado": preload("res://arte/sons/fim_fechado.wav"),
	"fim_prata": preload("res://arte/sons/fim_prata.wav"),
	"fim_ouro": preload("res://arte/sons/fim_ouro.wav"),
	"fim_pixel_perfeito": preload("res://arte/sons/fim_pixel_perfeito.wav"),
	"fogos_subida": preload("res://arte/sons/fogos_subida.wav"),
	"fogos_estouro": preload("res://arte/sons/fogos_estouro.wav"),
	"morte": preload("res://arte/sons/morte.wav"),
	"passagem_fechando": preload("res://arte/sons/passagem_fechando.wav"),
	"passagem_trocando": preload("res://arte/sons/passagem_trocando.wav"),
	"descarga": preload("res://arte/sons/descarga.wav"),
	"passagem_descoberta": preload("res://arte/sons/passagem_descoberta.wav"),
}
## Ajuste de cada som para a loudness por camada (máximo momentâneo EBU R128, medido nos .wav com
## tools/medir_sons.py): destaque -16 LUFS (chegadas, chave, pixel pego, passagem descoberta,
## descarga), médio -19 (atravessar, cadeado, passagem fechando, pixel fugindo), frequente/sutil -24
## (pulo, morte, piscada da lâmpada) e fogos -26 (muitos de uma vez). Som novo: medir e pôr aqui
const VOLUME_DB := {
	"fim_pixel_perfeito": -3.4,
	"fim_ouro": -3.1,
	"fim_prata": -2.0,
	"fim_fechado": -1.9,
	"chave": -3.7,
	"pixel_pego": -2.1,
	"passagem_descoberta": -0.7,
	"descarga": -3.7,
	"atravessar": -4.4,
	"cadeado": 2.3,
	"passagem_fechando": -1.4,
	"pixel_fugindo": -8.4,
	"pulo": -3.3,
	"morte": -3.9,
	"passagem_trocando": -3.0,
	"fogos_subida": -10.6,
	"fogos_estouro": -7.9,
}
const POLIFONIA := 4  ## o mesmo som pode se sobrepor (pulos seguidos) até este tanto
## Sons posicionais: até esta distância (px) do centro da tela ainda se ouve algo; a tela tem 480 px
const ALCANCE_POSICIONAL := 900.0
## multiplica o panning 2D do projeto (0,5): esquerda/direita bem nítidos
const FORCA_ESTEREO := 2.0

var _reprodutores := {}  # nome -> AudioStreamPlayer (sons sem posição)


func _ready() -> void:
	for nome: String in SONS:
		var reprodutor := AudioStreamPlayer.new()
		reprodutor.stream = SONS[nome]
		reprodutor.bus = &"Master"
		reprodutor.max_polyphony = POLIFONIA
		reprodutor.volume_db = VOLUME_DB.get(nome, 0.0)
		add_child(reprodutor)
		_reprodutores[nome] = reprodutor


## Toca um som sem posição. variacao_tom sorteia o tom em ±variacao_tom (pulos não soam iguais)
static func tocar(quem_chama: Node, nome: String, variacao_tom := 0.0) -> void:
	var som := _instancia(quem_chama)
	if som == null:
		return
	var reprodutor: AudioStreamPlayer = som._reprodutores[nome]
	reprodutor.pitch_scale = 1.0 + randf_range(-variacao_tom, variacao_tom)
	reprodutor.play()


## Toca um som posicional pendurado em `no` (deslocado de `deslocamento`): sai pelo lado da
## tela onde ele está e acompanha o nó. O tocador some sozinho no fim (ou junto com o nó).
static func tocar_em(
	quem_chama: Node, nome: String, no: Node2D, deslocamento := Vector2.ZERO
) -> void:
	if _instancia(quem_chama) == null or not is_instance_valid(no):
		return
	var reprodutor := AudioStreamPlayer2D.new()
	reprodutor.stream = SONS[nome]
	reprodutor.bus = &"Master"
	reprodutor.volume_db = VOLUME_DB.get(nome, 0.0)
	reprodutor.max_distance = ALCANCE_POSICIONAL
	reprodutor.attenuation = 1.0
	reprodutor.panning_strength = FORCA_ESTEREO
	reprodutor.position = deslocamento
	reprodutor.finished.connect(reprodutor.queue_free)
	no.add_child(reprodutor)
	reprodutor.play()


static func _instancia(quem_chama: Node) -> SomJogo:
	if (
		quem_chama == null
		or not quem_chama.is_inside_tree()
		or DisplayServer.get_name() == "headless"
	):
		return null
	var jogo := quem_chama.get_node_or_null("/root/Jogo")
	if jogo == null:
		return null
	return jogo.get("som_jogo") as SomJogo
