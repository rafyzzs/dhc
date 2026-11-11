extends Node2D
## Protótipo independente. Emita fase_concluida ou configure proxima_fase para integrar.
signal fase_concluida

@export_file("*.tscn") var proxima_fase: String = ""

const Jogador = preload("res://fase_pix_personagem.gd")
const VisualRetro = preload("res://fase_pix_visual.gd")
const FUNDO := Color("101b2b")
const TEXTO := Color("e8f0f6")
const VERDE := Color("65e5b0")
const AZUL := Color("81b8ed")
const CHAVE := "saida@dhc.test"
const VALOR_CENTAVOS := 4990

var jogador: CharacterBody2D
var interface: Control
var janela: Control
var objetivo: Label
var dica: Label
var sala := false
var computador_armado := true
var instalado := false
var pago := false
var concluido := false
var baixando := false
var falhas := 0
var danos := 0
var tempo := 0.0
var ataque_cooldown := 0.0
var ataque_visual := 0.0
var inimigos: Array[Dictionary] = []
var aviso := "Entre na porta 01 para encontrar o computador."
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
var placar: Label

# As mesmas medidas são usadas pelo desenho e pelas colisões.
const CANOS: Array[Rect2] = [Rect2(490, 572, 80, 88), Rect2(900, 540, 80, 120)]
const BLOCOS: Array[Rect2] = [Rect2(600, 452, 144, 48), Rect2(1000, 420, 144, 48)]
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
	interface = Control.new()
	interface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	interface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(interface)
	var titulo := _rotulo(interface, "DHC / MUNDO 1-4", Rect2(50, 20, 800, 35), 25)
	titulo.add_theme_font_override("font", preload("res://upheaval/upheavtt.ttf"))
	placar = _rotulo(interface, "", Rect2(815, 24, 390, 35), 20, Color("ffdf86"))
	objetivo = _rotulo(interface, "", Rect2(50, 73, 1300, 45), 27)
	dica = _rotulo(interface, "", Rect2(50, 737, 1330, 40), 19, AZUL)
	_botao(interface, "Reiniciar", Rect2(1230, 23, 155, 36), _reiniciar, Color("2a4057"))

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
		superficies.append_array(BLOCOS)
		superficies.append_array(DEGRAUS)
	for ret in superficies:
		var corpo := StaticBody2D.new()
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
	placar.text = "MOEDAS %02d   /   PIX %s" % [moedas_coletadas, "OK" if pago else "--"]
	objetivo.text = "02 / Atravesse a porta liberada." if pago else "01 / Baixe o Banco DHC e faça o Pix para liberar a próxima porta."
	if not inimigos.is_empty():
		objetivo.text = "SISTEMA INFECTADO / Elimine os %d vírus para tentar novamente." % inimigos.size()
	if is_instance_valid(janela):
		dica.text = "ESC  Fechar computador   •   Toda operação acontece dentro do jogo."
	elif aviso_tempo > 0.0:
		dica.text = aviso
	else:
		dica.text = "A/D ou ←/→  Mover     ESPAÇO  Pular     E  Portas / computador     X  Atacar     ESC  Fechar"
	if not jogador.bloqueado:
		for i in range(moedas.size() - 1, -1, -1):
			if jogador.position.distance_to(moedas[i]) < 43:
				moedas_pegas[Vector3(moedas[i].x, moedas[i].y, 1 if sala else 0)] = true
				moedas.remove_at(i)
				moedas_coletadas += 1
		_atualizar_inimigos(delta)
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

func _interagir() -> void:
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
		elif absf(x - 720) < 95:
			_abrir_mural()
		elif absf(x - 1140) < 95:
			if pago:
				_concluir()
			else:
				_notificar("Porta bloqueada. O comprovante do Pix é a sua chave.")

func _trocar_sala(entrar: bool) -> void:
	sala = entrar
	_montar_obstaculos()
	jogador.position = Vector2(230 if entrar else 450, 628)
	jogador.velocity = Vector2.ZERO
	computador_armado = true
	_notificar("Aproxime-se do computador para acessar o navegador." if entrar else "Você voltou ao corredor.")

func _atualizar_inimigos(delta: float) -> void:
	for i in range(inimigos.size() - 1, -1, -1):
		var pos: Vector2 = inimigos[i].pos
		pos.x = move_toward(pos.x, jogador.position.x, (82.0 + i * 8.0) * delta)
		inimigos[i].pos = pos
		if absf(pos.x - jogador.position.x) < 37 and absf(pos.y - jogador.position.y) < 60:
			if jogador.velocity.y > 70.0 and jogador.position.y < pos.y - 25.0:
				inimigos.remove_at(i)
				jogador.velocity.y = -440.0
			elif jogador.invulneravel <= 0.0:
				danos += 1
				jogador.invulneravel = 1.5
				jogador.position.x = clampf(jogador.position.x + (-100.0 if pos.x > jogador.position.x else 100.0), 60, 1380)
				_notificar("Contato com vírus! Use X de perto ou pule sobre ele. Sem perda de progresso.")
			if inimigos.is_empty():
				_sistema_limpo()

