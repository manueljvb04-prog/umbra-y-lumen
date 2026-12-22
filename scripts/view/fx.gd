class_name Fx
extends Node2D
## Chispas, polvo, proyectiles y cajas de depuración, con el mismo trazo de tinta.

var game: Match
var clock := 0
var parts: Array[Dictionary] = []
var show_boxes := false
var glows: Array[Color] = [Color.WHITE, Color.WHITE]
var views: Array[FighterView] = []


func add(d: Dictionary) -> void:
	d.merge({"age": 0, "life": 14, "vel": Vector2.ZERO, "size": 20.0, "rot": 0.0, "spin": 0.0, "grav": 0.0, "drag": 0.92, "seed": randi() % 1000})
	parts.append(d)


func handle(e: Dictionary) -> void:
	match e.type:
		"hit":
			var big: float = 34.0 + e.level * 11.0
			var col := _elem(e.element)
			add({"kind": "burst", "pos": e.pos, "size": big, "col": col, "life": 13, "rot": randf() * TAU})
			add({"kind": "streak", "pos": e.pos, "size": big * 1.9, "col": col, "life": 10, "rot": (0.0 if e.dir > 0 else PI)})
			for i in 4 + e.level * 2:
				var a := randf_range(-1.1, 1.1) + (0.0 if e.dir > 0 else PI)
				add({"kind": {"dark": "shadow", "light": "spark4", "volt": "zig"}.get(e.element, "drop"), "pos": e.pos,
					"vel": Vector2.from_angle(a) * randf_range(6, 15), "size": randf_range(5, 12), "life": randi_range(12, 24), "grav": 0.4, "col": col, "spin": 0.2})
		"block", "armor":
			add({"kind": "guard", "pos": e.pos, "size": 46.0, "life": 12, "col": Color("7fa6b8") if e.type == "block" else Ink.VIOLET})
			for i in 3:
				add({"kind": "drop", "pos": e.pos, "vel": Vector2.from_angle(randf() * TAU) * 7.0, "size": 6.0, "life": 12, "col": Ink.PAPER})
		"clash":
			add({"kind": "burst", "pos": e.pos, "size": 70.0, "col": Ink.PAPER, "life": 14})
			add({"kind": "ring", "pos": e.pos, "size": 110.0, "life": 16, "col": Ink.PAPER})
		"dash", "step":
			for i in (4 if e.type == "dash" else 1):
				_puff(e.pos + Vector2(-e.dir * randf_range(10, 40), -8), Vector2(-e.dir * randf_range(1, 5), -randf_range(0.5, 2.0)), randf_range(12, 22) if e.type == "dash" else 11.0)
		"jump", "land":
			for i in 6:
				var s := -1.0 if i % 2 else 1.0
				_puff(e.pos + Vector2(s * randf_range(8, 30), -6), Vector2(s * randf_range(2, 5.5), -randf_range(0.2, 1.4)), randf_range(9, 17))
		"airjump", "airdash", "tech":
			add({"kind": "ring", "pos": e.pos, "size": 70.0, "life": 13, "col": Ink.PAPER, "flat": e.type == "airjump"})
			if e.type == "airdash":
				for i in 4:
					add({"kind": "line", "pos": e.pos + Vector2(-e.dir * 30, randf_range(-60, 60)), "vel": Vector2(-e.dir * randf_range(4, 9), 0), "size": randf_range(30, 70), "life": 11, "col": Ink.INK})
		"slam":
			for i in 10:
				var s := -1.0 if i % 2 else 1.0
				_puff(e.pos + Vector2(s * randf_range(10, 50), -8), Vector2(s * randf_range(2, 8), -randf_range(0.5, 4.0)), randf_range(14, 27))
			add({"kind": "burst", "pos": e.pos + Vector2(0, -10), "size": 46.0, "col": Ink.PAPER, "life": 9})
		"grab", "throw_tech":
			add({"kind": "ring", "pos": e.pos, "size": 80.0, "life": 14, "col": Ink.GOLD})
			if e.type == "throw_tech":
				add({"kind": "burst", "pos": e.pos, "size": 54.0, "col": Ink.PAPER, "life": 12})
		"superjump":
			for i in 10:
				var s := -1.0 if i % 2 else 1.0
				_puff(e.pos + Vector2(s * randf_range(6, 40), -6), Vector2(s * randf_range(2, 9), -randf_range(0.2, 3.0)), randf_range(12, 24))
			for i in 5:
				add({"kind": "line_v", "pos": e.pos + Vector2(randf_range(-50, 50), -randf_range(20, 90)), "vel": Vector2(0, -randf_range(5, 11)), "size": randf_range(50, 110), "life": 14, "col": Ink.INK})
		"parry":
			add({"kind": "rays", "pos": e.pos, "size": 260.0, "life": 22, "col": glows[e.fighter]})
			add({"kind": "burst", "pos": e.pos, "size": 74.0, "col": Color("fff3c4"), "life": 16})
			add({"kind": "ring", "pos": e.pos, "size": 190.0, "life": 20, "col": glows[e.fighter]})
		"hunger":
			add({"kind": "ink", "pos": e.pos, "size": 170.0, "life": 26, "col": Color("3a0c1c")})
			add({"kind": "ring", "pos": e.pos, "size": 210.0, "life": 24, "col": Color("c23a4a")})
		"trap":
			add({"kind": "ring", "pos": e.pos, "size": 130.0, "life": 16, "col": _elem("water")})
			_splash(e.pos, 8, 9.0)
		"splash":
			_splash(e.pos + Vector2(0, -50), 14, 13.0)
			add({"kind": "ring", "pos": e.pos + Vector2(0, -50), "size": 110.0, "life": 15, "col": _elem("water")})
		"blink":
			add({"kind": "burst", "pos": e.pos, "size": 40.0, "col": _elem("volt"), "life": 9})
			for i in 7:
				add({"kind": "zig", "pos": e.pos + Vector2(randf_range(-20, 20), randf_range(-70, 60)), "vel": Vector2(-e.dir * randf_range(2, 9), randf_range(-3, 3)), "size": randf_range(18, 38), "life": randi_range(8, 16), "col": _elem("volt")})
		"lift":
			add({"kind": "ring", "pos": e.pos, "size": 90.0, "life": 14, "col": _elem("volt")})
		"chomp":
			add({"kind": "burst", "pos": e.pos + Vector2(0, -60), "size": 120.0, "col": _elem("water"), "life": 16})
			_splash(e.pos + Vector2(0, -60), 18, 16.0)
		"leviathan":
			add({"kind": "leviathan", "pos": Vector2(e.pos.x, 0), "size": 1.0, "life": 40, "col": _elem("water"), "seed": 1 if e.dir > 0 else 0})
			_splash(Vector2(e.pos.x, -10), 26, 20.0)
		"ink_cancel":
			add({"kind": "ink", "pos": e.pos, "size": 240.0, "life": 30, "col": Ink.INK})
			add({"kind": "ring", "pos": e.pos, "size": 300.0, "life": 24, "col": glows[e.fighter]})
			for i in 14:
				add({"kind": "drop", "pos": e.pos, "vel": Vector2.from_angle(TAU * i / 14.0) * randf_range(8, 17), "size": randf_range(8, 17), "life": 26, "grav": 0.5, "col": Ink.INK})
		"super_flash":
			add({"kind": "rays", "pos": e.pos, "size": 520.0, "life": 40, "col": glows[e.fighter]})
			add({"kind": "ring", "pos": e.pos, "size": 260.0, "life": 30, "col": glows[e.fighter]})
		"projectile":
			add({"kind": "ring", "pos": e.pos + Vector2(0, -40 if e.kind in ["wave", "maw"] else 0), "size": 70.0, "life": 12, "col": _elem("dark" if e.kind in ["wave", "maw"] else ("water" if e.kind in ["net", "hook"] else ("volt" if e.kind == "storm" else "light")))})


