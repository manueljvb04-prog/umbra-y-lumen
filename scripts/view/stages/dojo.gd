extends Stage
## Dojo de los Cerezos: la casa de Kaze. Madera, papel y un jardín al que no dejan de caerle pétalos.

const WOOD := Color("a98a6b")
const PINK := Color("e6b3bd")
var ring := 0.0                  # las campanillas, tras un golpe


func build() -> void:
	haze = Color("ecd2cd")
	layer(0.97, func(c: Layer) -> void:
		grad(c, -1900, -520, Color("5f6a86"), Color("a69bb0"))
		grad(c, -520, -160, Color("a69bb0"), Color("f3dccb"))
		grad(c, -160, 700, Color("f3dccb"), Color("f3dccb"))
		glow(c, Vector2(-240, -300), Vector2(380, 380), Color(1.0, 0.9, 0.82, 0.8))
		Ink.disc(c, Vector2(-240, -300), Vector2(84, 84), Color("f6cdbd")))
	layer(0.88, _peaks)
	layer(0.9, func(c: Layer) -> void:
		for q: Array in [[-800, -350, 1.5], [60, -430, 1.1], [820, -370, 1.6]]:
			cloud(c, Vector2(q[0], q[1]), q[2], Color(1.0, 0.94, 0.9, 0.5)), 0, 0.09, 1300.0)
	layer(0.6, _garden)
	layer(0.6, _pond, 5)
	layer(0.4, _trees)
	layer(0.0, _room)
	layer(0.0, _chime, 3)
	layer(0.0, _petals, 2)


func _peaks(c: Layer) -> void:
	form(c, [Vector2(-60, 200), Vector2(120, -150), Vector2(290, -300), Vector2(330, -312), Vector2(380, -312), Vector2(420, -298), Vector2(600, -150), Vector2(820, 200)], Color("a9a3bd"), 0)
	form(c, [Vector2(222, -240), Vector2(290, -300), Vector2(330, -312), Vector2(380, -312), Vector2(420, -298), Vector2(488, -242), Vector2(444, -256), Vector2(410, -226), Vector2(372, -262), Vector2(340, -224), Vector2(304, -258), Vector2(262, -228)], Color("f7ede6"), 0)
	ridge(c, -120, 70, 180, 14, Color("bcb0c0"))
	glow(c, Vector2(0, -90), Vector2(1500, 130), Color(0.98, 0.88, 0.84, 0.6))


func _garden(c: Layer) -> void:
	ridge(c, -96, 46, 170, 21, Color("a9b592"))
	grad(c, -70, 700, Color("b7c09a"), Color("8f9d7c"))
	# Puerta roja, farol de piedra y puentecillo
	var red := Color("c4766a")
	for x: float in [-520.0, -340.0]: box(c, x - 11, -262, 22, 230, red, 3)
	form(c, [Vector2(-586, -288), Vector2(-430, -272), Vector2(-274, -288), Vector2(-282, -258), Vector2(-430, -248), Vector2(-578, -258)], red, 3)
	box(c, -546, -226, 232, 16, red, 3)
	var g := Color("a5a59a")
	for q: Array in [[Vector2(610, -44), 52, 14], [Vector2(610, -112), 20, 72], [Vector2(610, -126), 62, 12]]:
		box(c, q[0].x - q[1] / 2.0, q[0].y, q[1], q[2], g, 3)
	box(c, 588, -164, 44, 40, Color("f8e2a8"), 4, 0.5)
	form(c, [Vector2(562, -164), Vector2(610, -200), Vector2(658, -164)], g, 3)
	round_form(c, [Vector2(130, -40), Vector2(180, -84), Vector2(260, -102), Vector2(340, -84), Vector2(390, -40), Vector2(350, -44), Vector2(260, -72), Vector2(170, -44)], red, 3)
	for k in 5:
		var u := k / 4.0
		c.draw_line(Vector2(172 + u * 176, -78 - sin(u * PI) * 24), Vector2(172 + u * 176, -112 - sin(u * PI) * 24), red.darkened(0.1), 7.0)


func _pond(c: Layer) -> void:
	Ink.disc(c, Vector2(260, -30), Vector2(230, 22), Color("9fb9bd"))
	Ink.disc(c, Vector2(250, -33), Vector2(190, 14), Color("bfd3d1"))
	# Dos carpas dando vueltas
	for i in 2:
		var a := clock * 0.012 * (1.0 if i else -1.0) + i * PI
		var at := Vector2(255 + cos(a) * 130, -31 + sin(a) * 9)
		var dir := signf(-sin(a)) * (1.0 if i else -1.0)
		var col := Color("e08a5e") if i else Color("f3e6d8")
		Ink.disc(c, at, Vector2(19, 5), col)
		c.draw_colored_polygon(PackedVector2Array([at - Vector2(dir * 15, 0), at - Vector2(dir * 29, 6 + sin(clock * 0.2) * 2), at - Vector2(dir * 29, -5)]), col)


