class_name Fx
extends Node2D
## Chispas, polvo, proyectiles y cajas de depuración, con el mismo trazo de tinta.

var game: Match
var clock := 0
var lit := [-99, -99]            # último fogonazo de golpe sobre cada uno
var wob := 0.0                   # reloj de las ondulaciones
var parts: Array[Dictionary] = []
var show_boxes := false
var glows: Array[Color] = [Color.WHITE, Color.WHITE]
var views: Array[FighterView] = []
var colossus: Puppet


func add(d: Dictionary) -> void:
	d.merge({"age": 0, "life": 14, "vel": Vector2.ZERO, "size": 20.0, "rot": 0.0, "spin": 0.0, "grav": 0.0, "drag": 0.92, "seed": randi() % 1000})
	parts.append(d)


func handle(e: Dictionary) -> void:
	match e.type:
		"hit":
			# En suave, una ráfaga de golpes no enciende un fogonazo por golpe
			var again: bool = Acceso.soft() and clock - int(lit[e.fighter]) < 26
			if not again: lit[e.fighter] = clock
			var big: float = 34.0 + e.level * 11.0
			var col := _elem(e.element)
			if not again: add({"kind": "burst", "pos": e.pos, "size": big, "col": col, "life": 13, "rot": randf() * TAU})
			if not again: add({"kind": "streak", "pos": e.pos, "size": big * 1.9, "col": col, "life": 10, "rot": (0.0 if e.dir > 0 else PI)})
			for i in 4 + e.level * 2:
				var a := randf_range(-1.1, 1.1) + (0.0 if e.dir > 0 else PI)
				add({"kind": {"dark": "shadow", "light": "spark4", "volt": "zig", "earth": "chunk", "soul": "wisp", "fire": "tongue", "petal": "petal", "wood": "chunk", "luck": "chip", "paper": "sheet"}.get(e.element, "drop"), "pos": e.pos,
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
			if e.get("by", "") == "filomena":
				_ribbons(e.pos, 9)
			else:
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
		"charged":
			var full_: bool = e.id == "2"
			add({"kind": "ring", "pos": e.pos, "size": 190.0 if full_ else 120.0, "life": 18, "col": Color("ffcf6a") if full_ else _elem("earth")})
			if full_:
				add({"kind": "rays", "pos": e.pos, "size": 230.0, "life": 18, "col": Color("ffcf6a")})
			_chunks(e.pos + Vector2(0, 110), 9 if full_ else 5, 9.0, -PI * 0.5)
		"stone":
			add({"kind": "ring", "pos": e.pos, "size": 140.0, "life": 18, "col": _elem("earth")})
			_chunks(e.pos + Vector2(0, 100), 10, 10.0, -PI * 0.5)
		"plate":
			add({"kind": "burst", "pos": e.pos, "size": 52.0, "col": Color("ead9bd"), "life": 12})
			_chunks(e.pos, 12, 11.0, -PI * 0.5)
		"obey":
			add({"kind": "ring", "pos": e.pos + Vector2(0, -20 if e.kind == "corpse" else 0), "size": 130.0, "life": 16, "col": _elem("soul")})
			for i in 9:
				add({"kind": "wisp", "pos": e.pos + Vector2(randf_range(-40, 40), -randf_range(0, 50)), "vel": Vector2(randf_range(-3, 3), -randf_range(3, 9)), "size": randf_range(7, 14), "life": randi_range(14, 24), "col": _elem("soul")})
		"hoop":
			add({"kind": "rays", "pos": e.pos, "size": 240.0, "life": 18, "col": glows[e.fighter]})
			add({"kind": "ring", "pos": e.pos, "size": 200.0, "life": 18, "col": glows[e.fighter]})
			for i in 14:
				add({"kind": "tongue", "pos": e.pos, "vel": Vector2.from_angle(TAU * i / 14.0) * 8.0, "size": randf_range(12, 22), "life": 18, "col": glows[e.fighter]})
		"kime":
			# Impacto con la punta: limpio, seco y con flores
			add({"kind": "burst", "pos": e.pos, "size": 92.0, "col": Color("fff4f6"), "life": 15})
			add({"kind": "ring", "pos": e.pos, "size": 170.0, "life": 18, "col": _elem("petal")})
			_blossom(e.pos, 14, 13.0)
		"dodge":
			add({"kind": "ring", "pos": e.pos, "size": 150.0, "life": 20, "col": _elem("petal")})
			_blossom(game.fighters[e.fighter].pos + Vector2(0, -110), 12, 8.0)
		"draw":
			add({"kind": "ring", "pos": e.pos, "size": 90.0, "life": 14, "col": Ink.GOLD if e.card == 5 else _elem("luck")})
			for i in 6: add({"kind": "spark4", "pos": e.pos + Vector2(randf_range(-30, 30), randf_range(-34, 34)), "vel": Vector2(randf_range(-2, 2), -randf_range(1, 3)), "size": randf_range(8, 15), "life": 18, "col": Ink.GOLD, "spin": 0.1})
		"card":
			# La carta se cobra: sale volando con su palo
			add({"kind": "suit", "pos": e.pos + Vector2(0, -30), "vel": Vector2(0, -4.5), "size": 1.9 if e.card != 5 else 2.6, "life": 34, "drag": 0.9, "seed": e.card})
			add({"kind": "burst", "pos": e.pos, "size": 86.0, "col": [Color("4a78c8"), Color("5a9a48"), Color("d0464a"), Color("f0b83a"), Color("b04ac0")][e.card - 1], "life": 14})
			_chips(e.pos, 10, 12.0)
			if e.card in [3, 5]:
				for i in 8: add({"kind": "spark4", "pos": game.fighters[e.fighter].pos + Vector2(randf_range(-40, 40), -randf_range(10, 190)), "vel": Vector2(0, -3), "size": randf_range(9, 16), "life": 26, "col": Color("ff7a86")})
		"roll":
			if e.what == "slots" and e.roll == 3: _chips(e.pos + Vector2(0, -60), 26, 22.0)
		"cut":
			# Fotogramas sueltos allí donde se corta y donde sigue la escena
			for i in 7:
				add({"kind": "frame", "pos": e.pos + Vector2(randf_range(-34, 34), randf_range(-90, 90)), "vel": Vector2(randf_range(-6, 6), randf_range(-5, 2)), "size": randf_range(13, 24), "life": randi_range(14, 26), "grav": 0.25, "col": glows[e.fighter], "spin": randf_range(-0.2, 0.2)})
			add({"kind": "line_v", "pos": e.pos + Vector2(0, -150), "size": 300.0, "life": 9, "col": Color.WHITE})
		"transform":
			add({"kind": "ink", "pos": e.pos + Vector2(0, -120), "size": 420.0, "life": 46, "col": Color("1a0c22")})
			for k in 3: add({"kind": "ring", "pos": e.pos + Vector2(0, -120), "size": 260.0 + k * 160.0, "life": 30 + k * 10, "col": Color("b066ff")})
			for i in 30:
				add({"kind": "frame", "pos": e.pos + Vector2(0, -110), "vel": Vector2.from_angle(TAU * i / 30.0) * randf_range(6, 20), "size": randf_range(16, 32), "life": randi_range(28, 54), "grav": 0.3, "col": Color("d9722e") if i % 3 == 0 else Color("b066ff"), "spin": randf_range(-0.3, 0.3)})
		"wire":
			add({"kind": "ring", "pos": e.pos, "size": 120.0, "life": 14, "col": _elem("thread")})
			_ribbons(e.pos, 7)
		"doll":
			match e.what:
				"hurt", "break":
					var n := 5 if e.what == "hurt" else 18
					add({"kind": "burst", "pos": e.pos, "size": 40.0 if n == 5 else 84.0, "col": _elem("wood"), "life": 13})
					for i in n:
						add({"kind": "chunk", "pos": e.pos + Vector2(randf_range(-16, 16), randf_range(-20, 20)), "vel": Vector2(e.dir * randf_range(1, 9), -randf_range(3, 13)), "size": randf_range(5, 12), "life": randi_range(18, 34), "grav": 0.7, "col": _elem("wood").lerp(Color("7a5432"), randf()), "spin": 0.2})
				"mend":
					add({"kind": "ring", "pos": e.pos + Vector2(0, -60), "size": 110.0, "life": 18, "col": Ink.GOLD})
					for i in 6: add({"kind": "spark4", "pos": e.pos + Vector2(randf_range(-40, 40), -randf_range(10, 120)), "vel": Vector2(0, -1.5), "size": 12.0, "life": 22, "col": Ink.GOLD, "spin": 0.1})
				"stay", "come":
					add({"kind": "ring", "pos": e.pos + Vector2(0, -4), "size": 74.0, "life": 13, "col": _elem("thread" if e.what == "stay" else "light"), "flat": true})
				"move":
					if e.id in ["roll", "leap", "spin"]:
						for i in 4: _puff(e.pos + Vector2(randf_range(-26, 26), -6), Vector2(randf_range(-4, 4), -randf_range(0.5, 2)), randf_range(9, 16))
		"clutch":
			add({"kind": "ring", "pos": e.pos + Vector2(0, -14), "size": 70.0, "life": 12, "col": _elem("soul"), "flat": true})
			_chunks(e.pos + Vector2(0, -6), 4, 6.0, -PI * 0.5)
		"puddle":
			_splash(e.pos + Vector2(0, -14), 20, 14.0)
			# El chorro que sale del cubo
			var who := game.fighters[e.fighter]
			var mouth := who.pos + Vector2(who.facing * 128, -118)
			for i in 16:
				var fly := randi_range(9, 15)
				var to: Vector2 = e.pos + Vector2(randf_range(-70, 70), -6)
				add({"kind": "drop", "pos": mouth + Vector2(randf_range(-10, 10), randf_range(-14, 14)), "vel": Vector2((to.x - mouth.x) / fly, (to.y - mouth.y) / fly - 0.35 * fly), "grav": 0.7, "drag": 1.0,
					"size": randf_range(9, 19), "life": fly + 3, "col": [_elem("water"), Color("a8e0dc")][i % 2]})
			add({"kind": "ring", "pos": e.pos, "size": 130.0, "life": 18, "col": _elem("water"), "flat": true})
		"slip":
			_splash(e.pos + Vector2(0, -8), 7, 8.0)
		"geyser":
			add({"kind": "geyser", "pos": e.pos, "size": 1.0, "life": 26, "col": _elem("water")})
			_splash(e.pos + Vector2(0, -20), 24, 21.0)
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
		"returned":
			add({"kind": "ring", "pos": e.pos, "size": 46.0, "life": 12, "col": _elem("paper")})
		"caught":
			for i in 5: add({"kind": "spark4", "pos": e.pos + Vector2(randf_range(-14, 14), randf_range(-14, 14)), "vel": Vector2.from_angle(randf() * TAU) * 4.0, "size": 9.0, "life": 14, "col": _elem("paper")})
		"parcel_down":
			for i in 4: _puff(e.pos + Vector2(i * 16 - 24, -4), Vector2(i * 2 - 3, -1), 14.0)
		"parcel_open":
			add({"kind": "burst", "pos": e.pos + Vector2(0, -60), "size": 78.0, "col": PARCEL[e.roll - 1], "life": 13})
			_sheets(e.pos + Vector2(0, -50), 8 if e.roll != 3 else 18, 12.0)
			if e.roll == 2:
				for i in 16: add({"kind": "tongue", "pos": e.pos + Vector2(randf_range(-30, 30), -40), "vel": Vector2(randf_range(-7, 7), -randf_range(6, 17)), "size": randf_range(14, 26), "life": 26, "col": _elem("fire")})
		"dog_bite":
			_sheets(e.pos + Vector2(0, -60), 14, 10.0)
			add({"kind": "burst", "pos": e.pos + Vector2(0, -50), "size": 46.0, "col": _elem("paper"), "life": 11})
		"projectile":
			add({"kind": "ring", "pos": e.pos + Vector2(0, -40 if e.kind in ["wave", "maw"] else 0), "size": 70.0, "life": 12, "col": _elem("dark" if e.kind in ["wave", "maw"] else ("water" if e.kind in ["net", "hook"] else ("volt" if e.kind == "storm" else ("light" if e.kind in ["sun", "beam", "reel", "spot", "cone"] else ("soul" if e.kind in ["soul", "corpse", "parade"] else ("fire" if e.kind in ["flame", "hoop", "firework", "phoenix", "blast"] else ("thread" if e.kind == "strings" else ("luck" if e.kind in ["card", "dice", "slots"] else ("paper" if e.kind in ["letter", "plane", "parcel", "bundle", "dog", "mail"] else "earth")))))))))})


## Cabos de hilo que salen volando.
func _ribbons(at: Vector2, n: int) -> void:
	for i in n:
		add({"kind": "ribbon", "pos": at, "vel": Vector2.from_angle(randf() * TAU) * randf_range(3, 10), "size": randf_range(16, 34), "life": randi_range(14, 26), "grav": 0.3, "col": _elem("thread"), "spin": randf_range(-0.2, 0.2)})


const PARCEL := [Color("d0464a"), Color("ee7a2c"), Color("5fae52")]   # guante, cohetes, factura


## Cartas y papeles que salen volando.
func _sheets(at: Vector2, n: int, force: float) -> void:
	for i in n:
		add({"kind": "sheet", "pos": at + Vector2(randf_range(-20, 20), randf_range(-20, 20)), "vel": Vector2(randf_range(-force, force), -randf_range(force * 0.2, force)), "size": randf_range(11, 18), "life": randi_range(26, 46), "grav": 0.3, "drag": 0.95, "col": _elem("paper"), "spin": randf_range(-0.15, 0.15)})


## Pétalos de cerezo al viento.
func _blossom(at: Vector2, n: int, force: float) -> void:
	for i in n:
		add({"kind": "petal", "pos": at + Vector2(randf_range(-14, 14), randf_range(-14, 14)), "vel": Vector2.from_angle(randf() * TAU) * randf_range(force * 0.3, force), "size": randf_range(7, 13), "life": randi_range(22, 40), "grav": 0.12, "drag": 0.93, "col": _elem("petal"), "spin": randf_range(-0.12, 0.12)})


## Cascotes angulosos.
func _chunks(at: Vector2, n: int, force: float, dir: float) -> void:
	for i in n:
		add({"kind": "chunk", "pos": at + Vector2(randf_range(-26, 26), randf_range(-10, 10)), "vel": Vector2.from_angle(dir + randf_range(-1.2, 1.2)) * randf_range(force * 0.35, force),
			"size": randf_range(7, 16), "life": randi_range(18, 32), "grav": 0.65, "col": _elem("earth").lerp(Color("8b8375"), randf()), "spin": randf_range(-0.2, 0.2)})


func _splash(at: Vector2, n: int, force: float) -> void:
	for i in n:
		add({"kind": "drop", "pos": at, "vel": Vector2.from_angle(randf_range(-PI, 0)) * randf_range(force * 0.4, force), "size": randf_range(5, 13), "life": randi_range(16, 30), "grav": 0.6,
			"col": [_elem("water"), Color("a8e0dc"), Color("2f7f8a")][i % 3]})


func _puff(at: Vector2, v: Vector2, size: float) -> void:
	add({"kind": "puff", "pos": at, "vel": v, "size": size, "life": randi_range(16, 26), "col": Ink.PAPER.darkened(0.06), "drag": 0.88})


func _elem(e: String) -> Color:
	return {"light": Color("f2c14e"), "dark": Color("8a4fc4"), "water": Color("4fb3b8"), "volt": Color("5aa2f5"), "earth": Color("b5703a"), "soul": Color("7fd374"), "fire": Color("ee7a2c"), "petal": Color("ee92ab"), "thread": Color("e8506a"), "wood": Color("c98f52"), "luck": Color("e05ab8"), "paper": Color("f0c84a")}.get(e, Color("d8743a"))


func step(frozen: bool) -> void:
	clock += 1
	# Con destellos suaves, rayos y llamas ondulan cinco veces más despacio
	wob += 0.2 if Acceso.soft() else 1.0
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
		for i in views.size():
			# Quien arde va soltando llamitas
			var g := game.fighters[i]
			if g.burn > 0 and clock % 3 == 0:
				add({"kind": "tongue", "pos": g.pos + Vector2(randf_range(-32, 32), -randf_range(10, 190)), "vel": Vector2(-g.vel.x * 0.1, -randf_range(1.5, 3.5)), "size": randf_range(12, 22) * minf(1.0, 0.4 + g.burn / 120.0), "life": 18, "col": Color("ff9a3c") if game.on("fuego") else glows[1 - i]})
		for p in game.projectiles:
			if p.dying == 0 and clock % 3 == 0 and p.kind not in ["maw", "net", "hook", "storm", "pillar", "colossus", "quake", "rock", "boulder", "soul", "corpse", "parade", "flame", "hoop", "firework", "phoenix", "blast", "strings", "spot", "card", "dice", "slots", "letter", "plane", "parcel", "bundle", "dog", "mail"]:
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
			"rock", "boulder": _rock(p, fade)
			"quake": _quake(p, fade)
			"pillar": _pillar(p, fade)
			"colossus": _colossus(p, fade)
			"soul": _soul(p, fade)
			"flame": _flame(p, fade)
			"hoop": _hoop(p, fade)
			"firework": _firework(p, fade)
			"phoenix": _phoenix(p, fade)
			"blast": _blast(p, fade)
			"strings": _strings(p, fade)
			"reel": _reel(p, fade)
			"spot": _spot(p, fade)
			"cone": _cone(p, fade)
			"card": _card(p, fade)
			"dice": _dice(p, fade)
			"slots": _slot_machine(p, fade)
			"letter": _letter(p, fade)
			"plane": _plane(p, fade)
			"parcel": _parcel(p, fade)
			"bundle": _bundle(p, fade)
			"dog": _dog(p, fade)
			"mail": _mail(p, fade)
			"corpse": _corpse(p, fade)
			"parade": _parade(p, fade)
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
			var s: float = p.size * (1.0 - pow(1.0 - minf(1.0, u * 2.6 + 0.35), 3.0)) * (1.0 - maxf(0.0, u - 0.6) * 1.9) * (1.0 if not Acceso.soft() else 0.72)
			if s > 4.0:
				Ink.shape(self, Ink.star(at, s * 0.5, s * 1.25, 9, p.rot, 0.45, p.seed), p.col, 6.0)
				# En suave, el centro del golpe no es un fogonazo blanco
				draw_colored_polygon(Ink.star(at, s * 0.34, s * 0.82, 9, p.rot + 0.2, 0.4, p.seed + 3), Color("fbf3d9") if not Acceso.soft() else (p.col as Color).lightened(0.3))
		"streak":
			var s: float = p.size * (0.5 + u)
			var n: Vector2 = Vector2.from_angle(p.rot + PI / 2) * 15.0 * (1.0 - u)
			var d: Vector2 = Vector2.from_angle(p.rot)
			draw_colored_polygon(PackedVector2Array([at - d * s * 0.5, at - n, at + d * s, at + n]), Color("fbf3d9") if not Acceso.soft() else (p.col as Color).lightened(0.3))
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
		"geyser":
			# Columna de agua que sube y se deshace
			var h: float = 330.0 * minf(1.0, u * 4.0) * (1.0 - maxf(0.0, u - 0.55) * 2.2)
			var w: float = 62.0 * (1.0 - u * 0.75)
			if h > 8.0:
				for lay: Array in [[1.0, _elem("water")], [0.62, Color("a8e0dc")], [0.28, Color("f2fbf8")]]:
					var pts := PackedVector2Array()
					for i in 9:
						var k := i / 8.0
						pts.append(at + Vector2(-(w * (1.0 - k * 0.35) + sin(wob * 0.9 + i * 1.3) * 6.0) * lay[0], -h * k))
					for i in 9:
						var k := 1.0 - i / 8.0
						pts.append(at + Vector2((w * (1.0 - k * 0.35) + sin(wob * 0.9 + i * 1.7) * 6.0) * lay[0], -h * k))
					if lay[0] == 1.0: Ink.shape(self, pts, lay[1], 6.0)
					else: Ink.fill(self, pts, lay[1])
				for i in 5:
					Ink.ellipse(self, at + Vector2((i - 2) * w * 0.42, -h + 8.0 * sin(wob + i * 2.0)), Vector2(w * 0.36, w * 0.32), Color("d6f2ee"), 4.5)
		"suit":
			var z: float = p.size * (1.0 + 0.5 * maxf(0.0, 1.0 - u * 5.0)) * (1.0 if u < 0.75 else (1.0 - u) * 4.0)
			if z > 0.1:
				Ink.dot(self, at, 24.0 * z, Color(Ink.INK, 0.85))
				Ink.dot(self, at, 21.0 * z, Color("fbf5e6"))
				Puppet.suit(self, at, p.seed, z * 0.8)
		"chip":
			# Ficha de casino dando vueltas
			var s: float = p.size * 1.15 * (1.0 - maxf(0.0, u - 0.65) * 2.6)
			if s > 2.0:
				var flat_ := 0.3 + 0.7 * absf(cos(p.age * 0.3 + p.seed))
				var col: Color = [Color("d0464a"), Color("4a78c8"), Color("f0b83a"), Color("e05ab8")][int(p.seed) % 4]
				Ink.ellipse(self, at, Vector2(s, s * flat_), col, 3.5)
				Ink.disc(self, at, Vector2(s * 0.55, s * 0.55 * flat_), Color("fbf5e6"))
		"frame":
			var s: float = p.size * (1.0 - u * u * 0.6)
			var dir := Vector2.from_angle(p.rot)
			var n := dir.orthogonal() * (0.35 + 0.5 * absf(cos(p.age * 0.25 + p.seed)))
			Ink.shape(self, PackedVector2Array([at - dir * s - n * s, at + dir * s - n * s, at + dir * s + n * s, at - dir * s + n * s]), Color("3a2e2a"), 3.0)
			draw_line(at - dir * s * 0.5, at + dir * s * 0.5, p.col, n.length() * s * 1.1)
		"ribbon":
			var L: float = p.size * (1.0 - u * 0.6)
			var dir := Vector2.from_angle(p.rot + p.seed)
			var line := PackedVector2Array()
			for k in 7: line.append(at + dir * L * (k / 6.0 - 0.5) + dir.orthogonal() * sin(k * 1.4 + p.age * 0.3) * 6.0)
			draw_polyline(line, Color(Ink.INK, 1.0 - u * u), 6.5)
			draw_polyline(line, Color(p.col, 1.0 - u * u), 3.0)
		"sheet":
			# Sobre dando vueltas
			var s: float = p.size * (1.0 - u * u)
			if s > 2.0:
				var d := Vector2.from_angle(p.rot + p.seed)
				var turn_ := cos(p.age * 0.24 + p.seed)
				var n := d.orthogonal() * maxf(0.12, absf(turn_)) * 0.68
				Ink.shape(self, PackedVector2Array([at - d * s - n * s, at + d * s - n * s, at + d * s + n * s, at - d * s + n * s]), Color("fffaf0") if turn_ > 0.0 else Color("e6dcc6"), 3.0)
				if turn_ > 0.35: draw_polyline(PackedVector2Array([at - d * s * 0.9 - n * s * 0.8, at + n * s * 0.15, at + d * s * 0.9 - n * s * 0.8]), Color("b9a888"), 2.0)
		"zzz": Ink.text_center(self, at, "Z", int(p.size * (0.7 + 0.6 * u)), Color(p.col, 1.0 - u), 6)
		"pup": pup(self, at, 1.0 if p.seed == 1 else -1.0, clock, false)
		"petal":
			var s: float = p.size * (1.0 - u * u)
			if s > 2.0:
				var d := Vector2.from_angle(p.rot + p.seed)
				var n := d.orthogonal() * (0.35 + 0.4 * absf(sin(p.age * 0.3 + p.seed)))
				Ink.shape(self, PackedVector2Array([at - d * s, at + n * s, at + d * s * 0.7 + n * s * 0.3, at + d * s * 0.45, at + d * s * 0.7 - n * s * 0.3, at - n * s]), p.col.lightened(0.12 * (int(p.seed) % 3)), 3.0)
		"tongue":
			var s: float = p.size * (1.0 - u * u)
			if s > 3.0:
				Ink.flame(self, at.snapped(Vector2(2, 2)), snappedf(s * 0.62, 2.0), snappedf(s * 1.9, 4.0), p.age / 3 + p.seed, p.col, Color("fff0a8") if p.col.r > p.col.b else Color("e4faff"), 3.0)
		"wisp":
			# Lengüeta de fuego fatuo
			var s: float = p.size * (1.0 - u) * 1.5
			if s > 2.0:
				Ink.ellipse(self, at, Vector2(s * 0.7, s), p.col, 3.0)
				Ink.disc(self, at + Vector2(0, s * 0.25), Vector2(s * 0.35, s * 0.5), Color("eaffdc"))
		"grave":
			# Tumba abierta de la que sale Osario
			var k: float = minf(1.0, u * 6.0) * minf(1.0, (1.0 - u) * 5.0)
			Ink.ellipse(self, at + Vector2(0, 6), Vector2(92, 17) * k, Color("20140f"), 5.0)
			Ink.disc(self, at + Vector2(0, 6), Vector2(66, 10) * k, Color(p.col, 0.6))
			for i in 7:
				Ink.shape(self, Ink.star(at + Vector2((-84 + i * 28) * k, 9 + (i % 2) * 5), 9, 14, 3, i * 1.7, 0.3, i), Color("5b4030"), 3.5)
		"chunk":
			var s: float = p.size * (1.0 - maxf(0.0, u - 0.6) * 2.2)
			if s > 2.0:
				Ink.shape(self, Ink.star(at, s * 0.8, s, 3, p.rot, 0.35, p.seed), p.col, 3.5)
		"zig":
			var L: float = p.size * 1.3
			var dir := Vector2.from_angle(p.seed)
			Ink.bolt(self, at - dir * L * 0.5, at + dir * L * 0.5, 8.0, p.seed + Acceso.tick(p.age, 3), 5.0 * (1.0 - u) + 1.0, Color("ffe45c") if int(p.seed) % 3 == 0 else p.col)
		"line_v":
			draw_line(at, at + Vector2(0, p.size), Color(p.col, 1.0 - u), 4.0)
		"line":
			draw_line(at, at + Vector2(p.size, 0), Color(p.col, 1.0 - u), 4.0)
		"ink":
			var s: float = p.size * (1.0 - pow(1.0 - minf(1.0, u * 2.0), 3.0))
			var pts: Array = []
			for i in 14:
				pts.append(at + Vector2.from_angle(TAU * i / 14.0) * s * (0.6 + 0.55 * Ink.noise(i + p.seed)))
			Ink.fill(self, Ink.smooth(pts, 4), Color(p.col, (0.8 if not Acceso.soft() else 0.4) * (1.0 - u)))
		"rays":
			for i in 14:
				var a: float = TAU * i / 14.0 + p.age * 0.012
				var r: float = p.size * (0.5 + 0.8 * minf(1.0, u * 3.0))
				var col: Color = p.col if i % 2 else Ink.PAPER
				draw_colored_polygon(PackedVector2Array([at, at + Vector2.from_angle(a - 0.12) * r, at + Vector2.from_angle(a + 0.12) * r]), Color(col, (0.62 if not Acceso.soft() else 0.22) * (1.0 - u)))


# --- Proyectiles -------------------------------------------------------------

## Lumen: un sol de goma con cara, en la mejor tradición de los años 30.
func _sun(p: Projectile, fade: float) -> void:
	var s := (0.55 + 0.45 * minf(1.0, p.age / 6.0)) * fade * (1.0 + 0.05 * sin(wob * 0.5))
	if s < 0.08:
		return
	draw_set_transform(p.pos, 0.0, Vector2(p.facing * s, s))
	Ink.dot(self, Vector2.ZERO, 62.0, Color(1.0, 0.86, 0.45, 0.22))
	for i in 3:
		draw_line(Vector2(-44 - i * 6, -20 + i * 20), Vector2(-90 - i * 14 - 10 * sin(wob * 0.6 + i), -20 + i * 20), Color(Ink.INK, 0.8), 4.0)
	Ink.shape(self, Ink.star(Vector2.ZERO, 30.0, 47.0, 10, wob * 0.09), Color("d98a2b"), 5.0)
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
	var b := sin(wob * 0.45) * 6.0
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
			var h: float = lay[0] * open * minf(1.0, 0.5 + u * 7.0) + sin(u * 34.0 - wob * 0.9) * 5.0
			top.append(Vector2(u * L, -h))
			bot.append(Vector2(u * L, h))
		bot.reverse()
		top.append_array(bot)
		Ink.fill(self, top, lay[1])
	for i in 7:
		var x := fposmod(i * 190.0 + wob * 34.0, L)
		draw_line(Vector2(x, -20 + 13 * (i % 4)), Vector2(x + 90, -20 + 13 * (i % 4)), Color("d99a3a"), 4.0)
	var r := 56.0 * open + 5.0 * sin(wob * 0.8)
	Ink.shape(self, Ink.star(Vector2.ZERO, r * 0.78, r * 1.25, 12, wob * 0.13), Color("f0c050"), 6.0)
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


## Piedra lanzada; cargada, un peñasco, y al máximo una bola que rueda con cara de pocos amigos.
func _rock(p: Projectile, fade: float) -> void:
	var r := p.box.size.x * 0.5 * (0.5 + 0.5 * fade)
	if fade < 0.1:
		return
	var at := p.pos if p.kind == "rock" else p.pos + Vector2(0, -r)
	var spin := p.age * (0.16 if p.kind == "rock" else 0.0) * p.facing + (p.pos.x / r if p.kind == "boulder" else 0.0)
	draw_set_transform(at, spin)
	var pts: Array = []
	for i in 10:
		pts.append(Vector2.from_angle(TAU * i / 10.0) * r * (0.9 + 0.22 * Ink.noise(i * 5 + 2)))
	Ink.shape(self, PackedVector2Array(pts), Color("8b8375"), 6.0)
	Ink.blob(self, [Vector2(-r * 0.6, 0), Vector2(-r * 0.4, -r * 0.6), Vector2(r * 0.2, -r * 0.7), Vector2(-r * 0.1, -r * 0.3)], Color("a39a89"), 0.0)
	draw_polyline(PackedVector2Array([Vector2(r * 0.1, r * 0.7), Vector2(r * 0.3, r * 0.3), Vector2(r * 0.1, r * 0.05), Vector2(r * 0.45, -r * 0.2)]), Ink.INK, 3.5)
	if r > 40.0:
		for e: float in [-0.12, 0.36]:
			Ink.ellipse(self, Vector2(r * e, -r * 0.1), Vector2(r * 0.17, r * 0.2), Color("f4eedb"), 4.0)
			Ink.disc(self, Vector2(r * e + 3, -r * 0.07), Vector2(r * 0.08, r * 0.12), Ink.INK)
		draw_line(Vector2(-r * 0.36, -r * 0.44), Vector2(r * 0.08, -r * 0.3), Ink.INK, 6.0)
		draw_line(Vector2(r * 0.2, -r * 0.3), Vector2(r * 0.6, -r * 0.44), Ink.INK, 6.0)
	draw_set_transform(Vector2.ZERO)
	if p.kind == "boulder" and clock % 4 == 0 and p.dying == 0:
		_puff(p.pos + Vector2(-p.facing * r * 0.7, -6), Vector2(-p.facing * 2.0, -1.0), randf_range(10, 18))


## Temblor: picos de roca que avanzan levantando el suelo.
func _quake(p: Projectile, fade: float) -> void:
	draw_set_transform(p.pos, 0.0, Vector2(p.facing, 1))
	for i in 4:
		var h := (74.0 - i * 15.0) * fade * (0.75 + 0.25 * sin(wob * 0.9 + i * 2.0))
		if h < 4.0:
			continue
		var x := 22.0 - i * 27.0
		Ink.shape(self, PackedVector2Array([Vector2(x - 17, 3), Vector2(x - 5, -h * 0.65), Vector2(x + 9, -h), Vector2(x + 14, -h * 0.4), Vector2(x + 19, 3)]), Color("b5703a") if i % 2 else Color("8b8375"), 5.0)
	draw_set_transform(Vector2.ZERO)
	if clock % 3 == 0 and p.dying == 0:
		_chunks(p.pos + Vector2(0, -10), 1, 8.0, -PI * 0.5)


## Pilar: una columna tallada con carita de moái que brota del suelo.
func _pillar(p: Projectile, fade: float) -> void:
	var wait := p.delay > 0 and p.age < p.delay
	var up := 0.0 if wait else minf(1.0, float(p.age - p.delay + 1) / 4.0) * fade
	draw_set_transform(p.pos, 0.0, Vector2(p.facing, 1))
	if wait:
		# Aviso: el suelo se agrieta
		for i in 5:
			var a := -PI + i * PI / 4.0
			draw_line(Vector2.ZERO, Vector2(cos(a) * 60, 6 + sin(a) * 5.0), Ink.INK, 4.0)
		return
	var h := p.box.size.y * up
	var w := p.box.size.x * 0.5
	if h < 10.0:
		return
	Ink.shape(self, PackedVector2Array([Vector2(-w - 6, 5), Vector2(-w, -h * 0.5), Vector2(-w * 0.86, -h), Vector2(w * 0.86, -h), Vector2(w, -h * 0.5), Vector2(w + 6, 5)]), Color("8b8375"), 6.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-w + 2, 2), Vector2(-w * 0.82, -h + 5), Vector2(-w * 0.45, -h + 5), Vector2(-w * 0.5, 2)]), Color("5e574d"))
	Ink.shape(self, PackedVector2Array([Vector2(-w * 0.95, -h + 2), Vector2(-w * 0.8, -h - 24), Vector2(w * 0.8, -h - 24), Vector2(w * 0.95, -h + 2)]), Color("93503c"), 5.0)
	# Ceño, nariz y boca
	var fy := -h + 26.0
	draw_line(Vector2(-w * 0.55, fy), Vector2(w * 0.8, fy), Ink.INK, 9.0)
	for e: float in [-0.12, 0.5]:
		Ink.disc(self, Vector2(w * e, fy + 13), Vector2(7, 7), Color("f4eedb"))
		Ink.dot(self, Vector2(w * e + 2, fy + 14), 3.5, Ink.INK)
	Ink.shape(self, PackedVector2Array([Vector2(w * 0.12, fy + 4), Vector2(w * 0.34, fy + 4), Vector2(w * 0.62, fy + 36), Vector2(w * 0.05, fy + 36)]), Color("a39a89"), 4.0)
	draw_line(Vector2(-w * 0.2, fy + 50), Vector2(w * 0.65, fy + 50), Ink.INK, 5.0)
	for i in 5:
		Ink.shape(self, Ink.star(Vector2(-w - 14 + i * (w * 2 + 28) / 4.0, 2), 13, 18, 3, i * 1.3, 0.3, i), Color("b5703a"), 4.0)


