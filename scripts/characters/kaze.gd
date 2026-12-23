class_name Kaze
extends RefCounted
## Sensei Kaze, karateka. Fundamentos puros: anda muy bien, sus patadas llegan lejos y no
## tiene ni un proyectil. "tip" describe el Kime: el mismo golpe, si conecta con la punta,
## pega más y deja más ventaja. Su Único es un parry; si desvía algo de verdad, el siguiente
## golpe sale con Kime a cualquier distancia.

const PETAL := "petal"
const RAFAGA := 5                # frames entre golpe y golpe del Ren-zuki


static func build() -> CharacterData:
	var c := CharacterData.new()
	c.key = "kaze"
	c.display_name = "SENSEI KAZE"
	c.epithet = "La Distancia Perfecta"
	c.hp = 900
	c.walk_f = 5.8
	c.walk_b = 4.9
	# Dashes de fundamentos: arranque instantáneo, frenada seca y un paso atrás desde el que
	# puede contestar o volver a entrar. Los golpes que salen de la carrera se deslizan.
	c.run_start = 16.0
	c.run_speed = 16.0
	c.run_accel = -0.32     # explosivo al salir; si se alarga, se apaga
	c.run_min = 6
	c.skid = 2
	c.slide = 0.85
	c.back_speed = 20.5
	c.back_time = 17
	c.back_free = 9
	c.jump_vy = 20.6
	c.jump_vx = 5.8
	c.airdash_speed = 17.5
	c.meter_gain = 0.75
	c.throw_damage = 105
	c.rig = {
		"element": PETAL, "scale": 0.98, "face": 0.76, "face_y": 6.0, "hurt_w": 60.0, "hurt_h": 208.0, "push_w": 66.0,
		"torso": 62.0, "neck": 36.0, "arm": 70.0, "leg": 84.0, "arm_w": 16.0, "leg_w": 21.0,
		"blade_from": 0.0, "blade_to": 8.0,
		"kicks": ["6M", "5H", "3H", "jM", "jH", "j236", "j214"],
		"palettes": [
			{"skin": Color("cf946e"), "hair": Color("35242a"), "hair_hi": Color("6e4a50"),
			"cloth": Color("ebe4d4"), "cloth_hi": Color("ffffff"), "plate": Color("ebe4d4"),
			"plate_lo": Color("c2b8a8"), "trim": Color("c94f6c"), "glove": Color("cf946e"),
			"boot": Color("cf946e"), "cape": Color("35242a"), "cape_in": Color("1f1519"),
			"steel": Color("2c2629"), "glow": Color("f3a0b8"), "gem": Color("ffe3ea")},
			{"skin": Color("a8704f"), "hair": Color("cfc6c0"), "hair_hi": Color("ffffff"),
			"cloth": Color("3b3a48"), "cloth_hi": Color("5a586c"), "plate": Color("3b3a48"),
			"plate_lo": Color("262531"), "trim": Color("3f9e8c"), "glove": Color("a8704f"),
			"boot": Color("a8704f"), "cape": Color("cfc6c0"), "cape_in": Color("8f8782"),
			"steel": Color("c8a24a"), "glow": Color("8fe0cc"), "gem": Color("e2fff6")},
		],
	}
	_moves(c)
	_anims(c)
	c.command_list = [
		["Suriashi", "Dash adelante o atrás", "Del paso atrás puede salir un golpe u otro dash; los golpes en carrera se deslizan"],
		["Kime", "Golpea justo con la punta","5M, 2M, 6M, 5H y 3H pegan más fuerte con la punta; 236L da más ventaja"],
		["Harai-uke", "U  /  2U", "Único: parry. U desvía altos y medios, 2U los bajos; el siguiente golpe lleva Kime"],
		["Oi-zuki", "236 + L/M/H", "Puñetazo en avance; M y H atraviesan proyectiles, H rebota en la pared"],
		["Ren-zuki", "214 + L/M/H", "L y M, ráfaga de puños; H, un golpe con las dos manos. M y H derriban"],
		["Shoryu", "623 + L/M/H", "Puñetazo ascendente con giro, antiaéreo; H es invencible"],
		["Tobi / Otoshi-geri", "236  /  214 en el aire", "236 cae en diagonal; 214 deja caer el talón desde arriba: es alto y derriba"],
		["Gyaku-zuki / Kakato", "5M  /  6M", "Puñetazo largo y talón que cae desde arriba; la 6M da ventaja aunque la bloqueen"],
		["Barrido / Shuto", "3H  /  6H", "3H derriba; 6H cae con el canto de la mano: es alto y también derriba"],
		["Ippon", "236236 + ataque  (50 de tinta)", "Super: un solo golpe, el definitivo"],
	]
	return c