func _trees(c: Layer) -> void:
	for q: Array in [[-640, 1.15, 3], [-80, 0.85, 9], [520, 1.25, 15]]:
		var x: float = q[0]
		var s: float = q[1]
		var bark := Color("8d6c66")
		Ink.brush(c, PackedVector2Array([Vector2(x, 0), Vector2(x + 14 * s, -120 * s), Vector2(x - 16 * s, -230 * s)]), 32.0 * s, bark)
		Ink.brush(c, PackedVector2Array([Vector2(x + 10 * s, -130 * s), Vector2(x + 90 * s, -240 * s)]), 18.0 * s, bark)
		Ink.brush(c, PackedVector2Array([Vector2(x - 2 * s, -180 * s), Vector2(x - 110 * s, -260 * s)]), 16.0 * s, bark)
		for i in 17:
			var a := TAU * Ink.noise(i * 5 + q[2])
			var r := 150.0 * sqrt(Ink.noise(i * 3 + q[2])) * s
			var at := Vector2(x - 8 * s + cos(a) * r * 1.25, -290 * s + sin(a) * r * 0.62)
			Ink.disc(c, at, Vector2(62, 48) * s, PINK.darkened(0.1 * (i % 3)).lightened(0.12 * float(i % 4 == 0)))
	glow(c, Vector2(0, -50), Vector2(1300, 110), Color(0.98, 0.88, 0.86, 0.45))


## El dojo, abierto al jardín: postes, viga, biombos de papel y tatami.
func _room(c: Layer) -> void:
	box(c, -1700, -500, 3400, 40, WOOD.darkened(0.12), 4)
	c.draw_rect(Rect2(-1700, -1900, 3400, 1402), WOOD.darkened(0.35))
	for i in range(-12, 13): c.draw_line(Vector2(i * 130, -1900), Vector2(i * 130, -500), WOOD.darkened(0.45), 9.0)
	for x: float in [-760.0, -255.0, 255.0, 760.0]:
		box(c, x - 15, -462, 30, 432, WOOD, 3)
		c.draw_line(Vector2(x - 8, -456), Vector2(x - 8, -34), WOOD.lightened(0.2), 4.0)
	# Biombos corridos a los lados
	for s: float in [-1.0, 1.0]:
		var x0 := s * 775.0 if s > 0 else s * 775.0 - 195.0
		box(c, x0, -462, 195, 432, Color("f3e9d6"), 5, 0.45)
		for k in range(1, 3): c.draw_line(Vector2(x0 + k * 65, -460), Vector2(x0 + k * 65, -32), WOOD.darkened(0.1), 5.0)
		for k in range(1, 6): c.draw_line(Vector2(x0, -462 + k * 72), Vector2(x0 + 195, -462 + k * 72), WOOD.darkened(0.1), 5.0)
	# Barandilla baja hacia el jardín
	box(c, -760, -78, 1520, 14, WOOD, 3)
	for i in range(-10, 11): c.draw_line(Vector2(i * 72, -64), Vector2(i * 72, -34), WOOD.darkened(0.08), 9.0)
	# Pergamino con un pie que se estira: el lema de la casa
	box(c, -44, -392, 88, 12, Color("7a5a48"), 3)
	box(c, -36, -380, 72, 128, Color("f6eedb"), 3)
	Ink.arc(c, Vector2(0, -318), 23.0, 0.5, TAU - 0.4, 20, Color("4a3a3c"), 8.0)
	c.draw_line(Vector2(0, -460), Vector2(0, -390), Color("7a5a48"), 3.0)
	box(c, -42, -254, 84, 10, Color("7a5a48"), 3)
	ground(c, Color("d8c79a"), Color("9a8662"))
	# Tatami con ribete oscuro
	tiles(c, 240, Color(0.32, 0.36, 0.28, 0.75), Color(0.42, 0.4, 0.24, 0.14), func(i: int, r: int) -> bool: return posmod(i + r / 2, 2) == 0)
	for y in 26:
		var yy := -34.0 + y * 9.0
		c.draw_line(Vector2(-2200, yy), Vector2(2200, yy), Color(0.55, 0.48, 0.3, 0.16), 1.5)
	for s: float in [-1.0, 1.0]:
		# Makiwara y pared de madera en las esquinas
		var x := s * 1130.0
		box(c, x - 150, -1700, 300, 1706, WOOD.darkened(0.06), 4)
		for k in 6: c.draw_line(Vector2(x - 100 + k * 50, -1700), Vector2(x - 100 + k * 50, 0), WOOD.darkened(0.24), 4.0)
		box(c, x - s * 176 - 11, -196, 22, 200, Color("c7a981"), 4)
		box(c, x - s * 176 - 17, -196, 34, 54, Color("d9c39a"), 4)
		for k in 5: c.draw_line(Vector2(x - s * 176 - 17, -188 + k * 10), Vector2(x - s * 176 + 17, -186 + k * 10), Color("a88a5e"), 3.0)
		# Cinturones colgados, del blanco al negro
		for k in 5:
			var bx := x - s * (110 - k * 34)
			c.draw_line(Vector2(bx, -330), Vector2(bx, -250 - 8 * (k % 2)), [Color("f4efe4"), Color("e3c36a"), Color("8fae7a"), Color("9a6a4e"), Color("3a3236")][k], 11.0)
		c.draw_line(Vector2(x - 120, -332), Vector2(x + 120, -332), Color("6b4d3c"), 9.0)