## El Despertar: una cabeza colosal se desploma desde el cielo.
func _colossus(p: Projectile, fade: float) -> void:
	if colossus == null:
		colossus = Puppet.new(self, CharacterData.load_by_key("toki"), 0)
	var fall := clampf(float(p.age) / p.delay, 0.0, 1.0)
	var y := -900.0 * (1.0 - fall * fall)
	draw_set_transform(Vector2.ZERO)
	Ink.disc(self, p.pos + Vector2(0, 5), Vector2(40 + 130 * fall, 6 + 14 * fall), Color(0.1, 0.07, 0.06, 0.55))
	if fade < 0.08:
		return
	var s := 3.0
	var squash := 1.0 + 0.12 * maxf(0.0, 1.0 - absf(p.age - p.delay - 2) / 5.0)
	# "head" dibuja con el mentón en y = 48
	draw_set_transform_matrix(Transform2D(0.0, Vector2(s * p.facing * squash, s * fade / squash), 0.0, p.pos + Vector2(-10.0 * p.facing, y + 8.0 - 48.0 * s * fade / squash)))
	colossus.head("shout" if fall < 1.0 else "angry", clock)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if p.age == p.delay and p.hitstop == 0:
		_chunks(p.pos + Vector2(-90, -10), 9, 17.0, -PI * 0.6)
		_chunks(p.pos + Vector2(90, -10), 9, 17.0, -PI * 0.4)


