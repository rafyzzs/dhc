extends Control

@onready var overlay_crt: ColorRect = $OverlayCRT
@onready var fundo_real: TextureRect = $FundoReal
@onready var label_parabens: Label = $Centro/LabelParabens
@onready var btn_sair: Button = $Centro/BtnSair
@onready var som_desligar: AudioStreamPlayer = $SomDesligar
@onready var som_ambiente: AudioStreamPlayer = $SomAmbiente

func _ready() -> void:
	# Estado inicial: tudo invisível atrás do efeito de desligamento
	fundo_real.modulate.a = 0.0
	label_parabens.modulate.a = 0.0
	btn_sair.modulate.a = 0.0
	btn_sair.disabled = true
	
	btn_sair.pressed.connect(func(): get_tree().quit())
	
	_iniciar_sequencia_fuga()

func _iniciar_sequencia_fuga() -> void:
	# 1. Toca som de monitor desligando e anima o shader CRT de 0.0 para 1.0
	if som_desligar:
		som_desligar.play(2)
		
	var tween = create_tween()
	if overlay_crt and overlay_crt.material is ShaderMaterial:
		tween.tween_method(
			func(v: float): overlay_crt.material.set_shader_parameter("progresso", v),
			0.0, 1.0, 1.1
		).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	
	# Pausa dramática no escuro e silêncio
	tween.tween_interval(1.2)
	
	# 2. Quebra a quarta parede: tira da tela cheia e revela o ambiente calmo
	tween.tween_callback(_voltar_para_janela_real)
	tween.tween_property(fundo_real, "modulate:a", 1.0, 1.2)
	tween.parallel().tween_property(overlay_crt, "modulate:a", 0.0, 0.8)
	
	# 3. Revela a mensagem com calma e devolve o controle ao jogador
	tween.tween_property(label_parabens, "modulate:a", 1.0, 1.5)
	tween.tween_interval(0.8)
	tween.tween_interval(0.5)
	tween.tween_property(btn_sair, "modulate:a", 1.0, 0.8)
	tween.tween_callback(func(): btn_sair.disabled = false)

func _voltar_para_janela_real() -> void:
	# Sai do fullscreen para o jogador ver a própria área de trabalho ao redor
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		var tela = DisplayServer.screen_get_size()
		var tamanho_janela = Vector2i(960, 540)
		DisplayServer.window_set_size(tamanho_janela)
		DisplayServer.window_set_position((tela - tamanho_janela) / 2)
	
	if som_ambiente:
		som_ambiente.volume_db = -18.0
		som_ambiente.play()
