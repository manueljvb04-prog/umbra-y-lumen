class_name Osario
extends RefCounted
## Fray Osario, el carcelero encapuchado. Setplay: de cerca es discreto, pero cada
## derribo le da tiempo a sembrar muertos. Las ánimas flotan a la espera, el cadáver
## de la Fosa sujeta los tobillos de quien se levanta, y su Único les da la orden de atacar.

const DEAD := "soul"


static func build() -> CharacterData:
	var c := CharacterData.new()
	c.key = "osario"
	c.display_name = "FRAY OSARIO"
	c.epithet = "El Carcelero de Ánimas"
	c.hp = 1000
	c.walk_f = 4.5
	c.walk_b = 3.6
	c.run_speed = 10.4
	c.jump_vy = 20.4
	c.jump_vx = 5.8
	c.airdash_speed = 14.5
	c.meter_gain = 1.0
	c.throw_damage = 120
	c.rig = {
		"element": DEAD, "scale": 1.05, "face": 0.68, "face_y": 9.0, "hurt_w": 70.0, "hurt_h": 218.0, "push_w": 70.0,
		"torso": 66.0, "neck": 34.0, "arm": 78.0, "leg": 78.0, "arm_w": 17.0, "leg_w": 11.0,
		"blade_from": 10.0, "blade_to": 40.0,
		"palettes": [
			{"skin": Color("d9d0b4"), "hair": Color("2b3331"), "hair_hi": Color("5a6b62"),
			"cloth": Color("3a4541"), "cloth_hi": Color("56655d"), "plate": Color("475450"),
			"plate_lo": Color("262e2c"), "trim": Color("9a7440"), "glove": Color("d9d0b4"),
			"boot": Color("b9ae90"), "cape": Color("2b3331"), "cape_in": Color("171c1b"),
			"steel": Color("b4b9b0"), "glow": Color("86dd7c"), "gem": Color("cbff9e")},
			{"skin": Color("cfc7bd"), "hair": Color("4a2327"), "hair_hi": Color("8a4a48"),
			"cloth": Color("613035"), "cloth_hi": Color("854c4c"), "plate": Color("733c40"),
			"plate_lo": Color("3d1c20"), "trim": Color("b9a37a"), "glove": Color("cfc7bd"),
			"boot": Color("a59c90"), "cape": Color("4a2327"), "cape_in": Color("271214"),
			"steel": Color("c4a878"), "glow": Color("7cc9e6"), "gem": Color("c4f2ff")},
		],
	}
	_moves(c)
	_anims(c)
	c.command_list = [
		["Abrazo de la Fosa", "214 + L/M/H", "Tras un derribo: un cadáver sujeta al rival cuando se levanta"],
		["Ánima en Pena", "236 + L/M/H  (también en el aire)", "Deja un espectro flotando: cerca, a media distancia o lejos"],
		["¡Obedeced!", "U con un muerto fuera", "Único: el ánima se lanza al rival; el cadáver salta de su fosa"],
		["Arrastre", "U sin muertos", "Único: la cadena engancha al rival y lo trae"],
		["Grillete del Cielo", "623 + L/M/H", "Antiaéreo que estampa contra el suelo; encadena con la Fosa"],
		["Siega", "3H", "Barrido largo que derriba; encadena con la Fosa"],
		["Campanada", "6H", "Golpe alto con las cadenas"],
		["Danza Macabra", "236236 + ataque  (50 de tinta)", "Super: una procesión de esqueletos cruza la pantalla"],
	]
	return c