# --- El fuego de Flambé ------------------------------------------------------

func _hot(p: Projectile) -> Array:
	var g: Color = glows[p.owner.index]
	return [Color("ee7a2c"), Color("ffd35e"), Color("fff6cf")] if g.r > g.b else [Color("3f8fe0"), Color("8fd8ff"), Color("f0fcff")]


## Llamarada: una lengua de fuego que se ensancha desde la boca.
func _flame(p: Projectile, fade: float) -> void:
	var v := views[p.owner.index]
	var mouth: Vector2 = p.pos + Vector2(p.facing * 40, -152)
	if v.f.state == Fighter.St.ATTACK:
		mouth = v.xform() * (v.puppet.shoulder(v.pose) + Vector2(32, -30))
	if fade < 0.3:
		return
	var L := (p.box.end.x - 20.0) * minf(1.0, p.age / 5.0) * (0.4 + 0.6 * fade)
	draw_set_transform(mouth, 0.0, Vector2(p.facing, 1))
	var cols := _hot(p)
	for k in 3:
		var s: float = [1.0, 0.7, 0.4][k]
		var pts: Array = [Vector2(0, -5 * s)]
		for i in range(1, 6): pts.append(Vector2(L * s * i / 5.0, -(12.0 + 46.0 * i / 5.0) * s * fade - 11.0 * sin(wob * 0.7 + i * 1.9 + k)))
		pts.append(Vector2(L * s * 1.08, 4.0 * sin(wob * 0.9)))
		for i in range(5, 0, -1): pts.append(Vector2(L * s * i / 5.0, (10.0 + 34.0 * i / 5.0) * s * fade + 9.0 * sin(wob * 0.8 + i * 2.3 + k)))
		pts.append(Vector2(0, 5 * s))
		var line := Ink.smooth(pts, 3)
		Ink.fill(self, line, cols[k])
		if k == 0: Ink.stroke(self, line, 6.0, Ink.INK, true, false)
	draw_set_transform(Vector2.ZERO)
	if clock % 2 == 0 and p.dying == 0:
		add({"kind": "tongue", "pos": mouth + Vector2(p.facing * L * randf_range(0.5, 1.0), randf_range(-40, 30)), "vel": Vector2(p.facing * 3.0, -3.0), "size": randf_range(12, 20), "life": 16, "col": cols[0]})


