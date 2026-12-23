class_name Hud
extends Control
## Marcadores del combate: vida, tiempo, tinta, combos y rótulos de cine mudo.

const BAR_W := 452.0

var b: Battle
var ghost := [1.0, 1.0]
var combo_show := [0, 0]         # golpes a mostrar para cada atacante
var combo_dmg := [0, 0]
var combo_age := [999, 999]
var counter_age := [999, 999]
var kime_age := [999, 999]
var perk_cry := {}               # aviso de una mejora: {side, text, age}
var card := {}                   # rótulo central {text, sub, age, life}
var net_info := ""
var net_wait := false
var my_side := -1                # marca "TÚ" en online
var clock := 0
var portraits: Array[Portrait] = []
var lab: TrainingHud
var board: EnsayoHud
var _finale_out := 0
var school: TrialHud
var hurt_shake := [0.0, 0.0]
var speech := {}                 # bocadillo {side, text, age, life}
var script_: Array = []          # diálogo previo al combate


class Portrait extends Node2D:
	## Retrato animado "a cuatros": se redibuja cada 4 frames o al cambiar de cara.
	var f: Fighter
	var side := 0
	var puppet: Puppet
	var view: FighterView         # para parpadear a la vez que el cuerpo
	var face := ""
	var clock := 0
	var xray := false

	func setup(fighter: Fighter, i: int, palette: int) -> void:
		f = fighter
		side = i
		puppet = Puppet.new(self, f.data, palette)
		position = Vector2(66 if i == 0 else 1214, 62)

	func _place() -> Transform2D:
		var z: float = f.data.rig.get("face", 0.82)
		return Transform2D(0.0, Vector2(z if side == 0 else -z, z), 0.0, Vector2(0, f.data.rig.get("face_y", 5.0)))

	func step(t: int) -> void:
		var now := "smug" if f.data.key in ["morvane", "voltia", "flambe"] else "calm"
		if f.in_hitstun(): now = "hurt"
		elif f.state in [Fighter.St.KO, Fighter.St.DOWN]: now = "ko"
		elif f.state == Fighter.St.WIN: now = "happy"
		elif f.hp < f.data.hp * 0.3: now = "angry"
		var bones := view.xray()
		if bones or bones != xray or now != face or (t + side * 2) % 4 == 0:
			face = now
			xray = bones
			clock = t
			queue_redraw()

	func _draw() -> void:
		Ink.ellipse(self, Vector2.ZERO, Vector2(53, 53), Ink.GOLD, 6.0)
		if xray:
			# Electrocutado: fondo de chispazo y calavera
			var hot := Acceso.blink(clock, 4, 2, false)
			Ink.ellipse(self, Vector2.ZERO, Vector2(44, 44), Color("ffe45c") if hot else Color("6fb4ff"), 4.0)
			draw_set_transform_matrix(_place())
			puppet.skull()
			draw_set_transform_matrix(Transform2D.IDENTITY)
			for k in 3:
				var a := clock * 0.9 + k * TAU / 3.0
				Ink.bolt(self, Vector2.from_angle(a) * 40.0, Vector2.from_angle(a + 0.35) * 66.0, 7.0, Acceso.tick(clock, 2) + k * 11, 4.0, Color("6fb4ff") if hot else Color("ffe45c"))
			return
		Ink.ellipse(self, Vector2.ZERO, Vector2(44, 44), {"morvane": Color("6b5a52"), "osario": Color("71806a")}.get(f.data.key, Color("3a2c30")), 4.0)
		draw_set_transform_matrix(_place())
		puppet.head(face, clock)


func setup(battle: Battle) -> void:
	b = battle
	for i in 2:
		var p := Portrait.new()
		p.setup(b.game.fighters[i], i, b.tints[i])
		p.view = b.views[i]
		add_child(p)
		portraits.append(p)
	if b.training:
		lab = TrainingHud.new()
		lab.b = b
		add_child(lab)
		if b.training.ensayo:
			board = EnsayoHud.new()
			board.b = b
			add_child(board)
		if b.training.trial:
			school = TrialHud.new()
			school.b = b
			add_child(school)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func say(side: int, text: String, life: int) -> void:
	speech = {"side": side, "text": text, "age": 0, "life": life}


