extends Stage
## Muelle de la Bruma: la casa de Salitre. Faro, barcas y gaviotas entre la niebla.

const WOOD := Color("9d8a72")
const AWAY := 330                # lo que tarda en volver una gaviota espantada
var fled := [0, 0]
var rock := 0.0                  # cabeceo de más de las barcas
var swell := 0.0


func build() -> void:
	haze = Color("c4d0c8")
	layer(0.97, func(c: Layer) -> void:
		grad(c, -1900, -520, Color("4d676c"), Color("7d999a"))
		grad(c, -520, -170, Color("7d999a"), Color("dadfcd"))
		grad(c, -170, 700, Color("dadfcd"), Color("dadfcd"))
		glow(c, Vector2(-330, -300), Vector2(330, 330), Color(1.0, 0.97, 0.84, 0.75))
		Ink.disc(c, Vector2(-330, -300), Vector2(52, 52), Color("fbf5dd")))
	layer(0.9, func(c: Layer) -> void:
		for q: Array in [[-820, -420, 1.7], [-120, -480, 1.2], [560, -400, 1.6], [1100, -470, 1.2]]:
			cloud(c, Vector2(q[0], q[1]), q[2], Color(0.9, 0.93, 0.88, 0.5)), 0, 0.1, 1300.0)
	layer(0.85, _headland)
	layer(0.82, _beam, 2)
	layer(0.7, _sea)
	layer(0.7, _waves, 5)
	layer(0.6, _whale, 2)
	layer(0.5, _boats, 2)
	layer(0.35, func(c: Layer) -> void:
		for i in 7:
			glow(c, Vector2(-1500 + i * 500, -110 - 40 * (i % 2)), Vector2(420, 78), Color(0.92, 0.95, 0.9, 0.62)), 0, 0.45, 700.0)
	layer(0.0, _pier)
	layer(0.0, _gulls, 3)


func _headland(c: Layer) -> void:
	round_form(c, [Vector2(180, 300), Vector2(200, -170), Vector2(300, -226), Vector2(430, -240), Vector2(560, -214), Vector2(760, -188), Vector2(980, -160), Vector2(1200, 300)], Color("93a39a"), 0)
	# Faro de rayas
	c.draw_set_transform(Vector2(60, -76), 0.0, Vector2(0.72, 0.66))
	var x := 400.0
	form(c, [Vector2(x - 40, -226), Vector2(x - 27, -470), Vector2(x + 27, -470), Vector2(x + 40, -226)], Color("dcdccb"), 0)
	for k in 3:
		var y0 := -270.0 - k * 80.0
		var w0 := lerpf(40, 27, (-226 - y0) / 244.0)
		var w1 := lerpf(40, 27, (-226 - y0 + 38) / 244.0)
		c.draw_colored_polygon(PackedVector2Array([Vector2(x - w0, y0), Vector2(x + w0, y0), Vector2(x + w1, y0 - 38), Vector2(x - w1, y0 - 38)]), Color("b9817a"))
	box(c, x - 37, -480, 74, 12, Color("7d8a88"), 0)
	box(c, x - 21, -520, 42, 42, Color("fbf0c0"), 0)
	form(c, [Vector2(x - 30, -518), Vector2(x, -556), Vector2(x + 30, -518)], Color("a56c68"), 0)
	c.draw_set_transform(Vector2.ZERO)


## La luz del faro, dando vueltas.
func _beam(c: Layer) -> void:
	var at := Vector2(348, -406)
	var a := clock * 0.012
	var wide := cos(a)
	for s: float in [-1.0, 1.0]:
		var L := 1300.0 * absf(wide) * s * signf(wide + 0.0001)
		var alpha := 0.34 * (0.35 + 0.65 * absf(wide)) * (1.0 if s > 0 else 0.6)
		c.draw_polygon(PackedVector2Array([at + Vector2(0, -7), at + Vector2(L, -120), at + Vector2(L, 130), at + Vector2(0, 7)]),
			PackedColorArray([Color(1, 0.97, 0.8, alpha), Color(1, 0.97, 0.8, 0), Color(1, 0.97, 0.8, 0), Color(1, 0.97, 0.8, alpha)]))
	glow(c, at, Vector2(90, 90) * (1.0 + 0.5 * maxf(0.0, 1.0 - absf(wide) * 4.0)), Color(1, 0.96, 0.75, 0.9))


