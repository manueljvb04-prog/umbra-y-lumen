extends Stage
## Metrópolis Voltaica: la casa de Voltia. El futuro tal como lo imaginaban en 1930.


var coming := 700                # frames que faltan para el próximo expreso
var rail := 9999.0               # por dónde va


func build() -> void:
	haze = Color("a9bcd2")
	layer(0.97, func(c: Layer) -> void:
		grad(c, -1900, -560, Color("18213a"), Color("324a75"))
		grad(c, -560, -120, Color("324a75"), Color("a6bccb"))
		grad(c, -120, 700, Color("a6bccb"), Color("a6bccb"))
		for i in 50:
			Ink.dot(c, Vector2(Ink.noise(i) * 2200 - 1100, -1300 + Ink.noise(i + 70) * 900), 1.0 + Ink.noise(i + 33) * 1.8, Color(0.92, 0.96, 1.0, 0.75)))
	layer(0.93, _lights, 2)
	layer(0.86, _far)
	layer(0.8, _zeppelin, 0, 0.35, 1100.0)
	layer(0.65, _mid)
	layer(0.4, _near)
	layer(0.4, _neon, 4)
	layer(0.4, _train, 0, 7.0, 2600.0)
	layer(0.18, _express, 1)
	layer(0.0, _terrace)
	layer(0.0, _pulse, 3)


func _lights(c: Layer) -> void:
	for i in 4:
		var at := Vector2(-660 + i * 430, -60)
		var a := -PI * 0.5 + sin(clock * 0.008 + i * 1.8) * 0.5
		c.draw_polygon(PackedVector2Array([at, at + Vector2.from_angle(a - 0.07) * 1100, at + Vector2.from_angle(a + 0.07) * 1100]),
			PackedColorArray([Color(0.9, 0.96, 1.0, 0.42), Color(0.9, 0.96, 1.0, 0), Color(0.9, 0.96, 1.0, 0)]))


## Rascacielos art déco: cuerpos escalonados y una aguja.
func _tower(c: Layer, x: float, w: float, top: float, col: Color, lit: Color, seed_: int, spire := true) -> void:
	var steps := [[1.0, 0.42], [0.74, 0.2], [0.46, 0.0]]
	var h := -top
	for q: Array in steps:
		var ww: float = w * q[0]
		var y: float = top + h * q[1]
		c.draw_rect(Rect2(x - ww / 2, y, ww, 900), col)
		c.draw_rect(Rect2(x - ww / 2, y, ww * 0.2, 900), col.darkened(0.12))
		c.draw_rect(Rect2(x - ww / 2 - 3, y, ww + 6, 6), col.lightened(0.18))
	if spire:
		form(c, [Vector2(x - w * 0.1, top + 2), Vector2(x, top - w * 0.75), Vector2(x + w * 0.1, top + 2)], col.lightened(0.08), 0)
	var cols := int(w / 17.0)
	for r in int(h * 0.56 / 24.0):
		for k in cols:
			if Ink.noise(seed_ * 97 + r * 13 + k * 5) > 0.52:
				c.draw_rect(Rect2(x - w / 2 + 8 + k * (w - 10) / cols, top + h * 0.44 + r * 24, 7, 12), Color(lit, 0.5 + 0.5 * Ink.noise(seed_ + r + k * 3)))


func _far(c: Layer) -> void:
	for i in 17:
		_tower(c, -1000 + i * 125.0, 88 + 40 * Ink.noise(i), -210 - 190 * Ink.noise(i * 3 + 1), Color("7f98b5"), Color("f4e5b4"), i, i % 3 == 0)
	glow(c, Vector2(0, -80), Vector2(1500, 170), Color(0.75, 0.85, 0.92, 0.6))


func _zeppelin(c: Layer) -> void:
	var at := Vector2(0, -338)
	round_form(c, [at + Vector2(-150, 0), at + Vector2(-90, -34), at + Vector2(20, -42), at + Vector2(120, -26), at + Vector2(158, 0), at + Vector2(120, 26), at + Vector2(20, 42), at + Vector2(-90, 34)], Color("b9c6d0"), 3, 0.25)
	for y: float in [-16.0, 14.0]: c.draw_line(at + Vector2(-134, y * 0.6), at + Vector2(140, y * 0.7), Color("97a8b6"), 3.0)
	form(c, [at + Vector2(-128, -12), at + Vector2(-184, -46), at + Vector2(-172, 0), at + Vector2(-184, 46), at + Vector2(-128, 12)], Color("b0705e"), 3)
	box(c, at.x - 34, at.y + 40, 86, 18, Color("8495a5"), 3)
	for k in 4: c.draw_rect(Rect2(at.x - 26 + k * 20, at.y + 44, 11, 8), Color("ffeab0"))