func _splash(at: Vector2, n: int, force: float) -> void:
	for i in n:
		add({"kind": "drop", "pos": at, "vel": Vector2.from_angle(randf_range(-PI, 0)) * randf_range(force * 0.4, force), "size": randf_range(5, 13), "life": randi_range(16, 30), "grav": 0.6,
			"col": [_elem("water"), Color("a8e0dc"), Color("2f7f8a")][i % 3]})


func _puff(at: Vector2, v: Vector2, size: float) -> void:
	add({"kind": "puff", "pos": at, "vel": v, "size": size, "life": randi_range(16, 26), "col": Ink.PAPER.darkened(0.06), "drag": 0.88})


func _elem(e: String) -> Color:
	return {"light": Color("f2c14e"), "dark": Color("8a4fc4"), "water": Color("4fb3b8"), "volt": Color("5aa2f5")}.get(e, Color("d8743a"))


func step(frozen: bool) -> void:
	clock += 1
	for p in parts:
		if frozen and p.kind not in ["rays", "ring", "ink"]:
			continue
		p.age += 1
		p.pos += p.vel
		p.vel = p.vel * p.drag + Vector2(0, p.grav)
		p.rot += p.spin
	parts = parts.filter(func(p: Dictionary) -> bool: return p.age < p.life)
	# Ascuas que sueltan los proyectiles
	if not frozen:
		for p in game.projectiles:
			if p.dying == 0 and clock % 3 == 0 and p.kind not in ["maw", "net", "hook", "storm"]:
				var at := p.rect().get_center() if p.kind != "beam" else p.pos + Vector2(p.facing * randf_range(40, 800), randf_range(-60, 60))
				add({"kind": "spark4" if p.kind != "wave" else "shadow", "pos": at + Vector2(randf_range(-20, 20), randf_range(-25, 25)), "vel": Vector2(-p.facing * 1.5, -1.0),
					"size": randf_range(6, 13), "life": 20, "col": glows[p.owner.index], "spin": 0.12})
	queue_redraw()