## Diálogo de la presentación: lo marca el reloj del combate, así se puede saltar.
func _talk() -> void:
	var t := b.game.phase_frame - Match.SHOW_TALK
	if b.game.show_frames() == 0 or b.game.phase != Match.Phase.INTRO:
		return
	if b.game.phase_frame > b.game.show_frames():
		speech = {}
		return
	if t >= 0:
		if script_.is_empty():
			script_ = Encuentros.talk(b.duel, b.game.fighters[0].data.key) if b.duel != "" else Voces.talk(b.game.fighters[0].data.key, b.game.fighters[1].data.key)
		var line: Array = script_[mini(1, t / Match.SHOW_LINE)]
		if speech.is_empty() or speech.text != line[1] or speech.side != line[0]:
			say(line[0], line[1], Match.SHOW_LINE + 2)


## El cartel del encuentro, abajo: no tapa la escena.
func _billing() -> void:
	var t := b.game.phase_frame - 10
	var k := minf(1.0, t / 12.0) * clampf((180.0 - t) / 12.0, 0.0, 1.0)
	var title: String = Encuentros.LIST[b.duel].title
	var w := maxf(300.0, Ink.display().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x + 90.0) * k
	Ink.shape(self, PackedVector2Array([Vector2(640 - w / 2, 610), Vector2(640 + w / 2 + 8, 607), Vector2(640 + w / 2, 678), Vector2(640 - w / 2 - 8, 680)]), Color("2b2024"), 6.0)
	if k < 0.95: return
	draw_rect(Rect2(640 - w / 2 + 8, 616, w - 16, 56), Ink.GOLD, false, 2.0)
	Ink.text_center(self, Vector2(640, 633), "ENCUENTRO ESPECIAL", 15, Color("ffd97a"), 0, Ink.body())
	Ink.text_center(self, Vector2(640, 663), title, 31, Ink.PAPER, 0)


func show_card(text: String, sub: String, life: int) -> void:
	card = {"text": text, "sub": sub, "age": 0, "life": life}


func handle(e: Dictionary) -> void:
	match e.type:
		"round_start":
			ghost = [1.0, 1.0]
		"move":
			if e.id == "taunt":
				say(e.fighter, Voces.taunt(b.game.fighters[e.fighter].data.key), 80)
		"round_card":
			if not b.game.training:
				var last: bool = b.game.wins[0] == b.game.need - 1 and b.game.wins[1] == b.game.need - 1
				if b.mode == "demo": show_card("EXHIBICIÓN", "%s  contra  %s" % [b.game.fighters[0].data.display_name.capitalize(), b.game.fighters[1].data.display_name.capitalize()], 92)
				elif not b.tower.is_empty(): show_card("PISO %d" % b.tower.floor, Caos.title(b.game.rules) if not b.game.rules.is_empty() else {"giant": "¡Guardián!", "mirror": "Contra tu reflejo", "boss": "La cabina del Proyeccionista"}.get(b.tower.kind, b.game.fighters[1].data.display_name.capitalize()), 92)
				else: show_card("ÚLTIMA SESIÓN" if b.game.boss else "RONDA FINAL" if last else "RONDA %d" % e.round, Caos.title(b.game.rules) if b.game.chaos else "%s  contra  %s" % [b.game.fighters[0].data.display_name.capitalize(), b.game.fighters[1].data.display_name.capitalize()], 92)
		"fight":
			if not b.game.training:
				show_card("¡EN GUARDIA!", "", 44)
		"round_end" when b.finale > 0: pass     # habla el cierre de película
		"round_end":
			var t := "K.O." if e.how == "ko" else "TIEMPO"
			if e.winner < 0: t = "DOBLE K.O." if e.how == "ko" else "EMPATE"
			var s := ""
			if e.winner >= 0:
				s = "¡Victoria impecable!" if e.perfect else "Vence " + b.game.fighters[e.winner].data.display_name.capitalize()
			show_card(t, s, 98)     # se quita a tiempo de ver la celebración
		"hit": hurt_shake[e.fighter] = 7.0 * Acceso.shake()
		"counter": counter_age[e.fighter] = 0
		"kime": kime_age[e.fighter] = 0
		"perk": perk_cry = {"side": e.fighter, "text": {"as": "¡AS!", "saludo": "¡HOLA!", "red": "¡A LA RED!"}[e.id], "age": 0}


