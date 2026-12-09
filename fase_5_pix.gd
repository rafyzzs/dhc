extends Node2D
## Protótipo independente. Emita fase_concluida ou configure proxima_fase para integrar.
signal fase_concluida

@export_file("*.tscn") var proxima_fase: String = ""

const Jogador = preload("res://fase_pix_personagem.gd")
const VisualRetro = preload("res://fase_pix_visual.gd")
@onready var musica_mario: AudioStreamPlayer = $MusicaMario
@onready var som_pulo: AudioStreamPlayer = $Pulo
@onready var som_goorba: AudioStreamPlayer = $Goorba
@onready var som_cano: AudioStreamPlayer = $Cano
@onready var som_moeda: AudioStreamPlayer = $Moeda

const AUDIO_MUSICA = preload("res://assets/audios/Super Mario Bros. Theme Song.mp3")
const AUDIO_PULO = preload("res://assets/audios/Jump.mp3")
const AUDIO_GOORBA = preload("res://assets/audios/Goorba.mp3")
const AUDIO_CANO = preload("res://assets/audios/Cano.mp3")
const AUDIO_MOEDA = preload("res://assets/audios/Coin.mp3")
const FUNDO := Color("101b2b")
const TEXTO := Color("e8f0f6")
const VERDE := Color("65e5b0")
const AZUL := Color("81b8ed")
const CHAVE := "saida@dhc.test"
const VALOR_CENTAVOS := 4990

var jogador: CharacterBody2D
var interface: Control
var janela: Control
var dica: Label
var sala := false
var computador_armado := true
var instalado := false
var pago := false
var concluido := false
var baixando := false
var falhas := 0
var danos := 0
const VIDAS_MAXIMAS := 3
var coracoes: Control
var icones_vida: Array[Label] = []
var tempo := 0.0
var ataque_cooldown := 0.0
var ataque_visual := 0.0
var inimigos: Array[Dictionary] = []
var inimigos_exterior: Array[Dictionary] = []
var inimigos_laboratorio: Array[Dictionary] = []
var caixas_usadas: Dictionary = {}
var caixas_impacto: Dictionary = {}
var aviso := "Entre no LAB e encontre o computador para liberar a saída."
var aviso_tempo := 7.0
var fonte: Font = ThemeDB.fallback_font
var escala_anterior: Vector2i
var modo_anterior: int
var aspecto_anterior: int
var visual := VisualRetro.new()
var obstaculos: Node2D
var moedas: Array[Vector2] = []
var moedas_coletadas := 0
var moedas_pegas: Dictionary = {}
var mensagem: Label
var saindo := false
var estava_no_chao := true

# As mesmas medidas são usadas pelo desenho e pelas colisões.
const CANOS: Array[Rect2] = [Rect2(490, 572, 80, 88), Rect2(900, 540, 80, 120)]
const BLOCOS: Array[Rect2] = [Rect2(600, 452, 144, 48), Rect2(960, 420, 144, 48)]
const DEGRAUS: Array[Rect2] = [Rect2(1260, 612, 48, 48), Rect2(1308, 564, 48, 96)]
const PLATAFORMAS_SALA: Array[Rect2] = [Rect2(420, 532, 144, 32), Rect2(680, 532, 144, 32)]

