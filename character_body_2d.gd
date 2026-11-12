extends CharacterBody2D

const SPEED = 50.0
var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")

var direction = -1 # -1 faz ele começar andando para a esquerda, 1 para a direita
var is_dead = false
var posicao_inicial = Vector2.ZERO

@onready var animacao = $AnimatedSprite2D
@onready var colisao_principal = $CollisionShape2D

func _ready():
	# Salva o local exato onde ele foi colocado na tela para renascer depois
	posicao_inicial = global_position
	animacao.play("walking")

func _physics_process(delta):
	# Se estiver esmagado, interrompe a física para ele não andar
	if is_dead:
		return

	# Aplica a gravidade para mantê-lo no chão
	if not is_on_floor():
		velocity.y += gravity * delta

	# Movimento constante
	velocity.x = direction * SPEED
	
	move_and_slide()

	# Inverte a direção e vira o sprite se bater em uma parede
	if is_on_wall():
		direction *= -1
		animacao.flip_h = not animacao.flip_h
		



func _on_area_piso_body_entered(body):
	# Verifica se quem encostou na cabeça dele foi o Personagem e se o Mario está caindo (velocity.y > 0)
	if body.name == "Personagem" and body.velocity.y > 0 and not is_dead:
		is_dead = true
		animacao.play("stomped")
		
		# Faz o Mario dar um pequeno salto ao esmagar o Goorba
		body.velocity.y = -300
		
		# Desativa a colisão principal para o Mario não tropeçar no corpo invisível
		colisao_principal.set_deferred("disabled", true)
		
		# Aguarda 2 segundos antes de renascer
		await get_tree().create_timer(2.0).timeout
		renascer()

func renascer():
	global_position = posicao_inicial
	is_dead = false
	colisao_principal.set_deferred("disabled", false)
	animacao.play("walking")
