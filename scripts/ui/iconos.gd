class_name Iconos
extends RefCounted
## Los dibujos de las mejoras de la Torre. Cada uno cabe en un cuadro de 60 x 60 centrado.

static func perk(c: CanvasItem, id: String, at: Vector2, z := 1.0, clock := 0) -> void:
	c.draw_set_transform(at, 0.0, Vector2(z, z))
	var P := func(a: Array) -> PackedVector2Array: return PackedVector2Array(a)
	match id:
		"fuerza":
			Ink.shape(c, P.call([Vector2(-20, -12), Vector2(14, -16), Vector2(22, -4), Vector2(20, 14), Vector2(-4, 20), Vector2(-20, 12)]), Color("8a929c"), 5.0)
			for i in 4: Ink.ellipse(c, Vector2(-14 + i * 10, -14), Vector2(6, 8), Color("a9b2bc"), 4.0)
			Ink.shape(c, P.call([Vector2(-24, 0), Vector2(-4, -2), Vector2(-2, 9), Vector2(-22, 11)]), Color("c3cad2"), 4.0)
		"corazon": _heart(c, Vector2(0, 2), 25.0, Color("d0464a"))
		"piel":
			Ink.shape(c, P.call([Vector2(0, -26), Vector2(22, -18), Vector2(19, 8), Vector2(0, 26), Vector2(-19, 8), Vector2(-22, -18)]), Color("8b93a6"), 5.0)
			for q: Array in [[Vector2(-12, -10), Vector2(2, -13)], [Vector2(-6, 0), Vector2(12, -3)], [Vector2(-10, 10), Vector2(4, 8)]]: c.draw_line(q[0], q[1], Color("5c6478"), 3.0)
		"pajita":
			c.draw_line(Vector2(4, 8), Vector2(12, -28), Ink.INK, 9.0)
			c.draw_line(Vector2(4, 8), Vector2(12, -28), Color("f6efda"), 4.5)
			Ink.shape(c, P.call([Vector2(-18, -12), Vector2(18, -12), Vector2(12, 26), Vector2(-12, 26)]), Color("e6d8c8"), 5.0)
			Ink.fill_convex(c, P.call([Vector2(-14, 0), Vector2(14, 0), Vector2(10, 23), Vector2(-10, 23)]), Color("c03a48"))
		"tintero":
			Ink.shape(c, P.call([Vector2(-8, -20), Vector2(8, -20), Vector2(8, -8), Vector2(22, 4), Vector2(20, 24), Vector2(-20, 24), Vector2(-22, 4), Vector2(-8, -8)]), Color("4a5a8c"), 5.0)
			Ink.shape(c, P.call([Vector2(-11, -26), Vector2(11, -26), Vector2(11, -17), Vector2(-11, -17)]), Color("c8862c"), 4.0)
			Ink.dot(c, Vector2(-9, 10), 4.0, Color("a8b8e8"))
		"patines":
			Ink.shape(c, P.call([Vector2(-16, -24), Vector2(2, -24), Vector2(4, -4), Vector2(22, 2), Vector2(22, 12), Vector2(-16, 12)]), Color("c8464a"), 5.0)
			for x: float in [-11.0, 14.0]: Ink.ellipse(c, Vector2(x, 19), Vector2(7, 7), Color("ecc05a"), 4.0)
			for i in 3: c.draw_line(Vector2(-30, -14 + i * 11), Vector2(-21, -14 + i * 11), Ink.INK, 3.0)
		"caldo":
			for i in 3: Ink.arc(c, Vector2(-10 + i * 10, -18), 5.0, PI * 0.5, PI * 1.5, 8, Color("d8c8b0"), 3.0)
			Ink.shape(c, P.call([Vector2(-25, -4), Vector2(25, -4), Vector2(17, 20), Vector2(-17, 20)]), Color("5f8fb8"), 5.0)
			Ink.ellipse(c, Vector2(0, -4), Vector2(25, 6), Color("e8a83a"), 4.0)
		"erizo":
			Ink.shape(c, Ink.star(Vector2(-2, 0), 18.0, 28.0, 13, 0.1), Color("7a5a3c"), 4.5)
			Ink.ellipse(c, Vector2(10, 6), Vector2(14, 11), Color("e0b88a"), 4.0)
			Ink.dot(c, Vector2(23, 6), 4.0, Ink.INK)
			Ink.dot(c, Vector2(11, 2), 2.6, Ink.INK)
		"fiambrera":
			Ink.arc(c, Vector2(0, -12), 10.0, PI, TAU, 10, Ink.INK, 5.0)
			Ink.shape(c, P.call([Vector2(-25, -12), Vector2(25, -12), Vector2(25, 20), Vector2(-25, 20)]), Color("5f9a58"), 5.0)
			c.draw_line(Vector2(-24, 0), Vector2(24, 0), Ink.INK, 3.5)
			Ink.shape(c, P.call([Vector2(-5, -4), Vector2(5, -4), Vector2(5, 6), Vector2(-5, 6)]), Color("ecc05a"), 3.0)
		"remate":
			Ink.ellipse(c, Vector2(0, -5), Vector2(21, 19), Color("efe8d2"), 5.0)
			Ink.shape(c, P.call([Vector2(-11, 10), Vector2(11, 10), Vector2(9, 23), Vector2(-9, 23)]), Color("efe8d2"), 4.5)
			for x: float in [-8.0, 8.0]: Ink.disc(c, Vector2(x, -4), Vector2(5.5, 6.5), Ink.INK)
			for x: float in [-3.0, 3.0]: c.draw_line(Vector2(x, 14), Vector2(x, 22), Ink.INK, 2.5)
		"contrapie":
			Ink.shape(c, Ink.star(Vector2.ZERO, 17.0, 29.0, 9, 0.2), Color("e0683a"), 5.0)
			Ink.shape(c, P.call([Vector2(-4, -15), Vector2(5, -15), Vector2(3, 3), Vector2(-3, 3)]), Color("f6efda"), 0.0)
			Ink.dot(c, Vector2(0, 11), 4.0, Color("f6efda"))
		"eco":
			for q: Array in [[26.0, Color("d0464a")], [18.0, Color("f6efda")], [10.0, Color("d0464a")]]: Ink.ellipse(c, Vector2.ZERO, Vector2(q[0], q[0]), q[1], 4.0)
			c.draw_line(Vector2(2, -2), Vector2(25, -25), Ink.INK, 5.0)
			Ink.shape(c, P.call([Vector2(19, -30), Vector2(22, -22), Vector2(30, -19), Vector2(23, -17), Vector2(17, -23)]), Color("ecc05a"), 3.0)
		"ovacion":
			c.draw_line(Vector2(2, -4), Vector2(-4, 28), Ink.INK, 7.0)
			c.draw_line(Vector2(2, -4), Vector2(-4, 28), Color("5f9a58"), 3.5)
			Ink.shape(c, P.call([Vector2(0, 14), Vector2(17, 6), Vector2(12, 18)]), Color("5f9a58"), 3.5)
			Ink.ellipse(c, Vector2(2, -13), Vector2(15, 14), Color("d0464a"), 4.5)
			Ink.arc(c, Vector2(2, -13), 7.0, 0.3, 4.8, 12, Color("7a1f2c"), 3.0)
		"fuego": Ink.flame(c, Vector2(0, 25), 21.0, 54.0, clock / 5, Color("e0683a"), Color("ffe08a"), 5.0)
		"as":
			for q: Array in [[-0.25, Vector2(-7, 2)], [0.18, Vector2(6, 0)]]:
				c.draw_set_transform(at + (q[1] as Vector2) * z, q[0], Vector2(z, z))
				Ink.shape(c, P.call([Vector2(-14, -22), Vector2(14, -22), Vector2(14, 22), Vector2(-14, 22)]), Color("fbf5e6"), 4.5)
			Ink.text_center(c, Vector2(0, 13), "A", 34, Color("c23a4a"), 0)
			c.draw_set_transform(at, 0.0, Vector2(z, z))
		"carrerilla":
			for i in 3: Ink.shape(c, P.call([Vector2(-26 + i * 16, -18), Vector2(-14 + i * 16, -18), Vector2(0 + i * 16, 0), Vector2(-14 + i * 16, 18), Vector2(-26 + i * 16, 18), Vector2(-12 + i * 16, 0)]), [Color("c8862c"), Color("e0a83a"), Color("ffd75e")][i], 4.0)
		"armadura":
			c.draw_line(Vector2(18, -2), Vector2(32, -12), Ink.INK, 9.0)
			c.draw_line(Vector2(18, -2), Vector2(32, -12), Color("5a4034"), 4.5)
			Ink.shape(c, P.call([Vector2(-23, -12), Vector2(21, -12), Vector2(18, 20), Vector2(-20, 20)]), Color("98a2ae"), 5.0)
			Ink.ellipse(c, Vector2(-1, -12), Vector2(23, 6), Color("5c6470"), 4.0)
			c.draw_line(Vector2(-14, 0), Vector2(-13, 13), Color("dfe5ec"), 4.0)
		"muelles":
			var z_ := PackedVector2Array()
			for i in 7: z_.append(Vector2(13 if i % 2 else -13, 26 - i * 5.5))
			c.draw_polyline(z_, Ink.INK, 8.0)
			c.draw_polyline(z_, Color("b8c2cc"), 4.0)
			Ink.shape(c, P.call([Vector2(-15, -26), Vector2(1, -26), Vector2(4, -17), Vector2(20, -14), Vector2(20, -5), Vector2(-15, -5)]), Color("a8602c"), 4.5)
		"furia":
			Ink.ellipse(c, Vector2(0, 2), Vector2(23, 22), Color("d0464a"), 5.0)
			for s: float in [-1.0, 1.0]:
				c.draw_line(Vector2(17 * s, -9), Vector2(4 * s, -2), Ink.INK, 5.0)
				Ink.dot(c, Vector2(9 * s, 4), 3.6, Ink.INK)
			Ink.shape(c, P.call([Vector2(-10, 12), Vector2(10, 12), Vector2(8, 18), Vector2(-8, 18)]), Color("f6efda"), 3.0)
			for s: float in [-1.0, 1.0]: Ink.ellipse(c, Vector2(20 * s, -22), Vector2(6, 5), Color("e6e0d8"), 3.0)
		"saludo":
			Ink.ellipse(c, Vector2(0, 14), Vector2(28, 7), Color("2f3440"), 4.0)
			Ink.shape(c, P.call([Vector2(-15, -24), Vector2(15, -24), Vector2(17, 12), Vector2(-17, 12)]), Color("3a4150"), 5.0)
			Ink.fill_convex(c, P.call([Vector2(-15, 2), Vector2(15, 2), Vector2(16, 10), Vector2(-16, 10)]), Color("c23a4a"))
		"paraguas":
			c.draw_line(Vector2(0, -20), Vector2(0, 22), Ink.INK, 5.0)
			Ink.arc(c, Vector2(-6, 21), 6.0, 0.0, PI, 8, Ink.INK, 5.0)
			var dome := PackedVector2Array()
			for i in 13: dome.append(Vector2(0, 2) + Vector2.from_angle(PI + PI * i / 12.0) * Vector2(28, 27))
			for i in 3: dome.append(Vector2(19 - i * 19, -4))
			Ink.shape(c, dome, Color("7a58b0"), 5.0)
			for x: float in [-9.0, 9.0]: c.draw_line(Vector2(0, -24), Vector2(x, -3), Color("4c3478"), 3.0)
		"trebol":
			c.draw_line(Vector2(0, 0), Vector2(7, 28), Ink.INK, 7.0)
			c.draw_line(Vector2(0, 0), Vector2(7, 28), Color("3f7a3c"), 3.5)
			for q: Vector2 in [Vector2(-10, -13), Vector2(10, -13), Vector2(-10, 6), Vector2(10, 6)]: Ink.ellipse(c, q, Vector2(11, 10), Color("5fae52"), 4.0)
			Ink.dot(c, Vector2(0, -3), 6.0, Color("5fae52"))
		"estiron":
			Ink.ellipse(c, Vector2(-8, -20), Vector2(8, 8), Color("e0b88a"), 4.0)
			Ink.shape(c, P.call([Vector2(-15, -11), Vector2(-1, -11), Vector2(1, 26), Vector2(-17, 26)]), Color("5f9a58"), 4.5)
			_arrow(c, Vector2(17, 22), Vector2(17, -26), Color("ecc05a"))
		"encoger":
			Ink.ellipse(c, Vector2(-8, 8), Vector2(6, 6), Color("e0b88a"), 4.0)
			Ink.shape(c, P.call([Vector2(-14, 14), Vector2(-2, 14), Vector2(-1, 26), Vector2(-15, 26)]), Color("b0609a"), 4.0)
			_arrow(c, Vector2(16, -26), Vector2(16, 22), Color("ecc05a"))
		"red":
			Ink.draw_net(c, Vector2(0, 4), Vector2(28, 17), 0.0, Color("d8c090"))
		"rebajas":
			Ink.shape(c, P.call([Vector2(-26, 0), Vector2(-8, -20), Vector2(26, -20), Vector2(26, 20), Vector2(-8, 20)]), Color("ecc05a"), 5.0)
			Ink.dot(c, Vector2(-13, 0), 4.0, Ink.INK)
			Ink.text_center(c, Vector2(9, 12), "%", 34, Color("8c2636"), 0)
		"topo":
			Ink.shape(c, P.call([Vector2(-18, 18), Vector2(-17, -8), Vector2(-8, -22), Vector2(8, -22), Vector2(17, -8), Vector2(18, 18)]), Color("6a5048"), 5.0)
			Ink.ellipse(c, Vector2(0, -4), Vector2(8, 6), Color("f0a0a8"), 4.0)
			for s: float in [-1.0, 1.0]: Ink.dot(c, Vector2(9 * s, -13), 2.6, Ink.INK)
			for i in 5: Ink.ellipse(c, Vector2(-22 + i * 11, 21), Vector2(8, 6), Color("9a7048"), 3.5)
		"cristal":
			Ink.shape(c, P.call([Vector2(-15, -20), Vector2(15, -20), Vector2(26, -6), Vector2(0, 26), Vector2(-26, -6)]), Color("8fd8e8"), 5.0)
			for q: Array in [[Vector2(-25, -6), Vector2(25, -6)], [Vector2(-9, -6), Vector2(0, 24)], [Vector2(9, -6), Vector2(0, 24)], [Vector2(-9, -6), Vector2(0, -19)], [Vector2(9, -6), Vector2(0, -19)]]: c.draw_line(q[0], q[1], Color("4a98b0"), 2.5)
			Ink.fill_convex(c, P.call([Vector2(-13, -16), Vector2(-4, -16), Vector2(-9, -9), Vector2(-20, -9)]), Color("e4fbff"))
		"bocadillo":
			Ink.shape(c, P.call([Vector2(-27, 6), Vector2(27, 6), Vector2(24, 18), Vector2(-24, 18)]), Color("d8a05a"), 4.5)
			Ink.shape(c, P.call([Vector2(-28, 0), Vector2(-14, 9), Vector2(0, 1), Vector2(14, 9), Vector2(28, 0), Vector2(22, -4), Vector2(-22, -4)]), Color("7ab85a"), 3.5)
			Ink.shape(c, P.call([Vector2(-26, -3), Vector2(26, -3), Vector2(20, -17), Vector2(-20, -17)]), Color("e8b468"), 4.5)
	c.draw_set_transform(Vector2.ZERO)


