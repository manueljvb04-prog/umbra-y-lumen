extends Stage
## Teatro del Hilo Rojo: la casa de Filomena. Todo es decorado de cartón: el sol tiene
## cara, las olas van sobre raíles y las nubes cuelgan de cordeles.

const VELVET := Color("a8606a")
const CARD := Color("e9d8b4")
var cross := 0.0                 # enfado del sol


func build() -> void:
	haze = Color("e2c9b4")
	layer(0.93, func(c: Layer) -> void:
		grad(c, -1900, -420, Color("6d8a96"), Color("a9c0bd"))
		grad(c, -420, 0, Color("a9c0bd"), Color("f0dfc0"))
		c.draw_rect(Rect2(-1700, 0, 3400, 700), Color("d9c49c")))
	layer(0.9, _sun, 3)
	layer(0.85, _clouds, 2)
	layer(0.8, _hills)
	for i in 3:
		layer(0.7 - i * 0.12, _waves.bind(i), 2)
	layer(0.5, _boat, 2)
	layer(0.3, _curtains)
	layer(0.0, _boards)
	layer(0.0, _lamps, 3)


func _sun(c: Layer) -> void:
	var at := Vector2(-190, -330 + sin(clock * 0.013) * 16.0)
	c.draw_line(at, Vector2(at.x, -1200), Color("b39a72"), 3.0)
	for i in 12:
		var a := TAU * i / 12.0 + snappedf(clock * 0.006, 0.06)
		var d := Vector2.from_angle(a)
		var n := d.orthogonal() * 15.0
		c.draw_colored_polygon(PackedVector2Array([at + d * 84 - n, at + d * 122, at + d * 84 + n]), Color("dba860"))
	Ink.disc(c, at, Vector2(84, 84), Color("c99550"))
	Ink.disc(c, at, Vector2(79, 79), Color("f0c878"))
	# Cara de luna de verbena
	var ink := Color("8f6238")
	if cross > 0.5:
		# Se aburre y se enfada: ceño, morros y colorado
		Ink.disc(c, at, Vector2(79, 79), Color(0.85, 0.34, 0.22, 0.34))
		for s: float in [-1.0, 1.0]:
			Ink.disc(c, at + Vector2(s * 27, -6), Vector2(7, 8), ink)
			c.draw_line(at + Vector2(s * 44, -34), at + Vector2(s * 12, -18), ink, 8.0)
		Ink.arc(c, at + Vector2(0, 48), 26.0, PI * 1.2, PI * 1.8, 10, ink, 6.0)
	elif thrill > 0.35 or party > 0:
		# Encantado: ojos como platos y boca abierta
		for s: float in [-1.0, 1.0]:
			Ink.disc(c, at + Vector2(s * 27, -10), Vector2(14, 17), Color("fdf4dc"))
			Ink.disc(c, at + Vector2(s * 25, -7), Vector2(7, 9), ink)
			Ink.disc(c, at + Vector2(s * 48, 20), Vector2(13, 10), Color(0.88, 0.5, 0.36, 0.6))
		var half := PackedVector2Array()
		for k in 13: half.append(at + Vector2(0, 14) + Vector2.from_angle(PI * k / 12.0) * Vector2(31, 34))
		c.draw_colored_polygon(half, Color("8a4030"))
		Ink.disc(c, at + Vector2(0, 38), Vector2(15, 8), Color("d97a62"))
	else:
		for s: float in [-1.0, 1.0]:
			Ink.arc(c, at + Vector2(s * 27, -6), 13.0, PI * 1.1, PI * 1.9, 8, ink, 5.0)
			Ink.disc(c, at + Vector2(s * 44, 20), Vector2(13, 10), Color(0.88, 0.5, 0.36, 0.5))
		Ink.arc(c, at + Vector2(0, 12), 28.0, PI * 0.15, PI * 0.85, 12, ink, 5.0)


func _clouds(c: Layer) -> void:
	for q: Array in [[-620, -420, 1.0, 0], [330, -455, 1.25, 2], [790, -350, 0.9, 4]]:
		var at := Vector2(q[0] + sin(clock * 0.008 + q[3]) * 60.0, q[1])
		for x: float in [-44.0, 44.0]: c.draw_line(at + Vector2(x, 0), Vector2(at.x + x, -1200), Color("c9b48c"), 2.5)
		cloud(c, at + Vector2(4, 6), q[2], Color("c8b896"))
		cloud(c, at, q[2], Color("f6ecd6"))