func _ready() -> void:
	var janela_jogo := get_window()
	escala_anterior = janela_jogo.content_scale_size
	modo_anterior = janela_jogo.content_scale_mode
	aspecto_anterior = janela_jogo.content_scale_aspect
	janela_jogo.content_scale_size = Vector2i(1440, 810)
	janela_jogo.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	janela_jogo.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	var chao := StaticBody2D.new()
	var colisao := CollisionShape2D.new()
	var forma := RectangleShape2D.new()
	forma.size = Vector2(1440, 100)
	colisao.shape = forma
	chao.position = Vector2(720, 710)
	chao.add_child(colisao)
	add_child(chao)
	_montar_obstaculos()
	jogador = Jogador.new()
	jogador.name = "Mario"
	jogador.position = Vector2(130, 628)
	add_child(jogador)
	jogador.cabecada.connect(_bater_caixa)
	interface = Control.new()
	interface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	interface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(interface)
	dica = _rotulo(interface, "A/D ou ←/→: mover   •   Espaço: pular   •   E: interagir / descer no cano   •   X: atacar   •   Esc: fechar", Rect2(40, 770, 1360, 26), 16, Color("fff4dc"))
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mensagem = _rotulo(interface, "", Rect2(40, 733, 1360, 28), 17, Color("fff4dc"))
	mensagem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_botao(interface, "Reiniciar", Rect2(1230, 23, 155, 36), _reiniciar, Color("795338"))
	coracoes = Control.new()
	coracoes.name = "Vidas"
	coracoes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coracoes.z_index = 5
	interface.add_child(coracoes)
	for i in range(VIDAS_MAXIMAS):
		icones_vida.append(_rotulo(coracoes, "♥", Rect2(i * 36, 0, 34, 38), 29))
	_atualizar_coracoes()
	
	musica_mario.stream = AUDIO_MUSICA
	musica_mario.stream.loop = true
	musica_mario.play()

	som_pulo.stream = AUDIO_PULO
	som_goorba.stream = AUDIO_GOORBA
	som_cano.stream = AUDIO_CANO
	som_moeda.stream = AUDIO_MOEDA

func _atualizar_coracoes() -> void:
	coracoes.visible = sala or is_instance_valid(janela) or not inimigos.is_empty() or danos > 0
	coracoes.position = Vector2(1160, 48) if is_instance_valid(janela) else Vector2(50, 23)
	for i in range(VIDAS_MAXIMAS):
		icones_vida[i].text = "♥" if i < VIDAS_MAXIMAS - danos else "♡"
		icones_vida[i].add_theme_color_override("font_color", Color("ff6b78") if i < VIDAS_MAXIMAS - danos else Color("8b929c"))

func _montar_obstaculos() -> void:
	if is_instance_valid(obstaculos):
		# Retira imediatamente as colisões da sala anterior.
		remove_child(obstaculos)
		obstaculos.queue_free()
	obstaculos = Node2D.new()
	obstaculos.name = "Plataformas"
	add_child(obstaculos)
	var superficies: Array[Rect2] = []
	if sala:
		superficies.append_array(PLATAFORMAS_SALA)
	else:
		superficies.append_array(CANOS)
		for plataforma in BLOCOS:
			for coluna in range(3):
				superficies.append(Rect2(plataforma.position + Vector2(coluna * 48, 0), Vector2(48, 48)))
		superficies.append_array(DEGRAUS)
	for ret in superficies:
		var corpo := StaticBody2D.new()
		if not sala:
			for indice in range(BLOCOS.size()):
				if ret.position == BLOCOS[indice].position + Vector2(48, 0):
					corpo.set_meta("caixa", indice)
		var colisao := CollisionShape2D.new()
		var forma := RectangleShape2D.new()
		forma.size = ret.size
		colisao.shape = forma
		# A borda superior do cano também é sólida.
		corpo.position = ret.get_center()
		corpo.add_child(colisao)
		obstaculos.add_child(corpo)
		if not sala and ret in CANOS:
			var borda := CollisionShape2D.new()
			var forma_borda := RectangleShape2D.new()
			forma_borda.size = Vector2(ret.size.x + 16, 24)
			borda.shape = forma_borda
			borda.position = Vector2(0, -ret.size.y / 2 + 12)
			corpo.add_child(borda)
	moedas.clear()
	for ret in (PLATAFORMAS_SALA if sala else BLOCOS):
		for offset in [24, 72, 120]:
			var pos := Vector2(ret.position.x + offset, ret.position.y - 34)
			if not moedas_pegas.has(Vector3(pos.x, pos.y, 1 if sala else 0)):
				moedas.append(pos)

func _exit_tree() -> void:
	if is_instance_valid(get_window()):
		get_window().content_scale_size = escala_anterior
		get_window().content_scale_mode = modo_anterior
		get_window().content_scale_aspect = aspecto_anterior

