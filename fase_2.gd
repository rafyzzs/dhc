extends Control

@onready var label_data = $VBoxContainerPrincipal/HBoxContainer/LabelData
@onready var label_tentativas = $VBoxContainerPrincipal/LabelTentativas
@onready var btn_antes = $VBoxContainerPrincipal/HBoxContainer/BtnAntes
@onready var btn_depois = $VBoxContainerPrincipal/HBoxContainer/BtnDepois

@onready var label_antes_1 = $VBoxContainerPrincipal/HBoxContainer/VBoxAntes/LabelAntes1
@onready var label_antes_2 = $VBoxContainerPrincipal/HBoxContainer/VBoxAntes/LabelAntes2
@onready var label_depois_1 = $VBoxContainerPrincipal/HBoxContainer/VBoxDepois/LabelDepois1
@onready var label_depois_2 = $VBoxContainerPrincipal/HBoxContainer/VBoxDepois/LabelDepois2

var tempo_minimo: float
var tempo_maximo: float
var palpite_atual: float
var tentativas: int = 0
var string_palpite_atual: String = ""

var historico_antes: Array = []
var historico_depois: Array = []

var meses = ["Jan", "Fev", "Mar", "Abr", "Mai", "Jun", "Jul", "Ago", "Set", "Out", "Nov", "Dez"]

func _ready():
	# Intervalo de 1900 até a data atual do sistema
	tempo_minimo = Time.get_unix_time_from_datetime_string("1900-01-01T00:00:00")
	tempo_maximo = Time.get_unix_time_from_system()
	
	btn_antes.pressed.connect(_on_btn_antes)
	btn_depois.pressed.connect(_on_btn_depois)
	
	# Limpa os labels de histórico no início
	label_antes_1.text = ""
	label_antes_2.text = ""
	label_depois_1.text = ""
	label_depois_2.text = ""
	
	_gerar_palpite()

func _gerar_palpite():
	palpite_atual = (tempo_minimo + tempo_maximo) / 2.0
	var data_dict = Time.get_datetime_dict_from_unix_time(palpite_atual)
	
	# Formata como "Out 24 1987"
	string_palpite_atual = "%s %02d %04d" % [meses[data_dict.month - 1], data_dict.day, data_dict.year]
	
	label_data.text = string_palpite_atual
	label_tentativas.text = str(tentativas) + " Tentativas"

func _atualizar_historico(lista_historico: Array, labels_destino: Array, novo_texto: String):
	lista_historico.append(novo_texto)
	# Mantém apenas as duas últimas datas
	if lista_historico.size() > 2:
		lista_historico.pop_front()
	
	labels_destino[0].text = lista_historico[0] if lista_historico.size() > 0 else ""
	labels_destino[1].text = lista_historico[1] if lista_historico.size() > 1 else ""

func _on_btn_antes():
	_atualizar_historico(historico_antes, [label_antes_1, label_antes_2], string_palpite_atual)
	tempo_maximo = palpite_atual
	tentativas += 1
	_gerar_palpite()

func _on_btn_depois():
	_atualizar_historico(historico_depois, [label_depois_1, label_depois_2], string_palpite_atual)
	tempo_minimo = palpite_atual
	tentativas += 1
	_gerar_palpite()
