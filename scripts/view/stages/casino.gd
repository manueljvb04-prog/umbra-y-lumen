extends Stage
## Casino La Buena Estrella: la casa de Fortuna. Art déco, una ruleta gigante que no para,
## tragaperras que de vez en cuando dan premio y lámparas de lágrimas.

const PLUM := Color("8d6478")
const BRASS := Color("d6b878")
var turn := 0.0                  # la ruleta acelera con la emoción


func build() -> void:
	haze = Color("e3c6bd")
	layer(0.92, _wall)
	layer(0.8, _wheel, 2)
	layer(0.6, _arches)
	layer(0.6, _slots, 5)
	layer(0.6, _chandeliers, 3)
	layer(0.35, _tables)
	layer(0.35, _players, 6)
	layer(0.0, _floor)
	layer(0.0, _sparks, 2)


func _wall(c: Layer) -> void:
	grad(c, -1900, -100, Color("6a4a62"), Color("c9a099"))
	grad(c, -100, 700, Color("c9a099"), Color("c9a099"))
	# Papel pintado de abanicos
	for r in 9:
		for i in range(-13, 14):
			var o := Vector2(i * 116 + 58 * (r % 2), -40 - r * 92)
			for q: float in [50.0, 35.0, 20.0]: c.draw_arc(o, q, PI, TAU, 14, Color(1, 0.92, 0.8, 0.13), 3.0)
	glow(c, Vector2(0, -330), Vector2(760, 420), Color(1.0, 0.9, 0.74, 0.55))


## La ruleta: gira siempre, y la bola en sentido contrario.
func _wheel(c: Layer) -> void:
	var o := Vector2(0, -330)
	Ink.disc(c, o, Vector2(238, 238), Color("7a5648"))
	Ink.disc(c, o, Vector2(228, 228), BRASS)
	Ink.disc(c, o, Vector2(214, 214), Color("6a4a42"))
	var a := turn
	for i in 24:
		var p := PackedVector2Array([o + Vector2.from_angle(a + TAU * i / 24.0) * 128.0])
		for k in 4: p.append(o + Vector2.from_angle(a + TAU * (i + k / 3.0) / 24.0) * 204.0)
		p.append(o + Vector2.from_angle(a + TAU * (i + 1) / 24.0) * 128.0)
		c.draw_colored_polygon(p, Color("7fa88c") if i == 0 else (Color("b8646a") if i % 2 else Color("564450")))
		c.draw_line(o + Vector2.from_angle(a + TAU * i / 24.0) * 128.0, o + Vector2.from_angle(a + TAU * i / 24.0) * 204.0, BRASS, 3.0)
	Ink.disc(c, o, Vector2(128, 128), BRASS)
	Ink.disc(c, o, Vector2(120, 120), Color("a87a5c"))
	for i in 8: c.draw_line(o, o + Vector2.from_angle(a * 1.0 + TAU * i / 8.0) * 112.0, Color("c89a72"), 7.0)
	Ink.disc(c, o, Vector2(34, 34), BRASS)
	Ink.disc(c, o, Vector2(20, 20), Color("f0dcb0"))
	var b := o + Vector2.from_angle(-clock * 0.021) * (212.0 - 6.0 * absf(sin(clock * 0.05)))
	Ink.disc(c, b, Vector2(9, 9), Color("fff8ea"))


func _arches(c: Layer) -> void:
	c.draw_rect(Rect2(-1700, -1900, 3400, 1280), PLUM.darkened(0.32))
	for i in range(-4, 5):
		var x := i * 330.0 + 165.0
		box(c, x - 26, -640, 52, 640, PLUM, 3, 0.25)
		for k in 3: c.draw_line(Vector2(x - 12 + k * 12, -590), Vector2(x - 12 + k * 12, -60), PLUM.lightened(0.16), 4.0)
		box(c, x - 40, -636, 80, 24, BRASS, 3, 0.3)
		box(c, x - 40, -54, 80, 24, BRASS, 3, 0.3)
		# Sol naciente déco sobre cada columna
		for k in 7:
			var d := Vector2.from_angle(PI + PI * (k + 0.5) / 7.0)
			c.draw_line(Vector2(x, -640) + d * 30.0, Vector2(x, -640) + d * (90.0 + 22.0 * (k % 2)), BRASS, 7.0)
	c.draw_line(Vector2(-1700, -640), Vector2(1700, -640), BRASS, 10.0)