func step() -> void:
	clock += 1
	for i in 2:
		var f := b.game.fighters[i]
		var r := float(f.hp) / f.data.hp
		if f.combo_hits == 0 or ghost[i] < r:
			ghost[i] = move_toward(ghost[i], r, 0.012) if ghost[i] > r else r
		hurt_shake[i] *= 0.8
		combo_age[i] += 1
		counter_age[i] += 1
		kime_age[i] += 1
		var o := b.game.fighters[1 - i]
		if o.combo_hits >= 2:
			if combo_show[i] != o.combo_hits:
				combo_age[i] = 0
			combo_show[i] = o.combo_hits
			combo_dmg[i] = o.combo_damage
	if not perk_cry.is_empty():
		perk_cry.age += 1
		if perk_cry.age > 60: perk_cry = {}
	if not card.is_empty():
		card.age += 1
		if card.age >= card.life:
			card = {}
	_talk()
	if not speech.is_empty():
		speech.age += 1
		var n := int(speech.age * 1.4)
		if speech.age % 4 == 0 and n < speech.text.length() and speech.text[n] not in [" ", ".", ","]:
			Sfx.play("voz", _pitch(n) * (0.9 + 0.025 * (speech.text.unicode_at(n) % 9)), -5.0)
		if speech.age >= speech.life:
			speech = {}
	for p in portraits:
		p.step(clock)
	if lab:
		lab.step(clock)
	if school:
		school.step(clock)
	if board:
		board.step(clock)
	queue_redraw()


## Filomena pone dos voces, y al muñeco se le mueve la boca con la suya.
func _pitch(n: int) -> float:
	var who: String = b.game.fighters[speech.side].data.key
	var cut: int = speech.text.find(" — ")
	if cut > 0 and n < cut and b.dolls[speech.side]:
		b.dolls[speech.side].talk = 6
		return Voces.PITCH["astilla"]
	return Voces.PITCH[who]


func _draw() -> void:
	if b == null:
		return
	for i in 2:
		_side(i)
	_timer()
	for i in 2:
		_combo(i)
	if not b.tower.is_empty(): _climb()
	if not speech.is_empty():
		_speech()
	if b.mode == "demo":
		if Acceso.blink(clock, 90, 62): Ink.text_center(self, Vector2(640, 640), "Pulsa cualquier botón", 27, Color("ffd97a"), 10)
	if b.duel != "" and b.game.show_frames() > 0 and b.game.phase == Match.Phase.INTRO and b.game.phase_frame in range(10, 190): _billing()
	if b.mode != "demo" and b.game.phase == Match.Phase.INTRO and b.game.phase_frame > 20 and b.game.phase_frame < b.game.show_frames():
		Ink.text_center(self, Vector2(640, 700), "Pulsa un golpe para saltar", 19, Ink.PAPER, 8, Ink.body())
	if net_info != "":
		_net()
	if b.finale > 0:
		_finale(b.finale)
	if not card.is_empty():
		_card()


func _mx(i: int, x: float) -> float:
	return x if i == 0 else 1280.0 - x


## Barra inclinada; "a" y "z" son fracciones medidas desde el centro de la pantalla.
func _bar(i: int, x0: float, w: float, y: float, h: float, a: float, z: float, col: Color, skew := 12.0) -> PackedVector2Array:
	var xa := x0 + w * (1.0 - z)
	var xz := x0 + w * (1.0 - a)
	return PackedVector2Array([Vector2(_mx(i, xa + skew), y), Vector2(_mx(i, xz + skew), y), Vector2(_mx(i, xz), y + h), Vector2(_mx(i, xa), y + h)])