func _draw() -> void:
	if game == null:
		return
	for p in parts:
		if p.kind in ["rays", "ink"]:
			_part(p)
	for p in game.projectiles:
		var fade := 1.0 - p.dying / 14.0
		match p.kind:
			"sun": _sun(p, fade)
			"wave": _wave(p, fade)
			"beam": _beam(p, fade)
			"maw": _maw(p, fade)
			"net": _net(p, fade)
			"hook": _hook(p, fade)
			"storm": _storm(p, fade)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	for p in parts:
		if p.kind not in ["rays", "ink"]:
			_part(p)
	if show_boxes:
		_boxes()


func _part(p: Dictionary) -> void:
	var u: float = float(p.age) / float(p.life)
	var at: Vector2 = p.pos
	match p.kind:
		"burst":
			var s: float = p.size * (1.0 - pow(1.0 - minf(1.0, u * 2.6 + 0.35), 3.0)) * (1.0 - maxf(0.0, u - 0.6) * 1.9)
			if s > 4.0:
				Ink.shape(self, Ink.star(at, s * 0.5, s * 1.25, 9, p.rot, 0.45, p.seed), p.col, 6.0)
				draw_colored_polygon(Ink.star(at, s * 0.34, s * 0.82, 9, p.rot + 0.2, 0.4, p.seed + 3), Color("fbf3d9"))
		"streak":
			var s: float = p.size * (0.5 + u)
			var n: Vector2 = Vector2.from_angle(p.rot + PI / 2) * 15.0 * (1.0 - u)
			var d: Vector2 = Vector2.from_angle(p.rot)
			draw_colored_polygon(PackedVector2Array([at - d * s * 0.5, at - n, at + d * s, at + n]), Color("fbf3d9"))
			draw_polyline(PackedVector2Array([at - d * s * 0.5, at - n, at + d * s, at + n, at - d * s * 0.5]), Ink.INK, 3.5)
		"puff":
			var s: float = p.size * (0.6 + 0.7 * sqrt(u)) * (1.0 - maxf(0.0, u - 0.5) * 1.8)
			if s > 2.0:
				Ink.ellipse(self, at, Vector2(s, s * 0.88), p.col, 4.0)
				draw_arc(at, s * 0.55, PI * 0.9, PI * 1.5, 8, Color("fbf3d9"), 2.5)
		"drop":
			var s: float = p.size * (1.0 - u)
			if s > 1.5:
				Ink.ellipse(self, at, Vector2(s, s), p.col, 3.5)
		"shadow":
			var s: float = p.size * (1.0 - u) * 1.4
			if s > 2.0:
				Ink.ellipse(self, at, Vector2(s, s), Color("2a1236"), 0.0)
				draw_arc(at, s, 0, TAU, 14, p.col, 3.0)
		"spark4":
			var s: float = p.size * (1.0 - u) * 1.5
			if s > 2.0:
				Ink.shape(self, Ink.star(at, s * 0.32, s * 1.2, 4, p.rot), p.col.lightened(0.3), 3.0)
		"ring":
			var r: float = p.size * (1.0 - pow(1.0 - u, 3.0))
			var w: float = 13.0 * (1.0 - u)
			if p.get("flat", false):
				draw_set_transform(at, 0.0, Vector2(1, 0.3))
			else:
				draw_set_transform(at)
			draw_arc(Vector2.ZERO, r, 0, TAU, 40, Ink.INK, w + 7.0 * (1.0 - u))
			draw_arc(Vector2.ZERO, r, 0, TAU, 40, p.col, w)
			draw_set_transform(Vector2.ZERO)
		"guard":
			var s: float = p.size * (0.7 + 0.5 * u)
			var pts := Ink.star(at, s * 0.8, s, 6, PI / 6)
			draw_colored_polygon(pts, Color(p.col, 0.5 * (1.0 - u)))
			Ink.stroke(self, pts, 7.0 * (1.0 - u) + 1.0)
			Ink.stroke(self, Ink.star(at, s * 0.55, s * 0.7, 6, PI / 6), 4.0 * (1.0 - u) + 0.5, p.col.lightened(0.4))
		"leviathan": _leviathan(p, u)
		"zig":
			var L: float = p.size * 1.3
			var dir := Vector2.from_angle(p.seed)
			Ink.bolt(self, at - dir * L * 0.5, at + dir * L * 0.5, 8.0, p.seed + p.age / 3, 5.0 * (1.0 - u) + 1.0, Color("ffe45c") if int(p.seed) % 3 == 0 else p.col)
		"line_v":
			draw_line(at, at + Vector2(0, p.size), Color(p.col, 1.0 - u), 4.0)
		"line":
			draw_line(at, at + Vector2(p.size, 0), Color(p.col, 1.0 - u), 4.0)
		"ink":
			var s: float = p.size * (1.0 - pow(1.0 - minf(1.0, u * 2.0), 3.0))
			var pts: Array = []
			for i in 14:
				pts.append(at + Vector2.from_angle(TAU * i / 14.0) * s * (0.6 + 0.55 * Ink.noise(i + p.seed)))
			Ink.fill(self, Ink.smooth(pts, 4), Color(p.col, 0.8 * (1.0 - u)))
		"rays":
			for i in 14:
				var a: float = TAU * i / 14.0 + p.age * 0.012
				var r: float = p.size * (0.5 + 0.8 * minf(1.0, u * 3.0))
				var col: Color = p.col if i % 2 else Ink.PAPER
				draw_colored_polygon(PackedVector2Array([at, at + Vector2.from_angle(a - 0.12) * r, at + Vector2.from_angle(a + 0.12) * r]), Color(col, 0.62 * (1.0 - u)))


