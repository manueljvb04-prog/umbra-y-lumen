class_name Morvane
extends RefCounted
## Lord Morvane, el caballero oscuro. Shoto agresivo: alcance y daño enormes,
## carga con armadura, golpes altos que avanzan y presión ventajosa; a cambio
## es más lento y su proyectil no llega a cruzar la pantalla.

const DARK := "dark"


static func build() -> CharacterData:
	var c := CharacterData.new()
	c.key = "morvane"
	c.display_name = "LORD MORVANE"
	c.epithet = "El Verdugo de la Penumbra"
	c.hp = 950
	c.walk_f = 4.4
	c.walk_b = 3.2
	c.run_speed = 12.0
	c.jump_vy = 20.5
	c.jump_vx = 6.4
	c.airdash_speed = 16.0
	c.meter_gain = 1.25
	c.throw_damage = 130
	c.rig = {
		"element": DARK, "scale": 1.1, "hurt_w": 82.0, "hurt_h": 222.0, "push_w": 80.0,
		"torso": 72.0, "neck": 36.0, "arm": 82.0, "leg": 72.0, "arm_w": 20.0, "leg_w": 22.0,
		"blade_from": 18.0, "blade_to": 154.0,
		"palettes": [
			{"skin": Color("1a1018"), "hair": Color("b9ac8c"), "hair_hi": Color("dccfae"),
			"cloth": Color("452a55"), "cloth_hi": Color("6a4080"), "plate": Color("454252"),
			"plate_lo": Color("2b2936"), "trim": Color("7d1f2e"), "glove": Color("514d60"),
			"boot": Color("332e40"), "cape": Color("4a2259"), "cape_in": Color("1c0d24"),
			"steel": Color("5a566c"), "glow": Color("a05be0"), "gem": Color("e8503a")},
			{"skin": Color("0f1518"), "hair": Color("8f8a7c"), "hair_hi": Color("b8b2a0"),
			"cloth": Color("4a1c1c"), "cloth_hi": Color("7a2f28"), "plate": Color("4a4238"),
			"plate_lo": Color("2d2822"), "trim": Color("a8792c"), "glove": Color("554a3c"),
			"boot": Color("2a211c"), "cape": Color("5a1c1c"), "cape_in": Color("2a0c0c"),
			"steel": Color("5a5048"), "glow": Color("e0523c"), "gem": Color("f0c040")},
		],
	}
	_moves(c)
	_anims(c)
	c.command_list = [
		["Marea Umbría", "236 + L/M/H", "Ola de sombra a ras de suelo; corto alcance, gran ventaja"],
		["Caída del Verdugo", "236 en el aire", "Picado en diagonal con el espadón"],
		["Colmillo Negro", "623 + L/M/H", "Antiaéreo brutal; L no es invencible"],
		["Embestida", "214 + L", "Carga de hombro con armadura"],
		["Decapitación", "214 + M", "Salto con golpe alto, seguro al bloqueo"],
		["Segador", "214 + H", "Tajo a la carrera que rebota en la pared"],
		["Eclipse Voraz", "236236 + ataque  (50 de tinta)", "Super: embestida y fauces de sombra"],
		["Hambre de Sombra", "U", "Único: paga vida; 7 s pegando más y robando vida"],
		["Guillotina / Siega", "6H  /  3H", "Alto que rebota en el suelo / barrido bajo que derriba"],
		["Cadalso", "2H en el aire", "Espadazo vertical hacia abajo"],
	]
	return c


