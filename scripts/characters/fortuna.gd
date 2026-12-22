class_name Fortuna
extends RefCounted
## Doña Fortuna, tahúr. Todo lo suyo depende un poco de la suerte (Fighter.roll), pero la
## suerte se ve venir: la carta robada flota sobre su cabeza y el dado enseña su cara al volar.
## Cartas: 1 Espadas (más daño), 2 Bastos (lanza), 3 Copas (cura), 4 Oros (tinta), 5 Comodín.

const LUCK := "luck"


static func build() -> CharacterData:
	var c := CharacterData.new()
	c.key = "fortuna"
	c.display_name = "DOÑA FORTUNA"
	c.epithet = "La Tahúr de Medianoche"
	c.hp = 960
	c.walk_f = 5.0
	c.walk_b = 4.4
	c.run_speed = 11.0
	c.jump_vy = 20.8
	c.jump_vx = 6.0
	c.airdash_speed = 15.0
	c.rig = {
		"element": LUCK, "scale": 1.0, "face": 0.76, "face_y": 9.0, "hurt_w": 62.0, "hurt_h": 212.0, "push_w": 68.0,
		"torso": 63.0, "neck": 37.0, "arm": 70.0, "leg": 86.0, "arm_w": 14.0, "leg_w": 19.0,
		"blade_from": 8.0, "blade_to": 44.0,
		"kicks": ["2L", "5H", "3H", "jH", "623L", "623M", "623H"],
		"palettes": [
			{"skin": Color("9a6546"), "hair": Color("241d2b"), "hair_hi": Color("5b4a6c"),
			"cloth": Color("332c40"), "cloth_hi": Color("51465f"), "plate": Color("a02f72"),
			"plate_lo": Color("6b1d4e"), "trim": Color("e2b04a"), "glove": Color("9a6546"),
			"boot": Color("231b28"), "cape": Color("f3e9d4"), "cape_in": Color("cdbf9f"),
			"steel": Color("3fbf8f"), "glow": Color("ff86d6"), "gem": Color("fff4dc")},
			{"skin": Color("eac3a0"), "hair": Color("c9702c"), "hair_hi": Color("f0a862"),
			"cloth": Color("2a3a34"), "cloth_hi": Color("44584f"), "plate": Color("23704f"),
			"plate_lo": Color("134631"), "trim": Color("d8c8a0"), "glove": Color("eac3a0"),
			"boot": Color("2c231e"), "cape": Color("f6efdc"), "cape_in": Color("d0c4a4"),
			"steel": Color("d9503f"), "glow": Color("8af0b4"), "gem": Color("fff4dc")},
		],
	}
	_moves(c)
	_anims(c)
	c.command_list = [
		["Robar carta", "U", "Único: una carta al azar para su próximo golpe. También cancela normales"],
		["Espadas / Bastos", "Se gastan al acertar", "Espadas pega un 45 % más. Bastos lanza al rival por los aires"],
		["Copas / Oros", "Se gastan al acertar", "Copas te cura. Oros da tinta. El Comodín lo hace todo a la vez"],
		["Naipe", "236 + L/M/H  (también en el aire)", "Lanza una carta; H lanza tres. También gastan la carta robada"],
		["Dado", "214 + L/M/H", "Cuanto más alto el número, más daño. Con un 6, el rival sale volando"],
		["Escalera", "623 + L/M/H", "Patada antiaérea; H es invencible"],
		["Farol / Órdago", "3H  /  6H", "3H se desliza y derriba; 6H es un golpe alto"],
		["Todo o Nada", "236236 + ataque  (50 de tinta)", "Super: cae una tragaperras. Lo normal, una pareja; si sale el premio gordo, adiós"],
	]
	return c


