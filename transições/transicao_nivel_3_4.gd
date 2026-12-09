extends Control

@onready var video_player: VideoStreamPlayer = $VideoStreamPlayer

func _ready() -> void:
	# Garante que o vídeo toca assim que a cena abre
	video_player.play()

func _on_video_stream_player_finished() -> void:
	get_tree().change_scene_to_file("res://fase_4_volume.tscn")

# Permite pular o vídeo apertando ESPAÇO ou ENTER se der algum problema
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		get_tree().change_scene_to_file("res://fase_4_volume.tscn")
