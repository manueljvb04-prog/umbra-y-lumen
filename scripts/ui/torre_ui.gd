class_name TorreUi
extends RefCounted
## Las pantallas de la Torre infinita: entrada, subida, cartas, catálogo y caída. Dibuja
## sobre el menú (m) y le pide a él las figuras, las listas y los avisos.

const H := 158.0                 # alto de cada piso
const LEFT := 430.0
const RIGHT := 850.0
const CLIMB := 70                # frames que tarda el ascensor
const SCREENS := ["tower", "tower_map", "tower_pick", "tower_visit", "tower_end", "tower_book"]


static func items(m: Menu) -> Array:
	match m.screen:
		"tower": return (["SEGUIR: PISO %d" % m.tower_kept.floor_] if m.tower_kept else []) + ["NUEVA SUBIDA", "MEJORAS VISTAS", "VOLVER"]
		"tower_end": return ["OTRA SUBIDA", "CAMBIAR PERSONAJE"] + (["VER LA CAÍDA"] if m.last_tape else []) + ["GUARDAR PORTADA", "MENÚ PRINCIPAL"]
		"tower_pause": return ["CONTINUAR", "MOVIMIENTOS", "AJUSTES", "¿SEGURO? PULSA OTRA VEZ" if m.sure else "RENDIRSE"]
	return []


## Devuelve true si se ha encargado de la pulsación.
static func input(m: Menu, any: int, yes: bool, no: bool) -> bool:
	var t := m.tower
	match m.screen:
		"tower_map":
			if m.page_age < 14: return true
			if yes and m.page_age < CLIMB and m.climbing:
				m.page_age = CLIMB
				return true
			if yes:
				Sfx.play("ui_ok")
				m.chosen.emit("tower_go", null)
			elif no: m.chosen.emit("title", null)
			return true
		"tower_book":
			if yes or no: m.open("tower")
			return true
		"tower_pick":
			if m.page_age < 20: return true
			var side := int(bool(any & Controls.RIGHT)) - int(bool(any & Controls.LEFT))
			var n := t.offers.size()
			if side != 0 and m.index < n:
				m.index = posmod(m.index + side, n)
				Sfx.play("card", 1.1)
			elif any & Controls.DOWN and m.index < n:
				m.page = m.index
				m.index = n
				Sfx.play("ui_move")
			elif any & Controls.UP and m.index == n:
				m.index = m.page
				Sfx.play("ui_move")
			elif any & Controls.DASH:
				if t.reroll():
					m.page_age = 0
					m.index = mini(m.index, n - 1)
					Sfx.play("shuffle")
					t.save()
				else: Sfx.play("ui_move", 0.6)
			elif yes:
				if m.index >= n:
					t.snack()
					Sfx.play("zap_petal")
				else:
					Sfx.play({0: "card", 1: "bell", 2: "jackpot"}[Torre.PERKS[t.offers[m.index]].r])
					t.take(m.index)
				t.save()
				if t.perks.size() >= 10: Trofeos.award("maleta")
				if not t.visit.is_empty():
					m.open("tower_visit")
					Sfx.play("bell", 1.25, -5.0)
				else: _lift(m)
			return true
		"tower_visit":
			if m.page_age < 24: return true
			var list := Rellano.options(t)
			var step := int(bool(any & Controls.DOWN)) - int(bool(any & Controls.UP))
			if step != 0:
				m.index = posmod(m.index + step, list.size())
				Sfx.play("ui_move")
			elif no: m.chosen.emit("title", null)
			elif yes:
				if t.visit.said != "":
					Rellano.choose(t, 0)
					t.save()
					_lift(m)
				elif Rellano.choose(t, m.index):
					t.save()
					if t.perks.size() >= 10: Trofeos.award("maleta")
					m.index = 0
					m.page_age = 0
					Sfx.play("bell" if t.visit.good else "cannon", 1.0 if t.visit.good else 1.3, -3.0)
				else: Sfx.play("ui_move", 0.6)
			return true
		"tower_end":
			if m.page_age < 16: return true
	return false


static func _lift(m: Menu) -> void:
	m.open("tower_map")
	m.climbing = true
	Sfx.play("projector", 0.7, -5.0)