# --- Proyectiles -------------------------------------------------------------

## Lumen: un sol de goma con cara, en la mejor tradición de los años 30.
func _sun(p: Projectile, fade: float) -> void:
	var s := (0.55 + 0.45 * minf(1.0, p.age / 6.0)) * fade * (1.0 + 0.05 * sin(clock * 0.5))
	if s < 0.08:
		return
	draw_set_transform(p.pos, 0.0, Vector2(p.facing * s, s))
	Ink.dot(self, Vector2.ZERO, 62.0, Color(1.0, 0.86, 0.45, 0.22))
	for i in 3:
		draw_line(Vector2(-44 - i * 6, -20 + i * 20), Vector2(-90 - i * 14 - 10 * sin(clock * 0.6 + i), -20 + i * 20), Color(Ink.INK, 0.8), 4.0)
	Ink.shape(self, Ink.star(Vector2.ZERO, 30.0, 47.0, 10, clock * 0.09), Color("d98a2b"), 5.0)
	Ink.ellipse(self, Vector2.ZERO, Vector2(29, 29), Color("f4cf63"), 5.0)
	draw_arc(Vector2.ZERO, 21.0, PI * 1.05, PI * 1.45, 8, Color("fff3c4"), 5.0)
	for e: Array in [[Vector2(3, -5), 5.0], [Vector2(15, -5), 4.4]]:
		Ink.disc(self, e[0], Vector2(e[1], 8.5), Ink.INK)
		Ink.dot(self, e[0] + Vector2(-1.4, -4), 1.9, Color("fff3c4"))
	draw_line(Vector2(-5, -18), Vector2(7, -13), Ink.INK, 4.0)
	draw_line(Vector2(12, -13), Vector2(21, -17), Ink.INK, 4.0)
	draw_arc(Vector2(9, 5), 9.0, PI * 0.1, PI * 0.9, 8, Ink.INK, 4.0)


