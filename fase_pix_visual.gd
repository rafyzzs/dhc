extends RefCounted
## Cenário em pixels desenhado no Godot; a geometria vem da própria fase.

const PIXEL = preload("res://upheaval/upheavtt.ttf")
const TINTA := Color("26273e")
var mapa: Node2D

func desenhar(fase: Node2D) -> void:
	mapa = fase
	if mapa.sala:
		_interior()
	else:
		_exterior()
	_chao()
	for moeda in mapa.moedas:
		_moeda(moeda)
	for inimigo in mapa.inimigos:
		var surgindo: float = inimigo.get("surgindo", 0.0)
		if surgindo > 0.0:
			mapa.draw_set_transform(inimigo.pos + Vector2(0, 24), 0, Vector2(1, 1.0 - surgindo / 0.35))
			_virus(Vector2(0, -24))
			mapa.draw_set_transform(Vector2.ZERO)
		else:
			_virus(inimigo.pos)
	if mapa.ataque_visual > 0.0:
		mapa.draw_arc(mapa.jogador.position, 110, 0, TAU, 32, Color("fff3a6"), 5)

func _exterior() -> void:
	_ret(Rect2(0, 0, 1440, 810), Color("6399fa"))
	for dado in [Vector2(90, 210), Vector2(520, 160), Vector2(1030, 220), Vector2(1310, 165)]:
		_nuvem(dado)
	_morro(Vector2(110, 660), 240, Color("56b66b"))
	_morro(Vector2(650, 660), 320, Color("76ce75"))
	_morro(Vector2(1240, 660), 270, Color("56b66b"))
	for x in [30, 600, 790, 1190]:
		_arbusto(Vector2(x, 636))
	_porta(340, "LAB", true, "E / ENTRAR")
	_porta(1140, "SAÍDA", mapa.pago, "E / AVANCAR" if mapa.pago else "PIX PENDENTE")
	for ret in mapa.CANOS:
		_cano(ret)
	for indice in range(mapa.BLOCOS.size()):
		var ret: Rect2 = mapa.BLOCOS[indice]
		for i in range(3):
			var bloco := Rect2(ret.position + Vector2(i * 48, 0), Vector2(48, 48))
			var usado: bool = i == 1 and mapa.caixas_usadas.has(indice)
			if i == 1 and mapa.caixas_impacto.has(indice):
				var decorrido: float = mapa.tempo - mapa.caixas_impacto[indice]
				if decorrido < 0.22:
					bloco.position.y -= sin(decorrido / 0.22 * PI) * 10.0
			_bloco(bloco, i == 1 and not usado, usado)
	for ret in mapa.DEGRAUS:
		for y in range(int(ret.position.y), 660, 48):
			_bloco(Rect2(ret.position.x, y, 48, 48))
	# Bandeira ao final do percurso.
	_ret(Rect2(1380, 380, 6, 280), Color("f8f3cf"))
	_ret(Rect2(1342, 392, 38, 30), Color("39b54a"))
	_texto("DHC", Vector2(1345, 414), 16, TINTA)

func _interior() -> void:
	_ret(Rect2(0, 0, 1440, 810), Color("202b50"))
	for y in range(0, 660, 48):
		for x in range(-48 if y % 96 == 39 else 0, 1440, 96):
			_ret(Rect2(x + 2, y + 2, 92, 44), Color("293b60"))
	for x in [320, 850, 1300]:
		_ret(Rect2(x, 238, 20, 36), Color("80533e"))
		_ret(Rect2(x - 5, 218, 30, 24), Color("f5a742"))
		_ret(Rect2(x + 3, 209, 14, 27), Color("ffe8a0"))
	_porta(150, "CORREDOR", true, "E / VOLTAR")
	_texto("LABORATORIO / TERMINAL 01", Vector2(450, 195), 27, Color("ffe7a3"))
	_texto("PIX: R$ 49,90  /  saida@dhc.test", Vector2(450, 238), 19, Color("abc8eb"))
	for ret in mapa.PLATAFORMAS_SALA:
		for x in range(int(ret.position.x), int(ret.end.x), 48):
			_bloco(Rect2(x, ret.position.y, 48, ret.size.y))
	_ret(Rect2(920, 560, 330, 22), Color("bc7b45"))
	_ret(Rect2(920, 560, 330, 5), Color("f0ba71"))
	for x in [940, 1210]:
		_ret(Rect2(x, 582, 18, 78), Color("835138"))
	_ret(Rect2(1010, 445, 155, 100), Color("0c172c"))
	_ret(Rect2(1016, 451, 143, 88), Color("76829b"))
	_ret(Rect2(1022, 457, 131, 76), Color("963c59") if not mapa.inimigos.is_empty() else Color("2c856e"))
	_ret(Rect2(1080, 545, 12, 15), Color("76829b"))
	_texto("VIRUS!" if not mapa.inimigos.is_empty() else "BANCO DHC", Vector2(1030, 502), 17)
	_texto("APROXIME-SE / E", Vector2(973, 407), 21, Color("ffe7a3"))