static func choose(m: Menu) -> void:
	match m.items()[m.index]:
		"NUEVA SUBIDA": m.chosen.emit("mode", "tower")
		"MEJORAS VISTAS": m.open("tower_book")
		"VOLVER": m.open("title")
		"OTRA SUBIDA": m.chosen.emit("tower_new", m.tower.who)
		"CAMBIAR PERSONAJE": m.chosen.emit("mode", "tower")
		"VER LA CAÍDA": m.chosen.emit("replay", m.last_tape)
		"GUARDAR PORTADA": m.save_cover()
		"MENÚ PRINCIPAL": m.chosen.emit("title", null)
		"CONTINUAR": m.chosen.emit("resume", null)
		"MOVIMIENTOS": m.open("moves")
		"AJUSTES": m._open_settings()
		"RENDIRSE":
			m.sure = true
			Sfx.play("ui_move", 0.7)
		"¿SEGURO? PULSA OTRA VEZ": m.chosen.emit("tower_quit", null)
		_: m.chosen.emit("tower_resume", null)


static func draw(m: Menu) -> void:
	match m.screen:
		"tower": _home(m)
		"tower_map": _map(m)
		"tower_pick": _pick(m)
		"tower_visit": _visit(m)
		"tower_book": _book(m)
		"tower_end": _end(m)
		"tower_pause": m._panel_list("PISO %d" % m.tower.floor_, 760)


static func _sky(m: Menu, high: float) -> void:
	# Cuanto más alto, más de noche
	var u := clampf(high / 20.0, 0.0, 1.0)
	m.draw_rect(Rect2(0, 0, 1280, 720), Color("3a2a3c").lerp(Color("12101f"), u))
	m.draw_rect(Rect2(0, 420, 1280, 300), Color(Color("7a4a3a").lerp(Color("241c38"), u), 0.5))
	for i in 46: Ink.dot(m, Vector2(1280 * Ink.noise(i * 5), 620 * Ink.noise(i * 7 + 3)), 1.0 + 1.6 * Ink.noise(i), Color(1, 0.95, 0.8, (0.25 + 0.75 * u) * (0.4 + 0.6 * Ink.noise(i * 3))))
	Ink.disc(m, Vector2(1130, 116), Vector2(52, 52), Color("f3e3b4"))
	Ink.disc(m, Vector2(1112, 106), Vector2(44, 44), Color("3a2a3c").lerp(Color("12101f"), u))


## Un trozo de torre. "at" es el piso (con decimales) que queda a la altura de la vista.
static func _tower(m: Menu, x0: float, x1: float, at: float, base: float, tenant: Callable) -> void:
	var w := x1 - x0
	for n in range(maxi(0, floori(at) - 2), ceili(at) + 5):
		var y := base - (n - at) * H
		if y < -20.0 or y - H > 740.0: continue
		if n <= 0:
			m.draw_rect(Rect2(0, y - H, 1280, 1000), Color("2a1f22"))
			Ink.shape(m, PackedVector2Array([Vector2(x0 - 34, y - H), Vector2(x1 + 34, y - H), Vector2(x1 + 34, y - H + 22), Vector2(x0 - 34, y - H + 22)]), Color("5a4a44"), 5.0)
			continue
		var kind := Torre.guardian(n)
		var wall := Color("5c4038") if n % 2 else Color("54393a")
		if kind != "": wall = {"giant": Color("4a5a3c"), "mirror": Color("3f4c68"), "boss": Color("5a3468")}[kind]
		m.draw_rect(Rect2(x0 - 4, y - H, w + 8, H + 1), Ink.INK)
		m.draw_rect(Rect2(x0, y - H, w, H), wall)
		for r in 5:
			for k in 9:
				if Ink.noise(n * 31 + r * 9 + k) > 0.6: m.draw_rect(Rect2(x0 + (k + 0.5 * (r % 2)) * w / 9.5 + 4, y - H + 12 + r * 28, w / 9.5 - 8, 16), wall.lightened(0.07))
		# La habitación
		var room := Rect2(x0 + 66, y - H + 16, w - 86, H - 32)
		m.draw_rect(room.grow(5), Ink.INK)
		tenant.call(n, room, y)
		# Cornisa y número
		Ink.shape(m, PackedVector2Array([Vector2(x0 - 16, y - 9), Vector2(x1 + 16, y - 9), Vector2(x1 + 10, y + 5), Vector2(x0 - 10, y + 5)]), wall.lightened(0.22) if kind == "" else Color("c8963a"), 4.5)
		Ink.ellipse(m, Vector2(x0 + 33, y - H / 2.0), Vector2(23, 23), Color("d8b04c") if kind != "" else Color("d8c8a4"), 4.5)
		Ink.text_center(m, Vector2(x0 + 33, y - H / 2.0 + 8), str(n), 23 if n < 100 else 18, Ink.INK, 0)