func _process(delta: float) -> void:
	tempo += delta
	aviso_tempo = maxf(aviso_tempo - delta, 0.0)
	ataque_cooldown = maxf(ataque_cooldown - delta, 0.0)
	ataque_visual = maxf(ataque_visual - delta, 0.0)
	mensagem.text = aviso if aviso_tempo > 0.0 else ""
	_atualizar_coracoes()
	if saindo:
		return
	if not jogador.bloqueado:
		var no_chao := jogador.is_on_floor()
		if estava_no_chao and not no_chao and jogador.velocity.y < -150.0:
			som_pulo.play(0.5)
		estava_no_chao = no_chao
		for i in range(moedas.size() - 1, -1, -1):
			if jogador.position.distance_to(moedas[i]) < 43:
				moedas_pegas[Vector3(moedas[i].x, moedas[i].y, 1 if sala else 0)] = true
				moedas.remove_at(i)
				moedas_coletadas += 1
				som_moeda.play(0.3)
		if not sala and _tocando_bandeira():
			_voltar_ao_inicio()
			return
		_atualizar_inimigos(delta)
		if saindo:
			return
		if sala and inimigos.is_empty() and computador_armado and absf(jogador.position.x - 1080) < 105:
			_abrir_computador()
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE and is_instance_valid(janela):
		_fechar_janela()
		get_viewport().set_input_as_handled()
		return
	if jogador.bloqueado:
		return
	if event.physical_keycode == KEY_X:
		_atacar()
	if event.physical_keycode == KEY_E:
		_interagir()

func _sobre_cano() -> bool:
	if sala or not jogador.is_on_floor():
		return false
	for cano in CANOS:
		if jogador.position.x >= cano.position.x - 8 and jogador.position.x <= cano.end.x + 8 and absf(jogador.position.y + 31 - cano.position.y) < 5:
			return true
	return false

func _tocando_bandeira() -> bool:
	return Rect2(1342, 380, 46, 280).intersects(Rect2(jogador.position - Vector2(18, 31), Vector2(36, 62)))

func _voltar_fase_anterior() -> void:
	if saindo:
		return
	saindo = true
	jogador.bloqueado = true
	musica_mario.stop()
	som_cano.play()
	await get_tree().create_timer(0.8).timeout
	get_tree().change_scene_to_file("res://fase_4_volume.tscn")

func _voltar_ao_inicio() -> void:
	if saindo:
		return
	saindo = true
	jogador.bloqueado = true
	get_node("/root/GameManager").reset_game()

func _interagir() -> void:
	if saindo:
		return
	if _sobre_cano():
		_voltar_fase_anterior()
		return
	if jogador.position.y < 590:
		_notificar("Desça até a porta para entrar. Use Espaço para pular os canos!")
		return
	var x := jogador.position.x
	if sala:
		if not inimigos.is_empty():
			_notificar("Elimine os vírus: aproxime-se e use X, ou pule sobre eles.")
		elif x < 240:
			_trocar_sala(false)
		elif absf(x - 1080) < 150:
			_abrir_computador()
	else:
		if absf(x - 340) < 95:
			_trocar_sala(true)
		elif absf(x - 1140) < 95:
			if pago:
				_concluir()
			else:
				_notificar("Porta bloqueada. O comprovante do Pix é a sua chave.")

func _trocar_sala(entrar: bool) -> void:
	if sala:
		inimigos_laboratorio = inimigos
	else:
		inimigos_exterior = inimigos
	sala = entrar
	inimigos = inimigos_laboratorio if sala else inimigos_exterior
	_montar_obstaculos()
	jogador.position = Vector2(230 if entrar else 450, 628)
	jogador.velocity = Vector2.ZERO
	computador_armado = true
	_notificar("Aproxime-se do computador para acessar o navegador." if entrar else "Você voltou ao corredor.")

func _bater_caixa(corpo: Node2D) -> void:
	if sala or saindo or not corpo.has_meta("caixa"):
		return
	var indice: int = corpo.get_meta("caixa")
	if caixas_usadas.has(indice):
		return
	caixas_usadas[indice] = true
	caixas_impacto[indice] = tempo
	var plataforma := BLOCOS[indice]
	inimigos.append({"pos": plataforma.position + Vector2(72, -24), "caixa": true,
		"surgindo": 0.35, "vy": 0.0, "direcao": -1.0})
	_notificar("Um inimigo saiu da caixa! Pule sobre ele ou use X.")
	queue_redraw()

