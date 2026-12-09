extends Control

@onready var label_alvo = $Label2
@onready var label_telefone = $LabelTelefone
@onready var check_advanced = $ModoAvancado
@onready var slider_angulo = $Slider2
@onready var btn_submit = $Confirmar
@onready var audio_pingos: AudioStreamPlayer = $AudioPingos

var playback_pingo: AudioStreamGeneratorPlayback
var timer_pingo: float = 2.0

# O Container inteiro agora é o protagonista das transformações
@onready var container_telefone = $ContainerTelefone
@onready var btn_menos = $ContainerTelefone/BtnMenos
@onready var slider_principal = $ContainerTelefone/SliderPrincipal
@onready var btn_mais = $ContainerTelefone/BtnMais

# Referência para o CanvasLayer de confirmação na cena
@onready var canvas_confirmacao = $CanvasLayer

var segurando_menos: bool = false
var segurando_mais: bool = false
var tempo_segurando: float = 0.0

var ddds_validos = [
	11, 12, 13, 14, 15, 16, 17, 18, 19,
	21, 22, 24, 27, 28,
	31, 32, 33, 34, 35, 37, 38,
	41, 42, 43, 44, 45, 46,
	47, 48, 49,
	51, 53, 54, 55,
	61, 62, 64, 63,
	65, 66, 67, 68, 69,
	71, 73, 74, 75, 77, 79,
	81, 82, 83, 84, 85, 86, 87, 88, 89,
	91, 92, 93, 94, 95, 96, 97, 98, 99
]

var total_ddds: int
var max_combinacoes: int
var numero_alvo: int = 0
var posicao_inicial_container: Vector2

func _ready():
	total_ddds = ddds_validos.size()
	max_combinacoes = total_ddds * 100_000_000

	slider_principal.min_value = 0
	slider_principal.max_value = max_combinacoes - 1
	slider_principal.step = 1
	slider_principal.value_changed.connect(_on_slider_principal_changed)
	
	# Salva a posição original para quando desativar o Advanced Mode
	posicao_inicial_container = container_telefone.position
	container_telefone.pivot_offset = container_telefone.size / 2.0

	slider_angulo.min_value = -90
	slider_angulo.max_value = 90
	slider_angulo.value = 0
	slider_angulo.step = 1
	slider_angulo.value_changed.connect(_on_slider_angulo_changed)

	check_advanced.toggled.connect(_on_advanced_toggled)
	
	btn_menos.button_down.connect(_on_btn_menos_down)
	btn_menos.button_up.connect(_on_btn_up)
	btn_mais.button_down.connect(_on_btn_mais_down)
	btn_mais.button_up.connect(_on_btn_up)
	
	# Garante que o CanvasLayer de confirmação comece oculto e processe mesmo pausado
	if canvas_confirmacao:
		canvas_confirmacao.visible = false
		canvas_confirmacao.process_mode = Node.PROCESS_MODE_ALWAYS
	
	gerar_novo_numero_alvo()
	atualizar_texto_telefone(0)
	configurar_pingos()
	
func configurar_pingos() -> void:
	var gerador = AudioStreamGenerator.new()
	gerador.mix_rate = 44100.0
	gerador.buffer_length = 0.25
	audio_pingos.stream = gerador
	audio_pingos.volume_db = -8.0
	audio_pingos.play()
	playback_pingo = audio_pingos.get_stream_playback()

func tocar_gota_agua() -> void:
	if not playback_pingo:
		return
	
	var sample_rate: float = 44100.0
	var duracao: float = 0.08 # 80 milissegundos por gota
	var total_frames: int = int(sample_rate * duracao)
	
	# Frequência inicial aleatória para cada gota soar única (entre 550Hz e 950Hz)
	var freq_inicial: float = randf_range(550.0, 950.0)
	var freq_final: float = freq_inicial * 2.3 # O "plim" da bolha subindo de tom
	var fase: float = 0.0
	
	for i in range(total_frames):
		var t: float = float(i) / float(total_frames)
		# Envelope: ataque rápido e decaimento suave
		var envelope: float = sin(t * PI) * pow(1.0 - t, 1.5)
		# Sobe a frequência exponencialmente
		var freq_atual: float = lerp(freq_inicial, freq_final, t * t)
		
		fase += freq_atual / sample_rate
		var amostra: float = sin(fase * TAU) * envelope * 0.5
		playback_pingo.push_frame(Vector2(amostra, amostra))

func _process(delta):
	if segurando_mais or segurando_menos:
		tempo_segurando += delta
		
		if tempo_segurando > 0.3:
			var velocidade = 15.0 + pow(tempo_segurando * 5.0, 3) 
			var incremento = max(1, int(velocidade * delta))
			
			if segurando_mais:
				slider_principal.value += incremento
			elif segurando_menos:
				slider_principal.value -= incremento
# Dentro de _process(delta):
	timer_pingo -= delta
	if timer_pingo <= 0.0:
		tocar_gota_agua()
		# Próximo pingo cai entre 1.5 e 5.5 segundos
		timer_pingo = randf_range(1.5, 5.5)

func _on_btn_menos_down():
	segurando_menos = true
	tempo_segurando = 0.0
	slider_principal.value -= 1 

func _on_btn_mais_down():
	segurando_mais = true
	tempo_segurando = 0.0
	slider_principal.value += 1 

func _on_btn_up():
	segurando_menos = false
	segurando_mais = false

func _on_slider_principal_changed(valor: float):
	atualizar_texto_telefone(int(valor))

func gerar_novo_numero_alvo():
	var ddd_aleatorio = randi_range(0, total_ddds - 1)
	var numero_aleatorio = randi_range(0, 99_999_999)
	numero_alvo = ddd_aleatorio * 100_000_000 + numero_aleatorio
	label_alvo.text = formatar_numero(numero_alvo)

func formatar_numero(valor_absoluto: int) -> String:
	var ddd_index = valor_absoluto / 100_000_000
	var numero_final = valor_absoluto % 100_000_000

	if ddd_index >= total_ddds:
		ddd_index = total_ddds - 1
		numero_final = 99_999_999

	var ddd = ddds_validos[ddd_index]
	return "(%02d) 9%08d" % [ddd, numero_final]

func atualizar_texto_telefone(valor_absoluto: int):
	var texto_atual = formatar_numero(valor_absoluto)
	label_telefone.text = "Celular: " + texto_atual
	
	var corresponde = (valor_absoluto == numero_alvo) or (texto_atual == label_alvo.text)
	btn_submit.disabled = not corresponde
	btn_submit.modulate.a = 1.0 if corresponde else 0.5

func _on_advanced_toggled(ativado: bool):
	if ativado:
		var largura_tela = get_viewport_rect().size.x
		container_telefone.size.x = largura_tela - 40.0
		container_telefone.position.x = 20.0
	else:
		container_telefone.size.x = 400.0
		container_telefone.position = posicao_inicial_container
		
	container_telefone.pivot_offset = container_telefone.size / 2.0

func _on_slider_angulo_changed(valor: float):
	container_telefone.rotation_degrees = valor

# --- AO CLICAR EM CONFIRMAR ---
func _on_confirmar_pressed() -> void:
	if btn_submit.disabled:
		return
		
	get_tree().paused = true # Pausa o jogo
	if canvas_confirmacao:
		canvas_confirmacao.visible = true # Mostra o painel de confirmação

func _on_botao_sim_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://transições/transicao_nivel_3_4.tscn")

func _on_botao_nao_pressed() -> void:
	get_tree().paused = false
	if canvas_confirmacao:
		canvas_confirmacao.visible = false