func _side(i: int) -> void:
	var f := b.game.fighters[i]
	var pal: Dictionary = b.views[i].puppet.pal
	var off: Vector2 = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * float(hurt_shake[i])
	draw_set_transform(off)
	var hp := clampf(float(f.hp) / f.data.hp, 0.0, 1.0)
	# Marco
	Ink.shape(self, _bar(i, 106, BAR_W + 10, 32, 36, 0, 1, Ink.INK), Color("2b2024"), 9.0)
	Ink.stroke(self, _bar(i, 106, BAR_W + 10, 32, 36, 0, 1, Ink.INK), 3.0, Ink.GOLD)
	if ghost[i] > hp:
		draw_colored_polygon(_bar(i, 111, BAR_W, 38, 24, 0, ghost[i], Ink.INK, 8.0), Color("b5432f"))
	if hp > 0.002:
		var col := Color("d8b04c")
		if f.burn > 0 and Acceso.blink(clock, 8, 4):
			col = Color("f08a3a")
		if hp < 0.3:
			col = Color("a8322f").lerp(Color("e0683a"), 0.5 + 0.5 * sin(clock * (0.2 if not Acceso.soft() else 0.05)))
		draw_colored_polygon(_bar(i, 111, BAR_W, 38, 24, 0, hp, Ink.INK, 8.0), col)
		draw_colored_polygon(_bar(i, 113, BAR_W, 41, 6, 0, hp, Ink.INK, 2.0), col.lightened(0.42))
	draw_set_transform(Vector2.ZERO)
	# Nombre y rondas
	var name_ := f.data.display_name
	var fw := Ink.body().get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x
	Ink.text(self, Vector2(130 if i == 0 else 1150 - fw, 96), name_, 23, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Ink.body())
	if f.origin.second:
		# Dos actos: dos fotogramas, que se queman al caer cada forma
		for k in 2:
			var o := Vector2(_mx(i, (548 if b.game.boss else 462) - k * 40), 90)
			var first := f.data.second != null
			var alive := (first and f.hp > 0) if k == 0 else (first or f.hp > 0)
			Ink.shape(self, PackedVector2Array([o + Vector2(-15, -11), o + Vector2(15, -11), o + Vector2(15, 11), o + Vector2(-15, 11)]), Color("3a2c30"), 4.0)
			draw_rect(Rect2(o + Vector2(-9, -7), Vector2(18, 14)), (Color("ffe9a0") if k == 0 else Color("b066ff")) if alive else Color("1c1417"))
	for k in (b.game.need if not b.game.boss and b.tower.is_empty() else 0):
		var at := Vector2(_mx(i, 548 - k * 34) if b.game.need < 3 else _mx(i, 556 - k * 29), 90)
		Ink.shape(self, Ink.star(at, 6.5, 14.0 if b.game.need < 3 else 12.5, 5, -PI / 2), Ink.GOLD if b.game.wins[i] > k else Color("3a2c30"), 4.5)
	# Cargas de velocidad: tres rayos que se van llenando
	for k in f.data.charge_max / Fighter.CHARGE:
		var u := clampf(float(f.charge - k * Fighter.CHARGE) / Fighter.CHARGE, 0.0, 1.0)
		var o := Vector2(_mx(i, 462 - k * 38), 94)
		var z := PackedVector2Array([o + Vector2(2, -19), o + Vector2(-13, 3), o + Vector2(-3, 3), o + Vector2(-9, 20), o + Vector2(13, -5), o + Vector2(3, -5), o + Vector2(13, -19)])
		var lit := u >= 1.0
		if f.data.key == "misiva":
			# Una huella: Remite listo para otra carrera
			var paw: Color = Color("ffd95c") if lit else Color("2b2024").lerp(Color("c0793a"), u * 0.75)
			Ink.ellipse(self, o + Vector2(0, 6), Vector2(10, 8), paw, 4.0)
			for q: Vector2 in [Vector2(-11, -5), Vector2(-4, -12), Vector2(5, -12), Vector2(12, -5)]: Ink.ellipse(self, o + q, Vector2(4.5, 5.5), paw, 3.5)
			continue
		Ink.shape(self, z, Color("ffe45c") if lit and clock % 50 > 4 else Color("2b2024").lerp(Color("5aa2f5"), u * 0.75), 3.5)
	# Placas de roca
	for k in f.data.plates_max:
		# Si ya hay rayos, cartas o fotogramas, las placas van detrás
		var o := Vector2(_mx(i, 462 - k * 32 - f.data.charge_max / Fighter.CHARGE * 38 - (40 if f.data.key == "fortuna" else 0) - (80 if f.origin.second else 0)), 94)
		var slab := PackedVector2Array([o + Vector2(-9, -15), o + Vector2(6, -17), o + Vector2(12, -4), o + Vector2(8, 14), o + Vector2(-6, 17), o + Vector2(-12, 3)])
		Ink.shape(self, slab, Color("c98a55") if f.plates > k else Color("3a2c30"), 4.0)
		if f.plates > k:
			draw_line(o + Vector2(-5, -10), o + Vector2(4, -11), Color("ead9bd"), 3.0)
	if f.doll:
		# Lo que aguanta Don Astilla, o lo que le falta para volver
		var u := float(f.doll.hp) / f.doll.data.hp
		var fixing := f.doll.broken()
		if fixing: u = clampf(float(f.doll.frame) / Doll.REPAIR, 0.0, 1.0)
		Ink.shape(self, _bar(i, 330, 170, 106, 12, 0, 1, Ink.INK, 5.0), Color("2b2024"), 5.0)
		var wood := Color("8a7a70") if fixing else (Color("d9a066") if u > 0.35 or Acceso.blink(clock, 16, 8, false) else Color("e0683a"))
		draw_colored_polygon(_bar(i, 332, 166, 108, 8, 0, maxf(0.03, u), Ink.INK, 4.0), wood)
		var tag := "ROTO" if fixing else "ASTILLA"
		var dw := Ink.body().get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		Ink.text(self, Vector2(_mx(i, 322) - dw if i == 0 else 958.0, 118), tag, 16, Color("f0cf9a") if not fixing else Color("f0a090"), HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Ink.body())
	if f.data.key == "fortuna":
		# La carta que tiene cargada
		var o := Vector2(_mx(i, 462), 93)
		Ink.shape(self, PackedVector2Array([o + Vector2(-13, -18), o + Vector2(13, -18), o + Vector2(13, 18), o + Vector2(-13, 18)]), Color("fbf5e6") if f.card > 0 else Color("3a2c30"), 4.5)
		if f.card > 0: Puppet.suit(self, o, f.card, 0.55)
	if f.power > 0:
		# Hambre de Sombra: lo que le queda
		var u := float(f.power) / Fighter.HUNGER_TIME
		Ink.shape(self, _bar(i, 330, 170, 106, 12, 0, 1, Ink.INK, 5.0), Color("2b2024"), 5.0)
		draw_colored_polygon(_bar(i, 332, 166, 108, 8, 0, maxf(0.03, u), Ink.INK, 4.0), Color("c23a4a"))
		var hw := Ink.body().get_string_size("HAMBRE", HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		Ink.text(self, Vector2(262 if i == 0 else 1018 - hw, 118), "HAMBRE", 16, Color("f0a090"), HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Ink.body())
	# Medidor de tinta: dos frascos de 50
	var y := 668.0
	for k in 2:
		var x0 := 44.0 + k * 168.0
		var fillv := clampf((f.meter - k * 50.0) / 50.0, 0.0, 1.0)
		var full_ := fillv >= 1.0
		Ink.shape(self, PackedVector2Array([Vector2(_mx(i, x0), y), Vector2(_mx(i, x0 + 156), y), Vector2(_mx(i, x0 + 148), y + 22), Vector2(_mx(i, x0 - 8), y + 22)]), Color("2b2024"), 7.0)
		if fillv > 0.01:
			var col: Color = pal.glow.darkened(0.35)
			if full_: col = pal.glow.darkened(0.05).lerp(pal.glow.lightened(0.35), 0.5 + 0.5 * sin(clock * 0.15 + k))
			var w := 156.0 * fillv
			draw_colored_polygon(PackedVector2Array([Vector2(_mx(i, x0 + 1), y + 3), Vector2(_mx(i, x0 + maxf(2, w - 2)), y + 3), Vector2(_mx(i, x0 + maxf(2, w - 9)), y + 19), Vector2(_mx(i, x0 - 5), y + 19)]), col)
	var tw := Ink.body().get_string_size("TINTA", HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	Ink.text(self, Vector2(38 if i == 0 else 1242 - tw, 660), "TINTA", 18, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Ink.body())


## En la Torre: el piso bajo el reloj y lo que lleva puesto cada uno.
func _climb() -> void:
	Ink.text_center(self, Vector2(640, 142), "PISO %d" % b.tower.floor, 21, Color("ffd97a"), 8)
	for i in 2:
		var bag: Dictionary = b.tower.sides[i].perks
		var n := 0
		for id: String in bag:
			Iconos.badge(self, id, bag[id], Vector2(_mx(i, 142 + (n % 13) * 31), 142 + (n / 13) * 33), 0.38)
			n += 1
	if not perk_cry.is_empty():
		var k := minf(1.0, perk_cry.age / 6.0)
		var who: int = perk_cry.side
		_tilted(Vector2(_mx(who, 190), 226), -0.07 if who == 0 else 0.07, perk_cry.text, int(38 + 26 * (1.0 - k)), Color("ffd75e"))


func _timer() -> void:
	var c := Vector2(640, 58)
	Ink.shape(self, Ink.star(c, 47, 56, 16, clock * 0.004), Ink.GOLD, 6.0)
	Ink.ellipse(self, c, Vector2(41, 41), Color("2b2024"), 5.0)
	var s := "--" if b.game.training else str(ceili(maxf(0, b.game.timer) / 60.0))
	var low := not b.game.training and b.game.timer < 600
	Ink.text_center(self, c + Vector2(0, 14), s, 38, Color("e0683a") if low and Acceso.blink(clock, 30, 15) else Ink.PAPER, 6)


func _combo(i: int) -> void:
	var live := b.game.fighters[1 - i].combo_hits >= 2
	if counter_age[i] < 50:
		var k := minf(1.0, counter_age[i] / 6.0)
		_tilted(Vector2(_mx(i, 190), 196), -0.07 if i == 0 else 0.07, "¡CONTRA!", int(38 + 26 * (1.0 - k)), Color("e0683a"))
	if kime_age[i] < 46:
		var k := minf(1.0, kime_age[i] / 6.0)
		_tilted(Vector2(_mx(i, 176), 158), -0.07 if i == 0 else 0.07, "¡KIME!", int(36 + 24 * (1.0 - k)), Color("f3a0b8"))
	if combo_show[i] < 2 or (not live and combo_age[i] > 75):
		if not live: combo_show[i] = 0
		return
	var pop := 1.0 + 0.45 * maxf(0.0, 1.0 - combo_age[i] / 7.0)
	# En entrenamiento la columna izquierda la ocupan las entradas.
	var at := Vector2(_mx(i, 232 if b.training else 176), 290 if b.training else 268)
	_tilted(at, -0.09 if i == 0 else 0.09, str(combo_show[i]), int(82 * pop), b.views[i].puppet.pal.glow.lightened(0.2))
	_tilted(at + Vector2(0, 38), -0.09 if i == 0 else 0.09, "GOLPES", 26, Ink.PAPER)
	_tilted(at + Vector2(0, 66), -0.09 if i == 0 else 0.09, "%d daño" % combo_dmg[i], 20, Ink.PAPER.darkened(0.12))


## Bocadillo de cómic: el texto va saliendo letra a letra.
func _speech() -> void:
	var i: int = speech.side
	var f := b.game.fighters[i]
	var size_ := 25 if board == null else 20
	var width := 500.0 if board == null else 640.0
	var box := Ink.body().get_multiline_string_size(speech.text, HORIZONTAL_ALIGNMENT_LEFT, width, size_)
	var pop := minf(1.0, speech.age / 6.0)
	pop = pop * (1.0 + 0.25 * (1.0 - pop)) * minf(1.0, (speech.life - speech.age) / 5.0)
	if pop < 0.05:
		return
	# Sobre la cabeza de quien habla, sin salirse de la pantalla
	var screen := (b.views[i].f.pos + Vector2(0, {"toki": -312.0, "morvane": -285.0, "salitre": -258.0, "lumen": -330.0, "umbra": -375.0, "fortuna": -250.0, "misiva": -248.0}.get(f.data.key, -245.0) * f.size) - b.cam.position) * b.zoom + Vector2(640, 360)
	var w := box.x + 52.0
	var h := box.y + 34.0
	var x := clampf(screen.x - w * (0.35 if i == 0 else 0.65), 24.0, 1256.0 - w)
	var y := clampf(screen.y - h - 34.0, 112.0, 420.0) if board == null else 234.0
	var foot := Vector2(clampf(screen.x, x + 40, x + w - 40), y + h)
	draw_set_transform(foot, 0.0, Vector2(pop, pop))
	var o := Vector2(x, y) - foot
	Ink.shape(self, PackedVector2Array([Vector2(-15, -8), Vector2(15, -8), Vector2(6 if i == 0 else -6, 26)]), Color("f6efda"), 6.0)
	var r := 20.0
	var pts: Array = []
	for q: Array in [[o + Vector2(r, r), PI], [o + Vector2(w - r, r), PI * 1.5], [o + Vector2(w - r, h - r), 0.0], [o + Vector2(r, h - r), PI * 0.5]]:
		for k in 5: pts.append((q[0] as Vector2) + Vector2.from_angle(q[1] + k * PI / 8.0) * r)
	Ink.shape(self, PackedVector2Array(pts), Color("f6efda"), 6.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-12, -10), Vector2(12, -10), Vector2(9, -1), Vector2(-9, -1)]), Color("f6efda"))
	draw_multiline_string(Ink.body(), o + Vector2(26, 17 + Ink.body().get_ascent(size_)), speech.text.left(int(speech.age * 1.4) + 1), HORIZONTAL_ALIGNMENT_LEFT, width, size_, -1, Ink.INK)
	draw_set_transform(Vector2.ZERO)


