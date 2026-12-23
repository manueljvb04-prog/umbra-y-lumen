class_name Sorteo
extends RefCounted
## La rueda de Doña Fortuna para elegir luchador o escenario al azar: gira, frena, y donde
## se para la aguja, eso sale. Todas las casillas miden lo mismo y todas pueden tocar. Se
## dibuja sobre el menú (m), que le pasa los botones mientras está en marcha.

const STOP := 190                # frames girando
const HOLD := 62                 # y parada, para ver qué ha salido
const R := 232.0
const AT := Vector2(376, 376)
const STAGE_COL := {"castillo": Color("b8744e"), "catedral": Color("6e5a94"), "muelle": Color("4f7f86"), "ciudad": Color("4a689c"), "ladera": Color("8a8450"), "cementerio": Color("55785f"),
	"circo": Color("a8504c"), "dojo": Color("b0708a"), "teatro": Color("96505e"), "casino": Color("84406e"), "correos": Color("a07a3c"), "cine": Color("5e4c74"), "sala": Color("8f8b80")}

var m: Menu
var what := "fighter"            # o "stage"
var pool: Array = []             # casillas: números de Menu.ROSTER o nombres de escenario
var out := 0                     # la que va a salir
var side := 0                    # qué jugador ha tirado
var t := 0
var from := 0.0
var to := 0.0
var slot := 0
var done := Callable()
var over := false                # ya ha avisado del resultado
var host: Puppet
var ficha: CharacterData


func _init(menu: Menu, what_: String, pool_: Array, side_: int, done_: Callable) -> void:
	m = menu
	what = what_
	pool = pool_
	side = side_
	done = done_
	out = randi() % pool.size()
	var n := float(pool.size())
	# Cae en cualquier punto de su casilla, no siempre en el centro
	from = randf() * TAU
	var goal := -TAU * out / n + randf_range(-0.38, 0.38) * TAU / n
	to = goal + TAU * (ceilf((from - goal) / TAU) + (4.0 if not Acceso.soft() else 1.0))
	if Acceso.still(): t = STOP
	ficha = CharacterData.load_by_key("fortuna")
	host = Puppet.new(m, ficha, 0)
	Sfx.play("shuffle" if not Acceso.still() else "bell")


func result() -> Variant:
	return pool[out]


func stopped() -> bool:
	return t >= STOP


func angle() -> float:
	var u := clampf(float(t) / STOP, 0.0, 1.0)
	return lerpf(from, to, 1.0 - pow(1.0 - u, 3.2))


## Casilla que hay ahora mismo bajo la aguja.
func under() -> int:
	return posmod(roundi(-angle() / TAU * pool.size()), pool.size())


## Un frame. Al terminar avisa una sola vez; la rueda sigue a la vista hasta que la quiten.
func step() -> void:
	t += 1
	if t < STOP:
		var now := under()
		if now != slot: Sfx.play("ui_move", 1.5, -7.0)
		slot = now
	elif t == STOP: _land()
	if stopped() and what == "stage":
		m.preview.still = true
		m.preview.show_place(result())
		m.preview.step()
	if t >= STOP + HOLD and not over:
		over = true
		done.call(result())


func _land() -> void:
	Sfx.play("bell", 1.1)
	Sfx.play("ui_ok", 1.2)


## Un botón: si gira, la para donde iba a caer; si ya ha caído, sigue.
func hurry() -> void:
	if t < STOP:
		t = STOP
		_land()
	elif t > STOP + 8: t = STOP + HOLD


func _name(i: int) -> String:
	return Stage.NAMES[pool[i]] if what == "stage" else m.chars[pool[i]].display_name.capitalize()


