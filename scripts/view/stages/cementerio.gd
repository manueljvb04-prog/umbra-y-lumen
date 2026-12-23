extends Stage
## Camposanto Danzante: la casa de Osario. Los muertos del fondo bailan al compás.

const TOMB := Color("99a493")
const BONE := Color("ebebd0")
const LINE := Color("4b5c50")
var pop := 0.0                   # 0 a 1: la cabeza en el aire
var still_at := 0.0
const FEET := -66.0              # bailan sobre un túmulo, para asomar por encima de la verja


func build() -> void:
	haze = Color("b7c6ab")
	layer(0.97, func(c: Layer) -> void:
		grad(c, -1900, -540, Color("16231f"), Color("38524a"))
		grad(c, -540, -110, Color("38524a"), Color("b3c4a4"))
		grad(c, -110, 700, Color("b3c4a4"), Color("b3c4a4"))
		for i in 40:
			Ink.dot(c, Vector2(Ink.noise(i) * 2200 - 1100, -1300 + Ink.noise(i + 70) * 900), 1.0 + Ink.noise(i + 20) * 1.6, Color(0.92, 1.0, 0.86, 0.65)))
	layer(0.95, func(c: Layer) -> void:
		var at := Vector2(-280, -290)
		glow(c, at, Vector2(400, 400), Color(0.88, 1.0, 0.76, 0.6))
		Ink.disc(c, at, Vector2(100, 100), Color("eef3d2"))
		for q: Array in [[-34, -30, 22], [36, 16, 30], [-10, 50, 16]]:
			Ink.disc(c, at + Vector2(q[0], q[1]), Vector2(q[2], q[2] * 0.9), Color("d7dfb9")))
	layer(0.9, func(c: Layer) -> void:
		for q: Array in [[-700, -300, 1.5], [100, -430, 1.2], [800, -330, 1.7]]:
			cloud(c, Vector2(q[0], q[1]), q[2], Color(0.55, 0.68, 0.58, 0.42)), 0, 0.16, 1300.0)
	layer(0.8, _chapel)
	layer(0.6, _trees)
	layer(0.36, _tombs)
	layer(0.36, _dancers, 2)
	layer(0.3, func(c: Layer) -> void:
		for i in 7:
			glow(c, Vector2(-1500 + i * 500, -54 - 24 * (i % 2)), Vector2(400, 60), Color(0.84, 0.93, 0.78, 0.6)), 0, -0.4, 700.0)
	layer(0.0, _near)
	layer(0.0, _wisps, 3)


func _chapel(c: Layer) -> void:
	ridge(c, -130, 90, 240, 8, Color("7f9682"))
	var col := Color("6f8675")
	box(c, 380, -300, 190, 500, col, 0)
	form(c, [Vector2(362, -298), Vector2(475, -396), Vector2(588, -298)], col.darkened(0.14), 0)
	box(c, 560, -400, 70, 600, col.darkened(0.05), 0)
	form(c, [Vector2(550, -398), Vector2(595, -520), Vector2(640, -398)], col.darkened(0.16), 0)
	c.draw_line(Vector2(595, -516), Vector2(595, -558), col.darkened(0.2), 6.0)
	c.draw_line(Vector2(580, -542), Vector2(610, -542), col.darkened(0.2), 6.0)
	Ink.disc(c, Vector2(475, -264), Vector2(20, 20), Color("e9f0b0"))
	c.draw_rect(Rect2(584, -370, 22, 36), Color("e9f0b0"))
	glow(c, Vector2(0, -90), Vector2(1500, 150), Color(0.78, 0.88, 0.72, 0.5))


func _branch(c: Layer, a: Vector2, ang: float, L: float, w: float, seed_: int, col: Color) -> void:
	var b := a + Vector2.from_angle(ang) * L
	var m := a.lerp(b, 0.5) + Vector2.from_angle(ang + PI / 2) * L * 0.16 * (Ink.noise(seed_) - 0.5) * 2.0
	Ink.brush(c, PackedVector2Array([a, m, b]), w, col)
	if w < 5.0:
		return
	_branch(c, b, ang - 0.35 - 0.45 * Ink.noise(seed_ + 1), L * 0.72, w * 0.62, seed_ * 2 + 3, col)
	_branch(c, b, ang + 0.3 + 0.5 * Ink.noise(seed_ + 2), L * 0.68, w * 0.58, seed_ * 2 + 5, col)


func _trees(c: Layer) -> void:
	ridge(c, -66, 60, 200, 3, Color("8ea389"))
	for q: Array in [[-690, 150, 4], [-90, 118, 11], [330, 160, 21], [790, 140, 33]]:
		_branch(c, Vector2(q[0], -40), -PI / 2 + 0.12 * (Ink.noise(q[2]) - 0.5), q[1], 34.0, q[2], Color("667d6c"))
	glow(c, Vector2(0, -40), Vector2(1400, 110), Color(0.82, 0.92, 0.76, 0.5))


