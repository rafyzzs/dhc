extends Control

@onready var overlay_crt: ColorRect = $OverlayCRT
@onready var som_desligar: AudioStreamPlayer = get_node_or_null("SomDesligar")

var encerrando: bool = false

func _ready() -> void:
	if overlay_crt and overlay_crt.material is ShaderMaterial:
		overlay_crt.material.set_shader_parameter("progresso", 0.0)
	
	await get_tree().create_timer(0.6).timeout
	if is_inside_tree() and not encerrando:
		_desligar_e_ir_para_final()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") and not encerrando:
		_desligar_e_ir_para_final()

func _desligar_e_ir_para_final() -> void:
	if encerrando or not is_inside_tree():
		return
	encerrando = true
	
	if som_desligar:
		som_desligar.play()
	
	if overlay_crt and overlay_crt.material is ShaderMaterial:
		var tween = create_tween()
		tween.tween_method(
			func(v: float): overlay_crt.material.set_shader_parameter("progresso", v),
			0.0, 1.0, 1.0
		).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		
		tween.tween_interval(1.0)
		await tween.finished
	
	if is_inside_tree():
		get_tree().change_scene_to_file("res://fase_final.tscn")
