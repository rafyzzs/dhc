extends Control

@onready var label_resultado = $LabelResultado
@onready var btn_soltar = $Soltar

# Cena para onde a bola leva quando cai em uma CaixaN (a fase_1)
const CENA_INICIO = "res://fase_1_login.tscn"

var raio_pino: float = 30.0
var raio_bola: float = 20.0
var ponto_inicial: Vector2
var limite_y: float

var rects_n: Array = []   # areas das CaixaN (voltam para o inicio)
var rects_s: Array = []   # areas da CaixaS (vai ate o fim)

var bola: RigidBody2D
var bola_ativa: bool = false
var resolvido: bool = false

func _ready():
	var pinos: Array = []
	var caixas_n: Array = []
	var caixas_s: Array = []

	for no in get_children():
		if no.name.begins_with("Pino"):
			pinos.append(no)
		elif no.name.begins_with("CaixaN"):
			caixas_n.append(no)
		elif no.name.begins_with("CaixaS"):
			caixas_s.append(no)

	if pinos.is_empty():
		push_error("Nenhum no chamado Pino... encontrado")
		return

	raio_pino = achar_raio(pinos[0])
	raio_bola = raio_pino * 0.7

	# Garante que cada pino seja solido (StaticBody2D) para a bola quicar
	for p in pinos:
		tornar_solido(p)

	# Areas das caixas
	for c in caixas_n:
		rects_n.append_array(rects_da_caixa(c))
	for c in caixas_s:
		rects_s.append_array(rects_da_caixa(c))

	# Ponto onde a bola nasce (usa a posicao real dos CollisionShape2D dos pinos)
	var posicoes: Array = []
	for p in pinos:
		var achou = false
		for f in p.get_children():
			if f is CollisionShape2D:
				posicoes.append(f.global_position)
				achou = true
		if not achou:
			posicoes.append(p.global_position)
	var min_y: float = INF
	for pos in posicoes:
		min_y = min(min_y, pos.y)
	var soma: float = 0.0
	var qtd: int = 0
	for pos in posicoes:
		if abs(pos.y - min_y) < raio_pino:
			soma += pos.x
			qtd += 1
	ponto_inicial = Vector2(soma / qtd, min_y - raio_pino * 4.0)

	# Paredes laterais acompanhando as caixas
	var todas: Array = rects_n + rects_s
	if not todas.is_empty():
		var esquerda: float = INF
		var direita: float = -INF
		var baixo: float = -INF
		for r in todas:
			esquerda = min(esquerda, r.position.x)
			direita = max(direita, r.end.x)
			baixo = max(baixo, r.end.y)
		var topo = ponto_inicial.y - raio_pino * 4.0
		var altura = baixo - topo
		criar_parede(Vector2(esquerda - 10.0, topo + altura / 2.0), Vector2(20.0, altura))
		criar_parede(Vector2(direita + 10.0, topo + altura / 2.0), Vector2(20.0, altura))
		limite_y = baixo + 300.0
	else:
		limite_y = get_viewport_rect().size.y + 300.0

	# Centraliza a queda no meio do TextureRect (fundo da fase)
	var fundo = get_node_or_null("TextureRect")
	if fundo:
		ponto_inicial.x = fundo.global_position.x + fundo.size.x / 2.0
	else:
		ponto_inicial.x = global_position.x + size.x / 2.0

	btn_soltar.pressed.connect(_on_soltar_pressed)

func achar_raio(no: Node) -> float:
	for f in no.get_children():
		if f is CollisionShape2D and f.shape is CircleShape2D:
			return f.shape.radius * f.global_scale.x
	return 30.0

func tornar_solido(no: Node2D):
	if no is PhysicsBody2D:
		return
	var corpo = StaticBody2D.new()
	var mat = PhysicsMaterial.new()
	mat.bounce = 0.4
	corpo.physics_material_override = mat
	add_child(corpo)
	corpo.global_transform = no.global_transform
	for filho in no.get_children():
		if filho is CollisionShape2D:
			filho.reparent(corpo)

func rects_da_caixa(caixa: Node) -> Array:
	var lista: Array = []
	for f in caixa.get_children():
		if f is CollisionShape2D and f.shape is RectangleShape2D:
			var t: Transform2D = f.global_transform
			var m: Vector2 = f.shape.size / 2.0
			var cantos = [
				t * Vector2(-m.x, -m.y), t * Vector2(m.x, -m.y),
				t * Vector2(m.x, m.y), t * Vector2(-m.x, m.y)
			]
			var r = Rect2(cantos[0], Vector2.ZERO)
			for c in cantos:
				r = r.expand(c)
			lista.append(r)
	return lista

func criar_parede(centro: Vector2, tamanho: Vector2):
	var corpo = StaticBody2D.new()
	corpo.position = centro
	var col = CollisionShape2D.new()
	var forma = RectangleShape2D.new()
	forma.size = tamanho
	col.shape = forma
	corpo.add_child(col)
	add_child(corpo)

func _on_soltar_pressed():
	if bola_ativa:
		return
	bola_ativa = true
	resolvido = false
	btn_soltar.disabled = true

	bola = RigidBody2D.new()
	bola.global_position = ponto_inicial + Vector2(randf_range(-2.0, 2.0), 0)
	var forma = CircleShape2D.new()
	forma.radius = raio_bola
	var col = CollisionShape2D.new()
	col.shape = forma
	bola.add_child(col)
	var mat = PhysicsMaterial.new()
	mat.bounce = 0.45
	mat.friction = 0.2
	bola.physics_material_override = mat
	bola.continuous_cd = RigidBody2D.CCD_MODE_CAST_RAY

	# visual da bola (circulo laranja)
	var visual = Polygon2D.new()
	var pontos = PackedVector2Array()
	for i in 24:
		var ang = TAU * i / 24.0
		pontos.append(Vector2(cos(ang), sin(ang)) * raio_bola)
	visual.polygon = pontos
	visual.color = Color(1.0, 0.55, 0.1)
	bola.add_child(visual)

	add_child(bola)

func _physics_process(_delta):
	if not bola_ativa or resolvido:
		return
	var p = bola.global_position

	for r in rects_s:
		if r.has_point(p):
			finalizar(true)
			return
	for r in rects_n:
		if r.has_point(p):
			finalizar(false)
			return

	# seguranca: se a bola escapar, recomeca
	if p.y > limite_y:
		bola.queue_free()
		bola_ativa = false
		btn_soltar.disabled = false

func finalizar(terminar: bool):
	resolvido = true
	bola.freeze = true
	if terminar:
		label_resultado.text = "FIM DE JOGO!"
	else:
		label_resultado.text = "Voltando ao início..."

	await get_tree().create_timer(1.3).timeout

	if terminar:
		get_tree().quit()
	else:
		get_tree().change_scene_to_file(CENA_INICIO)
