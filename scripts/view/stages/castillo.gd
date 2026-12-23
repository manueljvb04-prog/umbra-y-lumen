extends Stage
## Almenas del Alba: la casa de Aurelio. Amanecer sobre un castillo entre montañas.

const STONE := Color("c9b699")


func build() -> void:
	haze = Color("ecd3ac")
	layer(0.96, _sky)
	layer(0.94, _sun, 3)
	layer(0.9, func(c: Layer) -> void:
		for q: Array in [[-900, -420, 1.3], [-380, -520, 0.9], [240, -400, 1.1], [820, -480, 1.5]]:
			cloud(c, Vector2(q[0], q[1]), q[2], Color(0.98, 0.86, 0.72, 0.5)), 0, 0.12, 1300.0)
	layer(0.82, func(c: Layer) -> void:
		ridge(c, -150, 210, 190, 4, Color("c79c95"))
		glow(c, Vector2(0, -120), Vector2(1500, 130), Color(1.0, 0.87, 0.66, 0.55)))
	layer(0.7, func(c: Layer) -> void: ridge(c, -110, 120, 150, 9, Color("ad878a")))
	layer(0.55, _castle)
	layer(0.55, _flags, 4)
	layer(0.0, _guards, 3)
	layer(0.0, _wall)
	layer(0.0, _heralds, 2)
	layer(0.0, _birds, 3)


func _sky(c: Layer) -> void:
	grad(c, -1900, -560, Color("3f4468"), Color("6d6586"))
	grad(c, -560, -300, Color("6d6586"), Color("d3958a"))
	grad(c, -300, -90, Color("d3958a"), Color("f7dca6"))
	grad(c, -90, 700, Color("f7dca6"), Color("f7dca6"))


func _sun(c: Layer) -> void:
	var at := Vector2(-170, -262)
	for i in 16:
		var a := TAU * i / 16.0 + clock * 0.0012
		var r := 1100.0
		c.draw_colored_polygon(PackedVector2Array([at, at + Vector2.from_angle(a - 0.085) * r, at + Vector2.from_angle(a + 0.085) * r]), Color(1.0, 0.88, 0.6, 0.13))
	glow(c, at, Vector2(400, 400), Color(1.0, 0.88, 0.58, 0.75))
	Ink.disc(c, at, Vector2(86, 86), Color("fdebb8"))
	Ink.disc(c, at, Vector2(72, 72), Color("fff6da"))


func _tower(c: Layer, x: float, w: float, top: float, roof: float) -> void:
	var col := Color("987a80")
	box(c, x - w / 2, top, w, 700, col, 0)
	c.draw_rect(Rect2(x - w / 2, top, w * 0.28, 700), col.darkened(0.12))
	c.draw_rect(Rect2(x - w / 2 - 7, top - 4, w + 14, 16), col.lightened(0.1))
	form(c, [Vector2(x - w / 2 - 12, top - 3), Vector2(x, top - roof), Vector2(x + w / 2 + 12, top - 3)], Color("7c5266"), 2.5)
	for k in 3:
		c.draw_rect(Rect2(x - 4, top + 34 + k * 62, 9, 20), Color("ffe3a0"))
		Ink.disc(c, Vector2(x + 0.5, top + 34 + k * 62), Vector2(4.5, 5), Color("ffe3a0"))


func _castle(c: Layer) -> void:
	box(c, 90, -226, 440, 900, Color("a38488"), 0)
	for i in 11:
		c.draw_rect(Rect2(90 + i * 41, -246, 26, 22), Color("a38488"))
	for q: Array in [[120, 74, -290, 92], [250, 58, -262, 74], [330, 96, -350, 120], [440, 60, -276, 80], [530, 78, -306, 96]]:
		_tower(c, q[0], q[1], q[2], q[3])
	# Torre vigía al otro lado y su puente
	_tower(c, -560, 84, -300, 100)
	_tower(c, -650, 60, -270, 84)
	c.draw_rect(Rect2(-1100, -190, 460, 900), Color("a38488"))
	for i in 12:
		c.draw_rect(Rect2(-1100 + i * 40, -208, 24, 20), Color("a38488"))
	glow(c, Vector2(0, -60), Vector2(1400, 120), Color(1.0, 0.86, 0.68, 0.4))


