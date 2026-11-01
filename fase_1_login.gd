extends Control

@onready var input_senha = $PanelContainer/MarginContainer/VBoxContainer/CorpoFormulario/CamposInput/LineEdit
@onready var container_regras = $PanelContainer/MarginContainer/VBoxContainer/CorpoFormulario/MarginContainer/ScrollContainer/ListaDeRegras

# Guarda os textos originais limpos (Certifique-se de que a ordem aqui é EXATAMENTE a mesma da sua interface)
var textos_regras = [
	"Deve conter um número",
	"Deve ter uma letra minúscula",
	"Deve ter a letra R pelo menos duas vezes",
	"Deve usar o mesmo número duas vezes seguidas",
	"Deve ter o ano atual",
	"Deve ter menos que 13 caracteres",
    "Deve ter um algarismo romano"
]

var regra_maxima_revelada = 0

func _ready():
	input_senha.text_changed.connect(_on_line_edit_text_changed)
	
	# Prepara a tela inicial: esconde todas as regras, exceto a primeira
	for i in range(container_regras.get_child_count()):
		var label = container_regras.get_child(i)
		
		label.visible = (i == 0)
		label.text = "✖ " + textos_regras[i]
		label.modulate = Color(1, 0, 0) # Vermelho

func _on_line_edit_text_changed(senha: String):
	validar_senha(senha)

func validar_senha(senha: String):
	# Executa todas as validações (alterado de Q para R para bater com a sua imagem)
	var tem_numero = _checar_regex(senha, "[0-9]")
	var tem_minuscula = _checar_regex(senha, "[a-z]")
	var r_duplo = senha.count("R") >= 2 
	var num_seguido = _checar_regex(senha, "([0-9])\\1")
	var ano_atual = str(Time.get_date_dict_from_system().year)
	var tem_ano = senha.contains(ano_atual)
	var tamanho_menor_13 = senha.length() > 0 and senha.length() < 13
	var tem_romano = _checar_regex(senha, "[IVXLCDM]")

	var resultados = [
		tem_numero, tem_minuscula, r_duplo, num_seguido, 
		tem_ano, tamanho_menor_13, tem_romano
	]

	_atualizar_interface(resultados)

func _checar_regex(texto: String, padrao: String) -> bool:
	var regex = RegEx.new()
	regex.compile(padrao)
	var resultado = regex.search(texto)
	return resultado != null

func _atualizar_interface(resultados: Array):
	var todas_reveladas_estao_validas = true
	
	# 1. Primeiro, atualiza o status de todas as regras que já estão visíveis na tela
	for i in range(regra_maxima_revelada + 1):
		var label = container_regras.get_child(i)
		
		if resultados[i]:
			label.text = "✔ " + textos_regras[i]
			label.modulate = Color(0.0, 0.545, 0.0, 1.0) # Verde
		else:
			label.text = "✖ " + textos_regras[i]
			label.modulate = Color(1, 0, 0) # Vermelho
			todas_reveladas_estao_validas = false # Encontrou uma falha
			
	# 2. Se TODAS as regras visíveis estiverem corretas (verdes), revela a próxima regra (se houver)
	# Usamos 'while' para que, se o jogador colar uma senha que cumpra várias de uma vez, todas apareçam em cascata
	while todas_reveladas_estao_validas and regra_maxima_revelada < resultados.size() - 1:
		regra_maxima_revelada += 1
		var nova_label = container_regras.get_child(regra_maxima_revelada)
		nova_label.visible = true
		
		# Avalia a regra que acabou de aparecer
		if resultados[regra_maxima_revelada]:
			nova_label.text = "✔ " + textos_regras[regra_maxima_revelada]
			nova_label.modulate = Color(0.0, 14.74, 0.001, 1.0)
		else:
			nova_label.text = "✖ " + textos_regras[regra_maxima_revelada]
			nova_label.modulate = Color(1, 0, 0)
			todas_reveladas_estao_validas = false # Para o loop para o jogador focar em resolver esta
