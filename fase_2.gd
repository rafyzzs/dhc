extends Control

@onready var label_data = $HBoxContainer/VBoxContainer3/Data
@onready var label_tentativas = $HBoxContainer/VBoxContainer3/Tentativa
@onready var btn_antes = $HBoxContainer/Antes
@onready var btn_depois = $HBoxContainer/Depois
@onready var btn_yes = $HBoxContainer/VBoxContainer3/Yes2Button

@onready var label_antes_1 = $HBoxContainer/VBoxContainer/LabelAntes1
@onready var label_antes_2 = $HBoxContainer/VBoxContainer/LabelAntes2
@onready var label_depois_1 = $HBoxContainer/VBoxContainer2/LabelDepois1
@onready var label_depois_2 = $HBoxContainer/VBoxContainer2/LabelDepois2

var tempo_minimo: float
var tempo_maximo: float
var palpite_atual: float
var tentativas: int = 0
var string_palpite_atual: String = ""

var historico_antes: Array = []
var historico_depois: Array = []
var meses = ["Jan", "Fev", "Mar", "Abr", "Mai", "Jun", "Jul", "Ago", "Set", "Out", "Nov", "Dez"]

var pode_acionar: bool = true

func _ready():
	btn_antes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn_depois.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	resetar_fase()

func resetar_fase():
	# Reseta o intervalo de tempo para 1900 até a data atual
	tempo_minimo = Time.get_unix_time_from_datetime_string("1900-01-01T00:00:00")
	tempo_maximo = Time.get_unix_time_from_system()
	tentativas = 0
	
	# Limpa os arrays de histórico
	historico_antes.clear()
	historico_depois.clear()
	
	# Limpa as labels de texto do histórico
	label_antes_1.text = ""
	label_antes_2.text = ""
	label_depois_1.text = ""
	label_depois_2.text = ""
	
	# Gera o palpite inicial novamente
	_gerar_palpite()

func _gerar_palpite():
	palpite_atual = (tempo_minimo + tempo_maximo) / 2.0
	var data_dict = Time.get_datetime_dict_from_unix_time(palpite_atual)
	string_palpite_atual = "%s %02d %04d" % [meses[data_dict.month - 1], data_dict.day, data_dict.year]
	
	label_data.text = string_palpite_atual
	label_tentativas.text = str(tentativas) + " Tentativas"

func _atualizar_historico(lista_historico: Array, labels_destino: Array, novo_texto: String):
	lista_historico.append(novo_texto)
	if lista_historico.size() > 2:
		lista_historico.pop_front()
	
	labels_destino[0].text = lista_historico[0] if lista_historico.size() > 0 else ""
	labels_destino[1].text = lista_historico[1] if lista_historico.size() > 1 else ""

func acionar_antes():
	_atualizar_historico(historico_antes, [label_antes_1, label_antes_2], string_palpite_atual)
	tempo_maximo = palpite_atual
	tentativas += 1
	_gerar_palpite()

func acionar_depois():
	_atualizar_historico(historico_depois, [label_depois_1, label_depois_2], string_palpite_atual)
	tempo_minimo = palpite_atual
	tentativas += 1
	_gerar_palpite()

func _on_area_antes_body_entered(body):
	if body.name == "Personagem" and pode_acionar:
		pode_acionar = false
		acionar_antes()
		await get_tree().create_timer(1.0).timeout
		pode_acionar = true

func _on_area_depois_body_entered(body):
	if body.name == "Personagem" and pode_acionar:
		pode_acionar = false
		acionar_depois()
		await get_tree().create_timer(1.0).timeout
		pode_acionar = true

func _on_area_yes_body_entered(body):
	if body.name == "Personagem":
		get_tree().change_scene_to_file("res://fase_3_volume.tscn")

# Função do botão Restart conectada à Area2D
func _on_area_restart_body_entered(body: Node2D) -> void:
	if body.name == "Personagem":
		resetar_fase()