func _stone(c: Layer, x: float, kind: int, s: float) -> void:
	var o := Vector2(x, -22)
	var col := TOMB.lightened(0.05 * (kind % 3))
	match kind % 3:
		0:
			var pts: Array = [o + Vector2(-44, 10) * s, o + Vector2(-44, -90) * s]
			for i in 9: pts.append(o + Vector2(-cos(i * PI / 8) * 44, -90 - sin(i * PI / 8) * 40) * s)
			pts.append(o + Vector2(44, 10) * s)
			form(c, pts, col, 3)
			Ink.text_center(c, o + Vector2(0, -74) * s, "D.E.P.", int(22 * s), col.darkened(0.35), 0)
			c.draw_line(o + Vector2(-24, -54) * s, o + Vector2(24, -54) * s, col.darkened(0.28), 4.0)
		1:
			form(c, [o + Vector2(-13, 10) * s, o + Vector2(-13, -84) * s, o + Vector2(-46, -84) * s, o + Vector2(-46, -110) * s, o + Vector2(-13, -110) * s, o + Vector2(-13, -148) * s, o + Vector2(13, -148) * s, o + Vector2(13, -110) * s, o + Vector2(46, -110) * s, o + Vector2(46, -84) * s, o + Vector2(13, -84) * s, o + Vector2(13, 10) * s], col, 3)
		2:
			form(c, [o + Vector2(-34, 10) * s, o + Vector2(-26, -130) * s, o + Vector2(0, -164) * s, o + Vector2(26, -130) * s, o + Vector2(34, 10) * s], col, 3)
			c.draw_line(o + Vector2(-26, -122) * s, o + Vector2(26, -122) * s, col.darkened(0.25), 4.0)
	Ink.disc(c, o + Vector2(-30, 6) * s, Vector2(24, 10) * s, Color("8a9a6c"))


func _tombs(c: Layer) -> void:
	grad(c, -50, 700, Color("a3b293"), Color("7d8d74"))
	var xs := [-960, -790, -610, -300, -110, 110, 310, 640, 800, 980]
	for x: float in [-705.0, -455.0, -205.0, 0.0, 210.0, 475.0, 720.0]:
		Ink.disc(c, Vector2(x, -34), Vector2(86, 32), Color("8f9f7e"))
		Ink.disc(c, Vector2(x, -38), Vector2(74, 25), Color("a0b08d"))
	for i in xs.size():
		_stone(c, xs[i], i, 0.85 + 0.3 * Ink.noise(i * 3))


## Cartoon mudo: rodillas, codos y calaveras al ritmo de la orquesta.
func _dancers(c: Layer) -> void:
	# Si nadie pelea, la orquesta toca y ellos ni se mueven
	still_at = still_at if dull > BORED else beat()
	var t := still_at * PI
	for i in 7:
		var x: float = [-705, -455, -205, 0, 210, 475, 720][i]
		var lead := 1.0 if i % 2 else -1.0
		var hop := absf(sin(t * 0.5 + (0.0 if i % 2 else PI * 0.5)))
		var sway := sin(t * 0.5) * lead
		var o := Vector2(x + sway * 12, FEET - 4 - hop * 18)
		var hip := o + Vector2(0, -56)
		var neck := hip + Vector2(sway * 10, -54)
		for q: float in [-1.0, 1.0]:
			var foot := Vector2(x + q * 17 + sway * 4, FEET - maxf(0.0, q * sway) * 26)
			var knee := hip.lerp(foot, 0.5) + Vector2(q * 13, -3)
			_bones(c, [hip + Vector2(q * 5, 0), knee, foot])
			var up := q * sway
			var elbow := neck + Vector2(q * 30, 10 - up * 14)
			_bones(c, [neck + Vector2(0, 5), elbow, elbow + Vector2(q * 8, -30 if up > 0 else 26)])
		_bones(c, [neck, hip])
		for k in 3:
			var y := neck.lerp(hip, 0.2 + k * 0.22)
			c.draw_line(y + Vector2(-17 + k * 3, 0), y + Vector2(17 - k * 3, 0), LINE, 8.0)
			c.draw_line(y + Vector2(-16 + k * 3, 0), y + Vector2(16 - k * 3, 0), BONE, 4.0)
		# Un golpe fuerte les hace perder la cabeza; la recogen al vuelo
		var head := neck + Vector2(sway * 5 + sin(pop * PI) * 14 * lead, -24 - sin(pop * PI) * (46 + 26 * Ink.noise(i)))
		if party > 0 and party < 215 and i in [1, 3, 5]:
			# Jurado de ultratumba
			var card := neck + Vector2(0, -112 - 6 * sin(clock * 0.1 + i))
			c.draw_line(neck, card, LINE, 7.0)
			box(c, card.x - 25, card.y - 32, 50, 46, Color("f4f0da"), 4, 0.6)
			Ink.text_center(c, card + Vector2(0, 6), ["9", "10", "7"][i / 2], 34, Color("4b5c50"), 0)
		Ink.disc(c, head, Vector2(23, 21), LINE)
		Ink.disc(c, head + Vector2(0, 16), Vector2(14, 10 + hop * 3), LINE)
		Ink.disc(c, head + Vector2(0, 16), Vector2(11, 7 + hop * 3), BONE)
		Ink.disc(c, head, Vector2(20, 18), BONE)
		for q: float in [-1.0, 1.0]: Ink.disc(c, head + Vector2(q * 8 + sway * 2, 0), Vector2(5, 6.5), LINE.darkened(0.3))
		if i in [1, 4]:
			# Bombín y pajarita
			c.draw_line(head + Vector2(-25, -15), head + Vector2(25, -15), LINE.darkened(0.2), 7.0)
			Ink.disc(c, head + Vector2(0, -22), Vector2(17, 13), LINE.darkened(0.2))


