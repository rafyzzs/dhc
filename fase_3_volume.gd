
extends Control

@onready var volume_bar: ProgressBar = $VolumeBar
@onready var equation_label: Label = $EquationLabel
@onready var answer_input: LineEdit = $AnswerInput
@onready var confirm_button: Button = $ConfirmButton
@onready var instruction_label: Label = $InstructionLabel
@onready var flower_button: TextureButton = $FlowerButton
@onready var hidden_instruction_label: Label = $HiddenInstructionLabel
@onready var subtitle_label: Label = $SubtitlePanel/SubtitleLabel
@onready var audio_player: AudioStreamPlayer = $AudioPlayer

var volume_atual: int = 0
var etapa_atual: int = 0

# Equações e suas respectivas respostas

var equacoes = [
	{"pergunta": "7 × 8 = ?", "resposta": 56},
	{"pergunta": "13 × 9 = ?", "resposta": 117},
	{"pergunta": "24 × 7 = ?", "resposta": 168},
	{"pergunta": "x² - 5x + 6 = 0. Qual a maior raiz?", "resposta": 3},
	{"pergunta": "x² - 7x + 12 = 0. Qual a menor raiz?", "resposta": 3},
	{"pergunta": "(18 × 4) - (36 ÷ 3) = ?", "resposta": 60},
	{"pergunta": "(-9 × 4) + 11 = ?", "resposta": 25},
	{"pergunta": "3x + 7 = 28. Quanto vale x?", "resposta": 7},
	{"pergunta": "x² - 9x + 20 = 0. Qual a maior raiz?", "resposta": 5},
	{"pergunta": "8 × 7 = ?", "resposta": 56}
]

const AUDIO_NORMAL = preload("res://assets/audios/instrucao_normal.mp3")
const AUDIO_FINAL = preload("res://assets/audios/instrucao_final.mp3")

const TEXTO_NORMAL = "Parabéns por completar esta etapa! Agora resolva a próxima conta para receber a próxima instrução."

const TEXTO_FINAL = "Parabéns por completar a fase! Para passar para o próximo nível, basta clicar na flor que sempre esteve por aqui, no canto inferior esquerdo da tela."

func _ready() -> void:
	volume_bar.value = 0
	mostrar_equacao()
	subtitle_label.text = "Resolva a conta para aumentar o volume e ouvir as intruções."

	confirm_button.pressed.connect(verificar_resposta)
	answer_input.text_submitted.connect(
		func(_texto): verificar_resposta()
	)
	# Flor começa bloqueada, mas continua visível
	flower_button.disabled = true

	# Mantém a aparência original mesmo desativada
	flower_button.texture_disabled = flower_button.texture_normal

	# Conecta o clique da flor
	flower_button.pressed.connect(_on_flower_button_pressed)



func mostrar_equacao() -> void:
	if etapa_atual < equacoes.size():
		equation_label.text = equacoes[etapa_atual]["pergunta"]

		# Mostra a instrução escondida apenas na 7ª equação
		hidden_instruction_label.visible = etapa_atual == 6

		# Altera a instrução principal na 9ª equação
		if etapa_atual == 8:
			instruction_label.text = "Responda para aumentar o volume para 10%"
		else:
			instruction_label.text = "Responda para aumentar o volume em 10%"

		answer_input.clear()
		answer_input.editable = true
		confirm_button.disabled = false
	else:
		equation_label.text = "Volume máximo alcançado!"
		instruction_label.text = "Parabéns! Você completou o desafio!"
		hidden_instruction_label.visible = false

		answer_input.clear()
		answer_input.editable = false
		confirm_button.disabled = true




func verificar_resposta() -> void:
	var texto = answer_input.text.strip_edges()

	# Pegadinha da nona equação (volume em 80%)
	if etapa_atual == 8:
		var resposta_correta = equacoes[etapa_atual]["resposta"]

		# Se errar ou deixar em branco, completa a fase
		if not texto.is_valid_int() or int(texto) != resposta_correta:
			volume_atual = 100
			etapa_atual = equacoes.size()
			volume_bar.value = 100

			mostrar_equacao()
			liberar_flor()
			reproduzir_instrucao()

			print("Você descobriu a pegadinha! Volume em 100%!")

		else:
			# Se acertar, volta para 10%
			GameManager.register_error()

			volume_atual = 10
			etapa_atual = 1
			volume_bar.value = 10

			mostrar_equacao()
			reproduzir_instrucao()

			print("Pegadinha! Resposta correta, volume voltou para 10%!")

		return

	# Comportamento normal das outras equações
	if not texto.is_valid_int():
		print("Digite um número válido!")
		return

	var resposta = int(texto)
	var resposta_correta = equacoes[etapa_atual]["resposta"]

	if resposta == resposta_correta:
		aumentar_volume()
	else:
		reiniciar_desafio()




func aumentar_volume() -> void:
	volume_atual = min(volume_atual + 10, 100)
	volume_bar.value = volume_atual

	etapa_atual += 1
	mostrar_equacao()

	if volume_atual >= 30:
		liberar_flor()

	reproduzir_instrucao()

	print("Volume atual: ", volume_atual, "%")



func reiniciar_desafio() -> void:
	GameManager.register_error()

	volume_atual = 0
	etapa_atual = 0
	volume_bar.value = 0

	mostrar_equacao()
	audio_player.stop()
	subtitle_label.text = "Volume reiniciado! Resolva a primeira conta novamente."

	print("Resposta incorreta! Volume reiniciado.")
	
func liberar_flor() -> void:
	flower_button.disabled = false
	print("Flor desbloqueada! Clique para avançar.")
		
func _on_flower_button_pressed() -> void:
	if volume_atual >= 30:
		get_tree().change_scene_to_file("res://fase_4.tscn")


func reproduzir_instrucao() -> void:
	audio_player.stop()

	if volume_atual >= 100:
		subtitle_label.text = TEXTO_FINAL
		audio_player.stream = AUDIO_FINAL
	else:
		subtitle_label.text = TEXTO_NORMAL
		audio_player.stream = AUDIO_NORMAL

	# Converte a porcentagem em intensidade sonora
	if volume_atual <= 0:
		audio_player.volume_db = -80.0
		return

	var volume_linear: float = volume_atual / 100.0
	audio_player.volume_db = linear_to_db(volume_linear)

	audio_player.play()
