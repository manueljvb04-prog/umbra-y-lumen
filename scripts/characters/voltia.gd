class_name Voltia
extends RefCounted
## Miss Voltia, la velocista eléctrica. Rushdown puro: la más rápida del juego en
## todo (carrera, golpes, dos dashes aéreos) y la más frágil. Su Único gasta cargas
## de velocidad para cortar cualquier acción con un destello.

const VOLT := "volt"


static func build() -> CharacterData:
	var c := CharacterData.new()
	c.key = "voltia"
	c.display_name = "MISS VOLTIA"
	c.epithet = "La Centella del Mañana"
	c.hp = 880
	c.walk_f = 6.6
	c.walk_b = 5.2
	c.run_speed = 19.5
	c.run_accel = 1.7
	c.jump_vy = 21.5
	c.jump_vx = 7.8
	c.gravity = 1.12
	c.airdash_speed = 19.5
	c.air_dashes = 2
	c.meter_gain = 1.1
	c.throw_damage = 95
	c.charge_max = Fighter.CHARGE * 3
	c.rig = {
		"element": VOLT, "scale": 0.97, "hurt_w": 56.0, "hurt_h": 204.0, "push_w": 62.0,
		"torso": 62.0, "neck": 37.0, "arm": 70.0, "leg": 80.0, "arm_w": 12.0, "leg_w": 16.0,
		"blade_from": 10.0, "blade_to": 66.0,
		# Golpes cuya estela sale del pie y no del arma
		"kicks": ["5M", "2M", "2H", "6H", "jM", "j2H", "j236", "623L", "623M", "623H"],
		"palettes": [
			{"skin": Color("c08a62"), "hair": Color("d9dde0"), "hair_hi": Color("ffffff"),
			"cloth": Color("262b3d"), "cloth_hi": Color("3d4663"), "plate": Color("b9c2cc"),
			"plate_lo": Color("6d7788"), "trim": Color("e8c93a"), "glove": Color("c3ccd6"),
			"boot": Color("8b95a5"), "cape": Color("3f7fe0"), "cape_in": Color("264f96"),
			"steel": Color("8d97a6"), "glow": Color("6fb4ff"), "gem": Color("ffe45c")},
			{"skin": Color("e3b48e"), "hair": Color("4a2440"), "hair_hi": Color("8c4274"),
			"cloth": Color("3a1f33"), "cloth_hi": Color("5f3454"), "plate": Color("cdb9a2"),
			"plate_lo": Color("8a7460"), "trim": Color("6fd0a0"), "glove": Color("d6c4ae"),
			"boot": Color("9a8570"), "cape": Color("d0477c"), "cape_in": Color("862a50"),
			"steel": Color("a08d7a"), "glow": Color("ff7fb0"), "gem": Color("a8ffd0")},
		],
	}
	_moves(c)
	_anims(c)
	c.command_list = [
		["Destello", "U  (también en el aire)", "Único: gasta una carga y corta cualquier golpe. Con atrás, retrocede"],
		["Relámpago", "236 + L/M/H", "Carga fulminante; H rebota en la pared"],
		["Arco Voltaico", "214 + L", "Atraviesa al rival y aparece a su espalda"],
		["Arco Alto / Cruzado", "214 + M  /  214 + H", "M reaparece en el aire; H golpea al atravesar"],
		["Rayo en Picado", "236 en el aire", "Patada en picado: al conectar rebota y sigue atacando"],
		["Bobina", "623 + L/M/H", "Patadas ascendentes; L no es invencible"],
		["Tormenta Perfecta", "236236 + ataque  (50 de tinta)", "Super: una nube furiosa y su rayo"],
		["Talón de Neón", "6H", "Golpe alto con voltereta"],
	]
	return c