func _sea(c: Layer) -> void:
	grad(c, -186, -40, Color("b9c8bd"), Color("7d9fa0"))
	grad(c, -40, 700, Color("7d9fa0"), Color("5a7d84"))
	# Camino de luz del sol
	glow(c, Vector2(-250, -110), Vector2(150, 90), Color(1, 0.97, 0.85, 0.5))


func _waves(c: Layer) -> void:
	for r in 6:
		var y := -168.0 + r * r * 5.5 + r * 8.0
		for i in 13:
			var x := -1100.0 + i * 180.0 + (90.0 if r % 2 else 0.0) + sin(clock * 0.02 + r) * 16.0
			var w := 24.0 + r * 9.0
			var h := 2.5 + r * 0.8
			var up := sin(clock * 0.05 + i * 1.3 + r) * h
			c.draw_polyline(PackedVector2Array([Vector2(x - w, y), Vector2(x - w * 0.4, y - h - up), Vector2(x + w * 0.4, y - h + up), Vector2(x + w, y)]), Color(0.93, 0.97, 0.92, 0.55), 2.0 + r * 0.4)


func _boats(c: Layer) -> void:
	for q: Array in [[-430, -78, 1.0, "9c6a5e"], [620, -92, 0.8, "6d8793"]]:
		var bob := sin(clock * 0.035 + q[0]) * 5.0 + sin(swell + q[0]) * 16.0 * rock
		var s: float = q[2]
		var at := Vector2(q[0], q[1] + bob)
		var tilt := sin(clock * 0.028 + q[0]) * 0.035 + sin(swell * 1.1 + q[0]) * 0.13 * rock
		c.draw_set_transform(at, tilt, Vector2(s, s))
		c.draw_line(Vector2(20, -20), Vector2(20, -260), Color("6f6a5e"), 8.0)
		c.draw_line(Vector2(20, -90), Vector2(-110, -120), Color("6f6a5e"), 6.0)
		form(c, [Vector2(12, -250), Vector2(10, -102), Vector2(-104, -126)], Color("e2dcc6"), 3, 0.25)
		for k in 3:
			c.draw_line(Vector2(20, -250), Vector2(150 - k * 20, -44), Color(0.4, 0.42, 0.4, 0.5), 2.0)
		box(c, 40, -84, 74, 52, Color("d9d3bd"), 3)
		c.draw_rect(Rect2(52, -74, 20, 18), Color("8fb0b0"))
		c.draw_rect(Rect2(82, -74, 20, 18), Color("8fb0b0"))
		round_form(c, [Vector2(-164, -44), Vector2(-60, -32), Vector2(80, -32), Vector2(176, -52), Vector2(140, 26), Vector2(-120, 26)], Color(q[3] as String), 3)
		c.draw_line(Vector2(-146, -22), Vector2(160, -30), Color("e2dcc6"), 7.0)
		c.draw_set_transform(Vector2.ZERO)


func _post(c: Layer, x: float, h: float) -> void:
	box(c, x - 17, -h, 34, h + 6, WOOD.darkened(0.12), 3)
	Ink.disc(c, Vector2(x, -h), Vector2(20, 7), WOOD.darkened(0.35))
	Ink.disc(c, Vector2(x, -h - 2), Vector2(17, 5), WOOD.lightened(0.2))
	for k in 3:
		c.draw_line(Vector2(x - 18, -h + 30 + k * 7), Vector2(x + 18, -h + 33 + k * 7), Color("cbbb95"), 5.0)


