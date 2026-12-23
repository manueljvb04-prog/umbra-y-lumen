extends Stage
## Catedral Rota: la casa de Morvane. Arcos góticos en ruinas bajo una luna enorme.

const STONE := Color("85789b")
var snuffed := -999              # cuándo se apagaron las velas


func build() -> void:
	haze = Color("b3a6c4")
	layer(0.97, func(c: Layer) -> void:
		grad(c, -1900, -520, Color("1c1830"), Color("40355c"))
		grad(c, -520, -100, Color("40355c"), Color("a18fb5"))
		grad(c, -100, 700, Color("a18fb5"), Color("a18fb5"))
		for i in 60:
			Ink.dot(c, Vector2(Ink.noise(i) * 2200 - 1100, -1300 + Ink.noise(i + 90) * 1000), 1.2 + Ink.noise(i + 40) * 1.8, Color(0.95, 0.9, 1.0, 0.7)))
	layer(0.95, _moon)
	layer(0.9, func(c: Layer) -> void:
		for q: Array in [[-800, -330, 1.6], [0, -240, 1.2], [700, -380, 1.7]]:
			cloud(c, Vector2(q[0], q[1]), q[2], Color(0.55, 0.47, 0.66, 0.4)), 0, -0.1, 1300.0)
	layer(0.8, _spires)
	layer(0.5, _arches)
	layer(0.5, _rose, 6)
	layer(0.38, _bats, 2)
	layer(0.0, _near)
	layer(0.0, _candles, 4)


func _moon(c: Layer) -> void:
	var at := Vector2(265, -268)
	glow(c, at, Vector2(430, 430), Color(0.86, 0.8, 0.95, 0.6))
	Ink.disc(c, at, Vector2(124, 124), Color("e9e1d6"))
	for q: Array in [[-42, -34, 25], [36, 18, 33], [-16, 55, 18], [54, -52, 15], [-70, 22, 13]]:
		Ink.disc(c, at + Vector2(q[0], q[1]), Vector2(q[2], q[2] * 0.92), Color("d3c9c4"))


func _spires(c: Layer) -> void:
	var col := Color("7c6d95")
	for q: Array in [[-760, 60, -300], [-640, 90, -390], [-520, 50, -270], [-180, 60, -260], [470, 70, -310], [600, 96, -420], [730, 56, -290]]:
		var x: float = q[0]
		var w: float = q[1]
		var top: float = q[2]
		form(c, [Vector2(x - w / 2, 700), Vector2(x - w / 2, top + 90), Vector2(x, top), Vector2(x + w / 2, top + 90), Vector2(x + w / 2, 700)], col, 0)
	ridge(c, -90, 60, 120, 5, col)
	glow(c, Vector2(0, -100), Vector2(1500, 150), Color(0.75, 0.68, 0.85, 0.5))


func _arch(c: Layer, x: float, w: float, top: float, col: Color, broken: bool) -> void:
	# Arco apuntado: dos curvas que se encuentran arriba
	var spring := top + w * 0.95
	for s: float in [-1.0, 1.0]:
		var pts := PackedVector2Array()
		for i in 12:
			var u := i / 11.0
			if broken and s > 0 and u > 0.45:
				break
			pts.append(Vector2(x + s * w * 0.5 * (1.0 - u * u), spring - w * 0.95 * sin(u * PI * 0.5)))
		c.draw_polyline(pts, col.darkened(0.22), 40.0)
		c.draw_polyline(pts, col, 30.0)