func _chao() -> void:
	_ret(Rect2(0, 660, 1440, 150), Color("643d35"))
	for y in range(664, 810, 28):
		for x in range(-24 if y == 692 else 0, 1440, 48):
			_ret(Rect2(x + 2, y + 2, 44, 24), Color("bd784b") if not mapa.sala else Color("65748b"))
	_ret(Rect2(0, 660, 1440, 8), Color("65c648") if not mapa.sala else Color("b7c4d4"))
	if not mapa.sala:
		for x in range(0, 1440, 24):
			_ret(Rect2(x, 668, 12, 5), Color("337b3c"))

func _cano(ret: Rect2) -> void:
	_ret(ret.grow(3), Color("154936"))
	_ret(ret, Color("2b9f46"))
	_ret(Rect2(ret.position + Vector2(8, 0), Vector2(13, ret.size.y)), Color("90dc54"))
	_ret(Rect2(ret.position + Vector2(24, 0), Vector2(6, ret.size.y)), Color("54c54c"))
	_ret(Rect2(ret.end.x - 13, ret.position.y, 13, ret.size.y), Color("247139"))
	var borda := Rect2(ret.position - Vector2(8, 0), Vector2(ret.size.x + 16, 24))
	_ret(borda.grow(3), Color("154936"))
	_ret(borda, Color("47b64a"))
	_ret(Rect2(borda.position, Vector2(borda.size.x, 5)), Color("a4ee65"))
	_ret(Rect2(borda.position + Vector2(0, 19), Vector2(borda.size.x, 5)), Color("21773b"))

func _bloco(ret: Rect2, pergunta: bool = false, usado: bool = false) -> void:
	_ret(ret, Color("713f30"))
	_ret(ret.grow(-3), Color("8b6245") if usado else (Color("edac42") if pergunta else Color("c67a49")))
	_ret(Rect2(ret.position + Vector2(3, 3), Vector2(ret.size.x - 6, 5)), Color("ffdb8c"))
	if usado:
		for canto in [Vector2(7, 10), Vector2(37, 10), Vector2(7, 37), Vector2(37, 37)]:
			_ret(Rect2(ret.position + canto, Vector2(3, 3)), Color("53382c"))
	elif pergunta:
		_texto("?", ret.position + Vector2(14, 36), 34, Color("fff0bc"))
		for canto in [Vector2(7, 10), Vector2(37, 10), Vector2(7, 37), Vector2(37, 37)]:
			_ret(Rect2(ret.position + canto, Vector2(3, 3)), Color("8a501d"))
	else:
		var meio := ret.position.y + ret.size.y / 2
		mapa.draw_line(Vector2(ret.position.x, meio), Vector2(ret.end.x, meio), Color("713f30"), 3)
		mapa.draw_line(Vector2(ret.position.x + 24, ret.position.y), Vector2(ret.position.x + 24, meio), Color("713f30"), 3)

func _porta(x: float, titulo: String, aberta: bool, legenda: String) -> void:
	# Pequena entrada de castelo com moldura de tijolos.
	for y in range(450, 660, 42):
		_bloco(Rect2(x - 78, y, 38, 42))
		_bloco(Rect2(x + 40, y, 38, 42))
	for dx in [-78, -39, 0, 39]:
		_bloco(Rect2(x + dx, 412, 39, 38))
	_ret(Rect2(x - 40, 450, 80, 210), Color("472d32"))
	for dx in [-31, -10, 11]:
		_ret(Rect2(x + dx, 458, 17, 202), Color("96603d"))
	_ret(Rect2(x + 21, 558, 9, 9), Color("ffdd73"))
	_texto(titulo, Vector2(x - PIXEL.get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x / 2, 398), 20, Color("fff4dc"))
	if not aberta:
		_ret(Rect2(x - 37, 506, 74, 12), Color("c4cad5"))
		_ret(Rect2(x - 37, 594, 74, 12), Color("c4cad5"))
		_ret(Rect2(x - 10, 535, 26, 31), Color("f6c351"))
		_ret(Rect2(x - 4, 525, 14, 15), Color("f6c351"))
	else:
		_ret(Rect2(x - 12, 472, 24, 10), Color("9fdf78"))
	_texto(legenda, Vector2(x - 73, 688), 14, Color("fff0bc"))

