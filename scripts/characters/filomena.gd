class_name Filomena
extends RefCounted
## Madame Filomena, ventrílocua, y Don Astilla, su muñeco. Ella sola pega poco: el juego
## está en colocarlo a él y pillar al rival entre los dos. "wire" es el tirón de hilos:
## golpea a quien esté entre ambos. El cuerpo del muñeco es Doll; su ficha, astilla().

const THREAD := "thread"
const WOOD := "wood"


static func build() -> CharacterData:
	var c := CharacterData.new()
	c.key = "filomena"
	c.display_name = "MADAME FILOMENA"
	c.epithet = "La Voz de Don Astilla"
	c.hp = 1000
	c.walk_f = 4.8
	c.walk_b = 4.0
	c.run_speed = 9.8
	c.jump_vy = 20.4
	c.jump_vx = 5.6
	c.airdash_speed = 14.0
	c.throw_damage = 100
	c.rig = {
		"element": THREAD, "scale": 1.0, "face": 0.7, "face_y": 12.0, "hurt_w": 62.0, "hurt_h": 214.0, "push_w": 68.0,
		"torso": 66.0, "neck": 38.0, "arm": 72.0, "leg": 58.0, "arm_w": 14.0, "leg_w": 17.0,
		"blade_from": 10.0, "blade_to": 66.0,
		"palettes": [
			{"skin": Color("f1dcc8"), "hair": Color("2c2531"), "hair_hi": Color("66566f"),
			"cloth": Color("463a57"), "cloth_hi": Color("6a5a80"), "plate": Color("463a57"),
			"plate_lo": Color("31273e"), "trim": Color("c43a50"), "glove": Color("efe6d4"),
			"boot": Color("2c2531"), "cape": Color("c43a50"), "cape_in": Color("8a2438"),
			"steel": Color("b98d5a"), "glow": Color("f0647c"), "gem": Color("f4dfb0")},
			{"skin": Color("c99b7a"), "hair": Color("d9d2c8"), "hair_hi": Color("ffffff"),
			"cloth": Color("2f5a58"), "cloth_hi": Color("4d8480"), "plate": Color("2f5a58"),
			"plate_lo": Color("1f403f"), "trim": Color("d9a13e"), "glove": Color("efe6d4"),
			"boot": Color("2b2a30"), "cape": Color("d9a13e"), "cape_in": Color("99702a"),
			"steel": Color("8a6248"), "glow": Color("ffd36e"), "gem": Color("fff2cc")},
		],
	}
	c.doll = astilla()
	_moves(c)
	_anims(c)
	c.command_list = [
		["Don Astilla", "Mantén U + L/M/H", "Pega él: L mordisco, M zancadilla baja, H cabezazo alto. U + dirección: anda"],
		["¡Quieto! / ¡Ven!", "Toca U", "Lo deja plantado donde esté o lo llama a tu lado"],
		["¡A escena!", "214 + L/M/H", "Lo lanza: L rueda, M salta por encima, H gira y golpea cuatro veces"],
		["Tirón de Hilos", "236 + L/M/H", "Golpea a quien esté entre los dos: L derriba (baja), M lo atrae, H lo enreda"],
		["Telón", "623 + L/M/H", "Abanicazo antiaéreo; H es invencible"],
		["Tramoya", "236 en el aire", "Vuela por los hilos hasta Don Astilla"],
		["Reverencia / Abanico", "3H  /  6H", "3H derriba; 6H es un golpe alto"],
		["Función de Gala", "236236 + ataque  (50 de tinta)", "Super: convierte al rival en marioneta"],
		["Si lo rompen", "Tarda 7 segundos en arreglarse", "Sin él, Filomena pega menos y anda más despacio"],
	]
	return c