func _bones(c: Layer, p: Array) -> void:
	var pts := PackedVector2Array(p)
	Ink.brush(c, pts, 10.0, LINE)
	Ink.brush(c, pts, 5.5, BONE)


func _near(c: Layer) -> void:
	# Verja de hierro
	var iron := Color("5d7064")
	for i in range(-34, 35):
		var x := i * 38.0
		c.draw_line(Vector2(x, -34), Vector2(x, -78), iron, 5.0)
		c.draw_colored_polygon(PackedVector2Array([Vector2(x - 7, -76), Vector2(x, -94), Vector2(x + 7, -76)]), iron)
	for y: float in [-68.0, -44.0]: c.draw_line(Vector2(-1400, y), Vector2(1400, y), iron, 6.0)
	ground(c, Color("a9ac8b"), Color("4f5642"))
	# Losas entre la hierba
	for i in 15:
		var x := -1330.0 + i * 190.0
		var y := 14.0 + 34.0 * float(i % 2)
		round_form(c, [Vector2(x - 74, y), Vector2(x - 52, y - 15), Vector2(x + 50, y - 16), Vector2(x + 76, y - 2), Vector2(x + 56, y + 15), Vector2(x - 54, y + 16)], Color("b3b59a"), 3, 0.25)
	for i in 30:
		var x := -1280.0 + i * 88.0
		for k in 3: c.draw_line(Vector2(x + k * 7, -32), Vector2(x + k * 11 - 5, -50 - 9 * Ink.noise(i + k)), Color("7f8c60"), 4.0)
	for s: float in [-1.0, 1.0]:
		var x := s * 1120.0
		box(c, x - 130, -520, 260, 530, TOMB.darkened(0.12), 4)
		box(c, x - 156, -548, 312, 40, TOMB, 4)
		box(c, x - 156, -40, 312, 48, TOMB.darkened(0.04), 4)
		for r in 7:
			c.draw_line(Vector2(x - 130, -90 - r * 64), Vector2(x + 130, -90 - r * 64), TOMB.darkened(0.3), 3.0)
		# Calavera tallada
		var o := Vector2(x - s * 62, -330)
		Ink.disc(c, o, Vector2(44, 42), TOMB.darkened(0.3))
		Ink.disc(c, o + Vector2(0, -2), Vector2(39, 37), TOMB.lightened(0.18))
		box(c, o.x - 19, o.y + 24, 38, 24, TOMB.lightened(0.18), 3)
		for q: float in [-1.0, 1.0]: Ink.disc(c, o + Vector2(q * 15, 0), Vector2(10, 13), TOMB.darkened(0.5))
		round_form(c, [Vector2(x - 90, -548), Vector2(x - 60, -640), Vector2(x, -676), Vector2(x + 60, -640), Vector2(x + 90, -548)], TOMB.darkened(0.06), 4)


func _wisps(c: Layer) -> void:
	for i in 7:
		var t := clock * 0.012 + i * 2.3
		var at := Vector2(-820 + i * 270 + sin(t) * 60, -150 - 60 * absf(sin(t * 1.4)))
		glow(c, at, Vector2(44, 44), Color(0.72, 1.0, 0.58, 0.45))
		Ink.disc(c, at, Vector2(4.5, 7 + sin(clock * 0.3 + i) * 1.5), Color("efffd4"))


func _on(e: Dictionary) -> void:
	if e.type == "hit" and (e.level >= 4 or e.ko) and pop == 0.0:
		pop = 0.01
		Sfx.play("bones", 1.4, -12.0)


func _alive() -> void:
	if pop > 0.0:
		pop += 0.03
		if pop >= 1.0: pop = 0.0