func _tilted(at: Vector2, ang: float, s: String, sz: int, col: Color) -> void:
	draw_set_transform(at, ang)
	Ink.text_center(self, Vector2.ZERO, s, sz, col, maxi(6, sz / 5))
	draw_set_transform(Vector2.ZERO)


## Cierre clásico: el iris se cierra sobre quien ha ganado, y «FIN».
func _finale(t: int) -> void:
	var w := b.game.fighters[maxi(0, b.game.round_winner)]
	var at := (w.pos + Vector2(0, -150) - b.cam.position) * b.zoom + Vector2(640, 360)
	var r := 0.0
	if b.over:
		_finale_out = mini(_finale_out + 1, 40)
		r = 900.0 * _finale_out / 40.0
	elif t < 34: return
	elif t < 84: r = lerpf(900.0, 190.0, FighterView.ease_t("s", (t - 34) / 50.0))
	elif t < 128: r = 190.0 + 5.0 * sin(t * 0.2)
	elif t < 146: r = 190.0 * (1.0 - (t - 128) / 18.0)
	for p in portraits: p.visible = r > 620.0
	if r > 1.0:
		draw_arc(at, r + 800.0, 0, TAU, 72, Color("120c0f"), 1600.0)
		draw_arc(at, r, 0, TAU, 72, Ink.GOLD, 5.0)
	else:
		draw_rect(Rect2(0, 0, 1280, 720), Color("120c0f"))
	if t > 154 and not b.over:
		var k := minf(1.0, (t - 154) / 10.0)
		draw_rect(Rect2(330, 210, 620, 300), Color(Ink.GOLD, k), false, 4.0)
		draw_rect(Rect2(342, 222, 596, 276), Color(Ink.GOLD, k), false, 1.5)
		Ink.text_center(self, Vector2(640, 402), "FIN", 150, Color(Ink.PAPER, k), 0)
		Ink.text_center(self, Vector2(640, 466), w.data.display_name.capitalize() + ", en una producción Umbra & Lumen", 22, Color(Ink.GOLD, k), 0, Ink.body())


