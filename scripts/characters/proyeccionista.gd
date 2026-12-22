class_name Proyeccionista
extends RefCounted
## El jefe del Arcade: quien proyecta la película en la que viven todos. Pelea en dos actos.
## Lumen: rápido, de lejos, con bobinas, focos y saltos de montaje. Al caer se levanta como
## Umbra: enorme, con coraza y golpes brutales. La transformación la lleva Match (boss).

const LIGHT := "light"
const DARK := "dark"


static func build(dark: bool) -> CharacterData:
	var c := CharacterData.new()
	c.key = "umbra" if dark else "lumen"
	c.display_name = "EL PROYECCIONISTA"
	c.epithet = "Umbra, el Fin de la Cinta" if dark else "Lumen, el Dueño de la Luz"
	c.hp = 880 if dark else 760
	c.walk_f = 3.9 if dark else 5.0
	c.walk_b = 3.0 if dark else 4.4
	c.run_speed = 9.6 if dark else 11.5
	c.jump_vy = 21.0
	c.jump_vx = 5.6 if dark else 6.4
	c.airdash_speed = 13.0 if dark else 15.5
	c.throw_damage = 150 if dark else 110
	c.meter_gain = 0.8
	c.rig = {
		"element": DARK if dark else LIGHT, "scale": 1.3 if dark else 1.12, "face": 0.62, "face_y": 16.0,
		"hurt_w": 92.0 if dark else 70.0, "hurt_h": 292.0 if dark else 246.0, "push_w": 92.0 if dark else 74.0,
		"torso": 68.0, "neck": 40.0, "arm": 82.0, "leg": 90.0, "arm_w": 17.0, "leg_w": 20.0,
		"blade_from": 6.0, "blade_to": 16.0,
		"palettes": [
			{"skin": Color("2c2734"), "hair": Color("4a4256"), "hair_hi": Color("8a7a9c"),
			"cloth": Color("241d2c"), "cloth_hi": Color("443652"), "plate": Color("2e2538"),
			"plate_lo": Color("16111c"), "trim": Color("a02c48"), "glove": Color("4c4258"),
			"boot": Color("16121a"), "cape": Color("3a2f46"), "cape_in": Color("1a1420"),
			"steel": Color("5a5066"), "glow": Color("b066ff"), "gem": Color("ff4a5c")} if dark else
			{"skin": Color("d9bd84"), "hair": Color("b08a48"), "hair_hi": Color("f3e0ae"),
			"cloth": Color("f1e8d2"), "cloth_hi": Color("ffffff"), "plate": Color("f1e8d2"),
			"plate_lo": Color("c9ba98"), "trim": Color("c8963a"), "glove": Color("ffffff"),
			"boot": Color("4c3a2c"), "cape": Color("5a4a3c"), "cape_in": Color("3a2e26"),
			"steel": Color("a8a294"), "glow": Color("ffe9a0"), "gem": Color("6fc3e8")},
		],
	}
	# Segunda copia: tonos fríos para Lumen y brasas para Umbra
	var alt: Dictionary = c.rig.palettes[0].duplicate()
	alt.merge({"skin": Color("3a2a26"), "cloth": Color("2e1d1a"), "cloth_hi": Color("543a32"), "plate": Color("38241f"), "trim": Color("d8902c"), "cape": Color("46302a"), "glow": Color("ff8a3a"), "gem": Color("ffd35e")} if dark
		else {"skin": Color("9fb4bd"), "hair_hi": Color("dff0f4"), "cloth": Color("dde8ec"), "plate": Color("dde8ec"), "plate_lo": Color("a9bcc4"), "trim": Color("4f86a8"), "boot": Color("2e3a46"), "cape": Color("3c4c5a"), "cape_in": Color("26323e"), "glow": Color("bfeaff"), "gem": Color("e8a24a")}, true)
	c.rig.palettes.append(alt)
	if dark:
		_umbra(c)
	else:
		_lumen(c)
	_anims(c, dark)
	if not dark:
		c.second = build(true)
	return c


