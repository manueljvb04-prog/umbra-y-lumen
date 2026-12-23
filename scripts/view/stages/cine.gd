extends Stage
## La Última Sesión: el cine del Proyeccionista. En la pantalla pasan sombras de todos los
## luchadores. Cuando se levanta Umbra ("dark"), la película se quema.

const RED := Color("9a5a5c")
var dark := false
var burn := 0.0


func build() -> void:
	haze = Color("d8c2ac")
	layer(0.9, func(c: Layer) -> void: grad(c, -1900, 700, Color("5a3f45"), Color("9c7a70")))
	layer(0.6, _screen, 2)
	layer(0.55, _curtains, 3)
	layer(0.4, _seats)
	layer(0.4, _crowd, 6)
	layer(0.2, _dust, 2)
	layer(0.0, _floor)
	layer(0.0, _lamps, 4)


func _screen(c: Layer) -> void:
	burn = move_toward(burn, 1.0 if dark else 0.0, 0.02)
	var r := Rect2(-470, -500, 940, 440)
	box(c, r.position.x - 24, r.position.y - 24, r.size.x + 48, r.size.y + 48, Color("4a3238"), 5)
	var white := Color("f6eedb").lerp(Color("4a2f52"), burn)
	c.draw_rect(r, white.darkened(0.05 * Ink.noise(clock / 3) if not Acceso.soft() else 0.025))
	var t := clock % 1080
	if party > 0 and not dark:
		# La película se da por terminada
		var fin := Color("6b5648")
		c.draw_rect(r.grow(-26), fin, false, 5.0)
		c.draw_rect(r.grow(-38), fin, false, 2.0)
		Ink.text_center(c, r.get_center() + Vector2(0, 46), "FIN", 150, Color(fin, minf(1.0, party / 20.0)), 0)
	elif t < 240:
		# Cola de cuenta atrás: 4, 3, 2, 1
		var mid := r.get_center()
		var col := Color("b7a68c").lerp(Color("7a4a86"), burn)
		c.draw_line(Vector2(r.position.x, mid.y), Vector2(r.end.x, mid.y), col, 4.0)
		c.draw_line(Vector2(mid.x, r.position.y), Vector2(mid.x, r.end.y), col, 4.0)
		var fan := PackedVector2Array([mid])
		var u := (t % 60) / 60.0
		for i in 25: fan.append(mid + Vector2.from_angle(-PI / 2 + TAU * u * i / 24.0) * 176.0)
		if u > 0.03: c.draw_colored_polygon(fan, Color(col, 0.4))
		for q: float in [150.0, 182.0]: c.draw_arc(mid, q, 0, TAU, 48, col, 5.0)
		Ink.text_center(c, mid + Vector2(0, 62), str(4 - t / 60), 170, Color("6b5648").lerp(Color("d8a0ff"), burn), 0)
	else:
		_shadows(c, r, (t - 240) / 210, (t - 240) % 210)
	# Rayas y motas de la copia
	for i in 3:
		var x := r.position.x + r.size.x * Ink.noise(Acceso.tick(clock, 5) * 3 + i)
		c.draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(1, 1, 1, 0.35), 2.0)
	if burn > 0.02:
		# Agujeros de celuloide quemado que se van abriendo
		for i in 7:
			var at := r.position + Vector2(r.size.x * (0.08 + 0.84 * Ink.noise(i * 7 + 2)), r.size.y * (0.12 + 0.76 * Ink.noise(i * 5 + 1)))
			var s := burn * (46.0 + 60.0 * Ink.noise(i * 3)) * (1.0 + 0.04 * sin(clock * 0.2 + i))
			var edge: Array = []
			for k in 11: edge.append(at + Vector2.from_angle(TAU * k / 11.0) * s * (0.75 + 0.5 * Ink.noise(k + i * 11)))
			var hole := Ink.smooth(edge, 3)
			Ink.stroke(c, hole, 15.0, Color("d9722e"), true, false)
			Ink.fill(c, hole, Color("1f141c"))


