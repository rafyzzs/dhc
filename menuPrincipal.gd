extends VideoStreamPlayer

@onready var bola = $TextureRect/bolaRealista
@onready var botao = $TextureRect/botaoAgora
@onready var posicaoInicialBolax = bola.position.x
@onready var posicaoInicialBolay = bola. position.y
@onready var posicaoInicialBotao = botao.position.x

func _on_botao_nivel_1_pressed() -> void:
	get_tree().change_scene_to_file("res://transições/transicao_intro_nivel_1.tscn")

func _on_botao_jogar_pressed() -> void:
	var tween = create_tween()
	
	#Mover a bola para a esquerda
	tween.tween_property(bola, "position:x", posicaoInicialBolax - 1800, 1.0)
	tween.tween_property(bola, "position:y", posicaoInicialBolay + 600, 0.1)
	#Pausa de 1 segundo 
	tween.tween_interval(1.0)
	
	#Bola aparecendo no outro lado
	tween.tween_property(bola, "position:x", posicaoInicialBolax + 1900, 1.0)
	tween.tween_property(bola, "position:y", posicaoInicialBolay, 0.1)
	
	#Bola na posição inicial em 1 seg
	tween.tween_property(bola, "position:x", posicaoInicialBolax, 1.0)


func _on_button_pressed() -> void:
	get_tree().quit()


func _on_botao_agora_pressed() -> void:
	var tween = create_tween()
	tween.tween_property(botao, "position:x", posicaoInicialBotao + 1500, 1.0)
	tween.tween_interval(1.0)
	tween.tween_property(botao, "position:x", posicaoInicialBotao, 1.0)


func _on_botao_jogar_agora_pressed() -> void:
	var tween = create_tween()
	tween.tween_property(botao, "position:x", posicaoInicialBotao + 1500, 1.0)
	tween.tween_interval(1.0)
	tween.tween_property(botao, "position:x", posicaoInicialBotao, 1.0)