func _arches(c: Layer) -> void:
	var col := Color("6e6187")
	for i in range(-4, 5):
		var x := i * 300.0
		if i != 0:
			var top := -560.0 if i % 2 else -520.0
			_arch(c, x, 300, top, col, i in [-3, 2])
		var px_ := x + 150.0
		var h := -300.0 if i in [2, -4] else -640.0
		box(c, px_ - 26, h if h > -400 else -292.0, 52, 1000, col, 0)
		c.draw_rect(Rect2(px_ - 26, h if h > -400 else -292.0, 14, 1000), col.darkened(0.16))
		box(c, px_ - 36, -300 if h < -400 else h, 72, 20, col.lightened(0.1), 0)
	# Muro del fondo con sus ventanales vacíos
	glow(c, Vector2(0, -70), Vector2(1400, 220), Color(0.84, 0.78, 0.92, 0.72))


## Rosetón: vidrios que laten con la luna detrás.
func _rose(c: Layer) -> void:
	var at := Vector2(0, -306)
	var col := Color("6e6187")
	c.draw_line(at + Vector2(0, 100), Vector2(0, 100), col, 26.0)
	var glass := [Color("a5566a"), Color("7a6fc0"), Color("c09a5a"), Color("5f8f9a")]
	for i in 12:
		if i in [3, 4]:
			continue      # la parte rota
		var a := TAU * i / 12.0
		var pulse := minf(1.0, 0.62 + 0.14 * sin(clock * 0.03 + i * 1.7) + 0.3 * thrill)
		c.draw_colored_polygon(PackedVector2Array([at + Vector2.from_angle(a + 0.04) * 34, at + Vector2.from_angle(a + 0.04) * 100, at + Vector2.from_angle(a + 0.26) * 106, at + Vector2.from_angle(a + 0.48) * 100, at + Vector2.from_angle(a + 0.48) * 34]), Color(glass[i % 4], pulse))
		c.draw_line(at + Vector2.from_angle(a) * 30, at + Vector2.from_angle(a) * 112, col, 9.0)
	c.draw_arc(at, 30, 0, TAU, 24, col, 9.0)
	c.draw_arc(at, 114, TAU * 0.42, TAU * 1.24, 44, col.darkened(0.2), 30.0)
	c.draw_arc(at, 114, TAU * 0.42, TAU * 1.24, 44, col, 21.0)


func _bats(c: Layer) -> void:
	for i in 6:
		var t := clock * 0.011 + i * 1.9
		var at := Vector2(sin(t) * 620.0 + i * 40 - 100, -400 + sin(t * 2.3 + i) * 70)
		var f := sin(clock * 0.45 + i * 2.0) * 9.0
		for s: float in [-1.0, 1.0]:
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -6), at + Vector2(s * 12, -7 - f), at + Vector2(s * 26, -f * 0.6), at + Vector2(0, 7)]), Color("41355a"))