func _atacar() -> void:
	if ataque_cooldown > 0.0:
		return
	ataque_cooldown = 0.38
	ataque_visual = 0.18
	var havia_inimigos := not inimigos.is_empty()
	for i in range(inimigos.size() - 1, -1, -1):
		var pos: Vector2 = inimigos[i].pos
		if jogador.position.distance_to(pos) < 125:
			inimigos.remove_at(i)
	if havia_inimigos and inimigos.is_empty():
		_sistema_limpo()

func _sistema_limpo() -> void:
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
	var tela := _base_janela("Navegador  /  Central de downloads")
	_painel(tela, Rect2(80, 105, 1280, 37), Color("d8dfe8"))
	_rotulo(tela, "↻   downloads.dhc.test / banco-dhc     •     ambiente fictício", Rect2(100, 110, 1200, 30), 17, Color("35465e"))
	_rotulo(tela, "BAIXA TUDO", Rect2(100, 162, 600, 45), 32, Color("20334d"))
	_rotulo(tela, "Seu banco. Um clique. Talvez.", Rect2(100, 207, 650, 30), 19, Color("607087"))
	_painel(tela, Rect2(100, 262, 815, 135), Color("172b4a"))
	_rotulo(tela, "SEU DOWNLOAD ESTÁ PRONTO!", Rect2(120, 274, 490, 42), 27)
	_rotulo(tela, "Acelere seu PC em até 900%", Rect2(120, 320, 470, 30), 18, AZUL)
	_botao(tela, "DOWNLOAD AGORA ↓", Rect2(595, 300, 295, 64), _infectar, Color("229e60"))
	_rotulo(tela, "Publicidade • TurboPC.exe", Rect2(120, 364, 600, 25), 13, Color("a7b5c9"))
	_painel(tela, Rect2(940, 163, 395, 407), Color("f7d879"))
	_rotulo(tela, "VOCÊ É O VISITANTE\nNº 1.000.000!", Rect2(960, 187, 350, 84), 29, Color("613c2b"))
	_rotulo(tela, "Resgate seu prêmio e instale\no assistente de segurança.", Rect2(960, 285, 350, 70), 20, Color("613c2b"))
	_botao(tela, "BAIXAR GRÁTIS", Rect2(960, 385, 350, 65), _infectar, Color("a9405d"))
	_rotulo(tela, "Patrocinado • PremiosDHC.exe", Rect2(960, 517, 350, 28), 13, Color("73572f"))
	_rotulo(tela, "Banco DHC / Desktop", Rect2(100, 421, 800, 40), 28, Color("20334d"))
	_rotulo(tela, "Versão 1.0 • Editor: Banco DHC • Arquivo: banco-dhc.exe\nEscolha a origem do arquivo antes de instalar.", Rect2(100, 467, 800, 65), 18, Color("59687c"))
	_botao(tela, "Baixar com gerenciador (recomendado)", Rect2(100, 552, 815, 59), _infectar, Color("375ab6"))
	_rotulo(tela, "Oferta de parceiro • instala DownloadHelper.exe", Rect2(100, 615, 815, 26), 13, Color("6b7583"))
	_botao(tela, "Download direto • banco-dhc.exe • servidor oficial", Rect2(100, 670, 815, 34), _baixar_real, Color("586878"))
	_rotulo(tela, "DHC Labs • Os anúncios pertencem aos anunciantes.", Rect2(100, 717, 1100, 25), 13, Color("657184"))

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

func _abrir_mural() -> void:
	var tela := _base_janela("Porta 00  /  Mural da portaria")
	_rotulo(tela, "AVISO AOS VISITANTES", Rect2(150, 160, 1100, 60), 35, Color("20334d"))
	_rotulo(tela, "01  Entre no laboratório e encontre o computador.\n\n02  Instale o aplicativo publicado pelo Banco DHC.\n       Anúncios também podem parecer botões de download.\n\n03  Faça um Pix de R$ 49,90 para %s.\n\n04  O comprovante libera a porta 02." % CHAVE, Rect2(150, 270, 1140, 350), 25, Color("375c60"))

func _concluir() -> void:
	if concluido:
		return
	concluido = true
	fase_concluida.emit()
	if not proxima_fase.is_empty():
		get_tree().change_scene_to_file(proxima_fase)
		return
	var tela := _base_janela("DHC  /  Fim do protótipo")
	_rotulo(tela, "PORTA 02 / ACESSO LIBERADO", Rect2(150, 155, 1150, 70), 37, Color("237765"))
	_rotulo(tela, "Você encontrou o download oficial e concluiu o Pix.\n\nDownloads falsos: %d\nContatos com vírus: %d\n\nAnúncios imitam ações legítimas para desviar sua atenção.\nConferir a origem do arquivo fez a diferença." % [falhas, danos], Rect2(150, 260, 1150, 330), 25, Color("375c60"))
	_botao(tela, "Jogar novamente", Rect2(150, 630, 440, 60), _reiniciar, Color("237765"))
	_botao(tela, "Explorar o mapa", Rect2(750, 630, 440, 60), _fechar_janela, Color("586878"))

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