## Sombras chinescas: dos figuras que pelean mientras avanza la escena.
func _shadows(c: Layer, r: Rect2, scene: int, t: int) -> void:
	var ink := Color("a08c78").lerp(Color("1d1024"), burn)
	var floor_ := r.end.y - 34.0
	c.draw_rect(Rect2(r.position.x, floor_, r.size.x, 34), Color(ink, 0.55))
	var beat_ := sin(t * 0.09)
	for s: float in [-1.0, 1.0]:
		var x := s * (170.0 - 60.0 * maxf(0.0, beat_ * s)) + 14.0 * sin(t * 0.03 + scene)
		var hop := -70.0 * maxf(0.0, sin(t * 0.05 + s + scene)) if (scene + int(s)) % 2 == 0 else 0.0
		var hip := Vector2(x, floor_ - 82 + hop)
		var neck := hip + Vector2(-s * 12, -86)
		c.draw_line(hip, neck, ink, 44.0)
		Ink.dot(c, neck, 22.0, ink)
		Ink.dot(c, hip, 22.0, ink)
		Ink.disc(c, neck + Vector2(-s * 4, -40), Vector2(32, 34), ink)
		for k: float in [-1.0, 1.0]:
			c.draw_line(hip, Vector2(x + k * 34 + 10 * beat_, floor_ + hop * 0.7), ink, 20.0)
		var fist := neck + Vector2(-s * (56 + 40 * maxf(0.0, beat_ * s)), 14 - 20 * beat_)
		c.draw_line(neck + Vector2(0, 10), fist, ink, 18.0)
		Ink.dot(c, fist, 14.0, ink)
		match (scene * 2 + int(s > 0)) % 6:
			0: c.draw_line(fist, fist + Vector2(-s * 86, -46), ink, 12.0)
			1:
				for k: float in [-1.0, 1.0]: c.draw_colored_polygon(PackedVector2Array([neck + Vector2(k * 14, -58), neck + Vector2(k * 46, -108), neck + Vector2(k * 34, -48)]), ink)
			2: c.draw_rect(Rect2(neck + Vector2(-20, -112), Vector2(40, 48)), ink)
			3: c.draw_colored_polygon(PackedVector2Array([neck + Vector2(-26, -56), neck + Vector2(4, -124), neck + Vector2(26, -56)]), ink)
			4: c.draw_line(neck + Vector2(s * 20, -54), neck + Vector2(s * 70, -10), ink, 16.0)
			5: Ink.disc(c, neck + Vector2(0, -62), Vector2(50, 10), ink)


func _curtains(c: Layer) -> void:
	c.draw_rect(Rect2(-1700, -1900, 3400, 1360), RED.darkened(0.4))
	for i in range(-8, 8):
		var x := i * 150.0
		round_form(c, [Vector2(x, -640), Vector2(x + 150, -640), Vector2(x + 146, -540), Vector2(x + 75, -498), Vector2(x + 4, -540)], RED.lightened(0.05 * (i % 2)), 3.0, 0.25)
	for s: float in [-1.0, 1.0]:
		for k in 7:
			var x := s * (530.0 + k * 92.0)
			var w := sin(clock * 0.02 + k) * 5.0
			round_form(c, [Vector2(x - 54, -600), Vector2(x + 54, -600), Vector2(x + 50 + w, -300), Vector2(x + 58 + w, 30), Vector2(x - 58 + w, 30), Vector2(x - 50 + w, -300)], RED.darkened(0.08 * (k % 2)), 3.0, 0.22)


func _seats(c: Layer) -> void:
	for r in 2:
		for i in range(-9, 10):
			var x := i * 128.0 + r * 64.0
			var y := -70.0 + r * 30.0
			round_form(c, [Vector2(x - 50, y + 90), Vector2(x - 52, y - 24), Vector2(x - 34, y - 48), Vector2(x + 34, y - 48), Vector2(x + 52, y - 24), Vector2(x + 50, y + 90)], RED.darkened(0.18 - 0.1 * r), 3.0, 0.25)
			Ink.disc(c, Vector2(x, y - 6), Vector2(4, 4), Color("d8b070"))


