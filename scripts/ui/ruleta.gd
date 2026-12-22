class_name Ruleta
extends Control
## La ruleta de Fortuna antes de cada asalto y, durante la pelea, la regla que manda.

const R := 206.0

var b: Battle
var host: Puppet                 # Fortuna, que hace de presentadora
var ficha: CharacterData
var clock := 0
var from := 0.0                  # ángulo del que sale la tirada
var to := 0.0
var last_slot := 0


func setup(battle: Battle) -> void:
	b = battle
	ficha = CharacterData.load_by_key("fortuna")
	host = Puppet.new(self, ficha, 0)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Frame dentro de las tiradas, o -1 si ahora no toca ruleta.
func _time() -> int:
	var g := b.game
	var t := g.phase_frame - g.show_frames()
	return t if g.phase == Match.Phase.INTRO and t >= 1 and t <= g.spin_frames() else -1


## Empieza una tirada: calcula dónde tiene que pararse.
func spin(rule: String) -> void:
	from = fposmod(to, TAU)
	var goal := -TAU * Caos.RULES.keys().find(rule) / Caos.RULES.size()
	to = goal + TAU * (ceilf((from - goal) / TAU) + 4.0)


func angle(t: int) -> float:
	var u := clampf(float(t % Caos.SPIN) / Caos.STOP, 0.0, 1.0)
	return lerpf(from, to, 1.0 - pow(1.0 - u, 3.0))


func step() -> void:
	clock += 1
	var t := _time()
	if t >= 0 and t % Caos.SPIN < Caos.STOP:
		# Cada casilla que pasa bajo la aguja hace "tac"
		var slot := int(floorf(angle(t) / TAU * Caos.RULES.size() + 0.5))
		if slot != last_slot: Sfx.play("ui_move", 1.5, -6.0)
		last_slot = slot
	queue_redraw()


func _draw() -> void:
	if b == null:
		return
	var t := _time()
	if t < 0:
		if b.game.phase == Match.Phase.FIGHT or b.game.phase == Match.Phase.INTRO: _badges()
		return
	var turn := t / Caos.SPIN
	var local := t % Caos.SPIN
	var stopped := local >= Caos.STOP
	var all := b.game.spin_frames()
	var a := minf(1.0, t / 10.0) * minf(1.0, (all - t) / 8.0 + 0.05)
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.07, 0.04, 0.06, 0.78 * a))
	var at := Vector2(470, 372 + 60.0 * pow(1.0 - a, 2.0))
	var rule: String = b.game.dealt[mini(turn, b.game.dealt.size() - 1)]
	wheel(self, at, R, angle(t), clock, Caos.RULES.keys().find(rule) if stopped else -1)
	# Fortuna, tirando de la rueda y luego celebrándolo
	var keys: Array = ficha.anims.win.keys if stopped else ficha.anims["5M"].keys
	var pose := FighterView.at_time({"keys": keys}, float(local - Caos.STOP) if stopped else minf(local, 13.0), ficha.anims.idle.keys[0][1])
	if not stopped and local > 22: pose = ficha.anims.idle.keys[0][1]
	Ink.disc(self, Vector2(980, 640), Vector2(120, 16), Color(0, 0, 0, 0.5))
	host.draw(pose, host.body_xform(pose, Vector2(980, 636), -1, 1.35), clock)
	Ink.text_center(self, Vector2(640, 92), "LA RULETA DE FORTUNA", 44, Ink.PAPER, 15)
	if b.game.dealt.size() > 1:
		Ink.text_center(self, Vector2(981, 146), "Asalto decisivo: dos reglas a la vez", 21, Ink.GOLD, 7, Ink.body())
	if stopped:
		var k := minf(1.0, (local - Caos.STOP) / 8.0)
		var info: Array = Caos.RULES[rule]
		Ink.shape(self, PackedVector2Array([Vector2(716, 178), Vector2(1246, 170), Vector2(1240, 296), Vector2(722, 290)]), (info[2] as Color).darkened(0.35), 7.0)
		var pop := 1.0 + 0.4 * (1.0 - k)
		draw_set_transform(Vector2(981, 228), -0.01, Vector2(pop, pop))
		Ink.text_center(self, Vector2.ZERO, "¡" + String(info[0]).to_upper() + "!", 34, Ink.PAPER, 11)
		draw_set_transform(Vector2.ZERO)
		Ink.text_center(self, Vector2(981, 268), info[1], 21, Color("fff3d0"), 6, Ink.body())
	elif t > 20:
		Ink.text_center(self, Vector2(980, 236), "¡Hagan juego!", 34, Ink.GOLD, 10)
	Ink.text_center(self, Vector2(640, 704), "Pulsa un golpe para saltar", 18, Ink.PAPER.darkened(0.15), 7, Ink.body())


