extends Stage
## Ladera de los Guardianes: la casa de Toki. Una fila de moáis que no pierde detalle.

const SPOTS := [-660.0, -335.0, 0.0, 330.0, 665.0]
const SIZES := [0.94, 1.08, 1.2, 1.02, 0.9]
var wow := 0.0
var nap := 0.0


func build() -> void:
	haze = Color("dbcfa6")
	layer(0.97, func(c: Layer) -> void:
		grad(c, -1900, -560, Color("50697a"), Color("8a9b98"))
		grad(c, -560, -190, Color("8a9b98"), Color("efdcab"))
		grad(c, -190, 700, Color("efdcab"), Color("efdcab"))
		glow(c, Vector2(420, -300), Vector2(380, 380), Color(1.0, 0.92, 0.68, 0.8))
		Ink.disc(c, Vector2(420, -300), Vector2(62, 62), Color("fff4d2")))
	layer(0.9, func(c: Layer) -> void:
		for q: Array in [[-900, -400, 1.4], [-300, -500, 1.8], [340, -430, 1.1], [980, -500, 1.6]]:
			cloud(c, Vector2(q[0], q[1]), q[2], Color(0.99, 0.93, 0.78, 0.55)), 0, 0.14, 1300.0)
	layer(0.88, func(c: Layer) -> void:
		grad(c, -212, 700, Color("a9bcae"), Color("7d9e9c"))
		for i in 26:
			var x := -1100 + i * 90.0
			c.draw_line(Vector2(x, -200 + (i % 5) * 12), Vector2(x + 44, -200 + (i % 5) * 12), Color(0.95, 0.96, 0.85, 0.5), 2.5))
	layer(0.79, _lava, 3)
	layer(0.78, func(c: Layer) -> void:
		# Volcán dormido
		round_form(c, [Vector2(-1000, 500), Vector2(-860, -190), Vector2(-560, -330), Vector2(-430, -392), Vector2(-330, -372), Vector2(-250, -392), Vector2(-90, -290), Vector2(200, -180), Vector2(460, 500)], Color("a8a680"), 0)
		c.draw_polyline(PackedVector2Array([Vector2(-428, -388), Vector2(-380, -362), Vector2(-300, -364), Vector2(-252, -386)]), Color("8f8d6b"), 6.0))
	layer(0.55, func(c: Layer) -> void:
		ridge(c, -96, 110, 260, 6, Color("abaa70"))
		glow(c, Vector2(0, -60), Vector2(1400, 130), Color(0.97, 0.9, 0.68, 0.45)))
	layer(0.2, _row)
	layer(0.2, _eyes, 2)
	layer(0.0, _land)
	layer(0.0, _grass, 5)


func _shape(x: float, s: float) -> Array:
	# Perfil de moái de frente, con la barbilla marcada
	var out: Array = []
	for q: Vector2 in [Vector2(-74, 0), Vector2(-86, -84), Vector2(-62, -122), Vector2(-54, -134), Vector2(-58, -236), Vector2(-46, -272), Vector2(0, -282), Vector2(46, -272), Vector2(58, -236), Vector2(54, -134), Vector2(62, -122), Vector2(86, -84), Vector2(74, 0)]:
		out.append(Vector2(x, -52) + q * s)
	return out


