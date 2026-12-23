class_name Misiva
extends RefCounted
## Señorita Misiva, cartera. La que mejor pelea de lejos: sus cartas vuelven si las esquivas,
## sus paquetes esperan en el suelo y su perro, Remite, ataca al rival por la espalda porque
## en realidad viene corriendo a por ella. De cerca le faltan daño y vida.
## Paquetes (Projectile.roll): 1 guante de boxeo, 2 cohetes, 3 factura (roba tinta).

const PAPER := "paper"


static func build() -> CharacterData:
	var c := CharacterData.new()
	c.key = "misiva"
	c.display_name = "SEÑORITA MISIVA"
	c.epithet = "La Cartera Implacable"
	c.hp = 950
	c.walk_f = 4.8
	c.walk_b = 4.7
	c.run_speed = 11.0
	c.jump_vy = 20.8
	c.jump_vx = 6.0
	c.airdash_speed = 14.5
	c.charge_max = Fighter.CHARGE
	c.rig = {
		"element": PAPER, "scale": 1.0, "face": 0.76, "face_y": 8.0, "hurt_w": 64.0, "hurt_h": 208.0, "push_w": 70.0,
		"torso": 60.0, "neck": 37.0, "arm": 70.0, "leg": 82.0, "arm_w": 16.0, "leg_w": 20.0,
		"blade_from": 14.0, "blade_to": 62.0,
		"kicks": ["2L", "3H", "jH"],
		"palettes": [
			{"skin": Color("f0c49c"), "hair": Color("c8562a"), "hair_hi": Color("ee8a4c"),
			"cloth": Color("27395e"), "cloth_hi": Color("3f578a"), "plate": Color("2f5c9e"),
			"plate_lo": Color("1f3f73"), "trim": Color("f2c230"), "glove": Color("fbf3e2"),
			"boot": Color("5a3524"), "cape": Color("a8703c"), "cape_in": Color("764a26"),
			"steel": Color("c03a3a"), "glow": Color("ffd95c"), "gem": Color("fffaf0")},
			{"skin": Color("8a5a40"), "hair": Color("2a1f24"), "hair_hi": Color("5a4650"),
			"cloth": Color("4a2a2e"), "cloth_hi": Color("6e4448"), "plate": Color("a83a3c"),
			"plate_lo": Color("74242a"), "trim": Color("f0e0b0"), "glove": Color("fbf3e2"),
			"boot": Color("2e2226"), "cape": Color("5f6a48"), "cape_in": Color("3f4830"),
			"steel": Color("2f6a9a"), "glow": Color("ff9a7a"), "gem": Color("fffaf0")},
		],
	}
	_moves(c)
	_anims(c)
	c.command_list = [
		["¡Remite!", "U", "Único: silba, y su perro sale por detrás del rival. Muerde a quien pille en medio"],
		["Ojo con el perro", "Salta cuando llegue", "Viene a por ella: si la alcanza en el suelo, se come 15 de tinta"],
		["Carta Certificada", "236 + L/M/H", "Si la esquivan, da la vuelta y vuelve a su bolsa. H llega más lejos"],
		["Avión de Papel", "236 en el aire", "Baja planeando en diagonal"],
		["Paquete Sorpresa", "214 + L/M/H", "Espera en el suelo y se abre si alguien se acerca. L cerca, H lejos"],
		["Dentro puede haber…", "El lazo avisa", "Rojo: un guante. Naranja: cohetes. Verde: una factura que roba 30 de tinta"],
		["Envío Aéreo", "214 en el aire", "Suelta un bulto a plomo"],
		["Matasellos", "623 + L/M/H", "Sello antiaéreo; H es invencible"],
		["Correo Urgente", "236236 + ataque  (50 de tinta)", "Super: una avalancha de cartas cruza la pantalla"],
	]
	return c


