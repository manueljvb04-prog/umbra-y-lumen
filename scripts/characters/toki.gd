class_name Toki
extends RefCounted
## Gran Toki, coloso de piedra inspirado en los moái de Rapa Nui. El más lento y duro.
## Mantener el botón carga sus golpes: "id" es el toque, "id+" la carga media y "id++"
## la completa, y cada nivel tiene propiedades distintas. Sus placas absorben golpes.

const EARTH := "earth"


static func build() -> CharacterData:
	var c := CharacterData.new()
	c.key = "toki"
	c.display_name = "GRAN TOKI"
	c.epithet = "El Guardián de Piedra"
	c.hp = 1100
	c.walk_f = 3.3
	c.walk_b = 2.6
	c.run_speed = 8.6
	c.jump_vy = 19.0
	c.jump_vx = 5.0
	c.gravity = 1.1
	c.airdash_speed = 12.0
	c.meter_gain = 1.0
	c.throw_damage = 130
	c.plates_max = 3
	c.rig = {
		"element": EARTH, "scale": 1.08, "face": 0.56, "face_y": 13.0, "hurt_w": 96.0, "hurt_h": 250.0, "push_w": 88.0,
		"torso": 62.0, "neck": 50.0, "arm": 78.0, "leg": 54.0, "arm_w": 25.0, "leg_w": 31.0,
		"blade_from": 0.0, "blade_to": 8.0,
		"palettes": [
			{"skin": Color("8b8375"), "hair": Color("93503c"), "hair_hi": Color("b56d53"),
			"cloth": Color("7a7265"), "cloth_hi": Color("a39a89"), "plate": Color("958c7c"),
			"plate_lo": Color("5e574d"), "trim": Color("b5653a"), "glove": Color("8b8375"),
			"boot": Color("6e675b"), "cape": Color("93503c"), "cape_in": Color("5e3226"),
			"steel": Color("7d7568"), "glow": Color("e0954a"), "gem": Color("f4eedb")},
			{"skin": Color("6a5a52"), "hair": Color("3f5a48"), "hair_hi": Color("5e8068"),
			"cloth": Color("574a44"), "cloth_hi": Color("85736a"), "plate": Color("75645b"),
			"plate_lo": Color("413733"), "trim": Color("5e9a78"), "glove": Color("6a5a52"),
			"boot": Color("4d423d"), "cape": Color("3f5a48"), "cape_in": Color("28392e"),
			"steel": Color("65564e"), "glow": Color("9fd06a"), "gem": Color("f4eedb")},
		],
	}
	_moves(c)
	_anims(c)
	c.command_list = [
		["Cómo cargar", "Mantén M, H, Único o el botón del especial", "Un destello por nivel: cada uno cambia el golpe"],
		["Piel de Roca", "U", "Único: 1, 2 o 3 placas según la carga; cada una absorbe un golpe"],
		["Puño Pétreo", "5H", "Con armadura. Cargado rebota en la pared; al máximo no se puede bloquear"],
		["Palma / Pisotón", "5M  /  2M", "5M empuja más y estampa; 2M cargado lanza un temblor por el suelo"],
		["Puño Alto / Cabezazo", "2H  /  6H", "2H lanza cada vez más alto; 6H cargado hace temblar el suelo"],
		["Lanzar Roca", "236 + L/M/H", "Piedra, peñasco o una bola que lo arrolla todo"],
		["Marcha del Coloso", "214 + L/M/H", "Embestida con armadura; cargada aguanta más y da una placa"],
		["Pilar", "623 + L/M/H", "Columna a tres distancias; al máximo sale bajo el rival"],
		["El Despertar", "236236 + ataque  (50 de tinta)", "Super: una cabeza colosal cae del cielo"],
	]
	return c


## Registra las tres versiones de un golpe cargable a partir de la básica.
static func _tiers(c: CharacterData, id: String, base: Dictionary, levels: Array, one: Dictionary, two: Dictionary) -> void:
	var full := base.duplicate(true)
	if not full.has("anim"):
		full.anim = id
	var tap := full.duplicate(true)
	tap.hold = {"at": base.startup - 5, "levels": levels}
	c.add(id, tap)
	_blend(full, one)
	c.add(id + "+", full.duplicate(true))
	_blend(full, two)
	c.add(id + "++", full)


