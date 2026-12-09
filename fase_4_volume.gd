extends Control

@onready var volume_bar: ProgressBar = $VolumeBar
@onready var equation_label: Label = $CamadaEquacao/EquationLabel
@onready var answer_input: LineEdit = $AnswerInput
@onready var confirm_button: Button = $ConfirmButton
@onready var instruction_label: Label = $InstructionLabel
@onready var flower_button: TextureButton = $FlowerButton
@onready var hidden_instruction_label: Label = $CamadaEquacao/HiddenInstructionLabel
@onready var subtitle_label: Label = $CamadaEquacao/SubtitlePanel/SubtitleLabel
@onready var audio_player: AudioStreamPlayer = $AudioPlayer
@onready var glitch_overlay: ColorRect = $EfeitosTela/GlitchOverlay

var volume_atual: int = 0
var etapa_atual: int = 0
var forca_tremor_atual: float = 0.0

# Equações e suas respectivas respostas
var equacoes = [
	{"pergunta": "1 + 1 = ?", "resposta": 2},
	{"pergunta": "10 + 20 = ?", "resposta": 30},
	{"pergunta": "8 - 2 + 3 = ?", "resposta": 9},
	{"pergunta": "5 x 5 = ?", "resposta": 25},
	{"pergunta": "1 + 2 x 5 = ?", "resposta": 11},
	{"pergunta": "13 × 9 = ?", "resposta": 117},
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
	atualizar_atmosfera() # 1. Garante que comece limpo em 0.0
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


func _process(_delta: float) -> void:
	# Mantém o tremor contínuo frame a frame quando estiver nas etapas avançadas
	if forca_tremor_atual > 0.0:
		position = Vector2(
			randf_range(-forca_tremor_atual, forca_tremor_atual),
			randf_range(-forca_tremor_atual, forca_tremor_atual)
		)
	elif position != Vector2.ZERO:
		position = Vector2.ZERO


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
			atualizar_atmosfera() # 2. Atualiza para o caos máximo (100%)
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
			atualizar_atmosfera() # 2. Recua a atmosfera de volta para o nível 1 (10%)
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
	atualizar_atmosfera() # 2. Avança o efeito visual a cada acerto

	if volume_atual >= 0:
		liberar_flor()

	reproduzir_instrucao()

	print("Volume atual: ", volume_atual, "%")


func reiniciar_desafio() -> void:
	GameManager.register_error()

	volume_atual = 0
	etapa_atual = 0
	volume_bar.value = 0
	audio_player.pitch_scale = 1.0

	mostrar_equacao()
	atualizar_atmosfera() # 3. Reseta o visual e o tremor imediatamente ao errar
	audio_player.stop()
	subtitle_label.text = "Volume reiniciado! Resolva a primeira conta novamente."

	print("Resposta incorreta! Volume reiniciado.")


func liberar_flor() -> void:
	flower_button.disabled = false
	print("Flor desbloqueada! Clique para avançar.")


func _on_flower_button_pressed() -> void:
	if volume_atual >= 0:
		get_tree().change_scene_to_file("res://transições/transicao_nivel_4_5.tscn")


func reproduzir_instrucao() -> void:
	audio_player.stop()

	if volume_atual >= 100:
		subtitle_label.text = TEXTO_FINAL
		audio_player.stream = AUDIO_FINAL
	else:
		subtitle_label.text = TEXTO_NORMAL
		audio_player.stream = AUDIO_NORMAL

	if volume_atual <= 0:
		audio_player.volume_db = -80.0
		return

	# Fator de progressão: vai de 0.0 (início) até 1.0 (etapa 10 / 100%)
	var progresso: float = clamp(float(etapa_atual) / float(equacoes.size()), 0.0, 1.0)

	# 1. Deixa a voz progressivamente mais grave e lenta (de 1.0 até 0.62)
	audio_player.pitch_scale = lerp(1.0, 0.62, progresso)

	# 2. Controla os efeitos do Audio Bus "VozMacabra"
	var bus_idx: int = AudioServer.get_bus_index("VozMacabra")
	if bus_idx != -1:
		# Efeito 0: Reverb (aumenta o eco)
		var reverb = AudioServer.get_bus_effect(bus_idx, 0) as AudioEffectReverb
		if reverb:
			reverb.wet = lerp(0.0, 0.45, progresso)
			reverb.room_size = lerp(0.2, 0.85, progresso)

		# Efeito 1: Distortion (rasga a voz nas etapas finais)
		var distortion = AudioServer.get_bus_effect(bus_idx, 1) as AudioEffectDistortion
		if distortion:
			distortion.drive = lerp(0.0, 0.55, progresso)

	# Converte a porcentagem em intensidade sonora
	var volume_linear: float = volume_atual / 100.0
	audio_player.volume_db = linear_to_db(volume_linear)

	audio_player.play()


func atualizar_atmosfera() -> void:
	var progresso: float = clamp(float(etapa_atual) / float(equacoes.size()), 0.0, 1.0)
	
	# 1. Atualiza a intensidade do Shader (Glitch + Aberração Cromática + Vinheta)
	if glitch_overlay and glitch_overlay.material is ShaderMaterial:
		glitch_overlay.material.set_shader_parameter("intensidade", progresso)
	
	# 2. Define a intensidade do tremor contínuo para o _process()
	if progresso > 0.5:
		forca_tremor_atual = (progresso - 0.5) * 8.0
	else:
		forca_tremor_atual = 0.0