func _chime(c: Layer) -> void:
	for x: float in [-508.0, 508.0]:
		var a := sin(clock * 0.03 + x) * 0.16 + sin(clock * 0.5 + x) * 0.6 * ring
		var o := Vector2(x, -460)
		c.draw_line(o, o + Vector2(0, 32), Color("7a5a48"), 3.0)
		var b := o + Vector2(0, 46)
		Ink.disc(c, b, Vector2(18, 16), Color("d98d96"))
		Ink.disc(c, b + Vector2(0, 12), Vector2(15, 5), Color("8e5058"))
		var tag := Transform2D(a, b + Vector2(0, 14))
		c.draw_line(tag * Vector2.ZERO, tag * Vector2(0, 24), Color("7a5a48"), 2.5)
		c.draw_colored_polygon(tag * PackedVector2Array([Vector2(-9, 24), Vector2(9, 24), Vector2(9, 66), Vector2(-9, 66)]), Color("f6eedb"))


func _petals(c: Layer) -> void:
	for i in 34:
		var fall := clock * (0.8 + 0.7 * Ink.noise(i))
		var y := fposmod(fall + i * 71.0, 640.0) - 560.0
		var x := fposmod(i * 131.0 - fall * 0.8 + sin(clock * 0.025 + i) * 34.0, 2300.0) - 1150.0
		var d := Vector2.from_angle(clock * 0.04 + i * 1.3)
		c.draw_line(Vector2(x, y) - d * 4.5, Vector2(x, y) + d * 4.5, PINK.lightened(0.15 * (i % 3)), 6.0 * absf(sin(clock * 0.05 + i)) + 1.5)


func _on(e: Dictionary) -> void:
	if e.type == "hit" and e.level >= 3:
		# El golpe sacude los cerezos
		ring = maxf(ring, jolt)
		if bits.size() < 90:
			for i in 4 + e.level * 4: toss({"kind": "petal", "pos": Vector2([-640, -80, 520][randi() % 3] + randf_range(-170, 170), randf_range(-430, -250)), "vel": Vector2(randf_range(-3, 3), randf_range(-1, 2)), "grav": 0.03, "life": randi_range(90, 170), "size": randf_range(5, 9), "col": PINK.lightened(randf() * 0.4), "floor": randf_range(-20, 40), "bounce": 0.0})
	if e.type == "super_flash": ring = 1.0
	if e.type == "hit" and e.combo >= 4 and e.combo % 2 == 0:
		# Las carpas saltan del estanque
		toss({"kind": "fish", "pos": Vector2(randf_range(120, 380), -50), "vel": Vector2(randf_range(-2.5, 2.5), -8), "grav": 0.34, "life": 46, "size": 14.0, "col": Color("e08a5e"), "spin": 0.0})


func _alive() -> void:
	ring *= 0.985
	if party == 1: Sfx.play("bell", 0.75, -8.0)
	if party > 0 and party < 180 and party % 2 == 0: toss({"kind": "petal", "pos": Vector2(randf_range(-800, 1000), -480), "vel": Vector2(-3.0, 2.0), "grav": 0.02, "life": 150, "size": 8.0, "col": PINK.lightened(randf() * 0.4), "floor": 30.0, "bounce": 0.0})
