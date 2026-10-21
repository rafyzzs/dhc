extends Control

# O jogador clicou no botão verde gigante que apaga tudo
func _on_botao_limpar_pressed():
	GameManager.register_error()
	
	# Nota: Se você não renomeou os nós na árvore, eles devem se chamar LineEdit e LineEdit2. 
	# Se renomeou, ajuste os nomes abaixo para bater com a sua árvore.
	$VBoxContainer/LineEdit.text = ""
	$VBoxContainer/LineEdit2.text = ""

# O jogador clicou no texto cinza pequeno que avança de fase
func _on_botao_entrar_pressed():
	GameManager.advance_level()