static func _moves(c: CharacterData) -> void:
	var g_l := ["5L", "2L", "5M", "2M", "5H", "2H", "3H", "6H"]
	c.add("5L", {"startup": 6, "active": 3, "recovery": 8, "gatling": g_l, "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(15, -190, 115, 60)], "damage": 34, "level": 1, "push": 7.0, "proration": 0.85}})
	c.add("2L", {"startup": 7, "active": 3, "recovery": 10, "gatling": g_l, "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(15, -44, 112, 42)], "damage": 30, "level": 0, "guard": "low", "push": 7.0, "proration": 0.8}})
	c.add("5M", {"startup": 10, "active": 4, "recovery": 15, "gatling": ["2M", "5H", "2H", "3H", "6H"], "special_cancel": true, "sound": "heavy",
		"motion": {7: Vector2(8, 0)},
		"hit": {"boxes": [Rect2(20, -190, 280, 84)], "damage": 60, "level": 3, "push": 11.0}})
	c.add("2M", {"startup": 12, "active": 4, "recovery": 18, "gatling": ["5H", "2H", "3H"], "special_cancel": true,
		"hit": {"boxes": [Rect2(15, -70, 270, 66)], "damage": 55, "level": 3, "guard": "low", "push": 10.0}})
	c.add("5H", {"startup": 15, "active": 5, "recovery": 22, "special_cancel": true, "sound": "huge",
		"motion": {11: Vector2(9, 0)},
		"hit": {"boxes": [Rect2(10, -300, 290, 295)], "damage": 100, "level": 5, "push": 14.0, "air_launch": Vector2(8, -6)}})
	c.add("2H", {"startup": 12, "active": 6, "recovery": 24, "special_cancel": true, "jump_cancel": true, "sound": "huge",
		"invuln": [7, 17, "air"],
		"hit": {"boxes": [Rect2(-5, -385, 170, 345)], "damage": 78, "level": 4, "launch": Vector2(3, -20), "untech_bonus": 9}})
	c.add("6H", {"startup": 24, "active": 4, "recovery": 18, "sound": "huge", "motion": {10: Vector2(10, 0)},
		"hit": {"boxes": [Rect2(10, -300, 265, 295)], "damage": 80, "level": 4, "guard": "high", "launch": Vector2(4, 8), "ground_bounce": true, "untech_bonus": 14}})
	# Barrido a ras de suelo con todo el espadón: bajo y derriba.
	c.add("3H", {"startup": 16, "active": 5, "recovery": 24, "special_cancel": true, "sound": "huge", "motion": {11: Vector2(9, 0)},
		"hit": {"boxes": [Rect2(5, -78, 305, 76)], "damage": 82, "level": 4, "guard": "low", "push": 12.0, "launch": Vector2(5, -8), "knockdown": true}})
	c.add("jL", {"startup": 6, "active": 5, "recovery": 8, "air": true, "gatling": ["jL", "jM", "jH", "j2H"], "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(10, -165, 110, 75)], "damage": 32, "level": 1, "guard": "high", "air_launch": Vector2(4, -9)}})
	c.add("jM", {"startup": 10, "active": 5, "recovery": 13, "air": true, "gatling": ["jH", "j2H"], "special_cancel": true, "jump_cancel": true, "sound": "heavy",
		"hit": {"boxes": [Rect2(10, -165, 260, 115)], "damage": 54, "level": 3, "guard": "high", "air_launch": Vector2(5, -10)}})
	c.add("jH", {"startup": 13, "active": 6, "recovery": 20, "air": true, "special_cancel": true, "sound": "huge", "landing": 6,
		"hit": {"boxes": [Rect2(-10, -280, 265, 295)], "damage": 86, "level": 4, "guard": "high", "air_launch": Vector2(6, 9), "ground_bounce": true}})

	# Espadazo vertical hacia abajo: tapa lo que tiene debajo y rebota al rival contra el suelo.
	c.add("j2H", {"startup": 14, "active": 9, "recovery": 18, "air": true, "special_cancel": true, "sound": "huge", "landing": 9,
		"motion": {14: Vector2(1.5, 9)},
		"hit": {"boxes": [Rect2(-45, -120, 125, 215)], "damage": 90, "level": 4, "guard": "high", "air_launch": Vector2(2, 13), "ground_bounce": true, "untech_bonus": 10}})

	var waves := {"L": [9.0, 30], "M": [11.5, 36], "H": [14.0, 42]}
	for k: String in waves:
		c.add("236" + k, {"kind": "special", "anim": "236", "startup": 16, "active": 1, "recovery": 29, "super_cancel": true, "sound": "cast_dark",
			"projectile": {"frame": 16, "kind": "wave", "grounded": true, "offset": Vector2(110, 0), "vel": Vector2(waves[k][0], 0),
				"box": Rect2(-46, -112, 92, 112), "life": waves[k][1],
				"hit": {"damage": 70, "level": 4, "push": 10.0, "chip": 0.15, "element": DARK, "launch": Vector2(3, -13)}}})
	c.add("j236", {"kind": "special", "startup": 12, "active": 30, "recovery": 8, "air": true, "landing": 12, "super_cancel": true, "sound": "cast_dark",
		"motion": {1: Vector2(-1, -4), 12: Vector2(11, 15)}, "float_until": 50,
		"hit": {"boxes": [Rect2(-10, -150, 160, 165)], "damage": 82, "level": 4, "guard": "high", "push": 9.0, "chip": 0.15, "element": DARK,
			"launch": Vector2(5, -12)}})

	var dp := {"L": [-13.0, 96, 4.0], "M": [-17.0, 112, 5.0], "H": [-20.0, 132, 6.5]}
	for k: String in dp:
		var v: Array = dp[k]
		var d := {"kind": "special", "anim": "623", "startup": 7, "active": 11, "recovery": 26, "landing": 18, "super_cancel": true, "sound": "cast_dark",
			"motion": {7: Vector2(v[2], v[0])},
			"hits": [{"from": 7, "to": 17, "boxes": [Rect2(-15, -355, 185, 330)], "damage": v[1], "level": 5,
				"launch": Vector2(6, -18), "knockdown": true, "chip": 0.15, "element": DARK}]}
		if k != "L":
			d["invuln"] = [1, 9, "all"]
		c.add("623" + k, d)

	c.add("214L", {"kind": "special", "startup": 15, "active": 7, "recovery": 15, "super_cancel": true, "sound": "cast_dark",
		"motion": {5: Vector2(13, 0), 10: Vector2(16, 0), 15: Vector2(13, 0)}, "friction": 0.95, "stop_on_contact": true, "armor": [4, 18],
		"hit": {"boxes": [Rect2(0, -190, 110, 165)], "damage": 72, "level": 4, "push": 11.0, "chip": 0.15, "element": DARK, "launch": Vector2(9, -11), "untech_bonus": 4}})
	c.add("214M", {"kind": "special", "startup": 25, "active": 4, "recovery": 14, "super_cancel": true, "sound": "cast_dark",
		"motion": {8: Vector2(11, -13)}, "landing": 13,
		"hits": [{"from": 25, "to": 32, "boxes": [Rect2(0, -280, 260, 300)], "damage": 84, "level": 4, "guard": "high", "push": 7.0, "chip": 0.15, "element": DARK,
			"launch": Vector2(4, 8), "ground_bounce": true, "untech_bonus": 12}]})
	c.add("214H", {"kind": "special", "startup": 20, "active": 5, "recovery": 20, "super_cancel": true, "sound": "huge",
		"motion": {13: Vector2(30, 0)}, "friction": 0.88, "stop_on_contact": true,
		"hit": {"boxes": [Rect2(-10, -220, 320, 155)], "damage": 98, "level": 5, "push": 14.0, "chip": 0.15, "element": DARK, "launch": Vector2(18, -9), "wall_bounce": true, "untech_bonus": 14}})

	# Único: paga 50 de vida y durante 7 s pega un 20 % más y roba vida.
	c.add("U", {"kind": "unique", "startup": 16, "active": 1, "recovery": 18, "effect": {"frame": 16, "type": "hunger"}, "sound": "cast_dark"})
	c.add("throw", {"kind": "throw", "startup": 4, "active": 2, "recovery": 26, "sound": "light"})
	c.add("super", {"kind": "super", "cost": 50, "startup": 14, "active": 5, "recovery": 96, "flash": 4, "invuln": [1, 17, "all"], "sound": "maw",
		"motion": {7: Vector2(34, 0)}, "friction": 0.9, "stop_on_contact": true,
		"hits": [{"from": 14, "to": 18, "boxes": [Rect2(-10, -300, 310, 295)], "damage": 90, "level": 5, "push": 4.0, "chip": 0.15, "element": DARK, "launch": Vector2(2, -9), "untech_bonus": 26}],
		"projectile": {"frame": 26, "kind": "maw", "grounded": true, "clashes": false, "offset": Vector2(150, 0),
			"box": Rect2(-150, -330, 300, 330), "life": 46, "delay": 5, "hits_left": 6, "hit_gap": 5,
			"hit": {"damage": 40, "level": 3, "push": 2.0, "chip": 0.15, "element": DARK, "launch": Vector2(0.5, -7), "untech_bonus": 16},
			"final": {"damage": 110, "level": 5, "launch": Vector2(10, -9), "chip": 0.15, "element": DARK, "knockdown": true}}})


static func _anims(c: CharacterData) -> void:
	var b := {"hip": Vector2(-4, -74), "lean": 15.0, "head": 0.0, "hoff": Vector2.ZERO,
		"ff": Vector2(42, 0), "fb": Vector2(-40, 0), "ffa": 0.0, "fba": 0.0,
		"hf": Vector2(-30, 52), "hb": Vector2(52, 34), "sw": 154.0, "sl": 1.0, "grip": 0.0,
		"rot": 0.0, "sq": Vector2.ONE, "face": "smug"}
	var a := Anims.common(b, {
		"run": {"hf": Vector2(-52, 30), "sw": 172.0, "hb": Vector2(40, 30), "lean": 38.0},
		"crouch": {"hf": Vector2(-32, 34), "sw": 174.0, "lean": 24.0},
		"jump_up": {"hf": Vector2(-40, 36), "sw": 130.0},
		"jump_fall": {"hf": Vector2(-44, 10), "sw": 160.0},
		"airdash_f": {"hf": Vector2(-44, 40), "sw": 140.0},
		"airdash_b": {"hf": Vector2(30, 40), "sw": 120.0},
		"block": {"hf": Vector2(40, -8), "sw": 84.0, "sl": 0.72, "hb": Vector2(44, 34)},
		"hurt": {"hf": Vector2(-34, 44), "sw": 150.0},
		"air_hurt": {"hf": Vector2(-20, -50), "sw": 220.0},
		"down": {"hf": Vector2(40, -40), "sw": -76.0},
		"wakeup": {"hf": Vector2(44, 24), "sw": 82.0, "sl": 0.5},
		"grab": {"hf": Vector2(-44, 36), "sw": 154.0},
		"win": {"hf": Vector2(22, -4), "sw": 226.0, "hb": Vector2(-46, 44), "lean": -6.0, "head": -8.0},
		"intro": {"hf": Vector2(46, 6), "sw": 90.0, "sl": 0.7, "hb": Vector2(40, 4), "lean": 4.0},
	})
	var mv := c.moves
	var cr := {"hip": Vector2(-4, -42), "lean": 24.0, "ff": Vector2(40, 0), "fb": Vector2(-38, 0), "hf": Vector2(-32, 34), "sw": 174.0}
	var air := {"hf": Vector2(-44, 10), "sw": 160.0, "ff": Vector2(26, -14), "fb": Vector2(-28, -26), "ffa": 16.0, "fba": 30.0}
	a["5L"] = Anims.attack(mv["5L"], b, {},
		{"lean": 0.0, "hb": Vector2(-40, -30), "face": "angry"},
		{"lean": 30.0, "hip": Vector2(12, -72), "hb": Vector2(98, 0), "face": "angry"}, {"hb": Vector2(84, 34)})
	a["2L"] = Anims.attack(mv["2L"], b, cr,
		{"hip": Vector2(-10, -46), "lean": 6.0, "ff": Vector2(10, -24)},
		{"hip": Vector2(-12, -46), "lean": -8.0, "ff": Vector2(106, -8), "ffa": -34.0, "fb": Vector2(-34, 0), "hf": Vector2(-34, 30), "sw": 168.0, "face": "angry"}, {})
	a["5M"] = Anims.attack(mv["5M"], b, {},
		{"lean": -10.0, "hip": Vector2(-14, -72), "hf": Vector2(-54, 4), "sw": 350.0, "grip": 0.6, "sl": 0.85, "face": "angry"},
		{"lean": 34.0, "hip": Vector2(18, -66), "ff": Vector2(66, 0), "fb": Vector2(-52, 0), "hf": Vector2(62, 8), "sw": 361.0, "grip": 1.0, "face": "shout"},
		{"hf": Vector2(56, 14), "sw": 366.0})
	a["2M"] = Anims.attack(mv["2M"], b, cr,
		{"hip": Vector2(-10, -44), "lean": 10.0, "hf": Vector2(-52, 42), "sw": 176.0, "face": "angry"},
		{"hip": Vector2(10, -42), "lean": 36.0, "hf": Vector2(52, 44), "sw": 6.0, "ff": Vector2(58, 0), "fb": Vector2(-50, 0), "grip": 0.5, "face": "angry"},
		{"sw": -6.0}, {"hf": Vector2(4, 50), "sw": 90.0, "sl": 0.22})
	a["5H"] = Anims.attack(mv["5H"], b, {},
		{"lean": -20.0, "hip": Vector2(-14, -80), "hf": Vector2(-22, -66), "sw": 222.0, "grip": 1.0, "face": "angry", "sq": Vector2(0.92, 1.1)},
		{"lean": 38.0, "hip": Vector2(22, -60), "ff": Vector2(68, 0), "fb": Vector2(-50, 0), "hf": Vector2(58, 22), "sw": 372.0, "grip": 1.0, "face": "shout", "sq": Vector2(1.14, 0.9)},
		{"hf": Vector2(50, 40), "sw": 380.0})
	a["2H"] = Anims.attack(mv["2H"], b, {},
		{"hip": Vector2(-8, -44), "lean": 34.0, "hf": Vector2(10, 50), "sw": 60.0, "sl": 0.35, "grip": 1.0, "sq": Vector2(1.12, 0.88), "face": "angry"},
		{"hip": Vector2(12, -88), "lean": -8.0, "hf": Vector2(44, -56), "sw": -74.0, "grip": 1.0, "ff": Vector2(40, 0), "face": "shout", "sq": Vector2(0.9, 1.12)},
		{"hf": Vector2(4, -70), "sw": -122.0})
	a["6H"] = Anims.attack(mv["6H"], b, {},
		{"hip": Vector2(-4, -100), "lean": -18.0, "hf": Vector2(-8, -84), "sw": 236.0, "grip": 1.0, "ff": Vector2(44, -36), "ffa": -20.0, "face": "shout"},
		{"hip": Vector2(24, -52), "lean": 44.0, "hf": Vector2(56, 24), "sw": 374.0, "grip": 1.0, "ff": Vector2(66, 0), "fb": Vector2(-44, 0), "face": "shout", "sq": Vector2(1.18, 0.84)},
		{"sw": 378.0})
	a["3H"] = Anims.attack(mv["3H"], b, cr,
		{"hip": Vector2(-14, -46), "lean": -4.0, "hf": Vector2(-56, 40), "sw": 178.0, "grip": 0.6, "face": "angry", "sq": Vector2(1.08, 0.92)},
		{"hip": Vector2(16, -40), "lean": 44.0, "hf": Vector2(54, 40), "sw": 7.0, "ff": Vector2(70, 0), "fb": Vector2(-60, 0), "grip": 1.0, "face": "shout", "sq": Vector2(1.14, 0.9)},
		{"hf": Vector2(30, 24), "sw": -28.0}, {"hf": Vector2(6, 50), "sw": 92.0, "sl": 0.2})
	a["j2H"] = Anims.attack(mv["j2H"], b, air,
		{"ff": Vector2(30, -50), "fb": Vector2(-26, -46), "lean": -14.0, "hf": Vector2(12, -88), "sw": -92.0, "grip": 1.0, "face": "angry", "sq": Vector2(0.92, 1.1)},
		{"ff": Vector2(-8, -48), "fb": Vector2(-40, -56), "fba": 50.0, "ffa": 30.0, "lean": 34.0, "hf": Vector2(20, 46), "sw": 92.0, "grip": 1.0, "face": "shout"},
		{"hf": Vector2(16, 54), "sw": 96.0})
	a["U"] = Anims.attack(mv["U"], b, {},
		{"lean": 34.0, "hip": Vector2(-4, -50), "hb": Vector2(18, 30), "hf": Vector2(-36, 44), "sw": 160.0, "face": "angry", "sq": Vector2(1.1, 0.9)},
		{"lean": -18.0, "hip": Vector2(-4, -84), "hb": Vector2(62, -46), "hf": Vector2(-60, 6), "sw": 158.0, "face": "shout", "sq": Vector2(0.92, 1.1)}, {})
	a["jL"] = Anims.attack(mv["jL"], b, air,
		{"ff": Vector2(26, -40), "fb": Vector2(-10, -30), "hb": Vector2(-30, -40)},
		{"ff": Vector2(20, -40), "fb": Vector2(-26, -26), "lean": 28.0, "hb": Vector2(94, 26), "face": "angry"}, {"hb": Vector2(76, 60)})
	a["jM"] = Anims.attack(mv["jM"], b, air,
		{"ff": Vector2(30, -44), "fb": Vector2(0, -36), "lean": -8.0, "hf": Vector2(-46, -4), "sw": 344.0, "sl": 0.8},
		{"ff": Vector2(16, -40), "fb": Vector2(-40, -34), "fba": 46.0, "lean": 28.0, "hf": Vector2(56, 20), "sw": 376.0, "grip": 1.0, "face": "angry"},
		{"hf": Vector2(50, 26)})
	a["jH"] = Anims.attack(mv["jH"], b, air,
		{"ff": Vector2(24, -48), "fb": Vector2(-30, -44), "lean": -24.0, "hf": Vector2(-18, -78), "sw": 208.0, "grip": 1.0, "face": "angry"},
		{"ff": Vector2(0, -36), "fb": Vector2(-44, -50), "fba": 60.0, "lean": 40.0, "hf": Vector2(54, 24), "sw": 384.0, "grip": 1.0, "face": "shout"},
		{"hf": Vector2(20, 58), "sw": 438.0})
	a["236"] = Anims.attack(mv["236M"], b, {},
		{"lean": 8.0, "hip": Vector2(-16, -60), "hf": Vector2(-50, 36), "sw": 166.0, "hb": Vector2(54, 0), "face": "angry"},
		{"lean": 30.0, "hip": Vector2(16, -60), "ff": Vector2(60, 0), "fb": Vector2(-48, 0), "hf": Vector2(60, 0), "sw": -24.0, "face": "shout"},
		{"hf": Vector2(44, -40), "sw": -58.0}, {"hf": Vector2(14, 48), "sw": 74.0, "sl": 0.3})
	var dive := Anims.full(b, {"rot": 14.0, "lean": 26.0, "hf": Vector2(44, 48), "sw": 52.0, "grip": 1.0, "ff": Vector2(-6, -40), "fb": Vector2(-44, -52), "ffa": 50.0, "fba": 70.0, "face": "shout"})
	a["j236"] = {"keys": [
		[7, Anims.full(b, {"lean": -16.0, "hf": Vector2(0, -80), "sw": -96.0, "grip": 1.0, "ff": Vector2(30, -46), "fb": Vector2(-14, -44), "face": "angry"}), "o"],
		[12, dive, "i"], [40, dive, "s"]]}
	var up := Anims.full(b, {"hip": Vector2(8, -90), "lean": -10.0, "hf": Vector2(42, -62), "sw": -78.0, "grip": 1.0, "ff": Vector2(34, -46), "ffa": 20.0, "fb": Vector2(-16, 6), "fba": 60.0,
		"face": "shout", "sq": Vector2(0.9, 1.14)})
	a["623"] = {"keys": [
		[4, Anims.full(b, {"hip": Vector2(-6, -40), "lean": 40.0, "hf": Vector2(10, 48), "sw": 62.0, "sl": 0.35, "grip": 1.0, "sq": Vector2(1.16, 0.84), "face": "angry"}), "o"],
		[7, up, "i"], [18, Anims.full(up, {"sw": -112.0, "sq": Vector2.ONE}), "s"],
		[34, Anims.full(b, {"hf": Vector2(-20, -30), "sw": -170.0, "ff": Vector2(24, -26), "fb": Vector2(-24, -14), "lean": 6.0}), "s"]]}
	a["214L"] = Anims.attack(mv["214L"], b, {},
		{"lean": 24.0, "hip": Vector2(-14, -60), "hf": Vector2(-54, 24), "sw": 172.0, "hb": Vector2(20, 40), "face": "angry"},
		{"lean": 52.0, "hip": Vector2(26, -62), "hf": Vector2(-56, 6), "sw": 182.0, "hb": Vector2(34, 44), "ff": Vector2(62, -10), "fb": Vector2(-66, -8), "fba": 50.0, "face": "shout"}, {})
	var hop := Anims.full(b, {"lean": -20.0, "hf": Vector2(-10, -84), "sw": 226.0, "grip": 1.0, "ff": Vector2(34, -50), "fb": Vector2(-20, -40), "face": "shout"})
	a["214M"] = {"keys": [
		[6, Anims.full(b, {"hip": Vector2(-8, -42), "lean": 30.0, "sq": Vector2(1.16, 0.84), "face": "angry"}), "o"],
		[12, hop, "o"], [22, hop, "s"],
		[25, Anims.full(b, {"lean": 40.0, "hip": Vector2(16, -66), "hf": Vector2(56, 24), "sw": 378.0, "grip": 1.0, "ff": Vector2(40, -20), "fb": Vector2(-40, -30), "face": "shout"}), "i"],
		[42, Anims.full(b, {"lean": 42.0, "hip": Vector2(16, -56), "hf": Vector2(52, 30), "sw": 376.0, "grip": 1.0, "ff": Vector2(60, 0), "fb": Vector2(-44, 0), "face": "angry"}), "s"]]}
	a["214H"] = Anims.attack(mv["214H"], b, {},
		{"lean": 14.0, "hip": Vector2(-20, -58), "hf": Vector2(-56, 14), "sw": 186.0, "grip": 0.3, "face": "angry"},
		{"lean": 38.0, "hip": Vector2(30, -56), "ff": Vector2(80, 0), "fb": Vector2(-62, 0), "fba": 30.0, "hf": Vector2(66, 0), "sw": 354.0, "grip": 0.6, "face": "shout"},
		{"hf": Vector2(50, 10), "sw": 400.0}, {"hf": Vector2(10, -6), "sw": 270.0, "sl": 0.35})
	a["throw"] = Anims.attack(mv["throw"], b, {}, {"hb": Vector2(-10, -10), "lean": 0.0},
		{"hb": Vector2(90, -10), "lean": 30.0, "hip": Vector2(12, -70), "face": "angry"}, {})
	var plant := Anims.full(b, {"lean": 26.0, "hip": Vector2(6, -56), "hf": Vector2(52, 14), "sw": 88.0, "sl": 0.62, "grip": 1.0, "ff": Vector2(54, 0), "fb": Vector2(-48, 0), "face": "shout"})
	a["super"] = {"keys": [
		[4, Anims.full(b, {"lean": -14.0, "hf": Vector2(-20, -70), "sw": 224.0, "grip": 1.0, "face": "happy", "hip": Vector2(-8, -82)}), "o"],
		[11, Anims.full(b, {"lean": 24.0, "hf": Vector2(-40, -40), "sw": 206.0, "grip": 1.0, "face": "angry", "hip": Vector2(10, -62), "ff": Vector2(66, -8), "fb": Vector2(-64, -8), "fba": 50.0}), "s"],
		[14, Anims.full(b, {"lean": 40.0, "hip": Vector2(26, -56), "ff": Vector2(74, 0), "fb": Vector2(-54, 0), "hf": Vector2(60, 18), "sw": 372.0, "grip": 1.0, "face": "shout"}), "i"],
		[20, Anims.full(b, {"lean": -6.0, "hf": Vector2(26, -80), "sw": 440.0, "sl": 0.6, "grip": 1.0, "hip": Vector2(4, -84), "face": "angry"}), "s"],
		[26, plant, "i"], [96, plant, "s"], [114, b, "s"]]}
	c.anims = a
