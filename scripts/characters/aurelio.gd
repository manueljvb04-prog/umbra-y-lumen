class_name Aurelio
extends RefCounted
## Sir Aurelio, el espadachín noble. Shoto equilibrado con ataques de luz:
## buen proyectil, antiaéreo invencible y presión honesta.

const LIGHT := "light"


static func build() -> CharacterData:
	var c := CharacterData.new()
	c.key = "aurelio"
	c.display_name = "SIR AURELIO"
	c.epithet = "El Espadachín del Alba"
	c.rig = {
		"element": LIGHT, "scale": 1.0, "hurt_w": 66.0, "hurt_h": 212.0, "push_w": 70.0,
		"torso": 68.0, "neck": 40.0, "arm": 74.0, "leg": 72.0, "arm_w": 15.0, "leg_w": 19.0,
		"blade_from": 14.0, "blade_to": 128.0,
		"palettes": [
			{"skin": Color("e6c9a0"), "hair": Color("b98528"), "hair_hi": Color("e0b04a"),
			"cloth": Color("22304d"), "cloth_hi": Color("3b4f78"), "plate": Color("d9cfb4"),
			"plate_lo": Color("a3987c"), "trim": Color("b8862f"), "glove": Color("e9e0c8"),
			"boot": Color("4a2e22"), "cape": Color("7a2230"), "cape_in": Color("4b1420"),
			"steel": Color("d6d8c8"), "glow": Color("ffe39a"), "gem": Color("3f7fa8")},
			{"skin": Color("dcb98f"), "hair": Color("54443c"), "hair_hi": Color("7c6557"),
			"cloth": Color("234035"), "cloth_hi": Color("3a6350"), "plate": Color("b9a27c"),
			"plate_lo": Color("84704f"), "trim": Color("8d9aa0"), "glove": Color("d8cdb2"),
			"boot": Color("2c2320"), "cape": Color("23304f"), "cape_in": Color("141c30"),
			"steel": Color("cfd6d4"), "glow": Color("d9f0b8"), "gem": Color("a83f3f")},
		],
	}
	_moves(c)
	_anims(c)
	c.command_list = [
		["Lumen", "236 + L/M/H  (también en el aire)", "Sol proyectil; el botón decide la velocidad"],
		["Alba Ascendente", "623 + L/M/H", "Antiaéreo invencible, muy castigable"],
		["Paso Solar", "214 + L/M/H", "Estocada que avanza; M derriba y H rebota en la pared"],
		["Égida del Alba", "U  (también en el aire)", "Único: desvía golpes y proyectiles; los agarres la vencen"],
		["Aguijón", "4M", "Estocada larguísima con el brazo estirado"],
		["Juicio del Alba", "236236 + ataque  (50 de tinta)", "Super: rayo de luz a toda pantalla"],
		["Tajo de Guardia", "6H", "Golpe alto: hay que bloquear de pie"],
		["Tajo Ascendente", "2H", "Lanza al rival; vence a los saltos"],
	]
	return c