func _near(c: Layer) -> void:
	# Escombros y bancos volcados
	for i in 16:
		var x := -1240.0 + i * 165.0 + 70.0 * Ink.noise(i * 3)
		var s := 26.0 + 34.0 * Ink.noise(i * 5 + 1)
		round_form(c, [Vector2(x - s, -26), Vector2(x - s * 0.8, -26 - s * 0.7), Vector2(x, -26 - s * 1.1), Vector2(x + s * 0.8, -26 - s * 0.6), Vector2(x + s * 1.1, -26)], STONE.lightened(0.06 * (i % 3)), 3)
	for x: float in [-520.0, 420.0]:
		form(c, [Vector2(x - 100, -30), Vector2(x - 92, -104), Vector2(x - 80, -104), Vector2(x - 78, -66), Vector2(x + 82, -66), Vector2(x + 88, -30), Vector2(x + 76, -30), Vector2(x + 72, -50), Vector2(x - 78, -50), Vector2(x - 86, -30)], Color("7a6474"), 3)
	ground(c, Color("a597b8"), Color("5b4f72"))
	tiles(c, 120, Color(0.25, 0.2, 0.35, 0.3), Color(0.22, 0.16, 0.34, 0.32), func(i: int, r: int) -> bool: return posmod(i + r, 2) == 0)
	# Grietas
	for i in 7:
		var x := -900.0 + i * 300.0
		var p := PackedVector2Array([Vector2(x, -30)])
		for k in 5: p.append(p[-1] + Vector2(34.0 * (Ink.noise(i * 11 + k) - 0.4), 24))
		c.draw_polyline(p, Color("3d3354"), 4.0)
	# Pilares rotos y gárgolas en las esquinas
	for s: float in [-1.0, 1.0]:
		var x := s * 1120.0
		box(c, x - 130, -1700, 260, 1700, STONE.darkened(0.12), 4)
		for k in 4:
			c.draw_line(Vector2(x - 96 + k * 64, -1700), Vector2(x - 96 + k * 64, -60), STONE.darkened(0.3), 5.0)
		box(c, x - 156, -62, 312, 60, STONE.darkened(0.04), 4)
		var g := Vector2(x - s * 140, -372)
		round_form(c, [g + Vector2(s * 40, 40), g + Vector2(s * 30, -26), g + Vector2(0, -44), g + Vector2(-s * 36, -26), g + Vector2(-s * 60, 0), g + Vector2(-s * 30, 14), g + Vector2(-s * 10, 44)], Color("655879"), 4)
		form(c, [g + Vector2(s * 6, -40), g + Vector2(s * 22, -84), g + Vector2(s * 34, -30)], Color("655879"), 4)
		Ink.dot(c, g + Vector2(-s * 22, -16), 6, Color("e0707a"))


func _candles(c: Layer) -> void:
	for i in 4:
		var x: float = [-800, -290, 180, 760][i]
		c.draw_line(Vector2(x, -30), Vector2(x, -150), Color("4e4266"), 8.0)
		c.draw_line(Vector2(x - 38, -140), Vector2(x + 38, -140), Color("4e4266"), 7.0)
		var lit := clampf((clock - snuffed - i * 9) / 16.0, 0.0, 1.0)      # se encienden de una en una
		glow(c, Vector2(x, -180), Vector2(120, 120), Color(1.0, 0.72, 0.5, (0.42 + 0.05 * sin(clock * 0.3 + i)) * lit))
		for k in 3:
			var at := Vector2(x - 34 + k * 34, -142)
			c.draw_line(at, at + Vector2(0, -24), Color("d9cdbd"), 10.0)
			var f := sin(clock * 0.35 + i * 2.0 + k) * 2.5
			if lit < 0.05: continue
			Ink.disc(c, at + Vector2(f * 0.5 - jolt * 5.0, -34), Vector2(5, (10 + f) * lit), Color("f3a860"))
			Ink.disc(c, at + Vector2(f * 0.4 - jolt * 4.0, -31), Vector2(2.6, 6 * lit), Color("fff2c4"))


func _on(e: Dictionary) -> void:
	if e.type == "super_flash" or (e.type == "hit" and e.ko):
		# La corriente apaga las velas: humo, y vuelven a prender solas
		snuffed = clock + 70
		for i in 4:
			for k in 3: toss({"kind": "puff", "pos": Vector2([-800, -290, 180, 760][i] - 34 + k * 34, -178), "vel": Vector2(randf_range(-0.3, 0.3), -1.3), "grav": 0.0, "life": 60, "size": 9.0, "col": Color(0.9, 0.86, 0.95, 0.4), "spin": 0.0})
	if (e.type == "hit" and e.level >= 4 and bits.size() < 24) or e.type == "super_flash":
		for i in 6: toss({"kind": "bat", "pos": Vector2(e.pos.x + randf_range(-260, 260), randf_range(-400, -300)), "vel": Vector2(randf_range(-7, 7), randf_range(-5, -1)), "grav": -0.04, "life": 90, "size": randf_range(14, 24), "col": Color("41355a"), "spin": 0.0})


func _alive() -> void:
	# La campana de la torre dobla por quien ha caído
	if party in [20, 80, 140]: Sfx.play("bell", 0.42, -9.0)