static func _moves(c: CharacterData) -> void:
	var g_l := ["5L", "2L", "5M", "2M", "6M", "5H", "2H", "3H", "6H"]
	c.add("5L", {"startup": 5, "active": 3, "recovery": 7, "gatling": g_l, "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(15, -180, 112, 58)], "damage": 28, "level": 1, "push": 5.5, "proration": 0.88}})
	c.add("2L", {"startup": 5, "active": 3, "recovery": 8, "gatling": g_l, "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(15, -44, 122, 42)], "damage": 25, "level": 0, "guard": "low", "push": 5.5, "proration": 0.82}})
	c.add("5M", {"startup": 8, "active": 4, "recovery": 17, "gatling": ["2M", "5H", "2H", "3H", "6H"], "special_cancel": true, "sound": "heavy",
		"hit": {"boxes": [Rect2(20, -170, 192, 74)], "damage": 40, "level": 2, "push": 8.0},
		"tip": {"from": 172.0, "hit": {"damage": 60, "level": 4, "push": 6.0, "element": PETAL}}})
	c.add("2M", {"startup": 8, "active": 4, "recovery": 18, "gatling": ["5H", "2H", "3H"], "special_cancel": true, "sound": "slash",
		"hit": {"boxes": [Rect2(15, -46, 188, 44)], "damage": 36, "level": 2, "guard": "low", "push": 7.5},
		"tip": {"from": 166.0, "hit": {"damage": 53, "level": 4, "push": 5.0, "element": PETAL}}})
	# Lenta, pero deja +4 si la bloquean (+6 con Kime)
	c.add("6M", {"startup": 24, "active": 4, "recovery": 12, "gatling": ["5H", "3H"], "special_cancel": true, "sound": "heavy", "motion": {11: Vector2(9, 0)},
		"hit": {"boxes": [Rect2(5, -260, 190, 255)], "damage": 60, "level": 4, "push": 9.0},
		"tip": {"from": 156.0, "hit": {"damage": 88, "level": 5, "push": 7.0, "element": PETAL}}})
	c.add("5H", {"startup": 13, "active": 4, "recovery": 25, "gatling": ["3H"], "special_cancel": true, "sound": "huge",
		"hit": {"boxes": [Rect2(10, -240, 214, 130)], "damage": 60, "level": 4, "push": 10.0, "air_launch": Vector2(5, -9)},
		"tip": {"from": 184.0, "hit": {"damage": 84, "level": 5, "launch": Vector2(9, -11), "untech_bonus": 10, "element": PETAL}}})
	c.add("3H", {"startup": 13, "active": 4, "recovery": 26, "special_cancel": true, "sound": "slash",
		"hit": {"boxes": [Rect2(10, -48, 224, 46)], "damage": 60, "level": 4, "guard": "low", "push": 8.0, "launch": Vector2(3, -8)},
		"tip": {"from": 188.0, "hit": {"damage": 80, "level": 5, "knockdown": true, "element": PETAL}}})
	c.add("2H", {"startup": 9, "active": 6, "recovery": 23, "special_cancel": true, "jump_cancel": true, "sound": "heavy", "invuln": [5, 14, "air"],
		"hit": {"boxes": [Rect2(-10, -325, 130, 290)], "damage": 74, "level": 4, "launch": Vector2(1.5, -19), "untech_bonus": 9}})
	c.add("6H", {"startup": 21, "active": 4, "recovery": 17, "sound": "huge", "motion": {8: Vector2(8, 0)},
		"hit": {"boxes": [Rect2(5, -260, 168, 235)], "damage": 78, "level": 4, "guard": "high", "launch": Vector2(2, 8), "knockdown": true}})
	c.add("jL", {"startup": 5, "active": 5, "recovery": 9, "air": true, "gatling": ["jL", "jM", "jH"], "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(5, -165, 104, 85)], "damage": 28, "level": 1, "guard": "high", "air_launch": Vector2(3, -9)}})
	c.add("jM", {"startup": 8, "active": 6, "recovery": 12, "air": true, "gatling": ["jH"], "special_cancel": true, "jump_cancel": true, "sound": "slash",
		"hit": {"boxes": [Rect2(0, -140, 165, 90)], "damage": 48, "level": 2, "guard": "high", "air_launch": Vector2(3, -10)}})
	c.add("jH", {"startup": 10, "active": 7, "recovery": 17, "air": true, "special_cancel": true, "sound": "huge", "landing": 6,
		"hit": {"boxes": [Rect2(-20, -170, 200, 175)], "damage": 80, "level": 4, "guard": "high", "air_launch": Vector2(5, 8), "ground_bounce": true}})

	# Oi-zuki: el paso adelante con el puño por delante
	c.add("236L", {"kind": "special", "startup": 13, "active": 4, "recovery": 18, "super_cancel": true, "sound": "heavy", "motion": {7: Vector2(15, 0)}, "friction": 0.9, "stop_on_contact": true,
		"hit": {"boxes": [Rect2(5, -195, 168, 90)], "damage": 66, "level": 4, "push": 11.0, "chip": 0.12, "element": PETAL},
		"tip": {"from": 150.0, "hit": {"hit_bonus": 5}}})
	c.add("236M", {"kind": "special", "startup": 17, "active": 5, "recovery": 21, "super_cancel": true, "sound": "heavy", "motion": {8: Vector2(20, 0)}, "friction": 0.92, "stop_on_contact": true, "pierce": [4, 21],
		"hit": {"boxes": [Rect2(5, -195, 176, 92)], "damage": 70, "level": 5, "push": 11.0, "chip": 0.13, "element": PETAL, "air_launch": Vector2(8, -10)}})
	c.add("236H", {"kind": "special", "startup": 22, "active": 5, "recovery": 27, "super_cancel": true, "sound": "huge", "motion": {10: Vector2(26, 0)}, "friction": 0.93, "stop_on_contact": true, "pierce": [4, 26],
		"hit": {"boxes": [Rect2(5, -200, 186, 100)], "damage": 88, "level": 5, "push": 13.0, "chip": 0.15, "element": PETAL, "launch": Vector2(16, -10), "wall_bounce": true, "wall_pop": Vector2(2.5, -20), "untech_bonus": 14}})
	# Ren-zuki: ráfaga de puños (uno cada RAFAGA frames) (L deja de pie, M derriba)
	for t: Array in [["L", 11, 3, 8.0, 46, 19, {}], ["M", 14, 4, 12.0, 56, 20, {"launch": Vector2(9, -10), "knockdown": true}]]:
		var hits: Array = []
		var steps := {t[1] - 5: Vector2(t[3], 0)}
		for i: int in t[2]:
			var from: int = t[1] + i * RAFAGA
			if i > 0: steps[from - 1] = Vector2(5, 0)
			if i < t[2] - 1:
				hits.append({"from": from, "to": from + 2, "boxes": [Rect2(5, -190, 150, 115)], "damage": 14, "level": 1, "push": 3.0, "chip": 0.1, "element": PETAL, "air_launch": Vector2(3, -7)})
			else:
				var end := {"from": from, "to": from + 3, "boxes": [Rect2(5, -195, 172, 120)], "damage": t[4], "level": 4, "push": 11.0, "chip": 0.13, "element": PETAL, "untech_bonus": 5}
				end.merge(t[6])
				hits.append(end)
		c.add("214" + t[0], {"kind": "special", "startup": t[1], "active": (t[2] - 1) * RAFAGA + 4, "recovery": t[5], "super_cancel": true, "sound": "light", "motion": steps, "hits": hits})
	# Morote-zuki: las dos manos a la vez, un solo golpe
	c.add("214H", {"kind": "special", "startup": 18, "active": 4, "recovery": 24, "super_cancel": true, "sound": "huge", "motion": {11: Vector2(17, 0)}, "friction": 0.88, "stop_on_contact": true,
		"hit": {"boxes": [Rect2(5, -195, 190, 125)], "damage": 100, "level": 5, "push": 13.0, "chip": 0.15, "element": PETAL, "launch": Vector2(12, -10), "knockdown": true}})
	for t: Array in [["L", 5, 22, Vector2(3, -13), 66, "air"], ["M", 6, 27, Vector2(5, -17), 84, "air"], ["H", 6, 34, Vector2(6, -20), 106, "all"]]:
		c.add("623" + t[0], {"kind": "special", "anim": "623", "startup": t[1], "active": 9, "recovery": t[2], "super_cancel": true, "sound": "huge", "landing": 11,
			"invuln": [1, t[1] + 5, t[5]], "motion": {t[1]: t[3]},
			"hit": {"boxes": [Rect2(-15, -235, 140, 215)], "damage": t[4], "level": 4, "push": 8.0, "chip": 0.13, "element": PETAL, "launch": Vector2(4, -16)}})
	c.add("j236", {"kind": "special", "startup": 11, "active": 24, "recovery": 8, "air": true, "landing": 11, "float_until": 10, "super_cancel": true, "sound": "slash",
		"motion": {1: Vector2(-1, -4), 11: Vector2(17, 11)},
		"hit": {"boxes": [Rect2(-10, -110, 140, 105)], "damage": 76, "level": 4, "guard": "high", "push": 9.0, "chip": 0.13, "element": PETAL, "air_launch": Vector2(7, -9)}})

	# Otoshi-geri: sube la pierna en el aire y deja caer el talón con todo el peso; alto y derriba
	c.add("j214", {"kind": "special", "startup": 15, "active": 9, "recovery": 34, "air": true, "landing": 14, "float_until": 16, "super_cancel": true, "sound": "huge",
		"motion": {1: Vector2(4, -4), 14: Vector2(6, 10)},
		"hit": {"boxes": [Rect2(-5, -200, 180, 200)], "damage": 80, "level": 4, "guard": "high", "push": 9.0, "chip": 0.13, "element": PETAL, "launch": Vector2(3, 9), "knockdown": true, "air_launch": Vector2(4, 13), "ground_bounce": true}})
	c.add("throw", {"kind": "throw", "startup": 4, "active": 2, "recovery": 26, "sound": "light"})
	# Harai-uke: parry corto y a tiempo; "riposte" lo premia con Kime. Los agarres lo vencen.
	# De pie desvía todo menos los bajos; agachada, solo los bajos.
	for t: Array in [["U", ["mid", "high", "none"]], ["2U", ["low"]]]:
		c.add(t[0], {"kind": "unique", "startup": 2, "active": 10, "recovery": 18, "from_normals": true, "parry": [2, 11], "parry_guard": t[1], "riposte": true, "sound": "sway"})
	c.add("super", {"kind": "super", "cost": 50, "startup": 9, "active": 6, "recovery": 40, "flash": 4, "invuln": [1, 14, "all"], "pierce": [1, 20], "sound": "kiai", "motion": {6: Vector2(28, 0)}, "friction": 0.9, "stop_on_contact": true,
		"hit": {"boxes": [Rect2(0, -230, 260, 225)], "damage": 195, "level": 5, "push": 18.0, "chip": 0.2, "element": PETAL, "launch": Vector2(15, -13), "knockdown": true}})


static func _anims(c: CharacterData) -> void:
	# Guardia de kumite: de perfil, peso repartido y manos por delante
	var b := {"hip": Vector2(-2, -72), "lean": 4.0, "head": 0.0, "hoff": Vector2.ZERO,
		"ff": Vector2(44, 0), "fb": Vector2(-44, 0), "ffa": 0.0, "fba": 0.0,
		"hf": Vector2(24, 26), "hb": Vector2(54, 2), "sw": 0.0, "sl": 1.0, "grip": 0.0,
		"rot": 0.0, "sq": Vector2.ONE, "face": "calm",
		"chop": 0.0,      # 1 = la mano de delante, abierta y de canto; 2 = las dos
		"rear": 0.0}      # 1 = patea con la pierna de atrás (la derecha): la estela sale de ese pie
	var a := Anims.common(b, {
		"run": {"hf": Vector2(-34, 30), "hb": Vector2(44, 10)},
		"crouch": {"hip": Vector2(-4, -44), "hf": Vector2(22, 26), "hb": Vector2(50, 6), "ff": Vector2(46, 0), "fb": Vector2(-44, 0)},
		"jump_up": {"hf": Vector2(18, 20), "hb": Vector2(34, 6)}, "jump_fall": {"hf": Vector2(26, -6), "hb": Vector2(-40, -10)},
		"airdash_f": {"hf": Vector2(-20, 34), "hb": Vector2(-40, 30)}, "airdash_b": {"hf": Vector2(26, 6), "hb": Vector2(44, -8)},
		"block": {"hf": Vector2(38, -16), "hb": Vector2(42, 10)},
		"hurt": {"hf": Vector2(-16, 40)}, "air_hurt": {"hf": Vector2(20, -40)},
		"down": {"hf": Vector2(24, 26)}, "wakeup": {"hf": Vector2(30, 36)}, "grab": {"hf": Vector2(-26, 30)},
		"win": {}, "intro": {"hf": Vector2(20, 46), "hb": Vector2(26, 46), "lean": 0.0, "hip": Vector2(0, -84), "ff": Vector2(16, 0), "fb": Vector2(-16, 0)},
	})
	# Suriashi: los pies se deslizan, no se levantan
	for id: String in ["walk_f", "walk_b"]:
		var s := 1.0 if id == "walk_f" else -1.0
		var near := Anims.full(b, {"ff": Vector2(28, 0), "fb": Vector2(-26, 0), "hip": Vector2(0, -78)})
		var wide := Anims.full(b, {"ff": Vector2(56, -3), "fb": Vector2(-50, 0), "hip": Vector2(2 * s, -69)})
		a[id] = {"loop": 22, "keys": [[0, near, "s"], [11, wide, "s"], [22, near, "s"]]}
	# Dashes: no corre, se desliza a ras de suelo en una zancada larga
	var lunge := Anims.full(b, {"hip": Vector2(10, -56), "lean": 24.0, "head": -10.0, "ff": Vector2(74, -2), "ffa": -6.0, "fb": Vector2(-70, -6), "fba": 34.0, "hf": Vector2(-26, 24), "hb": Vector2(66, -4), "face": "angry", "sq": Vector2(1.08, 0.94)})
	var glide := Anims.full(lunge, {"hip": Vector2(12, -60), "ff": Vector2(66, -5), "fb": Vector2(-62, -3), "sq": Vector2(1.04, 0.97)})
	a.run = {"loop": 16, "keys": [[0, lunge, "s"], [8, glide, "s"], [16, lunge, "s"]]}
	a.skid = {"keys": [[1, Anims.full(b, {"hip": Vector2(-4, -62), "lean": -6.0, "ff": Vector2(58, 0), "ffa": -10.0, "fb": Vector2(-44, 0)}), "h"], [8, b, "s"]]}
	a.backdash = {"keys": [[2, Anims.full(b, {"hip": Vector2(-14, -62), "lean": -20.0, "head": 12.0, "ff": Vector2(56, -8), "ffa": -20.0, "fb": Vector2(-50, -4), "hf": Vector2(18, 20), "hb": Vector2(60, -6), "sq": Vector2(1.06, 0.95)}), "o"], [11, Anims.full(b, {"hip": Vector2(-8, -60), "lean": -8.0, "ff": Vector2(50, 0), "fb": Vector2(-50, 0)}), "s"], [17, b, "s"]]}
	var mv := c.moves
	var cr := {"hip": Vector2(-4, -44), "lean": 14.0, "ff": Vector2(46, 0), "fb": Vector2(-44, 0), "hf": Vector2(22, 26), "hb": Vector2(50, 6)}
	var air := {"hf": Vector2(26, -6), "hb": Vector2(-40, -10), "ff": Vector2(22, -16), "fb": Vector2(-22, -26), "ffa": 20.0, "fba": 34.0}
	a["5L"] = Anims.attack(mv["5L"], b, {}, {"hb": Vector2(20, 16)}, {"lean": 14.0, "hip": Vector2(8, -72), "hb": Vector2(98, -2), "hf": Vector2(2, 34), "face": "angry"}, {"hb": Vector2(80, 6)})
	a["2L"] = Anims.attack(mv["2L"], b, cr, {"hip": Vector2(-10, -48), "ff": Vector2(24, -22)}, {"hip": Vector2(-14, -48), "lean": -8.0, "ff": Vector2(112, -10), "ffa": -30.0, "fb": Vector2(-34, 0), "face": "angry"}, {})
	# Gyaku-zuki: el puño espera en la cadera y sale recto con el giro del cuerpo; el otro vuelve atrás
	a["5M"] = Anims.attack(mv["5M"], b, {}, {"hip": Vector2(-10, -68), "lean": -6.0, "head": 4.0, "ff": Vector2(50, 0), "fb": Vector2(-50, 0), "hf": Vector2(-32, 38), "hb": Vector2(70, -8), "face": "angry", "sq": Vector2(1.03, 0.97)},
		{"hip": Vector2(26, -68), "lean": 20.0, "head": -8.0, "ff": Vector2(76, 0), "fb": Vector2(-58, 0), "fba": 14.0, "hf": Vector2(138, 2), "hb": Vector2(-30, 34), "face": "shout", "sq": Vector2(1.06, 0.97)}, {"hip": Vector2(18, -69), "lean": 14.0, "hf": Vector2(92, 8), "hb": Vector2(-12, 28)},
			{"hip": Vector2(10, -69), "lean": 10.0, "ff": Vector2(66, 0), "fb": Vector2(-54, 0), "hf": Vector2(40, 16), "hb": Vector2(20, 14), "face": "shout"})
	# Haishu-uchi: agachada, recoge la mano atrás y el revés siega las piernas
	var coil := Anims.full(b, {"hip": Vector2(-12, -44), "lean": 14.0, "ff": Vector2(44, 0), "fb": Vector2(-46, 0), "hf": Vector2(-44, 36), "hb": Vector2(50, 12), "chop": 1.0, "face": "angry", "sq": Vector2(1.03, 0.97)})
	var back_hand := Anims.full(b, {"hip": Vector2(16, -42), "lean": 24.0, "head": -10.0, "ff": Vector2(72, 0), "fb": Vector2(-64, 0), "hf": Vector2(110, 58), "hb": Vector2(-62, 4), "chop": 1.0, "face": "shout", "sq": Vector2(1.07, 0.95)})
	a["2M"] = {"keys": [[3, coil, "o"], [5, coil, "s"], [7, Anims.full(back_hand, {"hip": Vector2(4, -43), "hf": Vector2(20, 66), "hb": Vector2(-10, 20), "sq": Vector2.ONE}), "i"], [8, back_hand, "o"],
		[13, Anims.full(back_hand, {"hf": Vector2(96, 40), "lean": 20.0}), "s"], [29, Anims.full(b, cr), "s"]]}
	# Kakato-otoshi: el talón sube hasta arriba y cae a plomo
	a["6M"] = Anims.attack(mv["6M"], b, {}, {"hip": Vector2(4, -88), "lean": -22.0, "ff": Vector2(60, -218), "ffa": -84.0, "fb": Vector2(-6, 0), "hf": Vector2(-20, 24), "hb": Vector2(-30, 30), "face": "angry"},
		{"hip": Vector2(26, -76), "lean": 12.0, "ff": Vector2(146, -22), "ffa": 8.0, "fb": Vector2(-14, 0), "hf": Vector2(-20, 34), "hb": Vector2(20, 20), "face": "shout", "sq": Vector2(1.08, 0.94)}, {"ff": Vector2(122, 0), "ffa": 0.0},
		{"hip": Vector2(16, -86), "lean": -10.0, "ff": Vector2(132, -158), "ffa": -46.0, "face": "shout"})
	# Mawashi-geri: la pierna derecha sale de atrás y barre de lado a la altura de la cabeza
	var kick := Anims.full(b, {"rear": 1.0, "ff": Vector2(8, 0), "face": "angry"})
	var wind_up := Anims.full(kick, {"hip": Vector2(-2, -76), "lean": 10.0, "fb": Vector2(-64, -34), "fba": 50.0, "hf": Vector2(40, 2), "hb": Vector2(48, 10)})
	var round_ := Anims.full(kick, {"hip": Vector2(26, -90), "lean": -32.0, "head": 22.0, "fb": Vector2(186, -194), "fba": -8.0, "hf": Vector2(-46, 18), "hb": Vector2(30, 14), "face": "shout", "sq": Vector2(1.05, 0.98)})
	a["5H"] = {"keys": [[6, wind_up, "o"], [10, Anims.full(wind_up, {"hip": Vector2(0, -78), "lean": 8.0, "fb": Vector2(-60, -52), "fba": 58.0}), "s"],
		[12, Anims.full(round_, {"hip": Vector2(14, -86), "lean": -10.0, "head": 8.0, "fb": Vector2(104, -110), "fba": 14.0, "sq": Vector2(0.84, 1.02)}), "i"], [13, round_, "i"], [18, round_, "s"],
		[27, Anims.full(kick, {"hip": Vector2(12, -80), "lean": -6.0, "fb": Vector2(74, -40), "fba": 20.0, "hf": Vector2(-10, 26), "hb": Vector2(38, 14)}), "o"], [mv["5H"].total(), b, "s"]]}
	a["3H"] = Anims.attack(mv["3H"], b, {}, {"hip": Vector2(-8, -46), "lean": 20.0, "ff": Vector2(-46, -12), "ffa": 20.0, "fb": Vector2(-6, 0), "hb": Vector2(34, 44), "face": "angry"},
		{"hip": Vector2(-4, -36), "lean": -26.0, "head": 16.0, "ff": Vector2(178, -8), "ffa": -8.0, "fb": Vector2(-22, 0), "hf": Vector2(-34, 40), "hb": Vector2(-20, 44), "face": "shout"}, {"ff": Vector2(90, -6)})
	a["2H"] = Anims.attack(mv["2H"], b, {}, {"hip": Vector2(-6, -48), "lean": 24.0, "hf": Vector2(10, 54), "hb": Vector2(30, 20), "face": "angry", "sq": Vector2(1.1, 0.9)},
		{"hip": Vector2(8, -86), "lean": -6.0, "head": -12.0, "hf": Vector2(36, -104), "hb": Vector2(-14, 30), "ff": Vector2(34, 0), "fb": Vector2(-28, 0), "face": "shout", "sq": Vector2(0.92, 1.1)}, {"hf": Vector2(20, -92)})
	# Shuto-uchi: la mano abierta sube por encima de la cabeza y cae de canto con todo el peso
	a["6H"] = Anims.attack(mv["6H"], b, {}, {"hip": Vector2(-4, -86), "lean": -16.0, "head": 8.0, "ff": Vector2(40, 0), "fb": Vector2(-42, 0), "hf": Vector2(-16, -98), "hb": Vector2(62, -6), "chop": 1.0, "face": "angry", "sq": Vector2(0.96, 1.05)},
		{"hip": Vector2(24, -58), "lean": 26.0, "head": -10.0, "ff": Vector2(82, 0), "fb": Vector2(-58, 0), "hf": Vector2(88, 26), "hb": Vector2(-24, 38), "chop": 1.0, "face": "shout", "sq": Vector2(1.09, 0.93)}, {"hf": Vector2(76, 46)},
		{"lean": 8.0, "hip": Vector2(12, -76), "ff": Vector2(68, -6), "hf": Vector2(66, -72), "hb": Vector2(20, 16), "face": "shout"})
	a["jL"] = Anims.attack(mv["jL"], b, air, {"hb": Vector2(-10, 0)}, {"lean": 18.0, "hb": Vector2(88, 18), "ff": Vector2(16, -30), "fb": Vector2(-20, -26), "face": "angry"}, {})
	a["jM"] = Anims.attack(mv["jM"], b, air, {"ff": Vector2(30, -70), "fb": Vector2(-10, -40)}, {"lean": -16.0, "ff": Vector2(134, -72), "ffa": -40.0, "fb": Vector2(-8, -52), "fba": 40.0, "hf": Vector2(-10, 20), "hb": Vector2(30, 10), "face": "angry"}, {})
	a["jH"] = Anims.attack(mv["jH"], b, air, {"ff": Vector2(-30, -84), "ffa": 60.0, "fb": Vector2(-10, -40), "lean": 10.0, "face": "angry"}, {"lean": -14.0, "ff": Vector2(146, -30), "ffa": 0.0, "fb": Vector2(-14, -56), "fba": 50.0, "hf": Vector2(-34, 10), "hb": Vector2(24, 20), "face": "shout"}, {"ff": Vector2(110, 6), "ffa": 30.0})
	for k: String in ["L", "M", "H"]:
		a["236" + k] = Anims.attack(mv["236" + k], b, {}, {"lean": -8.0, "hip": Vector2(-10, -70), "hf": Vector2(-34, 34), "hb": Vector2(64, 0), "face": "angry"},
			{"lean": 26.0, "hip": Vector2(26, -60), "ff": Vector2(84, 0), "fb": Vector2(-66, 0), "hf": Vector2(112, -10), "hb": Vector2(-22, 40), "face": "shout", "sq": Vector2(1.1, 0.95)}, {"hf": Vector2(98, 0)})
	# Ren-zuki: plantada, un puño entra mientras el otro vuelve a la cadera; el último, con todo el cuerpo
	var base := {"hip": Vector2(12, -62), "ff": Vector2(66, 0), "fb": Vector2(-56, 0), "face": "shout"}
	var jab_f := Anims.full(Anims.full(b, base), {"lean": 20.0, "hf": Vector2(108, -22), "hb": Vector2(-8, 34)})
	var jab_b := Anims.full(Anims.full(b, base), {"lean": 12.0, "hf": Vector2(-20, 32), "hb": Vector2(112, 0)})
	var palms := Anims.full(b, {"hip": Vector2(26, -56), "lean": 28.0, "head": -10.0, "ff": Vector2(88, 0), "fb": Vector2(-70, 0), "hf": Vector2(108, -30), "hb": Vector2(110, 12), "chop": 2.0, "face": "shout", "sq": Vector2(1.09, 0.95)})
	var gather := Anims.full(b, {"hip": Vector2(-16, -58), "lean": -10.0, "head": 6.0, "ff": Vector2(48, 0), "fb": Vector2(-54, 0), "hf": Vector2(-30, 22), "hb": Vector2(-20, 34), "chop": 1.0, "face": "angry", "sq": Vector2(1.05, 0.95)})
	a["214H"] = {"keys": [[8, gather, "o"], [16, Anims.full(gather, {"hip": Vector2(-20, -54), "lean": -14.0}), "s"], [18, palms, "i"], [29, palms, "s"], [mv["214H"].total(), b, "s"]]}
	for k: String in ["L", "M"]:
		var m: Move = mv["214" + k]
		var deep := {"hip": Vector2(26, -56), "lean": 28.0, "head": -10.0, "ff": Vector2(88, 0), "fb": Vector2(-70, 0), "sq": Vector2(1.09, 0.95)}
		var fin := Anims.full(jab_f if m.hits.size() % 2 == 1 else jab_b, deep)
		var last: int = m.hits[-1].from
		var keys: Array = [[m.startup - 4, Anims.full(b, {"hip": Vector2(-8, -64), "lean": -4.0, "hf": Vector2(-24, 32), "hb": Vector2(-14, 36), "face": "angry"}), "o"]]
		for i in m.hits.size() - 1:
			keys.append([m.hits[i].from, jab_f if i % 2 == 0 else jab_b, "i"])
			keys.append([m.hits[i].from + 1, jab_f if i % 2 == 0 else jab_b, "s"])
		keys.append([last - 2, Anims.full(b, {"hip": Vector2(0, -60), "lean": -6.0, "hf": Vector2(-20, 24), "hb": Vector2(-12, 36), "face": "angry"}), "o"])
		keys.append_array([[last, fin, "i"], [last + 9, fin, "s"], [m.total(), b, "s"]])
		a["214" + k] = {"keys": keys}
	# Shoryu: el puño sale del suelo, sube con la rodilla y todo el cuerpo da una vuelta (sq.x pasa por negativo)
	var rise := Anims.full(b, {"hip": Vector2(8, -92), "lean": -6.0, "head": -14.0, "ff": Vector2(36, -62), "ffa": 46.0, "fb": Vector2(-16, -2), "fba": 62.0, "hf": Vector2(26, -106), "hb": Vector2(-22, 34), "face": "shout", "sq": Vector2(0.9, 1.13)})
	a["623"] = {"keys": [[3, Anims.full(b, {"hip": Vector2(0, -46), "lean": 30.0, "sq": Vector2(1.12, 0.86), "hf": Vector2(0, 58), "hb": Vector2(34, 4), "face": "angry"}), "o"],
		# De perfil a perfil en un solo frame ("h"): nunca se ve plana como un papel
		[6, rise, "i"], [8, rise, "s"], [10, Anims.full(rise, {"sq": Vector2(0.55, 1.12)}), "i"], [11, Anims.full(rise, {"sq": Vector2(-0.55, 1.12)}), "h"], [13, Anims.full(rise, {"sq": Vector2(-0.92, 1.1)}), "o"],
		[15, Anims.full(rise, {"sq": Vector2(-0.55, 1.1)}), "i"], [16, Anims.full(rise, {"sq": Vector2(0.55, 1.1)}), "h"], [18, Anims.full(rise, {"sq": Vector2(0.94, 1.07)}), "o"],
		[25, Anims.full(rise, {"hf": Vector2(30, -92), "ff": Vector2(32, -44), "sq": Vector2.ONE}), "s"], [36, Anims.full(b, air), "s"]]}
	a["j236"] = {"keys": [[7, Anims.full(b, {"rot": -10.0, "ff": Vector2(20, -64), "fb": Vector2(-6, -60), "hf": Vector2(20, 24), "hb": Vector2(10, 20)}), "o"],
		[11, Anims.full(b, {"rot": 14.0, "lean": -30.0, "head": 18.0, "ff": Vector2(126, -56), "ffa": -30.0, "fb": Vector2(-10, -72), "fba": 60.0, "hf": Vector2(-36, 6), "hb": Vector2(-20, 30), "face": "shout"}), "i"], [42, Anims.full(b, {"rot": 14.0, "lean": -30.0, "head": 18.0, "ff": Vector2(126, -56), "ffa": -30.0, "fb": Vector2(-10, -72), "fba": 60.0, "hf": Vector2(-36, 6), "hb": Vector2(-20, 30), "face": "shout"}), "s"]]}
	# Otoshi-geri: la pierna estirada pasa por encima de la cabeza y el talón cae a plomo
	a["j214"] = Anims.attack(mv["j214"], b, air, {"hip": Vector2(0, -98), "lean": -24.0, "head": 8.0, "ff": Vector2(50, -232), "ffa": -84.0, "fb": Vector2(-12, -48), "fba": 40.0, "hf": Vector2(-28, 18), "hb": Vector2(-34, 24), "face": "angry", "sq": Vector2(0.96, 1.06)},
		{"hip": Vector2(16, -98), "lean": 20.0, "head": -10.0, "ff": Vector2(138, -34), "ffa": 10.0, "fb": Vector2(-24, -62), "fba": 56.0, "hf": Vector2(-34, 20), "hb": Vector2(18, 16), "face": "shout", "sq": Vector2(1.07, 0.95)}, {"ff": Vector2(112, -10), "ffa": 16.0},
		{"hip": Vector2(10, -98), "lean": -6.0, "ff": Vector2(136, -164), "ffa": -44.0, "face": "shout"})
	a["throw"] = Anims.attack(mv["throw"], b, {}, {"hb": Vector2(10, 10)}, {"hb": Vector2(92, -10), "hf": Vector2(70, 6), "lean": 20.0, "hip": Vector2(12, -70), "face": "angry"}, {})
	# Harai-uke: planta los pies y la mano abierta aparta lo que venga; el otro puño espera en la cadera
	var uke := Anims.full(b, {"lean": -8.0, "head": 4.0, "hip": Vector2(-8, -62), "ff": Vector2(54, 0), "fb": Vector2(-52, 0), "hf": Vector2(60, -34), "hb": Vector2(-16, 36), "chop": 1.0, "face": "calm"})
	a["U"] = {"keys": [[2, uke, "o"], [11, Anims.full(uke, {"hf": Vector2(66, -4), "lean": -2.0}), "s"], [17, Anims.full(uke, {"hf": Vector2(56, 26), "lean": 4.0}), "s"], [29, b, "s"]]}
	# Gedan-uke: lo mismo agachada, con la mano abierta barriendo a la altura de los tobillos
	var low := Anims.full(b, cr)
	var gedan := Anims.full(low, {"lean": 22.0, "head": -10.0, "hip": Vector2(-6, -42), "ff": Vector2(56, 0), "fb": Vector2(-50, 0), "hf": Vector2(56, 48), "hb": Vector2(-18, 30), "chop": 1.0, "face": "calm"})
	a["2U"] = {"keys": [[2, gedan, "o"], [11, Anims.full(gedan, {"hf": Vector2(70, 36), "lean": 26.0}), "s"], [17, Anims.full(gedan, {"hf": Vector2(48, 20), "lean": 18.0}), "s"], [29, low, "s"]]}
	var fist := Anims.full(b, {"lean": 30.0, "hip": Vector2(34, -56), "ff": Vector2(96, 0), "fb": Vector2(-76, 0), "hf": Vector2(124, -10), "hb": Vector2(-24, 38), "face": "shout", "sq": Vector2(1.14, 0.93)})
	a["super"] = {"keys": [[4, Anims.full(b, {"lean": -12.0, "hip": Vector2(-14, -64), "hf": Vector2(-38, 30), "hb": Vector2(62, -4), "ff": Vector2(50, 0), "fb": Vector2(-52, 0), "face": "calm"}), "o"], [7, Anims.full(b, {"lean": -14.0, "hip": Vector2(-16, -62), "hf": Vector2(-42, 28), "hb": Vector2(62, -4), "face": "angry"}), "s"],
		[9, fist, "i"], [36, fist, "s"], [54, b, "s"]]}
	c.anims = a