func _hills(c: Layer) -> void:
	# Montes recortados, con su puntal de madera a la vista
	for q: Array in [[-760, 210, 330, Color("9fae8c")], [-330, 150, 260, Color("b3bd98")], [170, 200, 340, Color("a4b290")], [680, 170, 300, Color("b0b994")]]:
		var x: float = q[0]
		var h: float = q[1]
		var w: float = q[2]
		round_form(c, [Vector2(x - w, 0), Vector2(x - w * 0.55, -h * 0.55), Vector2(x - w * 0.1, -h), Vector2(x + w * 0.3, -h * 0.82), Vector2(x + w * 0.7, -h * 0.35), Vector2(x + w, 0)], q[3], 4.0, 0.2)
		for k in 4:
			var t := Vector2(x - w * 0.5 + k * w * 0.3, -h * (0.36 + 0.2 * (k % 2)))
			form(c, [t + Vector2(-17, 0), t + Vector2(0, -48), t + Vector2(17, 0)], Color("7f9478"), 2.5, 0.2)
	box(c, 402, -250, 60, 190, Color("cfae90"), 3, 0.25)
	form(c, [Vector2(390, -250), Vector2(432, -306), Vector2(474, -250)], Color("b8786e"), 3, 0.25)
	Ink.disc(c, Vector2(432, -205), Vector2(11, 15), Color("6f5b58"))


## Olas de cartón: cada fila va y viene a su ritmo, como en los teatrillos de manivela.
func _waves(c: Layer, row: int) -> void:
	var col: Color = [Color("8fb0b2"), Color("7ba0a6"), Color("a5c0bc")][row]
	var y := -74.0 + row * 22.0
	var slide := sin(clock * 0.022 + row * 2.0) * 38.0 * (1.0 if row % 2 else -1.0)
	var pts := PackedVector2Array([Vector2(-1500, 300)])
	for i in range(-15, 16):
		var x := i * 96.0 + slide
		for k in 6:
			var u := k / 6.0
			pts.append(Vector2(x + u * 96.0, y - 30.0 * (1.0 + 0.6 * thrill) * sin(u * PI) * (0.6 + 0.4 * u)))
	pts.append(Vector2(1560, 300))
	c.draw_colored_polygon(pts, col)
	c.draw_polyline(pts, col.lightened(0.4), 4.0)


func _boat(c: Layer) -> void:
	var u := fposmod(clock * 0.0016, 2.0)
	var x := lerpf(-560.0, 560.0, u if u < 1.0 else 2.0 - u)
	var s := 1.0 if u < 1.0 else -1.0
	c.draw_set_transform(Vector2(x, -52), sin(clock * 0.04) * 0.07, Vector2(s, 1))
	c.draw_line(Vector2(0, 0), Vector2(0, 60), Color("9a7a58"), 6.0)
	c.draw_line(Vector2(0, -14), Vector2(0, -116), Color("8f6a4a"), 6.0)
	form(c, [Vector2(6, -112), Vector2(56, -30), Vector2(6, -26)], CARD, 3, 0.3)
	form(c, [Vector2(-6, -98), Vector2(-42, -32), Vector2(-6, -28)], VELVET.lightened(0.2), 3, 0.3)
	form(c, [Vector2(-60, -22), Vector2(66, -22), Vector2(44, 8), Vector2(-42, 8)], Color("b88a62"), 3, 0.3)
	c.draw_set_transform(Vector2.ZERO)


func _curtains(c: Layer) -> void:
	# Bambalina arriba y telones recogidos a los lados
	c.draw_rect(Rect2(-1700, -1900, 3400, 1380), VELVET.darkened(0.35))
	for i in range(-9, 9):
		var x := i * 128.0
		round_form(c, [Vector2(x, -640), Vector2(x + 128, -640), Vector2(x + 124, -500), Vector2(x + 64, -452), Vector2(x + 4, -500)], VELVET.lightened(0.04 * (i % 2)), 3.0, 0.25)
		c.draw_line(Vector2(x + 14, -494), Vector2(x + 64, -455), Color("dcb878"), 6.0)
		c.draw_line(Vector2(x + 64, -455), Vector2(x + 114, -494), Color("dcb878"), 6.0)
	for s: float in [-1.0, 1.0]:
		for k in 5:
			var x := s * (560.0 + k * 74.0)
			round_form(c, [Vector2(x - 48, -560), Vector2(x + 48, -560), Vector2(x + 40 + s * 30, -330), Vector2(x + s * 66 + 26, -210), Vector2(x + s * 40 + 46, 20), Vector2(x + s * 40 - 46, 20), Vector2(x + s * 66 - 26, -210), Vector2(x - 40 + s * 30, -330)], VELVET.darkened(0.07 * (k % 2)), 3.0, 0.22)
		# Cordón con borla
		c.draw_line(Vector2(s * 575, -222), Vector2(s * 1000, -204), Color("dcb878"), 15.0)
		var b := Vector2(s * 590, -214)
		c.draw_line(b, b + Vector2(0, 40), Color("dcb878"), 7.0)
		form(c, [b + Vector2(-13, 38), b + Vector2(13, 38), b + Vector2(18, 82), b + Vector2(-18, 82)], Color("dcb878"), 3, 0.3)