func _flags(c: Layer) -> void:
	for q: Array in [[330, -470], [120, -382], [530, -402], [-560, -400]]:
		var top := Vector2(q[0], q[1] - 34)
		c.draw_line(top + Vector2(0, 36), top, Color("5f4354"), 3.0)
		var pts: Array = [top]
		for i in range(1, 5): pts.append(top + Vector2(i * 13, 2 + sin(clock * 0.09 + i * 0.9) * 3.5 * i * 0.5))
		for i in range(4, -1, -1): pts.append(top + Vector2(i * 13, 18 - i * 2 + sin(clock * 0.09 + i * 0.9) * 3.5 * i * 0.5))
		Ink.fill(c, PackedVector2Array(pts), Color("a5474a"))


func _birds(c: Layer) -> void:
	for i in 5:
		var at := Vector2(fposmod(clock * 1.1 + i * 53.0, 3200.0) - 1600.0, -430 + sin(clock * 0.02 + i) * 24 + absf(i - 2.0) * 22)
		var f := sin(clock * 0.22 + i * 1.3) * 9.0
		c.draw_polyline(PackedVector2Array([at + Vector2(-13, -f), at, at + Vector2(13, -f)]), Color("6b4f60"), 3.5)


func _wall(c: Layer) -> void:
	var line := STONE.darkened(0.2)
	# Parapeto con almenas
	for i in range(-10, 11):
		box(c, i * 150 - 47, -214, 94, 80, STONE, 3, 0.25)
		c.draw_rect(Rect2(i * 150 - 47, -214, 94, 12), STONE.lightened(0.25))
	box(c, -1600, -140, 3200, 108, STONE, 3, 0.25)
	c.draw_rect(Rect2(-1600, -140, 3200, 12), STONE.lightened(0.25))
	for r in 3:
		var y := -104.0 + r * 24.0
		c.draw_line(Vector2(-1600, y), Vector2(1600, y), line, 2.0)
		for i in range(-17, 18):
			var x := i * 92.0 + (46.0 if r % 2 else 0.0)
			c.draw_line(Vector2(x, y), Vector2(x, y + 24), line, 2.0)
	# Sombra del parapeto y hiedra
	grad(c, -62, -34, Color(0.35, 0.22, 0.22, 0.0), Color(0.35, 0.22, 0.22, 0.35))
	for i in 9:
		var x := -1200.0 + i * 290.0 + 60.0 * Ink.noise(i)
		for k in 8:
			Ink.disc(c, Vector2(x + 34.0 * (Ink.noise(i * 9 + k) - 0.5), -138 + k * 11.0), Vector2(11, 8) * (1.2 - k * 0.09), Color("8a9462").darkened(0.12 * (k % 3)))
	# Tapices con el sol de la casa
	for x: float in [-600.0, 0.0, 600.0]:
		form(c, [Vector2(x - 40, -134), Vector2(x + 40, -134), Vector2(x + 40, -62), Vector2(x, -42), Vector2(x - 40, -62)], Color("a8595a"), 3)
		c.draw_colored_polygon(Ink.star(Vector2(x, -94), 11, 24, 10, 0.1), Color("e6bd6c"))
		Ink.disc(c, Vector2(x, -94), Vector2(10, 10), Color("f7dfa2"))
	ground(c, Color("c2ab8b"), Color("7f6956"))
	tiles(c, 130, Color(0.42, 0.32, 0.26, 0.5), Color(0.45, 0.32, 0.25, 0.13), func(i: int, r: int) -> bool: return Ink.noise(i * 7 + r * 13) > 0.55)
	# Torreones que marcan las esquinas
	for s: float in [-1.0, 1.0]:
		var x := s * 1130.0
		box(c, x - 140, -1700, 280, 1690, STONE.darkened(0.1), 4, 0.3)
		c.draw_rect(Rect2(x - 140 if s > 0 else x + 90, -1700, 50, 1690), Color(0.3, 0.2, 0.22, 0.25))
		for r in 40:
			c.draw_line(Vector2(x - 140, -30 - r * 42), Vector2(x + 140, -30 - r * 42), line.darkened(0.1), 2.0)
		box(c, x - 158, -44, 316, 40, STONE.darkened(0.18), 4)
		# Antorcha
		c.draw_line(Vector2(x - s * 96, -250), Vector2(x - s * 112, -290), Color("5a4038"), 11.0)
		glow(c, Vector2(x - s * 114, -312), Vector2(110, 110), Color(1.0, 0.75, 0.4, 0.6))
		Ink.disc(c, Vector2(x - s * 114, -310), Vector2(12, 20), Color("f3a552"))
		Ink.disc(c, Vector2(x - s * 114, -304), Vector2(6, 11), Color("fff0b8"))