func draw() -> void:
	var a := minf(1.0, t / 9.0) if not Acceso.still() else 1.0
	m.draw_rect(Rect2(0, 0, 1280, 720), Color(0.09, 0.055, 0.075, 0.97 * a))
	var at := AT + Vector2(0, 70.0 * pow(1.0 - a, 2.0))
	_wheel(at)
	Ink.text_center(m, Vector2(640, 66), "¿QUIÉN SALDRÁ?" if what == "fighter" and not stopped() else ("¿DÓNDE SERÁ?" if not stopped() else "¡HA SALIDO!"), 44, Ink.PAPER, 15)
	var o := Vector2(948, 604)
	Ink.disc(m, o + Vector2(0, 4), Vector2(130, 17), Color(0, 0, 0, 0.5))
	if not stopped():
		# Fortuna tira de la rueda y espera con los brazos en jarras
		var rest: Dictionary = ficha.anims.idle.keys[0][1]
		var pose := FighterView.at_time({"keys": ficha.anims["5M"].keys}, minf(t, 13.0), rest) if t < 26 else FighterView.mix(ficha.anims.idle.keys[0][1], ficha.anims.idle.keys[1][1], 0.5 - 0.5 * cos(t * 0.14))
		host.draw(pose, host.body_xform(pose, o, -1, 1.6), m.clock)
		# Lo que va pasando bajo la aguja
		Ink.shape(m, PackedVector2Array([Vector2(690, 122), Vector2(1210, 116), Vector2(1204, 184), Vector2(696, 180)]), Color("2b2024"), 6.0)
		m._fit(Vector2(950, 163), _name(under()), 33, 480.0, Color("ffd97a"), Ink.display())
	else:
		var k := clampf((t - STOP) / 9.0, 0.0, 1.0)
		var pop := 1.0 + 0.35 * pow(1.0 - k, 2.0) if not Acceso.still() else 1.0
		if what == "fighter":
			Stage.glow(m, o + Vector2(0, -190), Vector2(330, 330), Color(1.0, 0.86, 0.5, 0.42))
			var key: String = Menu.ROSTER[result()]
			m._figure(m.chars[result()], o, -1, (1.6 if not key in ["toki", "proyec"] else 1.3) * pop, "win", m.tints[side].get(key, 0) if not m.online else 0, m, float(t - STOP))
		else:
			var r := Rect2(o + Vector2(-262, -410), Vector2(524, 294.75))
			m.draw_rect(r.grow(14), Ink.INK)
			m.draw_rect(r.grow(9), Ink.GOLD, false, 4.0)
			m.draw_texture_rect(m.preview.get_texture(), r, false)
		var y := 156.0 if what == "fighter" else 556.0
		m.draw_set_transform(Vector2(950, y), -0.012, Vector2(pop, pop))
		Ink.shape(m, PackedVector2Array([Vector2(-262, -38), Vector2(266, -43), Vector2(260, 28), Vector2(-256, 25)]), Ink.BLOOD, 7.0)
		m._fit(Vector2(0, 7), _name(out).to_upper(), 37, 490.0, Ink.PAPER, Ink.display())
		m.draw_set_transform(Vector2.ZERO)
	Ink.text_center(m, Vector2(640, 702), "Golpe ligero: seguir" if stopped() else "Golpe ligero: pararla ya  ·  Esc: dejarlo", 19, Ink.PAPER.darkened(0.12), 7, Ink.body())


func _color(i: int) -> Color:
	return STAGE_COL[pool[i]] if what == "stage" else _vivid(Menu.FILLS[pool[i]])


## El color de su ficha, subido de tono para que las casillas se distingan girando.
func _vivid(c: Color) -> Color:
	return Color.from_hsv(c.h, minf(0.62, c.s * 1.05), 0.62)