func _pier(c: Layer) -> void:
	# Cabos entre los pilotes
	for i in range(-5, 5):
		var a := Vector2(i * 230 + 115, -88)
		var rope := PackedVector2Array()
		for k in 11:
			var u := k / 10.0
			rope.append(a + Vector2(230 * u, 44 * 4 * u * (1 - u)))
		c.draw_polyline(rope, Color("8a7c5e"), 9.0)
		c.draw_polyline(rope, Color("cbbb95"), 5.0)
	for i in range(-5, 6):
		_post(c, i * 230 + 115 if i < 5 else 1265, 118)
	ground(c, WOOD.lightened(0.16), Color("66584a"))
	# Tablones que fugan
	for i in range(-22, 23):
		var x := i * 68.0
		if Ink.noise(i * 3) > 0.5:
			c.draw_colored_polygon(PackedVector2Array([Vector2(x, -36), Vector2(x + 68, -36), Vector2(px(x + 68, 400), 400), Vector2(px(x, 400), 400)]), Color(0.3, 0.22, 0.16, 0.13))
		c.draw_line(Vector2(x, -36), Vector2(px(x, 400), 400), Color(0.27, 0.21, 0.17, 0.6), 3.0)
		var y := 6.0 + 90.0 * Ink.noise(i * 5)
		c.draw_line(Vector2(px(x, y), y), Vector2(px(x + 68, y), y), Color(0.27, 0.21, 0.17, 0.5), 2.5)
	c.draw_line(Vector2(-2200, -36), Vector2(2200, -36), Color("5f5143"), 5.0)
	# Mercancía a los lados
	for s: float in [-1.0, 1.0]:
		var x := s * 1120.0
		box(c, x - 132, -190, 264, 196, WOOD.darkened(0.08), 4)
		box(c, x - 100, -352, 200, 164, WOOD.lightened(0.05), 4)
		box(c, x - 70, -470, 140, 120, WOOD.darkened(0.14), 4)
		for q: Array in [[-132, -190, 264, 196], [-100, -352, 200, 164]]:
			c.draw_line(Vector2(x + q[0], q[1]), Vector2(x + q[0] + q[2], q[1] + q[3]), WOOD.darkened(0.32), 9.0)
			c.draw_rect(Rect2(x + q[0] + 10, q[1] + 10, q[2] - 20, q[3] - 20), WOOD.darkened(0.32), false, 5.0)
		# Farol
		var l := Vector2(x - s * 170, -300)
		c.draw_line(Vector2(x - s * 100, -330), l + Vector2(0, -30), Color("55605e"), 8.0)
		glow(c, l, Vector2(140, 140), Color(1.0, 0.86, 0.55, 0.6))
		box(c, l.x - 16, l.y - 24, 32, 46, Color("ffe7a6"), 5, 0.6)
	# Barriles y nasas
	for q: Array in [[-760, 1.0], [-690, 0.8], [830, 1.0]]:
		var x: float = q[0]
		var s: float = q[1]
		round_form(c, [Vector2(x - 34 * s, -30), Vector2(x - 42 * s, -76 * s), Vector2(x - 32 * s, -122 * s), Vector2(x + 32 * s, -122 * s), Vector2(x + 42 * s, -76 * s), Vector2(x + 34 * s, -30)], Color("a3795a"), 3)
		for y: float in [-52.0, -100.0]: c.draw_line(Vector2(x - 40 * s, y * s), Vector2(x + 40 * s, y * s), Color("6d6f6b"), 7.0)
	Ink.draw_net(c, Vector2(440, -62), Vector2(70, 34), 0.0, Color("b5ab8c"), 0.25)