## Bajo el reloj, la regla de este asalto.
func _badges() -> void:
	var g := b.game
	var x := 640.0 - (g.rules.size() - 1) * 118.0
	for r: String in g.rules:
		var info: Array = Caos.RULES[r]
		var name_: String = info[0]
		var w := Ink.body().get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x / 2.0 + 26.0
		var o := Vector2(x, 142)
		Ink.shape(self, PackedVector2Array([o + Vector2(-w, -15), o + Vector2(w + 4, -17), o + Vector2(w, 14), o + Vector2(-w - 4, 15)]), (info[2] as Color).darkened(0.38), 5.0)
		icon(self, o + Vector2(-w + 15, 0), r, 0.42)
		Ink.text_center(self, o + Vector2(12, 6), name_, 18, Ink.PAPER, 0, Ink.body())
		x += 236.0


## La rueda. "lit" es la casilla premiada, o -1.
static func wheel(c: CanvasItem, at: Vector2, r: float, ang: float, clock_: int, lit := -1) -> void:
	var ids: Array = Caos.RULES.keys()
	var n := ids.size()
	# Pie
	Ink.shape(c, PackedVector2Array([at + Vector2(-34, r * 0.7), at + Vector2(34, r * 0.7), at + Vector2(78, r + 74), at + Vector2(-78, r + 74)]), Color("6b3a2c"), 7.0)
	Ink.ellipse(c, at, Vector2(r + 25, r + 25), Color("8a5a2c"), 8.0)
	for i in n:
		var mid := ang + TAU * i / n - PI / 2
		var col: Color = Caos.RULES[ids[i]][2]
		if i == lit and Acceso.blink(clock_, 16, 8): col = col.lightened(0.4)
		elif lit >= 0 and i != lit: col = col.darkened(0.45)
		var pts := PackedVector2Array([at])
		for k in 9: pts.append(at + Vector2.from_angle(mid + TAU / n * (k / 8.0 - 0.5)) * r)
		c.draw_colored_polygon(pts, col)
		c.draw_line(at, at + Vector2.from_angle(mid - TAU / n / 2.0) * r, Ink.INK, 5.0)
	for i in n: icon(c, at + Vector2.from_angle(ang + TAU * i / n - PI / 2) * r * 0.68, ids[i], r / 210.0)
	c.draw_arc(at, r, 0, TAU, 64, Ink.INK, 6.0)
	for i in 24:
		var q := at + Vector2.from_angle(TAU * i / 24.0) * (r + 13)
		Ink.dot(c, q, 6.5, Ink.INK)
		Ink.dot(c, q, 4.5, Color("fff0a8") if (Acceso.tick(clock_, 6) + i) % 2 == 0 else Color("c8862c"))
	Ink.ellipse(c, at, Vector2(r * 0.2, r * 0.2), Ink.GOLD, 6.0)
	Puppet.suit(c, at, 5, r / 230.0, ang)
	# Aguja
	Ink.shape(c, PackedVector2Array([at + Vector2(-19, -r - 44), at + Vector2(19, -r - 44), at + Vector2(0, -r + 12)]), Color("d0303a"), 6.0)