## Rótulo de película muda.
func _card() -> void:
	var a := minf(1.0, card.age / 7.0) * minf(1.0, (card.life - card.age) / 7.0)
	var h := (92.0 if card.sub == "" else 118.0) * a
	var cy := 400.0 if board else (356.0 if school else 300.0)      # en los retos, por debajo de la tira de pasos
	draw_rect(Rect2(0, cy - h, 1280, h * 2), Color(Ink.INK, 0.90))
	for s: float in [-1.0, 1.0]:
		draw_line(Vector2(0, cy + s * (h - 10)), Vector2(1280, cy + s * (h - 10)), Ink.GOLD, 4.0)
		draw_line(Vector2(0, cy + s * (h - 19)), Vector2(1280, cy + s * (h - 19)), Ink.GOLD, 1.5)
	if a < 0.6:
		return
	var pop := 1.0 + 0.35 * maxf(0.0, 1.0 - (card.age - 4) / 8.0)
	draw_set_transform(Vector2(640, cy + (30 if card.sub == "" else 16)), -0.015, Vector2(pop, pop))
	Ink.text_center(self, Vector2.ZERO, card.text, 92, Ink.PAPER, 0)
	draw_set_transform(Vector2.ZERO)
	if card.sub != "":
		Ink.text_center(self, Vector2(640, cy + 72), card.sub, 28, Ink.GOLD, 0, Ink.body())


func _net() -> void:
	Ink.text_center(self, Vector2(640, 700), net_info, 17, Color.WHITE, 7, Ink.body())
	if my_side >= 0:
		Ink.text_center(self, Vector2(66 if my_side == 0 else 1214, 142), "TÚ", 22, Ink.GOLD, 8)
	if net_wait:
		draw_rect(Rect2(440, 330, 400, 60), Color(Ink.INK, 0.9))
		draw_rect(Rect2(445, 335, 390, 50), Ink.GOLD, false, 2.0)
		Ink.text_center(self, Vector2(640, 369), "Esperando al rival…", 24, Ink.PAPER, 0, Ink.body())