func _mid(c: Layer) -> void:
	for q: Array in [[-900, 150, -330], [-680, 120, -420], [-430, 170, -350], [-160, 130, -300], [90, 190, -470], [360, 140, -330], [600, 160, -430], [860, 170, -360]]:
		_tower(c, q[0], q[1], q[2], Color("647ea3"), Color("ffe39a"), int(q[0]) + 1000)
	glow(c, Vector2(0, -50), Vector2(1400, 170), Color(0.72, 0.83, 0.92, 0.6))


func _near(c: Layer) -> void:
	for q: Array in [[-820, 230, -300], [-520, 200, -240], [560, 220, -260], [860, 240, -330]]:
		_tower(c, q[0], q[1], q[2], Color("5a7196"), Color("ffe08a"), int(q[0]) + 2000, false)
	# Viaducto del monorraíl
	c.draw_rect(Rect2(-1500, -196, 3000, 20), Color("7d92ac"))
	c.draw_rect(Rect2(-1500, -178, 3000, 5), Color("56698a"))
	for i in range(-5, 6):
		form(c, [Vector2(i * 270 - 30, -176), Vector2(i * 270 + 30, -176), Vector2(i * 270 + 13, -130), Vector2(i * 270 + 13, 700), Vector2(i * 270 - 13, 700), Vector2(i * 270 - 13, -130)], Color("7389a5"), 0)
	glow(c, Vector2(0, -30), Vector2(1300, 120), Color(0.76, 0.86, 0.94, 0.5))


## Rótulos: alguno siempre a punto de fundirse.
func _neon(c: Layer) -> void:
	var signs := [[Vector2(-820, -262), "CINE", Color("f08a9a")], [Vector2(-520, -204), "JAZZ", Color("8fe0d0")], [Vector2(560, -224), "CAFÉ", Color("ffd27a")], [Vector2(860, -292), "RADIO", Color("a7c4ff")]]
	for i in signs.size():
		var at: Vector2 = signs[i][0]
		var col: Color = signs[i][2]
		var on := not (i == 1 and (clock / 5) % 23 in [0, 2, 3] and not Acceso.soft())
		var w := 150.0
		box(c, at.x - w / 2, at.y - 34, w, 48, Color("34476a"), 3)
		if on:
			glow(c, at + Vector2(0, -10), Vector2(140, 80), Color(col, 0.4))
			c.draw_rect(Rect2(at.x - w / 2 + 5, at.y - 29, w - 10, 38), col, false, 2.5)
		var word: String = signs[i][1]
		if party > 0 and victor >= 0 and game:
			# Los rótulos se ponen de parte de quien gana
			word = ["¡BRAVO!", "GANA", _short(game.fighters[victor].origin.key), "¡OLÉ!"][i]
		_fit_sign(c, at + Vector2(0, 2), word, col if on else Color("56698a"), 0)


func _train(c: Layer) -> void:
	for k in 4:
		var x := -k * 178.0
		round_form(c, [Vector2(x - 84, -202), Vector2(x - 84, -254), Vector2(x - 60, -264), Vector2(x + (96 if k == 0 else 78), -262 if k else -250), Vector2(x + (120 if k == 0 else 84), -222), Vector2(x + 84, -200)], Color("c5d0d8"), 3, 0.35)
		c.draw_line(Vector2(x - 82, -214), Vector2(x + 84, -214), Color("5a9ae0"), 6.0)
		for w in 4: c.draw_rect(Rect2(x - 68 + w * 35, -250, 24, 20), Color("ffeeb8"))


func _terrace(c: Layer) -> void:
	# Barandilla déco en abanico
	var metal := Color("93a5b9")
	for i in range(-9, 10):
		var x := i * 150.0
		for k in 5:
			var a := -PI + PI * (k + 0.5) / 5.0
			c.draw_line(Vector2(x, -38), Vector2(x, -38) + Vector2(cos(a) * 66, sin(a) * 74), metal.darkened(0.18), 5.0)
		c.draw_arc(Vector2(x, -38), 40, PI, TAU, 14, metal.darkened(0.1), 5.0)
		box(c, x + 66, -128, 18, 96, metal, 3)
		Ink.disc(c, Vector2(x + 75, -138), Vector2(13, 13), metal.darkened(0.3))
		Ink.disc(c, Vector2(x + 75, -138), Vector2(10, 10), Color("dbeaf6"))
	c.draw_rect(Rect2(-1600, -124, 3200, 14), metal.darkened(0.3))
	c.draw_rect(Rect2(-1600, -122, 3200, 9), metal.lightened(0.2))
	ground(c, Color("a3b2c4"), Color("4c5b78"))
	tiles(c, 170, Color(0.22, 0.3, 0.44, 0.5), Color(0.86, 0.93, 1.0, 0.13), func(i: int, r: int) -> bool: return posmod(i + r, 3) == 0)
	for s: float in [-1.0, 1.0]:
		var x := s * 1130.0
		box(c, x - 140, -1700, 280, 1700, Color("6d82a0"), 4)
		for k in 5: c.draw_line(Vector2(x - 100 + k * 50, -1700), Vector2(x - 100 + k * 50, -30), Color("8397b2"), 9.0)
		box(c, x - 160, -40, 320, 46, Color("5a6e8e"), 4)
		# Bobina gigante
		var b := Vector2(x - s * 150, 0)
		box(c, b.x - 34, -70, 68, 74, Color("58698a"), 4)
		for k in 6: box(c, b.x - 24 + k, -90 - k * 24.0, 48 - k * 2, 14, Color("d9b45a"), 3, 0.4)
		Ink.disc(c, b + Vector2(0, -254), Vector2(36, 32), Color("4c5c7a"))
		Ink.disc(c, b + Vector2(0, -254), Vector2(32, 28), Color("bccbdc"))


