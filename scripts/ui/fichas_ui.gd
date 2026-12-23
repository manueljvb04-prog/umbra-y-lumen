class_name FichasUi
extends RefCounted
## El Reparto: la ficha de cada luchador, delante de su casa. Dibuja sobre el menú (m).
## m.index es quién y m.page qué cara de la ficha: 0 su vida, 1 los demás y su secreto.

const PAGE := Rect2(520, 134, 716, 500)
const TEXT := 19
const BIO := 21
const ROOM := 652.0


static func input(m: Menu, any: int, yes: bool, no: bool) -> void:
	var side := int(bool(any & Controls.RIGHT)) - int(bool(any & Controls.LEFT))
	if side != 0:
		m.index = posmod(m.index + side, Menu.ROSTER.size())
		m.page = 0
		m.page_age = 0
		Sfx.play("card", 0.8)
	elif no:
		Sfx.play("ui_move")
		Sfx.music("title")
		m.open("extras")
		m.index = 3
	elif yes or any & (Controls.UP | Controls.DOWN):
		if m.shut(m.index): Sfx.play("ui_move", 0.6)
		else:
			m.page = 1 - m.page
			m.page_age = 0
			Sfx.play("card", 1.1)


static func draw(m: Menu) -> void:
	var f := Ink.body()
	m._backdrop()
	Ink.text(m, Vector2(44, 62), "EL REPARTO", 42, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
	# Todos, en fila
	for k in Menu.ROSTER.size():
		var at := Vector2(462 + k * 66.0, 58 - (5 if k == m.index else 0))
		if k == m.index: Ink.shape(m, PackedVector2Array([Vector2(at.x - 9, 92), Vector2(at.x + 9, 92), Vector2(at.x, 80)]), Ink.GOLD, 3.0)
		m._face(k, at, k == m.index, 0, 1)
	var key: String = Menu.ROSTER[m.index]
	var shut := m.shut(m.index)
	# Su casa, con su dueño dentro
	var r := Rect2(44, 118, 444, 333)
	m.draw_rect(r.grow(14), Ink.INK)
	m.draw_rect(r.grow(9), Ink.GOLD, false, 4.0)
	if shut:
		m.draw_rect(r, Color("1c151b"))
		m._silhouette(m.index, Vector2(r.get_center().x, r.end.y - 24), 0.95)
	else: m.draw_texture_rect_region(m.preview.get_texture(), r, Rect2(120, 0, 720, 540))
	# La ficha, de papel
	Ink.shape(m, PackedVector2Array([PAGE.position + Vector2(-8, 4), Vector2(PAGE.end.x + 4, PAGE.position.y - 6), PAGE.end + Vector2(8, 2), Vector2(PAGE.position.x - 2, PAGE.end.y + 8)]), Color("efe3c6"), 6.0)
	m.draw_rect(PAGE.grow(-9), Color("b09a72"), false, 2.0)
	var x := PAGE.position.x + 32.0
	var brown := Color("3a2c2a")
	var red := Color("8c2636")
	if shut:
		Ink.text(m, Vector2(x, 190), "? ? ?", 40, brown, HORIZONTAL_ALIGNMENT_LEFT, -1, 0)
		m.draw_multiline_string(f, Vector2(x, 240), "Esta ficha está en blanco. O borrada.\n\nQuizá alguien se deje ver cuando hayas terminado el Arcade con %d luchadores. Llevas %d." % [Arcade.NEED, Arcade.crowned()], HORIZONTAL_ALIGNMENT_LEFT, ROOM, 21, -1, brown)
		_foot(m, "Izquierda y derecha: otro personaje  ·  Esc para volver")
		return
	var d: Dictionary = Fichas.CAST[key]
	var cd := m.chars[m.index]
	Ink.text(m, Vector2(x, 188), cd.display_name, 38, brown, HORIZONTAL_ALIGNMENT_LEFT, -1, 0)
	Ink.text(m, Vector2(x + 2, 214), cd.epithet if key != "proyec" else "Lumen y Umbra", 19, red, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, f)
	m.draw_line(Vector2(x, 228), Vector2(PAGE.end.x - 32, 228), Color("b09a72"), 2.0)
	# Cuatro datos bajo la foto
	var y := 492.0
	for q: Array in [["Casa", d.from], ["Oficio", d.job], ["Le gusta", d.likes], ["No soporta", d.hates]]:
		m.draw_rect(Rect2(34, y - 22, 464, 33), Color("2b2024", 0.92))
		Ink.text(m, Vector2(46, y), q[0], 17, Color("ecc05a"), HORIZONTAL_ALIGNMENT_LEFT, -1, 0, f)
		var w := f.get_string_size(q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		Ink.text(m, Vector2(150, y), q[1], 17 if w <= 340.0 else int(17 * 340.0 / w), Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, f)
		y += 37.0
	if m.page == 0:
		y = 236.0
		for t: String in d.bio:
			m.draw_multiline_string(f, Vector2(x, y + f.get_ascent(BIO)), t, HORIZONTAL_ALIGNMENT_LEFT, ROOM, BIO, -1, brown)
			y += f.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, ROOM, BIO).y + 13.0
	else:
		Ink.text(m, Vector2(x, 262), "Con los demás", 22, red, HORIZONTAL_ALIGNMENT_LEFT, -1, 0)
		y = 288.0
		for t: Array in d.ties:
			m._face(Menu.ROSTER.find(t[0]), Vector2(x + 20, y + 16), true, 0, 1)
			Ink.text(m, Vector2(x + 54, y + 8), Prensa.NAME[t[0]], 17, red, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, f)
			m.draw_multiline_string(f, Vector2(x + 54, y + 30), t[1], HORIZONTAL_ALIGNMENT_LEFT, ROOM - 54, 18, 1, brown)
			y += 52.0
		Ink.text(m, Vector2(x, 474), "Lo que casi nadie sabe", 22, red, HORIZONTAL_ALIGNMENT_LEFT, -1, 0)
		if Fichas.open(key):
			m.draw_multiline_string(f, Vector2(x, 484 + f.get_ascent(TEXT)), d.secret, HORIZONTAL_ALIGNMENT_LEFT, ROOM, TEXT, -1, brown)
		else:
			# Tachado por la censura
			for i in 4: m.draw_rect(Rect2(x, 488 + i * 25, [640.0, 600.0, 652.0, 330.0][i], 17), Color("2b2024"))
			Ink.shape(m, PackedVector2Array([Vector2(664, 512), Vector2(1096, 504), Vector2(1100, 544), Vector2(660, 552)]), Color("8c2636"), 4.0)
			Ink.text_center(m, Vector2(880, 535), "Termina el Arcade con %s" % Prensa.NAME.get(key, "El Proyeccionista"), 19, Ink.PAPER, 0, f)
	Ink.text_right(m, Vector2(PAGE.end.x - 24, PAGE.end.y - 16), "%d / 2" % (m.page + 1), 17, Color("8a7458"), 0, f)
	_foot(m, "Izquierda y derecha: otro personaje  ·  Arriba, abajo o golpe ligero: pasar la página  ·  Esc para volver")


static func _foot(m: Menu, text: String) -> void:
	Ink.text_center(m, Vector2(640, 690), text, 19, Ink.PAPER, 0, Ink.body())