func _row(c: Layer) -> void:
	var rock := Color("bdb29b")
	# Plataforma ceremonial
	box(c, -960, -66, 1920, 200, Color("aba086"), 3, 0.25)
	for i in 24:
		box(c, -960 + i * 80, -66, 80, 34, Color("b8ad93").darkened(0.08 * Ink.noise(i)), 2.5, 0.22)
	for i in SPOTS.size():
		var x: float = SPOTS[i]
		var s: float = SIZES[i]
		var o := Vector2(x, -52)
		round_form(c, _shape(x, s), rock, 3.5, 0.28)
		# Sombra lateral, orejas, ceño, nariz y boca
		Ink.blob(c, [o + Vector2(-68, -6) * s, o + Vector2(-78, -84) * s, o + Vector2(-50, -132) * s, o + Vector2(-50, -240) * s, o + Vector2(-34, -230) * s, o + Vector2(-38, -110) * s, o + Vector2(-46, -8) * s], rock.darkened(0.14), 0.0)
		for q: float in [-1.0, 1.0]:
			round_form(c, [o + Vector2(q * 56, -222) * s, o + Vector2(q * 70, -214) * s, o + Vector2(q * 68, -140) * s, o + Vector2(q * 56, -132) * s], rock.darkened(0.06), 3)
			c.draw_line(o + Vector2(q * 40, -40) * s, o + Vector2(q * 12, -26) * s, rock.darkened(0.25), 6.0 * s)
			Ink.disc(c, o + Vector2(q * 25, -196) * s, Vector2(19, 12) * s, rock.darkened(0.42))
		form(c, [o + Vector2(-50, -224) * s, o + Vector2(50, -224) * s, o + Vector2(46, -208) * s, o + Vector2(-46, -208) * s], rock.lightened(0.12), 3, 0.35)
		form(c, [o + Vector2(-9, -212) * s, o + Vector2(9, -212) * s, o + Vector2(20, -160) * s, o + Vector2(-20, -160) * s], rock.lightened(0.08), 3, 0.33)
		round_form(c, [o + Vector2(-24, -142) * s, o + Vector2(0, -148) * s, o + Vector2(24, -142) * s, o + Vector2(0, -136) * s], rock.darkened(0.22), 2.5)
		if i in [0, 2, 3]:
			round_form(c, [o + Vector2(-46, -274) * s, o + Vector2(-52, -300) * s, o + Vector2(-38, -324) * s, o + Vector2(38, -324) * s, o + Vector2(52, -300) * s, o + Vector2(46, -274) * s, o + Vector2(0, -266) * s], Color("b98870"), 3.5, 0.28)
		# Musgo
		Ink.disc(c, o + Vector2(-34, -258) * s, Vector2(17, 8) * s, Color("9ba266"))
	glow(c, Vector2(0, -40), Vector2(1200, 80), Color(0.96, 0.9, 0.7, 0.4))


## Los ojos de coral siguen el combate. De vez en cuando, uno parpadea.
func _eyes(c: Layer) -> void:
	var goal := Vector2(0, -120)
	if game:
		goal = (game.fighters[0].pos + game.fighters[1].pos) * 0.5 + Vector2(0, -110)
	goal -= c.position
	for i in SPOTS.size():
		var s: float = SIZES[i]
		for q: float in [-1.0, 1.0]:
			var at := Vector2(SPOTS[i], -52) + Vector2(q * 25, -195) * s
			var o := Vector2(SPOTS[i], -52)
			if q > 0.0:
				# Con un buen combo se quedan con la boca abierta y las cejas arriba
				if wow > 0.05:
					Ink.disc(c, o + Vector2(0, -134) * s, Vector2(15, 4 + 15 * wow) * s, Color("574c44"))
					for b: float in [-1.0, 1.0]: c.draw_line(o + Vector2(b * 12, -216 - 9 * wow) * s, o + Vector2(b * 40, -218 - 15 * wow) * s, Color("d0c6b0"), 8.0 * s)
				elif nap > 0.5:
					# Se aburren y se duermen
					for z in 3:
						var u := fposmod(clock * 0.008 + z / 3.0 + i * 0.2, 1.0)
						Ink.text_center(c, o + Vector2(50 + 34 * u, -262 - 80 * u) * s, "Z", int(16 + 14 * u), Color(0.35, 0.31, 0.27, sin(u * PI)), 0)
			if nap > 0.5 or (clock + i * 97) % 340 < 12 and wow < 0.05:
				c.draw_line(at + Vector2(-13, 2) * s, at + Vector2(13, 2) * s, Color("8f8570"), 4.0)
				continue
			Ink.disc(c, at, Vector2(15, 9) * s, Color("f3ecd8"))
			var d := goal - at
			var look := Vector2(clampf(d.x / 420.0, -1.0, 1.0) * 8.0, clampf(d.y / 300.0, -1.0, 1.0) * 3.0) * s
			Ink.disc(c, at + look, Vector2(6.0, 7.0) * s, Color("574c44"))