## Aro de Fuego: la mitad trasera se pinta aparte para que parezca que se atraviesa.
func _hoop(p: Projectile, fade: float) -> void:
	var s := minf(1.0, p.age / 8.0) * fade
	if s < 0.1:
		return
	if p.dying == 0 and p.life - p.age < 90 and Acceso.blink(clock, 10, 4, false):
		return      # avisa de que se apaga
	var cols := _hot(p)
	var at := p.pos
	Ink.disc(self, Vector2(at.x, 6), Vector2(34 * s, 7), Color(cols[0], 0.4))
	draw_line(Vector2(at.x, 0), at + Vector2(0, 88 * s), Ink.INK, 9.0)
	draw_line(Vector2(at.x, 0), at + Vector2(0, 88 * s), Color("c9a26a"), 4.0)
	var r := Vector2(36, 88) * s
	for pass_: Array in [[Ink.INK, 15.0], [Color("c9a26a"), 7.0]]:
		draw_polyline(Ink.ellipse_points(at, r, 28) + PackedVector2Array([at + Vector2(r.x, 0)]), pass_[0], pass_[1])
	for i in 11:
		var a := TAU * i / 11.0 + 0.2
		Ink.flame(self, at + Vector2(cos(a), sin(a)) * r + Vector2(0, 6), 10.0 * s, 32.0 * s, Acceso.tick(clock, 3) + i, cols[0], cols[1], 4.0)


## Función de Gala: una cruceta gigante baja del telar y mueve al rival como a un muñeco.
func _strings(p: Projectile, fade: float) -> void:
	var o := p.owner.opp
	var down := FighterView.ease_t("o", minf(1.0, p.age / 10.0)) * fade
	var last := p.hits_left <= 1
	var beat := (p.age / 8) % 2
	var tilt := (0.34 if beat == 0 else -0.34) * minf(1.0, p.age / 12.0)
	var top := Vector2(p.pos.x, lerpf(-900.0, -455.0 + (46.0 if last else 0.0), down))
	var held_ := o.in_hitstun() and absf(o.pos.x - p.pos.x) < 150.0
	var red := _elem("thread")
	Ink.disc(self, p.pos + Vector2(0, 5), Vector2(92, 13) * down, Color(red, 0.45))
	var turn := Transform2D(tilt, top)
	for i in 5:
		var a: Vector2 = turn * Vector2((i - 2) * 58.0, 8)
		var b := p.pos + Vector2((i - 2) * 34.0, -30.0 - 26.0 * (i % 2) + 12.0 * sin(wob * 0.2 + i))
		if held_:
			b = o.pos + [Vector2(-46, -120), Vector2(-20, -20), Vector2(0, -200), Vector2(24, -20), Vector2(50, -130)][i]
		var line := PackedVector2Array()
		for k in 9:
			var u := k / 8.0
			line.append(a.lerp(b, u) + Vector2(sin(u * 9.0 + wob * 0.8) * (3.0 if held_ else 10.0) * sin(u * PI), 0))
		draw_polyline(line, Ink.INK, 8.0)
		draw_polyline(line, red, 4.0)
		draw_polyline(line, Color("ffe9e4"), 1.5)
		if not held_: Ink.arc(self, b + Vector2(0, 8), 8.0, 0, TAU, 12, red, 4.0)
	# La cruceta, con una mano enguantada en cada extremo
	draw_set_transform_matrix(turn)
	for q: Array in [[Vector2(-150, 0), Vector2(150, 0)], [Vector2(0, -46), Vector2(0, 38)]]:
		draw_line(q[0], q[1], Ink.INK, 36.0)
		draw_line((q[0] as Vector2) * 0.96, (q[1] as Vector2) * 0.96, Color("b98d5a"), 24.0)
		draw_line((q[0] as Vector2) * 0.9 + Vector2(-5, -6), (q[1] as Vector2) * 0.9 + Vector2(-5, -6), Color("dcb884"), 5.0)
	Ink.ellipse(self, Vector2.ZERO, Vector2(17, 17), Color("e2b04a"), 5.0)
	for s: float in [-1.0, 1.0]:
		var h := Vector2(118 * s, -4)
		draw_line(h + Vector2(0, -26), h + Vector2(12 * s, -190), Ink.INK, 58.0)
		draw_line(h + Vector2(0, -26), h + Vector2(12 * s, -190), Color("463a57"), 46.0)
		draw_line(h + Vector2(-27, -36), h + Vector2(27, -36), Color("c43a50"), 12.0)
		Ink.ellipse(self, h, Vector2(33, 29), Color("efe6d4"), 6.0)
		for k in 3: draw_line(h + Vector2(-14 + k * 13, 4), h + Vector2(-14 + k * 13, 22), Ink.INK, 4.0)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _chips(at: Vector2, n: int, force: float) -> void:
	for i in n:
		add({"kind": "chip", "pos": at + Vector2(randf_range(-20, 20), randf_range(-12, 12)), "vel": Vector2.from_angle(randf_range(-PI, 0)) * randf_range(force * 0.35, force), "size": randf_range(7, 12), "life": randi_range(26, 46), "grav": 0.7, "drag": 0.97, "col": Color.WHITE})


## Naipes que cortan el aire; el trío va en abanico.
func _card(p: Projectile, fade: float) -> void:
	var s := (0.7 + 0.3 * minf(1.0, p.age / 4.0)) * fade
	if s < 0.1:
		return
	var dir := p.vel.normalized() if p.vel != Vector2.ZERO else Vector2(p.facing, 0)
	for i in 3: draw_line(p.pos - dir * (26 + i * 20) + dir.orthogonal() * (i - 1) * 14.0, p.pos - dir * (66 + i * 26) + dir.orthogonal() * (i - 1) * 14.0, Color(Ink.INK, 0.6 * fade), 3.5)
	var n := p.hits_left if p.dying == 0 else 1
	for i in n:
		var spin := wob * 0.55 + i * 2.1
		var flat_ := cos(spin)
		var at := p.pos + dir.orthogonal() * (i - (n - 1) / 2.0) * 26.0 - dir * absf(i - (n - 1) / 2.0) * 14.0
		var w := dir * 25.0 * s
		var h := dir.orthogonal() * maxf(4.0, 17.0 * absf(flat_)) * s
		Ink.shape(self, PackedVector2Array([at - w - h, at + w - h, at + w + h, at - w + h]), Color("fbf5e6") if flat_ > 0.0 else Color("a02f72"), 4.5)
		if flat_ > 0.45: Puppet.suit(self, at, 1 + (i + p.src.length() + int(p.scale * 10)) % 4, 0.6 * s, dir.angle())


## Sobre visto de lado, con su lacre. De vuelta trae el sello de «devuelto».
func _letter(p: Projectile, fade: float) -> void:
	var s := (0.7 + 0.3 * minf(1.0, p.age / 4.0)) * fade
	if s < 0.1: return
	var dir := float(p.facing)
	for i in 3: draw_line(p.pos + Vector2(-dir * (34 + i * 12), (i - 1) * 13.0), p.pos + Vector2(-dir * (66 + i * 16), (i - 1) * 13.0), Color(Ink.INK, 0.6 * fade), 3.5)
	var near := clampf(float(p.age - p.turn + 7) / 14.0, 0.0, 1.0)      # el giro, como una moneda
	var flat_ := absf(cos(near * PI))
	var x := Transform2D(sin(wob * 0.3) * 0.08, Vector2(maxf(0.15, flat_) * dir, 1.0) * s, 0.0, p.pos)
	Ink.shape(self, x * PackedVector2Array([Vector2(-34, -22), Vector2(34, -22), Vector2(34, 22), Vector2(-34, 22)]), Color("fffaf0") if not p.back else Color("ffe9b8"), 5.0)
	draw_polyline(x * PackedVector2Array([Vector2(-31, -19), Vector2(0, 5), Vector2(31, -19)]), Color("b9a888"), 3.0)
	for y: float in [-19.0, 19.0]:
		for k in 5: draw_line(x * Vector2(-29 + k * 13, y), x * Vector2(-22 + k * 13, y), Color("d0464a") if k % 2 else Color("3f6fb8"), 3.5)
	Ink.ellipse(self, x * Vector2(0, 5), Vector2(8, 8) * s, Color("c03a3a"), 3.0)
	if p.back: Ink.arc(self, x * Vector2(-17, 5), 8.0 * s, 0.4, TAU - 0.6, 10, Color("c03a3a"), 3.0)


func _plane(p: Projectile, fade: float) -> void:
	var s := (0.7 + 0.3 * minf(1.0, p.age / 4.0)) * fade
	if s < 0.1: return
	var x := Transform2D(p.vel.angle() + sin(wob * 0.22) * 0.1, Vector2(s, s), 0.0, p.pos)
	for i in 2: draw_line(x * Vector2(-40 - i * 10, -8 + i * 16), x * Vector2(-74 - i * 14, -8 + i * 16), Color(Ink.INK, 0.55 * fade), 3.5)
	Ink.shape(self, x * PackedVector2Array([Vector2(42, 0), Vector2(-34, -28), Vector2(-22, -4)]), Color("fffaf0"), 5.0)
	Ink.shape(self, x * PackedVector2Array([Vector2(42, 0), Vector2(-22, -4), Vector2(-20, 14)]), Color("cfc4ae"), 4.5)
	Ink.shape(self, x * PackedVector2Array([Vector2(42, 0), Vector2(-20, 5), Vector2(-34, 24)]), Color("eee4d0"), 4.5)


