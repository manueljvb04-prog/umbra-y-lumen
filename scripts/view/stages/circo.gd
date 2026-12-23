extends Stage
## Gran Circo Ceniza: la casa de Flambé. Carpa a rayas, público entregado y trapecios.

const RED := Color("a5605a")
const CREAM := Color("dccbaa")


func build() -> void:
	haze = Color("dcb793")
	layer(0.93, _tent)
	layer(0.93, _spots, 2)
	layer(0.75, _stands)
	layer(0.75, _crowd, 4)
	layer(0.55, _rig, 2)
	layer(0.3, _props)
	layer(0.3, _fires, 3)
	layer(0.0, _ring)
	layer(0.0, _confetti, 2)


func _tent(c: Layer) -> void:
	grad(c, -1900, 700, Color("6e3a3c"), Color("c79a78"))
	# Franjas de lona que bajan desde el mástil
	var top := Vector2(0, -900)
	for i in 28:
		var a0 := -1900.0 + i * 136.0
		if i % 2:
			c.draw_polygon(PackedVector2Array([top + Vector2(a0 * 0.05, 0), top + Vector2((a0 + 136) * 0.05, 0), Vector2(a0 + 136, 200), Vector2(a0, 200)]), PackedColorArray([Color("8f7355"), Color("8f7355"), Color("dcc29a"), Color("dcc29a")]))
	c.draw_rect(Rect2(-1700, -1900, 3400, 1010), Color("4c2830"))
	# Guirnaldas de bombillas
	for r in 2:
		for i in range(-6, 6):
			var a := Vector2(i * 230 + r * 110, -430 + r * 60)
			var line := PackedVector2Array()
			for k in 9:
				var u := k / 8.0
				line.append(a + Vector2(230 * u, 4 * 34 * u * (1 - u)))
			c.draw_polyline(line, Color("6b4038"), 3.0)
			for k in range(1, 8):
				glow(c, line[k] + Vector2(0, 7), Vector2(20, 20), Color(1.0, 0.86, 0.5, 0.5))
				Ink.dot(c, line[k] + Vector2(0, 7), 4.5, Color("fff0bd"))
	glow(c, Vector2(0, -110), Vector2(1400, 260), Color(1.0, 0.85, 0.62, 0.5))


func _spots(c: Layer) -> void:
	for i in 3:
		var at := Vector2(-620 + i * 620, -760)
		var aim := Vector2(sin(clock * 0.011 + i * 2.1) * 430.0, -30)
		var n := (aim - at).normalized().orthogonal()
		c.draw_polygon(PackedVector2Array([at - n * 12, at + n * 12, aim + n * 150, aim - n * 150]), PackedColorArray([Color(1, 0.95, 0.75, 0.4), Color(1, 0.95, 0.75, 0.4), Color(1, 0.95, 0.75, 0.05), Color(1, 0.95, 0.75, 0.05)]))


func _stands(c: Layer) -> void:
	for r in 3:
		var y := -196.0 + r * 46.0
		c.draw_rect(Rect2(-1500, y, 3000, 700), Color("9b6455").lightened(0.07 * r))
		c.draw_rect(Rect2(-1500, y, 3000, 7), Color("c39a78"))