## Marea Umbría: una ola de sombra con dientes que repta por el suelo.
func _wave(p: Projectile, fade: float) -> void:
	var grow := minf(1.0, p.age / 6.0) * fade
	if grow < 0.08:
		return
	var near_end := clampf((p.life - p.age) / 8.0, 0.4, 1.0)
	draw_set_transform(p.pos, 0.0, Vector2(p.facing * (0.8 + 0.2 * grow), grow * near_end))
	var b := sin(clock * 0.45) * 6.0
	Ink.disc(self, Vector2(-10, 2), Vector2(86, 13), Color(0.12, 0.05, 0.17, 0.75))
	Ink.blob(self, [Vector2(-112, 0), Vector2(-76, -30 + b), Vector2(-60, -14), Vector2(-40, -70 - b), Vector2(-20, -40), Vector2(2, -116 + b), Vector2(44, -96 - b), Vector2(62, -56),
		Vector2(46, -34), Vector2(58, 0)], Color("2c1438"), 6.0)
	Ink.fill(self, Ink.smooth([Vector2(-70, -4), Vector2(-34, -42), Vector2(-16, -24), Vector2(6, -84), Vector2(16, -60), Vector2(6, -20), Vector2(10, -4)]), Color("5a2f78"))
	# Fauces
	var mouth := PackedVector2Array([Vector2(12, -44), Vector2(60, -56), Vector2(48, -34), Vector2(56, -8), Vector2(18, -14)])
	draw_colored_polygon(mouth, Color("8c2636"))
	for i in 4:
		var x := 18.0 + i * 11.0
		draw_colored_polygon(PackedVector2Array([Vector2(x, -46 - i * 2.6), Vector2(x + 9, -48 - i * 2.6), Vector2(x + 5, -32 - i)]), Ink.PAPER)
		draw_colored_polygon(PackedVector2Array([Vector2(x, -13 + i), Vector2(x + 9, -12 + i), Vector2(x + 5, -26)]), Ink.PAPER)
	draw_polyline(PackedVector2Array([Vector2(60, -56), Vector2(12, -44), Vector2(18, -14), Vector2(56, -8)]), Ink.INK, 4.5)
	Ink.ellipse(self, Vector2(26, -74), Vector2(9, 12), Color("e8503a"), 4.0)
	Ink.disc(self, Vector2(29, -72), Vector2(3.5, 7), Ink.INK)
	draw_line(Vector2(12, -88), Vector2(38, -80), Ink.INK, 6.0)


