extends Control

@onready var bola: RigidBody2D = $Bola # Mude para $Node2D se não renomeou
@onready var botao_soltar: Button = $Soltar

# Guarda a posição inicial caso precise resetar
var posicao_inicial: Vector2

func _ready() -> void:
	# Garante que a bola comece congelada no topo
	bola.freeze = true
	posicao_inicial = bola.position

# Sinal conectado do botão "Soltar" (pressed)
func _on_soltar_pressed() -> void:
	bola.position.x = posicao_inicial.x + randf_range(-25.0, 25.0)
	
	bola.freeze = false
	botao_soltar.disabled = true
	
	var empurrao_lateral = randf_range(-80.0, 80.0)
	bola.apply_central_impulse(Vector2(empurrao_lateral, 0))
	
	bola.apply_torque_impulse(randf_range(-500.0, 500.0))

# Caixa Verde da Esquerda (NÃO)
func _on_caixa_n_body_entered(body: Node2D) -> void:
	if body == bola:
		ir_para_fase_1()

# Caixa do Meio (SIM)
func _on_caixa_n_3_body_entered(body: Node2D) -> void:
	if body == bola:
		ir_para_fase_final()

# Caixa Verde da Direita (NÃO)
func _on_caixa_n_2_body_entered(body: Node2D) -> void:
	if body == bola:
		ir_para_fase_1()


func ir_para_fase_1() -> void:
	# Pequena pausa de 0.5s para o jogador ver onde a bola caiu
	await get_tree().create_timer(0.5).timeout
	# Verifique se o caminho do arquivo .tscn está exato conforme seu projeto
	get_tree().change_scene_to_file("res://transições/transicao_nivel_6_1.tscn")

func ir_para_fase_final() -> void:
	await get_tree().create_timer(0.5).timeout
	# Ajuste o nome do arquivo para o nome exato da sua fase final
	get_tree().change_scene_to_file("res://transições/transicao_nivel_6_fim.tscn")