## Alguna cabeza suelta en la penumbra: nadie más ha venido a la última sesión.
func _crowd(c: Layer) -> void:
	for i: int in [-7, -3, 2, 6]:
		var x := i * 128.0
		var y := -118.0 + sin(clock * 0.03 + i) * 2.0 - (22.0 * thrill + (18.0 if party > 0 else 0.0)) * absf(sin(clock * 0.12 + i))
		Ink.disc(c, Vector2(x, y), Vector2(24, 27), Color("5e3d44"))
		c.draw_rect(Rect2(x - 20, y + 16, 40, 40), Color("5e3d44"))


## El haz del proyector cruza la sala lleno de polvo.
func _dust(c: Layer) -> void:
	var a := 0.16 + 0.03 * Ink.noise(clock / 2)
	var col := Color(1.0, 0.95, 0.78, a).lerp(Color(0.7, 0.45, 1.0, a), burn)
	c.draw_polygon(PackedVector2Array([Vector2(900, -760), Vector2(930, -720), Vector2(-420, -70), Vector2(-420, -480)]), PackedColorArray([col, col, Color(col, 0.0), Color(col, 0.0)]))
	for i in 26:
		var u := fposmod(Ink.noise(i) + clock * 0.0007 * (1.0 + Ink.noise(i + 40)), 1.0)
		var at := Vector2(lerpf(860, -400, u), lerpf(-730, lerpf(-90, -460, Ink.noise(i * 3)), u) + sin(clock * 0.02 + i) * 9.0)
		Ink.dot(c, at, 1.5 + 2.0 * Ink.noise(i + 9), Color(1, 0.98, 0.86, 0.5))


func _floor(c: Layer) -> void:
	ground(c, Color("8d5c5a"), Color("5c3a40"))
	tiles(c, 150, Color(0, 0, 0, 0), Color(0.86, 0.66, 0.42, 0.16), func(i: int, r: int) -> bool: return posmod(i + r, 2) == 0)
	# Pasillo central y tira de película por el borde de la alfombra
	for y: float in [-30.0, 128.0]:
		c.draw_line(Vector2(-2200, y), Vector2(2200, y), Color("3a262c"), 13.0 + y * 0.04)
		for i in range(-40, 41): c.draw_rect(Rect2(px(i * 40.0, y) - 7, y - 3.5, 14, 7), Color("d8bd90"))
	for s: float in [-1.0, 1.0]:
		var x := s * 1130.0
		box(c, x - 120, -1700, 240, 1706, Color("6b474c"), 4, 0.3)
		for k in 7:
			box(c, x - 74, -250 - k * 230, 148, 180, Color("8d6a5c"), 4, 0.3)
			Ink.disc(c, Vector2(x, -160 - k * 230), Vector2(46, 46), Color("caa877"))
			for h in 5: Ink.disc(c, Vector2(x, -160 - k * 230) + Vector2.from_angle(TAU * h / 5.0) * 27.0, Vector2(10, 10), Color("6b474c"))


func _lamps(c: Layer) -> void:
	for i in range(-7, 8):
		var at := Vector2(i * 150.0, 100)
		var on := 1.0 if (clock / 10 + i) % 4 != 0 else 0.45
		var col := Color(1.0, 0.82, 0.5, 0.34 * on).lerp(Color(0.7, 0.4, 1.0, 0.36 * on), burn)
		glow(c, at, Vector2(60, 44), col)
		Ink.disc(c, at, Vector2(9, 7), Color("fff0c4").lerp(Color("d8a8ff"), burn))


func _on(e: Dictionary) -> void:
	if (e.type == "hit" and (e.combo >= 4 or e.level >= 4) and bits.size() < 50) or e.type == "super_flash":
		# A alguien se le caen las palomitas del susto
		var x: float = [-896.0, -384.0, 256.0, 768.0][randi() % 4]
		for i in 9: toss({"kind": "corn", "pos": Vector2(x + randf_range(-16, 16), -130), "vel": Vector2(randf_range(-4, 4), randf_range(-10, -5)), "grav": 0.34, "life": 74, "size": randf_range(5, 7), "col": [Color("fbf0cc"), Color("f2d98a")][i % 2], "floor": -30.0})


func _alive() -> void:
	heckle(-130.0)