static func _heart(c: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var t := TAU * i / 24.0
		pts.append(at + Vector2(pow(sin(t), 3.0) * r, -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t)) / 17.0 * r))
	Ink.shape(c, pts, col, 5.0)
	Ink.dot(c, at + Vector2(-r * 0.42, -r * 0.36), r * 0.16, Color(1, 1, 1, 0.75))


static func _arrow(c: CanvasItem, a: Vector2, b: Vector2, col: Color) -> void:
	var s := signf(b.y - a.y)
	Ink.shape(c, PackedVector2Array([a + Vector2(-4, 0), a + Vector2(4, 0), Vector2(a.x + 4, b.y - 15 * s), Vector2(a.x + 12, b.y - 15 * s), b, Vector2(a.x - 12, b.y - 15 * s), Vector2(a.x - 4, b.y - 15 * s)]), col, 4.0)


## Ficha redonda con la mejora y, si tiene más de un nivel, sus puntos.
static func badge(c: CanvasItem, id: String, level: int, at: Vector2, z: float, clock := 0) -> void:
	var col: Color = Torre.RARITY[Torre.PERKS[id].r][1]
	Ink.ellipse(c, at, Vector2(34, 34) * z, col.darkened(0.35), 4.5 * maxf(z, 0.6))
	perk(c, id, at, z * 0.78, clock)
	for i in (level if level > 1 else 0): Ink.ellipse(c, at + Vector2((i - (level - 1) / 2.0) * 15.0, 33) * z, Vector2(6, 6) * z, Color("ffd75e"), 3.0 * z)