static func _moves(c: CharacterData) -> void:
	var g_l := ["5L", "2L", "5M", "2M", "5H", "2H", "3H", "6H"]
	c.add("5L", {"startup": 5, "active": 3, "recovery": 9, "gatling": g_l, "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(15, -178, 102, 56)], "damage": 25, "level": 1, "push": 7.0, "proration": 0.86}})
	c.add("2L", {"startup": 6, "active": 3, "recovery": 10, "gatling": g_l, "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(15, -46, 116, 44)], "damage": 24, "level": 0, "guard": "low", "push": 6.5, "proration": 0.82}})
	# La bolsa llega lejos y aparta: es su manera de decir «guarde la distancia»
	c.add("5M", {"startup": 9, "active": 4, "recovery": 15, "gatling": ["2M", "5H", "2H", "3H", "6H"], "special_cancel": true, "sound": "slash",
		"hit": {"boxes": [Rect2(15, -190, 172, 92)], "damage": 44, "level": 2, "push": 10.0}})
	c.add("2M", {"startup": 10, "active": 4, "recovery": 16, "gatling": ["5H", "2H", "3H"], "special_cancel": true, "sound": "slash",
		"hit": {"boxes": [Rect2(15, -62, 165, 58)], "damage": 41, "level": 2, "guard": "low", "push": 9.0}})
	c.add("5H", {"startup": 13, "active": 5, "recovery": 21, "gatling": ["3H"], "special_cancel": true, "sound": "heavy",
		"hit": {"boxes": [Rect2(5, -205, 208, 125)], "damage": 70, "level": 4, "push": 12.5, "air_launch": Vector2(8, -9)}})
	c.add("3H", {"startup": 13, "active": 5, "recovery": 24, "special_cancel": true, "sound": "slash", "motion": {8: Vector2(10, 0)}, "friction": 0.9,
		"hit": {"boxes": [Rect2(0, -48, 158, 46)], "damage": 58, "level": 4, "guard": "low", "launch": Vector2(5, -8), "knockdown": true}})
	c.add("2H", {"startup": 10, "active": 6, "recovery": 24, "special_cancel": true, "jump_cancel": true, "sound": "heavy", "invuln": [6, 14, "air"],
		"hit": {"boxes": [Rect2(-20, -312, 150, 282)], "damage": 64, "level": 4, "launch": Vector2(2, -18.5), "untech_bonus": 9}})
	c.add("6H", {"startup": 23, "active": 4, "recovery": 19, "sound": "huge", "motion": {10: Vector2(6, 0)},
		"hit": {"boxes": [Rect2(5, -245, 165, 240)], "damage": 70, "level": 4, "guard": "high", "launch": Vector2(2, 8), "ground_bounce": true, "untech_bonus": 11}})
	c.add("jL", {"startup": 5, "active": 5, "recovery": 9, "air": true, "gatling": ["jL", "jM", "jH"], "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(5, -160, 100, 86)], "damage": 25, "level": 1, "guard": "high", "air_launch": Vector2(3, -9)}})
	c.add("jM", {"startup": 8, "active": 5, "recovery": 12, "air": true, "gatling": ["jH"], "special_cancel": true, "jump_cancel": true, "sound": "slash",
		"hit": {"boxes": [Rect2(0, -178, 160, 113)], "damage": 43, "level": 2, "guard": "high", "air_launch": Vector2(3, -10)}})
	c.add("jH", {"startup": 10, "active": 7, "recovery": 17, "air": true, "special_cancel": true, "sound": "huge", "landing": 6,
		"hit": {"boxes": [Rect2(-30, -125, 170, 160)], "damage": 72, "level": 4, "guard": "high", "air_launch": Vector2(4, 8), "ground_bounce": true}})
	# Certificada: "turn" es cuándo se da la vuelta. A la vuelta puede dar por la espalda
	for t: Array in [["L", 11.0, 32, 48], ["M", 14.5, 38, 54], ["H", 19.0, 42, 60]]:
		c.add("236" + t[0], {"kind": "special", "anim": "236", "startup": 11, "active": 1, "recovery": 20 if t[0] != "H" else 24, "super_cancel": true, "sound": "card",
			"projectile": {"frame": 11, "kind": "letter", "offset": Vector2(92, -122), "vel": Vector2(t[1], 0), "turn": t[2], "box": Rect2(-36, -26, 72, 52), "life": 200,
				"hit": {"damage": t[3], "level": 3, "push": 10.0, "chip": 0.12, "element": PAPER, "air_launch": Vector2(5, -9)}}})
	c.add("j236", {"kind": "special", "startup": 11, "active": 1, "recovery": 20, "air": true, "landing": 7, "float_until": 11, "super_cancel": true, "sound": "card", "motion": {1: Vector2(-1, -4), 12: Vector2(-4, -5)},
		"projectile": {"frame": 11, "kind": "plane", "offset": Vector2(64, -84), "vel": Vector2(11, 6.5), "box": Rect2(-38, -24, 76, 48), "life": 90,
			"hit": {"damage": 48, "level": 3, "push": 9.0, "chip": 0.12, "element": PAPER, "air_launch": Vector2(5, -8)}}})
	# Paquete: "trip" es a qué distancia del rival se abre. Lo que trae se decide al lanzarlo
	for t: Array in [["L", Vector2(4.5, -9)], ["M", Vector2(9.0, -11.5)], ["H", Vector2(13.0, -13.5)]]:
		c.add("214" + t[0], {"kind": "special", "anim": "214", "startup": 14, "active": 1, "recovery": 22, "super_cancel": true, "sound": "shuffle",
			"projectile": {"frame": 14, "kind": "parcel", "luck": "parcel", "loyal": true, "shut": true, "trip": 92.0, "clashes": false, "offset": Vector2(60, -110), "vel": t[1], "grav": 0.8, "box": Rect2(-78, -230, 156, 230), "life": 540,
				"hit": {"damage": 72, "level": 4, "push": 8.0, "chip": 0.14, "element": PAPER, "launch": Vector2(2.5, -17), "untech_bonus": 10}}})
	c.add("j214", {"kind": "special", "startup": 12, "active": 1, "recovery": 20, "air": true, "landing": 7, "float_until": 12, "super_cancel": true, "sound": "shuffle", "motion": {1: Vector2(0, -4), 13: Vector2(-1, -9)},
		"projectile": {"frame": 12, "kind": "bundle", "clashes": false, "offset": Vector2(22, -30), "vel": Vector2(1.5, 5), "grav": 0.9, "box": Rect2(-36, -40, 72, 72), "life": 70,
			"hit": {"damage": 60, "level": 4, "guard": "high", "push": 7.0, "chip": 0.12, "element": PAPER, "air_launch": Vector2(2, 9), "ground_bounce": true}}})
	for t: Array in [["L", 6, 24, Vector2(2, -11), 66, "air"], ["M", 7, 29, Vector2(3, -14.5), 74, "air"], ["H", 7, 36, Vector2(4, -17.5), 92, "all"]]:
		c.add("623" + t[0], {"kind": "special", "anim": "623", "startup": t[1], "active": 9, "recovery": t[2], "super_cancel": true, "sound": "huge", "landing": 12,
			"invuln": [1, t[1] + 5, t[5]], "motion": {t[1]: t[3]},
			"hit": {"boxes": [Rect2(-15, -285, 150, 235)], "damage": t[4], "level": 4, "push": 9.0, "chip": 0.12, "element": PAPER, "launch": Vector2(6, -15)}})
	c.add("throw", {"kind": "throw", "startup": 4, "active": 2, "recovery": 26, "sound": "light"})
	# Remite nace detrás del rival ("behind") y corre hacia su dueña
	c.add("U", {"kind": "unique", "startup": 16, "active": 1, "recovery": 13, "from_normals": true, "charge": Fighter.CHARGE, "sound": "whistle",
		"projectile": {"frame": 16, "kind": "dog", "loyal": true, "behind": 540.0, "grounded": true, "offset": Vector2.ZERO, "vel": Vector2(12.5, 0), "box": Rect2(-46, -64, 92, 64), "life": 190,
			"hit": {"damage": 54, "level": 4, "push": 11.0, "chip": 0.12, "element": PAPER, "air_launch": Vector2(5, -9)}}})
	c.add("super", {"kind": "super", "cost": 50, "startup": 11, "active": 1, "recovery": 50, "flash": 4, "invuln": [1, 14, "all"], "sound": "posthorn",
		"projectile": {"frame": 11, "kind": "mail", "grounded": true, "offset": Vector2(-10, 0), "vel": Vector2(9.5, 0), "clashes": false, "box": Rect2(-165, -225, 330, 225), "life": 150, "delay": 4, "hits_left": 9, "hit_gap": 6,
			"hit": {"damage": 42, "level": 3, "push": 11.0, "chip": 0.14, "element": PAPER, "air_launch": Vector2(6, -7), "meter": 0.0},
			"final": {"damage": 150, "level": 5, "push": 15.0, "chip": 0.2, "element": PAPER, "launch": Vector2(9, -15), "knockdown": true, "meter": 0.0}}})


static func _anims(c: CharacterData) -> void:
	# Firme, con la bolsa colgando de la mano y la otra saludando a la visera
	var b := {"hip": Vector2(0, -77), "lean": 2.0, "head": 0.0, "hoff": Vector2.ZERO,
		"ff": Vector2(29, 0), "fb": Vector2(-25, 0), "ffa": 0.0, "fba": 0.0,
		"hf": Vector2(34, 26), "hb": Vector2(20, 36), "sw": 78.0, "sl": 1.0, "grip": 0.0, "prop": "bag", "stamp": 0.0,
		"rot": 0.0, "sq": Vector2.ONE, "face": "happy"}
	var a := Anims.common(b, {
		"run": {"hf": Vector2(-30, 26), "hb": Vector2(44, 8), "sw": 160.0}, "crouch": {"hf": Vector2(38, 20), "hb": Vector2(20, 32), "sw": 50.0},
		"jump_up": {"hf": Vector2(30, 16), "sw": 100.0}, "jump_fall": {"hf": Vector2(40, -14), "sw": -20.0}, "airdash_f": {"hf": Vector2(-30, 24), "sw": 170.0},
		"block": {"hf": Vector2(44, -2), "hb": Vector2(40, 16), "sw": -78.0, "face": "angry"}, "hurt": {"hf": Vector2(-18, 40), "sw": 110.0},
		"air_hurt": {"hf": Vector2(20, -40), "sw": -40.0}, "down": {"hf": Vector2(28, 24), "sw": 20.0}, "grab": {"hf": Vector2(-24, 30), "sw": 120.0},
		"win": {}, "intro": {"hf": Vector2(30, 28)},
	})
	var mv := c.moves
	var cr := {"hip": Vector2(-4, -45), "lean": 12.0, "ff": Vector2(38, 0), "fb": Vector2(-36, 0), "hf": Vector2(36, 18), "hb": Vector2(18, 32), "sw": 40.0}
	var air := {"ff": Vector2(20, -16), "fb": Vector2(-20, -24), "ffa": 22.0, "fba": 34.0}
	# 5L: sella al rival en la frente
	a["5L"] = Anims.attack(mv["5L"], b, {}, {"hb": Vector2(6, -6), "lean": -4.0}, {"lean": 12.0, "hb": Vector2(82, -12), "hf": Vector2(0, 34), "sw": 100.0, "stamp": 1.0, "face": "angry"}, {})
	a["2L"] = Anims.attack(mv["2L"], b, cr, Anims.full(cr, {"ff": Vector2(18, -20)}), Anims.full(cr, {"lean": -12.0, "hip": Vector2(-12, -45), "ff": Vector2(110, -10), "ffa": -24.0, "face": "angry"}), {})
	a["5M"] = Anims.attack(mv["5M"], b, {}, {"hf": Vector2(-44, -6), "sw": -200.0, "lean": -12.0, "face": "angry"}, {"lean": 18.0, "hip": Vector2(8, -75), "ff": Vector2(46, 0), "hf": Vector2(74, -4), "sw": 2.0, "sl": 1.15, "face": "shout"}, {"hf": Vector2(48, 30), "sw": 70.0})
	a["2M"] = Anims.attack(mv["2M"], b, cr, Anims.full(cr, {"hf": Vector2(-30, 14), "sw": -190.0}), Anims.full(cr, {"lean": 28.0, "ff": Vector2(50, 0), "hf": Vector2(70, 44), "sw": 6.0, "sl": 1.15, "face": "angry"}), {"sw": 34.0})
	# Vuelta entera con la bolsa
	a["5H"] = Anims.attack(mv["5H"], b, {}, {"hf": Vector2(-50, -20), "hb": Vector2(-20, 10), "sw": -215.0, "lean": -20.0, "hip": Vector2(-6, -74), "face": "angry"}, {"lean": 24.0, "hip": Vector2(16, -72), "ff": Vector2(56, 0), "fb": Vector2(-36, 0), "hf": Vector2(86, -10), "hb": Vector2(70, 4), "sw": -6.0, "sl": 1.3, "face": "shout", "sq": Vector2(1.06, 0.97)}, {"hf": Vector2(52, 38), "sw": 80.0, "lean": 32.0})
	a["3H"] = Anims.attack(mv["3H"], b, {}, {"hip": Vector2(-10, -56), "lean": 16.0, "ff": Vector2(10, -16)}, {"hip": Vector2(-18, -28), "lean": -36.0, "head": 22.0, "ff": Vector2(128, -7), "ffa": -10.0, "fb": Vector2(22, -4), "fba": -20.0, "hf": Vector2(-30, -10), "sw": -170.0, "hb": Vector2(-34, 30), "face": "happy"}, {})
	a["2H"] = Anims.attack(mv["2H"], b, {}, {"hip": Vector2(-4, -52), "lean": 20.0, "hf": Vector2(6, 54), "sw": 120.0, "face": "angry", "sq": Vector2(1.1, 0.9)}, {"hip": Vector2(6, -84), "lean": -8.0, "head": -12.0, "hf": Vector2(28, -84), "sw": -80.0, "sl": 1.2, "face": "shout", "sq": Vector2(0.93, 1.09)}, {"sw": -120.0})
	# Reparto a domicilio: bolsazo de arriba abajo
	a["6H"] = Anims.attack(mv["6H"], b, {}, {"hf": Vector2(-20, -84), "hb": Vector2(-6, -80), "sw": -130.0, "lean": -20.0, "hip": Vector2(0, -85), "face": "angry"}, {"lean": 38.0, "hip": Vector2(16, -62), "ff": Vector2(52, 0), "fb": Vector2(-34, 0), "hf": Vector2(72, 30), "hb": Vector2(60, 34), "sw": 40.0, "sl": 1.2, "face": "shout", "sq": Vector2(1.1, 0.92)}, {})
	a["jL"] = Anims.attack(mv["jL"], b, air, {"hb": Vector2(4, 0)}, Anims.full(air, {"lean": 16.0, "hb": Vector2(76, 10), "hf": Vector2(0, 30), "stamp": 1.0, "face": "angry"}), {})
	a["jM"] = Anims.attack(mv["jM"], b, air, {"hf": Vector2(-38, -16), "sw": -190.0}, Anims.full(air, {"lean": 14.0, "hf": Vector2(72, 2), "sw": 10.0, "sl": 1.15, "face": "shout"}), {"sw": 60.0})
	a["jH"] = Anims.attack(mv["jH"], b, air, {"ff": Vector2(6, -66), "fb": Vector2(-4, -66), "lean": 10.0, "face": "angry"}, Anims.full(air, {"lean": -8.0, "head": 8.0, "ff": Vector2(62, 26), "ffa": 36.0, "fb": Vector2(44, 22), "fba": 36.0, "hf": Vector2(-34, -24), "sw": -160.0, "hb": Vector2(-20, -30), "face": "shout"}), {})
	a["236"] = Anims.attack(mv["236M"], b, {}, {"hb": Vector2(-10, 30), "hf": Vector2(10, 34), "lean": -10.0, "head": 6.0}, {"lean": 20.0, "hip": Vector2(10, -74), "ff": Vector2(48, 0), "hb": Vector2(88, -8), "hf": Vector2(-14, 32), "sw": 110.0, "face": "shout"}, {})
	a["j236"] = Anims.attack(mv["j236"], b, air, {"hb": Vector2(-10, -30)}, Anims.full(air, {"lean": 24.0, "hb": Vector2(78, 26), "hf": Vector2(-20, 20), "sw": 130.0, "face": "shout"}), {})
	# Se agacha a por el bulto y lo lanza con las dos manos
	a["214"] = Anims.attack(mv["214M"], b, {}, {"hf": Vector2(-20, 44), "hb": Vector2(-6, 46), "lean": 22.0, "hip": Vector2(-8, -60), "prop": "none", "face": "calm"}, {"lean": -6.0, "hip": Vector2(6, -80), "ff": Vector2(44, 0), "hf": Vector2(70, -40), "hb": Vector2(78, -34), "prop": "none", "face": "shout"}, {})
	a["j214"] = Anims.attack(mv["j214"], b, air, {"hf": Vector2(30, -40), "hb": Vector2(36, -36), "prop": "none"}, Anims.full(air, {"lean": 26.0, "hf": Vector2(34, 60), "hb": Vector2(42, 56), "prop": "none", "face": "shout"}), {})
	a["623"] = {"keys": [[3, Anims.full(b, {"hip": Vector2(0, -48), "lean": 24.0, "hb": Vector2(-10, 50), "hf": Vector2(-30, 26), "sw": 130.0, "stamp": 1.6, "sq": Vector2(1.12, 0.87), "face": "angry"}), "o"], [7, Anims.full(b, {"hip": Vector2(6, -86), "lean": -14.0, "head": -12.0, "ff": Vector2(30, -34), "ffa": 30.0, "fb": Vector2(-20, -6), "fba": 50.0, "hb": Vector2(34, -96), "hf": Vector2(-36, 30), "sw": 120.0, "stamp": 1.6, "face": "shout", "sq": Vector2(0.92, 1.1)}), "i"],
		[20, Anims.full(b, {"hip": Vector2(4, -84), "lean": -8.0, "ff": Vector2(24, -30), "fb": Vector2(-18, -20), "fba": 40.0, "hb": Vector2(30, -88), "hf": Vector2(-36, 26), "sw": 120.0, "stamp": 1.6, "face": "happy"}), "s"], [36, Anims.full(b, Anims.full(air, {"stamp": 0.6})), "s"]]}
	a["throw"] = Anims.attack(mv["throw"], b, {}, {"hb": Vector2(10, 10)}, {"hb": Vector2(86, -10), "hf": Vector2(56, 12), "sw": 90.0, "lean": 16.0, "face": "angry"}, {})
	# Silba con dos dedos y señala al rival
	a["U"] = {"keys": [[6, Anims.full(b, {"hb": Vector2(47, -30), "head": -6.0, "lean": -4.0, "face": "angry"}), "o"], [13, Anims.full(b, {"hb": Vector2(46, -33), "head": -12.0, "lean": -7.0, "sq": Vector2(0.97, 1.04), "face": "angry"}), "s"], [18, Anims.full(b, {"hb": Vector2(84, -18), "lean": 8.0, "face": "shout"}), "o"], [29, b, "s"]]}
	var horn := Anims.full(b, {"hb": Vector2(38, -32), "head": -16.0, "lean": -14.0, "hip": Vector2(0, -82), "prop": "horn", "hf": Vector2(-34, 34), "sw": 100.0, "face": "angry"})
	a["super"] = {"keys": [[5, horn, "o"], [11, Anims.full(horn, {"sq": Vector2(1.08, 0.94), "lean": -8.0}), "i"], [24, Anims.full(horn, {"sq": Vector2(1.02, 0.99)}), "s"], [34, Anims.full(b, {"hb": Vector2(30, -34), "lean": -6.0, "head": -4.0}), "s"], [52, Anims.full(b, {"hb": Vector2(30, -34), "lean": -6.0, "head": -4.0}), "s"], [61, b, "s"]]}
	c.anims = a
