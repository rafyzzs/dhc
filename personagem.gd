extends CharacterBody2D

const SPEED = 500.0
const JUMP_VELOCITY = -700.0

var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")

# Puxa a referência do seu novo nó animado
@onready var animacao = $AnimatedSprite2D

func _physics_process(delta):
	# Aplica a gravidade
	if not is_on_floor():
		velocity.y += gravity * delta

	# Lógica do pulo
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY
		get_parent().tocar_pulo()

	# Lógica de movimento e espelhamento do sprite
	var direction = Input.get_axis("ui_left", "ui_right")
	if direction:
		velocity.x = direction * SPEED
		
		# Vira o Mario para a esquerda ou direita dependendo de onde está andando
		if direction < 0:
			animacao.flip_h = true
		elif direction > 0:
			animacao.flip_h = false
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	# Controle do tocador de animações
	if not is_on_floor():
		animacao.play("jump") # Toca o pulo se estiver no ar
	elif direction != 0:
		animacao.play("run") # Toca a corrida se estiver andando
	else:
		animacao.play("idle") # Toca o Mario parado se não estiver fazendo nada

	move_and_slide()

	# Impede que o personagem saia da tela
	var largura_tela = get_viewport_rect().size.x
	global_position.x = clamp(global_position.x, 20, largura_tela - 20)