func _nuvem(pos: Vector2) -> void:
	var deslocamento := fmod(mapa.tempo * 3.0, 1550.0)
	pos.x = fposmod(pos.x + deslocamento + 150, 1650) - 150
	_ret(Rect2(pos + Vector2(0, 20), Vector2(126, 28)), Color("d9ecff"))
	_ret(Rect2(pos + Vector2(16, 6), Vector2(92, 36)), Color("fff9ed"))
	_ret(Rect2(pos + Vector2(35, -5), Vector2(50, 42)), Color("fff9ed"))

func _morro(pos: Vector2, largura: float, cor: Color) -> void:
	var pontos := PackedVector2Array([pos + Vector2(-largura / 2, 0), pos + Vector2(-largura / 2, -30), pos + Vector2(-largura / 3, -30), pos + Vector2(-largura / 3, -90), pos + Vector2(-largura / 6, -90), pos + Vector2(-largura / 6, -145), pos + Vector2(largura / 6, -145), pos + Vector2(largura / 6, -90), pos + Vector2(largura / 3, -90), pos + Vector2(largura / 3, -30), pos + Vector2(largura / 2, -30), pos + Vector2(largura / 2, 0)])
	mapa.draw_colored_polygon(pontos, cor)
	_ret(Rect2(pos + Vector2(-15, -114), Vector2(7, 20)), Color("348657"))
	_ret(Rect2(pos + Vector2(13, -114), Vector2(7, 20)), Color("348657"))

func _arbusto(pos: Vector2) -> void:
	_ret(Rect2(pos, Vector2(112, 24)), Color("25874b"))
	_ret(Rect2(pos + Vector2(13, -15), Vector2(86, 25)), Color("43ac52"))
	_ret(Rect2(pos + Vector2(35, -26), Vector2(40, 28)), Color("43ac52"))

func _moeda(pos: Vector2) -> void:
	var largura := 8.0 + absf(sin(mapa.tempo * 4.0)) * 10.0
	_ret(Rect2(pos - Vector2(largura / 2 + 3, 16), Vector2(largura + 6, 32)), Color("bd7927"))
	_ret(Rect2(pos - Vector2(largura / 2, 13), Vector2(largura, 26)), Color("ffdb57"))
	_ret(Rect2(pos + Vector2(-2, -9), Vector2(4, 18)), Color("fff2ae"))

func _virus(pos: Vector2) -> void:
	var cor := Color("d66c92")
	_ret(Rect2(pos - Vector2(22, 22), Vector2(44, 38)), Color("793a65"))
	_ret(Rect2(pos - Vector2(18, 18), Vector2(36, 30)), cor)
	for lado in [-1, 1]:
		_ret(Rect2(pos + Vector2(lado * 25 - 5, -9), Vector2(10, 10)), cor)
		_ret(Rect2(pos + Vector2(lado * 10 - 4, -29), Vector2(8, 10)), cor)
		_ret(Rect2(pos + Vector2(lado * 11 - 5, -7), Vector2(10, 11)), Color("fff0d4"))
		_ret(Rect2(pos + Vector2(lado * 11 - 2, -4), Vector2(4, 7)), TINTA)
		_ret(Rect2(pos + Vector2(lado * 14 - 8, 16), Vector2(16, 7)), TINTA)

func _placa(texto: String, ret: Rect2) -> void:
	_ret(ret.grow(3), Color("76452f"))
	_ret(ret, Color("f5ce88"))
	_texto(texto, ret.position + Vector2(12, 26), 21, Color("653b31"))

func _ret(ret: Rect2, cor: Color) -> void:
	mapa.draw_rect(ret, cor)

func _texto(texto: String, pos: Vector2, tamanho: int = 22, cor: Color = Color("fff6df")) -> void:
	mapa.draw_string(PIXEL, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, cor)
