class_name Salitre
extends RefCounted
## Tío Salitre, el pescador. Grappler de agua: lento y resistente. La caña le da
## alcance, la red atrapa para seguir el combo y de cerca manda con sus agarres.

const WATER := "water"


static func build() -> CharacterData:
	var c := CharacterData.new()
	c.key = "salitre"
	c.display_name = "TÍO SALITRE"
	c.epithet = "El Coloso del Muelle"
	c.hp = 1050
	c.walk_f = 3.8
	c.walk_b = 2.9
	c.run_speed = 9.4
	c.jump_vy = 19.8
	c.jump_vx = 5.4
	c.airdash_speed = 13.0
	c.meter_gain = 1.0
	c.throw_damage = 140
	c.rig = {
		"element": WATER, "scale": 1.13, "hurt_w": 90.0, "hurt_h": 222.0, "push_w": 84.0,
		"torso": 72.0, "neck": 34.0, "arm": 80.0, "leg": 74.0, "arm_w": 24.0, "leg_w": 27.0,
		"blade_from": 14.0, "blade_to": 150.0,
		"palettes": [
			{"skin": Color("d9a47c"), "hair": Color("d8d2c0"), "hair_hi": Color("f1ecdc"),
			"cloth": Color("2f5a62"), "cloth_hi": Color("467f86"), "plate": Color("e0d8c2"),
			"plate_lo": Color("33455c"), "trim": Color("c08a34"), "glove": Color("d9a47c"),
			"boot": Color("3b3a33"), "cape": Color("a67c2e"), "cape_in": Color("7a5a20"),
			"steel": Color("6f7a80"), "glow": Color("6fcfcf"), "gem": Color("b5472f")},
			{"skin": Color("b9835f"), "hair": Color("7d4a2c"), "hair_hi": Color("a8683f"),
			"cloth": Color("5c4a2a"), "cloth_hi": Color("80693c"), "plate": Color("d8c9a8"),
			"plate_lo": Color("6b2a2a"), "trim": Color("8d9aa0"), "glove": Color("b9835f"),
			"boot": Color("2b2a2c"), "cape": Color("47603f"), "cape_in": Color("2f422b"),
			"steel": Color("8a6f4a"), "glow": Color("9fd98a"), "gem": Color("3f7fa8")},
		],
	}
	_moves(c)
	_anims(c)
	c.command_list = [
		["Red de Pesca", "236 + L/M/H  (también en el aire)", "Atrapa al rival para seguir el combo; el botón decide la distancia"],
		["Anzuelo", "214 + L/M", "Lanza la caña lejos y trae al rival; H engancha hacia arriba"],
		["Remolino", "63214 + L/M/H", "Agarre de comando: no se bloquea. H tiene armadura"],
		["Pesca al Vuelo", "623 + L/M/H", "Agarra a quien esté en el aire"],
		["La Gran Captura", "236236 + ataque  (50 de tinta)", "Super: agarre con un pez gigante"],
		["Charco", "U  (con delante o atrás: lejos o a sus pies)", "Único: quien lo pisa anda despacio y no puede correr"],
		["Zambullida", "U con el charco puesto", "Se sumerge, invulnerable, y sale en géiser por el charco"],
		["Latigazo de caña", "5M  /  2M  /  M en el aire", "Golpes de caña a distancia"],
		["Levar Anclas", "6H", "Golpe alto con el ancla que rebota en el suelo"],
	]
	return c