static func _moves(c: CharacterData) -> void:
	var g_l := ["5L", "2L", "5M", "2M", "5H", "2H", "3H", "6H"]
	var graves := ["214L", "214M", "214H"]
	c.add("5L", {"startup": 6, "active": 3, "recovery": 9, "gatling": g_l, "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(15, -185, 118, 62)], "damage": 32, "level": 1, "push": 5.5, "proration": 0.85}})
	c.add("2L", {"startup": 6, "active": 3, "recovery": 9, "gatling": g_l, "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(15, -46, 112, 44)], "damage": 29, "level": 0, "guard": "low", "push": 5.5, "proration": 0.8}})
	c.add("5M", {"startup": 10, "active": 4, "recovery": 14, "gatling": ["2M", "5H", "2H", "3H", "6H"], "special_cancel": true, "sound": "chain",
		"hit": {"boxes": [Rect2(30, -190, 255, 72)], "damage": 52, "level": 2, "push": 7.0}})
	c.add("2M", {"startup": 11, "active": 4, "recovery": 17, "gatling": ["5H", "2H", "3H"], "special_cancel": true, "sound": "chain",
		"hit": {"boxes": [Rect2(25, -52, 240, 50)], "damage": 48, "level": 2, "guard": "low", "push": 7.0}})
	c.add("5H", {"startup": 14, "active": 5, "recovery": 21, "gatling": ["3H"], "special_cancel": true, "sound": "chain", "motion": {11: Vector2(6, 0)},
		"hit": {"boxes": [Rect2(10, -255, 275, 248)], "damage": 88, "level": 4, "push": 10.0, "air_launch": Vector2(5, -9)}})
	c.add("3H", {"startup": 14, "active": 4, "recovery": 22, "gatling": graves, "special_cancel": true, "sound": "chain",
		"hit": {"boxes": [Rect2(15, -56, 290, 54)], "damage": 74, "level": 4, "guard": "low", "push": 9.0, "launch": Vector2(3, -8), "knockdown": true}})
	c.add("2H", {"startup": 12, "active": 6, "recovery": 24, "special_cancel": true, "jump_cancel": true, "sound": "chain", "invuln": [7, 16, "air"],
		"hit": {"boxes": [Rect2(-15, -360, 150, 325)], "damage": 74, "level": 4, "launch": Vector2(1.5, -19), "untech_bonus": 9}})
	c.add("6H", {"startup": 24, "active": 4, "recovery": 18, "sound": "chain", "motion": {13: Vector2(8, 0)},
		"hit": {"boxes": [Rect2(5, -270, 200, 265)], "damage": 78, "level": 4, "guard": "high", "launch": Vector2(2, 8), "ground_bounce": true, "untech_bonus": 12}})
	c.add("jL", {"startup": 6, "active": 5, "recovery": 9, "air": true, "gatling": ["jL", "jM", "jH"], "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(5, -165, 110, 85)], "damage": 27, "level": 1, "guard": "high", "air_launch": Vector2(3, -9)}})
	c.add("jM", {"startup": 9, "active": 4, "recovery": 14, "air": true, "gatling": ["jH"], "special_cancel": true, "jump_cancel": true, "sound": "chain",
		"hit": {"boxes": [Rect2(15, -165, 225, 100)], "damage": 44, "level": 2, "guard": "high", "air_launch": Vector2(3, -10)}})
	c.add("jH", {"startup": 12, "active": 7, "recovery": 18, "air": true, "special_cancel": true, "sound": "chain", "landing": 6,
		"hit": {"boxes": [Rect2(-25, -160, 220, 190)], "damage": 82, "level": 4, "guard": "high", "air_launch": Vector2(4, 9), "ground_bounce": true}})

	# Ánima en Pena: se queda flotando casi quieta; estorba, y espera órdenes.
	var soul := {"frame": 13, "kind": "soul", "vel": Vector2(1.5, 0), "box": Rect2(-34, -44, 68, 88), "life": 300, "delay": 10, "undead": true,
		"hit": {"damage": 52, "level": 3, "push": 5.0, "chip": 0.12, "element": DEAD, "air_launch": Vector2(3, -10)}}
	var spots := {"L": 120.0, "M": 270.0, "H": 440.0}
	for k: String in spots:
		var s: Dictionary = soul.duplicate(true)
		s.offset = Vector2(spots[k], -122)
		c.add("236" + k, {"kind": "special", "anim": "236", "startup": 13, "active": 1, "recovery": 14, "super_cancel": true, "sound": "cast_soul", "projectile": s})
	var fly: Dictionary = soul.duplicate(true)
	fly.merge({"frame": 13, "offset": Vector2(80, -70)}, true)
	c.add("j236", {"kind": "special", "startup": 13, "active": 1, "recovery": 16, "air": true, "float_until": 15, "landing": 6, "sound": "cast_soul",
		"motion": {1: Vector2(-1, -4)}, "projectile": fly})

	# Abrazo de la Fosa: el cadáver sale bajo el rival y le sujeta los tobillos mientras
	# golpea. Espera a que se levante, así que Osario actúa libre durante toda la guardia.
	var graves_at := {"L": [13, 20, 3, 21], "M": [14, 23, 4, 23], "H": [16, 25, 5, 28]}   # inicio, espera, golpes, recuperación
	for k: String in graves_at:
		var v: Array = graves_at[k]
		c.add("214" + k, {"kind": "special", "anim": "214", "startup": v[0], "active": 1, "recovery": v[3], "super_cancel": true, "sound": "cast_soul",
			"projectile": {"frame": v[0], "kind": "corpse", "grounded": true, "track": true, "chase": 2.5, "clashes": false, "undead": true, "delay": v[1],
				"box": Rect2(-56, -112, 112, 112), "life": v[1] + 74, "hits_left": v[2], "hit_gap": 12,
				"hit": {"damage": 24, "level": 0, "push": 1.2, "chip": 0.1, "element": DEAD, "air_launch": Vector2(0.4, -7), "proration": 0.85}}})

	# Grillete del Cielo: engancha arriba y estampa abajo
	for t: Array in [["L", 9, 24, 62, "air"], ["M", 11, 26, 76, "air"], ["H", 11, 34, 88, "all"]]:
		c.add("623" + t[0], {"kind": "special", "anim": "623", "startup": t[1], "active": 6, "recovery": t[2], "gatling": graves, "super_cancel": true, "sound": "chain",
			"invuln": [1, t[1] + 4, t[4]],
			"hit": {"boxes": [Rect2(-20, -390, 205, 330)], "damage": t[3], "level": 4, "push": 8.0, "chip": 0.12, "element": DEAD, "launch": Vector2(2, 15), "knockdown": true}})

	c.add("throw", {"kind": "throw", "startup": 4, "active": 2, "recovery": 26, "sound": "light"})
	# Único. Sin muertos fuera, la cadena trae al rival; con ellos, les da la orden.
	c.add("U", {"kind": "unique", "startup": 17, "active": 3, "recovery": 21, "from_normals": true, "super_cancel": true, "sound": "chain",
		"hit": {"boxes": [Rect2(30, -165, 380, 66)], "damage": 46, "level": 3, "push": 4.0, "pull": true, "element": DEAD}})
	var order := {"frame": 6, "type": "command",
		"soul": {"damage": 76, "level": 4, "push": 8.0, "chip": 0.15, "element": DEAD, "launch": Vector2(4, -13), "untech_bonus": 6},
		"corpse": {"damage": 78, "level": 4, "push": 6.0, "chip": 0.15, "element": DEAD, "launch": Vector2(1, -19), "untech_bonus": 8}}
	c.add("UO", {"kind": "unique", "startup": 6, "active": 1, "recovery": 13, "from_normals": true, "super_cancel": true, "effect": order, "sound": "order"})
	c.add("jUO", {"kind": "unique", "startup": 6, "active": 1, "recovery": 13, "air": true, "from_normals": true, "effect": order, "sound": "order"})

	c.add("super", {"kind": "super", "cost": 50, "startup": 10, "active": 1, "recovery": 26, "flash": 4, "invuln": [1, 12, "all"], "sound": "cast_soul",
		"projectile": {"frame": 10, "kind": "parade", "grounded": true, "offset": Vector2(-70, 0), "vel": Vector2(6.0, 0), "clashes": false, "box": Rect2(-150, -165, 300, 165),
			"life": 200, "delay": 4, "hits_left": 10, "hit_gap": 9,
			"hit": {"damage": 36, "level": 3, "push": 5.5, "chip": 0.14, "element": DEAD, "air_launch": Vector2(5, -8), "meter": 0.0},
			"final": {"damage": 130, "level": 5, "push": 14.0, "chip": 0.2, "element": DEAD, "launch": Vector2(8, -15), "knockdown": true, "meter": 0.0}}})


static func _anims(c: CharacterData) -> void:
	# ln = cadena desplegada desde la mano; si es 0, cuelga el grillete
	var b := {"hip": Vector2(-2, -80), "lean": 10.0, "head": 4.0, "hoff": Vector2.ZERO,
		"ff": Vector2(26, 0), "fb": Vector2(-24, 0), "ffa": 0.0, "fba": 0.0,
		"hf": Vector2(34, 34), "hb": Vector2(16, 52), "sw": 60.0, "sl": 1.0, "grip": 0.0,
		"rot": 0.0, "sq": Vector2.ONE, "face": "calm", "ln": 0.0}
	var a := Anims.common(b, {
		"walk": {"lean": 14.0, "hb": Vector2(-34, 52), "hf": Vector2(20, 44)},
		"run": {"lean": 34.0, "hf": Vector2(-30, 40), "hb": Vector2(-52, 34)},
		"crouch": {"hip": Vector2(-4, -44), "lean": 20.0, "hf": Vector2(36, 30), "hb": Vector2(14, 44)},
		"jump_up": {"hf": Vector2(24, 30), "hb": Vector2(-24, 44)},
		"jump_fall": {"hf": Vector2(38, -20), "hb": Vector2(-44, -24)},
		"airdash_f": {"hf": Vector2(-30, 44), "hb": Vector2(-50, 30)},
		"block": {"hf": Vector2(38, -12), "hb": Vector2(36, 14)},
		"hurt": {"hf": Vector2(-18, 40)}, "air_hurt": {"hf": Vector2(20, -40)},
		"down": {"hf": Vector2(30, -30)}, "wakeup": {"hf": Vector2(30, 40)}, "grab": {"hf": Vector2(-30, 40)},
		"win": {"hf": Vector2(34, -64), "hb": Vector2(-44, -50), "lean": -8.0, "head": -8.0, "hip": Vector2(0, -86)},
		"intro": {"hf": Vector2(20, 14), "hb": Vector2(24, 18), "lean": 18.0, "head": 16.0},
	})
	var mv := c.moves
	var cr := {"hip": Vector2(-4, -44), "lean": 20.0, "ff": Vector2(34, 0), "fb": Vector2(-32, 0), "hf": Vector2(36, 30), "hb": Vector2(14, 44)}
	var air := {"hf": Vector2(38, -20), "hb": Vector2(-44, -24), "ff": Vector2(20, -12), "fb": Vector2(-20, -20), "ffa": 16.0, "fba": 24.0}
	a["5L"] = Anims.attack(mv["5L"], b, {}, {"hb": Vector2(-22, -8), "lean": 0.0, "face": "angry"}, {"lean": 24.0, "hip": Vector2(10, -78), "hb": Vector2(100, 2), "face": "angry"}, {"hb": Vector2(86, 24)})
	a["2L"] = Anims.attack(mv["2L"], b, cr, {"hip": Vector2(-8, -48), "lean": 8.0, "hb": Vector2(-10, 30)}, {"hip": Vector2(4, -44), "lean": 36.0, "hb": Vector2(86, 50), "ff": Vector2(46, 0), "fb": Vector2(-34, 0), "hf": Vector2(20, 30), "face": "angry"}, {})
	a["5M"] = Anims.attack(mv["5M"], b, {}, {"lean": -10.0, "hf": Vector2(-44, -20), "sw": 190.0, "ln": 40.0, "hb": Vector2(40, 20), "face": "angry"},
		{"lean": 24.0, "hip": Vector2(12, -76), "ff": Vector2(48, 0), "fb": Vector2(-36, 0), "hf": Vector2(70, -4), "sw": 360.0, "ln": 135.0, "hb": Vector2(-40, 24), "face": "shout"}, {"hf": Vector2(58, 10), "sw": 384.0, "ln": 60.0})
	a["2M"] = Anims.attack(mv["2M"], b, cr, {"hip": Vector2(-8, -46), "lean": 4.0, "hf": Vector2(-44, 10), "sw": 180.0, "ln": 40.0, "face": "angry"},
		{"hip": Vector2(8, -42), "lean": 36.0, "ff": Vector2(48, 0), "fb": Vector2(-40, 0), "hf": Vector2(60, 46), "sw": 364.0, "ln": 125.0, "hb": Vector2(-36, 20), "face": "angry"}, {"ln": 50.0})
	a["5H"] = Anims.attack(mv["5H"], b, {}, {"lean": -20.0, "hip": Vector2(-12, -82), "hf": Vector2(-24, -72), "hb": Vector2(-10, -66), "sw": 215.0, "ln": 90.0, "face": "angry", "sq": Vector2(0.95, 1.06)},
		{"lean": 36.0, "hip": Vector2(20, -64), "ff": Vector2(60, 0), "fb": Vector2(-46, 0), "hf": Vector2(66, 14), "hb": Vector2(58, 30), "sw": 372.0, "ln": 140.0, "face": "shout", "sq": Vector2(1.1, 0.93)}, {"sw": 404.0, "ln": 70.0, "hf": Vector2(50, 40)})
	a["3H"] = Anims.attack(mv["3H"], b, {}, {"hip": Vector2(-10, -50), "lean": 10.0, "hf": Vector2(-50, 20), "sw": 170.0, "ln": 90.0, "hb": Vector2(34, 30), "face": "angry"},
		{"hip": Vector2(12, -44), "lean": 40.0, "ff": Vector2(56, 0), "fb": Vector2(-44, 0), "hf": Vector2(64, 50), "sw": 366.0, "ln": 165.0, "hb": Vector2(-40, 6), "face": "shout"}, {"hf": Vector2(40, 50), "sw": 392.0, "ln": 80.0})
	a["2H"] = Anims.attack(mv["2H"], b, {}, {"hip": Vector2(-6, -50), "lean": 28.0, "hf": Vector2(6, 52), "sw": 100.0, "ln": 20.0, "face": "angry", "sq": Vector2(1.1, 0.88)},
		{"hip": Vector2(8, -88), "lean": -8.0, "head": -10.0, "hf": Vector2(34, -72), "sw": -82.0, "ln": 120.0, "hb": Vector2(-34, 40), "face": "shout", "sq": Vector2(0.92, 1.1)}, {"hf": Vector2(4, -72), "sw": -120.0, "ln": 60.0})
	a["6H"] = Anims.attack(mv["6H"], b, {}, {"hip": Vector2(-8, -92), "lean": -20.0, "hf": Vector2(-8, -84), "hb": Vector2(6, -82), "sw": 220.0, "ln": 50.0, "ff": Vector2(30, -20), "face": "shout", "sq": Vector2(0.94, 1.08)},
		{"hip": Vector2(22, -58), "lean": 44.0, "ff": Vector2(58, 0), "fb": Vector2(-42, 0), "hf": Vector2(62, 26), "hb": Vector2(54, 40), "sw": 400.0, "ln": 80.0, "face": "shout", "sq": Vector2(1.14, 0.88)}, {})
	a["jL"] = Anims.attack(mv["jL"], b, air, {"hb": Vector2(-20, -20)}, {"lean": 24.0, "ff": Vector2(16, -26), "fb": Vector2(-22, -20), "hb": Vector2(92, 24), "face": "angry"}, {})
	a["jM"] = Anims.attack(mv["jM"], b, air, {"hf": Vector2(-40, -30), "sw": 200.0, "ln": 40.0, "lean": -8.0, "face": "angry"},
		{"lean": 26.0, "ff": Vector2(12, -28), "fb": Vector2(-30, -26), "hf": Vector2(66, 14), "sw": 374.0, "ln": 110.0, "face": "shout"}, {"ln": 40.0})
	a["jH"] = Anims.attack(mv["jH"], b, air, {"lean": -16.0, "hf": Vector2(-14, -78), "hb": Vector2(4, -76), "sw": 220.0, "ln": 70.0, "ff": Vector2(22, -30), "face": "angry"},
		{"lean": 38.0, "ff": Vector2(0, -28), "fb": Vector2(-38, -34), "hf": Vector2(54, 36), "hb": Vector2(46, 46), "sw": 412.0, "ln": 90.0, "face": "shout"}, {"sw": 440.0, "ln": 40.0})
	# Invocar: alza el puño encadenado y tira
	a["236"] = Anims.attack(mv["236M"], b, {}, {"lean": 20.0, "hip": Vector2(-6, -66), "hf": Vector2(30, 56), "hb": Vector2(20, 60), "face": "angry", "sq": Vector2(1.08, 0.92)},
		{"lean": -4.0, "hip": Vector2(4, -88), "hf": Vector2(78, -34), "hb": Vector2(-30, 40), "face": "shout", "sq": Vector2(0.94, 1.07)}, {"hf": Vector2(66, -14)})
	a["j236"] = Anims.attack(mv["j236"], b, air, {"lean": -8.0, "hf": Vector2(-20, -40)}, {"lean": 18.0, "hf": Vector2(76, 0), "ff": Vector2(14, -24), "fb": Vector2(-24, -24), "face": "shout"}, {})
	a["214"] = Anims.attack(mv["214M"], b, {}, {"lean": -10.0, "hip": Vector2(-4, -88), "hf": Vector2(22, -78), "hb": Vector2(6, -78), "face": "shout", "sq": Vector2(0.93, 1.08)},
		{"lean": 46.0, "hip": Vector2(8, -50), "ff": Vector2(40, 0), "fb": Vector2(-36, 0), "hf": Vector2(50, 58), "hb": Vector2(40, 62), "face": "angry", "sq": Vector2(1.12, 0.88)}, {"lean": 30.0, "hf": Vector2(56, 20), "hb": Vector2(50, 26)})
	a["623"] = Anims.attack(mv["623M"], b, {}, {"hip": Vector2(-4, -46), "lean": 30.0, "hf": Vector2(-10, 50), "sw": 120.0, "ln": 30.0, "face": "angry", "sq": Vector2(1.12, 0.86)},
		{"hip": Vector2(10, -88), "lean": -6.0, "head": -12.0, "hf": Vector2(52, -62), "hb": Vector2(-30, 40), "sw": -58.0, "ln": 170.0, "face": "shout", "sq": Vector2(0.9, 1.12)}, {"lean": 30.0, "hf": Vector2(58, 34), "sw": 40.0, "ln": 90.0})
	a["throw"] = Anims.attack(mv["throw"], b, {}, {"hb": Vector2(-10, -10), "lean": 0.0}, {"hb": Vector2(96, -8), "lean": 28.0, "hip": Vector2(12, -76), "face": "angry"}, {})
	a["U"] = Anims.attack(mv["U"], b, {}, {"lean": -18.0, "hip": Vector2(-12, -82), "hf": Vector2(-50, -20), "sw": 180.0, "ln": 60.0, "hb": Vector2(40, 10), "face": "angry"},
		{"lean": 28.0, "hip": Vector2(16, -72), "ff": Vector2(56, 0), "fb": Vector2(-42, 0), "hf": Vector2(72, -6), "sw": 360.0, "ln": 265.0, "hb": Vector2(-40, 20), "face": "shout"},
		{"lean": -20.0, "hip": Vector2(-14, -74), "hf": Vector2(-10, 10), "hb": Vector2(10, 16), "sw": 360.0, "ln": 90.0})
	for id: String in ["UO", "jUO"]:
		var rest := air if id == "jUO" else {}
		a[id] = Anims.attack(mv[id], Anims.full(b, rest), {}, {"hf": Vector2(-36, 20), "lean": -4.0, "face": "angry"}, {"lean": 16.0, "hf": Vector2(88, -22), "hb": Vector2(-34, 34), "face": "shout"}, {})
	var pray := Anims.full(b, {"hip": Vector2(0, -88), "lean": -12.0, "head": -10.0, "hf": Vector2(52, -80), "hb": Vector2(-46, -78), "face": "shout"})
	a["super"] = {"keys": [[4, Anims.full(b, {"hip": Vector2(-2, -60), "lean": 30.0, "hf": Vector2(24, 40), "hb": Vector2(20, 44), "sq": Vector2(1.1, 0.88)}), "o"],
		[9, pray, "o"], [22, Anims.full(pray, {"face": "happy"}), "s"], [36, b, "s"]]}
	c.anims = a