## Juicio del Alba: rayo de luz con bordes ondulados.
func _beam(p: Projectile, fade: float) -> void:
	var open := minf(1.0, p.age / 5.0) * fade
	if open < 0.05:
		return
	draw_set_transform(p.pos, 0.0, Vector2(p.facing, 1))
	var L := p.box.size.x
	for lay: Array in [[72.0, Ink.INK], [64.0, Color("c9812b")], [52.0, Color("f0c050")], [30.0, Color("fff6d8")]]:
		var top := PackedVector2Array()
		var bot := PackedVector2Array()
		for i in 31:
			var u := i / 30.0
			var h: float = lay[0] * open * minf(1.0, 0.5 + u * 7.0) + sin(u * 34.0 - clock * 0.9) * 5.0
			top.append(Vector2(u * L, -h))
			bot.append(Vector2(u * L, h))
		bot.reverse()
		top.append_array(bot)
		Ink.fill(self, top, lay[1])
	for i in 7:
		var x := fposmod(i * 190.0 + clock * 34.0, L)
		draw_line(Vector2(x, -20 + 13 * (i % 4)), Vector2(x + 90, -20 + 13 * (i % 4)), Color("d99a3a"), 4.0)
	var r := 56.0 * open + 5.0 * sin(clock * 0.8)
	Ink.shape(self, Ink.star(Vector2.ZERO, r * 0.78, r * 1.25, 12, clock * 0.13), Color("f0c050"), 6.0)
	Ink.dot(self, Vector2.ZERO, r * 0.66, Color("fff6d8"))


## Eclipse Voraz: unas fauces enormes que emergen de un charco de sombra.
func _maw(p: Projectile, fade: float) -> void:
	var rise := (1.0 - pow(1.0 - minf(1.0, p.age / 8.0), 3.0)) * fade
	if rise < 0.05:
		return
	draw_set_transform(p.pos, 0.0, Vector2(p.facing, 1))
	Ink.disc(self, Vector2(0, 4), Vector2(210 * rise, 24), Color("1b0a24"))
	draw_arc(Vector2(0, 4), 3.0, 0, TAU, 8, Ink.INK, 1.0)
	var chew := 0.5 + 0.5 * cos((p.age - 8) * TAU / 11.0)
	var gape := lerpf(0.12, 0.62, chew)
	for s: float in [-1.0, 1.0]:
		draw_set_transform(p.pos + Vector2(s * 128.0 * rise, 6), s * gape * 0.75, Vector2(-s, rise))
		# Cada mandíbula apunta hacia el centro
		Ink.blob(self, [Vector2(-40, 0), Vector2(-58, -110), Vector2(-34, -230), Vector2(34, -330), Vector2(44, -230), Vector2(28, -120), Vector2(36, 0)], Color("2c1438"), 7.0)
		Ink.fill(self, Ink.smooth([Vector2(-26, -8), Vector2(-40, -110), Vector2(-20, -210), Vector2(6, -260), Vector2(0, -190), Vector2(-12, -100), Vector2(-4, -8)]), Color("5a2f78"))
		for i in 6:
			var y := -40.0 - i * 44.0
			var bx := 30.0 + sin(i * 0.7) * 8.0
			Ink.shape(self, PackedVector2Array([Vector2(bx - 4, y - 18), Vector2(bx + 44 - i * 3.0, y - 4), Vector2(bx - 4, y + 16)]), Ink.PAPER, 4.0)
		Ink.ellipse(self, Vector2(-12, -196), Vector2(15, 20), Color("e8503a"), 5.0)
		Ink.disc(self, Vector2(-7, -192), Vector2(5, 11), Ink.INK)
		draw_line(Vector2(-34, -222), Vector2(10, -204), Ink.INK, 9.0)
	draw_set_transform(p.pos)


## Red de Pesca: se abre mientras vuela.
func _net(p: Projectile, fade: float) -> void:
	var open := minf(1.0, 0.45 + p.age / 14.0)
	draw_set_transform(p.pos, 0.0, Vector2(p.facing, 1))
	if fade < 1.0:
		Ink.draw_net(self, Vector2.ZERO, Vector2(66, 66 * maxf(0.12, fade)), 0.0, Color("d8d2c0"))
	else:
		Ink.draw_net(self, Vector2.ZERO, Vector2(62, 54) * open, p.age * 0.16, Color("d8d2c0"), 0.12)


