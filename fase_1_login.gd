extends Control

@onready var input_senha = $Senha
@onready var input_senha2 = $Senha2
@onready var container_regras = $ListaDeRegras
@onready var btn_cadastrar = $Cadastrar

var senha_aprovada: bool = false

var textos_regras = [
	"Deve conter um número",
	"Deve ter uma letra minúscula",
	"Deve ter a letra R pelo menos duas vezes",
	"Deve usar o mesmo número duas vezes seguidas",
	"Deve ter o ano atual",
	"Deve ter menos que 13 caracteres",
	"Deve ter um algarismo romano",
	"As senhas devem coincidir"
]

var regra_maxima_revelada = 0

func _ready():
	input_senha.secret = true
	input_senha2.secret = true
	
	input_senha2.visible = false
	
	input_senha.text_changed.connect(_ao_digitar_senha)
	input_senha2.text_changed.connect(_ao_digitar_senha)
	
	for i in range(container_regras.get_child_count()):
		var label = container_regras.get_child(i)
		label.visible = (i == 0)
		label.text = "✖ " + textos_regras[i]
		label.modulate = Color(1, 0, 0)
		
	btn_cadastrar.pressed.connect(_on_btn_cadastrar_pressed)

func _ao_digitar_senha(_texto_ignorado: String):
	# 1º: Validamos a senha primeiro. Isso atualiza a interface e faz
	# a regra_maxima_revelada subir para 7 no momento correto.
	validar_senha(input_senha.text)
	
	# 2º: Verificamos se a 8ª regra (índice 7) já foi revelada.
	if regra_maxima_revelada >= 7:
		input_senha2.visible = true
	else:
		input_senha2.visible = false
		input_senha2.text = ""

func validar_senha(senha: String):
	var tem_numero = _checar_regex(senha, "[0-9]")
	var tem_minuscula = _checar_regex(senha, "[a-z]")
	var r_duplo = senha.count("R") >= 2
	var num_seguido = _checar_regex(senha, "([0-9])\\1")
	var ano_atual = str(Time.get_date_dict_from_system().year)
	var tem_ano = senha.contains(ano_atual)
	var tamanho_menor_13 = senha.length() > 0 and senha.length() < 13
	var tem_romano = _checar_regex(senha, "[IVXLCDM]")
	
	var senhas_coincidem = (senha == input_senha2.text) and senha.length() > 0

	var resultados = [
		tem_numero, tem_minuscula, r_duplo, num_seguido, 
		tem_ano, tamanho_menor_13, tem_romano, senhas_coincidem
	]

	_atualizar_interface(resultados)

func _checar_regex(texto: String, padrao: String) -> bool:
	var regex = RegEx.new()
	regex.compile(padrao)
	var resultado = regex.search(texto)
	return resultado != null

func _atualizar_interface(resultados: Array):
	var todas_reveladas_estao_validas = true
	
	for i in range(regra_maxima_revelada + 1):
		var label = container_regras.get_child(i)
		
		if resultados[i]:
			label.text = "✔ " + textos_regras[i]
			label.modulate = Color(0.0, 0.545, 0.0, 1.0)
		else:
			label.text = "✖ " + textos_regras[i]
			label.modulate = Color(1, 0, 0)
			todas_reveladas_estao_validas = false
			
	while todas_reveladas_estao_validas and regra_maxima_revelada < resultados.size() - 1:
		regra_maxima_revelada += 1
		var nova_label = container_regras.get_child(regra_maxima_revelada)
		nova_label.visible = true
		
		if resultados[regra_maxima_revelada]:
			nova_label.text = "✔ " + textos_regras[regra_maxima_revelada]
			nova_label.modulate = Color(0.0, 0.545, 0.0, 1.0)
		else:
			nova_label.text = "✖ " + textos_regras[regra_maxima_revelada]
			nova_label.modulate = Color(1, 0, 0)
			todas_reveladas_estao_validas = false

	var todas_regras_reveladas = (regra_maxima_revelada == resultados.size() - 1)
	var nenhuma_regra_falhando = not resultados.has(false)
	senha_aprovada = todas_regras_reveladas and nenhuma_regra_falhando

func _on_btn_cadastrar_pressed():
	if senha_aprovada:
		get_tree().change_scene_to_file("res://transições/transicao_nivel_1_2.tscn")
	else:
		print("A senha ainda possui erros!")