func _wheel(at: Vector2) -> void:
	var n := pool.size()
	var ang := angle()
	Ink.shape(m, PackedVector2Array([at + Vector2(-38, R * 0.7), at + Vector2(38, R * 0.7), at + Vector2(92, R + 66), at + Vector2(-92, R + 66)]), Color("6b3a2c"), 7.0)
	Ink.ellipse(m, at, Vector2(R + 27, R + 27), Color("8a5a2c"), 8.0)
	for i in n:
		var mid := ang + TAU * i / n - PI / 2
		var col := _color(i)
		if stopped(): col = col.lightened(0.3) if i == out else col.darkened(0.5)
		var pts := PackedVector2Array([at])
		for k in 9: pts.append(at + Vector2.from_angle(mid + TAU / n * (k / 8.0 - 0.5)) * R)
		m.draw_colored_polygon(pts, col)
	for i in n:
		var mid := ang + TAU * i / n - PI / 2
		m.draw_line(at, at + Vector2.from_angle(mid - TAU / n / 2.0) * R, Ink.INK, 4.5)
	for i in n:
		var mid := ang + TAU * i / n - PI / 2
		var q := at + Vector2.from_angle(mid) * R * 0.76
		if what == "stage": _place(q, pool[i], 1.0)
		else:
			# Las caras se mantienen derechas, como las cestas de una noria
			Ink.dot(m, q, 37.0, Ink.INK)
			Ink.dot(m, q, 32.5, _vivid(Menu.FILLS[pool[i]]).lightened(0.35))
			var cd := m.chars[pool[i]]
			var z: float = 0.72 * cd.rig.get("face", 0.82)
			m.draw_set_transform_matrix(Transform2D(0.0, Vector2(z, z), 0.0, q + Vector2(0, 0.76 * cd.rig.get("face_y", 6.0))))
			Puppet.new(m, cd, 0).head("happy" if stopped() and i == out else "calm", m.clock)
			m.draw_set_transform_matrix(Transform2D.IDENTITY)
	m.draw_arc(at, R, 0, TAU, 72, Ink.INK, 6.0)
	for i in 26:
		var q := at + Vector2.from_angle(TAU * i / 26.0) * (R + 14)
		Ink.dot(m, q, 6.5, Ink.INK)
		Ink.dot(m, q, 4.5, Color("fff0a8") if (Acceso.tick(m.clock, 8) + i) % 2 == 0 else Color("c8862c"))
	Ink.ellipse(m, at, Vector2(R * 0.2, R * 0.2), Ink.GOLD, 6.0)
	Puppet.suit(m, at, 5, R / 230.0, ang)
	# La aguja se dobla con cada casilla que pasa, cada vez menos
	var speed := (1.0 - clampf(float(t) / STOP, 0.0, 1.0))
	var frac := fposmod(-ang / TAU * n + 0.5, 1.0)
	var bend := (0.34 * speed + 0.1) * maxf(0.0, 1.0 - frac * 2.4) if not stopped() else 0.0
	var tip := Transform2D(bend, at + Vector2(0, -R - 42))
	Ink.shape(m, tip * PackedVector2Array([Vector2(-21, -6), Vector2(21, -6), Vector2(0, 60)]), Color("d0303a"), 6.0)
	Ink.dot(m, tip.origin, 7.0, Ink.GOLD)