func _slots(c: Layer) -> void:
	for i: int in [-4, -3, -2, 1, 2, 3]:
		var x := i * 150.0 + 75.0
		var y := -58.0
		round_form(c, [Vector2(x - 50, y + 60), Vector2(x - 50, y - 128), Vector2(x - 34, y - 164), Vector2(x, y - 176), Vector2(x + 34, y - 164), Vector2(x + 50, y - 128), Vector2(x + 50, y + 60)], Color("a86a72") if i % 2 else Color("7a8c9a"), 3.0, 0.28)
		box(c, x - 38, y - 118, 76, 44, Color("f4ead2"), 3, 0.5)
		var t := clock / 5 + i * 37
		var won := t % 90 > 74 or thrill > 0.55 or party > 0
		for k in 3:
			var s := 0 if won else int(6 * Ink.noise(t + k * 13)) if t % 30 < 20 else (i + k) % 5
			_symbol(c, Vector2(x - 25 + k * 25, y - 96), s)
			if k: c.draw_line(Vector2(x - 38 + k * 25.3, y - 118), Vector2(x - 38 + k * 25.3, y - 74), Color("b09a86"), 2.0)
		c.draw_line(Vector2(x + 52, y - 60), Vector2(x + 62, y - 110), Color("c9b8a0"), 6.0)
		Ink.disc(c, Vector2(x + 62, y - 114), Vector2(9, 9), Color("c8505a"))
		if won:
			glow(c, Vector2(x, y - 96), Vector2(120, 90), Color(1.0, 0.9, 0.5, 0.5))
			for k in 5: Ink.disc(c, Vector2(x - 20 + k * 10, y - 40 + (t * 9 + k * 17) % 50), Vector2(6, 5), Color("f0cf7a"))


static func _symbol(c: CanvasItem, at: Vector2, s: int) -> void:
	match s:
		0: Ink.text_center(c, at + Vector2(0, 11), "7", 30, Color("c8404a"), 0)
		1: Ink.disc(c, at, Vector2(9, 9), Color("d8a840"))
		2:
			for k: float in [-6.0, 6.0]: Ink.disc(c, at + Vector2(k, 5), Vector2(6, 6), Color("c8404a"))
			c.draw_line(at + Vector2(-6, 0), at + Vector2(3, -10), Color("5f8a5a"), 3.0)
		3: c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -11), at + Vector2(9, 0), at + Vector2(0, 11), at + Vector2(-9, 0)]), Color("5a9ab8"))
		4: c.draw_colored_polygon(Ink.star(at, 5.0, 11.0, 5, -PI / 2), Color("d8a840"))
		_: c.draw_rect(Rect2(at - Vector2(9, 5), Vector2(18, 10)), Color("4a3a4a"))


func _chandeliers(c: Layer) -> void:
	for i in range(-2, 3):
		var x := i * 420.0
		var w := sin(clock * 0.015 + i) * 5.0
		c.draw_line(Vector2(x, -1200), Vector2(x + w, -560), BRASS, 4.0)
		glow(c, Vector2(x + w, -500), Vector2(190, 130), Color(1.0, 0.9, 0.66, 0.42))
		for r in 3:
			var rw := 88.0 - r * 26.0
			var y := -556.0 + r * 30.0
			c.draw_line(Vector2(x + w - rw, y), Vector2(x + w + rw, y), BRASS, 7.0)
			var n := 7 - r * 2
			for k in n:
				var q := Vector2(x + w - rw + rw * 2.0 * k / (n - 1), y)
				var tw := 0.75 + 0.25 * sin(clock * 0.1 + k * 1.7 + i)
				c.draw_colored_polygon(PackedVector2Array([q + Vector2(-5, 2), q + Vector2(5, 2), q + Vector2(0, 21)]), Color(1.0, 0.97, 0.88, tw))


func _tables(c: Layer) -> void:
	for x: float in [-620.0, 0.0, 620.0]:
		Ink.disc(c, Vector2(x, -6), Vector2(215, 22), Color(0.25, 0.13, 0.16, 0.35))
		round_form(c, [Vector2(x - 40, -8), Vector2(x - 26, -60), Vector2(x + 26, -60), Vector2(x + 40, -8)], Color("7a5648"), 3.0, 0.3)
		c.draw_colored_polygon(Ink.ellipse_points(Vector2(x, -66), Vector2(212, 30), 28), Color("8a6450"))
		c.draw_colored_polygon(Ink.ellipse_points(Vector2(x, -71), Vector2(204, 27), 28), Color("7da88e"))
		for k in 5:
			# Montones de fichas y alguna carta
			var q := Vector2(x - 130 + k * 62, -76 + 5 * (k % 2))
			if k % 2: c.draw_colored_polygon(PackedVector2Array([q + Vector2(-14, 2), q + Vector2(8, -5), q + Vector2(20, 1), q + Vector2(-2, 8)]), Color("f8f0dc"))
			else:
				for h in 2 + k: Ink.disc(c, q - Vector2(0, h * 6), Vector2(14, 5), [Color("c8606a"), Color("f0e4c8"), Color("6a8cb0")][(h + k) % 3])