static func _box(c: CanvasItem, x: Transform2D, r: float, ribbon: Color) -> void:
	Ink.shape(c, x * PackedVector2Array([Vector2(-r, -r), Vector2(r, -r), Vector2(r, r), Vector2(-r, r)]), Color("c99a62"), 5.0)
	c.draw_colored_polygon(x * PackedVector2Array([Vector2(-r + 4, r - 11), Vector2(r - 4, r - 11), Vector2(r - 4, r - 4), Vector2(-r + 4, r - 4)]), Color("a87c48"))
	c.draw_line(x * Vector2(0, -r), x * Vector2(0, r), Ink.INK, 13.0)
	c.draw_line(x * Vector2(-r, 0), x * Vector2(r, 0), Ink.INK, 13.0)
	c.draw_line(x * Vector2(0, -r), x * Vector2(0, r), ribbon, 7.0)
	c.draw_line(x * Vector2(-r, 0), x * Vector2(r, 0), ribbon, 7.0)
	for q: float in [-1.0, 1.0]: Ink.shape(c, x * PackedVector2Array([Vector2(0, -r), Vector2(17 * q, -r - 15), Vector2(20 * q, -r - 2)]), ribbon, 4.0)
	Ink.ellipse(c, x * Vector2(0, -r - 2), Vector2(5, 5), ribbon.lightened(0.2), 3.0)


## Paquete: vuela dando tumbos, espera, tiembla y se abre.
func _parcel(p: Projectile, fade: float) -> void:
	var rib: Color = PARCEL[clampi(p.roll, 1, 3) - 1]
	var r := 29.0
	if not p.shut:
		_surprise(p, fade)
		return
	if fade < 0.1: return
	if p.grav > 0.0:
		_box(self, Transform2D(p.age * 0.16 * p.facing, p.pos + Vector2(0, -r)), r * fade, rib)
		return
	var shake := Vector2.ZERO
	var grow := 1.0
	if p.fuse > 0:
		shake = Vector2(sin(wob * 2.3) * 4.0, 0)
		grow = 1.0 + 0.02 * p.fuse
	elif clock % 90 < 12: shake.x = sin(clock * 1.4) * 2.0            # algo se mueve dentro
	Ink.disc(self, p.pos + Vector2(0, 5), Vector2(40, 8), Color(0.1, 0.07, 0.08, 0.35 * fade))
	_box(self, Transform2D(0.0, p.pos + shake + Vector2(0, -r * grow)), r * grow * fade, rib)
	if p.fuse > 0: Ink.text_center(self, p.pos + Vector2(0, -r * 2 - 34), "!", 46, Color("ffd97a"), 10)


func _surprise(p: Projectile, fade: float) -> void:
	var u := clampf((p.fuse - Projectile.FUSE + p.age - (p.life - 12)) / 12.0 + p.dying / 14.0, 0.0, 1.0)
	var pop := 1.0 - pow(1.0 - minf(1.0, u * 2.4), 3.0)
	var at := p.pos
	# Caja abierta
	Ink.shape(self, PackedVector2Array([at + Vector2(-31, -34), at + Vector2(31, -34), at + Vector2(29, 0), at + Vector2(-29, 0)]), Color("c99a62"), 5.0)
	for q: float in [-1.0, 1.0]: Ink.shape(self, PackedVector2Array([at + Vector2(31 * q, -34), at + Vector2(54 * q, -50), at + Vector2(48 * q, -28)]), Color("a87c48"), 4.5)
	if fade < 0.15: return
	match p.roll:
		1:
			# Guante de boxeo con muelle
			var top := at + Vector2(0, -40 - 165 * pop)
			var z := PackedVector2Array()
			for i in 11: z.append(at.lerp(top, i / 10.0) + Vector2(0 if i in [0, 10] else (15 if i % 2 else -15), -30 * (1.0 - i / 10.0)))
			draw_polyline(z, Ink.INK, 10.0)
			draw_polyline(z, Color("b8c2cc"), 5.0)
			Ink.shape(self, PackedVector2Array([top + Vector2(-20, 6), top + Vector2(20, 6), top + Vector2(22, 22), top + Vector2(-22, 22)]), Color("f6efda"), 5.0)
			Ink.blob(self, [top + Vector2(-26, 6), top + Vector2(-32, -22), top + Vector2(-14, -48), top + Vector2(18, -48), top + Vector2(34, -24), top + Vector2(26, 6)], Color("d0464a"), 6.0)
			Ink.blob(self, [top + Vector2(-34, -6), top + Vector2(-46, -20), top + Vector2(-36, -34), top + Vector2(-20, -22), top + Vector2(-20, -6)], Color("d0464a"), 5.0)
			Ink.arc(self, top + Vector2(6, -26), 15.0, PI * 1.2, PI * 1.8, 6, Color("f2a0a0"), 4.0)
		2:
			for k in 5:
				var a := -PI / 2 + (k - 2) * 0.32
				var tip := at + Vector2(0, -30) + Vector2.from_angle(a) * (60.0 + 170.0 * pop)
				draw_line(at + Vector2(0, -30), tip, Color(1.0, 0.85, 0.5, 0.7 * fade), 5.0)
				Ink.shape(self, Ink.star(tip, 9.0, (20.0 + 26.0 * pop) * fade, 8, k, 0.2, k), [Color("ee7a2c"), Color("ffd75e"), Color("d0464a")][k % 3], 4.5)
		3:
			# Una factura larguísima
			var h := 40.0 + 190.0 * pop
			var pts: Array = []
			for i in 9: pts.append(at + Vector2(-34 + 7.0 * sin(i * 1.1 + wob * 0.3), -26 - h * i / 8.0))
			for i in 9: pts.append(at + Vector2(34 + 7.0 * sin((8 - i) * 1.1 + wob * 0.3), -26 - h * (8 - i) / 8.0))
			Ink.shape(self, PackedVector2Array(pts), Color("fffaf0"), 5.0)
			for i in 6:
				var y := -40.0 - h * (i + 0.6) / 7.5
				var o := 7.0 * sin((i + 0.6) * 1.2 + wob * 0.3)
				draw_line(at + Vector2(-24 + o, y), at + Vector2((8 if i % 2 else 16) + o, y), Color("8a7a70"), 3.5)
				draw_line(at + Vector2(20 + o, y), at + Vector2(26 + o, y), Color("c03a3a"), 3.5)
			Ink.text_center(self, at + Vector2(4, -h + 6), "$", 30, Color("5fae52"), 6)


func _bundle(p: Projectile, fade: float) -> void:
	if fade < 0.1: return
	for i in 3: draw_line(p.pos + Vector2(-22 + i * 22, -48), p.pos + Vector2(-22 + i * 22, -86 - (i % 2) * 18), Color(Ink.INK, 0.5 * fade), 4.0)
	_box(self, Transform2D(sin(p.age * 0.3) * 0.12, p.pos), 33.0 * fade, Color("3f6fb8"))


func _dog(p: Projectile, fade: float) -> void:
	if fade < 0.2: return
	Ink.disc(self, Vector2(p.pos.x, 5), Vector2(44, 8), Color(0.1, 0.07, 0.08, 0.35 * fade))
	for i in 3: draw_line(p.pos + Vector2(-p.facing * (58 + i * 12), -14 - i * 15), p.pos + Vector2(-p.facing * (92 + i * 16), -14 - i * 15), Color(Ink.INK, 0.5 * fade), 3.5)
	pup(self, p.pos, p.facing, clock, p.dying == 0)
	if clock % 5 == 0 and p.dying == 0: _puff(Vector2(p.pos.x - p.facing * 40, -4), Vector2(-p.facing * 2, -1), 10.0)


## Remite: un ratonero blanco y canela, todo dientes y alegría.
static func pup(c: CanvasItem, at: Vector2, dir: float, t: int, bark: bool) -> void:
	var white := Color("fbf6ea")
	var tan_ := Color("c0793a")
	var k := t * 0.55
	var hop := -8.0 * absf(sin(k))
	var o := at + Vector2(0, hop)
	var P := func(x: float, y: float) -> Vector2: return o + Vector2(x * dir, y)
	# Patas al galope
	for q: Array in [[-24.0, 0.0], [-17.0, 0.7], [17.0, PI], [24.0, PI + 0.7]]:
		var swing := sin(k + float(q[1])) * 20.0
		var foot := at + Vector2((float(q[0]) + swing) * dir, -3.0 - 8.0 * maxf(0.0, cos(k + float(q[1]))))
		var root: Vector2 = P.call(q[0], -26.0)
		c.draw_line(root, foot, Ink.INK, 13.0)
		Ink.dot(c, foot, 6.5, Ink.INK)
		c.draw_line(root, foot, white, 7.0)
		Ink.dot(c, foot, 3.6, white)
	# Rabo
	var wag := sin(t * 0.9) * 9.0
	Ink.brush(c, PackedVector2Array([P.call(-32.0, -38.0), P.call(-44.0, -52.0 + wag * 0.3), P.call(-46.0 + wag * 0.4, -66.0)]), 12.0, Ink.INK)
	Ink.brush(c, PackedVector2Array([P.call(-32.0, -38.0), P.call(-44.0, -52.0 + wag * 0.3), P.call(-46.0 + wag * 0.4, -66.0)]), 6.5, tan_)
	# Cuerpo y mancha
	Ink.blob(c, [P.call(-36.0, -34.0), P.call(-24.0, -50.0), P.call(8.0, -50.0), P.call(30.0, -46.0), P.call(34.0, -28.0), P.call(20.0, -18.0), P.call(-20.0, -20.0)], white, 5.0)
	Ink.blob(c, [P.call(-28.0, -36.0), P.call(-20.0, -47.0), P.call(0.0, -47.0), P.call(-4.0, -34.0), P.call(-18.0, -30.0)], tan_, 0.0)
	# Cabeza
	var h: Vector2 = P.call(38.0, -58.0)
	var H := func(x: float, y: float) -> Vector2: return h + Vector2(x * dir, y)
	Ink.blob(c, [H.call(-20.0, 2.0), H.call(-14.0, -18.0), H.call(6.0, -20.0), H.call(18.0, -8.0), H.call(36.0, -4.0), H.call(36.0, 8.0), H.call(14.0, 14.0), H.call(-10.0, 15.0)], white, 5.0)
	var open_ := 6.0 + 5.0 * absf(sin(t * 0.5)) if bark else 3.0
	Ink.blob(c, [H.call(6.0, 11.0), H.call(33.0, 9.0), H.call(30.0, 11.0 + open_), H.call(12.0, 14.0 + open_)], Color("6a1c28"), 4.0)
	Ink.blob(c, [H.call(14.0, 12.0 + open_ * 0.5), H.call(24.0, 12.0 + open_ * 0.5), H.call(20.0, 20.0 + open_)], Color("f08a94"), 0.0)
	for x: float in [12.0, 20.0, 28.0]: c.draw_colored_polygon(PackedVector2Array([H.call(x - 3.0, 9.0), H.call(x + 3.0, 9.0), H.call(x, 14.0)]), Color("fffdf6"))
	Ink.blob(c, [H.call(-17.0, -2.0), H.call(-12.0, -16.0), H.call(4.0, -18.0), H.call(8.0, -4.0), H.call(-4.0, 4.0)], tan_, 0.0)
	Ink.disc(c, H.call(2.0, -6.0), Vector2(5.0, 6.5), Color("fffdf6"))
	Ink.dot(c, H.call(3.5, -5.0), 3.2, Ink.INK)
	c.draw_line(H.call(-5.0, -14.0), H.call(8.0, -11.0), Ink.INK, 3.5)
	Ink.ellipse(c, H.call(36.0, -4.0), Vector2(5.5, 4.5), Ink.INK, 0.0)
	# Oreja al viento y collar con su sello
	Ink.blob(c, [H.call(-8.0, -15.0), H.call(-22.0, -28.0 + 4.0 * sin(k * 2.0)), H.call(-34.0, -20.0 + 6.0 * sin(k * 2.0)), H.call(-18.0, -6.0)], tan_, 4.5)
	c.draw_line(H.call(-19.0, 0.0), H.call(-10.0, 15.0), Ink.INK, 10.0)
	c.draw_line(H.call(-19.0, 1.0), H.call(-10.0, 14.0), Color("d0464a"), 5.0)
	Ink.shape(c, PackedVector2Array([H.call(-14.0, 13.0), H.call(-4.0, 12.0), H.call(-3.0, 22.0), H.call(-13.0, 23.0)]), Color("f2c230"), 3.0)


