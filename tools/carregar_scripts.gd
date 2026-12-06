extends SceneTree
## Carrega todos os scripts e cenas do projeto para o Godot compilar cada um: com `-d`, os avisos do
## GDScript saem no log (tools/verificar.sh os conta). Também procura o aviso de nó mais comum (o
## triângulo amarelo do editor): corpo ou área de colisão sem forma filha na cena, quando o script
## não roda no editor (@tool) para criá-la. Sai com código 1 se achar algum.
## Uso: godot --headless --path . -d -s tools/carregar_scripts.gd < /dev/null

const PASTAS_SCRIPTS := ["res://scripts", "res://tools"]
const PASTAS_CENAS := ["res://cenas", "res://cenas/placas", "res://fases", "res://tools"]
const TIPOS_COM_FORMA := [
	"Area2D", "StaticBody2D", "CharacterBody2D", "RigidBody2D", "AnimatableBody2D"
]
const TIPOS_DE_FORMA := ["CollisionShape2D", "CollisionPolygon2D"]


func _init() -> void:
	var avisos_de_no := 0
	for pasta: String in PASTAS_SCRIPTS:
		for arquivo in DirAccess.get_files_at(pasta):
			if arquivo.ends_with(".gd"):
				load(pasta.path_join(arquivo))
	for pasta: String in PASTAS_CENAS:
		for arquivo in DirAccess.get_files_at(pasta):
			if not arquivo.ends_with(".tscn"):
				continue
			var caminho := pasta.path_join(arquivo)
			var cena: PackedScene = load(caminho)
			if cena == null:
				print("ERRO não carregou ", caminho)
				avisos_de_no += 1
				continue
			avisos_de_no += _colisao_sem_forma(cena.get_state(), caminho)
	print("avisos de nó: %d" % avisos_de_no)
	quit(1 if avisos_de_no > 0 else 0)


## Nós de colisão definidos nesta cena sem CollisionShape2D/CollisionPolygon2D filho
func _colisao_sem_forma(estado: SceneState, caminho: String) -> int:
	var com_forma := {}
	for indice in estado.get_node_count():
		if String(estado.get_node_type(indice)) in TIPOS_DE_FORMA:
			com_forma[String(estado.get_node_path(indice, true))] = true
	var quantidade := 0
	for indice in estado.get_node_count():
		if not String(estado.get_node_type(indice)) in TIPOS_COM_FORMA:
			continue
		if estado.get_node_instance(indice) != null:
			continue  # instância de outra cena: a forma vem de lá (e aquela cena é verificada à parte)
		var script_no: Script = null
		for propriedade in estado.get_node_property_count(indice):
			if estado.get_node_property_name(indice, propriedade) == &"script":
				script_no = estado.get_node_property_value(indice, propriedade)
		if script_no != null and script_no.is_tool():
			continue  # cria a forma também no editor
		var caminho_no := String(estado.get_node_path(indice))
		if not com_forma.has(caminho_no):
			print(
				(
					"AVISO DE NÓ %s :: %s :: sem CollisionShape2D/CollisionPolygon2D filho"
					% [caminho, caminho_no]
				)
			)
			quantidade += 1
	return quantidade