## Jugadores de espaldas que celebran cuando toca.
func _players(c: Layer) -> void:
	for i in 8:
		var x := -760.0 + i * 212.0 + 40.0 * Ink.noise(i)
		var up := -10.0 if (clock / 18 + i) % 7 == 0 else 0.0
		up -= 24.0 * maxf(0.0, thrill - 0.25 * Ink.noise(i * 5)) * absf(sin(clock * 0.16 + i)) + (20.0 * absf(sin(clock * 0.18 + i)) if party > 0 else 0.0)
		var col := Color("7a586a").lerp(Color("9a7078"), Ink.noise(i * 3))
		round_form(c, [Vector2(x - 34, -20), Vector2(x - 30, -92 + up), Vector2(x - 12, -108 + up), Vector2(x + 12, -108 + up), Vector2(x + 30, -92 + up), Vector2(x + 34, -20)], col, 0.0)
		Ink.disc(c, Vector2(x, -128 + up), Vector2(20, 23), col.darkened(0.12))
		if i % 3 == 0: c.draw_rect(Rect2(x - 17, -178 + up, 34, 34), col.darkened(0.2))
		elif i % 3 == 1: c.draw_colored_polygon(PackedVector2Array([Vector2(x + 6, -146 + up), Vector2(x + 34, -178 + up), Vector2(x + 18, -140 + up)]), col.lightened(0.2))


func _floor(c: Layer) -> void:
	ground(c, Color("a8646c"), Color("74404e"))
	tiles(c, 176, Color(0, 0, 0, 0), Color(0.95, 0.8, 0.55, 0.17), func(i: int, r: int) -> bool: return posmod(i + r, 2) == 0)
	# Rombos de los cuatro palos, en pan de oro
	for i in range(-5, 6):
		var o := Vector2(px(i * 176.0 + 88.0, 53), 53)
		c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -12), o + Vector2(26, 0), o + Vector2(0, 12), o + Vector2(-26, 0)]), Color(0.93, 0.78, 0.48, 0.55))
	c.draw_line(Vector2(-2200, -33), Vector2(2200, -33), BRASS, 5.0)
	for s: float in [-1.0, 1.0]:
		var x := s * 1130.0
		box(c, x - 120, -1700, 240, 1706, PLUM.darkened(0.1), 4, 0.3)
		for k in 8:
			var o := Vector2(x, -110 - k * 190)
			c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -74), o + Vector2(56, 0), o + Vector2(0, 74), o + Vector2(-56, 0)]), BRASS)
			c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -58), o + Vector2(44, 0), o + Vector2(0, 58), o + Vector2(-44, 0)]), Color("b8646a") if k % 2 else Color("564450"))


func _sparks(c: Layer) -> void:
	for i in 14:
		var life := fposmod(clock * 0.008 + Ink.noise(i * 5), 1.0)
		var at := Vector2(-900 + 1800 * Ink.noise(i * 7 + int(clock * 0.008 + Ink.noise(i * 5))), -80 - 380 * Ink.noise(i * 3))
		c.draw_colored_polygon(Ink.star(at, 1.6, 9.0 * sin(life * PI), 4, 0.0), Color(1.0, 0.97, 0.82, 0.8 * sin(life * PI)))


func _on(e: Dictionary) -> void:
	if e.type == "super_flash": _rain(14)
	elif e.type == "hit" and e.combo >= 5: _rain(3)


func _rain(n: int) -> void:
	for i in n: toss({"kind": "chip", "pos": Vector2(randf_range(-950, 950), randf_range(-640, -560)), "vel": Vector2(randf_range(-1, 1), randf_range(0, 4)), "grav": 0.4, "life": randi_range(110, 170), "size": randf_range(9, 13), "col": [Color("c8606a"), Color("e8cf8a"), Color("6a8cb0"), Color("7da88e")][randi() % 4], "floor": randf_range(-24, 60), "bounce": 0.45, "front": i % 5 == 0})


func _alive() -> void:
	turn += 0.006 + 0.05 * thrill + (0.05 if party > 0 else 0.0)
	if party > 0 and party < 190 and party % 4 == 0: _rain(2)
	if party == 1: Sfx.play("bell", 1.3, -8.0)