func _mover_inimigo_caixa(inimigo: Dictionary, delta: float) -> void:
	var pos: Vector2 = inimigo.pos
	var anterior := pos
	pos.x += inimigo.direcao * 85.0 * delta
	inimigo.vy += 1700.0 * delta
	pos.y += inimigo.vy * delta
	var superficies: Array[Rect2] = [Rect2(0, 660, 1440, 100)]
	superficies.append_array(CANOS)
	superficies.append_array(BLOCOS)
	superficies.append_array(DEGRAUS)
	for superficie in superficies:
		if pos.x + 20 > superficie.position.x and pos.x - 20 < superficie.end.x:
			if inimigo.vy >= 0.0 and anterior.y + 24 <= superficie.position.y + 1 and pos.y + 24 >= superficie.position.y:
				pos.y = superficie.position.y - 24
				inimigo.vy = 0.0
			elif pos.y + 23 > superficie.position.y and pos.y - 22 < superficie.end.y:
				pos.x = anterior.x
				inimigo.direcao *= -1.0
	if pos.x < 24 or pos.x > 1416:
		pos.x = clampf(pos.x, 24, 1416)
		inimigo.direcao *= -1.0
	inimigo.pos = pos

func _atualizar_inimigos(delta: float) -> void:
	if saindo:
		return
	for i in range(inimigos.size() - 1, -1, -1):
		if inimigos[i].get("caixa", false):
			if inimigos[i].surgindo > 0.0:
				inimigos[i].surgindo = maxf(0.0, inimigos[i].surgindo - delta)
				continue
			_mover_inimigo_caixa(inimigos[i], delta)
		var pos: Vector2 = inimigos[i].pos
		if not inimigos[i].get("caixa", false):
			pos.x = move_toward(pos.x, jogador.position.x, (82.0 + i * 8.0) * delta)
		inimigos[i].pos = pos
		if absf(pos.x - jogador.position.x) < 37 and absf(pos.y - jogador.position.y) < 60:
			if jogador.velocity.y > 70.0 and jogador.position.y < pos.y - 25.0:
				inimigos.remove_at(i)
				jogador.velocity.y = -440.0
				som_goorba.play(0.3)
			elif jogador.invulneravel <= 0.0:
				danos += 1
				_atualizar_coracoes()
				if danos >= VIDAS_MAXIMAS:
					saindo = true
					jogador.bloqueado = true
					_reiniciar.call_deferred()
					return
				jogador.invulneravel = 1.5
				jogador.position.x = clampf(jogador.position.x + (-100.0 if pos.x > jogador.position.x else 100.0), 60, 1380)
				_notificar("Você perdeu um coração! Use X de perto ou pule sobre os vírus.")
			if inimigos.is_empty():
				_sistema_limpo()

func _atacar() -> void:
	if ataque_cooldown > 0.0:
		return
	ataque_cooldown = 0.38
	ataque_visual = 0.18
	var havia_inimigos := not inimigos.is_empty()
	for i in range(inimigos.size() - 1, -1, -1):
		if inimigos[i].get("surgindo", 0.0) > 0.0:
			continue
		var pos: Vector2 = inimigos[i].pos
		if jogador.position.distance_to(pos) < 125:
			inimigos.remove_at(i)
			som_goorba.play(0.3)
	if havia_inimigos and inimigos.is_empty():
		_sistema_limpo()

func _sistema_limpo() -> void:
	if not sala:
		_notificar("Caminho livre!")
		return
	computador_armado = true
	_notificar("Sistema limpo! Volte ao computador e tente encontrar o arquivo oficial.")

func _notificar(texto: String) -> void:
	aviso = texto
	aviso_tempo = 6.0

func _infectar() -> void:
	if not inimigos.is_empty() or instalado or baixando:
		return
	falhas += 1
	var gerenciador := get_node_or_null("/root/GameManager")
	if gerenciador != null:
		gerenciador.register_error()
	_fechar_janela()
	computador_armado = false
	jogador.position = Vector2(700, 628)
	for x in [350.0, 980.0, 1270.0]:
		inimigos.append({"pos": Vector2(x, 636)})
	_notificar("Download falso! Três vírus escaparam. Use X de perto ou pule sobre eles.")

