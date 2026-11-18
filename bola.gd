extends RigidBody2D
# Bola do Plinko (desenhada por código).

const RAIO := 9.0

func _ready() -> void:
	add_to_group("bola")
	var forma := CircleShape2D.new()
	forma.radius = RAIO
	var col := CollisionShape2D.new()
	col.shape = forma
	add_child(col)

	var mat := PhysicsMaterial.new()
	mat.bounce = 0.45
	mat.friction = 0.2
	physics_material_override = mat
	continuous_cd = RigidBody2D.CCD_MODE_CAST_RAY
	gravity_scale = 1.0
	linear_damp = 0.1

func _draw() -> void:
	draw_circle(Vector2.ZERO, RAIO, Color(1.0, 0.55, 0.1))
