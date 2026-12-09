extends Control

@onready var overlay_crt: ColorRect = get_node_or_null("OverlayCRT")
@onready var bola: RigidBody2D = $Bola
@onready var botao_soltar: Button = $Soltar

var posicao_inicial: Vector2
var ja_caiu: bool = false

func _ready() -> void:
	bola.freeze = true
	posicao_inicial = bola.position

func _on_soltar_pressed() -> void:
	ja_caiu = false
	bola.position.x = posicao_inicial.x + randf_range(-25.0, 25.0)
	
	bola.freeze = false
	botao_soltar.disabled = true
	
	var empurrao_lateral = randf_range(-80.0, 80.0)
	bola.apply_central_impulse(Vector2(empurrao_lateral, 0))
	bola.apply_torque_impulse(randf_range(-500.0, 500.0))

# Caixa Verde da Esquerda (NÃO)
func _on_caixa_n_body_entered(body: Node2D) -> void:
	if body == bola and not ja_caiu:
		ja_caiu = true
		ir_para_fase_1()

# Caixa do Meio (SIM)
func _on_caixa_n_3_body_entered(body: Node2D) -> void:
	if body == bola and not ja_caiu:
		ja_caiu = true
		ir_para_fase_final()

# Caixa Verde da Direita (NÃO)
func _on_caixa_n_2_body_entered(body: Node2D) -> void:
	if body == bola and not ja_caiu:
		ja_caiu = true
		ir_para_fase_1()

func ir_para_fase_1() -> void:
	await get_tree().create_timer(0.5).timeout
	if is_inside_tree():
		get_tree().change_scene_to_file("res://transições/transicao_nivel_6_1.tscn")

func ir_para_fase_final() -> void:
	await get_tree().create_timer(0.5).timeout
	if not is_inside_tree():
		return
	
	# Se você adicionou o OverlayCRT na Fase 6, ele desliga a tela antes de trocar
	if overlay_crt and overlay_crt.material is ShaderMaterial:
		var tween = create_tween()
		tween.tween_method(
			func(v: float): overlay_crt.material.set_shader_parameter("progresso", v),
			0.0, 1.0, 1.0
		).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		tween.tween_interval(0.8)
		await tween.finished
	
	if is_inside_tree():
		get_tree().change_scene_to_file("res://fase_final.tscn")