## Los guardias se asoman entre las almenas cuando la pelea se pone buena.
func _guards(c: Layer) -> void:
	for i in 12:
		var x := (i - 6) * 150.0 + 75.0
		if absf(x) > 960.0 or (party > 0 and absf(x) == 375.0): continue
		var up := clampf((thrill + (0.8 if party > 0 else 0.0)) * 1.6 - 0.5 * Ink.noise(i * 5), 0.0, 1.0)
		if up <= 0.02: continue
		var at := Vector2(x, -128 - 34 * up - 3.0 * absf(sin(clock * 0.14 + i)))
		c.draw_line(at + Vector2(24, 30), at + Vector2(24, -46), Color("7a6450"), 4.0)
		c.draw_colored_polygon(PackedVector2Array([at + Vector2(18, -44), at + Vector2(24, -64), at + Vector2(30, -44)]), Color("a7adb0"))
		Ink.disc(c, at, Vector2(15, 16), Color("b98d70"))
		c.draw_colored_polygon(PackedVector2Array([at + Vector2(-19, -4), at + Vector2(-13, -19), at + Vector2(0, -25), at + Vector2(13, -19), at + Vector2(19, -4)]), Color("9aa0a6"))
		for s: float in [-5.0, 5.0]: Ink.dot(c, at + Vector2(s, 3), 2.0, Color("5a463c"))


## Al acabar el asalto, dos heraldos tocan y sueltan pétalos.
func _heralds(c: Layer) -> void:
	if party == 0: return
	var u := minf(1.0, party / 16.0)
	for s: float in [-1.0, 1.0]:
		var at := Vector2(s * 375.0, -140.0 - 46.0 * u)
		var tip := at + Vector2(-s * 62, -34 - 3.0 * sin(clock * 0.5))
		c.draw_line(at + Vector2(-s * 8, 2), tip, Color("d9b25c"), 6.0)
		c.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-s * 22, -20), tip + Vector2(-s * 20, 10)]), Color("e8c878"))
		form(c, [at + Vector2(-s * 20, -8), at + Vector2(-s * 44, -21), at + Vector2(-s * 44, 22), at + Vector2(-s * 32, 12), at + Vector2(-s * 20, 32)], Color("a5474a"), 2.5)
		Ink.disc(c, at, Vector2(15, 16), Color("b98d70"))
		c.draw_rect(Rect2(at.x - 16, at.y - 20, 32, 9), Color("a5474a"))
		box(c, at.x - 17, at.y + 14, 34, clampf(-140.0 - at.y - 14.0, 0.0, 40.0), Color("a5474a"), 0)
		Ink.dot(c, at + Vector2(-s * 5, -2), 2.2, Color("5a463c"))


func _on(e: Dictionary) -> void:
	if (e.type == "hit" and e.level >= 4 and bits.size() < 24) or e.type == "super_flash":
		# Una bandada sale disparada del parapeto
		for i in 6: toss({"kind": "bird", "pos": Vector2(e.pos.x + randf_range(-220, 220), randf_range(-240, -215)), "vel": Vector2(randf_range(-6, 6), randf_range(-7, -4)), "grav": -0.05, "life": 80, "size": randf_range(10, 15), "col": Color("6b4f60"), "spin": 0.0})


func _alive() -> void:
	if party > 0 and party < 170 and party % 3 == 0: toss({"kind": "petal", "pos": Vector2(randf_range(-900, 900), -560), "vel": Vector2(randf_range(-1, 1), 2.0), "grav": 0.01, "life": 190, "size": 8.0, "col": [Color("e6bd6c"), Color("c8686a"), Color("f7ecd0")][party % 9 / 3], "floor": 10.0, "bounce": 0.0})
