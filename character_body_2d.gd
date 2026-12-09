extends CharacterBody2D

const SPEED = 50.0
var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")

var direction = -1
var is_dead = false
var posicao_inicial = Vector2.ZERO

@onready var animacao = $AnimatedSprite2D
@onready var colisao_principal = $CollisionShape2D
@onready var area_piso = $AreaPiso

func _ready():
	posicao_inicial = global_position
	animacao.play("walking")

func _physics_process(delta):
	if is_dead:
		return

	if not is_on_floor():
		velocity.y += gravity * delta

	velocity.x = direction * SPEED
	move_and_slide()

	if is_on_wall():
		direction *= -1
		animacao.flip_h = not animacao.flip_h

func _on_area_piso_body_entered(body):
	if body.name == "Personagem" and not body.is_on_floor() and body.velocity.y > 0 and not is_dead:
		is_dead = true
		animacao.play("stomped")
		
		if owner and owner.has_method("tocar_goorba"):
			owner.tocar_goorba()
		
		body.velocity.y = -300
		colisao_principal.set_deferred("disabled", true)
		
		await get_tree().create_timer(2.0).timeout
		renascer()

func _on_area_2d_body_entered(body):
	if body.name == "Personagem" and not is_dead:
		if area_piso.overlaps_body(body) and not body.is_on_floor() and body.velocity.y > 0:
			return
		get_tree().call_deferred("reload_current_scene")

func renascer():
	global_position = posicao_inicial
	is_dead = false
	colisao_principal.set_deferred("disabled", false)
	animacao.play("walking")