func _land(c: Layer) -> void:
	ground(c, Color("bdb576"), Color("6b6840"))
	# Senda de tierra
	c.draw_colored_polygon(PackedVector2Array([Vector2(-1700, -8), Vector2(1700, -8), Vector2(2200, 74), Vector2(-2200, 74)]), Color("c3ad7e"))
	for i in 40:
		var y := -4.0 + 74.0 * Ink.noise(i * 7)
		Ink.disc(c, Vector2(-1500 + i * 76.0, y), Vector2(9 + 12 * Ink.noise(i), 3 + 2 * Ink.noise(i * 3)), Color("a8926a"))
	for s: float in [-1.0, 1.0]:
		# Uno que se cayó hace siglos marca cada esquina
		var x := s * 1130.0
		round_form(c, [Vector2(x - 170, 0), Vector2(x - 176, -110), Vector2(x - 120, -178), Vector2(x - 40, -250), Vector2(x + 60, -270), Vector2(x + 180, -210), Vector2(x + 220, 0)], Color("a3987f"), 4)
		round_form(c, [Vector2(x - s * 150, -8), Vector2(x - s * 178, -70), Vector2(x - s * 120, -128), Vector2(x - s * 70, -96), Vector2(x - s * 76, -6)], Color("b5aa91"), 4)
		c.draw_polyline(Transform2D(0, Vector2(s * 1130.0, -160)) * Puppet._spiral(Vector2.ZERO, 44.0), Color("857a64"), 7.0)
		c.draw_line(Vector2(x + 30, -262), Vector2(x + 4, -196), Color("857a64"), 5.0)


func _grass(c: Layer) -> void:
	for i in 34:
		var x := -1240.0 + i * 74.0 + 30.0 * Ink.noise(i)
		var y := -32.0 if i % 3 else 96.0
		var h := (26.0 + 18.0 * Ink.noise(i * 5)) * (1.0 if i % 3 else 1.5)
		var lean := sin(clock * 0.035 + x * 0.006) * 9.0
		for k in 4:
			var o := (k - 1.5) * 8.0
			c.draw_line(Vector2(x + o, y), Vector2(x + o * 1.7 + lean, y - h * (1.0 - absf(k - 1.5) * 0.18)), Color("8c8f50") if k % 2 else Color("a5a660"), 4.5)


## El volcán no estaba tan dormido.
func _lava(c: Layer) -> void:
	if party == 0 or party > 260: return
	var u := minf(1.0, party / 14.0) * clampf((260.0 - party) / 60.0, 0.0, 1.0)
	glow(c, Vector2(-340, -400), Vector2(190, 120) * u, Color(1.0, 0.62, 0.34, 0.7))
	for i in 9:
		var t := fposmod(party * 0.018 + i / 9.0, 1.0)
		Ink.disc(c, Vector2(-340 + (Ink.noise(i * 3) - 0.5) * 190 * t, -372 - 230 * t), Vector2(24, 20) * (0.5 + 1.5 * t) * u, Color(0.52, 0.47, 0.44, 0.75 * (1.0 - t)))
	for i in 8:
		var t := fposmod(party * 0.03 + i / 8.0, 1.0)
		var vx := (Ink.noise(i * 7) - 0.5) * 420.0
		Ink.disc(c, Vector2(-340 + vx * t, -380 - 420 * t + 430 * t * t), Vector2(8, 8) * u, Color("f0883e"))


func _on(e: Dictionary) -> void:
	if e.type == "round_end": Sfx.play("quake", 0.7, -9.0)


func _alive() -> void:
	wow = move_toward(wow, 1.0 if thrill > 0.45 or (party > 0 and party < 150) else 0.0, 0.12)
	nap = move_toward(nap, 1.0 if dull > BORED else 0.0, 0.05)