static func _home(m: Menu) -> void:
	_sky(m, 6.0)
	var drift := 0.0 if Acceso.still() else m.clock * 0.004
	_tower(m, 700.0, 1010.0, 3.4 + drift, 560.0, func(n: int, room: Rect2, y: float) -> void:
		m.draw_rect(room, Color("e8b85a").darkened(0.25) if n % 3 else Color("2a2030"))
		if n % 3 == 0: return
		var k := posmod(n * 7, 10)
		m._fighter(k, Vector2(room.get_center().x, y - 17), 1 if n % 2 else -1, 0.46 if k != 4 else 0.4, "idle"))
	Ink.text(m, Vector2(70, 118), "LA TORRE", 74, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
	Ink.text(m, Vector2(70, 186), "INFINITA", 74, Color("ecc05a"), HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
	var f := Ink.body()
	m.draw_multiline_string(f, Vector2(74, 226), "Un combate por piso y una sola vida. Lo que te quiten abajo te faltará arriba. Cada victoria te deja elegir una mejora.", HORIZONTAL_ALIGNMENT_LEFT, 520, 20, -1, Color("f0dfba"))
	m._list(Vector2(330, 360), 66, 28)
	if m.tower_kept and m.index == 0:
		var t: Torre = m.tower_kept
		Ink.text_center(m, Vector2(330, 392), "%s  ·  %d %% de vida  ·  %d mejoras" % [Prensa.NAME.get(t.who, "El Proyeccionista"), roundi(t.left * 100), t.perks.size()], 17, Ink.GOLD, 6, f)
	elif m.tower_kept and m.items()[m.index] == "NUEVA SUBIDA":
		Ink.text_center(m, Vector2(330, 610), "Empezar otra borra la que tienes a medias", 18, Color("f0a08a"), 6, f)
	# Las mejores marcas
	var rows := Menu.ROSTER.filter(func(k: String) -> bool: return Torre.mark(k) > 0)
	rows.sort_custom(func(a: String, b: String) -> bool: return Torre.mark(a) > Torre.mark(b))
	Ink.text(m, Vector2(1050, 250), "MARCAS", 24, Color("ecc05a"), HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
	if rows.is_empty(): Ink.text(m, Vector2(1050, 286), "Aún no ha subido nadie", 17, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, f)
	for i in mini(8, rows.size()):
		var y := 290.0 + i * 46.0
		m._face(Menu.ROSTER.find(rows[i]), Vector2(1072, y - 6), true, 0, 1)
		Ink.text(m, Vector2(1104, y + 2), "Piso %d" % Torre.mark(rows[i]), 21, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, f)
	m.draw_rect(Rect2(0, 664, 1280, 56), Color("171014"))
	Ink.text_center(m, Vector2(640, 698), "Direcciones para moverse  ·  Golpe ligero para aceptar  ·  Esc para volver", 19, Ink.PAPER, 0, f)


static func _bar(m: Menu, at: Vector2, w: float, u: float, col: Color) -> void:
	m.draw_rect(Rect2(at - Vector2(4, 4), Vector2(w + 8, 24)), Ink.INK)
	m.draw_rect(Rect2(at, Vector2(w, 16)), Color("2b2024"))
	m.draw_rect(Rect2(at, Vector2(w * clampf(u, 0.0, 1.0), 16)), col)
	m.draw_rect(Rect2(at, Vector2(w * clampf(u, 0.0, 1.0), 5)), col.lightened(0.3))


static func _luggage(m: Menu, perks: Dictionary, at: Vector2, cols: int, z: float, gap: float) -> void:
	var i := 0
	for id: String in perks:
		Iconos.badge(m, id, perks[id], at + Vector2((i % cols) * gap, (i / cols) * gap), z, m.clock)
		i += 1


static func _map(m: Menu) -> void:
	var t := m.tower
	var u := 1.0 if not m.climbing else FighterView.ease_t("s", clampf((m.page_age - 8) / float(CLIMB - 8), 0.0, 1.0))
	var at := t.floor_ - 1.0 + u
	_sky(m, at)
	var hero := Menu.ROSTER.find(t.who)
	_tower(m, LEFT, RIGHT, at, 560.0, func(n: int, room: Rect2, y: float) -> void:
		var here := n == t.floor_
		m.draw_rect(room, Color("e8b85a").darkened(0.12) if here and u > 0.9 else (Color("3c2f33") if n < t.floor_ else Color("1c151b")))
		if here:
			_tenant(m, t, Vector2(room.end.x - 78, y - 17), 0.5)
			if u < 0.9: m.draw_rect(room, Color(0.06, 0.04, 0.06, 0.75 * (1.0 - u)))
		elif n < t.floor_ and n - 1 < t.beaten.size():
			var key: String = t.beaten[n - 1]
			m.actor(key, Vector2(room.end.x - 100, y - 17), -1, 0.4, "down", Paletas.SILENT, m, 20.0)
			m.draw_rect(room, Color(0.06, 0.04, 0.06, 0.45))
		elif n > t.floor_: Ink.text_center(m, room.get_center() + Vector2(0, 20), {"": "?", "giant": "¡!", "mirror": "¿YO?", "boss": "FIN"}[Torre.guardian(n)], 54 if Torre.guardian(n) == "" else 38, Color("d8b04c") if Torre.guardian(n) != "" else Color("5a4a54"), 0))
	# El que sube, siempre a la altura de la vista
	var bob := 0.0 if u >= 1.0 else sin(m.page_age * 0.5) * 2.0
	m._fighter(hero, Vector2(LEFT + 130, 560 - 17 + bob), 1, 0.5 * (0.84 if t.who in ["toki", "proyec"] else 1.0) * (1.25 if t.perks.has("estiron") else (0.75 if t.perks.has("encoger") else 1.0)), "idle", t.tint)
	# Yo
	var f := Ink.body()
	var with_ := "ella" if t.who in ["voltia", "kaze", "filomena", "fortuna", "misiva"] else "él"
	Ink.text(m, Vector2(40, 74), "PISO %d" % t.floor_, 62, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
	Ink.text(m, Vector2(44, 104), ("Tu mejor marca con %s: piso %d" % [with_, Torre.mark(t.who)]) if Torre.mark(t.who) > 0 else "Primera subida con " + with_, 18, Ink.GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, f)
	Ink.text(m, Vector2(44, 150), Prensa.NAME.get(t.who, "El Proyeccionista"), 26, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
	_bar(m, Vector2(48, 164), 330, t.left, Color("d8b04c") if t.left > 0.3 else Color("d0502f"))
	Ink.text(m, Vector2(48, 206), "Vida %d %%      Tinta %d" % [roundi(t.left * 100), roundi(t.meter)], 18, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, f)
	Ink.text(m, Vector2(44, 250), "LO QUE LLEVAS", 20, Color("ecc05a"), HORIZONTAL_ALIGNMENT_LEFT, -1, 7)
	if t.perks.is_empty(): Ink.text(m, Vector2(44, 280), "Nada. Todavía.", 18, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, f)
	_luggage(m, t.perks, Vector2(74, 290), 6, 0.72 if t.perks.size() <= 30 else 0.6, 58.0)
	# El que espera
	var x := 902.0
	Ink.text(m, Vector2(x, 236), "TE ESPERA" if t.foe.kind != "mirror" else "TE ESPERAS", 20, Color("ecc05a"), HORIZONTAL_ALIGNMENT_LEFT, -1, 7)
	Ink.text(m, Vector2(x, 274), t.foe_name(), 31 if t.foe_name().length() < 17 else 27, Color("f0a08a"), HORIZONTAL_ALIGNMENT_LEFT, -1, 9)
	var y := 304.0
	Ink.text(m, Vector2(x, y), Stage.NAMES[t.place()], 18, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, f)
	y += 27.0
	Ink.text(m, Vector2(x, y), "Vida %d %%   ·   Fuerza %d %%" % [roundi(t.foe.hp * 100), roundi(t.foe.might * 100)], 18, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, f)
	y += 14.0
	if t.foe.kind != "":
		m.draw_multiline_string(f, Vector2(x, y + 18), Torre.KINDS[t.foe.kind], HORIZONTAL_ALIGNMENT_LEFT, 344, 18, -1, Color("ffd97a"))
		y += 50.0
	for r: String in t.foe.rules:
		Ruleta.icon(m, Vector2(x + 22, y + 26), r, 0.62)
		Ink.text(m, Vector2(x + 52, y + 22), Caos.RULES[r][0], 19, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 6)
		Ink.text(m, Vector2(x + 52, y + 43), Caos.RULES[r][1], 16, Color("f0dfba"), HORIZONTAL_ALIGNMENT_LEFT, -1, 5, f)
		y += 58.0
	if not t.foe.perks.is_empty():
		Ink.text(m, Vector2(x, y + 26), "Lleva encima", 18, Color("ecc05a"), HORIZONTAL_ALIGNMENT_LEFT, -1, 6, f)
		_luggage(m, t.foe.perks, Vector2(x + 26, y + 62), 6, 0.68, 56.0)
	m.draw_rect(Rect2(0, 676, 1280, 44), Color("171014"))
	Ink.text_center(m, Vector2(640, 705), "Golpe ligero para pelear  ·  Esc: dejarlo aquí, la subida se guarda", 19, Ink.PAPER, 0, f)


static func _tenant(m: Menu, t: Torre, at: Vector2, z: float) -> void:
	z *= 1.12 if t.foe.kind == "giant" else 1.0
	if t.foe.kind == "boss": z *= 0.7
	elif t.foe.key in ["toki", "proyec"]: z *= 0.84
	if t.foe.kind == "boss": m._figure(m._boss(), at, -1, z, "idle", 0, null)
	else: m._fighter(Menu.ROSTER.find(t.foe.key), at, -1, z, "idle", t.foe.tint)


static func _pick(m: Menu) -> void:
	var t := m.tower
	_sky(m, t.floor_)
	m.draw_rect(Rect2(0, 0, 1280, 720), Color(0.06, 0.04, 0.06, 0.45))
	var f := Ink.body()
	Ink.text_center(m, Vector2(640, 60), "PISO %d SUPERADO" % (t.floor_ - 1), 46, Ink.PAPER, 15)
	Ink.text_center(m, Vector2(640, 90), "Elige una mejora", 21, Ink.GOLD, 7, f)
	_bar(m, Vector2(475, 108), 330, t.left, Color("d8b04c") if t.left > 0.3 else Color("d0502f"))
	Ink.text_center(m, Vector2(640, 123), "Vida %d %%" % roundi(t.left * 100), 16, Color.WHITE, 6, f)
	for i in t.offers.size():
		var id: String = t.offers[i]
		var p: Dictionary = Torre.PERKS[id]
		var lvl: int = t.perks.get(id, 0) + 1
		var on := i == m.index
		# Salen de una en una, dándose la vuelta
		var k := clampf((m.page_age - i * 5) / 12.0, 0.0, 1.0)
		if k <= 0.0: continue
		var c := Vector2(640 + (i - (t.offers.size() - 1) / 2.0) * 344.0, 366 - (12 if on else 0))
		var w := 150.0 * (1.0 - pow(1.0 - k, 3.0))
		var rare: Array = Torre.RARITY[p.r]
		var col: Color = rare[1]
		m.draw_rect(Rect2(c.x - w - 8, c.y - 196, w * 2 + 16, 392), Color(0, 0, 0, 0.35))
		Ink.shape(m, PackedVector2Array([c + Vector2(-w, -200), c + Vector2(w, -200), c + Vector2(w, 184), c + Vector2(-w, 184)]), Color("efe3c6") if on else Color("cdbf9f"), 7.0)
		if k < 1.0: continue
		m.draw_rect(Rect2(c.x - w + 9, c.y - 191, w * 2 - 18, 366), col, false, 5.0)
		if on: m.draw_rect(Rect2(c.x - w - 7, c.y - 207, w * 2 + 14, 398), Color("ffd75e"), false, 5.0)
		Ink.ellipse(m, c + Vector2(0, -98), Vector2(68, 68), col.darkened(0.3), 5.0)
		for q in 12: m.draw_line(c + Vector2(0, -98) + Vector2.from_angle(TAU * q / 12.0) * 50.0, c + Vector2(0, -98) + Vector2.from_angle(TAU * q / 12.0) * 62.0, col.lightened(0.25), 3.0)
		Iconos.perk(m, id, c + Vector2(0, -98), 1.5 if on else 1.38, m.clock)
		Ink.text_center(m, c + Vector2(0, -12), String(rare[0]).to_upper(), 15, col.darkened(0.15), 0, f)
		m._fit(c + Vector2(0, 20), p.n, 25, 262.0, Ink.INK, Ink.display())
		m.draw_multiline_string(f, c + Vector2(-128, 54), Torre.text(id, lvl), HORIZONTAL_ALIGNMENT_CENTER, 256, 20, 4, Color("3a2c2a"))
		if p.v.size() > 1:
			for q: int in p.v.size(): Ink.ellipse(m, c + Vector2((q - (p.v.size() - 1) / 2.0) * 24.0, 158), Vector2(7.5, 7.5), Color("d8902c") if q < lvl else Color("a89878"), 3.5)
			if lvl > 1: Ink.text_center(m, c + Vector2(0, 142), "Nivel %d" % lvl, 16, Color("8c2636"), 0, f)
		else: Ink.text_center(m, c + Vector2(0, 164), "Única", 16, Color("8c2636"), 0, f)
	# El bocadillo
	var on_ := m.index == t.offers.size()
	Ink.shape(m, PackedVector2Array([Vector2(384, 577), Vector2(900, 573), Vector2(896, 637), Vector2(380, 639)]), Ink.BLOOD if on_ else Color("33262b"), 5.0)
	Iconos.perk(m, "bocadillo", Vector2(424, 607), 0.8)
	Ink.text(m, Vector2(464, 605), "O un bocadillo", 23, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 7)
	Ink.text(m, Vector2(464, 628), "Sin mejora, pero recuperas un %d %% de vida" % roundi(Torre.SNACK * 100), 17, Color("f0dfba"), HORIZONTAL_ALIGNMENT_LEFT, -1, 5, f)
	m.draw_rect(Rect2(0, 664, 1280, 56), Color("171014"))
	Ink.text_center(m, Vector2(640, 698), "Golpe ligero: quedártela  ·  Abajo: bocadillo  ·  Dash: repartir otras (%s)" % ("te quedan %d" % t.deals if t.deals != 1 else "te queda 1"), 19, Ink.PAPER, 0, f)


## El rellano: una habitación entre dos pisos, con alguien dentro y un trato sobre la mesa.
static func _visit(m: Menu) -> void:
	var t := m.tower
	if t.visit.is_empty(): return
	var v := t.visit
	var f := Ink.body()
	var tones: Dictionary = {"fortuna": Color("7a3a58"), "osario": Color("4a5c4c"), "filomena": Color("7c4048"), "salitre": Color("3f6266"), "misiva": Color("8a6c3c"), "toki": Color("7a5a44"), "kaze": Color("8a5a62")}
	var wall: Color = tones[v.id]
	m.draw_rect(Rect2(0, 0, 1280, 720), wall.darkened(0.3))
	for i in 17: m.draw_rect(Rect2(i * 80, 0, 40, 520), wall.darkened(0.2))
	Stage.glow(m, Vector2(900, 250), Vector2(520, 330), Color(1.0, 0.88, 0.62, 0.42))
	m.draw_rect(Rect2(0, 452, 1280, 16), wall.lightened(0.12))
	m.draw_rect(Rect2(0, 468, 1280, 260), Color("5a4034"))
	for i in 9: m.draw_line(Vector2(i * 160 + 20, 468), Vector2((i * 160 + 20 - 640) * 1.7 + 640, 720), Color("463026"), 4.0)
	# La puerta del ascensor, con su reja y su aguja entre dos números
	var d := Rect2(64, 176, 226, 292)
	m.draw_rect(d.grow(14), Ink.INK)
	m.draw_rect(d.grow(8), Color("c8963a"))
	m.draw_rect(d, Color("2a2024"))
	for k in 7: m.draw_line(Vector2(d.position.x + 12 + k * 34, d.position.y), Vector2(d.position.x + 12 + k * 34, d.end.y), Color("8a6a34"), 4.0)
	for k in 6:
		var y := d.position.y + 24 + k * 48.0
		m.draw_polyline(PackedVector2Array([Vector2(d.position.x, y + 14), Vector2(d.position.x + 56, y - 14), Vector2(d.position.x + 113, y + 14), Vector2(d.position.x + 170, y - 14), Vector2(d.end.x, y + 14)]), Color("8a6a34"), 3.0)
	var o := Vector2(177, 152)
	Ink.disc(m, o, Vector2(66, 66), Ink.INK)
	Ink.disc(m, o, Vector2(60, 60), Color("efe3c6"))
	m.draw_rect(Rect2(100, 152, 154, 70), Color("c8963a"))
	Ink.text_center(m, o + Vector2(-38, -10), str(t.floor_ - 1), 20, Ink.INK, 0)
	Ink.text_center(m, o + Vector2(38, -10), str(t.floor_), 20, Ink.INK, 0)
	m.draw_line(o, o + Vector2.from_angle(-PI / 2 + (0.0 if Acceso.still() else 0.05 * sin(m.clock * 0.4))) * 48.0, Color("a02f2f"), 5.0)
	Ink.disc(m, o, Vector2(7, 7), Color("a02f2f"))
	# Cada cual, con lo suyo
	Ink.disc(m, Vector2(232, 634), Vector2(100, 14), Color(0, 0, 0, 0.4))
	Ink.disc(m, Vector2(1010, 610), Vector2(140, 15), Color(0, 0, 0, 0.4))
	m.actor(t.who, Vector2(232, 630), 1, 1.12 * (0.84 if t.who in ["toki", "proyec"] else 1.0), "idle", t.tint, m, -1.0)
	m.mood = Rellano.face(t)
	var line := Rellano.line(t)
	var shown := int(m.page_age * 0.8) + 1
	m.doll_talks = v.id == "filomena" and shown < line.find(" — ")
	m.actor(v.id, Vector2(1010 if v.id != "filomena" else 960, 606), -1, 1.36 if v.id != "toki" else 1.12, "idle", 1 if v.id == t.who else 0, m, -1.0)
	m.mood = ""
	m.doll_talks = false
	Ink.text(m, Vector2(330, 70), "RELLANO", 22, Color("ecc05a"), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, f)
	Ink.text(m, Vector2(330, 112), Rellano.title(t), 40, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
	# Bocadillo
	var box := f.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, 440, 23)
	var r := Rect2(836 - box.x - 44, 146, box.x + 44, box.y + 34)
	Ink.shape(m, PackedVector2Array([Vector2(820, 196), Vector2(906, 262), Vector2(800, 226)]), Color("f6efda"), 6.0)
	Ink.shape(m, PackedVector2Array([r.position + Vector2(10, 0), Vector2(r.end.x - 10, r.position.y), Vector2(r.end.x, r.position.y + 12), r.end - Vector2(0, 12), r.end - Vector2(12, 0), Vector2(r.position.x + 12, r.end.y), Vector2(r.position.x, r.end.y - 12), r.position + Vector2(0, 12)]), Color("f6efda"), 6.0)
	m.draw_multiline_string(f, r.position + Vector2(22, 16 + f.get_ascent(23)), line.left(shown), HORIZONTAL_ALIGNMENT_LEFT, 440, 23, -1, Ink.INK)
	# Cómo va quien sube
	_bar(m, Vector2(930, 40), 300, t.left, Color("d8b04c") if t.left > 0.3 else Color("d0502f"))
	Ink.text(m, Vector2(930, 82), "Vida %d %%      Tinta %d" % [roundi(t.left * 100), roundi(t.meter)], 18, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, f)
	# Las opciones
	var list := Rellano.options(t)
	for i in list.size():
		var on := i == m.index
		var ok_: bool = list[i][2]
		var y := 348.0 + i * 86.0 + (3 - list.size()) * 34.0
		Ink.shape(m, PackedVector2Array([Vector2(374, y - 30), Vector2(866, y - 33), Vector2(862, y + 44), Vector2(370, y + 46)]), Ink.BLOOD if on else Color("2b2024"), 5.0)
		var small: String = list[i][1] if ok_ else "Ahora mismo no te lo puedes permitir"
		var long := f.get_string_size(small, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x > 466.0
		m._fit(Vector2(618, y + (14 if small == "" else (-4 if long else 2))), list[i][0], 24, 466.0, Ink.PAPER if ok_ else Color("8a7a7e"), Ink.display())
		if small != "": m.draw_multiline_string(f, Vector2(385, y + (15 if long else 27)), small, HORIZONTAL_ALIGNMENT_CENTER, 466, 17, 2, Color("f0dfba") if ok_ else Color("8a7a7e"))
	m.draw_rect(Rect2(0, 676, 1280, 44), Color("171014"))
	Ink.text_center(m, Vector2(640, 705), "Golpe ligero para seguir hacia el piso %d" % t.floor_ if v.said != "" else "Arriba y abajo para elegir  ·  Golpe ligero para aceptar  ·  Esc: dejarlo aquí", 19, Ink.PAPER, 0, f)


static func _book(m: Menu) -> void:
	m._backdrop()
	var f := Ink.body()
	var seen := Torre.PERKS.keys().filter(func(id: String) -> bool: return Prefs.read("torre_vistas", id, false))
	Ink.text_center(m, Vector2(640, 60), "MEJORAS VISTAS", 42, Ink.PAPER, 15)
	Ink.text_center(m, Vector2(640, 88), "%d de %d" % [seen.size(), Torre.PERKS.size()], 19, Ink.GOLD, 7, f)
	var i := 0
	for id: String in Torre.PERKS:
		var p: Dictionary = Torre.PERKS[id]
		var r := Rect2(24 + (i % 4) * 310, 102 + (i / 4) * 77, 302, 70)
		var known: bool = id in seen
		m.draw_rect(r.grow(3), Ink.INK)
		m.draw_rect(r, (Torre.RARITY[p.r][1] as Color).darkened(0.6) if known else Color("241c20"))
		if known: Iconos.perk(m, id, r.position + Vector2(35, 35), 0.86, m.clock)
		else: Ink.text_center(m, r.position + Vector2(35, 47), "?", 36, Color("6a585c"), 0)
		m._fit(r.position + Vector2(182, 25), p.n if known else "? ? ?", 18, 220.0, Ink.PAPER if known else Color("8a7a7e"), Ink.display())
		if known: m.draw_multiline_string(f, r.position + Vector2(74, 43), Torre.text(id, 1), HORIZONTAL_ALIGNMENT_CENTER, 218, 14, 2, Color("f0dfba"))
		i += 1
	Ink.text_center(m, Vector2(640, 694), "Se apuntan aquí en cuanto te las ofrecen  ·  Esc para volver", 19, Ink.PAPER, 0, f)


static func _end(m: Menu) -> void:
	var t := m.tower
	m.draw_rect(Rect2(0, 0, 1280, 720), Color(0.06, 0.04, 0.05, 0.86))
	Ink.text_center(m, Vector2(1086, 96), "PISO", 30, Ink.PAPER, 10)
	Ink.text_center(m, Vector2(1086, 190), str(t.floor_), 104, Ink.GOLD, 20)
	Ink.text_center(m, Vector2(1086, 226), "¡MARCA NUEVA!" if t.record else "Tu marca: piso %d" % Torre.top(), 21 if t.record else 19, Color("ffd97a") if t.record else Ink.PAPER, 8, Ink.display() if t.record else Ink.body())
	m._list(Vector2(1086, 300), 50, 23)
	if m.note != "" and m.note_age < 240: Ink.text_center(m, Vector2(1086, 590), m.note, 17, Color("ffd97a"), 7, Ink.body())