static func _blend(into: Dictionary, over: Dictionary) -> void:
	for k: String in over:
		if over[k] is Dictionary and into.get(k) is Dictionary and k in ["hit", "projectile", "effect"]:
			_blend(into[k], over[k])
		else:
			into[k] = over[k]


static func _moves(c: CharacterData) -> void:
	var g_l := ["5L", "2L", "5M", "2M", "5H", "2H", "6H"]
	c.add("5L", {"startup": 6, "active": 3, "recovery": 9, "gatling": g_l, "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(15, -190, 122, 62)], "damage": 36, "level": 1, "push": 6.0, "proration": 0.85}})
	c.add("2L", {"startup": 7, "active": 3, "recovery": 10, "gatling": g_l, "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(15, -46, 112, 44)], "damage": 31, "level": 0, "guard": "low", "push": 6.0, "proration": 0.8}})
	# Palma: empuja -> empuja muchísimo -> estampa contra la pared
	_tiers(c, "5M", {"startup": 12, "active": 4, "recovery": 16, "gatling": ["2M", "5H", "2H", "6H"], "special_cancel": true, "sound": "heavy",
		"hit": {"boxes": [Rect2(15, -205, 178, 90)], "damage": 60, "level": 3, "push": 10.0}}, [12, 32],
		{"motion": {9: Vector2(12, 0)}, "hit": {"damage": 80, "level": 4, "push": 19.0}},
		{"motion": {9: Vector2(20, 0)}, "hit": {"damage": 98, "level": 5, "launch": Vector2(17, -9), "wall_bounce": true, "untech_bonus": 16, "element": EARTH}})
	# Pisotón: bajo -> temblor corto -> temblor largo que derriba
	var quake := {"frame": 12, "kind": "quake", "grounded": true, "offset": Vector2(120, 0), "vel": Vector2(12, 0), "clashes": false,
		"box": Rect2(-38, -58, 76, 58), "life": 20, "hit": {"damage": 48, "level": 3, "guard": "low", "push": 8.0, "chip": 0.12, "element": EARTH}}
	_tiers(c, "2M", {"startup": 12, "active": 4, "recovery": 18, "gatling": ["5H", "2H"], "special_cancel": true, "sound": "heavy",
		"hit": {"boxes": [Rect2(10, -62, 158, 60)], "damage": 54, "level": 3, "guard": "low", "push": 8.0}}, [12, 32],
		{"projectile": quake, "hit": {"damage": 60}},
		{"projectile": {"life": 46, "vel": Vector2(15, 0), "hit": {"damage": 66, "launch": Vector2(3, -9), "knockdown": true}}, "hit": {"damage": 72, "launch": Vector2(3, -9)}})
	# Puño Pétreo: con armadura -> rebote en pared -> imbloqueable
	_tiers(c, "5H", {"startup": 17, "active": 5, "recovery": 22, "special_cancel": true, "sound": "huge", "armor": [6, 17], "armor_max": 1, "motion": {13: Vector2(8, 0)},
		"hit": {"boxes": [Rect2(10, -230, 235, 130)], "damage": 100, "level": 5, "push": 13.0}}, [14, 38],
		{"motion": {13: Vector2(14, 0)}, "hit": {"damage": 122, "launch": Vector2(17, -10), "wall_bounce": true, "untech_bonus": 14, "element": EARTH}},
		{"motion": {13: Vector2(22, 0)}, "armor_max": 3, "hit": {"damage": 150, "guard": "none"}})
	# Puño Alto: lanza -> lanza más -> hace brotar un pilar con él
	_tiers(c, "2H", {"startup": 13, "active": 6, "recovery": 24, "special_cancel": true, "jump_cancel": true, "sound": "huge", "invuln": [8, 17, "air"],
		"hit": {"boxes": [Rect2(-10, -345, 150, 310)], "damage": 80, "level": 4, "launch": Vector2(2, -19), "untech_bonus": 9}}, [12, 32],
		{"hit": {"damage": 96, "launch": Vector2(1.5, -23), "untech_bonus": 16}},
		{"hit": {"damage": 116, "level": 5, "launch": Vector2(1.5, -26), "untech_bonus": 26, "boxes": [Rect2(-20, -430, 200, 425)], "element": EARTH}})
	# Cabezazo: alto -> ventaja -> temblor a los dos lados
	_tiers(c, "6H", {"startup": 27, "active": 4, "recovery": 19, "sound": "huge", "armor": [12, 27], "armor_max": 1, "motion": {14: Vector2(9, 0)},
		"hit": {"boxes": [Rect2(5, -260, 185, 255)], "damage": 84, "level": 4, "guard": "high", "launch": Vector2(3, 8), "ground_bounce": true, "untech_bonus": 14}}, [12, 30],
		{"recovery": 12, "hit": {"damage": 98, "level": 5}},
		{"hit": {"damage": 118, "element": EARTH}, "projectile": {"frame": 28, "kind": "quake", "grounded": true, "offset": Vector2(170, 0), "vel": Vector2(14, 0), "clashes": false,
			"box": Rect2(-38, -58, 76, 58), "life": 38, "hit": {"damage": 60, "level": 4, "guard": "low", "push": 8.0, "chip": 0.12, "element": EARTH}}})
	c.add("jL", {"startup": 6, "active": 5, "recovery": 9, "air": true, "gatling": ["jL", "jM", "jH"], "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(5, -170, 112, 80)], "damage": 33, "level": 1, "guard": "high", "air_launch": Vector2(3, -9)}})
	c.add("jM", {"startup": 10, "active": 5, "recovery": 13, "air": true, "gatling": ["jH"], "special_cancel": true, "jump_cancel": true, "sound": "heavy",
		"hit": {"boxes": [Rect2(0, -165, 165, 105)], "damage": 56, "level": 3, "guard": "high", "air_launch": Vector2(4, -11)}})
	# Caída: golpe -> más pesada -> temblor al aterrizar
	_tiers(c, "jH", {"startup": 13, "active": 12, "recovery": 16, "air": true, "special_cancel": true, "sound": "huge", "landing": 8,
		"hit": {"boxes": [Rect2(-30, -150, 185, 170)], "damage": 90, "level": 4, "guard": "high", "air_launch": Vector2(3, 10), "ground_bounce": true}}, [8, 18],
		{"motion": {13: Vector2(3, 15)}, "hit": {"damage": 106, "level": 5}},
		{"motion": {13: Vector2(3, 21)}, "armor": [8, 40], "armor_max": 1, "hit": {"damage": 120, "element": EARTH},
			"landing_shot": {"kind": "quake", "grounded": true, "offset": Vector2(90, 0), "vel": Vector2(14, 0), "clashes": false, "box": Rect2(-38, -58, 76, 58), "life": 30,
				"hit": {"damage": 55, "level": 4, "guard": "low", "push": 8.0, "chip": 0.12, "element": EARTH}}})

	# Lanzar Roca: piedra -> peñasco -> bola rodante que atraviesa proyectiles
	var arcs := {"L": Vector2(8, -9), "M": Vector2(13, -10), "H": Vector2(18, -11)}
	for k: String in arcs:
		_tiers(c, "236" + k, {"kind": "special", "anim": "236", "startup": 18, "active": 1, "recovery": 26, "super_cancel": true, "sound": "cast_earth",
			"projectile": {"frame": 18, "kind": "rock", "offset": Vector2(96, -170), "vel": arcs[k], "grav": 0.62, "box": Rect2(-28, -28, 56, 56), "life": 100,
				"hit": {"damage": 60, "level": 3, "push": 9.0, "chip": 0.12, "element": EARTH, "air_launch": Vector2(5, -9)}}}, [14, 36],
			{"projectile": {"box": Rect2(-46, -46, 92, 92), "hit": {"damage": 88, "level": 5, "launch": Vector2(6, -12)}}},
			{"projectile": {"kind": "boulder", "offset": Vector2(120, 0), "grounded": true, "vel": Vector2(9.5, 0), "grav": 0.0, "box": Rect2(-54, -112, 108, 112), "life": 130,
				"hits_left": 3, "hit_gap": 10, "clashes": false, "hit": {"damage": 52, "level": 4, "push": 13.0, "launch": Vector2(9, -8)}}})

	# Marcha del Coloso: una capa de armadura -> dos y placa -> imparable
	var marches := {"L": [17, 15.0, 72], "M": [21, 20.0, 84], "H": [25, 25.0, 98]}
	for k: String in marches:
		var v: Array = marches[k]
		_tiers(c, "214" + k, {"kind": "special", "anim": "214" + k, "startup": v[0], "active": 8, "recovery": 17, "super_cancel": true, "sound": "cast_earth",
			"armor": [3, v[0] + 7], "armor_max": 1, "motion": {v[0] - 5: Vector2(v[1], 0)}, "friction": 0.94, "stop_on_contact": true,
			"hit": {"boxes": [Rect2(-5, -225, 130, 215)], "damage": v[2], "level": 4, "push": 12.0, "chip": 0.15, "element": EARTH, "launch": Vector2(10, -10), "untech_bonus": 5}}, [14, 36],
			{"armor_max": 2, "effect": {"frame": v[0], "type": "stone", "n": 1}, "hit": {"damage": v[2] + 18}},
			{"armor_max": 99, "motion": {v[0] - 5: Vector2(v[1] + 8.0, 0)}, "hit": {"damage": v[2] + 36, "level": 5, "launch": Vector2(18, -9), "wall_bounce": true, "untech_bonus": 16}})

	# Pilar: columna -> más alta -> persigue al rival
	var spots := {"L": 130.0, "M": 265.0, "H": 420.0}
	for k: String in spots:
		_tiers(c, "623" + k, {"kind": "special", "anim": "623", "startup": 16, "active": 1, "recovery": 30, "super_cancel": true, "sound": "quake",
			"projectile": {"frame": 16, "kind": "pillar", "grounded": true, "offset": Vector2(spots[k], 0), "clashes": false, "box": Rect2(-42, -190, 84, 190), "life": 26, "delay": 3,
				"hit": {"damage": 74, "level": 4, "push": 8.0, "chip": 0.15, "element": EARTH, "launch": Vector2(2, -17), "untech_bonus": 6}}}, [12, 34],
			{"projectile": {"box": Rect2(-48, -310, 96, 310), "hit": {"damage": 92, "launch": Vector2(1.5, -21), "untech_bonus": 12}}},
			{"projectile": {"track": true, "delay": 9, "hit": {"damage": 106, "level": 5}}})

	c.add("j236", {"kind": "special", "startup": 14, "active": 40, "recovery": 6, "air": true, "landing": 15, "super_cancel": true, "sound": "cast_earth", "armor": [6, 54], "armor_max": 1,
		"motion": {1: Vector2(0, -5), 14: Vector2(1, 23)}, "float_until": 60,
		"hit": {"boxes": [Rect2(-55, -120, 110, 130)], "damage": 86, "level": 5, "guard": "high", "push": 9.0, "chip": 0.15, "element": EARTH, "launch": Vector2(4, -12)},
		"landing_shot": {"kind": "quake", "grounded": true, "offset": Vector2(80, 0), "vel": Vector2(13, 0), "clashes": false, "box": Rect2(-38, -58, 76, 58), "life": 16,
			"hit": {"damage": 40, "level": 3, "guard": "low", "push": 7.0, "chip": 0.12, "element": EARTH}}})
	c.add("throw", {"kind": "throw", "startup": 4, "active": 2, "recovery": 26, "sound": "light"})
	# Único: cuanto más se carga, más placas
	_tiers(c, "U", {"kind": "unique", "startup": 18, "active": 1, "recovery": 15, "effect": {"frame": 18, "type": "stone", "n": 1}, "sound": "cast_earth"}, [22, 48],
		{"effect": {"n": 2}}, {"effect": {"n": 3}})
	c.add("super", {"kind": "super", "cost": 50, "startup": 12, "active": 5, "recovery": 66, "flash": 4, "invuln": [1, 14, "all"], "sound": "quake",
		"hits": [{"from": 12, "to": 16, "boxes": [Rect2(-60, -170, 420, 170)], "damage": 70, "level": 5, "push": 4.0, "chip": 0.15, "element": EARTH, "launch": Vector2(0.4, -19), "untech_bonus": 40}],
		"projectile": {"frame": 20, "kind": "colossus", "grounded": true, "track": true, "clashes": false, "box": Rect2(-150, -330, 300, 330), "life": 52, "delay": 22,
			"hit": {"damage": 265, "level": 5, "push": 14.0, "chip": 0.2, "element": EARTH, "launch": Vector2(7, -13), "knockdown": true}}})


static func _anims(c: CharacterData) -> void:
	# Postura de moái: recto, brazos pegados y manos sobre el vientre
	var b := {"hip": Vector2(0, -54), "lean": 2.0, "head": 0.0, "hoff": Vector2.ZERO,
		"ff": Vector2(30, 0), "fb": Vector2(-28, 0), "ffa": 0.0, "fba": 0.0,
		"hf": Vector2(6, 52), "hb": Vector2(34, 48), "sw": 90.0, "sl": 1.0, "grip": 0.0,
		"rot": 0.0, "sq": Vector2.ONE, "face": "calm"}
	var a := Anims.common(b, {
		"run": {"lean": 18.0, "hf": Vector2(-34, 40), "hb": Vector2(40, 34), "head": 0.0},
		"crouch": {"hip": Vector2(-2, -36), "lean": 10.0, "hf": Vector2(20, 40), "hb": Vector2(42, 34)},
		"prejump": {"hip": Vector2(0, -36), "lean": 8.0}, "land": {"hip": Vector2(0, -38), "lean": 6.0},
		"jump_up": {"hf": Vector2(-20, 44), "hb": Vector2(34, 40)}, "jump_fall": {"hf": Vector2(-38, 10), "hb": Vector2(42, 0)},
		"airdash_f": {"rot": 24.0, "lean": 4.0, "head": -10.0, "hf": Vector2(-24, 48), "hb": Vector2(-4, 50)},
		"airdash_b": {"hf": Vector2(20, 40), "hb": Vector2(36, 30)},
		"block": {"hf": Vector2(44, -10), "hb": Vector2(50, 16), "lean": -4.0},
		"hurt": {"lean": -16.0, "head": -8.0, "hf": Vector2(-14, 46), "hb": Vector2(36, 34)},
		"air_hurt": {"hf": Vector2(24, -20), "hb": Vector2(40, -10)},
		"down": {"hf": Vector2(20, 30), "hb": Vector2(-20, 30), "hip": Vector2(-10, -42)},
		"wakeup": {"hip": Vector2(-10, -34), "hf": Vector2(30, 40)}, "grab": {"hf": Vector2(-30, 40)},
		"win": {"hf": Vector2(6, 52), "hb": Vector2(34, 48), "lean": 0.0, "head": 0.0, "face": "calm"},
		"intro": {"hf": Vector2(6, 52), "hb": Vector2(34, 48), "lean": 0.0, "face": "calm"},
	})
	# Dicen que los moái "caminaron" balanceándose de lado a lado
	for id: String in ["walk_f", "walk_b"]:
		var s := 1.0 if id == "walk_f" else -1.0
		var step := func(rot: float, ff: Vector2, fb: Vector2, y: float) -> Dictionary:
			return Anims.full(b, {"rot": rot, "ff": ff, "fb": fb, "hip": Vector2(0, -54 + y), "head": -rot * 0.4})
		a[id] = {"loop": 36, "keys": [[0, step.call(7.0 * s, Vector2(30, 0), Vector2(-28, 0), 2.0), "s"], [9, step.call(0.0, Vector2(18, -14), Vector2(-14, 0), -4.0), "s"],
			[18, step.call(-7.0 * s, Vector2(30, 0), Vector2(-28, 0), 2.0), "s"], [27, step.call(0.0, Vector2(18, 0), Vector2(-14, -14), -4.0), "s"], [36, step.call(7.0 * s, Vector2(30, 0), Vector2(-28, 0), 2.0), "s"]]}
	var mv := c.moves
	var cr := {"hip": Vector2(-2, -36), "lean": 10.0, "ff": Vector2(36, 0), "fb": Vector2(-34, 0), "hf": Vector2(20, 40), "hb": Vector2(42, 34)}
	var air := {"hf": Vector2(-38, 10), "hb": Vector2(42, 0), "ff": Vector2(24, -10), "fb": Vector2(-24, -18), "ffa": 16.0, "fba": 24.0}
	a["5L"] = Anims.attack(mv["5L"], b, {}, {"hb": Vector2(-20, -10), "lean": -6.0, "face": "angry"}, {"lean": 16.0, "hip": Vector2(10, -52), "hb": Vector2(102, 4), "face": "angry"}, {"hb": Vector2(90, 24)})
	a["2L"] = Anims.attack(mv["2L"], b, cr, {"hip": Vector2(-6, -40), "ff": Vector2(14, -18)}, {"hip": Vector2(-10, -40), "lean": -8.0, "ff": Vector2(104, -8), "ffa": -20.0, "face": "angry"}, {})
	a["5M"] = Anims.attack(mv["5M"], b, {}, {"lean": -14.0, "hip": Vector2(-12, -52), "hf": Vector2(-46, 10), "hb": Vector2(46, 20), "face": "angry"},
		{"lean": 20.0, "hip": Vector2(18, -48), "ff": Vector2(56, 0), "fb": Vector2(-42, 0), "hf": Vector2(108, -4), "hb": Vector2(-20, 40), "face": "shout", "sq": Vector2(1.08, 0.95)}, {"hf": Vector2(98, 6)})
	a["2M"] = Anims.attack(mv["2M"], b, cr, {"hip": Vector2(-4, -60), "lean": -8.0, "ff": Vector2(28, -58), "ffa": -14.0, "hf": Vector2(-20, 30), "hb": Vector2(40, 20), "face": "angry"},
		{"hip": Vector2(8, -40), "lean": 16.0, "ff": Vector2(82, 0), "fb": Vector2(-34, 0), "hf": Vector2(-24, 44), "face": "shout", "sq": Vector2(1.16, 0.86)}, {})
	a["5H"] = Anims.attack(mv["5H"], b, {}, {"lean": -26.0, "hip": Vector2(-20, -52), "hf": Vector2(-66, -6), "hb": Vector2(54, 6), "ff": Vector2(36, 0), "fb": Vector2(-42, 0), "face": "angry", "sq": Vector2(0.96, 1.05)},
		{"lean": 32.0, "hip": Vector2(26, -44), "ff": Vector2(68, 0), "fb": Vector2(-54, 0), "hf": Vector2(150, 0), "hb": Vector2(-30, 30), "face": "shout", "sq": Vector2(1.14, 0.92)}, {"hf": Vector2(132, 14)})
	a["2H"] = Anims.attack(mv["2H"], b, {}, {"hip": Vector2(-6, -34), "lean": 24.0, "hf": Vector2(20, 60), "hb": Vector2(-20, 30), "face": "angry", "sq": Vector2(1.14, 0.86)},
		{"hip": Vector2(8, -66), "lean": -10.0, "head": -10.0, "hf": Vector2(38, -128), "hb": Vector2(-34, 44), "face": "shout", "sq": Vector2(0.9, 1.14)}, {"hf": Vector2(10, -116)})
	a["6H"] = Anims.attack(mv["6H"], b, {}, {"rot": -26.0, "lean": -8.0, "hip": Vector2(-10, -54), "hf": Vector2(-34, 40), "hb": Vector2(20, 44), "face": "angry"},
		{"rot": 58.0, "lean": 10.0, "hip": Vector2(26, -58), "ff": Vector2(24, -8), "fb": Vector2(-24, -14), "hf": Vector2(-30, 40), "hb": Vector2(-12, 44), "face": "shout"}, {"rot": 62.0})
	a["jL"] = Anims.attack(mv["jL"], b, air, {"hb": Vector2(-20, -20)}, {"lean": 16.0, "ff": Vector2(20, -24), "fb": Vector2(-22, -18), "hb": Vector2(96, 24), "face": "angry"}, {})
	a["jM"] = Anims.attack(mv["jM"], b, air, {"hf": Vector2(-46, -10), "lean": -10.0, "face": "angry"}, {"lean": 22.0, "ff": Vector2(14, -26), "fb": Vector2(-30, -22), "hf": Vector2(112, 26), "face": "shout"}, {"hf": Vector2(96, 40)})
	a["jH"] = Anims.attack(mv["jH"], b, air, {"lean": -14.0, "hf": Vector2(-6, -104), "hb": Vector2(20, -104), "ff": Vector2(22, -30), "fb": Vector2(-22, -26), "face": "angry"},
		{"lean": 34.0, "ff": Vector2(2, -24), "fb": Vector2(-36, -32), "hf": Vector2(66, 54), "hb": Vector2(78, 46), "face": "shout"}, {})
	a["236"] = Anims.attack(mv["236M"], b, {}, {"lean": -16.0, "hip": Vector2(-10, -48), "hf": Vector2(-16, -96), "hb": Vector2(16, -98), "face": "angry"},
		{"lean": 28.0, "hip": Vector2(16, -46), "ff": Vector2(54, 0), "fb": Vector2(-42, 0), "hf": Vector2(92, -20), "hb": Vector2(98, -4), "face": "shout"}, {"hf": Vector2(78, 24), "hb": Vector2(80, 30)})
	for k: String in ["L", "M", "H"]:
		a["214" + k] = Anims.attack(mv["214" + k], b, {}, {"rot": -14.0, "hip": Vector2(-10, -54), "face": "angry"},
			{"rot": 24.0, "hip": Vector2(20, -54), "ff": Vector2(26, -8), "fb": Vector2(-30, -6), "fba": 20.0, "face": "angry"}, {"rot": 14.0})
	a["623"] = Anims.attack(mv["623M"], b, {}, {"lean": -8.0, "hip": Vector2(-4, -60), "hf": Vector2(20, -110), "hb": Vector2(38, -108), "ff": Vector2(28, -16), "face": "angry", "sq": Vector2(0.94, 1.08)},
		{"lean": 40.0, "hip": Vector2(8, -34), "ff": Vector2(50, 0), "fb": Vector2(-40, 0), "hf": Vector2(56, 62), "hb": Vector2(70, 58), "face": "shout", "sq": Vector2(1.16, 0.88)}, {})
	var block := Anims.full(b, {"ff": Vector2(16, -14), "fb": Vector2(-16, -14), "face": "angry"})
	a["j236"] = {"keys": [[8, Anims.full(block, {"sq": Vector2(1.08, 0.92)}), "o"], [14, Anims.full(block, {"sq": Vector2(0.9, 1.12), "face": "shout"}), "i"], [54, block, "s"]]}
	a["throw"] = Anims.attack(mv["throw"], b, {}, {"hb": Vector2(-10, 0)}, {"hb": Vector2(98, -6), "lean": 22.0, "hip": Vector2(12, -50), "face": "angry"}, {})
	a["U"] = Anims.attack(mv["U"], b, {}, {"hip": Vector2(0, -38), "lean": 14.0, "hf": Vector2(26, 58), "hb": Vector2(46, 54), "face": "angry", "sq": Vector2(1.12, 0.88)},
		{"hip": Vector2(0, -60), "lean": -8.0, "hf": Vector2(-54, 10), "hb": Vector2(58, 4), "face": "shout", "sq": Vector2(0.92, 1.1)}, {})
	var still := Anims.full(b, {"lean": 0.0, "face": "calm"})
	a["super"] = {"keys": [[4, Anims.full(b, {"hip": Vector2(0, -60), "lean": -10.0, "hf": Vector2(-10, -112), "hb": Vector2(20, -114), "face": "shout", "sq": Vector2(0.94, 1.08)}), "o"],
		[9, Anims.full(b, {"hip": Vector2(0, -62), "lean": -12.0, "hf": Vector2(-14, -112), "hb": Vector2(16, -114), "face": "shout"}), "s"],
		[12, Anims.full(b, {"hip": Vector2(8, -32), "lean": 42.0, "ff": Vector2(50, 0), "fb": Vector2(-40, 0), "hf": Vector2(54, 64), "hb": Vector2(68, 60), "face": "shout", "sq": Vector2(1.18, 0.86)}), "i"],
		[24, still, "s"], [82, still, "s"]]}
	c.anims = a