## Anzuelo: sale de la punta de la caña y vuelve al terminar.
func _hook(p: Projectile, fade: float) -> void:
	draw_set_transform(Vector2.ZERO)
	var v := views[p.owner.index]
	var tip: Vector2 = v.puppet.blade(v.pose, v.xform())[1]
	var at := p.pos.lerp(tip, 1.0 - fade) if p.dying > 0 else p.pos
	var sag := Ink.hose_curve(tip, at, tip.distance_to(at) * (1.0 + 0.06 * (1.0 - fade)) + 0.5, -float(p.facing))
	draw_polyline(sag, Ink.INK, 4.0)
	draw_set_transform(at, (p.vel.angle() if p.vel != Vector2.ZERO else 0.0) if p.facing > 0 else p.vel.angle())
	Ink.ellipse(self, Vector2(-2, 0), Vector2(12, 9), Color("b5472f"), 4.5)
	draw_line(Vector2(-10, -2), Vector2(6, -3), Color("e9e0c8"), 3.0)
	Ink.arc(self, Vector2(16, 9), 13.0, -PI * 0.5, PI * 0.75, 12, Ink.INK, 10.0)
	Ink.arc(self, Vector2(16, 9), 13.0, -PI * 0.5, PI * 0.75, 12, Color("c9d2d2"), 4.5)


## Tormenta Perfecta: una nube con muy mal genio descarga sobre el rival.
func _storm(p: Projectile, fade: float) -> void:
	var grow := minf(1.0, p.age / 7.0) * fade
	if grow < 0.05:
		return
	var last := p.hits_left <= 1
	var top := p.pos + Vector2(0, -305.0 + (1.0 - grow) * -120.0)
	draw_set_transform(Vector2.ZERO)
	Ink.disc(self, p.pos + Vector2(0, 4), Vector2(150 * grow, 17), Color(0.13, 0.17, 0.3, 0.6))
	if last or p.dying > 0:
		# El rayo final
		Ink.bolt(self, top + Vector2(0, 40), p.pos + Vector2(0, 2), 46.0, clock / 2, 46.0 * fade, Color("5aa2f5"))
		Ink.bolt(self, top + Vector2(0, 40), p.pos + Vector2(0, 2), 30.0, clock / 2 + 7, 22.0 * fade, Color("ffe45c"), false)
		Ink.shape(self, Ink.star(p.pos + Vector2(0, -6), 34.0 * fade + 2.0, 92.0 * fade + 3.0, 9, clock * 0.3, 0.3, clock / 3), Color("ffe45c"), 6.0)
	else:
		for i in 3:
			var x := -96.0 + i * 96.0 + 34.0 * sin(clock * 0.7 + i * 2.1)
			Ink.bolt(self, top + Vector2(x * 0.7, 40), p.pos + Vector2(x, 0), 26.0, clock / 2 + i * 31, 10.0, Color("5aa2f5") if (clock / 3 + i) % 3 else Color("ffe45c"))
	# La nube
	draw_set_transform(top, 0.0, Vector2(p.facing, 1) * grow)
	var puff := 1.0 + 0.04 * sin(clock * 0.5)
	Ink.blob(self, [Vector2(-150, 30), Vector2(-168, -4), Vector2(-136, -36), Vector2(-92, -40), Vector2(-62, -80 * puff), Vector2(-4, -88 * puff), Vector2(44, -66), Vector2(92, -70 * puff), Vector2(134, -36), Vector2(166, -10), Vector2(152, 30), Vector2(90, 44), Vector2(0, 38), Vector2(-90, 46)], Color("39435f"), 7.0)
	Ink.blob(self, [Vector2(-120, 16), Vector2(-128, -8), Vector2(-90, -20), Vector2(-54, -56), Vector2(-6, -60), Vector2(-30, -30), Vector2(-60, 6)], Color("56648a"), 0.0)
	for e: Array in [[Vector2(-6, -8), 13.0], [Vector2(40, -8), 11.0]]:
		Ink.ellipse(self, e[0], Vector2(e[1], 17), Color("f7f3e6"), 5.0)
		Ink.disc(self, e[0] + Vector2(3, 4), Vector2(e[1] * 0.5, 9), Ink.INK)
	draw_line(Vector2(-30, -36), Vector2(10, -22), Ink.INK, 9.0)
	draw_line(Vector2(26, -22), Vector2(60, -36), Ink.INK, 9.0)
	draw_polyline(PackedVector2Array([Vector2(-8, 26), Vector2(4, 18), Vector2(14, 26), Vector2(26, 18), Vector2(38, 26), Vector2(48, 19)]), Ink.INK, 6.0)