static func _moves(c: CharacterData) -> void:
	var g_l := ["5L", "2L", "5M", "2M", "5H", "2H", "3H", "6H"]
	c.add("5L", {"startup": 5, "active": 3, "recovery": 8, "gatling": g_l, "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(15, -185, 108, 60)], "damage": 28, "level": 1, "push": 6.0, "proration": 0.85}})
	c.add("2L", {"startup": 6, "active": 3, "recovery": 9, "gatling": g_l, "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(15, -70, 112, 50)], "damage": 26, "level": 0, "guard": "low", "push": 5.5, "proration": 0.8}})
	c.add("5M", {"startup": 8, "active": 4, "recovery": 14, "gatling": ["2M", "5H", "2H", "3H", "6H"], "special_cancel": true, "sound": "slash",
		"hit": {"boxes": [Rect2(15, -205, 158, 100)], "damage": 50, "level": 2, "push": 7.5}})
	c.add("2M", {"startup": 9, "active": 4, "recovery": 15, "gatling": ["5H", "2H", "3H"], "special_cancel": true, "sound": "slash",
		"hit": {"boxes": [Rect2(15, -52, 158, 50)], "damage": 47, "level": 2, "guard": "low", "push": 7.5}})
	c.add("5H", {"startup": 12, "active": 5, "recovery": 20, "gatling": ["3H"], "special_cancel": true, "sound": "heavy",
		"hit": {"boxes": [Rect2(10, -220, 188, 165)], "damage": 80, "level": 4, "push": 9.0, "element": THREAD, "air_launch": Vector2(6, -10)}})
	c.add("3H", {"startup": 13, "active": 4, "recovery": 22, "special_cancel": true, "sound": "slash",
		"hit": {"boxes": [Rect2(10, -48, 186, 46)], "damage": 68, "level": 4, "guard": "low", "launch": Vector2(3, -9), "knockdown": true}})
	c.add("2H", {"startup": 10, "active": 6, "recovery": 24, "special_cancel": true, "jump_cancel": true, "sound": "heavy", "invuln": [6, 14, "air"],
		"hit": {"boxes": [Rect2(-20, -320, 145, 285)], "damage": 72, "level": 4, "launch": Vector2(1.5, -18), "untech_bonus": 8}})
	c.add("6H", {"startup": 23, "active": 4, "recovery": 19, "sound": "huge", "motion": {10: Vector2(6, 0)},
		"hit": {"boxes": [Rect2(5, -250, 160, 245)], "damage": 76, "level": 4, "guard": "high", "launch": Vector2(2, 8), "ground_bounce": true, "untech_bonus": 10}})
	c.add("jL", {"startup": 5, "active": 5, "recovery": 9, "air": true, "gatling": ["jL", "jM", "jH"], "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(5, -165, 104, 90)], "damage": 25, "level": 1, "guard": "high", "air_launch": Vector2(3, -9)}})
	c.add("jM", {"startup": 8, "active": 5, "recovery": 13, "air": true, "gatling": ["jH"], "special_cancel": true, "jump_cancel": true, "sound": "slash",
		"hit": {"boxes": [Rect2(0, -175, 150, 110)], "damage": 48, "level": 2, "guard": "high", "air_launch": Vector2(3, -10)}})
	c.add("jH", {"startup": 11, "active": 6, "recovery": 18, "air": true, "special_cancel": true, "sound": "huge", "landing": 6,
		"hit": {"boxes": [Rect2(-45, -130, 190, 160)], "damage": 80, "level": 4, "guard": "high", "air_launch": Vector2(4, 8), "ground_bounce": true}})

	# Tirón de Hilos: de cerca es un latigazo corto; lo bueno pasa entre ella y el muñeco
	var pulls := {
		"L": [12, 18, {"damage": 60, "level": 3, "guard": "low", "launch": Vector2(1, -10), "push": 6.0}, [-72.0, -4.0]],
		"M": [15, 20, {"damage": 72, "level": 4, "pull": true, "push": 8.0}, [-196.0, -50.0]],
		"H": [20, 22, {"damage": 48, "level": 3, "trap": 50}, [-196.0, -50.0]]}
	for k: String in pulls:
		var t: Array = pulls[k]
		var h: Dictionary = t[2].duplicate()
		h.merge({"element": THREAD, "chip": 0.12})
		c.add("236" + k, {"kind": "special", "anim": "236", "startup": t[0], "active": 5, "recovery": t[1], "super_cancel": true, "sound": "pluck",
			"hit": {"boxes": [Rect2(10, -165, 195, 90) if k != "L" else Rect2(10, -60, 195, 56)], "damage": 48, "level": 2, "guard": "low" if k == "L" else "mid", "push": 9.0, "chip": 0.12, "element": THREAD},
			"wire": {"from": t[0], "to": t[0] + 6, "band": t[3], "hit": h}})
	# ¡A escena!: el gesto de ella; quien pega es él
	for t: Array in [["L", "roll", 9, 15], ["M", "leap", 9, 17], ["H", "spin", 11, 19]]:
		c.add("214" + t[0], {"kind": "special", "anim": "214", "startup": t[2], "active": 1, "recovery": t[3], "sound": "order_doll", "effect": {"frame": t[2], "type": "send", "id": t[1]}})
	c.add("j214", {"kind": "special", "startup": 9, "active": 1, "recovery": 14, "air": true, "float_until": 9, "landing": 6, "sound": "order_doll", "effect": {"frame": 9, "type": "send", "id": "leap"}})
	for t: Array in [["L", 6, 22, Vector2(2, -11), 58, "air"], ["M", 7, 27, Vector2(3, -14), 72, "air"], ["H", 7, 35, Vector2(4, -17), 92, "all"]]:
		c.add("623" + t[0], {"kind": "special", "anim": "623", "startup": t[1], "active": 9, "recovery": t[2], "super_cancel": true, "sound": "huge", "landing": 12,
			"invuln": [1, t[1] + 5, t[5]], "motion": {t[1]: t[3]},
			"hit": {"boxes": [Rect2(-25, -250, 160, 225)], "damage": t[4], "level": 4, "push": 8.0, "chip": 0.12, "element": THREAD, "launch": Vector2(4, -15)}})
	c.add("j236", {"kind": "special", "startup": 10, "active": 18, "recovery": 8, "air": true, "landing": 10, "float_until": 24, "super_cancel": true, "sound": "pluck",
		"effect": {"frame": 9, "type": "zip"},
		"hit": {"boxes": [Rect2(-40, -130, 150, 130)], "damage": 62, "level": 4, "guard": "high", "push": 8.0, "chip": 0.12, "element": THREAD, "air_launch": Vector2(5, -10)}})
	c.add("throw", {"kind": "throw", "startup": 4, "active": 2, "recovery": 26, "sound": "light"})
	c.add("super", {"kind": "super", "cost": 50, "startup": 10, "active": 6, "recovery": 44, "flash": 4, "invuln": [1, 13, "all"], "sound": "gala",
		"projectile": {"frame": 8, "kind": "strings", "track": true, "reach": 560.0, "grounded": true, "clashes": false, "box": Rect2(-88, -430, 176, 430), "hits_left": 7, "hit_gap": 8, "life": 100, "delay": 9,
			"hit": {"damage": 30, "level": 3, "push": 1.0, "launch": Vector2(0, -6), "air_launch": Vector2(0, -5), "chip": 0.15, "meter": 0.0, "element": THREAD},
			"final": {"damage": 120, "level": 5, "launch": Vector2(5, 12), "ground_bounce": true, "untech_bonus": 16, "chip": 0.2, "meter": 0.0, "element": WOOD}}})


static func _anims(c: CharacterData) -> void:
	# Erguida, la cruceta en alto y el abanico recogido
	var b := {"hip": Vector2(0, -80), "lean": -2.0, "head": 0.0, "hoff": Vector2.ZERO,
		"ff": Vector2(20, 0), "fb": Vector2(-20, 0), "ffa": 0.0, "fba": 0.0,
		"hf": Vector2(20, 40), "hb": Vector2(52, -4), "sw": -48.0, "sl": 1.0, "grip": 0.0, "fan": 0.12,
		"rot": 0.0, "sq": Vector2.ONE, "face": "calm"}
	var a := Anims.common(b, {
		"run": {"hf": Vector2(-30, 34), "hb": Vector2(46, -10), "sw": 150.0, "lean": 18.0},
		"crouch": {"hip": Vector2(-2, -50), "lean": 8.0, "hf": Vector2(22, 30), "hb": Vector2(50, 0), "ff": Vector2(28, 0), "fb": Vector2(-28, 0)},
		"jump_up": {"hf": Vector2(20, 34), "hb": Vector2(40, -30)}, "jump_fall": {"hf": Vector2(34, -20), "hb": Vector2(-30, -30), "fan": 1.0, "sw": -80.0},
		"airdash_f": {"hf": Vector2(-30, 24), "hb": Vector2(50, 0), "sw": 170.0, "fan": 0.8}, "airdash_b": {"hf": Vector2(40, 0), "sw": -30.0, "fan": 1.0},
		"block": {"hf": Vector2(46, -8), "hb": Vector2(24, 16), "sw": -50.0, "fan": 1.0},
		"hurt": {"hf": Vector2(-20, 40), "sw": 120.0, "fan": 0.5}, "air_hurt": {"hf": Vector2(20, -40), "fan": 0.7},
		"down": {"hf": Vector2(24, 26), "fan": 0.6}, "wakeup": {"hf": Vector2(30, 36)}, "grab": {"hf": Vector2(-26, 30)},
		"win": {}, "intro": {"hf": Vector2(24, -6), "sw": -70.0, "fan": 1.0, "head": 4.0},
	})
	# Camina deslizándose: la falda apenas deja ver los pies
	for id: String in ["walk_f", "walk_b"]:
		var s := 1.0 if id == "walk_f" else -1.0
		var p1 := Anims.full(b, {"ff": Vector2(26, 0), "fb": Vector2(-24, 0), "hip": Vector2(0, -79)})
		var p2 := Anims.full(b, {"ff": Vector2(4 * s, -4), "fb": Vector2(-4 * s, 0), "hip": Vector2(0, -83), "head": 2.0})
		a[id] = {"loop": 26, "keys": [[0, p1, "s"], [13, p2, "s"], [26, p1, "s"]]}
	var mv := c.moves
	var cr := {"hip": Vector2(-2, -50), "lean": 10.0, "ff": Vector2(30, 0), "fb": Vector2(-30, 0), "hf": Vector2(22, 30), "hb": Vector2(50, 0)}
	var air := {"ff": Vector2(16, -14), "fb": Vector2(-16, -20), "ffa": 24.0, "fba": 34.0, "hb": Vector2(40, -24)}
	a["5L"] = Anims.attack(mv["5L"], b, {}, {"hf": Vector2(-6, 14), "sw": -90.0}, {"lean": 10.0, "hf": Vector2(58, -4), "sw": 4.0, "face": "smug"}, {"sw": 14.0})
	a["2L"] = Anims.attack(mv["2L"], b, cr, Anims.full(cr, {"hf": Vector2(0, 30), "sw": -40.0}), Anims.full(cr, {"lean": 18.0, "hf": Vector2(60, 34), "sw": 14.0}), {})
	a["5M"] = Anims.attack(mv["5M"], b, {}, {"hf": Vector2(-34, -20), "sw": -150.0, "lean": -8.0, "fan": 0.2, "face": "angry"},
		{"lean": 16.0, "hip": Vector2(8, -78), "ff": Vector2(40, 0), "hf": Vector2(66, 2), "sw": 16.0, "fan": 1.0, "face": "smug"}, {"hf": Vector2(50, 40), "sw": 60.0})
	a["2M"] = Anims.attack(mv["2M"], b, cr, Anims.full(cr, {"hf": Vector2(-20, 30), "sw": 160.0}),
		Anims.full(cr, {"hip": Vector2(4, -44), "lean": 26.0, "ff": Vector2(44, 0), "hf": Vector2(66, 56), "sw": 12.0, "fan": 1.0, "face": "smug"}), {"sw": -10.0})
	a["5H"] = Anims.attack(mv["5H"], b, {}, {"hf": Vector2(-48, 16), "sw": 170.0, "lean": -14.0, "hip": Vector2(-8, -78), "fan": 0.1, "face": "angry"},
		{"lean": 20.0, "hip": Vector2(16, -76), "ff": Vector2(52, 0), "fb": Vector2(-34, 0), "hf": Vector2(72, -10), "sw": -6.0, "sl": 1.35, "fan": 1.25, "face": "shout", "sq": Vector2(1.06, 0.97)}, {"hf": Vector2(56, -40), "sw": -50.0})
	# Reverencia que barre el suelo
	a["3H"] = Anims.attack(mv["3H"], b, {}, {"hip": Vector2(-6, -66), "lean": -10.0, "hf": Vector2(-40, 10), "sw": 180.0, "face": "smug"},
		{"hip": Vector2(-4, -46), "lean": 58.0, "head": -14.0, "ff": Vector2(58, 0), "fb": Vector2(-36, 0), "hf": Vector2(72, 66), "sw": 8.0, "sl": 1.3, "fan": 1.1, "hb": Vector2(-30, -10), "face": "happy"}, {})
	a["2H"] = Anims.attack(mv["2H"], b, {}, {"hip": Vector2(-4, -58), "lean": 14.0, "hf": Vector2(20, 60), "sw": 80.0, "fan": 0.2, "face": "angry", "sq": Vector2(1.08, 0.92)},
		{"hip": Vector2(4, -88), "lean": -8.0, "head": -10.0, "hf": Vector2(28, -78), "sw": -80.0, "sl": 1.2, "fan": 1.2, "face": "shout", "sq": Vector2(0.94, 1.08)}, {"sw": -110.0})
	a["6H"] = Anims.attack(mv["6H"], b, {}, {"hf": Vector2(-10, -84), "sw": -130.0, "lean": -16.0, "fan": 0.1, "hip": Vector2(0, -88), "face": "angry"},
		{"lean": 30.0, "hip": Vector2(16, -66), "ff": Vector2(48, 0), "fb": Vector2(-32, 0), "hf": Vector2(70, 34), "sw": 48.0, "sl": 1.3, "fan": 0.12, "face": "shout", "sq": Vector2(1.08, 0.94)}, {})
	a["jL"] = Anims.attack(mv["jL"], b, air, {"hf": Vector2(0, 0), "sw": -80.0}, Anims.full(air, {"lean": 16.0, "hf": Vector2(60, 12), "sw": 14.0, "face": "smug"}), {})
	a["jM"] = Anims.attack(mv["jM"], b, air, {"hf": Vector2(-30, -20), "sw": -150.0}, Anims.full(air, {"lean": 14.0, "hf": Vector2(66, 0), "sw": 12.0, "fan": 1.1, "face": "smug"}), {"sw": 50.0})
	a["jH"] = Anims.attack(mv["jH"], b, air, {"hf": Vector2(-10, -80), "sw": -120.0, "fan": 0.2, "lean": -10.0, "face": "angry"}, Anims.full(air, {"lean": 30.0, "hf": Vector2(52, 56), "sw": 70.0, "sl": 1.25, "fan": 1.2, "face": "shout"}), {"sw": 100.0})
	# El tirón: la cruceta se va atrás con todo el cuerpo
	a["236"] = Anims.attack(mv["236M"], b, {}, {"lean": 14.0, "hb": Vector2(80, 6), "hf": Vector2(56, 14), "hip": Vector2(10, -76), "ff": Vector2(40, 0), "face": "angry"},
		{"lean": -26.0, "head": 12.0, "hip": Vector2(-14, -72), "ff": Vector2(46, 0), "fb": Vector2(-44, 0), "hb": Vector2(-20, -28), "hf": Vector2(-34, 24), "sw": 160.0, "face": "shout", "sq": Vector2(1.05, 0.97)}, {})
	a["214"] = Anims.attack(mv["214M"], b, {}, {"lean": -12.0, "hb": Vector2(-10, -56), "hf": Vector2(-20, 34), "face": "smug"},
		{"lean": 18.0, "hip": Vector2(10, -76), "ff": Vector2(42, 0), "hb": Vector2(82, -26), "hf": Vector2(-28, 40), "sw": 140.0, "face": "shout"}, {})
	a["j214"] = Anims.attack(mv["j214"], b, air, {"hb": Vector2(-10, -56)}, Anims.full(air, {"lean": 18.0, "hb": Vector2(80, 10), "face": "shout"}), {})
	a["623"] = {"keys": [[3, Anims.full(b, {"hip": Vector2(0, -54), "lean": 18.0, "sq": Vector2(1.1, 0.88), "hf": Vector2(20, 60), "sw": 80.0}), "o"],
		[7, Anims.full(b, {"hip": Vector2(4, -88), "lean": -10.0, "hf": Vector2(34, -74), "sw": -70.0, "sl": 1.3, "fan": 1.3, "ff": Vector2(12, 8), "ffa": 50.0, "fb": Vector2(-14, 0), "fba": 50.0, "face": "shout", "sq": Vector2(0.92, 1.1)}), "i"],
		[20, Anims.full(b, {"hip": Vector2(4, -86), "lean": -8.0, "hf": Vector2(20, -80), "sw": -110.0, "sl": 1.2, "fan": 1.2, "ff": Vector2(12, 0), "ffa": 40.0, "fb": Vector2(-14, -8), "fba": 40.0, "face": "smug"}), "s"], [36, Anims.full(b, air), "s"]]}
	var fly := Anims.full(b, {"rot": 24.0, "lean": 6.0, "head": -16.0, "hb": Vector2(66, -40), "hf": Vector2(-36, 26), "sw": 160.0, "fan": 1.0, "ff": Vector2(4, 0), "ffa": 60.0, "fb": Vector2(-22, -6), "fba": 60.0, "face": "smug"})
	a["j236"] = {"keys": [[8, Anims.full(b, {"rot": -8.0, "hb": Vector2(46, -60), "ff": Vector2(20, -30), "fb": Vector2(-4, -30)}), "o"], [11, fly, "i"], [36, fly, "s"]]}
	a["throw"] = Anims.attack(mv["throw"], b, {}, {"hb": Vector2(10, 10)}, {"hb": Vector2(88, -10), "hf": Vector2(60, 6), "lean": 16.0, "face": "angry"}, {})
	# Director de orquesta: las dos manos arriba, tirando y soltando
	var up := Anims.full(b, {"hip": Vector2(0, -86), "lean": -10.0, "head": -8.0, "hb": Vector2(56, -72), "hf": Vector2(-30, -64), "sw": -120.0, "fan": 1.1, "face": "shout"})
	var dn := Anims.full(b, {"hip": Vector2(0, -72), "lean": 8.0, "hb": Vector2(62, -20), "hf": Vector2(20, -20), "sw": -60.0, "fan": 1.1, "face": "happy"})
	a["super"] = {"keys": [[6, up, "o"], [16, dn, "s"], [24, up, "s"], [32, dn, "s"], [40, up, "s"], [47, Anims.full(dn, {"lean": 34.0, "hb": Vector2(60, 60), "hip": Vector2(4, -60)}), "i"], [59, b, "s"]]}
	c.anims = a


## La ficha de Don Astilla: es un personaje en pequeño, sin barra de vida propia.
static func astilla() -> CharacterData:
	var c := CharacterData.new()
	c.key = "astilla"
	c.display_name = "DON ASTILLA"
	c.hp = 160
	c.walk_f = 5.6
	c.rig = {
		"element": WOOD, "scale": 0.66, "torso": 56.0, "neck": 40.0, "arm": 66.0, "leg": 70.0, "arm_w": 13.0, "leg_w": 15.0,
		"blade_from": 0.0, "blade_to": 8.0,
		"palettes": [
			{"skin": Color("d9a066"), "hair": Color("7a3f24"), "hair_hi": Color("b06a3c"), "cloth": Color("4a4350"), "cloth_hi": Color("d6a53c"),
			"plate": Color("d6a53c"), "plate_lo": Color("a87a24"), "trim": Color("c43a50"), "glove": Color("e6b57c"), "boot": Color("3a2c30"),
			"cape": Color("c43a50"), "cape_in": Color("8a2438"), "steel": Color("b98d5a"), "glow": Color("ffcf7a"), "gem": Color("fff2cc")},
			{"skin": Color("b98a5c"), "hair": Color("2f2a33"), "hair_hi": Color("5d5566"), "cloth": Color("5a3340"), "cloth_hi": Color("6f9ab0"),
			"plate": Color("6f9ab0"), "plate_lo": Color("4b7288"), "trim": Color("d9a13e"), "glove": Color("cfa074"), "boot": Color("2b2a30"),
			"cape": Color("d9a13e"), "cape_in": Color("99702a"), "steel": Color("8a6248"), "glow": Color("bfe6f5"), "gem": Color("fff2cc")},
		],
	}
	c.add("L", {"startup": 10, "active": 4, "recovery": 17, "motion": {6: Vector2(18, 0)},
		"hit": {"boxes": [Rect2(0, -140, 92, 84)], "damage": 40, "level": 3, "push": 6.0, "element": WOOD}})
	c.add("M", {"startup": 14, "active": 5, "recovery": 20, "motion": {9: Vector2(17, 0)},
		"hit": {"boxes": [Rect2(-5, -48, 112, 46)], "damage": 46, "level": 3, "guard": "low", "push": 5.0, "element": WOOD}})
	c.add("H", {"startup": 26, "active": 6, "recovery": 22, "motion": {13: Vector2(6.5, -12)},
		"hit": {"boxes": [Rect2(-15, -140, 104, 135)], "damage": 66, "level": 4, "guard": "high", "push": 5.0, "element": WOOD}})
	c.add("roll", {"startup": 9, "active": 15, "recovery": 20, "motion": {7: Vector2(19, 0)}, "friction": 0.945,
		"hit": {"boxes": [Rect2(-42, -92, 94, 88)], "damage": 52, "level": 3, "push": 6.0, "chip": 0.1, "element": WOOD}})
	c.add("leap", {"startup": 16, "active": 18, "recovery": 14, "motion": {5: Vector2(14.5, -17)},
		"hit": {"boxes": [Rect2(-35, -110, 90, 118)], "damage": 62, "level": 4, "guard": "high", "push": 5.0, "chip": 0.1, "element": WOOD}})
	var spins: Array = []
	for k in 4:
		spins.append({"from": 14 + k * 8, "to": 18 + k * 8, "boxes": [Rect2(-68, -120, 136, 90)], "damage": 22 if k < 3 else 40, "level": 3, "push": 5.0, "chip": 0.1, "element": WOOD,
			"launch": Vector2(5, -13) if k == 3 else Vector2.ZERO, "untech_bonus": 6})
	c.add("spin", {"startup": 14, "active": 29, "recovery": 24, "motion": {9: Vector2(10, 0), 17: Vector2(9, 0), 25: Vector2(8, 0), 33: Vector2(7, 0)}, "friction": 0.97, "hits": spins})
	var b := {"hip": Vector2(0, -66), "lean": 2.0, "head": 0.0, "hoff": Vector2.ZERO,
		"ff": Vector2(20, 0), "fb": Vector2(-20, 0), "ffa": 0.0, "fba": 0.0,
		"hf": Vector2(16, 48), "hb": Vector2(34, 26), "sw": 0.0, "sl": 1.0, "grip": 0.0,
		"rot": 0.0, "sq": Vector2.ONE, "face": "calm"}
	var a := Anims.common(b, {"air_hurt": {"hf": Vector2(30, -40)}, "run": {}})
	# De pie se balancea como lo que es: algo colgado
	a.idle = {"loop": 40, "keys": [[0, Anims.full(b, {"lean": -4.0, "head": -6.0, "hf": Vector2(12, 48)}), "s"], [20, Anims.full(b, {"lean": 5.0, "head": 7.0, "hip": Vector2(0, -62), "hf": Vector2(22, 46), "face": "smug"}), "s"], [40, Anims.full(b, {"lean": -4.0, "head": -6.0, "hf": Vector2(12, 48)}), "s"]]}
	# Desplomado: solo lo sujeta el suelo
	var limp := Anims.full(b, {"hip": Vector2(-4, -20), "lean": 38.0, "head": 34.0, "hoff": Vector2(6, 8), "ff": Vector2(46, -4), "ffa": -50.0, "fb": Vector2(30, -2), "fba": -50.0, "hf": Vector2(8, 46), "hb": Vector2(20, 44), "face": "ko"})
	a.limp = {"keys": [[7, limp, "i"], [12, Anims.full(limp, {"head": 26.0}), "o"], [18, limp, "s"]]}
	a.back = {"loop": 12, "keys": [[0, Anims.full(b, {"rot": 10.0, "lean": 20.0, "ff": Vector2(30, -20), "fb": Vector2(-34, -16), "fba": 50.0, "hf": Vector2(-30, -20), "hb": Vector2(-20, -34), "face": "shout"}), "s"],
		[6, Anims.full(b, {"rot": 10.0, "lean": 20.0, "ff": Vector2(-20, -16), "fb": Vector2(20, -22), "hf": Vector2(-34, -30), "hb": Vector2(-26, -14), "face": "shout"}), "s"], [12, Anims.full(b, {"rot": 10.0, "lean": 20.0, "ff": Vector2(30, -20), "fb": Vector2(-34, -16), "fba": 50.0, "hf": Vector2(-30, -20), "hb": Vector2(-20, -34), "face": "shout"}), "s"]]}
	var mv := c.moves
	# Mordisco: la cabeza se adelanta más de lo que debería
	a["L"] = Anims.attack(mv["L"], b, {}, {"lean": -18.0, "head": -20.0, "hoff": Vector2(-8, 2), "hf": Vector2(-16, 30), "face": "angry"}, {"lean": 26.0, "hoff": Vector2(40, 8), "head": 8.0, "hip": Vector2(8, -62), "hf": Vector2(-30, 24), "hb": Vector2(-24, 34), "face": "shout"}, {"hoff": Vector2(30, 10), "face": "angry"})
	a["M"] = Anims.attack(mv["M"], b, {}, {"hip": Vector2(-10, -44), "lean": -10.0, "ff": Vector2(0, -20), "face": "smug"}, {"hip": Vector2(-14, -30), "lean": -30.0, "head": 16.0, "ff": Vector2(104, -8), "ffa": -14.0, "fb": Vector2(-20, 0), "hf": Vector2(-26, 30), "hb": Vector2(-34, 26), "face": "shout"}, {})
	a["H"] = Anims.attack(mv["H"], b, {}, {"hip": Vector2(-4, -44), "lean": -26.0, "head": -30.0, "sq": Vector2(1.12, 0.86), "face": "angry"}, {"rot": 30.0, "hip": Vector2(6, -66), "lean": 44.0, "head": 24.0, "hoff": Vector2(12, 12), "ff": Vector2(-10, -14), "ffa": 60.0, "fb": Vector2(-34, -20), "fba": 60.0, "hf": Vector2(-36, 0), "hb": Vector2(-40, 10), "face": "shout"}, {})
	var ball := {"hip": Vector2(0, -52), "lean": 50.0, "head": 40.0, "ff": Vector2(30, -36), "ffa": 60.0, "fb": Vector2(16, -30), "fba": 60.0, "hf": Vector2(30, 34), "hb": Vector2(34, 30), "face": "shout"}
	a["roll"] = {"keys": [[6, Anims.full(b, ball), "o"], [24, Anims.full(b, Anims.full(ball, {"rot": 900.0})), "i"], [28, Anims.full(b, {"rot": 1080.0, "hip": Vector2(0, -44), "sq": Vector2(1.12, 0.88), "face": "smug"}), "o"], [44, Anims.full(b, {"rot": 1080.0}), "s"]]}
	var star_ := {"hip": Vector2(0, -66), "ff": Vector2(44, -20), "fb": Vector2(-44, -20), "ffa": -20.0, "fba": 30.0, "hf": Vector2(52, -24), "hb": Vector2(-52, -24), "face": "shout"}
	a["leap"] = {"keys": [[4, Anims.full(b, {"hip": Vector2(0, -40), "sq": Vector2(1.16, 0.84)}), "o"], [9, Anims.full(b, star_), "o"], [30, Anims.full(b, Anims.full(star_, {"rot": 360.0})), "s"], [36, Anims.full(b, {"rot": 360.0, "hip": Vector2(0, -42), "sq": Vector2(1.14, 0.86)}), "o"], [48, Anims.full(b, {"rot": 360.0}), "s"]]}
	# Peonza: se aplasta y se estira de perfil para fingir el giro
	var keys: Array = [[9, Anims.full(b, {"lean": -20.0, "hf": Vector2(-40, 0), "hb": Vector2(-30, 10), "face": "angry"}), "o"]]
	for k in 9:
		var w: float = [1.0, 0.45][k % 2]
		keys.append([12 + k * 4, Anims.full(b, {"hip": Vector2(0, -70), "ff": Vector2(12, 0), "fb": Vector2(-8, -20), "hf": Vector2(66, 2), "hb": Vector2(-66, 2), "sq": Vector2(w, 1.03), "face": "shout"}), "s"])
	keys.append([54, Anims.full(b, {"lean": 20.0, "head": -20.0, "face": "ko"}), "s"])
	keys.append([66, b, "s"])
	a["spin"] = {"keys": keys}
	c.anims = a
	return c