## La versión jugable: los mismos golpes con la vida repartida entre los dos actos, y una
## orden para cambiar de acto cuando quiera. Lo que le quede a Lumen pasa en parte a Umbra.
static func playable() -> CharacterData:
	var c := build(false)
	c.hp = 560
	c.second.hp = 640
	c.second_hp = 440
	c.add("2U", {"kind": "unique", "anim": "2U", "startup": 12, "active": 1, "recovery": 20, "sound": "cast_dark", "effect": {"frame": 12, "type": "act"}})
	var b: Dictionary = c.anims.idle.keys[0][1]
	c.anims["2U"] = {"keys": [[8, Anims.full(b, {"lean": -16.0, "head": -14.0, "hf": Vector2(-50, -50), "hb": Vector2(56, -56), "face": "shout"}), "o"], [20, Anims.full(b, {"lean": 30.0, "head": 24.0, "hip": Vector2(0, -60), "face": "ko"}), "s"], [32, b, "s"]]}
	c.command_list = [
		["Dos actos", "Al caer Lumen", "Se levanta Umbra, con otros golpes: lento, enorme y con coraza"],
		["Cambio de acto", "Abajo + U", "Pasa a Umbra cuando quieras: un tercio de la vida que te quede se suma a la suya"],
		["Bobina / Marea", "236 + L/M/H  (también en el aire)", "Lumen: rueda por el suelo; H golpea dos veces.  Umbra: ola de sombra"],
		["Montaje / Rodillo", "214 + L/M/H", "Lumen aparece atrás, delante o a la espalda.  Umbra carga con coraza"],
		["Foco / Ascenso", "623 + L/M/H", "Lumen: luz que cae del techo; H busca al rival.  Umbra: antiaéreo"],
		["Proyección / Plano final", "U", "Lumen: cono de luz.  Umbra aparece a la espalda ya golpeando"],
		["Cinta", "5M  /  2M  /  3H", "Latigazos de película: su mejor alcance"],
		["Última Sesión", "236236 + ataque  (50 de tinta)", "Super: rayo de luz con Lumen, fauces de sombra con Umbra"],
	]
	return c