## Dibujo de cada regla.
static func icon(c: CanvasItem, at: Vector2, rule: String, z: float) -> void:
	var white := Color("fff8e6")
	Ink.dot(c, at, 36.0 * z, Ink.INK)
	Ink.dot(c, at, 32.0 * z, (Caos.RULES[rule][2] as Color).darkened(0.3))
	var x := Transform2D(0.0, Vector2(z, z), 0.0, at)
	match rule:
		"luna":
			Ink.dot(c, at, 20.0 * z, white)
			Ink.dot(c, x * Vector2(9, -5), 17.0 * z, (Caos.RULES[rule][2] as Color).darkened(0.3))
		"fuego":
			c.draw_colored_polygon(x * PackedVector2Array([Vector2(0, -25), Vector2(12, -6), Vector2(17, 6), Vector2(11, 20), Vector2(-11, 20), Vector2(-17, 5), Vector2(-9, -7), Vector2(-4, 0)]), Color("ffc24a"))
			c.draw_colored_polygon(x * PackedVector2Array([Vector2(1, -3), Vector2(8, 11), Vector2(3, 19), Vector2(-5, 19), Vector2(-7, 9)]), white)
		"tinta":
			c.draw_colored_polygon(x * PackedVector2Array([Vector2(0, -25), Vector2(13, -2), Vector2(15, 9), Vector2(8, 20), Vector2(-8, 20), Vector2(-15, 9), Vector2(-13, -2)]), white)
			c.draw_arc(x * Vector2(0, 7), 8.0 * z, 0.3, 1.8, 8, Color("8a5ac8"), 4.0 * z)
		"tallas":
			for q: Array in [[Vector2(-7, 0), 1.0], [Vector2(15, 11), 0.45]]:
				var o: Vector2 = q[0]
				var s: float = q[1]
				Ink.dot(c, x * (o + Vector2(0, -14) * s), 8.5 * s * z, white)
				c.draw_line(x * (o + Vector2(0, -6) * s), x * (o + Vector2(0, 7) * s), white, 11.0 * s * z)
				for k: float in [-1.0, 1.0]: c.draw_line(x * (o + Vector2(0, 5) * s), x * (o + Vector2(7 * k, 20) * s), white, 6.0 * s * z)
		"hielo":
			for k in 3:
				var d := Vector2.from_angle(PI * k / 3.0 + PI / 6.0)
				c.draw_line(x * (d * -23.0), x * (d * 23.0), white, 5.0 * z)
				for s: float in [-1.0, 1.0]:
					for e: float in [-0.7, 0.7]: c.draw_line(x * (d * 13.0 * s), x * (d * 13.0 * s + (d * s).rotated(e) * 9.0), white, 3.5 * z)
		"aires":
			c.draw_colored_polygon(x * PackedVector2Array([Vector2(0, -25), Vector2(18, -4), Vector2(7, -4), Vector2(7, 10), Vector2(-7, 10), Vector2(-7, -4), Vector2(-18, -4)]), white)
			c.draw_line(x * Vector2(-12, 19), x * Vector2(12, 19), white, 5.0 * z)
		"cambio":
			for s: float in [-1.0, 1.0]:
				c.draw_line(x * Vector2(-14 * s, -8 * s), x * Vector2(8 * s, -8 * s), white, 6.0 * z)
				c.draw_colored_polygon(x * PackedVector2Array([Vector2(6 * s, -18 * s), Vector2(22 * s, -8 * s), Vector2(6 * s, 2 * s)]), white)
		"cristal":
			c.draw_colored_polygon(x * PackedVector2Array([Vector2(-11, -19), Vector2(11, -19), Vector2(21, -6), Vector2(0, 22), Vector2(-21, -6)]), white)
			c.draw_polyline(x * PackedVector2Array([Vector2(-3, -19), Vector2(4, -8), Vector2(-5, 0), Vector2(3, 9), Vector2(0, 20)]), Color("c8464a"), 3.5 * z)