func _abrir_computador() -> void:
	if baixando:
		_notificar("Instalando o Banco DHC. Aguarde um momento.")
		return
	if not inimigos.is_empty() or is_instance_valid(janela):
		return
	computador_armado = false
	if pago:
		_comprovante()
	elif instalado:
		_abrir_banco()
	else:
		_abrir_site()

func _base_janela(titulo: String) -> Control:
	_fechar_janela()
	jogador.bloqueado = true
	janela = Control.new()
	janela.name = "TelaComputador"
	interface.add_child(janela)
	_painel(janela, Rect2(0, 0, 1440, 810), Color(0.015, 0.025, 0.045, 0.93))
	_painel(janela, Rect2(60, 40, 1320, 720), Color("edf0f5"))
	_painel(janela, Rect2(60, 40, 1320, 52), Color("26374d"))
	_rotulo(janela, titulo, Rect2(82, 49, 1130, 35), 18)
	_botao(janela, "×", Rect2(1312, 46, 50, 37), _fechar_janela, Color("a24253"))
	return janela

func _fechar_janela() -> void:
	if is_instance_valid(janela):
		janela.queue_free()
	janela = null
	if is_instance_valid(jogador):
		jogador.bloqueado = false
	computador_armado = false

func _abrir_site() -> void:
	var tela := _base_janela("Banco DHC para Windows - Central de downloads")
	# Barra do navegador e endereço separados do conteúdo da página.
	_painel(tela, Rect2(60, 92, 1320, 56), Color("e2e5e9"))
	_rotulo(tela, "‹    ›    ↻", Rect2(82, 104, 120, 30), 21, Color("53606d"))
	_painel(tela, Rect2(214, 101, 1125, 36), Color("ffffff"))
	_rotulo(tela, "downloads.dhc.test/windows/banco-dhc", Rect2(234, 106, 1080, 26), 16, Color("46515d"))
	_painel(tela, Rect2(60, 148, 1320, 63), Color("ffffff"))
	_rotulo(tela, "DHC Downloads", Rect2(100, 163, 480, 34), 25, Color("22588a"))
	_rotulo(tela, "Windows     Mac     Android     Categorias", Rect2(880, 169, 450, 28), 16, Color("586574"))
	_painel(tela, Rect2(60, 211, 1320, 1), Color("d4dae0"))
	_rotulo(tela, "Início  /  Windows  /  Finanças  /  Banco DHC", Rect2(100, 226, 1000, 26), 14, Color("737c87"))
	_painel(tela, Rect2(100, 269, 74, 74), Color("237765"))
	_rotulo(tela, "DHC", Rect2(108, 289, 65, 40), 24)
	_rotulo(tela, "Banco DHC", Rect2(194, 265, 680, 45), 32, Color("26313c"))
	_rotulo(tela, "1.0.0  •  Banco DHC  •  Gratuito", Rect2(196, 313, 680, 28), 16, Color("687480"))
	_rotulo(tela, "Gerencie sua conta e faça transferências Pix pelo computador.", Rect2(100, 365, 795, 34), 18, Color("46515d"))
	_painel(tela, Rect2(100, 416, 795, 1), Color("d4dae0"))
	_rotulo(tela, "Informações do arquivo", Rect2(100, 435, 795, 34), 21, Color("26313c"))
	_rotulo(tela, "Sistema         Windows 10 / 11 (64 bits)\nArquivo          banco-dhc.exe\nLicença          Gratuito  •  Português (Brasil)", Rect2(100, 482, 795, 100), 17, Color("596571"))
	_botao(tela, "Baixar com gerenciador (recomendado)", Rect2(100, 597, 795, 51), _infectar, Color("2867a5"))
	_rotulo(tela, "Inclui o DownloadHelper, oferecido por um parceiro.", Rect2(100, 653, 795, 24), 13, Color("747c85"))
	var direto := _botao(tela, "Download direto • banco-dhc.exe • servidor oficial", Rect2(100, 686, 795, 32), _baixar_real, Color("edf0f5"))
	direto.add_theme_color_override("font_color", Color("245e98"))
	direto.add_theme_font_size_override("font_size", 15)
	# Um anúncio plausível de utilitário, com identificação de publicidade.
	_rotulo(tela, "PUBLICIDADE", Rect2(955, 265, 350, 24), 11, Color("7b838b"))
	_painel(tela, Rect2(951, 297, 379, 337), Color("ffffff"))
	_rotulo(tela, "DownloadHelper", Rect2(973, 321, 335, 38), 26, Color("344758"))
	_rotulo(tela, "Seus arquivos, organizados.", Rect2(973, 374, 335, 30), 18, Color("596571"))
	_rotulo(tela, "Pause e retome downloads.\nOrganize arquivos em um só lugar.\nDisponível para Windows.", Rect2(973, 424, 335, 94), 16, Color("687480"))
	_botao(tela, "DOWNLOAD AGORA ↓", Rect2(973, 537, 335, 48), _infectar, Color("33834d"))
	_rotulo(tela, "Patrocinado por DownloadHelper", Rect2(973, 598, 335, 24), 12, Color("858c93"))
	_painel(tela, Rect2(60, 735, 1320, 1), Color("d4dae0"))
	_rotulo(tela, "DHC Downloads    •    Termos de uso    •    Privacidade", Rect2(100, 739, 1150, 20), 12, Color("7b838b"))