static func _moves(c: CharacterData) -> void:
	var g_l := ["5L", "2L", "5M", "2M", "5H", "2H", "3H", "6H"]
	c.add("5L", {"startup": 5, "active": 3, "recovery": 8, "gatling": g_l, "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(15, -182, 108, 58)], "damage": 27, "level": 1, "push": 6.0, "proration": 0.87}})
	c.add("2L", {"startup": 6, "active": 3, "recovery": 9, "gatling": g_l, "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(15, -46, 120, 44)], "damage": 25, "level": 0, "guard": "low", "push": 5.5, "proration": 0.82}})
	c.add("5M", {"startup": 8, "active": 4, "recovery": 14, "gatling": ["2M", "5H", "2H", "3H", "6H"], "special_cancel": true, "sound": "slash",
		"hit": {"boxes": [Rect2(15, -205, 158, 105)], "damage": 47, "level": 2, "push": 8.0}})
	c.add("2M", {"startup": 9, "active": 4, "recovery": 15, "gatling": ["5H", "2H", "3H"], "special_cancel": true, "sound": "slash",
		"hit": {"boxes": [Rect2(15, -64, 155, 60)], "damage": 43, "level": 2, "guard": "low", "push": 7.5}})
	c.add("5H", {"startup": 12, "active": 5, "recovery": 20, "gatling": ["3H"], "special_cancel": true, "sound": "heavy",
		"hit": {"boxes": [Rect2(5, -215, 185, 130)], "damage": 76, "level": 4, "push": 9.5, "air_launch": Vector2(6, -9)}})
	c.add("3H", {"startup": 13, "active": 6, "recovery": 22, "special_cancel": true, "sound": "slash", "motion": {8: Vector2(13, 0)}, "friction": 0.9,
		"hit": {"boxes": [Rect2(0, -48, 165, 46)], "damage": 62, "level": 4, "guard": "low", "launch": Vector2(3, -8), "knockdown": true}})
	c.add("2H", {"startup": 9, "active": 6, "recovery": 23, "special_cancel": true, "jump_cancel": true, "sound": "heavy", "invuln": [5, 13, "air"],
		"hit": {"boxes": [Rect2(-15, -315, 135, 285)], "damage": 68, "level": 4, "launch": Vector2(1.5, -18.5), "untech_bonus": 9}})
	c.add("6H", {"startup": 22, "active": 4, "recovery": 18, "sound": "huge", "motion": {9: Vector2(7, 0)},
		"hit": {"boxes": [Rect2(5, -250, 158, 245)], "damage": 74, "level": 4, "guard": "high", "launch": Vector2(2, 8), "ground_bounce": true, "untech_bonus": 11}})
	c.add("jL", {"startup": 5, "active": 5, "recovery": 9, "air": true, "gatling": ["jL", "jM", "jH"], "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(5, -165, 104, 88)], "damage": 27, "level": 1, "guard": "high", "air_launch": Vector2(3, -9)}})
	c.add("jM", {"startup": 7, "active": 5, "recovery": 12, "air": true, "gatling": ["jH"], "special_cancel": true, "jump_cancel": true, "sound": "slash",
		"hit": {"boxes": [Rect2(0, -175, 150, 105)], "damage": 45, "level": 2, "guard": "high", "air_launch": Vector2(3, -10)}})
	c.add("jH", {"startup": 10, "active": 7, "recovery": 17, "air": true, "special_cancel": true, "sound": "huge", "landing": 6,
		"hit": {"boxes": [Rect2(-25, -120, 175, 145)], "damage": 76, "level": 4, "guard": "high", "air_launch": Vector2(4, 8), "ground_bounce": true}})
	# Naipe: rápido y ligero. La fuerte lanza un trío
	for t: Array in [["L", 13.0, 1, 48], ["M", 19.0, 1, 52], ["H", 16.0, 3, 24]]:
		c.add("236" + t[0], {"kind": "special", "anim": "236", "startup": 12 if t[0] != "H" else 15, "active": 1, "recovery": 24, "super_cancel": true, "sound": "card",
			"projectile": {"frame": 12 if t[0] != "H" else 15, "kind": "card", "offset": Vector2(95, -128), "vel": Vector2(t[1], 0), "box": Rect2(-34, -30, 68, 60), "life": 110, "hits_left": t[2], "hit_gap": 5,
				"hit": {"damage": t[3], "level": 3 if t[2] == 1 else 2, "push": 9.0 if t[2] == 1 else 5.0, "chip": 0.12, "element": LUCK, "air_launch": Vector2(5, -9)}}})
	c.add("j236", {"kind": "special", "startup": 11, "active": 1, "recovery": 20, "air": true, "landing": 7, "float_until": 11, "super_cancel": true, "sound": "card", "motion": {1: Vector2(-1, -4), 12: Vector2(-3, -5)},
		"projectile": {"frame": 11, "kind": "card", "offset": Vector2(70, -80), "vel": Vector2(12, 9), "box": Rect2(-34, -30, 68, 60), "life": 80,
			"hit": {"damage": 48, "level": 3, "push": 9.0, "chip": 0.12, "element": LUCK, "air_launch": Vector2(5, -8)}}})
	# Dado: la cara se decide al lanzarlo y se ve en el aire. El daño de aquí es el de un 3
	# La ligera va casi recta, para rematar combos; las otras dos hacen parábola
	for t: Array in [["L", Vector2(9, -5), 12], ["M", Vector2(10, -12), 15], ["H", Vector2(13.5, -13), 15]]:
		c.add("214" + t[0], {"kind": "special", "anim": "214", "startup": t[2], "active": 1, "recovery": 24, "super_cancel": true, "sound": "dice",
			"projectile": {"frame": t[2], "kind": "dice", "luck": "dice", "offset": Vector2(72, -122), "vel": t[1], "grav": 0.72, "box": Rect2(-36, -36, 72, 72), "life": 90,
				"hit": {"damage": 61, "level": 3, "push": 9.0, "chip": 0.14, "element": LUCK, "air_launch": Vector2(4, -10)}}})
	for t: Array in [["L", 5, 23, Vector2(3, -12), 62, "air"], ["M", 6, 28, Vector2(4, -15.5), 78, "air"], ["H", 6, 35, Vector2(5, -18.5), 98, "all"]]:
		c.add("623" + t[0], {"kind": "special", "anim": "623", "startup": t[1], "active": 10, "recovery": t[2], "super_cancel": true, "sound": "huge", "landing": 12,
			"invuln": [1, t[1] + 5, t[5]], "motion": {t[1]: t[3]},
			"hit": {"boxes": [Rect2(-20, -260, 150, 230)], "damage": t[4], "level": 4, "push": 8.0, "chip": 0.12, "element": LUCK, "launch": Vector2(4, -16)}})
	c.add("throw", {"kind": "throw", "startup": 4, "active": 2, "recovery": 26, "sound": "light"})
	c.add("U", {"kind": "unique", "startup": 11, "active": 1, "recovery": 14, "from_normals": true, "sound": "shuffle", "effect": {"frame": 11, "type": "draw"}})
	# Todo o Nada: el resultado se decide al caer (daño de la pareja; ver Match.spawn_projectile)
	c.add("super", {"kind": "super", "cost": 50, "startup": 9, "active": 1, "recovery": 46, "flash": 4, "invuln": [1, 14, "all"], "sound": "slots",
		"projectile": {"frame": 9, "kind": "slots", "luck": "slots", "track": true, "reach": 620.0, "grounded": true, "clashes": false, "box": Rect2(-86, -520, 172, 520), "delay": 11, "life": 64,
			"hit": {"damage": 235, "level": 5, "push": 16.0, "chip": 0.2, "element": LUCK, "launch": Vector2(6, -15), "knockdown": true, "meter": 0.0, "lucky": false}}})


static func _anims(c: CharacterData) -> void:
	# De lado, una mano con el abanico de cartas y la otra en la cadera
	var b := {"hip": Vector2(0, -80), "lean": -2.0, "head": 0.0, "hoff": Vector2.ZERO,
		"ff": Vector2(30, 0), "fb": Vector2(-26, 0), "ffa": 0.0, "fba": 0.0,
		"hf": Vector2(44, 10), "hb": Vector2(24, 40), "sw": -62.0, "sl": 1.0, "grip": 0.0, "fan": 1.0,
		"rot": 0.0, "sq": Vector2.ONE, "face": "smug"}
	var a := Anims.common(b, {
		"run": {"hf": Vector2(-34, 28), "hb": Vector2(44, 8), "sw": 150.0, "fan": 0.4},
		"crouch": {"hf": Vector2(42, 12), "hb": Vector2(20, 34), "sw": -50.0}, "jump_up": {"hf": Vector2(34, 6)}, "jump_fall": {"hf": Vector2(44, -20), "sw": -80.0},
		"airdash_f": {"hf": Vector2(-30, 26), "sw": 160.0}, "block": {"hf": Vector2(44, -6), "hb": Vector2(40, 18), "sw": -70.0, "fan": 1.3, "face": "angry"},
		"hurt": {"hf": Vector2(-18, 42), "sw": 120.0, "fan": 1.4}, "air_hurt": {"hf": Vector2(20, -42), "fan": 1.6}, "down": {"hf": Vector2(26, 24), "fan": 1.5}, "grab": {"hf": Vector2(-26, 30)},
		"win": {}, "intro": {"hf": Vector2(30, 16), "hb": Vector2(34, 22), "fan": 0.2},
	})
	var mv := c.moves
	var cr := {"hip": Vector2(-4, -46), "lean": 12.0, "ff": Vector2(38, 0), "fb": Vector2(-36, 0), "hf": Vector2(40, 14), "hb": Vector2(16, 34)}
	var air := {"ff": Vector2(20, -16), "fb": Vector2(-20, -24), "ffa": 22.0, "fba": 34.0}
	a["5L"] = Anims.attack(mv["5L"], b, {}, {"hf": Vector2(4, 4), "sw": -110.0}, {"lean": 10.0, "hf": Vector2(76, -4), "sw": 0.0, "fan": 0.3}, {"sw": 12.0})
	a["2L"] = Anims.attack(mv["2L"], b, cr, Anims.full(cr, {"ff": Vector2(18, -20)}), Anims.full(cr, {"lean": -12.0, "hip": Vector2(-12, -46), "ff": Vector2(114, -10), "ffa": -24.0, "face": "angry"}), {})
	a["5M"] = Anims.attack(mv["5M"], b, {}, {"hf": Vector2(-36, -22), "sw": -150.0, "lean": -10.0, "fan": 0.3, "face": "angry"}, {"lean": 16.0, "hip": Vector2(8, -78), "ff": Vector2(46, 0), "hf": Vector2(76, 4), "sw": 14.0, "fan": 1.7, "face": "shout"}, {"hf": Vector2(56, 40), "sw": 58.0})
	a["2M"] = Anims.attack(mv["2M"], b, cr, Anims.full(cr, {"hf": Vector2(-26, 16), "sw": 170.0, "fan": 0.3}), Anims.full(cr, {"lean": 28.0, "ff": Vector2(50, 0), "hf": Vector2(74, 48), "sw": 8.0, "fan": 1.7, "face": "angry"}), {"sw": -16.0})
	# Patada con giro de tacón
	a["5H"] = Anims.attack(mv["5H"], b, {}, {"hip": Vector2(0, -86), "lean": 12.0, "ff": Vector2(-24, -70), "ffa": 50.0, "fb": Vector2(4, 0), "hf": Vector2(30, 20), "hb": Vector2(-20, 30), "face": "angry"},
		{"hip": Vector2(16, -86), "lean": -34.0, "head": 20.0, "ff": Vector2(162, -140), "ffa": -60.0, "fb": Vector2(2, 0), "hf": Vector2(-40, 10), "hb": Vector2(30, 26), "sw": 150.0, "face": "shout", "sq": Vector2(1.06, 0.98)}, {"ff": Vector2(110, -50), "ffa": 0.0, "lean": -14.0})
	a["3H"] = Anims.attack(mv["3H"], b, {}, {"hip": Vector2(-10, -58), "lean": 16.0, "ff": Vector2(10, -16), "face": "smug"}, {"hip": Vector2(-18, -28), "lean": -38.0, "head": 22.0, "ff": Vector2(132, -7), "ffa": -10.0, "fb": Vector2(22, -4), "fba": -20.0, "hf": Vector2(20, -40), "sw": -90.0, "hb": Vector2(-34, 30), "face": "smug"}, {})
	a["2H"] = Anims.attack(mv["2H"], b, {}, {"hip": Vector2(-4, -54), "lean": 20.0, "hf": Vector2(20, 58), "sw": 80.0, "fan": 0.3, "face": "angry", "sq": Vector2(1.1, 0.9)}, {"hip": Vector2(6, -88), "lean": -6.0, "head": -12.0, "hf": Vector2(30, -86), "sw": -84.0, "fan": 1.9, "face": "shout", "sq": Vector2(0.93, 1.09)}, {"sw": -110.0})
	# ¡Órdago!: planta las cartas en la mesa
	a["6H"] = Anims.attack(mv["6H"], b, {}, {"hf": Vector2(-6, -88), "sw": -120.0, "lean": -18.0, "hip": Vector2(0, -88), "fan": 0.2, "face": "angry"}, {"lean": 38.0, "hip": Vector2(16, -64), "ff": Vector2(52, 0), "fb": Vector2(-34, 0), "hf": Vector2(74, 40), "sw": 60.0, "fan": 1.8, "face": "shout", "sq": Vector2(1.1, 0.92)}, {})
	a["jL"] = Anims.attack(mv["jL"], b, air, {"hf": Vector2(0, 0), "sw": -90.0}, Anims.full(air, {"lean": 16.0, "hf": Vector2(74, 12), "sw": 10.0, "fan": 0.4}), {})
	a["jM"] = Anims.attack(mv["jM"], b, air, {"hf": Vector2(-34, -20), "sw": -150.0, "fan": 0.4}, Anims.full(air, {"lean": 14.0, "hf": Vector2(72, 2), "sw": 12.0, "fan": 1.8, "face": "shout"}), {"sw": 52.0})
	a["jH"] = Anims.attack(mv["jH"], b, air, {"ff": Vector2(-10, -70), "ffa": 50.0, "lean": 8.0, "face": "angry"}, Anims.full(air, {"lean": -20.0, "head": 12.0, "ff": Vector2(122, 6), "ffa": 24.0, "fb": Vector2(-8, -56), "fba": 50.0, "hf": Vector2(-30, 0), "sw": 160.0, "face": "shout"}), {})
	a["236"] = Anims.attack(mv["236M"], b, {}, {"hf": Vector2(-44, -10), "sw": -160.0, "lean": -14.0, "face": "smug"}, {"lean": 20.0, "hip": Vector2(10, -76), "ff": Vector2(48, 0), "hf": Vector2(86, -6), "sw": 0.0, "fan": 0.2, "face": "shout"}, {})
	a["j236"] = Anims.attack(mv["j236"], b, air, {"hf": Vector2(-34, -50), "sw": -140.0}, Anims.full(air, {"lean": 26.0, "hf": Vector2(74, 34), "sw": 40.0, "fan": 0.2, "face": "shout"}), {})
	# Sopla los dados y los tira
	a["214"] = Anims.attack(mv["214M"], b, {}, {"hb": Vector2(34, -34), "head": 8.0, "lean": 4.0, "face": "happy"}, {"lean": 22.0, "hip": Vector2(8, -74), "ff": Vector2(46, 0), "hb": Vector2(88, 10), "hf": Vector2(-20, 24), "sw": 140.0, "face": "shout"}, {})
	a["623"] = {"keys": [[3, Anims.full(b, {"hip": Vector2(0, -50), "lean": 22.0, "sq": Vector2(1.12, 0.87)}), "o"], [6, Anims.full(b, {"rot": -20.0, "hip": Vector2(6, -88), "lean": -22.0, "head": 8.0, "ff": Vector2(70, -164), "ffa": -80.0, "fb": Vector2(-14, 0), "fba": 50.0, "hf": Vector2(-34, 20), "sw": 150.0, "hb": Vector2(-20, 34), "face": "shout", "sq": Vector2(0.92, 1.1)}), "i"],
		[20, Anims.full(b, {"rot": -360.0, "hip": Vector2(4, -86), "ff": Vector2(40, -60), "ffa": 10.0, "fb": Vector2(-16, -20), "fba": 40.0, "face": "smug"}), "s"], [36, Anims.full(b, Anims.full(air, {"rot": -360.0})), "s"]]}
	a["throw"] = Anims.attack(mv["throw"], b, {}, {"hb": Vector2(10, 10)}, {"hb": Vector2(88, -10), "hf": Vector2(60, 6), "lean": 16.0, "face": "angry"}, {})
	# Roba: la mano libre va al mazo y vuelve con una carta en alto
	a["U"] = {"keys": [[5, Anims.full(b, {"hb": Vector2(46, 14), "head": 10.0, "fan": 0.6}), "o"], [11, Anims.full(b, {"hb": Vector2(34, -74), "head": -10.0, "lean": -8.0, "hip": Vector2(0, -85), "face": "happy"}), "o"], [17, Anims.full(b, {"hb": Vector2(34, -70), "head": -8.0, "lean": -7.0, "face": "smug"}), "s"], [26, b, "s"]]}
	var pull := Anims.full(b, {"hb": Vector2(50, 40), "lean": 24.0, "hip": Vector2(8, -66), "ff": Vector2(48, 0), "face": "shout"})
	a["super"] = {"keys": [[6, Anims.full(b, {"hb": Vector2(48, -76), "lean": -10.0, "head": -10.0, "face": "smug"}), "o"], [11, pull, "i"], [22, pull, "s"], [32, Anims.full(b, {"hb": Vector2(-14, 40), "hf": Vector2(36, -30), "lean": -8.0, "face": "happy"}), "s"], [48, Anims.full(b, {"hb": Vector2(-14, 40), "hf": Vector2(36, -34), "lean": -10.0, "face": "happy"}), "s"], [59, b, "s"]]}
	c.anims = a