static func _moves(c: CharacterData) -> void:
	var g_l := ["5L", "2L", "5M", "4M", "2M", "5H", "2H", "6H"]
	c.add("5L", {"startup": 5, "active": 3, "recovery": 8, "gatling": g_l, "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(15, -172, 100, 44)], "damage": 28, "level": 0, "push": 7.0, "proration": 0.85}})
	c.add("2L", {"startup": 6, "active": 3, "recovery": 9, "gatling": g_l, "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(15, -40, 100, 38)], "damage": 24, "level": 0, "guard": "low", "push": 7.0, "proration": 0.8}})
	c.add("5M", {"startup": 7, "active": 4, "recovery": 13, "gatling": ["2M", "5H", "2H", "6H"], "special_cancel": true, "jump_cancel": true,
		"hit": {"boxes": [Rect2(15, -190, 195, 80)], "damage": 48, "level": 2, "push": 9.0}})
	# Estocada con el brazo de goma estirado: el golpe normal más largo de Aurelio.
	c.add("4M", {"startup": 9, "active": 3, "recovery": 18, "gatling": ["2M", "5H"], "special_cancel": true,
		"hit": {"boxes": [Rect2(20, -172, 300, 44)], "damage": 46, "level": 2, "push": 10.0}})
	c.add("2M", {"startup": 9, "active": 4, "recovery": 14, "gatling": ["5H", "2H"], "special_cancel": true,
		"hit": {"boxes": [Rect2(15, -62, 200, 58)], "damage": 44, "level": 2, "guard": "low", "push": 9.0}})
	c.add("5H", {"startup": 11, "active": 5, "recovery": 18, "special_cancel": true, "sound": "heavy",
		"hit": {"boxes": [Rect2(10, -240, 215, 200)], "damage": 76, "level": 4, "push": 12.0, "air_launch": Vector2(7, -9)}})
	c.add("2H", {"startup": 10, "active": 6, "recovery": 22, "special_cancel": true, "jump_cancel": true, "sound": "heavy",
		"invuln": [5, 15, "air"],
		"hit": {"boxes": [Rect2(-5, -345, 135, 305)], "damage": 64, "level": 3, "launch": Vector2(3, -20), "untech_bonus": 10}})
	c.add("6H", {"startup": 22, "active": 4, "recovery": 18, "sound": "heavy", "special_cancel": false,
		"motion": {8: Vector2(7, 0)},
		"hit": {"boxes": [Rect2(10, -245, 195, 235)], "damage": 60, "level": 4, "guard": "high", "push": 8.0}})
	c.add("jL", {"startup": 5, "active": 5, "recovery": 8, "air": true, "gatling": ["jL", "jM", "jH"], "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(10, -155, 95, 65)], "damage": 26, "level": 0, "guard": "high", "air_launch": Vector2(4, -9)}})
	c.add("jM", {"startup": 8, "active": 5, "recovery": 12, "air": true, "gatling": ["jH"], "special_cancel": true, "jump_cancel": true,
		"hit": {"boxes": [Rect2(5, -170, 200, 90)], "damage": 44, "level": 2, "guard": "high", "air_launch": Vector2(4, -11)}})
	c.add("jH", {"startup": 10, "active": 5, "recovery": 18, "air": true, "special_cancel": true, "sound": "heavy",
		"hit": {"boxes": [Rect2(0, -220, 190, 210)], "damage": 68, "level": 3, "guard": "high", "air_launch": Vector2(7, -4)}})

	var speeds := {"L": 7.0, "M": 10.5, "H": 14.5}
	for k: String in speeds:
		c.add("236" + k, {"kind": "special", "anim": "236", "startup": 14, "active": 1, "recovery": 29, "super_cancel": true, "sound": "cast_light",
			"projectile": {"frame": 14, "kind": "sun", "offset": Vector2(105, -128), "vel": Vector2(speeds[k], 0),
				"box": Rect2(-32, -32, 64, 64), "life": 130, "hits_left": 2 if k == "H" else 1, "hit_gap": 9,
				"hit": {"damage": 34 if k == "H" else 58, "level": 3, "push": 11.0, "chip": 0.12, "element": LIGHT, "air_launch": Vector2(6, -9)}}})
	c.add("j236", {"kind": "special", "startup": 13, "active": 1, "recovery": 22, "air": true, "landing": 8, "super_cancel": true, "sound": "cast_light",
		"motion": {1: Vector2(1.5, -3), 14: Vector2(-3, -5)}, "float_until": 13,
		"projectile": {"frame": 13, "kind": "sun", "offset": Vector2(80, -90), "vel": Vector2(9, 6.5),
			"box": Rect2(-32, -32, 64, 64), "life": 90,
			"hit": {"damage": 54, "level": 3, "push": 10.0, "chip": 0.12, "element": LIGHT, "air_launch": Vector2(6, -8)}}})

	var dp := {"L": [-14.0, 82, 3.0], "M": [-18.0, 98, 4.0], "H": [-22.0, 66, 5.0]}
	for k: String in dp:
		var v: Array = dp[k]
		var hits: Array = [{"from": 5, "to": 7 if k == "H" else 16, "boxes": [Rect2(-10, -300, 135, 270)], "damage": v[1], "level": 4,
			"launch": Vector2(4, -17 if k != "H" else -23), "knockdown": true, "chip": 0.12, "element": LIGHT}]
		if k == "H":
			hits.append({"from": 10, "to": 19, "boxes": [Rect2(-10, -300, 135, 260)], "damage": 60, "level": 4,
				"launch": Vector2(5, -18), "knockdown": true, "chip": 0.12, "element": LIGHT})
		c.add("623" + k, {"kind": "special", "anim": "623", "startup": 5, "active": 12, "recovery": 24, "landing": 16, "super_cancel": true, "sound": "cast_light",
			"invuln": [1, 8, "all"], "motion": {5: Vector2(v[2], v[0])}, "hits": hits})

	var st := {"L": [13, 20.0, 62, 3], "M": [17, 27.0, 74, 4], "H": [22, 34.0, 88, 4]}
	for k: String in st:
		var v: Array = st[k]
		var h := {"boxes": [Rect2(10, -165, 235, 80)], "damage": v[2], "level": v[3], "push": 12.0, "chip": 0.12, "element": LIGHT, "air_launch": Vector2(8, -10)}
		if k == "M":
			h.merge({"launch": Vector2(9, -8), "knockdown": true})
		if k == "H":
			h.merge({"launch": Vector2(17, -9), "wall_bounce": true, "untech_bonus": 16})
		c.add("214" + k, {"kind": "special", "anim": "214" + k, "startup": v[0], "active": 4, "recovery": 16 if k == "L" else 18, "super_cancel": true, "sound": "cast_light",
			"motion": {v[0] - 5: Vector2(v[1], 0)}, "friction": 0.86, "stop_on_contact": true, "hit": h})

	# Único: desvía cualquier golpe o proyectil y deja vendido al rival. Los agarres lo vencen.
	for k: String in ["U", "jU"]:
		c.add(k, {"kind": "unique", "startup": 3, "active": 16, "recovery": 20, "parry": [3, 18], "air": k == "jU", "float_until": 14, "sound": "cast_light"})
	c.add("throw", {"kind": "throw", "startup": 4, "active": 2, "recovery": 26, "sound": "light"})
	c.add("super", {"kind": "super", "cost": 50, "startup": 14, "active": 40, "recovery": 28, "flash": 4, "invuln": [1, 18, "all"], "sound": "beam",
		"projectile": {"frame": 14, "kind": "beam", "attached": true, "clashes": false, "offset": Vector2(168, -128),
			"box": Rect2(-120, -62, 1320, 124), "life": 40, "hits_left": 7, "hit_gap": 5,
			"hit": {"damage": 40, "level": 3, "push": 5.0, "chip": 0.15, "element": LIGHT, "air_launch": Vector2(2.5, -5), "untech_bonus": 12},
			"final": {"damage": 90, "level": 5, "launch": Vector2(13, -13), "chip": 0.15, "element": LIGHT, "knockdown": true}}})


static func _anims(c: CharacterData) -> void:
	var b := {"hip": Vector2(0, -80), "lean": 5.0, "head": 0.0, "hoff": Vector2.ZERO,
		"ff": Vector2(32, 0), "fb": Vector2(-32, 0), "ffa": 0.0, "fba": 0.0,
		"hf": Vector2(42, 34), "hb": Vector2(-38, 40), "sw": -52.0, "sl": 1.0, "grip": 0.0,
		"rot": 0.0, "sq": Vector2.ONE, "face": "calm"}
	var a := Anims.common(b, {
		"run": {"hf": Vector2(-44, 34), "sw": 168.0, "hb": Vector2(34, 20)},
		"crouch": {"hf": Vector2(46, 18), "sw": -38.0},
		"jump_up": {"hf": Vector2(44, 16), "sw": -30.0},
		"jump_fall": {"hf": Vector2(46, 0), "sw": -40.0},
		"airdash_f": {"hf": Vector2(-30, 44), "sw": 160.0},
		"airdash_b": {"hf": Vector2(46, 20), "sw": -40.0},
		"block": {"hf": Vector2(40, 12), "sw": -96.0, "hb": Vector2(34, 34)},
		"hurt": {"hf": Vector2(22, 46), "sw": 20.0},
		"air_hurt": {"hf": Vector2(48, -20), "sw": -30.0},
		"down": {"hf": Vector2(34, -44), "sw": -60.0},
		"wakeup": {"hf": Vector2(44, 40), "sw": 60.0},
		"grab": {"hf": Vector2(-42, 30), "sw": -200.0},
		"win": {"hf": Vector2(22, -82), "sw": -90.0, "hb": Vector2(-38, 38), "lean": -4.0, "head": -6.0},
		"intro": {"hf": Vector2(30, -6), "sw": -90.0, "lean": 0.0, "hb": Vector2(-38, 40), "face": "calm"},
	})
	var mv := c.moves
	var cr := {"hip": Vector2(-4, -42), "lean": 14.0, "ff": Vector2(40, 0), "fb": Vector2(-38, 0), "hf": Vector2(46, 18), "sw": -38.0}
	var air := {"hf": Vector2(46, 0), "sw": -40.0, "ff": Vector2(26, -14), "fb": Vector2(-28, -26), "ffa": 16.0, "fba": 30.0}
	a["5L"] = Anims.attack(mv["5L"], b, {},
		{"lean": -8.0, "hb": Vector2(-50, 4), "face": "angry"},
		{"lean": 20.0, "hip": Vector2(10, -78), "hb": Vector2(92, -4), "hf": Vector2(-6, 42), "sw": -70.0, "face": "angry"}, {"hb": Vector2(84, 0)})
	a["2L"] = Anims.attack(mv["2L"], b, cr,
		{"hip": Vector2(-10, -46), "lean": 4.0, "ff": Vector2(10, -14)},
		{"hip": Vector2(-12, -44), "lean": -12.0, "ff": Vector2(104, -10), "ffa": -30.0, "fb": Vector2(-30, 0), "hb": Vector2(-50, 40), "hf": Vector2(30, 10), "face": "angry"}, {"ff": Vector2(98, -8)})
	a["5M"] = Anims.attack(mv["5M"], b, {},
		{"lean": -10.0, "hf": Vector2(-38, -14), "sw": -165.0, "hb": Vector2(40, 10), "face": "angry"},
		{"lean": 18.0, "hip": Vector2(12, -76), "ff": Vector2(48, 0), "hf": Vector2(62, 6), "sw": 2.0, "hb": Vector2(-50, 20), "face": "angry"},
		{"hf": Vector2(44, 34), "sw": 44.0})
	a["4M"] = Anims.attack(mv["4M"], b, {},
		{"lean": -14.0, "hip": Vector2(-14, -76), "hf": Vector2(-40, 0), "sw": -2.0, "hb": Vector2(48, 4), "ff": Vector2(34, 0), "fb": Vector2(-42, 0), "face": "angry"},
		{"lean": 22.0, "hip": Vector2(16, -70), "hf": Vector2(150, -6), "sw": 1.0, "hb": Vector2(-56, 10), "ff": Vector2(58, 0), "fb": Vector2(-50, 0), "face": "shout", "sq": Vector2(1.06, 0.96)},
		{"hf": Vector2(138, -4)})
	var guard := {"lean": -6.0, "hip": Vector2(-6, -76), "hf": Vector2(44, -14), "sw": -102.0, "hb": Vector2(40, 22), "face": "angry"}
	a["U"] = Anims.attack(mv["U"], b, {}, {"hf": Vector2(20, 30), "sw": -40.0}, guard, {"hf": Vector2(48, -20)})
	a["jU"] = Anims.attack(mv["jU"], b, air, {"hf": Vector2(20, 20), "sw": -40.0, "ff": Vector2(28, -36), "fb": Vector2(-14, -30)},
		Anims.full(Anims.full(b, guard), {"ff": Vector2(28, -36), "fb": Vector2(-14, -30)}), {})
	a["2M"] = Anims.attack(mv["2M"], b, cr,
		{"hip": Vector2(-12, -46), "lean": 6.0, "hf": Vector2(-30, 38), "sw": 6.0, "ff": Vector2(34, 0), "fb": Vector2(-42, 0)},
		{"hip": Vector2(12, -42), "lean": 32.0, "hf": Vector2(66, 42), "sw": 12.0, "ff": Vector2(62, 0), "fb": Vector2(-50, 0), "hb": Vector2(-52, 6), "face": "angry"},
		{"hf": Vector2(56, 44)})
	a["5H"] = Anims.attack(mv["5H"], b, {},
		{"lean": -16.0, "hip": Vector2(-10, -78), "hf": Vector2(-26, -58), "sw": -205.0, "grip": 1.0, "face": "angry", "sq": Vector2(0.95, 1.06)},
		{"lean": 26.0, "hip": Vector2(18, -68), "ff": Vector2(58, 0), "fb": Vector2(-44, 0), "hf": Vector2(62, 12), "sw": 16.0, "grip": 1.0, "face": "shout", "sq": Vector2(1.08, 0.94)},
		{"hf": Vector2(44, 46), "sw": 52.0})
	a["2H"] = Anims.attack(mv["2H"], b, {},
		{"hip": Vector2(-6, -44), "lean": 26.0, "hf": Vector2(24, 52), "sw": 48.0, "ff": Vector2(40, 0), "fb": Vector2(-38, 0), "sq": Vector2(1.1, 0.9)},
		{"hip": Vector2(10, -92), "lean": -4.0, "hf": Vector2(38, -68), "sw": -82.0, "ff": Vector2(30, 0), "fba": 30.0, "hb": Vector2(-44, 44), "face": "shout", "sq": Vector2(0.9, 1.12)},
		{"hf": Vector2(4, -76), "sw": -128.0})
	a["6H"] = Anims.attack(mv["6H"], b, {},
		{"hip": Vector2(-2, -98), "lean": -14.0, "hf": Vector2(-4, -82), "sw": -150.0, "grip": 1.0, "ff": Vector2(34, -26), "ffa": -20.0, "face": "angry"},
		{"hip": Vector2(20, -62), "lean": 34.0, "hf": Vector2(58, 30), "sw": 38.0, "grip": 1.0, "ff": Vector2(60, 0), "fb": Vector2(-40, 0), "face": "shout", "sq": Vector2(1.12, 0.9)},
		{"sw": 48.0})
	a["jL"] = Anims.attack(mv["jL"], b, air,
		{"ff": Vector2(26, -40), "fb": Vector2(-10, -30), "hb": Vector2(-40, -10)},
		{"ff": Vector2(20, -44), "fb": Vector2(-24, -26), "lean": 24.0, "hb": Vector2(86, 28), "face": "angry"}, {})
	a["jM"] = Anims.attack(mv["jM"], b, air,
		{"ff": Vector2(30, -44), "fb": Vector2(0, -34), "lean": -8.0, "hf": Vector2(-40, -6), "sw": -175.0},
		{"ff": Vector2(28, -36), "fb": Vector2(-36, -30), "fba": 40.0, "lean": 20.0, "hf": Vector2(62, 18), "sw": 8.0, "hb": Vector2(-50, 0), "face": "angry"},
		{"hf": Vector2(48, 40), "sw": 40.0})
	a["jH"] = Anims.attack(mv["jH"], b, air,
		{"ff": Vector2(24, -46), "fb": Vector2(-30, -40), "lean": -18.0, "hf": Vector2(-16, -76), "sw": -190.0, "grip": 1.0},
		{"ff": Vector2(6, -30), "fb": Vector2(-40, -44), "fba": 50.0, "lean": 32.0, "hf": Vector2(54, 26), "sw": 36.0, "grip": 1.0, "face": "shout"},
		{"hf": Vector2(24, 58), "sw": 82.0})
	a["236"] = Anims.attack(mv["236M"], b, {},
		{"lean": -14.0, "hip": Vector2(-12, -72), "hf": Vector2(-48, 26), "sw": -186.0, "hb": Vector2(46, 6), "face": "angry"},
		{"lean": 22.0, "hip": Vector2(16, -72), "ff": Vector2(56, 0), "fb": Vector2(-44, 0), "hf": Vector2(66, -6), "sw": -372.0, "hb": Vector2(-52, 24), "face": "shout"},
		{"hf": Vector2(56, -18), "sw": -396.0})
	a["j236"] = Anims.attack(mv["j236"], b, air,
		{"lean": -14.0, "hf": Vector2(-30, -60), "sw": -170.0, "ff": Vector2(28, -44), "fb": Vector2(-12, -40)},
		{"lean": 26.0, "hf": Vector2(60, 24), "sw": 34.0, "ff": Vector2(14, -36), "fb": Vector2(-40, -36), "fba": 50.0, "hb": Vector2(-50, -10), "face": "shout"}, {})
	var up := Anims.full(b, {"hip": Vector2(6, -92), "lean": -4.0, "hf": Vector2(34, -76), "sw": -86.0, "ff": Vector2(26, -50), "ffa": 20.0, "fb": Vector2(-14, 8), "fba": 60.0,
		"hb": Vector2(-40, 46), "face": "shout", "sq": Vector2(0.88, 1.16)})
	a["623"] = {"keys": [
		[3, Anims.full(b, {"hip": Vector2(-4, -40), "lean": 30.0, "hf": Vector2(26, 50), "sw": 56.0, "sq": Vector2(1.16, 0.84), "face": "angry"}), "o"],
		[5, up, "i"], [18, Anims.full(up, {"sw": -100.0, "sq": Vector2.ONE}), "s"],
		[30, Anims.full(b, {"hf": Vector2(30, -20), "sw": -120.0, "ff": Vector2(24, -26), "fb": Vector2(-24, -14), "lean": 6.0}), "s"]]}
	for k: String in ["L", "M", "H"]:
		a["214" + k] = Anims.attack(mv["214" + k], b, {},
			{"lean": -20.0, "hip": Vector2(-20, -66), "hf": Vector2(-44, 4), "sw": -4.0, "hb": Vector2(56, -2), "ff": Vector2(36, 0), "fb": Vector2(-46, 0), "face": "angry"},
			{"lean": 34.0, "hip": Vector2(30, -58), "hf": Vector2(76, 4), "sw": 0.0, "hb": Vector2(-60, 4), "ff": Vector2(84, 0), "fb": Vector2(-64, 0), "fba": 30.0, "face": "shout", "sq": Vector2(1.1, 0.94)},
			{"hf": Vector2(70, 6)})
	a["throw"] = Anims.attack(mv["throw"], b, {}, {"hb": Vector2(-20, 0), "lean": -4.0},
		{"hb": Vector2(84, -10), "lean": 22.0, "hip": Vector2(12, -76), "hf": Vector2(-40, 30), "sw": -120.0, "face": "angry"}, {})
	var cast := Anims.full(b, {"lean": 16.0, "hip": Vector2(-6, -70), "hf": Vector2(62, -4), "sw": 0.0, "grip": 1.0, "ff": Vector2(50, 0), "fb": Vector2(-52, 0), "face": "shout"})
	a["super"] = {"keys": [
		[4, Anims.full(b, {"lean": -8.0, "hf": Vector2(14, -86), "sw": -90.0, "grip": 1.0, "hip": Vector2(0, -88), "face": "angry", "sq": Vector2(0.94, 1.08)}), "o"],
		[11, Anims.full(b, {"lean": -14.0, "hf": Vector2(-6, -84), "sw": -112.0, "grip": 1.0, "hip": Vector2(-6, -86), "face": "angry"}), "s"],
		[14, cast, "i"], [34, Anims.full(cast, {"hip": Vector2(-14, -66), "hf": Vector2(56, 0)}), "s"], [58, cast, "s"], [81, b, "s"]]}
	c.anims = a
