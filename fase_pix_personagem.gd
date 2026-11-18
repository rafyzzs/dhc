extends CharacterBody2D
signal cabecada(corpo: Node2D)

const SPEED := 300.0
## Movimento próprio da fase isolada; não altera o Mario da data de nascimento.

var bloqueado := false
var invulneravel := 0.0
var sprite: AnimatedSprite2D

func _ready() -> void:
	sprite = AnimatedSprite2D.new()
	var quadros := SpriteFrames.new()
	quadros.remove_animation("default")
	var animacoes := {"idle": [0], "run": [2, 3, 4], "jump": [6]}
	for animacao in animacoes:
		quadros.add_animation(animacao)
		quadros.set_animation_speed(animacao, 12.0)
		for coluna in animacoes[animacao]:
			var textura := AtlasTexture.new()
			textura.atlas = preload("res://assets/Small.png")
			textura.region = Rect2(coluna * 32 + 8, 16, 16, 16)
			quadros.add_frame(animacao, textura)
	sprite.sprite_frames = quadros
	sprite.scale = Vector2(3, 4)
	# Recorta a margem dos quadros e alinha os pés à base da colisão.
	sprite.position.y = -1
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.play("idle")
	add_child(sprite)
	var colisao := CollisionShape2D.new()
	var forma := RectangleShape2D.new()
	forma.size = Vector2(36, 62)
	colisao.shape = forma
	add_child(colisao)

func _physics_process(delta: float) -> void:
	invulneravel = maxf(0.0, invulneravel - delta)
	sprite.modulate.a = 0.45 if invulneravel > 0.0 and int(invulneravel * 12) % 2 == 0 else 1.0
	if bloqueado:
		velocity = Vector2.ZERO
		sprite.play("idle")
		return
	var direcao := Input.get_axis("ui_left", "ui_right")
	if Input.is_physical_key_pressed(KEY_A):
		direcao = -1.0
	if Input.is_physical_key_pressed(KEY_D):
		direcao = 1.0
	velocity.x = direcao * SPEED
	if direcao != 0.0:
		sprite.flip_h = direcao < 0.0
	if not is_on_floor():
		velocity.y += 1700.0 * delta
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = -680.0
	var subindo := velocity.y < 0.0
	move_and_slide()
	if subindo:
		for i in range(get_slide_collision_count()):
			var contato := get_slide_collision(i)
			if contato.get_normal().y > 0.5:
				cabecada.emit(contato.get_collider())
	sprite.play("jump" if not is_on_floor() else ("run" if direcao != 0.0 else "idle"))
	position.x = clampf(position.x, 55.0, 1385.0)