func _baixar_real() -> void:
	if baixando or instalado:
		return
	baixando = true
	var tela := _base_janela("Instalador  /  Banco DHC")
	_rotulo(tela, "Banco DHC", Rect2(150, 160, 1100, 60), 40, Color("20334d"))
	_rotulo(tela, "Verificando banco-dhc.exe • Origem: servidor oficial", Rect2(150, 245, 1100, 40), 23, Color("59687c"))
	var barra := ProgressBar.new()
	barra.position = Vector2(150, 340)
	barra.size = Vector2(1100, 36)
	tela.add_child(barra)
	var referencia_barra: WeakRef = weakref(barra)
	var animacao := create_tween()
	animacao.tween_method(func(progresso: float):
		var barra_ativa: ProgressBar = referencia_barra.get_ref()
		if barra_ativa != null:
			barra_ativa.value = progresso
	, 0.0, 100.0, 1.7)
	await animacao.finished
	instalado = true
	baixando = false
	if is_instance_valid(tela) and tela == janela:
		_abrir_banco()
	else:
		_notificar("Banco DHC instalado. Use E no computador para abrir o aplicativo.")

func _abrir_banco() -> void:
	var tela := _base_janela("Banco DHC  /  Aplicativo instalado")
	_painel(tela, Rect2(60, 92, 330, 668), Color("183f3d"))
	_rotulo(tela, "banco\nDHC", Rect2(95, 130, 260, 100), 42, VERDE)
	_rotulo(tela, "CONTA DEMONSTRAÇÃO\n\nSaldo: R$ 100,00\n\nPix\nExtrato\nConfigurações", Rect2(95, 290, 270, 240), 20)
	_rotulo(tela, "Pix / nova transferência", Rect2(435, 125, 850, 55), 32, Color("20334d"))
	_rotulo(tela, "Pedido da porta 02: R$ 49,90 para Portaria DHC\nChave: %s" % CHAVE, Rect2(435, 195, 850, 72), 22, Color("375c60"))
	_rotulo(tela, "Chave Pix", Rect2(435, 295, 800, 30), 20, Color("20334d"))
	var chave := _campo(tela, "Digite a chave do pedido", Vector2(435, 332))
	_rotulo(tela, "Valor (R$)", Rect2(435, 402, 800, 30), 20, Color("20334d"))
	var valor := _campo(tela, "0,00", Vector2(435, 440))
	var erro := _rotulo(tela, "", Rect2(435, 510, 850, 52), 18, Color("a23850"))
	_botao(tela, "Revisar transferência →", Rect2(435, 582, 480, 60), func():
		if chave.text.strip_edges().to_lower() != CHAVE:
			erro.text = "Chave não encontrada. Confira o pedido da porta 02."
			return
		if _centavos(valor.text) != VALOR_CENTAVOS:
			erro.text = "O pedido é de R$ 49,90. Confira o valor informado."
			return
		_revisar_pix()
	, Color("237765"))
	_rotulo(tela, "Simulação do jogo • Nenhum dinheiro real é movimentado.", Rect2(435, 697, 850, 32), 16, Color("657184"))

