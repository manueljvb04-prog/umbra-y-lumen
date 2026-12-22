class_name Flambe
extends RefCounted
## Monsieur Flambé, trapecista en llamas. Vive en el aire: dos saltos extra, un trapecio
## que cae del techo y un aro de fuego que lo dispara al atravesarlo. En tierra es del
## montón. Sus golpes de fuego dejan al rival ardiendo un rato.

const FIRE := "fire"


static func build() -> CharacterData:
	var c := CharacterData.new()
	c.key = "flambe"
	c.display_name = "MONSIEUR FLAMBÉ"
	c.epithet = "El Trapecista en Llamas"
	c.hp = 980
	c.walk_f = 4.9
	c.walk_b = 4.2
	c.run_speed = 11.4
	c.jump_vy = 22.0
	c.jump_vx = 7.0
	c.gravity = 1.02
	c.airdash_speed = 17.0
	c.air_jumps = 2
	c.meter_gain = 1.0
	c.throw_damage = 105
	c.rig = {
		"element": FIRE, "scale": 1.0, "face": 0.66, "face_y": 13.0, "hurt_w": 60.0, "hurt_h": 208.0, "push_w": 64.0,
		"torso": 62.0, "neck": 37.0, "arm": 74.0, "leg": 82.0, "arm_w": 13.0, "leg_w": 17.0,
		"blade_from": 8.0, "blade_to": 74.0,
		"kicks": ["2M", "2H", "6H", "jM", "j2H", "623L", "623M", "623H"],
		"palettes": [
			{"skin": Color("eabb92"), "hair": Color("ee7a2c"), "hair_hi": Color("ffd35e"),
			"cloth": Color("a93432"), "cloth_hi": Color("cf5748"), "plate": Color("b83c38"),
			"plate_lo": Color("752228"), "trim": Color("e2b04a"), "glove": Color("f1ead6"),
			"boot": Color("5b2430"), "cape": Color("e2b04a"), "cape_in": Color("a3742c"),
			"steel": Color("c9a26a"), "glow": Color("ff9a3c"), "gem": Color("fff0a8")},
			{"skin": Color("c9a184"), "hair": Color("3f8fe0"), "hair_hi": Color("bff0ff"),
			"cloth": Color("3a3f63"), "cloth_hi": Color("5b628f"), "plate": Color("444a73"),
			"plate_lo": Color("262a47"), "trim": Color("cfd3dc"), "glove": Color("e9ecf0"),
			"boot": Color("22253a"), "cape": Color("cfd3dc"), "cape_in": Color("8a90a0"),
			"steel": Color("9aa3b5"), "glow": Color("62b8ff"), "gem": Color("e4faff")},
		],
	}
	_moves(c)
	_anims(c)
	c.command_list = [
		["Trapecio", "U  (también en el aire)", "Único: se balancea y suelta desde ahí golpes, saltos o dashes"],
		["Aro de Fuego", "214 + L/M/H  (también en el aire)", "Coloca un aro: cerca, a media distancia o lejos"],
		["Salto Mortal", "Atraviesa tu aro por el aire", "Sale disparado en llamas, invencible al arrancar"],
		["Tragafuegos", "236 + L/M/H", "Llamarada corta, media o larga; deja al rival ardiendo"],
		["Meteoro", "236 en el aire", "Picado en diagonal envuelto en fuego"],
		["Fénix", "236 a través de tu aro", "L veloz, M levanta, H estampa. En el aire, el Meteoro explota al caer"],
		["Girándula", "623 + L/M/H", "Volteretas ascendentes; H es invencible"],
		["Pisotón", "Abajo + H en el aire", "Pisa la cabeza del rival y rebota para seguir arriba"],
		["Gran Final", "236236 + ataque  (50 de tinta)", "Super: hombre bala y fuegos artificiales"],
	]
	return c