## Público: siluetas que botan con la música y de vez en cuando alzan los brazos.
func _crowd(c: Layer) -> void:
	var t := beat() * PI
	for r in 3:
		var y := -204.0 + r * 46.0
		var col := Color("7a4a48").lightened(0.06 * r)
		for i in 25:
			var x := -1110.0 + i * 92.0 + (46.0 if r % 2 else 0.0)
			var s := Ink.noise(i * 7 + r * 31)
			var hop := absf(sin(t * 0.5 + (PI * 0.5 if (i + r) % 2 else 0.0))) * (4.0 + 7.0 * s)
			# Con los combos se ponen en pie, cada uno cuando le parece
			var stand := clampf(maxf(thrill, 1.0 if party > 0 else 0.0) * 2.0 - s, 0.0, 1.0)
			var at := Vector2(x, y - 20 - hop * (1.0 + stand) - 26.0 * stand)
			if stand > 0.05: c.draw_rect(Rect2(x - 27, at.y + 40, 54, 40 * stand), col)
			# Hombros anchos y cuello: que parezcan personas
			Ink.disc(c, at + Vector2(0, 38), Vector2(36, 25), col)
			c.draw_rect(Rect2(at.x - 6, at.y + 6, 12, 14), col)
			Ink.disc(c, at, Vector2(12 + 2 * s, 14), col)
			if s > 0.42 and s < 0.56: Ink.disc(c, at + Vector2(-9, -9), Vector2(9, 9), col)
			if s > 0.66:
				c.draw_rect(Rect2(at.x - 11, at.y - 34, 22, 24), col)
				c.draw_rect(Rect2(at.x - 19, at.y - 13, 38, 5), col)
			if s < 0.3 or stand > 0.6:
				var up := -30.0 if stand > 0.6 or (int(beat() / 4.0) + i) % 3 == 0 else 8.0
				for q: float in [-1.0, 1.0]: c.draw_line(at + Vector2(q * 26, 32), at + Vector2(q * 32, up), col, 9.0)
	glow(c, Vector2(0, -40), Vector2(1400, 120), Color(1.0, 0.85, 0.65, 0.5))


## Trapecios vacíos balanceándose, y una pareja que ensaya al fondo.
func _rig(c: Layer) -> void:
	for i in 4:
		var x: float = [-620, -210, 260, 680][i]
		var a := sin(clock * 0.028 + i * 1.7) * 0.32
		var from := Vector2(x, -900)
		var L := 560.0 + 40.0 * float(i % 2)
		var bar := from + Vector2(sin(a), cos(a)) * L
		var n := Vector2(cos(a), -sin(a))
		for q: float in [-24.0, 24.0]: c.draw_line(from + n * q, bar + n * q, Color("8a5f52"), 3.5)
		c.draw_line(bar - n * 31, bar + n * 31, Color("d9b67c"), 8.0)
		if i == 1:
			var col := Color("935650")
			c.draw_line(bar + n * -10, bar + Vector2(-8, 48).rotated(-a), col, 8.0)
			c.draw_line(bar + n * 10, bar + Vector2(8, 48).rotated(-a), col, 8.0)
			Ink.disc(c, bar + Vector2(0, 44).rotated(-a), Vector2(13, 13), col)
			c.draw_line(bar + Vector2(0, 54).rotated(-a), bar + Vector2(0, 100).rotated(-a), col, 22.0)
			c.draw_line(bar + Vector2(0, 98).rotated(-a), bar + Vector2(10, 154).rotated(-a * 1.8), col, 13.0)


func _props(c: Layer) -> void:
	grad(c, -72, 700, Color("c79a6e"), Color("a87c56"))
	# Tarimas de estrella y una jaula sin inquilino
	for q: Array in [[-560, 1.0], [430, 1.15], [900, 0.9]]:
		var x: float = q[0]
		var s: float = q[1]
		form(c, [Vector2(x - 74 * s, -52), Vector2(x - 56 * s, -132 * s), Vector2(x + 56 * s, -132 * s), Vector2(x + 74 * s, -52)], RED, 3)
		for k in 3: c.draw_colored_polygon(PackedVector2Array([Vector2(x + (-44 + k * 36) * s, -132 * s), Vector2(x + (-28 + k * 36) * s, -132 * s), Vector2(x + (-34 + k * 46) * s, -52), Vector2(x + (-58 + k * 46) * s, -52)]), CREAM)
		Ink.disc(c, Vector2(x, -132 * s), Vector2(62, 11) * s, Color("e2c17f"))
		c.draw_colored_polygon(Ink.star(Vector2(x, -88 * s), 9 * s, 20 * s, 5, -PI / 2), Color("f0d489"))
	# Cañón del hombre bala
	form(c, [Vector2(-120, -96), Vector2(60, -196), Vector2(94, -146), Vector2(-88, -40)], Color("8b5b63"), 3)
	c.draw_line(Vector2(56, -204), Vector2(100, -140), Color("e2c17f"), 15.0)
	Ink.disc(c, Vector2(-66, -66), Vector2(44, 44), Color("6f474c"))
	Ink.disc(c, Vector2(-66, -66), Vector2(34, 34), Color("d9b67c"))
	for k in 4: c.draw_line(Vector2(-66, -66) - Vector2.from_angle(k * PI / 4) * 34, Vector2(-66, -66) + Vector2.from_angle(k * PI / 4) * 34, Color("8f6a4a"), 5.0)