func _centavos(texto: String) -> int:
	var normalizado := texto.strip_edges().replace(",", ".")
	if normalizado.is_empty() or not normalizado.is_valid_float():
		return -1
	var partes := normalizado.split(".")
	if partes.size() > 2 or (partes.size() == 2 and partes[1].length() > 2):
		return -1
	return roundi(normalizado.to_float() * 100.0)

func _revisar_pix() -> void:
	var tela := _base_janela("Banco DHC  /  Revisão do Pix")
	_rotulo(tela, "Confira antes de confirmar", Rect2(160, 150, 1100, 70), 36, Color("20334d"))
	_rotulo(tela, "R$ 49,90\n\nPara: Portaria DHC\nChave: %s\nInstituição: Banco DHC\nFinalidade: liberar a porta 02" % CHAVE, Rect2(160, 250, 1100, 270), 26, Color("375c60"))
	_botao(tela, "Voltar", Rect2(160, 600, 240, 60), _abrir_banco, Color("586878"))
	_botao(tela, "Confirmar Pix", Rect2(810, 600, 460, 60), _confirmar_pix, Color("237765"))

func _confirmar_pix() -> void:
	if not instalado or pago:
		return
	pago = true
	_comprovante()

func _comprovante() -> void:
	var tela := _base_janela("Banco DHC  /  Comprovante")
	_rotulo(tela, "✓  Pix realizado com sucesso", Rect2(160, 155, 1130, 70), 37, Color("237765"))
	_rotulo(tela, "R$ 49,90 → Portaria DHC\n\nSaldo restante: R$ 50,10\nA porta 02 foi liberada.\nFeche o computador e volte ao corredor.", Rect2(160, 270, 1100, 250), 27, Color("375c60"))
	_botao(tela, "Voltar ao jogo", Rect2(160, 610, 500, 60), _fechar_janela, Color("237765"))

func _concluir() -> void:
	if concluido:
		return
	concluido = true
	get_tree().change_scene_to_file("res://transições/transicao_nivel_5_6.tscn")

func _reiniciar() -> void:
	get_tree().reload_current_scene()

func _campo(pai: Control, placeholder: String, pos: Vector2) -> LineEdit:
	var campo := LineEdit.new()
	campo.position = pos
	campo.size = Vector2(800, 52)
	campo.placeholder_text = placeholder
	campo.add_theme_font_size_override("font_size", 23)
	pai.add_child(campo)
	return campo

func _painel(pai: Control, ret: Rect2, cor: Color) -> ColorRect:
	var painel := ColorRect.new()
	painel.position = ret.position
	painel.size = ret.size
	painel.color = cor
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(painel)
	return painel

func _rotulo(pai: Control, texto: String, ret: Rect2, tamanho: int = 22, cor: Color = TEXTO) -> Label:
	var label := Label.new()
	label.position = ret.position
	label.size = ret.size
	label.text = texto
	label.add_theme_font_size_override("font_size", tamanho)
	label.add_theme_color_override("font_color", cor)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(label)
	return label

func _botao(pai: Control, texto: String, ret: Rect2, acao: Callable, cor: Color) -> Button:
	var botao := Button.new()
	botao.position = ret.position
	botao.size = ret.size
	botao.text = texto
	botao.add_theme_font_size_override("font_size", 19)
	for estado in ["normal", "hover", "pressed", "focus"]:
		var estilo := StyleBoxFlat.new()
		estilo.bg_color = cor.lightened(0.12) if estado == "hover" else cor
		estilo.set_corner_radius_all(5)
		if estado == "focus":
			estilo.set_border_width_all(2)
			estilo.border_color = VERDE
		botao.add_theme_stylebox_override(estado, estilo)
	botao.pressed.connect(acao)
	pai.add_child(botao)
	return botao

func _draw() -> void:
	visual.desenhar(self)