## El escenario: tablas, concha del apuntador y candilejas.
func _boards(c: Layer) -> void:
	ground(c, Color("cda878"), Color("8c6644"))
	for y: float in ROWS:
		c.draw_line(Vector2(-2200, y), Vector2(2200, y), Color(0.42, 0.28, 0.18, 0.5), 1.5 + (y + 36.0) * 0.012)
	for r in ROWS.size() - 1:
		for i in range(-8, 9):
			var x := i * 210.0 + 96.0 * (r % 2)
			c.draw_line(Vector2(px(x, ROWS[r]), ROWS[r]), Vector2(px(x, ROWS[r + 1]), ROWS[r + 1]), Color(0.42, 0.28, 0.18, 0.4), 2.0)
	for s: float in [-1.0, 1.0]:
		# Arco del proscenio en las esquinas
		var x := s * 1120.0
		box(c, x - 110, -1700, 220, 1706, Color("d2b483"), 4, 0.28)
		for k in 9:
			Ink.disc(c, Vector2(x, -60 - k * 92), Vector2(38, 38), Color("b99661"))
			Ink.disc(c, Vector2(x, -60 - k * 92), Vector2(27, 27), Color("e6cf9f"))
		c.draw_line(Vector2(x - s * 92, -1700), Vector2(x - s * 92, 0), Color("ecd9ae"), 8.0)
	# Marcas de tiza: aquí va cada muñeco
	for q: Vector2 in [Vector2(-210, 16), Vector2(210, 16)]:
		for d: Vector2 in [Vector2(16, 5), Vector2(16, -5)]:
			c.draw_line(q - d, q + d, Color(1, 0.97, 0.9, 0.55), 3.5)


func _lamps(c: Layer) -> void:
	for i in range(-9, 10):
		var at := Vector2(i * 118.0, 92)
		var f := 0.8 + 0.2 * sin(clock * 0.21 + i * 2.3)
		glow(c, at + Vector2(0, -24), Vector2(74, 62), Color(1.0, 0.84, 0.5, 0.34 * f))
		Ink.disc(c, at + Vector2(0, -8), Vector2(9, 13 * f), Color("fff0bd"))
		c.draw_colored_polygon(Ink.ellipse_points(at + Vector2(0, 8), Vector2(26, 17), 14, 0.0), Color("7a563c"))
		c.draw_colored_polygon(Ink.ellipse_points(at + Vector2(0, 5), Vector2(21, 11), 14, 0.0), Color("a67c52"))


func _on(e: Dictionary) -> void:
	if e.type == "hit" and e.level >= 4 and bits.size() < 40:
		# Tiembla el decorado y suelta purpurina
		for i in 10: toss({"kind": "confetti", "pos": Vector2(e.pos.x + randf_range(-260, 260), -500), "vel": Vector2(randf_range(-1, 1), 1), "grav": 0.05, "life": 110, "size": 6.0, "col": [Color("dcb878"), Color("e9d8b4"), Color("c97a82")][i % 3], "floor": 20.0, "bounce": 0.0})


func _alive() -> void:
	cross = move_toward(cross, 1.0 if dull > BORED - 60 else 0.0, 0.05)
	heckle(-120.0)
	# Flores para quien gana
	if victor >= 0 and game and party in range(30, 190) and party % 7 == 0:
		var x: float = game.fighters[victor].pos.x + randf_range(-150, 150)
		toss({"kind": "flower", "pos": Vector2(x + randf_range(-200, 200), 170), "vel": Vector2(randf_range(-3, 3), -14), "grav": 0.42, "life": 170, "size": 12.0, "col": [Color("d8505e"), Color("f3e6d8"), Color("e8a04a")][party % 21 / 7], "floor": 26.0, "bounce": 0.1, "front": party % 2 == 0})