## Luz que corre por el suelo y chispas en las bobinas.
func _pulse(c: Layer) -> void:
	var on := 0.55 + 0.25 * sin(clock * 0.08)
	c.draw_line(Vector2(-1000, -34), Vector2(1000, -34), Color(0.55, 0.8, 1.0, on), 5.0)
	var x := fposmod(clock * 9.0, 2400.0) - 1200.0
	glow(c, Vector2(x, -34), Vector2(130, 18), Color(0.85, 0.96, 1.0, 0.95))
	for s: float in [-1.0, 1.0]:
		var at := Vector2(s * 980.0, -254)
		glow(c, at, Vector2(110, 110), Color(0.55, 0.78, 1.0, 0.4))
		if (clock / 3 + int(s) * 7) % 16 < 6:
			var a := Ink.noise(clock / 9 + int(s) * 5) * TAU
			Ink.bolt(c, at + Vector2.from_angle(a) * 30, at + Vector2.from_angle(a) * 92, 11.0, clock / 3, 3.5, Color("d8efff"), false)


func _short(key: String) -> String:
	return (Prensa.NAME[key] as String).get_slice(" ", 1).to_upper()


func _fit_sign(c: CanvasItem, at: Vector2, word: String, col: Color, outline: int) -> void:
	var w := Ink.display().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	Ink.text_center(c, at, word, 30 if w < 132.0 else int(30 * 132.0 / w), col, outline)


## El expreso: pasa justo detrás de la barandilla y hace temblar la terraza.
func _express(c: Layer) -> void:
	if rail > 5600.0: return
	var y := -150.0
	for k in 7:
		var x := rail - 1900.0 - k * 330.0
		if absf(x + c.position.x) > 1500.0: continue
		var col := Color("b9666a") if k == 0 else Color("a9b7c6")
		if k == 0: round_form(c, [Vector2(x - 158, y + 74), Vector2(x - 158, y - 62), Vector2(x + 60, y - 62), Vector2(x + 130, y - 30), Vector2(x + 172, y + 30), Vector2(x + 168, y + 74)], col, 4, 0.35)
		else: box(c, x - 158, y - 62, 316, 136, col, 4, 0.35)
		c.draw_rect(Rect2(x - 156, y + 20, 312, 10), Color("e8cf8a"))
		for w in 4:
			var at := Vector2(x - 142 + w * 66, y - 46)
			c.draw_rect(Rect2(at, Vector2(50, 50)), Color("ffeeb8"))
			# Pasajeros pegados al cristal
			if Ink.noise(k * 7 + w) > 0.25:
				Ink.disc(c, at + Vector2(25, 26), Vector2(11, 13), Color("8a6f66"))
				Ink.disc(c, at + Vector2(25, 50), Vector2(19, 12), Color("8a6f66"))
				c.draw_rect(Rect2(at + Vector2(0, 50), Vector2(50, 12)), col)
				if (k + w) % 3 == 0: c.draw_line(at + Vector2(38, 44), at + Vector2(42, 16 + 5 * sin(clock * 0.5)), Color("8a6f66"), 6.0)
		c.draw_rect(Rect2(x - 170, y + 60, 12, 12), Color("56698a"))


func _on(e: Dictionary) -> void:
	if e.type in ["super_flash", "round_end"] and rail > 5600.0: coming = mini(coming, 26)


func _alive() -> void:
	if rail <= 5600.0:
		rail += 34.0
		return
	coming -= 1
	if coming <= 0 and not Acceso.still():
		coming = 1300 + randi() % 700
		rail = 0.0
		if game: Sfx.play("train", 1.0, -8.0)
