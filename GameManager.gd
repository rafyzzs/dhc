extends Node

# Variáveis globais de estado
var error_count: int = 0
var time_elapsed: float = 0.0
var current_level_index: int = 0

# Array contendo o caminho para cada tela de interface, na ordem do jogo
var levels: Array[String] = [
	"res://fase_1_login.tscn",
	"res://fase_2.tscn",
	"res://fase_3_volume.tscn"
]

func _process(delta: float) -> void:
	# O _process roda a cada frame. Somar o delta cria um cronômetro perfeito.
	time_elapsed += delta

# Função chamada quando o jogador cai em uma "pegadinha" de usabilidade
func register_error() -> void:
	error_count += 1
	print("Erro cometido! Total: ", error_count)

# Função chamada quando o jogador consegue passar da tela
func advance_level() -> void:
	current_level_index += 1
	
	if current_level_index < levels.size():
		get_tree().change_scene_to_file(levels[current_level_index])
	else:
		print("Fim do jogo! Você chegou na última tela.")
		# get_tree().change_scene_to_file("res://tela_final.tscn")

# Reseta o estado para um novo jogo
func reset_game() -> void:
	error_count = 0
	time_elapsed = 0.0
	current_level_index = 0
	get_tree().change_scene_to_file(levels[0])