## La Gran Captura: un pez descomunal salta desde el suelo y se cierra sobre el rival.
func _leviathan(p: Dictionary, u: float) -> void:
	var up := sin(minf(1.0, u * 1.15) * PI)
	var y := 330.0 - 700.0 * up
	var gape := clampf(1.0 - absf(u - 0.30) * 5.0, 0.0, 1.0) * 0.45
	var s := 1.0 if p.seed == 1 else -1.0
	draw_set_transform(p.pos + Vector2(0, y), 0.0, Vector2(s, 1))
	var body := Color("2f7f8a")
	# Cuerpo vertical
	Ink.blob(self, [Vector2(-104, 20), Vector2(-118, 150), Vector2(-90, 300), Vector2(-40, 420), Vector2(40, 420), Vector2(90, 300), Vector2(118, 150), Vector2(104, 20)], body, 7.0)
	Ink.blob(self, [Vector2(10, 40), Vector2(84, 50), Vector2(96, 160), Vector2(70, 300), Vector2(30, 400), Vector2(14, 220)], Color("cfe3d6"), 0.0)
	Ink.blob(self, [Vector2(-112, 120), Vector2(-196, 170), Vector2(-206, 250), Vector2(-104, 220)], body.darkened(0.2), 6.0)
	for side: float in [-1.0, 1.0]:
		draw_set_transform(p.pos + Vector2(side * s * 60, y + 40), side * s * gape, Vector2(side * s, 1))
		Ink.blob(self, [Vector2(-62, 24), Vector2(-52, -40), Vector2(-14, -120), Vector2(26, -96), Vector2(54, -20), Vector2(50, 30)], body if side < 0 else Color("cfe3d6"), 7.0)
		for i in 5:
			var ty := -4.0 - i * 22.0
			var tx := -56.0 + i * 9.0
			Ink.shape(self, PackedVector2Array([Vector2(tx, ty + 10), Vector2(tx - 20, ty - 4), Vector2(tx + 5, ty - 12)]), Ink.PAPER, 3.5)
	draw_set_transform(p.pos + Vector2(0, y), 0.0, Vector2(s, 1))
	Ink.ellipse(self, Vector2(-72, 60), Vector2(18, 22), Color("f4eedb"), 5.0)
	Ink.disc(self, Vector2(-68, 56), Vector2(9, 13), Ink.INK)
	draw_line(Vector2(-98, 34), Vector2(-50, 44), Ink.INK, 8.0)
	draw_set_transform(p.pos)
	# Espuma en la base
	for i in 7:
		var x := -180.0 + i * 60.0
		var h := (26.0 + 16.0 * sin(clock * 0.5 + i * 1.7)) * up
		if h > 2.0:
			Ink.ellipse(self, Vector2(x, -h * 0.4), Vector2(40, h), Color("a8e0dc"), 5.0)


func _boxes() -> void:
	for f in game.fighters:
		draw_rect(f.push_rect(), Color(0.95, 0.8, 0.1, 0.9), false, 2.0)
		for r: Rect2 in f.hurtboxes():
			var inv := f.invulnerable(false)
			draw_rect(r, Color(0.5, 0.6, 0.9, 0.2) if inv else Color(0.1, 0.55, 0.95, 0.28))
			draw_rect(r, Color(0.05, 0.35, 0.8), false, 2.0)
		for r: Rect2 in f.hitboxes():
			draw_rect(r, Color(0.95, 0.1, 0.1, 0.35))
			draw_rect(r, Color(0.75, 0.0, 0.0), false, 3.0)
	for p in game.projectiles:
		draw_rect(p.rect(), Color(0.95, 0.1, 0.1, 0.3 if p.active() else 0.08))
		draw_rect(p.rect(), Color(0.75, 0, 0), false, 3.0)