static func _lumen(c: CharacterData) -> void:
	var g_l := ["5L", "2L", "5M", "2M", "5H", "2H", "3H", "6H"]
	c.add("5L", {"startup": 5, "active": 3, "recovery": 8, "gatling": g_l, "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(15, -200, 118, 62)], "damage": 28, "level": 1, "push": 6.0, "proration": 0.88}})
	c.add("2L", {"startup": 6, "active": 3, "recovery": 9, "gatling": g_l, "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(15, -60, 122, 54)], "damage": 26, "level": 0, "guard": "low", "push": 5.5, "proration": 0.82}})
	c.add("5M", {"startup": 10, "active": 4, "recovery": 16, "gatling": ["2M", "5H", "2H", "3H", "6H"], "special_cancel": true, "sound": "whip",
		"hit": {"boxes": [Rect2(20, -205, 235, 66)], "damage": 48, "level": 2, "push": 8.0, "element": LIGHT}})
	c.add("2M", {"startup": 11, "active": 4, "recovery": 17, "gatling": ["5H", "2H", "3H"], "special_cancel": true, "sound": "whip",
		"hit": {"boxes": [Rect2(20, -48, 230, 46)], "damage": 44, "level": 2, "guard": "low", "push": 7.5, "element": LIGHT}})
	c.add("5H", {"startup": 13, "active": 5, "recovery": 20, "gatling": ["3H"], "special_cancel": true, "sound": "heavy",
		"hit": {"boxes": [Rect2(5, -250, 200, 190)], "damage": 78, "level": 4, "push": 10.0, "element": LIGHT, "air_launch": Vector2(6, -9)}})
	c.add("3H", {"startup": 14, "active": 4, "recovery": 23, "special_cancel": true, "sound": "whip",
		"hit": {"boxes": [Rect2(15, -50, 255, 48)], "damage": 64, "level": 4, "guard": "low", "launch": Vector2(3, -9), "knockdown": true, "element": LIGHT}})
	c.add("2H", {"startup": 10, "active": 6, "recovery": 23, "special_cancel": true, "jump_cancel": true, "sound": "heavy", "invuln": [5, 14, "air"],
		"hit": {"boxes": [Rect2(-15, -350, 140, 310)], "damage": 70, "level": 4, "launch": Vector2(1.5, -19), "untech_bonus": 9, "element": LIGHT}})
	c.add("6H", {"startup": 23, "active": 4, "recovery": 18, "sound": "huge", "motion": {10: Vector2(8, 0)},
		"hit": {"boxes": [Rect2(5, -280, 175, 275)], "damage": 76, "level": 4, "guard": "high", "launch": Vector2(2, 8), "ground_bounce": true, "untech_bonus": 10}})
	c.add("jL", {"startup": 5, "active": 5, "recovery": 9, "air": true, "gatling": ["jL", "jM", "jH"], "special_cancel": true, "sound": "light",
		"hit": {"boxes": [Rect2(5, -185, 112, 95)], "damage": 28, "level": 1, "guard": "high", "air_launch": Vector2(3, -9)}})
	c.add("jM", {"startup": 9, "active": 5, "recovery": 13, "air": true, "gatling": ["jH"], "special_cancel": true, "jump_cancel": true, "sound": "whip",
		"hit": {"boxes": [Rect2(0, -170, 215, 80)], "damage": 46, "level": 2, "guard": "high", "air_launch": Vector2(3, -10), "element": LIGHT}})
	c.add("jH", {"startup": 11, "active": 6, "recovery": 18, "air": true, "special_cancel": true, "sound": "huge", "landing": 6,
		"hit": {"boxes": [Rect2(-20, -160, 190, 185)], "damage": 78, "level": 4, "guard": "high", "air_launch": Vector2(5, 8), "ground_bounce": true}})
	# Bobina: rueda por el suelo; la fuerte rueda despacio y golpea dos veces
	for t: Array in [["L", 8.5, 1, 58], ["M", 13.0, 1, 58], ["H", 6.5, 2, 40]]:
		c.add("236" + t[0], {"kind": "special", "anim": "236", "startup": 13, "active": 1, "recovery": 25, "super_cancel": true, "sound": "cast_light",
			"projectile": {"frame": 13, "kind": "reel", "offset": Vector2(110, -46), "vel": Vector2(t[1], 0), "box": Rect2(-40, -40, 80, 80), "life": 130, "hits_left": t[2], "hit_gap": 10,
				"hit": {"damage": t[3], "level": 3, "push": 10.0, "chip": 0.12, "element": LIGHT, "air_launch": Vector2(5, -9)}}})
	c.add("j236", {"kind": "special", "startup": 13, "active": 1, "recovery": 20, "air": true, "landing": 8, "float_until": 13, "super_cancel": true, "sound": "cast_light", "motion": {1: Vector2(-1, -4), 14: Vector2(-4, -5)},
		"projectile": {"frame": 13, "kind": "reel", "offset": Vector2(80, -90), "vel": Vector2(10, 7), "box": Rect2(-36, -36, 72, 72), "life": 90,
			"hit": {"damage": 54, "level": 3, "push": 9.0, "chip": 0.12, "element": LIGHT, "air_launch": Vector2(6, -8)}}})
	# Salto de montaje: un corte y ya está en otro sitio
	for t: Array in [["L", "back", 12], ["M", "front", 13], ["H", "behind", 17]]:
		c.add("214" + t[0], {"kind": "special", "anim": "214", "startup": 10, "active": 1, "recovery": t[2], "invuln": [6, 13, "all"], "phase": [6, 14], "sound": "cut", "effect": {"frame": 10, "type": "cut", "to": t[1]}})
	# Foco: el suelo se ilumina antes de que caiga la luz
	for t: Array in [["L", 170.0, false], ["M", 360.0, false], ["H", 0.0, true]]:
		c.add("623" + t[0], {"kind": "special", "anim": "623", "startup": 14, "active": 1, "recovery": 26, "super_cancel": true, "sound": "cast_light",
			"projectile": {"frame": 14, "kind": "spot", "track": t[2], "grounded": true, "clashes": false, "offset": Vector2(t[1], 0), "box": Rect2(-62, -520, 124, 520), "delay": 24 if not t[2] else 30, "life": 42 if not t[2] else 48,
				"hit": {"damage": 70, "level": 4, "push": 8.0, "chip": 0.13, "element": LIGHT, "launch": Vector2(1, -16), "untech_bonus": 8}}})
	# Proyección: el cono de luz de su lente
	c.add("U", {"kind": "unique", "startup": 17, "active": 26, "recovery": 18, "from_normals": true, "super_cancel": true, "sound": "cast_light",
		"projectile": {"frame": 17, "kind": "cone", "attached": true, "clashes": false, "offset": Vector2(44, -200), "box": Rect2(-10, -40, 340, 190), "life": 26, "hits_left": 4, "hit_gap": 5,
			"hit": {"damage": 20, "level": 2, "push": 5.0, "chip": 0.15, "element": LIGHT, "air_launch": Vector2(4, -6)},
			"final": {"damage": 34, "level": 4, "push": 14.0, "chip": 0.15, "element": LIGHT, "launch": Vector2(9, -10)}}})
	c.add("throw", {"kind": "throw", "startup": 4, "active": 2, "recovery": 26, "sound": "light"})
	c.add("super", {"kind": "super", "cost": 50, "startup": 14, "active": 40, "recovery": 30, "flash": 4, "invuln": [1, 18, "all"], "sound": "beam",
		"projectile": {"frame": 14, "kind": "beam", "attached": true, "clashes": false, "offset": Vector2(150, -140), "box": Rect2(-110, -62, 1320, 124), "life": 40, "hits_left": 7, "hit_gap": 5,
			"hit": {"damage": 34, "level": 3, "push": 5.0, "chip": 0.15, "element": LIGHT, "air_launch": Vector2(2.5, -5), "untech_bonus": 12},
			"final": {"damage": 80, "level": 5, "launch": Vector2(13, -13), "chip": 0.15, "element": LIGHT, "knockdown": true}}})


static func _umbra(c: CharacterData) -> void:
	var g_l := ["5L", "2L", "5M", "2M", "5H", "2H", "3H", "6H"]
	c.add("5L", {"startup": 7, "active": 3, "recovery": 10, "gatling": g_l, "special_cancel": true, "sound": "slash",
		"hit": {"boxes": [Rect2(15, -230, 150, 80)], "damage": 36, "level": 2, "push": 7.0, "proration": 0.9}})
	c.add("2L", {"startup": 8, "active": 3, "recovery": 11, "gatling": g_l, "special_cancel": true, "sound": "slash",
		"hit": {"boxes": [Rect2(15, -70, 150, 64)], "damage": 34, "level": 1, "guard": "low", "push": 6.5, "proration": 0.85}})
	c.add("5M", {"startup": 13, "active": 5, "recovery": 18, "gatling": ["2M", "5H", "2H", "3H", "6H"], "special_cancel": true, "sound": "whip",
		"hit": {"boxes": [Rect2(15, -240, 285, 100)], "damage": 60, "level": 3, "push": 9.0, "element": DARK}})
	c.add("2M", {"startup": 14, "active": 5, "recovery": 19, "gatling": ["5H", "2H", "3H"], "special_cancel": true, "sound": "whip",
		"hit": {"boxes": [Rect2(15, -56, 280, 54)], "damage": 56, "level": 3, "guard": "low", "push": 8.0, "element": DARK}})
	c.add("5H", {"startup": 19, "active": 5, "recovery": 23, "special_cancel": true, "sound": "huge", "armor": [5, 19], "armor_max": 1, "motion": {13: Vector2(9, 0)},
		"hit": {"boxes": [Rect2(0, -280, 265, 220)], "damage": 98, "level": 5, "push": 13.0, "element": DARK, "launch": Vector2(12, -9), "wall_bounce": true, "untech_bonus": 10}})
	c.add("3H", {"startup": 18, "active": 5, "recovery": 25, "special_cancel": true, "sound": "heavy",
		"hit": {"boxes": [Rect2(5, -60, 300, 58)], "damage": 78, "level": 4, "guard": "low", "launch": Vector2(3, -9), "knockdown": true, "element": DARK}})
	c.add("2H", {"startup": 13, "active": 6, "recovery": 25, "special_cancel": true, "jump_cancel": true, "sound": "huge", "invuln": [7, 16, "air"],
		"hit": {"boxes": [Rect2(-30, -420, 190, 370)], "damage": 86, "level": 4, "launch": Vector2(2, -20), "untech_bonus": 9, "element": DARK}})
	c.add("6H", {"startup": 28, "active": 5, "recovery": 20, "sound": "huge", "motion": {14: Vector2(8, 0)},
		"hit": {"boxes": [Rect2(0, -330, 235, 325)], "damage": 96, "level": 5, "guard": "high", "launch": Vector2(2, 9), "ground_bounce": true, "untech_bonus": 12, "element": DARK}})
	c.add("jL", {"startup": 7, "active": 5, "recovery": 10, "air": true, "gatling": ["jL", "jM", "jH"], "special_cancel": true, "sound": "slash",
		"hit": {"boxes": [Rect2(5, -210, 140, 110)], "damage": 36, "level": 2, "guard": "high", "air_launch": Vector2(3, -9)}})
	c.add("jM", {"startup": 11, "active": 5, "recovery": 14, "air": true, "gatling": ["jH"], "special_cancel": true, "jump_cancel": true, "sound": "whip",
		"hit": {"boxes": [Rect2(0, -210, 255, 110)], "damage": 56, "level": 3, "guard": "high", "air_launch": Vector2(3, -10), "element": DARK}})
	c.add("jH", {"startup": 14, "active": 7, "recovery": 20, "air": true, "special_cancel": true, "sound": "huge", "landing": 8,
		"hit": {"boxes": [Rect2(-40, -190, 250, 220)], "damage": 92, "level": 5, "guard": "high", "air_launch": Vector2(5, 10), "ground_bounce": true, "element": DARK}})
	for t: Array in [["L", 9.0, 40], ["M", 12.5, 46], ["H", 16.0, 54]]:
		c.add("236" + t[0], {"kind": "special", "anim": "236", "startup": 18, "active": 1, "recovery": 28, "super_cancel": true, "sound": "cast_dark",
			"projectile": {"frame": 18, "kind": "wave", "grounded": true, "offset": Vector2(120, 0), "vel": Vector2(t[1], 0), "box": Rect2(-46, -112, 92, 112), "life": t[2],
				"hit": {"damage": 72, "level": 4, "push": 10.0, "chip": 0.15, "element": DARK, "launch": Vector2(3, -13)}}})
	c.add("j236", {"kind": "special", "startup": 14, "active": 30, "recovery": 8, "air": true, "landing": 15, "float_until": 50, "super_cancel": true, "sound": "cast_dark", "motion": {1: Vector2(-1, -5), 14: Vector2(9, 18)},
		"hit": {"boxes": [Rect2(-60, -170, 190, 185)], "damage": 84, "level": 5, "guard": "high", "push": 9.0, "chip": 0.15, "element": DARK, "launch": Vector2(5, -13)}})
	# Arrollamiento: carga con coraza
	for t: Array in [["L", 14, 14.0, 74, 1], ["M", 19, 19.0, 88, 1], ["H", 25, 24.0, 106, 2]]:
		c.add("214" + t[0], {"kind": "special", "anim": "214", "startup": t[1], "active": 8, "recovery": 20, "super_cancel": true, "sound": "cast_dark", "armor": [4, t[1] + 6], "armor_max": t[4],
			"motion": {t[1] - 6: Vector2(t[2], 0)}, "friction": 0.95, "stop_on_contact": true,
			"hit": {"boxes": [Rect2(0, -240, 150, 220)], "damage": t[3], "level": 5, "push": 13.0, "chip": 0.15, "element": DARK, "launch": Vector2(12, -11), "untech_bonus": 6}})
	for t: Array in [["L", 8, -14.0, 92], ["M", 9, -17.0, 106], ["H", 9, -20.0, 124]]:
		c.add("623" + t[0], {"kind": "special", "anim": "623", "startup": t[1], "active": 11, "recovery": 30, "landing": 18, "super_cancel": true, "sound": "huge", "invuln": [1, t[1] + 3, "air" if t[0] == "L" else "all"],
			"motion": {t[1]: Vector2(4, t[2])}, "hit": {"boxes": [Rect2(-20, -400, 210, 370)], "damage": t[3], "level": 5, "launch": Vector2(5, -18), "knockdown": true, "chip": 0.15, "element": DARK}})
	# Plano final: aparece a la espalda ya golpeando
	c.add("U", {"kind": "unique", "startup": 30, "active": 5, "recovery": 24, "invuln": [10, 18, "all"], "phase": [10, 20], "super_cancel": true, "sound": "cut", "effect": {"frame": 14, "type": "cut", "to": "behind"},
		"hit": {"boxes": [Rect2(-10, -280, 240, 230)], "damage": 90, "level": 5, "push": 12.0, "chip": 0.15, "element": DARK, "launch": Vector2(9, -12)}})
	c.add("throw", {"kind": "throw", "startup": 5, "active": 2, "recovery": 28, "sound": "light"})
	c.add("super", {"kind": "super", "cost": 50, "startup": 15, "active": 5, "recovery": 96, "flash": 4, "invuln": [1, 18, "all"], "sound": "maw", "motion": {7: Vector2(30, 0)}, "friction": 0.9, "stop_on_contact": true,
		"hits": [{"from": 15, "to": 19, "boxes": [Rect2(-10, -320, 330, 315)], "damage": 80, "level": 5, "push": 4.0, "chip": 0.15, "element": DARK, "launch": Vector2(2, -9), "untech_bonus": 26}],
		"projectile": {"frame": 27, "kind": "maw", "grounded": true, "clashes": false, "offset": Vector2(160, 0), "box": Rect2(-150, -330, 300, 330), "life": 46, "delay": 5, "hits_left": 6, "hit_gap": 5,
			"hit": {"damage": 36, "level": 3, "push": 2.0, "chip": 0.15, "element": DARK, "launch": Vector2(0.5, -7), "untech_bonus": 16},
			"final": {"damage": 100, "level": 5, "launch": Vector2(10, -9), "chip": 0.15, "element": DARK, "knockdown": true}}})


static func _anims(c: CharacterData, dark: bool) -> void:
	# "ln" es lo que asoma de la cinta que lleva enrollada en la mano
	var b := {"hip": Vector2(0, -84), "lean": 2.0, "head": 0.0, "hoff": Vector2.ZERO,
		"ff": Vector2(26, 0), "fb": Vector2(-26, 0), "ffa": 0.0, "fba": 0.0,
		"hf": Vector2(26, 46), "hb": Vector2(44, 10), "sw": 40.0, "sl": 1.0, "grip": 0.0, "ln": 0.0,
		"rot": 0.0, "sq": Vector2.ONE, "face": "calm"}
	if dark:
		b.merge({"hip": Vector2(-6, -74), "lean": 20.0, "head": -8.0, "ff": Vector2(44, 0), "fb": Vector2(-42, 0), "hf": Vector2(20, 66), "hb": Vector2(58, 48), "face": "angry"}, true)
	var a := Anims.common(b, {
		"run": {"hf": Vector2(-40, 30), "hb": Vector2(46, 10)}, "crouch": {"hf": Vector2(30, 30), "hb": Vector2(46, 14)},
		"jump_fall": {"hf": Vector2(40, -20)}, "airdash_f": {"hf": Vector2(-34, 30)}, "block": {"hf": Vector2(40, -4), "hb": Vector2(44, 20)},
		"hurt": {"hf": Vector2(-20, 44)}, "air_hurt": {"hf": Vector2(24, -44)}, "down": {"hf": Vector2(30, 20)}, "grab": {"hf": Vector2(-30, 26)}, "win": {},
	})
	if dark:
		# Se levanta del suelo creciendo, con la película ardiendo a su alrededor
		var flat := Anims.full(b, {"hip": Vector2(0, -20), "lean": 70.0, "head": 40.0, "sq": Vector2(1.3, 0.3), "hf": Vector2(30, 40), "hb": Vector2(50, 30), "face": "ko"})
		a.intro = {"keys": [[1, flat, "h"], [18, flat, "s"], [44, Anims.full(b, {"hip": Vector2(-4, -44), "lean": 46.0, "head": 20.0, "sq": Vector2(1.1, 0.8)}), "o"],
			[62, Anims.full(b, {"lean": -18.0, "head": -20.0, "hf": Vector2(-60, -50), "hb": Vector2(66, -56), "face": "shout", "sq": Vector2(0.94, 1.12)}), "o"], [84, Anims.full(b, {"lean": -12.0, "head": -16.0, "hf": Vector2(-66, -40), "hb": Vector2(70, -46), "face": "shout"}), "s"], [100, b, "s"]]}
	else:
		a.intro = {"keys": [[1, Anims.full(b, {"hf": Vector2(50, -40)}), "h"], [60, b, "s"]]}
	var mv := c.moves
	var cr := {"hip": Vector2(-4, -50), "lean": 16.0, "ff": Vector2(38, 0), "fb": Vector2(-36, 0), "hf": Vector2(28, 30), "hb": Vector2(46, 14)}
	var air := {"ff": Vector2(22, -18), "fb": Vector2(-22, -26), "ffa": 20.0, "fba": 34.0, "hf": Vector2(34, 4)}
	var far := 210.0 if not dark else 185.0
	a["5L"] = Anims.attack(mv["5L"], b, {}, {"hf": Vector2(-20, 10)}, {"lean": b.lean + 12.0, "hf": Vector2(94, -4), "face": "smug"}, {})
	a["2L"] = Anims.attack(mv["2L"], b, cr, Anims.full(cr, {"hf": Vector2(-6, 26)}), Anims.full(cr, {"lean": 26.0, "hf": Vector2(92, 40)}), {})
	a["5M"] = Anims.attack(mv["5M"], b, {}, {"hf": Vector2(-44, -30), "sw": -160.0, "lean": b.lean - 12.0, "ln": 60.0, "face": "angry"}, {"lean": b.lean + 14.0, "hf": Vector2(70, 0), "sw": 4.0, "ln": far, "face": "shout", "ff": Vector2(48, 0)}, {"sw": 24.0, "ln": far * 0.8})
	a["2M"] = Anims.attack(mv["2M"], b, cr, Anims.full(cr, {"hf": Vector2(-30, 10), "sw": -170.0, "ln": 50.0}), Anims.full(cr, {"lean": 30.0, "hf": Vector2(66, 56), "sw": 8.0, "ln": far, "face": "angry"}), {"ln": far * 0.8, "sw": -6.0})
	a["5H"] = Anims.attack(mv["5H"], b, {}, {"hf": Vector2(-60, -10), "hb": Vector2(30, 20), "lean": b.lean - 18.0, "hip": Vector2(-10, b.hip.y + 4), "face": "angry"},
		{"lean": b.lean + 22.0, "hip": Vector2(20, b.hip.y + 8), "ff": Vector2(66, 0), "fb": Vector2(-44, 0), "hf": Vector2(104, 6), "hb": Vector2(-30, 30), "face": "shout", "sq": Vector2(1.08, 0.96)}, {"hf": Vector2(90, 30)})
	a["3H"] = Anims.attack(mv["3H"], b, {}, {"hf": Vector2(-56, 20), "sw": -190.0, "ln": 60.0, "hip": Vector2(-6, -60), "face": "angry"}, {"lean": 40.0, "hip": Vector2(4, -46), "ff": Vector2(60, 0), "fb": Vector2(-46, 0), "hf": Vector2(72, 60), "sw": 6.0, "ln": far + 24.0, "face": "shout"}, {"sw": -14.0, "ln": far})
	a["2H"] = Anims.attack(mv["2H"], b, {}, {"hip": Vector2(-6, -56), "lean": 24.0, "hf": Vector2(16, 60), "face": "angry", "sq": Vector2(1.1, 0.9)}, {"hip": Vector2(6, -92), "lean": -8.0, "head": -12.0, "hf": Vector2(34, -98), "hb": Vector2(-24, 30), "sw": -84.0, "ln": 40.0, "face": "shout", "sq": Vector2(0.92, 1.1)}, {})
	a["6H"] = Anims.attack(mv["6H"], b, {}, {"hf": Vector2(-10, -96), "hb": Vector2(30, -90), "lean": -20.0, "head": -10.0, "hip": Vector2(-4, -90), "face": "angry"}, {"lean": 40.0, "hip": Vector2(18, -66), "ff": Vector2(56, 0), "fb": Vector2(-36, 0), "hf": Vector2(80, 44), "hb": Vector2(88, 30), "face": "shout", "sq": Vector2(1.1, 0.92)}, {})
	a["jL"] = Anims.attack(mv["jL"], b, air, {"hf": Vector2(-10, 0)}, Anims.full(air, {"lean": 18.0, "hf": Vector2(88, 12), "face": "angry"}), {})
	a["jM"] = Anims.attack(mv["jM"], b, air, {"hf": Vector2(-40, -20), "sw": -160.0, "ln": 40.0}, Anims.full(air, {"lean": 16.0, "hf": Vector2(66, 6), "sw": 10.0, "ln": far * 0.85, "face": "shout"}), {"sw": 34.0})
	a["jH"] = Anims.attack(mv["jH"], b, air, {"hf": Vector2(-20, -90), "hb": Vector2(20, -90), "lean": -14.0, "face": "angry"}, Anims.full(air, {"lean": 34.0, "hf": Vector2(74, 50), "hb": Vector2(80, 36), "face": "shout"}), {})
	a["236"] = Anims.attack(mv["236M"], b, {}, {"hf": Vector2(-50, 0), "lean": b.lean - 16.0, "face": "angry"}, {"lean": b.lean + 26.0, "hip": Vector2(10, b.hip.y + 14), "ff": Vector2(56, 0), "hf": Vector2(88, 50), "face": "shout"}, {})
	a["j236"] = Anims.attack(mv["j236"], b, air, {"hf": Vector2(-30, -60), "lean": -14.0}, Anims.full(air, {"lean": 30.0, "hf": Vector2(74, 48), "rot": 14.0 if dark else 0.0, "face": "shout"}), {})
	if dark:
		a["214"] = Anims.attack(mv["214M"], b, {}, {"lean": -10.0, "hip": Vector2(-18, -66), "hf": Vector2(20, 20), "face": "angry"}, {"lean": 50.0, "head": -26.0, "hip": Vector2(26, -66), "ff": Vector2(70, 0), "fb": Vector2(-60, 0), "hf": Vector2(40, 20), "hb": Vector2(52, 10), "face": "shout", "sq": Vector2(1.1, 0.94)}, {})
		a["U"] = Anims.attack(mv["U"], b, {}, {"hf": Vector2(-70, -40), "sw": -170.0, "ln": 50.0, "lean": -14.0, "face": "smug"}, {"lean": 34.0, "hip": Vector2(16, -66), "ff": Vector2(64, 0), "hf": Vector2(80, 10), "sw": 6.0, "ln": 150.0, "face": "shout"}, {"sw": 40.0})
		a["623"] = {"keys": [[5, Anims.full(b, {"hip": Vector2(0, -52), "lean": 34.0, "sq": Vector2(1.14, 0.84), "hf": Vector2(10, 70)}), "o"], [9, Anims.full(b, {"hip": Vector2(8, -94), "lean": -14.0, "head": -14.0, "hf": Vector2(40, -104), "hb": Vector2(-30, 20), "ff": Vector2(20, -10), "fb": Vector2(-20, 4), "face": "shout", "sq": Vector2(0.9, 1.14)}), "i"], [22, Anims.full(b, {"hip": Vector2(4, -90), "lean": -10.0, "hf": Vector2(30, -94), "ff": Vector2(20, -10), "fb": Vector2(-20, -8), "face": "shout"}), "s"], [42, Anims.full(b, air), "s"]]}
	else:
		# Corte de montaje: se aplasta como un fotograma y reaparece
		var thin := Anims.full(b, {"sq": Vector2(0.08, 1.25), "face": "smug"})
		a["214"] = {"keys": [[5, Anims.full(b, {"hf": Vector2(50, -50), "head": -6.0, "face": "smug"}), "o"], [9, thin, "i"], [11, thin, "h"], [15, Anims.full(b, {"sq": Vector2(1.14, 0.94), "face": "smug"}), "o"], [26, b, "s"]]}
		a["623"] = Anims.attack(mv["623M"], b, {}, {"hf": Vector2(20, 60), "lean": 10.0}, {"lean": -8.0, "head": -10.0, "hip": Vector2(0, -90), "hf": Vector2(40, -98), "hb": Vector2(-40, 20), "face": "shout"}, {})
		a["U"] = Anims.attack(mv["U"], b, {}, {"lean": -16.0, "head": -12.0, "hf": Vector2(-30, 40), "hb": Vector2(20, 30), "face": "angry"}, {"lean": 10.0, "head": 10.0, "hoff": Vector2(12, 4), "ff": Vector2(44, 0), "fb": Vector2(-40, 0), "hf": Vector2(-44, 30), "hb": Vector2(-34, 34), "face": "shout"}, {})
	a["throw"] = Anims.attack(mv["throw"], b, {}, {"hb": Vector2(10, 10)}, {"hb": Vector2(98, -10), "hf": Vector2(76, 6), "lean": b.lean + 14.0, "face": "angry"}, {})
	var big := Anims.full(b, {"lean": 8.0, "head": 4.0, "ff": Vector2(54, 0), "fb": Vector2(-50, 0), "hf": Vector2(70, 34), "hb": Vector2(76, 10), "face": "shout"})
	a["super"] = {"keys": [[6, Anims.full(b, {"lean": -18.0, "head": -14.0, "hf": Vector2(-40, -60), "hb": Vector2(40, -70), "face": "angry"}), "o"], [12, Anims.full(b, {"lean": -20.0, "head": -16.0, "hf": Vector2(-44, -64), "hb": Vector2(36, -74), "face": "angry"}), "s"],
		[14, big, "i"], [54, big, "s"], [mv["super"].total(), b, "s"]]}
	c.anims = a