## Correo Urgente: una ola de sobres, con Remite haciendo surf en la cresta.
func _mail(p: Projectile, fade: float) -> void:
	var grow := minf(1.0, p.age / 7.0) * fade
	if grow < 0.05: return
	var dir := float(p.facing)
	var top := 250.0 * grow
	Ink.disc(self, p.pos + Vector2(0, 6), Vector2(185, 15), Color(0.1, 0.07, 0.08, 0.35 * grow))
	# La cresta, y Remite encima
	pup(self, p.pos + Vector2(dir * 34, -top + 4 + 5 * sin(wob * 0.3)), dir, clock, true)
	var body: Array = []
	for q: Array in [[-178, 0], [-150, -0.3], [-104, -0.62], [-50, -0.86], [10, -1.0], [70, -0.94], [112, -0.68], [104, -0.5], [146, -0.34], [166, 0]]:
		body.append(p.pos + Vector2(q[0] * dir, q[1] * top + (4.0 * sin(wob * 0.4 + q[0] * 0.05) if q[1] != 0 else 0.0)))
	Ink.blob(self, body, Color("e6dcc6"), 7.0)
	for i in 34:
		# Los sobres giran con la ola
		var a := Ink.noise(i * 7)
		var px_ := fposmod(a * 320.0 + wob * (3.0 + 3.0 * Ink.noise(i)), 320.0) - 158.0
		var roof := 1.0 - pow(absf(px_ - 20.0) / 190.0, 2.0)
		var at := p.pos + Vector2(px_ * dir, -top * roof * (0.08 + 0.86 * Ink.noise(i * 3 + 1)))
		var x := Transform2D((Ink.noise(i * 5) - 0.5) * 1.6 + sin(wob * 0.12 + i) * 0.3, Vector2(grow, grow), 0.0, at)
		Ink.shape(self, x * PackedVector2Array([Vector2(-25, -16), Vector2(25, -16), Vector2(25, 16), Vector2(-25, 16)]), [Color("fffaf0"), Color("f6ead0"), Color("dfe9f2"), Color("ffe3a8")][i % 4], 4.0)
		draw_polyline(x * PackedVector2Array([Vector2(-22, -13), Vector2(0, 4), Vector2(22, -13)]), Color("b9a888"), 2.5)
		if i % 3 == 0: Ink.dot(self, x * Vector2(0, 4), 5.0 * grow, Color("c03a3a"))
	if clock % 2 == 0 and p.dying == 0:
		add({"kind": "sheet", "pos": p.pos + Vector2(randf_range(-120, 150) * dir, -randf_range(60, 220)), "vel": Vector2(-dir * randf_range(0, 7), -randf_range(3, 10)), "size": randf_range(12, 19), "life": 34, "grav": 0.25, "col": _elem("paper"), "spin": 0.1})


## Dado gigante: la cara que enseña es la que vale.
func _dice(p: Projectile, fade: float) -> void:
	var s := (0.6 + 0.4 * minf(1.0, p.age / 5.0)) * fade
	if s < 0.1:
		return
	var ang := snappedf(p.age * 0.13 * p.facing, 0.1)
	var x := Transform2D(ang, Vector2(s, s), 0.0, p.pos)
	var hot := p.roll == 6
	if hot: Ink.dot(self, p.pos, 72.0 * s, Color(1.0, 0.85, 0.4, 0.3 + 0.1 * sin(wob * 0.5)))
	var r := 36.0
	# Canto en sombra y cara
	Ink.shape(self, x * PackedVector2Array([Vector2(-r - 7, -r + 6), Vector2(-r, -r), Vector2(r, -r), Vector2(r, r), Vector2(r - 7, r + 7), Vector2(-r - 7, r + 7)]), Color("b9a98e"), 5.5)
	Ink.shape(self, x * PackedVector2Array([Vector2(-r, -r), Vector2(r, -r), Vector2(r, r), Vector2(-r, r)]), Color("ffe9a8") if hot else Color("fbf5e6"), 4.0)
	var pips: Array = [[Vector2.ZERO], [Vector2(-1, -1), Vector2(1, 1)], [Vector2(-1, -1), Vector2.ZERO, Vector2(1, 1)], [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)],
		[Vector2(-1, -1), Vector2(1, -1), Vector2.ZERO, Vector2(-1, 1), Vector2(1, 1)], [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(1, 1)]][clampi(p.roll, 1, 6) - 1]
	for q: Vector2 in pips:
		Ink.dot(self, x * (q * 18.0), 7.5 * s if p.roll > 1 else 13.0 * s, Color("c0304a") if p.roll in [1, 6] else Ink.INK)


## Todo o Nada: una tragaperras cae del techo con los rodillos girando.
func _slot_machine(p: Projectile, fade: float) -> void:
	var u := clampf(float(p.age) / maxf(1.0, p.delay), 0.0, 1.0)
	var down := p.age >= p.delay
	var y := lerpf(-1000.0, 0.0, u * u)
	if not down: Ink.disc(self, p.pos + Vector2(0, 5), Vector2(110 * u, 17 * u), Color(0.1, 0.05, 0.1, 0.55))
	var jolt := Vector2(sin(wob * 2.1) * 4.0 * Acceso.shake(), 0) if down and p.age < p.delay + 14 else Vector2.ZERO
	var o := p.pos + Vector2(0, y) + jolt
	var win := p.roll
	if win == 3 and down:
		for i in 10:
			var a := TAU * i / 10.0 + wob * 0.03
			draw_colored_polygon(PackedVector2Array([o + Vector2(0, -190), o + Vector2(0, -190) + Vector2.from_angle(a - 0.1) * 420.0, o + Vector2(0, -190) + Vector2.from_angle(a + 0.1) * 420.0]), Color(1.0, 0.86, 0.4, 0.4 * fade))
	var body := Color("a02f72").lerp(Color("e2b04a"), 0.5 + 0.5 * sin(clock * (0.5 if not Acceso.soft() else 0.06))) if win == 3 and down else Color("a02f72")
	body.a = fade
	Ink.blob(self, [o + Vector2(-98, 0), o + Vector2(-98, -250), o + Vector2(-70, -318), o + Vector2(0, -342), o + Vector2(70, -318), o + Vector2(98, -250), o + Vector2(98, 0)], body, 8.0)
	draw_rect(Rect2(o + Vector2(-84, -98), Vector2(168, 22)), Color("e2b04a", fade))
	draw_rect(Rect2(o + Vector2(-60, -62), Vector2(120, 42)), Ink.INK)
	# Palanca
	var pull := 0.0 if down else sin(minf(1.0, u * 2.0) * PI)
	draw_line(o + Vector2(98, -150), o + Vector2(128, -230 + 70 * pull), Ink.INK, 17.0)
	draw_line(o + Vector2(98, -150), o + Vector2(128, -230 + 70 * pull), Color("c9c2b0"), 8.0)
	Ink.ellipse(self, o + Vector2(128, -236 + 70 * pull), Vector2(17, 17), Color("d0464a"), 5.0)
	# Bombillas
	for i in 9:
		var q := o + Vector2(0, -238) + Vector2.from_angle(PI + PI * i / 8.0) * Vector2(80, 84)
		Ink.dot(self, q, 8.0, Ink.INK)
		Ink.dot(self, q, 5.5, Color("fff0a8") if (Acceso.tick(clock, 4) + i) % 2 == 0 else Color("e2b04a"))
	# Rodillos: 7 7 7, pareja o nada
	draw_rect(Rect2(o + Vector2(-84, -216), Vector2(168, 104)), Ink.INK)
	var faces: Array = [[2, 4, 3], [0, 0, 2], [0, 0, 0]][clampi(win, 1, 3) - 1]
	for k in 3:
		var r := Rect2(o + Vector2(-78 + k * 53, -210), Vector2(50, 92))
		draw_rect(r, Color("fbf5e6", fade))
		var stop: bool = down and p.age >= p.delay + k * 3
		draw_set_transform(r.get_center(), 0.0, Vector2(2.0, 2.0))
		_symbol(Vector2.ZERO if stop else Vector2(0, (Acceso.tick(clock * 7, 1) + k * 5) % 24 - 12), faces[k] if stop else (Acceso.tick(clock, 2) + k) % 5)
		draw_set_transform(Vector2.ZERO)
	if down and p.age > p.delay + 8:
		Ink.text_center(self, o + Vector2(0, -34), ["NADA", "¡PAREJA!", "¡PREMIO GORDO!"][clampi(win, 1, 3) - 1], 34 if win < 3 else 46, [Ink.PAPER, Color("ffd35e"), Color("fff0a8")][clampi(win, 1, 3) - 1], 13)


func _symbol(at: Vector2, s: int) -> void:
	match s:
		0: Ink.text_center(self, at + Vector2(0, 11), "7", 30, Color("d0303a"), 0)
		1: Ink.dot(self, at, 9.0, Color("e2b04a"))
		2:
			for k: float in [-6.0, 6.0]: Ink.dot(self, at + Vector2(k, 5), 6.0, Color("d0303a"))
			draw_line(at + Vector2(-6, 0), at + Vector2(3, -10), Color("4a8a48"), 3.0)
		3: draw_colored_polygon(PackedVector2Array([at + Vector2(0, -11), at + Vector2(9, 0), at + Vector2(0, 11), at + Vector2(-9, 0)]), Color("3a9ac8"))
		_: draw_colored_polygon(Ink.star(at, 5.0, 11.0, 5, -PI / 2), Color("e2b04a"))


## Bobina de película rodando, con la cinta suelta detrás.
func _reel(p: Projectile, fade: float) -> void:
	var s := (0.6 + 0.4 * minf(1.0, p.age / 5.0)) * fade
	if s < 0.1:
		return
	var dir := 1.0 if p.vel.x >= 0.0 else -1.0
	var tail := PackedVector2Array()
	for i in 9: tail.append(p.pos + Vector2(-dir * (24 + i * 13), 14 + sin(wob * 0.5 + i * 0.9) * (4 + i * 1.6)) * Vector2(s, s))
	draw_polyline(tail, Ink.INK, 17.0 * s)
	draw_polyline(tail, Color("5a4a3c"), 11.0 * s)
	for i in range(1, 9): draw_line(tail[i].lerp(tail[i - 1], 0.3), tail[i].lerp(tail[i - 1], 0.7), Color("ffe9a0"), 6.0 * s)
	Ink.dot(self, p.pos, 60.0 * s, Color(1.0, 0.9, 0.6, 0.2))
	var r := 38.0 * s
	Ink.ellipse(self, p.pos, Vector2(r, r), Color("a8a294"), 5.5)
	Ink.dot(self, p.pos, r * 0.8, Color("5a4a3c"))
	for k in 5:
		var a := p.pos.x * 0.022 + TAU * k / 5.0
		draw_line(p.pos, p.pos + Vector2.from_angle(a) * r * 0.88, Color("c9c2b0"), r * 0.2)
		Ink.dot(self, p.pos + Vector2.from_angle(a + 0.63) * r * 0.55, r * 0.17, Color("f3e6c0"))
	Ink.dot(self, p.pos, r * 0.24, Color("c8963a"))


## Foco: primero un círculo de aviso en el suelo; luego la luz cae a plomo.
func _spot(p: Projectile, fade: float) -> void:
	var on := p.age >= p.delay
	var u := clampf(float(p.age) / maxf(1.0, p.delay), 0.0, 1.0)
	var w := 66.0
	if not on:
		var blink := 0.35 + 0.3 * sin(clock * (0.3 + u * 0.7)) if not Acceso.soft() else 0.3 + 0.3 * u
		Ink.disc(self, p.pos + Vector2(0, 4), Vector2(w * (1.5 - 0.5 * u), 15), Color(1.0, 0.9, 0.55, blink * fade))
		draw_set_transform(p.pos + Vector2(0, 4), 0.0, Vector2(1, 0.24))
		draw_arc(Vector2.ZERO, w * (1.5 - 0.5 * u), 0, TAU, 30, Color("c8963a"), 5.0)
		draw_set_transform(Vector2.ZERO)
		return
	var k := minf(1.0, (p.age - p.delay + 2) / 3.0) * fade
	var top := p.pos + Vector2(0, -900)
	for lay: Array in [[1.0, Color("c8963a"), 0.95], [0.86, Color("ffe9a0"), 1.0], [0.5, Color("fffdf0"), 1.0]]:
		var ww: float = w * lay[0] * k
		draw_colored_polygon(PackedVector2Array([top + Vector2(-ww * 0.5, 0), top + Vector2(ww * 0.5, 0), p.pos + Vector2(ww, 4), p.pos + Vector2(-ww, 4)]), Color(lay[1], lay[2] * fade))
	draw_line(top + Vector2(-w * 0.5 * k, 0), p.pos + Vector2(-w * k, 4), Ink.INK, 5.0 * fade)
	draw_line(top + Vector2(w * 0.5 * k, 0), p.pos + Vector2(w * k, 4), Ink.INK, 5.0 * fade)
	Ink.ellipse(self, p.pos + Vector2(0, 4), Vector2(w * 1.12 * k, 16 * k), Color("fff3c4"), 5.0)