static func _moves(c: CharacterData) -> void:
	var g_l := ["5L", "2L", "5M", "2M", "5H", "2H", "6H"]
	c.add("5L", {"startup": 5, "active": 3, "recovery": 9, "gatling": g_l, "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(15, -180, 108, 60)], "damage": 27, "level": 1, "push": 5.5, "proration": 0.85}})
	c.add("2L", {"startup": 6, "active": 3, "recovery": 9, "gatling": g_l, "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(15, -44, 112, 42)], "damage": 24, "level": 0, "guard": "low", "push": 5.5, "proration": 0.8}})
	c.add("5M", {"startup": 9, "active": 4, "recovery": 15, "gatling": ["2M", "5H", "2H", "6H"], "special_cancel": true, "sound": "heavy",
		"hit": {"boxes": [Rect2(20, -205, 158, 90)], "damage": 52, "level": 2, "push": 7.0}})
	c.add("2M", {"startup": 9, "active": 5, "recovery": 16, "gatling": ["5H", "2H"], "special_cancel": true, "sound": "slash", "motion": {7: Vector2(10, 0)},
		"hit": {"boxes": [Rect2(10, -48, 145, 46)], "damage": 42, "level": 2, "guard": "low", "push": 7.0}})
	c.add("5H", {"startup": 13, "active": 5, "recovery": 20, "special_cancel": true, "jump_cancel": true, "sound": "huge", "motion": {9: Vector2(7, 0)},
		"hit": {"boxes": [Rect2(5, -235, 195, 205)], "damage": 84, "level": 4, "push": 10.0, "element": FIRE, "burn": 90, "air_launch": Vector2(5, -10)}})
	c.add("2H", {"startup": 10, "active": 6, "recovery": 23, "special_cancel": true, "jump_cancel": true, "sound": "heavy", "invuln": [6, 14, "air"],
		"hit": {"boxes": [Rect2(-10, -330, 135, 295)], "damage": 72, "level": 4, "launch": Vector2(1.5, -21), "untech_bonus": 10}})
	c.add("6H", {"startup": 23, "active": 5, "recovery": 17, "sound": "huge", "motion": {8: Vector2(9, 0)},
		"hit": {"boxes": [Rect2(0, -245, 150, 240)], "damage": 70, "level": 4, "guard": "high", "launch": Vector2(2, 8), "ground_bounce": true, "untech_bonus": 12}})
	c.add("jL", {"startup": 5, "active": 5, "recovery": 8, "air": true, "gatling": ["jL", "jM", "jH", "j2H"], "special_cancel": true, "jump_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(5, -165, 108, 85)], "damage": 28, "level": 1, "guard": "high", "air_launch": Vector2(3, -10)}})
	c.add("jM", {"startup": 7, "active": 6, "recovery": 12, "air": true, "gatling": ["jH", "j2H"], "special_cancel": true, "jump_cancel": true, "sound": "slash",
		"hit": {"boxes": [Rect2(-30, -130, 175, 95)], "damage": 54, "level": 2, "guard": "high", "air_launch": Vector2(3.5, -11)}})
	c.add("jH", {"startup": 11, "active": 7, "recovery": 15, "air": true, "special_cancel": true, "jump_cancel": true, "sound": "huge", "landing": 6,
		"hit": {"boxes": [Rect2(-30, -205, 215, 215)], "damage": 88, "level": 4, "guard": "high", "element": FIRE, "burn": 120, "air_launch": Vector2(6, -8), "untech_bonus": 4}})
	c.add("j2H", {"startup": 9, "active": 16, "recovery": 12, "air": true, "sound": "slash", "landing": 9, "motion": {9: Vector2(2, 17)}, "rebound": Vector2(3, -17),
		"hit": {"boxes": [Rect2(-38, -70, 90, 85)], "damage": 64, "level": 3, "guard": "high", "air_launch": Vector2(1, 9), "ground_bounce": true}})

	# Tragafuegos: una llamarada pegada a la boca
	for t: Array in [["L", 12, 175.0, 2, 20], ["M", 16, 255.0, 3, 23], ["H", 21, 350.0, 4, 27]]:
		c.add("236" + t[0], {"kind": "special", "anim": "236", "startup": t[1], "active": 18, "recovery": t[4] - 6, "super_cancel": true, "sound": "cast_fire",
			"projectile": {"frame": t[1], "kind": "flame", "attached": true, "offset": Vector2(0, 0), "clashes": false, "box": Rect2(30, -200, t[2], 115), "life": 20, "hits_left": t[3], "hit_gap": 6,
				"hit": {"damage": 30, "level": 2, "push": 5.0, "chip": 0.18, "element": FIRE, "burn": 180, "air_launch": Vector2(4, -7)}}})
	# A través del aro, cada fuerza da un fénix distinto: veloz, que levanta, o que estampa
	var bird := {"kind": "phoenix", "offset": Vector2.ZERO, "clashes": false, "box": Rect2(-70, -75, 140, 135), "life": 110, "delay": 1, "hit_gap": 7}
	for t: Array in [["L", 21.0, 2, 26, {"damage": 44, "level": 4, "push": 12.0}], ["M", 15.0, 3, 28, {"damage": 58, "level": 4, "launch": Vector2(3, -19), "untech_bonus": 14}],
			["H", 12.0, 4, 28, {"damage": 78, "level": 5, "launch": Vector2(16, -11), "wall_bounce": true, "untech_bonus": 16}]]:
		var b: Dictionary = bird.duplicate(true)
		b.merge({"vel": Vector2(t[1], 0), "hits_left": t[2],
			"hit": {"damage": t[3], "level": 3, "push": 7.0, "chip": 0.18, "element": FIRE, "burn": 240, "air_launch": Vector2(6, -7)}, "final": {"chip": 0.2, "element": FIRE, "burn": 300}})
		b.final.merge(t[4])
		c.moves["236" + t[0]].through = b
	c.add("j236", {"kind": "special", "startup": 13, "active": 26, "recovery": 8, "air": true, "landing": 13, "float_until": 12, "super_cancel": true, "sound": "cast_fire",
		"motion": {1: Vector2(-2, -5), 13: Vector2(16, 15)},
		"hit": {"boxes": [Rect2(-30, -140, 120, 150)], "damage": 76, "level": 4, "guard": "high", "push": 9.0, "chip": 0.15, "element": FIRE, "burn": 180, "launch": Vector2(5, -12), "untech_bonus": 6}})
	c.add("j236F", {"kind": "special", "startup": 2, "active": 40, "recovery": 8, "air": true, "landing": 16, "float_until": 42, "super_cancel": true, "sound": "cast_fire", "invuln": [1, 42, "all"],
		"motion": {1: Vector2(19, 18)},
		"hit": {"boxes": [Rect2(-50, -160, 160, 175)], "damage": 82, "level": 5, "guard": "high", "push": 9.0, "chip": 0.18, "element": FIRE, "burn": 240, "launch": Vector2(3, -13), "untech_bonus": 10},
		"landing_shot": {"kind": "blast", "grounded": true, "offset": Vector2(30, 0), "clashes": false, "box": Rect2(-140, -190, 280, 190), "life": 20, "delay": 1,
			"hit": {"damage": 64, "level": 4, "push": 12.0, "chip": 0.18, "element": FIRE, "burn": 240, "launch": Vector2(5, -16), "untech_bonus": 10}}})
	# Aro de Fuego: quema al rival, y a Flambé lo impulsa
	var hoop := {"frame": 14, "kind": "hoop", "clashes": false, "undead": true, "box": Rect2(-34, -82, 68, 164), "life": 480, "delay": 6,
		"hit": {"damage": 44, "level": 3, "push": 7.0, "chip": 0.15, "element": FIRE, "burn": 150, "launch": Vector2(3, -11)}}
	for t: Array in [["L", 150.0], ["M", 300.0], ["H", 460.0]]:
		var h: Dictionary = hoop.duplicate(true)
		h.offset = Vector2(t[1], -235)
		c.add("214" + t[0], {"kind": "special", "anim": "214", "startup": 14, "active": 1, "recovery": 17, "super_cancel": true, "sound": "cast_fire", "projectile": h})
	var far: Dictionary = hoop.duplicate(true)
	far.merge({"frame": 11, "offset": Vector2(190, -110)}, true)
	c.add("j214", {"kind": "special", "startup": 11, "active": 1, "recovery": 12, "air": true, "float_until": 14, "landing": 5, "sound": "cast_fire", "motion": {1: Vector2(0, -5)}, "projectile": far})
	c.add("jT", {"kind": "special", "startup": 3, "active": 20, "recovery": 8, "air": true, "landing": 9, "float_until": 23, "jump_cancel": true, "super_cancel": true, "sound": "cast_fire",
		"invuln": [1, 10, "all"], "motion": {1: Vector2(23, -1.5)}, "friction": 1.0,
		"hit": {"boxes": [Rect2(-50, -165, 170, 140)], "damage": 92, "level": 5, "guard": "high", "push": 14.0, "chip": 0.18, "element": FIRE, "burn": 240, "launch": Vector2(11, -13), "wall_bounce": true, "untech_bonus": 14}})
	for t: Array in [["L", 6, 22, Vector2(3, -15), 54, "air"], ["M", 7, 27, Vector2(4, -19), 68, "air"], ["H", 7, 33, Vector2(5, -22), 84, "all"]]:
		c.add("623" + t[0], {"kind": "special", "anim": "623", "startup": t[1], "active": 12, "recovery": t[2], "super_cancel": true, "sound": "cast_fire", "landing": 11,
			"invuln": [1, t[1] + 4, t[5]], "motion": {t[1]: t[3]},
			"hit": {"boxes": [Rect2(-45, -230, 150, 215)], "damage": t[4], "level": 4, "push": 8.0, "chip": 0.15, "element": FIRE, "burn": 120, "launch": Vector2(3, -17), "untech_bonus": 4}})

	c.add("throw", {"kind": "throw", "startup": 4, "active": 2, "recovery": 26, "sound": "light"})
	# Trapecio: "swing" describe el vaivén; casi todo el recorrido se puede cancelar
	var swing := {"from": 9, "to": 77, "reach": 225.0, "low": 128.0, "rise": 82.0}
	for id: String in ["U", "jU"]:
		c.add(id, {"kind": "unique", "startup": 9, "active": 68, "recovery": 1, "air": id == "jU", "from_normals": true, "swing": swing, "phase": [6, 77], "free_cancel": [13, 76], "sound": "trapeze"})
	c.add("super", {"kind": "super", "cost": 50, "startup": 12, "active": 16, "recovery": 34, "flash": 4, "invuln": [1, 27, "all"], "sound": "cannon", "phase": [1, 34],
		"motion": {12: Vector2(27, -4)}, "float_until": 28, "friction": 1.0, "landing": 14,
		"hits": [{"from": 12, "to": 16, "boxes": [Rect2(-60, -190, 200, 190)], "damage": 60, "level": 3, "push": 26.0, "chip": 0.15, "element": FIRE, "launch": Vector2(23, -6), "untech_bonus": 40},
			{"from": 17, "to": 21, "boxes": [Rect2(-60, -190, 230, 190)], "damage": 60, "level": 3, "push": 26.0, "chip": 0.15, "element": FIRE, "launch": Vector2(23, -6), "untech_bonus": 40},
			{"from": 22, "to": 27, "boxes": [Rect2(-60, -190, 260, 190)], "damage": 60, "level": 3, "push": 18.0, "chip": 0.15, "element": FIRE, "launch": Vector2(10, -7), "untech_bonus": 40}],
		"projectile": {"frame": 30, "kind": "firework", "offset": Vector2(90, -140), "clashes": false, "box": Rect2(-270, -270, 540, 460), "life": 34, "delay": 5,
			"hit": {"damage": 165, "level": 5, "push": 14.0, "chip": 0.2, "element": FIRE, "burn": 240, "launch": Vector2(7, -15), "knockdown": true, "meter": 0.0}}})


static func _anims(c: CharacterData) -> void:
	var b := {"hip": Vector2(0, -84), "lean": 2.0, "head": -4.0, "hoff": Vector2.ZERO,
		"ff": Vector2(30, 0), "fb": Vector2(-26, 0), "ffa": 0.0, "fba": 0.0,
		"hf": Vector2(38, 8), "hb": Vector2(-34, -14), "sw": -62.0, "sl": 1.0, "grip": 0.0,
		"rot": 0.0, "sq": Vector2.ONE, "face": "smug", "prop": "club"}
	var a := Anims.common(b, {
		"run": {"hf": Vector2(-36, 30), "sw": 170.0, "hb": Vector2(40, 10), "face": "smug"},
		"crouch": {"hf": Vector2(40, 16), "sw": -40.0, "hb": Vector2(-36, 10)},
		"jump_up": {"hf": Vector2(30, -40), "sw": -90.0, "hb": Vector2(-34, 20)},
		"jump_fall": {"hf": Vector2(44, -34), "sw": -60.0, "hb": Vector2(-50, -38)},
		"airdash_f": {"hf": Vector2(-34, 34), "sw": 180.0}, "airdash_b": {"hf": Vector2(30, 0), "sw": -80.0},
		"block": {"hf": Vector2(36, -8), "sw": -84.0, "hb": Vector2(36, 14)},
		"hurt": {"hf": Vector2(-10, 40), "sw": 110.0}, "air_hurt": {"hf": Vector2(20, -40), "sw": -40.0},
		"down": {"hf": Vector2(30, -34), "sw": -40.0}, "wakeup": {"hf": Vector2(34, 34), "sw": 0.0}, "grab": {"hf": Vector2(-34, 30), "sw": 150.0},
		"win": {"hf": Vector2(50, -60), "sw": -60.0, "hb": Vector2(-54, -56)}, "intro": {"hf": Vector2(50, -50), "sw": -60.0, "hb": Vector2(-50, -46), "lean": -4.0},
	})
	var mv := c.moves
	var cr := {"hip": Vector2(-4, -44), "lean": 14.0, "ff": Vector2(38, 0), "fb": Vector2(-34, 0), "hf": Vector2(40, 16), "sw": -40.0, "hb": Vector2(-36, 10)}
	var air := {"hf": Vector2(44, -34), "sw": -60.0, "hb": Vector2(-50, -38), "ff": Vector2(24, -14), "fb": Vector2(-26, -26), "ffa": 20.0, "fba": 34.0}
	a["5L"] = Anims.attack(mv["5L"], b, {}, {"hb": Vector2(-30, -20), "lean": -4.0}, {"lean": 20.0, "hip": Vector2(8, -82), "hb": Vector2(94, 0), "face": "angry"}, {"hb": Vector2(80, 24)})
	a["2L"] = Anims.attack(mv["2L"], b, cr, {"hip": Vector2(-8, -48), "ff": Vector2(14, -20)}, {"hip": Vector2(-12, -46), "lean": -12.0, "ff": Vector2(104, -8), "ffa": -26.0, "hb": Vector2(-44, 30), "face": "angry"}, {})
	a["5M"] = Anims.attack(mv["5M"], b, {}, {"lean": -12.0, "hf": Vector2(-30, -34), "sw": -160.0, "face": "angry"}, {"lean": 22.0, "hip": Vector2(12, -80), "ff": Vector2(52, 0), "fb": Vector2(-40, 0), "hf": Vector2(66, -2), "sw": 8.0, "hb": Vector2(-46, 0), "face": "shout"}, {"hf": Vector2(50, 30), "sw": 50.0})
	a["2M"] = Anims.attack(mv["2M"], b, cr, {"hip": Vector2(-14, -50), "lean": 10.0}, {"hip": Vector2(-6, -30), "lean": -34.0, "ff": Vector2(116, -6), "ffa": -10.0, "fb": Vector2(-20, 0), "hb": Vector2(-54, 34), "hf": Vector2(20, -20), "face": "angry"}, {})
	a["5H"] = Anims.attack(mv["5H"], b, {}, {"lean": -22.0, "hip": Vector2(-10, -84), "hf": Vector2(-26, -66), "hb": Vector2(-10, -70), "sw": -200.0, "face": "angry", "sq": Vector2(0.95, 1.06)},
		{"lean": 32.0, "hip": Vector2(20, -72), "ff": Vector2(60, 0), "fb": Vector2(-46, 0), "hf": Vector2(66, 14), "sw": 24.0, "hb": Vector2(-50, -20), "face": "shout", "sq": Vector2(1.1, 0.94)}, {"hf": Vector2(40, 50), "sw": 80.0})
	a["2H"] = Anims.attack(mv["2H"], b, {}, {"hip": Vector2(-6, -52), "lean": 30.0, "hb": Vector2(-20, 40), "face": "angry", "sq": Vector2(1.1, 0.9)},
		{"hip": Vector2(0, -80), "lean": -48.0, "head": 20.0, "ff": Vector2(52, -196), "ffa": -80.0, "fb": Vector2(-14, 0), "hf": Vector2(-20, 44), "sw": 120.0, "hb": Vector2(-50, 30), "face": "shout"}, {"ff": Vector2(66, -160), "ffa": -60.0})
	a["6H"] = Anims.attack(mv["6H"], b, {}, {"rot": 60.0, "hip": Vector2(0, -96), "ff": Vector2(20, -20), "fb": Vector2(-24, -10), "hf": Vector2(30, -50), "hb": Vector2(-20, -54), "prop": "none"},
		{"rot": 330.0, "hip": Vector2(16, -92), "lean": 10.0, "ff": Vector2(74, -40), "ffa": 20.0, "fb": Vector2(20, -8), "hf": Vector2(-40, -10), "hb": Vector2(-50, -20), "prop": "none", "face": "shout"}, {"rot": 352.0, "hip": Vector2(14, -70)})
	a["6H"].keys[-1][1] = Anims.full(b, {"rot": 360.0})
	a["jL"] = Anims.attack(mv["jL"], b, air, {"hb": Vector2(-24, -30)}, {"lean": 20.0, "hb": Vector2(90, 20), "ff": Vector2(16, -28), "fb": Vector2(-24, -24), "face": "angry"}, {})
	a["jM"] = Anims.attack(mv["jM"], b, air, {"ff": Vector2(10, -40), "fb": Vector2(-10, -40), "lean": 8.0}, {"lean": -8.0, "ff": Vector2(96, -58), "ffa": -8.0, "fb": Vector2(-84, -54), "fba": 20.0, "hf": Vector2(40, -40), "hb": Vector2(-44, -40), "face": "happy"}, {})
	a["jH"] = Anims.attack(mv["jH"], b, air, {"lean": -20.0, "hf": Vector2(-20, -72), "sw": -210.0, "hb": Vector2(-40, -30), "ff": Vector2(24, -34), "face": "angry"},
		{"lean": 30.0, "ff": Vector2(0, -30), "fb": Vector2(-40, -36), "hf": Vector2(60, 20), "sw": 40.0, "face": "shout"}, {"hf": Vector2(20, 56), "sw": 100.0})
	a["j2H"] = Anims.attack(mv["j2H"], b, air, {"hip": Vector2(0, -96), "ff": Vector2(14, -56), "fb": Vector2(-10, -56), "hb": Vector2(-54, -40), "hf": Vector2(54, -40), "sq": Vector2(1.05, 0.95)},
		{"hip": Vector2(0, -84), "lean": 0.0, "ff": Vector2(10, 8), "ffa": 50.0, "fb": Vector2(-6, 6), "fba": 50.0, "hf": Vector2(50, -64), "sw": -60.0, "hb": Vector2(-50, -64), "face": "happy", "sq": Vector2(0.9, 1.12)}, {})
	a["236"] = Anims.attack(mv["236M"], b, {}, {"lean": -24.0, "head": -10.0, "hip": Vector2(-10, -84), "hf": Vector2(56, -40), "sw": -40.0, "hb": Vector2(-40, 20), "face": "calm", "sq": Vector2(1.04, 1.02)},
		{"lean": 22.0, "hip": Vector2(12, -78), "ff": Vector2(50, 0), "fb": Vector2(-40, 0), "hf": Vector2(58, -44), "sw": -20.0, "hb": Vector2(-50, 10), "face": "shout"}, {})
	a["j236"] = {"keys": [[8, Anims.full(b, {"rot": -30.0, "ff": Vector2(10, -50), "fb": Vector2(-10, -48), "hf": Vector2(30, 20), "hb": Vector2(20, 24), "prop": "none", "sq": Vector2(1.06, 0.94)}), "o"],
		[13, Anims.full(b, {"rot": 118.0, "ff": Vector2(-6, -10), "ffa": 70.0, "fb": Vector2(-14, -4), "fba": 70.0, "hf": Vector2(16, -76), "hb": Vector2(-6, -78), "prop": "none", "face": "shout", "sq": Vector2(0.9, 1.12)}), "i"], [46, Anims.full(b, {"rot": 118.0, "ff": Vector2(-6, -10), "ffa": 70.0, "fb": Vector2(-14, -4), "fba": 70.0, "hf": Vector2(16, -76), "hb": Vector2(-6, -78), "prop": "none", "face": "shout", "sq": Vector2(0.9, 1.12)}), "s"]]}
	a["j236F"] = {"keys": [[2, a["j236"].keys[1][1], "i"], [50, a["j236"].keys[1][1], "s"]]}
	a["214"] = Anims.attack(mv["214M"], b, {}, {"lean": 16.0, "hip": Vector2(-6, -70), "hf": Vector2(-20, 40), "sw": 130.0, "hb": Vector2(-30, 34)}, {"lean": -6.0, "hip": Vector2(4, -88), "hf": Vector2(70, -58), "sw": -50.0, "hb": Vector2(-50, -30), "face": "shout"}, {})
	a["j214"] = Anims.attack(mv["j214"], b, air, {"hf": Vector2(-20, 20), "sw": 130.0}, {"hf": Vector2(74, -20), "sw": -20.0, "lean": 10.0, "face": "shout"}, {})
	# Hombre torpedo: recto como una flecha
	var arrow := Anims.full(b, {"rot": 84.0, "lean": 0.0, "head": -30.0, "ff": Vector2(4, 0), "ffa": 74.0, "fb": Vector2(-8, 2), "fba": 74.0, "hf": Vector2(12, -80), "hb": Vector2(-8, -80), "prop": "none", "face": "happy", "sq": Vector2(0.88, 1.14)})
	a["jT"] = {"keys": [[2, arrow, "o"], [23, arrow, "s"], [30, Anims.full(b, air), "s"]]}
	var spin: Array = [[4, Anims.full(b, {"hip": Vector2(0, -50), "lean": 34.0, "sq": Vector2(1.12, 0.86), "prop": "none"}), "o"]]
	for k in 4:
		spin.append([6 + k * 5, Anims.full(b, {"rot": -90.0 - k * 180.0, "hip": Vector2(0, -92), "lean": 20.0, "ff": Vector2(46, -70), "ffa": -40.0, "fb": Vector2(-10, -40), "hf": Vector2(20, 40), "hb": Vector2(10, 44), "prop": "none", "face": "shout"}), "i" if k == 0 else "s"])
	spin.append([36, Anims.full(b, Anims.full(air, {"rot": -720.0})), "s"])
	a["623"] = {"keys": spin}
	a["throw"] = Anims.attack(mv["throw"], b, {}, {"hb": Vector2(-10, -10)}, {"hb": Vector2(94, -8), "lean": 24.0, "hip": Vector2(10, -80), "face": "angry"}, {})
	# Colgado: brazos arriba, y las piernas acompañan el vaivén
	var hang := Anims.full(b, {"hf": Vector2(20, -84), "hb": Vector2(-16, -84), "lean": 0.0, "hip": Vector2(0, -90), "prop": "none", "face": "happy", "sq": Vector2(0.95, 1.06)})
	for id: String in ["U", "jU"]:
		a[id] = {"keys": [[4, Anims.full(b, {"hip": Vector2(0, -50), "lean": 10.0, "hf": Vector2(20, -60), "hb": Vector2(-16, -60), "prop": "none", "sq": Vector2(1.1, 0.88)}), "o"],
			[9, Anims.full(hang, {"rot": 34.0, "ff": Vector2(-8, -10), "fb": Vector2(-26, -14), "ffa": 40.0, "fba": 50.0}), "o"], [26, Anims.full(hang, {"ff": Vector2(12, 4), "fb": Vector2(-8, 2), "ffa": 40.0, "fba": 40.0}), "s"],
			[43, Anims.full(hang, {"rot": -36.0, "ff": Vector2(40, -30), "fb": Vector2(24, -20), "ffa": -10.0}), "s"], [60, Anims.full(hang, {"ff": Vector2(-4, 2), "fb": Vector2(-22, -2), "ffa": 50.0, "fba": 50.0}), "s"], [77, Anims.full(hang, {"rot": 34.0, "ff": Vector2(-14, -16), "fb": Vector2(-32, -22), "ffa": 50.0, "fba": 60.0}), "s"]]}
	var bala := Anims.full(arrow, {"rot": 88.0})
	a["super"] = {"keys": [[4, Anims.full(b, {"hf": Vector2(54, -66), "hb": Vector2(-54, -62), "face": "shout", "prop": "none", "lean": -8.0}), "o"], [10, Anims.full(b, {"rot": 80.0, "hip": Vector2(-10, -70), "sq": Vector2(1.1, 0.7), "prop": "none"}), "i"],
		[12, bala, "i"], [28, bala, "s"], [34, Anims.full(b, {"rot": 360.0, "hf": Vector2(58, -58), "hb": Vector2(-58, -54), "prop": "none", "ff": Vector2(40, -20), "fb": Vector2(-36, -20), "face": "happy"}), "o"], [62, Anims.full(b, {"rot": 360.0}), "s"]]}
	c.anims = a