## Un dibujo por escenario, dentro de una ficha.
func _place(at: Vector2, id: String, z: float) -> void:
	Ink.dot(m, at, 36.0 * z, Ink.INK)
	Ink.dot(m, at, 31.5 * z, (STAGE_COL[id] as Color).darkened(0.35))
	var x := Transform2D(0.0, Vector2(z, z), 0.0, at)
	var w := Color("fff4dc")
	var P := func(a: Array) -> PackedVector2Array: return x * PackedVector2Array(a)
	match id:
		"castillo":
			m.draw_colored_polygon(P.call([Vector2(-15, 18), Vector2(-15, -10), Vector2(-9, -10), Vector2(-9, -4), Vector2(-3, -4), Vector2(-3, -10), Vector2(3, -10), Vector2(3, -4), Vector2(9, -4), Vector2(9, -10), Vector2(15, -10), Vector2(15, 18)]), w)
			m.draw_colored_polygon(P.call([Vector2(-1, -10), Vector2(-1, -23), Vector2(13, -18), Vector2(1, -14), Vector2(1, -10)]), Color("e8685a"))
			m.draw_colored_polygon(P.call([Vector2(-5, 18), Vector2(-5, 8), Vector2(0, 3), Vector2(5, 8), Vector2(5, 18)]), Color("6a4030"))
		"catedral":
			Ink.dot(m, x * Vector2.ZERO, 19.0 * z, w)
			for k in 8: m.draw_colored_polygon(P.call([Vector2.from_angle(TAU * k / 8.0 + 0.1) * 6.0, Vector2.from_angle(TAU * k / 8.0 + 0.1) * 16.0, Vector2.from_angle(TAU * k / 8.0 + 0.65) * 16.0, Vector2.from_angle(TAU * k / 8.0 + 0.65) * 6.0]), [Color("c0566a"), Color("7a6fc0"), Color("d0a04a"), Color("4f8f9a")][k % 4])
		"muelle":
			m.draw_line(x * Vector2(0, -14), x * Vector2(0, 19), w, 5.0 * z)
			m.draw_arc(x * Vector2(0, -17), 5.0 * z, 0, TAU, 14, w, 3.5 * z)
			m.draw_line(x * Vector2(-10, -6), x * Vector2(10, -6), w, 4.5 * z)
			m.draw_arc(x * Vector2(0, 4), 15.0 * z, 0.15, PI - 0.15, 14, w, 5.0 * z)
		"ciudad":
			for q: Array in [[-17, -4], [-6, -20], [6, -11]]:
				m.draw_rect(Rect2(x * Vector2(q[0], q[1]), Vector2(10, 18 - q[1]) * z), w)
				for k in 3: m.draw_rect(Rect2(x * Vector2(q[0] + 3, q[1] + 4 + k * 7), Vector2(4, 3) * z), Color("4a689c"))
		"ladera":
			m.draw_colored_polygon(P.call([Vector2(-13, 20), Vector2(-14, -12), Vector2(-9, -20), Vector2(9, -20), Vector2(14, -12), Vector2(13, 20)]), w)
			m.draw_line(x * Vector2(-12, -8), x * Vector2(12, -8), Color("6a6440"), 5.0 * z)
			m.draw_line(x * Vector2(0, -8), x * Vector2(0, 6), Color("a8a27a"), 6.0 * z)
			m.draw_line(x * Vector2(-6, 13), x * Vector2(6, 13), Color("6a6440"), 3.5 * z)
		"cementerio":
			m.draw_colored_polygon(P.call([Vector2(-14, 19), Vector2(-14, -8), Vector2(-9, -17), Vector2(0, -21), Vector2(9, -17), Vector2(14, -8), Vector2(14, 19)]), w)
			m.draw_line(x * Vector2(0, -13), x * Vector2(0, 8), Color("3f5c48"), 4.5 * z)
			m.draw_line(x * Vector2(-7, -6), x * Vector2(7, -6), Color("3f5c48"), 4.5 * z)
		"circo":
			m.draw_colored_polygon(P.call([Vector2(0, -20), Vector2(20, -2), Vector2(-20, -2)]), w)
			for k in 4: m.draw_colored_polygon(P.call([Vector2(-20 + k * 10, -2), Vector2(-10 + k * 10, -2), Vector2(-9 + k * 9, 18), Vector2(-18 + k * 9, 18)]), w if k % 2 else Color("e8685a"))
		"dojo":
			for k in 5: Ink.disc(m, x * (Vector2.from_angle(TAU * k / 5.0 - PI / 2) * 11.0), Vector2(8.5, 8.5) * z, Color("ffd2dc"))
			Ink.dot(m, x * Vector2.ZERO, 5.5 * z, Color("e8a04a"))
		"teatro":
			for s: float in [-1.0, 1.0]: m.draw_colored_polygon(P.call([Vector2(s * 20, -17), Vector2(0, -17), Vector2(s * 6, -4), Vector2(s * 14, 5), Vector2(s * 12, 19), Vector2(s * 20, 19)]), Color("e8685a"))
			m.draw_line(x * Vector2(-21, -17), x * Vector2(21, -17), w, 6.0 * z)
			Ink.dot(m, x * Vector2(0, 11), 6.0 * z, w)
		"casino": Ink.text_center(m, x * Vector2(0, 16), "7", int(44 * z), Color("ffd34a"), 5)
		"correos":
			m.draw_colored_polygon(P.call([Vector2(-19, -13), Vector2(19, -13), Vector2(19, 14), Vector2(-19, 14)]), w)
			m.draw_polyline(P.call([Vector2(-18, -12), Vector2(0, 3), Vector2(18, -12)]), Color("8a6a3c"), 3.5 * z)
			Ink.dot(m, x * Vector2(0, 5), 4.5 * z, Color("c03a3a"))
		"cine":
			Ink.dot(m, x * Vector2.ZERO, 20.0 * z, w)
			for k in 5: Ink.dot(m, x * (Vector2.from_angle(TAU * k / 5.0) * 11.5), 4.8 * z, Color("3f3252"))
			Ink.dot(m, x * Vector2.ZERO, 3.0 * z, Color("3f3252"))
		"sala":
			m.draw_colored_polygon(P.call([Vector2(-18, -17), Vector2(18, -17), Vector2(18, 17), Vector2(-18, 17)]), Color("fbf8f0"))
			for k in 4:
				m.draw_line(x * Vector2(-18 + k * 12, -17), x * Vector2(-18 + k * 12, 17), Color("9a968c"), 2.0)
				m.draw_line(x * Vector2(-18, -17 + k * 11.3), x * Vector2(18, -17 + k * 11.3), Color("9a968c"), 2.0)