## Proyección: el cono de la lente, con una escena moviéndose dentro.
func _cone(p: Projectile, fade: float) -> void:
	var k := minf(1.0, p.age / 4.0) * fade
	if k < 0.05:
		return
	var v := views[p.owner.index]
	var from: Vector2 = v.xform() * (v.puppet.shoulder(v.pose) + Vector2(0, -v.puppet.rig.neck).rotated(deg_to_rad(v.pose.lean) * 0.8) + v.pose.hoff + Vector2(48, -10))
	var f := float(p.facing)
	var end := p.pos + Vector2(f * 335.0 * k, 0)
	var flick := 0.86 + 0.14 * Ink.noise(clock / 2) if not Acceso.soft() else 0.92
	draw_colored_polygon(PackedVector2Array([from + Vector2(0, -12), end + Vector2(0, -48), end + Vector2(0, 156), from + Vector2(0, 12)]), Color(1.0, 0.92, 0.62, 0.62 * flick * fade))
	draw_colored_polygon(PackedVector2Array([from + Vector2(0, -6), end + Vector2(0, -4), end + Vector2(0, 112), from + Vector2(0, 6)]), Color(1.0, 0.99, 0.9, 0.6 * flick * fade))
	for q: Array in [[Vector2(0, -12), Vector2(0, -48)], [Vector2(0, 12), Vector2(0, 156)]]:
		draw_line(from + q[0], end + q[1], Ink.INK, 4.5 * fade)
	Ink.ellipse(self, end + Vector2(0, 54), Vector2(17, 102), Color("fff6d8"), 5.0)
	for i in 5:
		var u := fposmod(i * 0.21 + wob * 0.05, 1.0)
		var m := from.lerp(end + Vector2(0, 54), u)
		draw_line(m + Vector2(0, -60 * u), m + Vector2(0, 60 * u), Color(0.78, 0.6, 0.26, 0.35 * fade), 5.0)


## Fénix: pájaro de fuego con cresta, pico y dos alas que baten.
func _phoenix(p: Projectile, fade: float) -> void:
	var s := (0.5 + 0.5 * minf(1.0, p.age / 6.0)) * fade
	if s < 0.12:
		return
	var cols := _hot(p)
	var at := p.pos + Vector2(0, sin(wob * 0.25) * 6.0)
	draw_set_transform(at, 0.0, Vector2(p.facing, 1) * s)
	Ink.dot(self, Vector2.ZERO, 105.0, Color(cols[1], 0.22))
	var flap := sin(wob * 0.45)
	# Cola de tres plumas, y ala lejana
	for k in 3:
		var w := sin(wob * 0.3 + k) * 10.0
		Ink.blob(self, [Vector2(-34, -8 + k * 8), Vector2(-96, -34 + k * 30 + w), Vector2(-150 - k % 2 * 22, -46 + k * 44 + w), Vector2(-104, -10 + k * 24 + w), Vector2(-36, 8 + k * 6)], cols[0] if k % 2 == 0 else cols[1], 5.0)
	for wing: Array in [[Vector2(14, -14), cols[0].darkened(0.2), 0.8], [Vector2(-6, -6), cols[0], 1.0]]:
		var o: Vector2 = wing[0]
		var up := -118.0 * flap * float(wing[2]) - 26.0
		var pts: Array = [o + Vector2(24, 4), o + Vector2(6, up * 0.55), o + Vector2(-34, up), o + Vector2(-46, up * 0.7), o + Vector2(-72, up * 0.72), o + Vector2(-70, up * 0.42), o + Vector2(-94, up * 0.34), o + Vector2(-40, 14)]
		if wing[2] < 1.0: Ink.blob(self, pts, wing[1], 5.5)
		else:
			# Cuerpo entre las dos alas
			Ink.blob(self, [Vector2(-48, 4), Vector2(-20, -24), Vector2(26, -26), Vector2(58, -30), Vector2(76, -16), Vector2(70, 2), Vector2(38, 20), Vector2(-8, 28)], cols[0], 6.0)
			Ink.blob(self, [Vector2(-22, 10), Vector2(8, 0), Vector2(44, -2), Vector2(30, 14), Vector2(-4, 21)], cols[1], 0.0)
			Ink.blob(self, pts, wing[1], 5.5)
			Ink.blob(self, [o + Vector2(8, 0), o + Vector2(-12, up * 0.5), o + Vector2(-42, up * 0.62), o + Vector2(-34, up * 0.2)], cols[1], 0.0)
	# Cabeza: cresta, ojo de tarta y pico
	Ink.flame(self, Vector2(56, -28), 11.0, 40.0, Acceso.tick(clock, 3), cols[1], cols[2], 4.0, -0.4)
	Ink.shape(self, PackedVector2Array([Vector2(74, -20), Vector2(108, -8), Vector2(74, 0)]), Color("e2b04a"), 4.5)
	Ink.ellipse(self, Vector2(60, -16), Vector2(8, 9), Color("fff6e0"), 3.5)
	Ink.dot(self, Vector2(62, -15), 4.5, Ink.INK)
	draw_line(Vector2(49, -29), Vector2(70, -23), Ink.INK, 5.0)
	draw_set_transform(Vector2.ZERO)
	if p.dying == 0:
		add({"kind": "tongue", "pos": at + Vector2(-p.facing * randf_range(40, 130), randf_range(-40, 40)), "vel": Vector2(-p.facing * 2.0, -1.5), "size": randf_range(13, 24), "life": 18, "col": cols[0]})


## Explosión del Meteoro al caer.
func _blast(p: Projectile, fade: float) -> void:
	var cols := _hot(p)
	var u := clampf((p.age + p.dying) / 18.0, 0.0, 1.0)
	var r := 1.0 - pow(1.0 - minf(1.0, u * 2.2), 3.0)
	var k := (1.0 - maxf(0.0, u - 0.5) * 2.0) * maxf(fade, 0.3)
	if k < 0.08:
		return
	Ink.disc(self, p.pos + Vector2(0, 5), Vector2(170 * r, 16), Color(cols[0], 0.6 * k))
	for i in 9:
		var x := -132.0 + i * 33.0
		var h := (200.0 - absf(x) * 0.95) * r * k
		if h > 12.0: Ink.flame(self, p.pos + Vector2(x * r, 6), 26.0 * k + 6.0, h, Acceso.tick(clock, 2) + i * 3, cols[0], cols[1], 5.0, x * 0.0012)


## Gran Final: palmeras de fuegos artificiales.
func _firework(p: Projectile, fade: float) -> void:
	var cols := _hot(p)
	var u := clampf((p.age + p.dying) / 34.0, 0.0, 1.0)
	for k in 5:
		var at: Vector2 = p.pos + [Vector2.ZERO, Vector2(-150, -70), Vector2(150, -90), Vector2(-90, 100), Vector2(120, 80)][k]
		var t := clampf(u * 1.5 - k * 0.1, 0.0, 1.0)
		if t <= 0.0:
			continue
		var r := (190.0 if k == 0 else 120.0) * (1.0 - pow(1.0 - t, 3.0))
		if t < 0.45:
			Ink.shape(self, Ink.star(at, r * 0.35 + 6, r * 0.8 + 12, 9, k, 0.3, k), cols[2] if k % 2 else cols[1], 6.0)
		for i in 14:
			var d := Vector2.from_angle(TAU * i / 14.0 + k)
			var tip := at + d * r + Vector2(0, 60.0 * t * t)
			var col: Color = [cols[0], cols[1], Color("e06a7a"), Color("8fd0b0")][(i + k) % 4]
			draw_line(at + d * r * 0.45 + Vector2(0, 30.0 * t * t), tip, Color(Ink.INK, fade * (1.0 - t * 0.6)), 9.0)
			draw_line(at + d * r * 0.45 + Vector2(0, 30.0 * t * t), tip, Color(col, fade * (1.0 - t * 0.5)), 5.0)
			Ink.dot(self, tip, 6.5 * (1.0 - t * 0.5) * fade + 1.0, col)


# --- Los muertos de Osario ---------------------------------------------------

const BONE := Color("efe8d2")
# El desfile pasa por encima de todos: en suave va translúcido y en tonos medios, sin blanco contra negro
var bone_ := BONE
var line_ := Ink.INK


func _bead(at: Vector2, r: Vector2, w: float) -> void:
	Ink.disc(self, at, r + Vector2(w, w) * 0.5, line_)
	Ink.disc(self, at, r - Vector2(w, w) * 0.5, bone_)


func _bone(a: Vector2, b: Vector2, w := 6.0) -> void:
	draw_line(a, b, line_, w + 6.0)
	for q: Vector2 in [a, b]: Ink.dot(self, q, w * 0.5 + 4.0, line_)
	draw_line(a, b, bone_, w)
	for q: Vector2 in [a, b]: Ink.dot(self, q, w * 0.5 + 1.0, bone_)


## Calavera de goma con ojos de tarta. "open" abre la mandíbula.
func _skull(at: Vector2, s: float, open: float, look := Vector2(2, 1)) -> void:
	_bead(at + Vector2(6, 21 + open * 9.0) * s, Vector2(13, 9) * s, 5.0)
	_bead(at, Vector2(26, 24) * s, 5.5)
	draw_rect(Rect2(at + Vector2(-5, 14) * s, Vector2(24, 9) * s), bone_)
	for e: Array in [[Vector2(1, -1), 8.0], [Vector2(18, -1), 6.5]]:
		Ink.disc(self, at + e[0] * s, Vector2(e[1], 10.0) * s, line_)
		Ink.dot(self, at + (e[0] + look) * s, 3.4 * s, _elem("soul").lightened(0.35))
	Ink.disc(self, at + Vector2(11, 12) * s, Vector2(2.6, 3.6) * s, line_)
	for k in 4:
		draw_line(at + Vector2(-2 + k * 6, 17) * s, at + Vector2(-2 + k * 6, 24) * s, line_, 2.4)


func _ribs(neck: Vector2, hip: Vector2, w: float) -> void:
	draw_line(neck, hip, line_, 13.0)
	draw_line(neck, hip, bone_, 6.5)
	var n := (hip - neck).normalized().orthogonal()
	for k in 3:
		var q := neck.lerp(hip, 0.16 + k * 0.23)
		var r := w * (1.0 - k * 0.16)
		draw_line(q - n * r, q + n * r, line_, 11.0)
		draw_line(q - n * r, q + n * r, bone_, 5.5)


