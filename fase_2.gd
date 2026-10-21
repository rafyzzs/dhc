extends Control

@onready var check_box = $VBoxContainer/CheckBox
@onready var btn_recusar = $VBoxContainer/HBoxContainer/BtnRecusar
@onready var btn_prosseguir = $VBoxContainer/HBoxContainer/BtnProsseguir

func _ready():
	# Conecta o sinal de mudança da checkbox
	check_box.toggled.connect(_on_checkbox_toggled)

func _on_checkbox_toggled(button_pressed: bool):
	# Se a caixa for marcada, ativa o botão recusar
	btn_recusar.disabled = not button_pressed

func _on_btn_prosseguir_pressed():
	# Lógica hostil: O botão óbvio sempre está errado nesta tela
	GameManager.register_error()
	# Opcional: Desmarcar a caixa para frustrar mais
	check_box.button_pressed = false

func _on_btn_recusar_pressed():
	# O jogador desvendou a dupla negativa
	GameManager.advance_level()


func _on_check_box_toggled(toggled_on: bool) -> void:
	pass # Replace with function body.


func _on_button_pressed() -> void:
	pass # Replace with function body.


func _on_button_2_pressed() -> void:
	pass # Replace with function body.