static func _moves(c: CharacterData) -> void:
	var g_l := ["5L", "2L", "5M", "2M", "5H", "2H", "6H"]
	c.add("5L", {"startup": 4, "active": 2, "recovery": 7, "gatling": g_l, "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(10, -168, 100, 44)], "damage": 24, "level": 0, "push": 5.5, "proration": 0.85}})
	c.add("2L", {"startup": 5, "active": 2, "recovery": 8, "gatling": g_l, "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(10, -38, 104, 36)], "damage": 21, "level": 0, "guard": "low", "push": 5.5, "proration": 0.8}})
	c.add("5M", {"startup": 6, "active": 3, "recovery": 12, "gatling": ["2M", "5H", "2H", "6H"], "special_cancel": true, "jump_cancel": true,
		"motion": {3: Vector2(8, 0)},
		"hit": {"boxes": [Rect2(10, -185, 135, 80)], "damage": 40, "level": 2, "push": 7.5}})
	c.add("2M", {"startup": 8, "active": 5, "recovery": 12, "gatling": ["5M", "5H", "2H"], "special_cancel": true,
		"motion": {4: Vector2(15, 0)}, "friction": 0.88,
		"hit": {"boxes": [Rect2(5, -52, 135, 50)], "damage": 36, "level": 2, "guard": "low", "push": 7.5}})
	c.add("5H", {"startup": 9, "active": 4, "recovery": 17, "special_cancel": true, "sound": "slash", "motion": {5: Vector2(10, 0)},
		"hit": {"boxes": [Rect2(5, -215, 195, 165)], "damage": 60, "level": 4, "push": 9.0, "element": VOLT, "air_launch": Vector2(6, -10)}})
	c.add("2H", {"startup": 8, "active": 5, "recovery": 21, "special_cancel": true, "jump_cancel": true, "sound": "slash", "invuln": [5, 12, "air"],
		"hit": {"boxes": [Rect2(-5, -300, 115, 270)], "damage": 52, "level": 3, "launch": Vector2(3.5, -20), "untech_bonus": 10}})
	c.add("6H", {"startup": 19, "active": 3, "recovery": 16, "sound": "slash", "motion": {5: Vector2(9, 0)}, "friction": 0.93,
		"hit": {"boxes": [Rect2(5, -230, 140, 215)], "damage": 50, "level": 4, "guard": "high", "push": 6.0}})
	c.add("jL", {"startup": 4, "active": 4, "recovery": 7, "air": true, "gatling": ["jL", "jM", "jH"], "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(5, -150, 95, 65)], "damage": 23, "level": 0, "guard": "high", "air_launch": Vector2(4.5, -9)}})
	c.add("jM", {"startup": 6, "active": 5, "recovery": 10, "air": true, "gatling": ["jH"], "special_cancel": true, "jump_cancel": true,
		"hit": {"boxes": [Rect2(-20, -135, 150, 80)], "damage": 38, "level": 2, "guard": "high", "air_launch": Vector2(4.5, -12)}})
	c.add("jH", {"startup": 8, "active": 4, "recovery": 15, "air": true, "special_cancel": true, "sound": "slash",
		"hit": {"boxes": [Rect2(-5, -200, 180, 185)], "damage": 56, "level": 3, "guard": "high", "element": VOLT, "air_launch": Vector2(8, -7)}})

	# Relámpago: cruza media pantalla en un suspiro.
	var bolts := {"L": [10, 27.0, 46, 3], "M": [13, 35.0, 55, 3], "H": [17, 44.0, 66, 4]}
	for k: String in bolts:
		var v: Array = bolts[k]
		var h := {"boxes": [Rect2(-5, -170, 125, 95)], "damage": v[2], "level": v[3], "push": 9.0, "chip": 0.12, "element": VOLT, "air_launch": Vector2(8, -11)}
		if k == "H":
			h.merge({"launch": Vector2(17, -9), "wall_bounce": true, "untech_bonus": 16})
		c.add("236" + k, {"kind": "special", "anim": "236" + k, "startup": v[0], "active": 6, "recovery": 15, "super_cancel": true, "sound": "cast_volt",
			"motion": {v[0] - 4: Vector2(v[1], 0)}, "friction": 0.9, "stop_on_contact": true, "hit": h})

	# Arco Voltaico: desaparece y reaparece al otro lado.
	c.add("214L", {"kind": "special", "startup": 6, "active": 9, "recovery": 9, "sound": "blink", "phase": [5, 15], "invuln": [5, 14, "all"],
		"motion": {5: Vector2(31, 0), 15: Vector2(4, 0)}, "friction": 1.0})
	c.add("214M", {"kind": "special", "startup": 6, "active": 2, "recovery": 3, "sound": "blink", "phase": [5, 10], "invuln": [4, 9, "all"],
		"motion": {6: Vector2(9, -25)}, "effect": {"frame": 6, "type": "lift"}})
	c.add("214H", {"kind": "special", "startup": 11, "active": 8, "recovery": 19, "sound": "blink", "phase": [8, 19], "invuln": [1, 10, "all"], "super_cancel": true,
		"motion": {9: Vector2(35, 0), 19: Vector2(5, 0)}, "friction": 1.0,
		"hit": {"boxes": [Rect2(-50, -185, 130, 165)], "damage": 62, "level": 4, "push": 4.0, "chip": 0.12, "element": VOLT, "launch": Vector2(1.5, -14), "untech_bonus": 12}})

	c.add("j236", {"kind": "special", "startup": 10, "active": 28, "recovery": 6, "air": true, "landing": 9, "super_cancel": true, "sound": "cast_volt",
		"motion": {1: Vector2(-1, -4), 10: Vector2(18, 15)}, "float_until": 44, "rebound": Vector2(-4.5, -15),
		"hit": {"boxes": [Rect2(-10, -90, 105, 105)], "damage": 48, "level": 3, "guard": "high", "push": 6.0, "chip": 0.12, "element": VOLT, "air_launch": Vector2(3, -12)}})

	var dp := {"L": [-15.0, 28, 3.0], "M": [-18.5, 32, 4.0], "H": [-22.0, 38, 5.0]}
	for k: String in dp:
		var v: Array = dp[k]
		var hits: Array = []
		for w: Array in [[5, 7], [9, 11], [13, 18]]:
			var last: bool = w[0] == 13
			hits.append({"from": w[0], "to": w[1], "boxes": [Rect2(-20, -290, 140, 270)], "damage": v[1], "level": 4 if last else 2,
				"launch": Vector2(5, -16) if last else Vector2(v[2], v[0] * 0.85), "knockdown": last, "chip": 0.12, "element": VOLT, "untech_bonus": 10})
		var d := {"kind": "special", "anim": "623", "startup": 5, "active": 14, "recovery": 22, "landing": 15, "super_cancel": true, "sound": "cast_volt",
			"motion": {5: Vector2(v[2], v[0])}, "hits": hits}
		if k != "L":
			d["invuln"] = [1, 7, "all"]
		c.add("623" + k, d)

	c.add("throw", {"kind": "throw", "startup": 4, "active": 2, "recovery": 24, "sound": "light"})
	# Único: un destello en la dirección pulsada; se puede cortar en cualquier golpe.
	for k: String in ["U", "jU"]:
		c.add(k, {"kind": "unique", "startup": 1, "active": 1, "recovery": 13, "steer": true, "charge": Fighter.CHARGE, "rush": true, "free_cancel": [6, 14],
			"motion": {1: Vector2(29, 0)}, "friction": 0.88, "float_until": 14, "air": k == "jU", "landing": 2, "sound": "blink"})
	c.add("super", {"kind": "super", "cost": 50, "startup": 10, "active": 5, "recovery": 84, "flash": 4, "invuln": [1, 14, "all"], "sound": "storm",
		"motion": {6: Vector2(46, 0)}, "friction": 0.86, "stop_on_contact": true,
		"hits": [{"from": 10, "to": 14, "boxes": [Rect2(-10, -220, 200, 215)], "damage": 60, "level": 5, "push": 4.0, "chip": 0.15, "element": VOLT, "launch": Vector2(1, -9), "untech_bonus": 26}],
		"projectile": {"frame": 20, "kind": "storm", "grounded": true, "clashes": false, "offset": Vector2(105, 0),
			"box": Rect2(-150, -360, 300, 360), "life": 60, "delay": 4, "hits_left": 9, "hit_gap": 4,
			"hit": {"damage": 26, "level": 2, "push": 1.0, "chip": 0.15, "element": VOLT, "launch": Vector2(0.3, -6.5), "untech_bonus": 16},
			"final": {"damage": 105, "level": 5, "launch": Vector2(9, -9), "chip": 0.15, "element": VOLT, "knockdown": true}}})


static func _anims(c: CharacterData) -> void:
	# ln = longitud del filo eléctrico; jet = llama de las botas
	var b := {"hip": Vector2(-2, -80), "lean": 14.0, "head": -4.0, "hoff": Vector2.ZERO,
		"ff": Vector2(34, 0), "fb": Vector2(-40, 0), "ffa": 0.0, "fba": 0.0,
		"hf": Vector2(-22, 34), "hb": Vector2(42, 12), "sw": 196.0, "sl": 1.0, "grip": 0.0,
		"rot": 0.0, "sq": Vector2.ONE, "face": "smug", "ln": 0.0, "jet": 0.0}
	var a := Anims.common(b, {
		"run": {"lean": 48.0, "head": -26.0, "hf": Vector2(-58, 6), "sw": 176.0, "hb": Vector2(-54, 20), "jet": 1.0, "face": "smug"},
		"crouch": {"lean": 22.0, "hf": Vector2(-26, 24), "sw": 190.0, "hb": Vector2(40, 8)},
		"jump_up": {"hf": Vector2(-34, 30), "sw": 150.0, "jet": 0.8},
		"jump_fall": {"hf": Vector2(-40, 0), "sw": 200.0},
		"airdash_f": {"hf": Vector2(-54, 16), "sw": 176.0, "hb": Vector2(-50, 28), "jet": 1.0, "face": "smug"},
		"airdash_b": {"hf": Vector2(24, 20), "sw": 20.0, "jet": 0.7},
		"backdash": {"hf": Vector2(22, 24), "sw": 40.0, "jet": 0.7},
		"skid": {"jet": 0.3},
		"block": {"hf": Vector2(34, -4), "sw": -80.0, "ln": 26.0, "hb": Vector2(36, 20)},
		"hurt": {"hf": Vector2(-24, 40), "sw": 170.0},
		"air_hurt": {"hf": Vector2(14, -44), "sw": 230.0},
		"down": {"hf": Vector2(34, -38), "sw": -60.0},
		"wakeup": {"hf": Vector2(38, 30), "sw": 40.0},
		"grab": {"hf": Vector2(-38, 30), "sw": 170.0},
		"win": {"hf": Vector2(-34, 36), "sw": 200.0, "hb": Vector2(42, -62), "lean": -6.0, "head": 6.0, "ff": Vector2(20, 0), "fb": Vector2(-20, 0), "hip": Vector2(-2, -86)},
		"intro": {"hf": Vector2(34, 10), "sw": -70.0, "ln": 60.0, "lean": 2.0, "hip": Vector2(0, -86), "ff": Vector2(20, 0), "fb": Vector2(-22, 0)},
	})
	# Nerviosa e inquieta: respira y corre a otro ritmo que los demás.
	for id: String in ["idle", "crouch", "run", "walk_f", "walk_b"]:
		var k := 0.6 if id in ["idle", "crouch"] else 0.68
		a[id].loop = int(a[id].loop * k)
		for key: Array in a[id].keys:
			key[0] = int(key[0] * k)
		a[id].keys[-1][0] = a[id].loop
	var mv := c.moves
	var cr := {"hip": Vector2(-4, -42), "lean": 22.0, "ff": Vector2(40, 0), "fb": Vector2(-38, 0), "hf": Vector2(-26, 24), "sw": 190.0, "hb": Vector2(40, 8)}
	var air := {"hf": Vector2(-40, 0), "sw": 200.0, "ff": Vector2(26, -14), "fb": Vector2(-28, -26), "ffa": 16.0, "fba": 30.0}
	a["5L"] = Anims.attack(mv["5L"], b, {}, {"lean": 0.0, "hb": Vector2(-30, 0), "face": "angry"},
		{"lean": 26.0, "hip": Vector2(12, -76), "hb": Vector2(88, -4), "face": "angry"}, {})
	a["2L"] = Anims.attack(mv["2L"], b, cr, {"hip": Vector2(-8, -46), "lean": 8.0, "ff": Vector2(12, -18)},
		{"hip": Vector2(-10, -44), "lean": -10.0, "ff": Vector2(108, -8), "ffa": -30.0, "fb": Vector2(-30, 0), "face": "angry"}, {})
	# Patada lateral de goma
	a["5M"] = Anims.attack(mv["5M"], b, {}, {"lean": -6.0, "ff": Vector2(20, -60), "ffa": -10.0, "hip": Vector2(-4, -82), "face": "angry"},
		{"lean": -34.0, "head": 18.0, "hip": Vector2(8, -88), "ff": Vector2(132, -138), "ffa": -70.0, "fb": Vector2(-10, 0), "fba": 0.0, "hb": Vector2(-44, 20), "hf": Vector2(-40, 26), "jet": 1.0, "face": "shout"},
		{"ff": Vector2(112, -110), "jet": 0.3})
	a["2M"] = Anims.attack(mv["2M"], b, cr, {"hip": Vector2(-14, -40), "lean": 20.0, "face": "angry"},
		{"hip": Vector2(-14, -30), "lean": -44.0, "head": 34.0, "ff": Vector2(122, -8), "ffa": -26.0, "fb": Vector2(26, 0), "hb": Vector2(-34, 26), "hf": Vector2(-46, 22), "jet": 1.0, "face": "smug"}, {"jet": 0.2})
	# Tajo con el filo eléctrico desplegado
	a["5H"] = Anims.attack(mv["5H"], b, {}, {"lean": -12.0, "hip": Vector2(-8, -80), "hf": Vector2(-34, -40), "sw": 190.0, "ln": 30.0, "hb": Vector2(46, 4), "face": "angry"},
		{"lean": 32.0, "hip": Vector2(20, -68), "ff": Vector2(62, 0), "fb": Vector2(-50, 0), "hf": Vector2(58, 8), "sw": 368.0, "ln": 100.0, "hb": Vector2(-50, 10), "face": "shout"},
		{"hf": Vector2(36, 40), "sw": 420.0, "ln": 30.0})
	a["2H"] = Anims.attack(mv["2H"], b, {}, {"hip": Vector2(-6, -44), "lean": 20.0, "ff": Vector2(30, -8), "sq": Vector2(1.1, 0.9), "face": "angry"},
		{"hip": Vector2(4, -88), "lean": -48.0, "head": 34.0, "ff": Vector2(46, -258), "ffa": -96.0, "fb": Vector2(-4, 0), "fba": 0.0, "hb": Vector2(-30, 44), "hf": Vector2(-34, 34), "jet": 1.0, "face": "shout", "sq": Vector2(0.92, 1.1)},
		{"ff": Vector2(10, -236), "ffa": -120.0})
	a["6H"] = Anims.attack(mv["6H"], b, {}, {"rot": -150.0, "hip": Vector2(0, -108), "lean": 30.0, "ff": Vector2(22, -66), "fb": Vector2(0, -60), "face": "smug", "jet": 1.0},
		{"rot": -360.0, "hip": Vector2(14, -82), "lean": -22.0, "head": 18.0, "ff": Vector2(116, -52), "ffa": -14.0, "fb": Vector2(-24, 0), "jet": 1.0, "face": "shout"},
		{"rot": -360.0, "ff": Vector2(92, -4), "ffa": 0.0, "jet": 0.0, "lean": 14.0})
	# Al volver a la guardia el giro ya está completo: misma pose, sin desenrollar
	a["6H"].keys[-1][1] = Anims.full(b, {"rot": -360.0})
	a["jL"] = Anims.attack(mv["jL"], b, air, {"ff": Vector2(26, -40), "fb": Vector2(-10, -30), "hb": Vector2(-26, -6)},
		{"ff": Vector2(16, -44), "fb": Vector2(-28, -26), "lean": 28.0, "hb": Vector2(84, 20), "face": "angry"}, {})
	a["jM"] = Anims.attack(mv["jM"], b, air, {"ff": Vector2(24, -52), "fb": Vector2(-8, -44), "lean": -4.0},
		{"lean": -28.0, "head": 16.0, "hip": Vector2(0, -80), "ff": Vector2(120, -92), "ffa": -60.0, "fb": Vector2(-14, -44), "fba": 20.0, "hb": Vector2(-44, 10), "jet": 1.0, "face": "angry"}, {"jet": 0.2})
	a["jH"] = Anims.attack(mv["jH"], b, air, {"ff": Vector2(24, -48), "fb": Vector2(-28, -42), "lean": -14.0, "hf": Vector2(-14, -66), "sw": 200.0, "ln": 30.0, "face": "angry"},
		{"ff": Vector2(4, -36), "fb": Vector2(-42, -46), "fba": 50.0, "lean": 34.0, "hf": Vector2(50, 24), "sw": 398.0, "ln": 96.0, "face": "shout"}, {"hf": Vector2(20, 52), "sw": 440.0, "ln": 30.0})
	var speed := {"lean": 58.0, "head": -34.0, "hip": Vector2(24, -66), "ff": Vector2(20, -30), "ffa": 50.0, "fb": Vector2(-84, -26), "fba": 60.0, "jet": 1.0, "face": "shout"}
	for k: String in ["L", "M", "H"]:
		a["236" + k] = Anims.attack(mv["236" + k], b, {}, {"hip": Vector2(-22, -50), "lean": 38.0, "ff": Vector2(30, 0), "fb": Vector2(-62, 0), "fba": 30.0, "hf": Vector2(-50, 10), "sw": 180.0, "face": "angry", "jet": 0.6},
			Anims.full(speed, {"hb": Vector2(82, 6), "hf": Vector2(-58, -4), "sw": 180.0}), {"jet": 0.4})
	for k: String in ["L", "H"]:
		a["214" + k] = Anims.attack(mv["214" + k], b, {}, {"hip": Vector2(-10, -52), "lean": 30.0, "face": "smug", "sq": Vector2(1.1, 0.9)},
			Anims.full(speed, {"hf": Vector2(74, 4), "sw": 356.0, "ln": 90.0 if k == "H" else 10.0, "hb": Vector2(-56, 0)}), {"ln": 20.0})
	a["214M"] = {"keys": [[4, Anims.full(b, {"hip": Vector2(-4, -44), "lean": 22.0, "sq": Vector2(1.16, 0.84), "face": "smug"}), "o"],
		[7, Anims.full(b, {"lean": -4.0, "ff": Vector2(14, 10), "ffa": 60.0, "fb": Vector2(-12, 14), "fba": 66.0, "sq": Vector2(0.84, 1.2), "jet": 1.0}), "i"]]}
	var dive := Anims.full(b, {"rot": 28.0, "lean": -22.0, "head": 10.0, "ff": Vector2(78, 26), "ffa": 14.0, "fb": Vector2(-12, -46), "fba": 20.0, "hb": Vector2(-44, -10), "hf": Vector2(-50, -20), "sw": 210.0, "jet": 1.0, "face": "shout"})
	a["j236"] = {"keys": [[6, Anims.full(b, {"rot": -20.0, "lean": 24.0, "ff": Vector2(22, -56), "fb": Vector2(-8, -52), "face": "angry"}), "o"], [10, dive, "i"], [44, dive, "s"]]}
	var spin := Anims.full(b, {"hip": Vector2(4, -92), "lean": -30.0, "head": 24.0, "ff": Vector2(70, -196), "ffa": -80.0, "fb": Vector2(-10, 4), "fba": 50.0, "jet": 1.0, "face": "shout", "hb": Vector2(-40, 30), "sq": Vector2(0.92, 1.1)})
	var spin2 := Anims.full(spin, {"ff": Vector2(-6, -8), "ffa": 50.0, "fb": Vector2(78, -180), "fba": -80.0})
	a["623"] = {"keys": [[3, Anims.full(b, {"hip": Vector2(-4, -42), "lean": 28.0, "sq": Vector2(1.16, 0.84), "face": "angry"}), "o"],
		[5, spin, "i"], [9, spin2, "s"], [13, spin, "s"], [20, spin, "s"],
		[30, Anims.full(b, {"ff": Vector2(24, -26), "fb": Vector2(-24, -14), "lean": 6.0}), "s"]]}
	a["throw"] = Anims.attack(mv["throw"], b, {}, {"hb": Vector2(-14, 0), "lean": 0.0}, {"hb": Vector2(84, -10), "lean": 26.0, "hip": Vector2(12, -74), "face": "angry"}, {})
	for k: String in ["U", "jU"]:
		a[k] = {"keys": [[1, Anims.full(b, Anims.full(speed, {"hb": Vector2(-50, 16), "hf": Vector2(-58, 0), "sw": 178.0, "face": "smug"})), "h"],
			[8, Anims.full(b, {"lean": 40.0, "head": -20.0, "hip": Vector2(10, -68), "ff": Vector2(44, 0 if k == "U" else -20), "fb": Vector2(-54, -8), "jet": 0.4}), "o"], [14, b, "s"]]}
	var calm := Anims.full(b, {"lean": -8.0, "hip": Vector2(0, -86), "hb": Vector2(34, -80), "hf": Vector2(-40, 20), "sw": 200.0, "ff": Vector2(24, 0), "fb": Vector2(-26, 0), "face": "smug"})
	a["super"] = {"keys": [[4, Anims.full(b, {"lean": -10.0, "hf": Vector2(20, -74), "sw": -90.0, "ln": 70.0, "face": "angry", "hip": Vector2(0, -88)}), "o"],
		[8, Anims.full(b, Anims.full(speed, {"hf": Vector2(-40, -20), "sw": 190.0, "ln": 80.0})), "s"],
		[10, Anims.full(b, {"lean": 34.0, "hip": Vector2(22, -66), "ff": Vector2(66, 0), "fb": Vector2(-54, 0), "hf": Vector2(60, 6), "sw": 366.0, "ln": 110.0, "face": "shout"}), "i"],
		[20, calm, "s"], [84, calm, "s"], [98, b, "s"]]}
	c.anims = a