static func _moves(c: CharacterData) -> void:
	var g_l := ["5L", "2L", "5M", "2M", "5H", "2H", "6H"]
	c.add("5L", {"startup": 6, "active": 3, "recovery": 9, "gatling": g_l, "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(15, -190, 125, 70)], "damage": 32, "level": 1, "push": 5.5, "proration": 0.85}})
	c.add("2L", {"startup": 7, "active": 3, "recovery": 10, "gatling": g_l, "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(15, -44, 118, 42)], "damage": 28, "level": 0, "guard": "low", "push": 5.5, "proration": 0.8}})
	c.add("5M", {"startup": 11, "active": 3, "recovery": 18, "gatling": ["2M", "5H", "2H", "6H"], "special_cancel": true, "sound": "whip",
		"hit": {"boxes": [Rect2(40, -200, 320, 74)], "damage": 50, "level": 2, "push": 7.0, "element": WATER}})
	c.add("2M", {"startup": 13, "active": 3, "recovery": 19, "gatling": ["5H", "2H"], "special_cancel": true, "sound": "whip",
		"hit": {"boxes": [Rect2(30, -60, 310, 56)], "damage": 46, "level": 2, "guard": "low", "push": 7.0, "element": WATER}})
	c.add("5H", {"startup": 14, "active": 5, "recovery": 21, "special_cancel": true, "sound": "huge", "motion": {10: Vector2(8, 0)},
		"hit": {"boxes": [Rect2(10, -270, 225, 262)], "damage": 94, "level": 5, "push": 10.0, "air_launch": Vector2(6, -8)}})
	c.add("2H", {"startup": 12, "active": 6, "recovery": 24, "special_cancel": true, "jump_cancel": true, "sound": "huge",
		"invuln": [6, 16, "air"],
		"hit": {"boxes": [Rect2(-10, -350, 150, 315)], "damage": 74, "level": 4, "launch": Vector2(2, -19), "untech_bonus": 9}})
	c.add("6H", {"startup": 25, "active": 4, "recovery": 18, "sound": "huge", "motion": {10: Vector2(9, 0)},
		"hit": {"boxes": [Rect2(10, -280, 210, 275)], "damage": 82, "level": 4, "guard": "high", "launch": Vector2(3, 8), "ground_bounce": true, "untech_bonus": 14}})
	c.add("jL", {"startup": 6, "active": 5, "recovery": 9, "air": true, "gatling": ["jL", "jM", "jH"], "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(5, -165, 115, 80)], "damage": 30, "level": 1, "guard": "high", "air_launch": Vector2(3, -9)}})
	c.add("jM", {"startup": 11, "active": 3, "recovery": 15, "air": true, "gatling": ["jH"], "special_cancel": true, "jump_cancel": true, "sound": "whip",
		"hit": {"boxes": [Rect2(30, -160, 290, 120)], "damage": 48, "level": 2, "guard": "high", "air_launch": Vector2(-2, -10), "element": WATER}})
	c.add("jH", {"startup": 12, "active": 8, "recovery": 20, "air": true, "special_cancel": true, "sound": "huge", "landing": 7,
		"hit": {"boxes": [Rect2(-25, -170, 195, 195)], "damage": 88, "level": 4, "guard": "high", "air_launch": Vector2(4, 10), "ground_bounce": true}})

	# Red: vuela en arco. Atrapa de pie (o hace caer enredado) una vez por combo.
	var net := {"damage": 22, "level": 2, "push": 6.0, "trap": 58, "proration": 0.8, "element": WATER, "air_launch": Vector2(2, -6)}
	var arcs := {"L": Vector2(7, -7), "M": Vector2(11.5, -8), "H": Vector2(16.5, -9)}
	for k: String in arcs:
		c.add("236" + k, {"kind": "special", "anim": "236", "startup": 17, "active": 1, "recovery": 27, "super_cancel": true, "sound": "net",
			"projectile": {"frame": 17, "kind": "net", "offset": Vector2(84, -160), "vel": arcs[k], "grav": 0.62,
				"box": Rect2(-52, -48, 104, 96), "life": 90, "hit": net}})
	c.add("j236", {"kind": "special", "startup": 14, "active": 1, "recovery": 22, "air": true, "landing": 9, "super_cancel": true, "sound": "net",
		"motion": {1: Vector2(1, -3), 15: Vector2(-2, -5)}, "float_until": 14,
		"projectile": {"frame": 14, "kind": "net", "offset": Vector2(66, -90), "vel": Vector2(8, 3), "grav": 0.5,
			"box": Rect2(-52, -48, 104, 96), "life": 90, "hit": net}})

	# Anzuelo: sale recto (H en diagonal) y arrastra al rival hasta su sitio.
	var hooks := {"L": [15, Vector2(32, 0), 12, 50], "M": [19, Vector2(36, 0), 18, 56], "H": [15, Vector2(21, -21), 15, 60]}
	for k: String in hooks:
		var v: Array = hooks[k]
		c.add("214" + k, {"kind": "special", "anim": "214H" if k == "H" else "214", "startup": v[0], "active": 1, "recovery": 35, "super_cancel": true, "sound": "whip",
			"projectile": {"frame": v[0], "kind": "hook", "offset": Vector2(120, -150), "vel": v[1], "tether": true,
				"box": Rect2(-30, -34, 60, 68), "life": v[2],
				"hit": {"damage": v[3], "level": 5, "push": 8.0, "chip": 0.12, "pull": true, "element": WATER, "untech_bonus": 10}}})

	# Remolino: agarre de comando. Más alcance y daño cuanto más lento.
	var spins := {"L": [5, 138.0, 165], "M": [8, 165.0, 190], "H": [12, 195.0, 215]}
	for k: String in spins:
		var v: Array = spins[k]
		var d := {"kind": "special", "anim": "63214", "startup": v[0], "active": 3, "recovery": 36, "sound": "light",
			"grab": {"range": v[1], "time": 44, "end": 66,
				"path": [[0, 100, 0], [8, 70, -60], [14, -70, -90], [20, 80, -120], [26, -80, -150], [32, 70, -200], [38, 30, -250], [44, 90, -6]],
				"fx": [[8, "splash"], [20, "splash"], [32, "splash"], [44, "splash"]],
				"hit": {"damage": v[2], "level": 5, "launch": Vector2(6, -10), "knockdown": true, "proration": 0.6, "element": WATER}}}
		if k == "H":
			d["armor"] = [2, 14]
			d["armor_max"] = 1
		c.add("63214" + k, d)

	# Pesca al Vuelo: antiaéreo. Engancha, recoge carrete y estampa.
	var lifts := {"L": [7, 160.0, 120], "M": [9, 210.0, 138], "H": [12, 265.0, 156]}
	for k: String in lifts:
		var v: Array = lifts[k]
		c.add("623" + k, {"kind": "special", "anim": "623", "startup": v[0], "active": 6, "recovery": 30, "sound": "whip", "invuln": [1, v[0] + 5, "air"],
			"grab": {"air": true, "range": v[1], "height": 340.0, "time": 26, "end": 46,
				"path": [[0, 90, -200], [10, 60, -270], [18, 30, -260], [26, 110, -4]], "fx": [[1, "splash"], [26, "splash"]],
				"hit": {"damage": v[2], "level": 5, "launch": Vector2(5, -9), "knockdown": true, "proration": 0.7, "element": WATER}}})

	c.add("throw", {"kind": "throw", "startup": 4, "active": 2, "recovery": 26, "sound": "light"})
	# Único: vacía un cubo y deja un charco. Pulsado otra vez, bucea hasta él.
	c.add("U", {"kind": "unique", "startup": 15, "active": 1, "recovery": 16, "from_normals": true, "effect": {"frame": 15, "type": "puddle"}, "sound": "cast_water"})
	c.add("UD", {"kind": "unique", "startup": 23, "active": 6, "recovery": 24, "super_cancel": true, "sound": "splash",
		"invuln": [6, 22, "all"], "phase": [6, 24], "effect": {"frame": 15, "type": "surface"},
		"hit": {"boxes": [Rect2(-78, -300, 156, 298)], "damage": 66, "level": 4, "push": 9.0, "chip": 0.12, "element": WATER,
			"launch": Vector2(2.5, -17), "untech_bonus": 12}})
	c.add("super", {"kind": "super", "cost": 50, "startup": 5, "active": 3, "recovery": 48, "flash": 4, "invuln": [1, 9, "all"], "sound": "wave",
		"grab": {"range": 205.0, "time": 74, "end": 104,
			"path": [[0, 100, 0], [10, 60, -170], [20, 130, -300], [34, 180, -370], [50, 180, -285], [58, 180, -250], [68, 180, -70], [74, 180, -8]],
			"fx": [[10, "splash"], [34, "leviathan"], [51, "chomp"], [74, "splash"]],
			"hit": {"damage": 310, "level": 5, "launch": Vector2(6, -13), "knockdown": true, "element": WATER}}})


static func _anims(c: CharacterData) -> void:
	# ln = sedal extendido más allá de la punta; prop = lo que lleva en la mano
	var b := {"hip": Vector2(-2, -74), "lean": 9.0, "head": 0.0, "hoff": Vector2.ZERO,
		"ff": Vector2(42, 0), "fb": Vector2(-40, 0), "ffa": 0.0, "fba": 0.0,
		"hf": Vector2(-14, 44), "hb": Vector2(58, 22), "sw": -112.0, "sl": 1.0, "grip": 0.0,
		"rot": 0.0, "sq": Vector2.ONE, "face": "calm", "ln": 0.0, "prop": "rod"}
	var a := Anims.common(b, {
		"run": {"hf": Vector2(-34, 36), "sw": -150.0, "hb": Vector2(46, 16)},
		"crouch": {"hf": Vector2(-14, 34), "sw": -118.0},
		"jump_up": {"hf": Vector2(-20, 34), "sw": -120.0},
		"jump_fall": {"hf": Vector2(-26, 6), "sw": -110.0},
		"airdash_f": {"hf": Vector2(-36, 40), "sw": -170.0},
		"airdash_b": {"hf": Vector2(20, 30), "sw": -80.0},
		"block": {"hf": Vector2(36, 26), "sw": -92.0, "hb": Vector2(40, -8)},
		"hurt": {"hf": Vector2(-20, 44), "sw": -140.0},
		"air_hurt": {"hf": Vector2(20, -40), "sw": -60.0},
		"down": {"hf": Vector2(34, -40), "sw": -70.0},
		"wakeup": {"hf": Vector2(34, 40), "sw": -70.0},
		"grab": {"hf": Vector2(-34, 36), "sw": -140.0},
		"win": {"hf": Vector2(30, -70), "sw": -70.0, "hb": Vector2(-50, 40), "lean": -8.0, "head": -8.0},
		"intro": {"hf": Vector2(44, 30), "sw": -48.0, "ln": 40.0, "hb": Vector2(40, 44), "hip": Vector2(-2, -66), "lean": 4.0},
	})
	var mv := c.moves
	var cr := {"hip": Vector2(-4, -42), "lean": 18.0, "ff": Vector2(42, 0), "fb": Vector2(-40, 0), "hf": Vector2(-14, 34), "sw": -118.0}
	var air := {"hf": Vector2(-26, 6), "sw": -110.0, "ff": Vector2(26, -14), "fb": Vector2(-28, -26), "ffa": 16.0, "fba": 30.0}
	a["5L"] = Anims.attack(mv["5L"], b, {}, {"lean": -4.0, "hb": Vector2(-44, -24), "face": "angry"},
		{"lean": 28.0, "hip": Vector2(12, -70), "hb": Vector2(104, -4), "face": "angry"}, {"hb": Vector2(92, 26)})
	a["2L"] = Anims.attack(mv["2L"], b, cr, {"hip": Vector2(-10, -46), "lean": 6.0, "ff": Vector2(12, -22)},
		{"hip": Vector2(-12, -46), "lean": -8.0, "ff": Vector2(108, -8), "ffa": -32.0, "fb": Vector2(-34, 0), "face": "angry"}, {})
	# Latigazos: la caña cae y el sedal se dispara
	a["5M"] = Anims.attack(mv["5M"], b, {}, {"lean": -14.0, "hf": Vector2(-34, -34), "sw": -165.0, "hb": Vector2(50, 10), "face": "angry"},
		{"lean": 22.0, "hip": Vector2(12, -70), "ff": Vector2(58, 0), "hf": Vector2(58, -8), "sw": 3.0, "ln": 130.0, "hb": Vector2(-46, 20), "face": "shout"},
		{"hf": Vector2(56, 0), "sw": 10.0, "ln": 20.0})
	a["2M"] = Anims.attack(mv["2M"], b, cr, {"hip": Vector2(-8, -46), "lean": 0.0, "hf": Vector2(-36, -20), "sw": -160.0, "face": "angry"},
		{"hip": Vector2(8, -42), "lean": 32.0, "hf": Vector2(56, 30), "sw": 14.0, "ln": 130.0, "ff": Vector2(58, 0), "fb": Vector2(-50, 0), "hb": Vector2(-46, 10), "face": "angry"},
		{"sw": 6.0, "ln": 20.0})
	a["5H"] = Anims.attack(mv["5H"], b, {}, {"prop": "anchor", "lean": -20.0, "hip": Vector2(-14, -76), "hf": Vector2(-34, -44), "sw": -210.0, "grip": 1.0, "face": "angry", "sq": Vector2(0.94, 1.08)},
		{"prop": "anchor", "lean": 34.0, "hip": Vector2(20, -60), "ff": Vector2(66, 0), "fb": Vector2(-50, 0), "hf": Vector2(56, 18), "sw": 10.0, "grip": 1.0, "face": "shout", "sq": Vector2(1.12, 0.92)},
		{"hf": Vector2(44, 40), "sw": 34.0})
	a["2H"] = Anims.attack(mv["2H"], b, {}, {"prop": "anchor", "hip": Vector2(-8, -44), "lean": 34.0, "hf": Vector2(4, 50), "sw": 70.0, "sl": 0.6, "grip": 1.0, "sq": Vector2(1.12, 0.88), "face": "angry"},
		{"prop": "anchor", "hip": Vector2(10, -86), "lean": -8.0, "hf": Vector2(40, -60), "sw": -80.0, "grip": 1.0, "ff": Vector2(38, 0), "face": "shout", "sq": Vector2(0.92, 1.1)},
		{"hf": Vector2(4, -70), "sw": -118.0})
	a["6H"] = Anims.attack(mv["6H"], b, {}, {"prop": "anchor", "hip": Vector2(-4, -98), "lean": -18.0, "hf": Vector2(-8, -84), "sw": -130.0, "grip": 1.0, "ff": Vector2(44, -34), "ffa": -20.0, "face": "shout"},
		{"prop": "anchor", "hip": Vector2(22, -54), "lean": 42.0, "hf": Vector2(56, 24), "sw": 22.0, "grip": 1.0, "ff": Vector2(66, 0), "fb": Vector2(-46, 0), "face": "shout", "sq": Vector2(1.16, 0.86)}, {})
	a["jL"] = Anims.attack(mv["jL"], b, air, {"ff": Vector2(26, -40), "fb": Vector2(-10, -30), "hb": Vector2(-30, -40)},
		{"ff": Vector2(20, -40), "fb": Vector2(-26, -26), "lean": 28.0, "hb": Vector2(96, 26), "face": "angry"}, {"hb": Vector2(78, 60)})
	a["jM"] = Anims.attack(mv["jM"], b, air, {"ff": Vector2(30, -44), "fb": Vector2(0, -36), "lean": -10.0, "hf": Vector2(-30, -44), "sw": -160.0, "face": "angry"},
		{"ff": Vector2(16, -40), "fb": Vector2(-40, -34), "fba": 46.0, "lean": 24.0, "hf": Vector2(56, 8), "sw": 14.0, "ln": 110.0, "face": "shout"}, {"sw": 24.0, "ln": 20.0})
	a["jH"] = Anims.attack(mv["jH"], b, air, {"prop": "anchor", "ff": Vector2(24, -48), "fb": Vector2(-30, -44), "lean": -20.0, "hf": Vector2(-14, -78), "sw": -150.0, "grip": 1.0, "face": "angry"},
		{"prop": "anchor", "ff": Vector2(0, -40), "fb": Vector2(-44, -50), "fba": 60.0, "lean": 38.0, "hf": Vector2(44, 34), "sw": 58.0, "grip": 1.0, "face": "shout"}, {"hf": Vector2(24, 54), "sw": 80.0})
	a["236"] = Anims.attack(mv["236M"], b, {}, {"prop": "net", "lean": -20.0, "hip": Vector2(-14, -70), "hf": Vector2(-46, -30), "sw": -160.0, "hb": Vector2(-20, -40), "face": "angry"},
		{"prop": "none", "lean": 26.0, "hip": Vector2(16, -66), "ff": Vector2(60, 0), "fb": Vector2(-46, 0), "hf": Vector2(72, -26), "sw": -20.0, "hb": Vector2(70, 0), "face": "shout"}, {})
	a["j236"] = Anims.attack(mv["j236"], b, air, {"prop": "net", "lean": -16.0, "hf": Vector2(-40, -40), "sw": -150.0, "hb": Vector2(-20, -44), "ff": Vector2(28, -44), "fb": Vector2(-12, -40)},
		{"prop": "none", "lean": 28.0, "hf": Vector2(66, 14), "sw": 20.0, "hb": Vector2(60, 30), "ff": Vector2(14, -36), "fb": Vector2(-40, -36), "fba": 50.0, "face": "shout"}, {})
	var cast := Anims.full(b, {"lean": 18.0, "hip": Vector2(10, -70), "ff": Vector2(54, 0), "fb": Vector2(-46, 0), "hf": Vector2(56, 0), "sw": -14.0, "grip": 1.0, "face": "shout"})
	a["214"] = Anims.attack(mv["214M"], b, {}, {"lean": -16.0, "hip": Vector2(-12, -74), "hf": Vector2(-30, -46), "sw": -170.0, "grip": 1.0, "face": "angry"}, cast, {"lean": 0.0, "hf": Vector2(30, 0), "sw": -52.0})
	a["214H"] = Anims.attack(mv["214H"], b, {}, {"lean": 14.0, "hip": Vector2(-12, -56), "hf": Vector2(-30, 20), "sw": -190.0, "grip": 1.0, "face": "angry"},
		Anims.full(cast, {"lean": -6.0, "hf": Vector2(40, -34), "sw": -50.0}), {"sw": -80.0})
	var arms := {"prop": "none", "hf": Vector2(-40, -20), "hb": Vector2(-24, -34), "lean": -10.0, "face": "angry"}
	var lunge := {"prop": "none", "hf": Vector2(92, 0), "hb": Vector2(96, -22), "lean": 34.0, "hip": Vector2(18, -64), "ff": Vector2(64, 0), "fb": Vector2(-50, 0), "face": "shout"}
	a["63214"] = Anims.attack(mv["63214M"], b, {}, arms, lunge, {"hf": Vector2(66, 14), "hb": Vector2(60, 0)})
	a["throw"] = Anims.attack(mv["throw"], b, {}, {"hb": Vector2(-10, -10), "lean": 0.0}, {"hb": Vector2(96, -10), "lean": 30.0, "hip": Vector2(12, -68), "face": "angry"}, {})
	a["super"] = {"keys": [[4, Anims.full(b, Anims.full(arms, {"face": "happy", "sq": Vector2(0.94, 1.08), "hf": Vector2(-50, -60), "hb": Vector2(50, -60)})), "o"],
		[5, Anims.full(b, lunge), "i"], [20, Anims.full(b, lunge), "s"], [55, b, "s"]]}
	a["623"] = Anims.attack(mv["623M"], b, {}, {"lean": 24.0, "hip": Vector2(-8, -46), "hf": Vector2(-20, 40), "sw": -200.0, "grip": 1.0, "face": "angry"},
		{"lean": -10.0, "hip": Vector2(6, -84), "hf": Vector2(36, -60), "sw": -62.0, "ln": 90.0, "grip": 1.0, "face": "shout", "sq": Vector2(0.94, 1.08)}, {"ln": 30.0})
	a["U"] = Anims.attack(mv["U"], b, {}, {"prop": "bucket", "lean": -18.0, "hip": Vector2(-14, -70), "hf": Vector2(-44, 10), "sw": -150.0, "hb": Vector2(-30, 24), "face": "angry"},
		{"prop": "bucket", "lean": 30.0, "hip": Vector2(16, -62), "ff": Vector2(58, 0), "fb": Vector2(-48, 0), "hf": Vector2(66, 4), "sw": 24.0, "hb": Vector2(56, 24), "face": "shout"}, {})
	# Se tapa la nariz, se derrite en el agua y sale disparado
	var plop := Anims.full(b, {"prop": "none", "sq": Vector2(1.5, 0.05), "hb": Vector2(30, 0), "hf": Vector2(-40, 10)})
	var geyser := Anims.full(b, {"prop": "none", "hip": Vector2(0, -92), "lean": -4.0, "hf": Vector2(34, -78), "hb": Vector2(-34, -78), "ff": Vector2(20, -14), "ffa": 40.0, "fb": Vector2(-20, -8), "fba": 40.0, "face": "shout", "sq": Vector2(0.84, 1.22)})
	a["UD"] = {"keys": [[4, Anims.full(b, {"prop": "none", "hip": Vector2(0, -96), "hb": Vector2(36, -28), "hf": Vector2(-50, -50), "ff": Vector2(14, -34), "fb": Vector2(-14, -34), "face": "happy", "sq": Vector2(0.9, 1.12)}), "o"],
		[8, plop, "i"], [21, plop, "s"], [23, geyser, "i"], [30, Anims.full(geyser, {"sq": Vector2.ONE}), "s"],
		[38, Anims.full(b, {"prop": "none", "hip": Vector2(0, -50), "lean": 16.0, "sq": Vector2(1.12, 0.88)}), "s"], [52, b, "s"]]}
	# Animaciones con el rival ya agarrado
	var hold := Anims.full(b, {"prop": "none", "hf": Vector2(70, -10), "hb": Vector2(74, -30), "face": "angry", "lean": 10.0})
	a["grab_63214"] = {"keys": [[4, hold, "o"],
		[14, Anims.full(hold, {"hf": Vector2(-70, -30), "hb": Vector2(-60, -44), "lean": -20.0}), "s"], [20, Anims.full(hold, {"hf": Vector2(74, -40), "hb": Vector2(66, -54), "lean": 20.0}), "s"],
		[26, Anims.full(hold, {"hf": Vector2(-70, -54), "hb": Vector2(-60, -66), "lean": -20.0}), "s"], [32, Anims.full(hold, {"hf": Vector2(56, -76), "hb": Vector2(46, -84), "lean": 10.0, "face": "shout"}), "s"],
		[38, Anims.full(hold, {"hf": Vector2(16, -96), "hb": Vector2(28, -96), "lean": -10.0, "face": "shout", "sq": Vector2(0.92, 1.1)}), "s"],
		[44, Anims.full(hold, {"hf": Vector2(78, 40), "hb": Vector2(70, 34), "lean": 44.0, "hip": Vector2(14, -50), "ff": Vector2(62, 0), "face": "shout", "sq": Vector2(1.16, 0.86)}), "i"],
		[52, Anims.full(hold, {"hf": Vector2(70, 40), "hb": Vector2(62, 34), "lean": 40.0, "hip": Vector2(12, -52), "ff": Vector2(62, 0)}), "s"], [66, b, "s"]]}
	a["grab_623"] = {"keys": [[3, Anims.full(b, {"hf": Vector2(40, -56), "sw": -58.0, "grip": 1.0, "ln": 40.0, "lean": -6.0, "face": "angry"}), "o"],
		[16, Anims.full(b, {"hf": Vector2(-10, -70), "sw": -96.0, "grip": 1.0, "ln": 60.0, "lean": -20.0, "face": "shout"}), "s"],
		[26, Anims.full(b, {"hf": Vector2(56, 20), "sw": 24.0, "grip": 1.0, "ln": 10.0, "lean": 36.0, "hip": Vector2(12, -56), "ff": Vector2(58, 0), "face": "shout"}), "i"],
		[34, Anims.full(b, {"hf": Vector2(52, 24), "sw": 22.0, "grip": 1.0, "lean": 32.0, "hip": Vector2(10, -58), "ff": Vector2(58, 0)}), "s"], [46, b, "s"]]}
	var proud := Anims.full(b, {"prop": "none", "lean": -14.0, "hf": Vector2(60, -60), "hb": Vector2(-50, 40), "face": "happy"})
	a["grab_super"] = {"keys": [[4, hold, "o"], [10, Anims.full(hold, {"hf": Vector2(20, -90), "hb": Vector2(34, -92), "lean": -12.0, "face": "shout"}), "s"],
		[16, Anims.full(hold, {"hf": Vector2(70, -84), "hb": Vector2(80, -84), "lean": 10.0, "face": "shout", "sq": Vector2(0.92, 1.1)}), "i"], [30, proud, "s"], [90, proud, "s"], [104, b, "s"]]}
	c.anims = a