func _fires(c: Layer) -> void:
	for i in 4:
		var x: float = [-830, -330, 240, 700][i]
		form(c, [Vector2(x - 26, -96), Vector2(x + 26, -96), Vector2(x + 11, -50), Vector2(x - 11, -50)], Color("a5794e"), 3)
		glow(c, Vector2(x, -120), Vector2(120, 120), Color(1.0, 0.7, 0.35, 0.4))
		Ink.flame(c, Vector2(x, -92), 20.0, 58.0, clock / 3 + i * 5, Color("ef9a4e"), Color("ffe6a0"), 0.0)


func _ring(c: Layer) -> void:
	ground(c, Color("dcb98a"), Color("8a6344"))
	# Serrín con marcas de rueda
	for i in 60:
		Ink.disc(c, Vector2(-1500 + i * 51.0, -26 + 130.0 * Ink.noise(i * 3)), Vector2(5 + 9 * Ink.noise(i), 2.5), Color(0.55, 0.38, 0.24, 0.4))
	# Pista: borde a rayas que rodea la arena
	for i in range(-20, 20):
		var x := i * 76.0
		c.draw_colored_polygon(PackedVector2Array([Vector2(x, -66), Vector2(x + 76, -66), Vector2(x + 76, -32), Vector2(x, -32)]), RED if posmod(i, 2) == 0 else CREAM)
	c.draw_rect(Rect2(-1600, -74, 3200, 12), Color("e8cd92"))
	c.draw_line(Vector2(-1600, -74), Vector2(1600, -74), Color("8f6a4a"), 3.0)
	c.draw_line(Vector2(-1600, -32), Vector2(1600, -32), Color("8f6a4a"), 4.0)
	for s: float in [-1.0, 1.0]:
		# Mástiles de la carpa con sus cortinas
		var x := s * 1130.0
		for k in 5:
			form(c, [Vector2(x - 140 + k * 56, -1700), Vector2(x - 84 + k * 56, -1700), Vector2(x - 84 + k * 56, 6), Vector2(x - 140 + k * 56, 6)], RED if k % 2 == 0 else CREAM.darkened(0.12), 3)
		c.draw_line(Vector2(x - s * 146, -1700), Vector2(x - s * 146, 4), Color("7d5640"), 30.0)
		c.draw_line(Vector2(x - s * 150, -1700), Vector2(x - s * 150, 4), Color("c79a62"), 16.0)
		form(c, [Vector2(x - s * 150, -470), Vector2(x - s * 250, -440), Vector2(x - s * 150, -400)], Color("d9a94f"), 3)


func _confetti(c: Layer) -> void:
	var cols := [Color("d98a6a"), Color("e8cd7a"), Color("8fae9a"), Color("c98aa0")]
	for i in 26:
		var x := -1050.0 + i * 82.0 + sin(clock * 0.03 + i) * 22.0
		var y := fposmod(clock * (0.9 + 0.5 * Ink.noise(i)) + i * 97.0, 620.0) - 600.0
		c.draw_line(Vector2(x, y), Vector2(x, y) + Vector2.from_angle(clock * 0.06 + i) * 8.0, Color(cols[i % 4], 0.75), 5.0)


func _on(e: Dictionary) -> void:
	if e.type == "round_end":
		# Sombreros al aire
		for i in 14: toss({"kind": "hat", "pos": Vector2(randf_range(-900, 900), -220), "vel": Vector2(randf_range(-2, 2), randf_range(-13, -8)), "grav": 0.3, "life": 70, "size": randf_range(10, 14), "col": Color("6a4042")})


func _alive() -> void:
	heckle(-230.0)