func _gulls(c: Layer) -> void:
	# Dos posadas y tres volando
	for i in 2:
		var at := Vector2([-345, 575][i], -124)
		if fled[i] > 0:
			# Asustada: sale volando y vuelve cuando se calma la cosa
			var t: float = fled[i]
			var u := t / 46.0 if t < 46.0 else clampf((AWAY - t) / 60.0, 0.0, 1.0)
			if u >= 1.0: continue
			var side := -1.0 if i == 0 else 1.0
			at += Vector2(side * 330.0 * u, -330.0 * u - 40.0 * sin(u * PI))
			var w := sin(t * 0.75) * 17.0
			c.draw_polyline(PackedVector2Array([at + Vector2(-32, -w - 12), at + Vector2(-10, -16), at + Vector2(0, -12), at + Vector2(10, -16), at + Vector2(32, -w - 12)]), Color("eeeade"), 8.0)
			Ink.disc(c, at + Vector2(0, -10), Vector2(15, 9), Color("eeeade"))
			c.draw_line(at + Vector2(side * 14, -14), at + Vector2(side * 25, -13), Color("d9a24e"), 5.0)
			continue
		var peck := maxf(0.0, sin(clock * 0.03 + i * 2.5) - 0.8) * 30.0
		round_form(c, [at + Vector2(-24, -8), at + Vector2(-8, -24), at + Vector2(10, -20), at + Vector2(16, -6), at + Vector2(0, 0)], Color("eeeade"), 3, 0.35)
		c.draw_line(at + Vector2(-20, -12), at + Vector2(2, -10), Color("8f9a9c"), 7.0)
		Ink.disc(c, at + Vector2(14, -28 + peck), Vector2(9, 8), Color("eeeade"))
		Ink.dot(c, at + Vector2(16, -30 + peck), 2, Color("3c4446"))
		c.draw_line(at + Vector2(22, -27 + peck), at + Vector2(32, -25 + peck), Color("d9a24e"), 5.0)
	for i in 3:
		var at := Vector2(1500.0 - fposmod(clock * 1.4 + i * 160.0, 3000.0), -400 + i * 30 + sin(clock * 0.03 + i) * 20)
		var f := sin(clock * 0.14 + i) * 12.0
		c.draw_polyline(PackedVector2Array([at + Vector2(-26, -f), at + Vector2(-9, -5), at, at + Vector2(9, -5), at + Vector2(26, -f)]), Color("f4f1e6"), 5.0)


## Al acabar el asalto, una ballena asoma a ver quién ha ganado.
func _whale(c: Layer) -> void:
	if party == 0 or party > 230: return
	var u := sin(clampf(party / 230.0, 0.0, 1.0) * PI)
	var o := Vector2(120, -46 + 96 * (1.0 - u))
	var col := Color("6f8b94")
	round_form(c, [o + Vector2(-170, 60), o + Vector2(-150, -10), o + Vector2(-90, -52), o + Vector2(0, -62), o + Vector2(90, -36), o + Vector2(150, 20), o + Vector2(170, 60)], col, 3, 0.25)
	Ink.disc(c, o + Vector2(-104, -8), Vector2(9, 11), Color("f2efe2"))
	Ink.disc(c, o + Vector2(-102, -6), Vector2(4.5, 6), Color("3c4446"))
	Ink.arc(c, o + Vector2(-96, 16), 34.0, PI * 0.25, PI * 0.75, 8, col.darkened(0.3), 4.0)
	if party > 50:
		for k in 7:
			var a := -PI / 2 + (k - 3) * 0.2
			var h := (70.0 + 12.0 * sin(clock * 0.3 + k)) * u
			c.draw_line(o + Vector2(-10, -58), o + Vector2(-10, -58) + Vector2.from_angle(a) * h, Color(0.93, 0.97, 0.95, 0.85), 6.0)
	# El agua la tapa por abajo
	c.draw_rect(Rect2(-90, -22, 420, 90), Color("7d9fa0"))
	for k in 6: Ink.disc(c, Vector2(-60 + k * 72, -22), Vector2(42, 7), Color("a9c3bf"))


func _on(e: Dictionary) -> void:
	if e.type == "hit" and e.level >= 2:
		rock = maxf(rock, jolt)
		for i in 2:
			if fled[i] == 0 and (absf(e.pos.x - [-345.0, 575.0][i]) < 330.0 or e.level >= 4):
				fled[i] = 1
				Sfx.play("gull", randf_range(0.9, 1.15), -9.0)
	if e.type == "super_flash":
		rock = 1.0
		for i in 2: if fled[i] == 0: fled[i] = 1
	if e.type == "hit" and e.combo >= 4 and bits.size() < 10:
		# Los peces saltan a mirar
		for i in 2: toss({"kind": "fish", "pos": Vector2(randf_range(-700, 700), -90), "vel": Vector2(randf_range(-3, 3), randf_range(-9, -6)), "grav": 0.34, "life": 46, "size": 13.0, "col": Color("8fb0b8"), "spin": 0.0})


func _alive() -> void:
	rock *= 0.985
	swell += 0.13
	for i in 2:
		if fled[i] > 0:
			# No vuelve mientras se peguen cerca
			if fled[i] == 200 and jolt > 0.1: continue
			fled[i] = fled[i] + 1 if fled[i] < AWAY else 0