## Ánima en Pena: sábana de luz con un grillete roto y la cadena aún enganchada a Osario.
func _soul(p: Projectile, fade: float) -> void:
	var s := minf(1.0, p.age / 12.0) * fade
	if s < 0.08:
		return
	var v := views[p.owner.index] if p.owner.index < views.size() else null
	var bob := Vector2(0, 0.0 if p.loosed else sin(wob * 0.07 + p.owner.index) * 7.0)
	var at := p.pos + bob
	var glow: Color = glows[p.owner.index]
	if v and not p.loosed and p.dying == 0:
		var hand: Vector2 = v.xform() * v.puppet.hand(v.pose)
		var sag := Vector2(0, 26.0 + hand.distance_to(at) * 0.12)
		var line := PackedVector2Array()
		for i in 13:
			var u := i / 12.0
			var q := hand.lerp(at + Vector2(-8 * p.facing, 34), u) + sag * 4.0 * u * (1.0 - u)
			line.append(Vector2(q.x, minf(q.y, -3.0)))
		Ink.chain(self, line, 11.0, Color(glow.lerp(Color.WHITE, 0.35), 0.9))
	var tilt := 0.0
	if p.loosed:
		tilt = Vector2(absf(p.vel.x), p.vel.y).angle() * p.facing
	draw_set_transform(at, tilt, Vector2(p.facing, 1) * s)
	Ink.dot(self, Vector2.ZERO, 62.0, Color(glow, 0.2))
	var w := sin(wob * 0.16) * 5.0
	var tail := -58.0 if p.loosed else 0.0
	Ink.blob(self, [Vector2(-30, 2), Vector2(-27, -30), Vector2(-4, -47), Vector2(22, -40), Vector2(33, -14), Vector2(31, 14), Vector2(24 + tail * 0.5, 44 + w), Vector2(10 + tail * 0.7, 32), Vector2(-4 + tail, 54 - w), Vector2(-16 + tail, 34), Vector2(-32 + tail, 42 + w)], glow.lerp(Color("eaffdc"), 0.45), 5.5)
	Ink.blob(self, [Vector2(-22, 0), Vector2(-20, -26), Vector2(-6, -38), Vector2(-10, -10), Vector2(-12, 22)], glow, 0.0)
	# Brazos por delante
	for q: float in [0.0, 1.0]:
		var y := 4.0 + q * 11.0 + w * 0.5
		Ink.blob(self, [Vector2(16, y - 6), Vector2(40 + (16.0 if p.loosed else 0.0), y - 8), Vector2(47 + (16.0 if p.loosed else 0.0), y + 1), Vector2(38, y + 6), Vector2(16, y + 7)], Color("eaffdc"), 4.0)
	var mad: bool = p.loosed
	for e: Array in [[Vector2(4, -17), 7.0], [Vector2(20, -17), 6.0]]:
		Ink.disc(self, e[0], Vector2(e[1], 11), Ink.INK)
		Ink.dot(self, e[0] + Vector2(2, -3), 2.4, Color("eaffdc"))
	Ink.disc(self, Vector2(13, 1), Vector2(6, 9.0 if mad else 4.5), Ink.INK)
	if mad:
		draw_line(Vector2(-5, -33), Vector2(9, -27), Ink.INK, 5.0)
		draw_line(Vector2(16, -27), Vector2(29, -33), Ink.INK, 5.0)
	draw_set_transform(Vector2.ZERO)
	if mad and clock % 2 == 0:
		add({"kind": "wisp", "pos": at + Vector2(randf_range(-14, 14), randf_range(-24, 24)), "vel": -p.vel * 0.12, "size": randf_range(8, 15), "life": 15, "col": glow})


## Abrazo de la Fosa: tierra removida, manos que agarran y medio esqueleto que muerde.
func _corpse(p: Projectile, fade: float) -> void:
	draw_set_transform(p.pos, 0.0, Vector2(p.facing, 1))
	var glow: Color = glows[p.owner.index]
	var wait := p.age < p.delay
	var k := clampf(float(p.age) / maxf(1.0, p.delay), 0.0, 1.0)
	# Tumba abierta
	Ink.ellipse(self, Vector2(0, 5), Vector2(74, 14) * (0.35 + 0.65 * k) * maxf(0.1, fade), Color("20140f"), 5.0)
	Ink.disc(self, Vector2(0, 5), Vector2(50, 8) * k * fade, Color(glow, 0.5 + 0.3 * sin(wob * 0.4)))
	if clock % 4 == 0 and p.dying == 0:
		add({"kind": "wisp", "pos": p.pos + Vector2(randf_range(-50, 50), -4), "vel": Vector2(0, -randf_range(2, 5)), "size": randf_range(6, 11), "life": 18, "col": glow})
	if p.loosed and not wait or p.loosed and p.dying > 0:
		# Salta entero con un gancho
		var up := minf(1.0, float(p.age - p.delay + 2) / 5.0)
		var y := (1.0 - up) * 150.0 + (1.0 - fade) * 90.0
		if fade > 0.1:
			var hip := Vector2(-4, -84 + y)
			var neck := Vector2(6, -156 + y)
			for q: Array in [[hip, Vector2(-26, -46 + y), Vector2(-34, -8 + y)], [hip, Vector2(26, -56 + y), Vector2(14, -18 + y)]]:
				_bone(q[0], q[1])
				_bone(q[1], q[2])
			_bone(neck, Vector2(-34, -124 + y))
			_bone(Vector2(-34, -124 + y), Vector2(-46, -90 + y))
			_ribs(neck, hip, 24.0)
			_bone(neck, Vector2(38, -186 + y))
			_bone(Vector2(38, -186 + y), Vector2(28, -238 + y), 7.0)
			Ink.ellipse(self, Vector2(28, -246 + y), Vector2(14, 13), BONE, 5.0)
			_skull(Vector2(2, -188 + y), 1.05, 1.0)
	elif not wait or p.loosed:
		var rise := minf(1.0, float(p.age - p.delay + 1) / 5.0) * fade if not p.loosed else 0.6 * fade
		var bite := absf(sin(wob * 0.45))
		var y := (1.0 - rise) * 100.0
		if rise > 0.12:
			# Medio cuerpo fuera, abrazado a las piernas
			var neck := Vector2(-22, -62 + y + bite * 5.0)
			_ribs(neck, Vector2(-34, 2), 22.0)
			_skull(neck + Vector2(8, -28), 1.0, bite, Vector2(2, -3))
			for a: Array in [[Vector2(14, -66 + y), Vector2(40, -34 + y * 0.5)], [Vector2(6, -30 + y), Vector2(34, -14 + y * 0.4)]]:
				_bone(neck + Vector2(4, 4), a[0], 6.0)
				_bone(a[0], a[1], 6.0)
				for f in 3:
					draw_line(a[1], a[1] + Vector2.from_angle(-0.5 + f * 0.5 + bite * 0.3) * 14.0, Ink.INK, 7.0)
					draw_line(a[1], a[1] + Vector2.from_angle(-0.5 + f * 0.5 + bite * 0.3) * 13.0, BONE, 3.0)
			# Grillete oxidado
			draw_line(Vector2(-33, -8), Vector2(-14, -10), Ink.INK, 13.0)
			draw_line(Vector2(-31, -8), Vector2(-16, -10), Color("8a7a5c"), 6.0)
	else:
		# Aviso: dos manos asoman arañando la tierra
		for i in 2:
			var x := -30.0 + i * 56.0
			var h := (16.0 + 26.0 * k) * (0.8 + 0.2 * sin(wob * 0.5 + i * 2.0))
			_bone(Vector2(x, 4), Vector2(x + 4, -h), 6.0)
			for f in 4:
				var d := Vector2.from_angle(-PI * 0.5 - 0.6 + f * 0.4 + 0.15 * sin(wob * 0.4 + f))
				draw_line(Vector2(x + 4, -h), Vector2(x + 4, -h) + d * 16.0, Ink.INK, 7.5)
				draw_line(Vector2(x + 4, -h), Vector2(x + 4, -h) + d * 15.0, BONE, 3.5)
	# Terrones
	for i in 6:
		Ink.shape(self, Ink.star(Vector2(-66 + i * 26, 8 + (i % 2) * 4), 8, 12, 3, i * 1.7, 0.3, i), Color("5b4030"), 3.5)
	draw_set_transform(Vector2.ZERO)


## Danza Macabra: esqueletos en fila, al paso de un xilófono.
func _parade(p: Projectile, fade: float) -> void:
	var grow := clampf((p.age - 1) / 10.0, 0.0, 1.0) * fade
	if grow < 0.05:
		return
	var glow: Color = glows[p.owner.index]
	draw_set_transform(p.pos, 0.0, Vector2(p.facing, 1))
	if Acceso.soft():
		bone_ = Color("a39c88", 0.5)
		line_ = Color("5d574d", 0.5)
	Ink.disc(self, Vector2(0, 5), Vector2(190, 13), Color(glow, 0.35 * grow))
	for i in 4:
		var t := wob * 0.24 + i * PI * 0.5
		var hop := absf(sin(t)) * 20.0
		var y := (1.0 - grow) * 190.0 - hop
		var x := -138.0 + i * 88.0
		var sway := sin(t) * 9.0
		var hip := Vector2(x, -70 + y)
		var neck := Vector2(x + sway, -132 + y)
		var step := sin(t) * 24.0
		for q: float in [-1.0, 1.0]:
			var foot := Vector2(x + step * q + 5, minf(-7.0, -7.0 + (1.0 - grow) * 190.0 - maxf(0.0, q * sin(t)) * 26.0))
			var knee := hip.lerp(foot, 0.5) + Vector2(12, -4)
			_bone(hip + Vector2(q * 5, 0), knee, 5.0)
			_bone(knee, foot, 5.0)
		_ribs(neck, hip, 20.0)
		for q: float in [-1.0, 1.0]:
			var elbow := neck + Vector2(q * 30, 14 - q * sway)
			var hand := elbow + Vector2(q * 10 + 8, -34.0 * (1.0 if q * sin(t) > 0.0 else -0.7))
			_bone(neck + Vector2(0, 6), elbow, 5.0)
			_bone(elbow, hand, 5.0)
			_bead(hand, Vector2(8, 8), 4.0)
		_skull(neck + Vector2(-2, -28), 0.86, absf(sin(t * 2.0)))
		if i == 3:
			# El que abre la marcha lleva chistera
			var hat := neck + Vector2(4, -50)
			Ink.shape(self, PackedVector2Array([hat + Vector2(-16, 0), hat + Vector2(-18, -32), hat + Vector2(16, -34), hat + Vector2(14, 0)]), Color("2b3331"), 5.0)
			draw_line(hat + Vector2(-27, 1), hat + Vector2(25, 0), line_, 11.0)
			draw_line(hat + Vector2(-15, -7), hat + Vector2(13, -8), glow, 5.0)
	draw_set_transform(Vector2.ZERO)
	if clock % 3 == 0 and p.dying == 0:
		add({"kind": "wisp", "pos": p.pos + Vector2(randf_range(-160, 160), -6), "vel": Vector2(0, -randf_range(2, 6)), "size": randf_range(7, 13), "life": 20, "col": glow})
	bone_ = BONE
	line_ = Ink.INK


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
		Ink.bolt(self, top + Vector2(0, 40), p.pos + Vector2(0, 2), 46.0, Acceso.tick(clock, 2), 46.0 * fade, Color("5aa2f5"))
		Ink.bolt(self, top + Vector2(0, 40), p.pos + Vector2(0, 2), 30.0, Acceso.tick(clock, 2) + 7, 22.0 * fade, Color("ffe45c"), false)
		Ink.shape(self, Ink.star(p.pos + Vector2(0, -6), 34.0 * fade + 2.0, 92.0 * fade + 3.0, 9, clock * (0.3 if not Acceso.soft() else 0.05), 0.3, Acceso.tick(clock, 3)), Color("ffe45c"), 6.0)
	else:
		for i in 3:
			var x := -96.0 + i * 96.0 + 34.0 * sin(wob * 0.7 + i * 2.1)
			Ink.bolt(self, top + Vector2(x * 0.7, 40), p.pos + Vector2(x, 0), 26.0, Acceso.tick(clock, 2) + i * 31, 10.0, Color("5aa2f5") if (Acceso.tick(clock, 3) + i) % 3 else Color("ffe45c"))
	# La nube
	draw_set_transform(top, 0.0, Vector2(p.facing, 1) * grow)
	var puff := 1.0 + 0.04 * sin(wob * 0.5)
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
		var h := (26.0 + 16.0 * sin(wob * 0.5 + i * 1.7)) * up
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
	for f in game.fighters:
		if f.doll and not f.doll.broken():
			draw_rect(f.doll.hurtbox(), Color(0.3, 0.75, 0.95, 0.22))
			draw_rect(f.doll.hurtbox(), Color(0.3, 0.75, 0.95), false, 2.0)
			for r: Rect2 in f.doll.hitboxes():
				draw_rect(r, Color(0.9, 0.2, 0.2, 0.35))
				draw_rect(r, Color(0.9, 0.2, 0.2), false, 2.0)
	for p in game.projectiles:
		draw_rect(p.rect(), Color(0.95, 0.1, 0.1, 0.3 if p.active() else 0.08))
		draw_rect(p.rect(), Color(0.75, 0, 0), false, 3.0)
