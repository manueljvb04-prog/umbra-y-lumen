class_name Atrezo
extends RefCounted
## Lo que cambia en el escenario cuando pelea una pareja con historia en casa de uno de los
## dos. Cada pieza: [profundidad, quién la pinta, cada cuántos frames]. Solo es decorado.

const PIECES := {
	"aurelio+morvane": {"castillo": [0.93, "eclipse", 3], "catedral": [0.46, "sunbeam", 3]},
	"salitre+fortuna": {"muelle": [0.62, "fleet", 2], "casino": [0.33, "tables", 0]},
	"voltia+toki": {"ciudad": [0.5, "statue", 4], "ladera": [0.1, "finish", 3]},
	"osario+kaze": {"cementerio": [0.34, "grave", 3], "dojo": [0.05, "altar", 3]},
	"flambe+filomena": {"circo": [0.05, "buckets", 0], "teatro": [0.05, "buckets", 0]},
	"misiva+voltia": {"correos": [0.38, "telegrams", 3], "ciudad": [0.05, "mailbox", 3]},
	"misiva+toki": {"correos": [0.38, "pending", 0], "ladera": [0.16, "letter", 0]},
	"morvane+osario": {"cementerio": [0.34, "reserved", 0], "catedral": [0.05, "coffin", 0]},
	"kaze+toki": {"ladera": [0.18, "belt", 4], "dojo": [0.3, "pupil", 4]},
}


## Cuelga la pieza en su sitio. Devuelve false si esa pareja no tiene nada aquí.
static func dress(s: Stage, pair: String, id: String) -> bool:
	if not PIECES.has(pair) or not PIECES[pair].has(id): return false
	var p: Array = PIECES[pair][id]
	var kit: GDScript = Atrezo
	var l := s.layer(p[0], func(c: Stage.Layer) -> void: kit.call("_" + p[1], c, s), p[2])
	# Detrás de todo lo que esté más cerca que ella
	for q in s.layers:
		if q != l and (q.depth < p[0] or q == s.back):
			s.move_child(l, q.get_index())
			break
	return true


static func _sign(c: CanvasItem, at: Vector2, text: String, size_: int, col := Color("f1e6c8"), ink := Color("6a5648")) -> void:
	var w := Ink.display().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x + 26.0
	Stage.box(c, at.x - w / 2, at.y - size_ * 0.95, w, size_ * 1.4, col, 3.0, 0.4)
	Ink.text_center(c, at + Vector2(0, size_ * 0.12), text, size_, ink, 0)


## Morvane ya ha empezado: un mordisco de sombra en el sol de Aurelio.
static func _eclipse(c: Stage.Layer, s: Stage) -> void:
	var at := Vector2(-170, -262)
	var slide := 46.0 + 10.0 * sin(s.clock * 0.01)
	Ink.disc(c, at + Vector2(slide, -slide * 0.5), Vector2(84, 84), Color("6b5578"))
	c.draw_arc(at + Vector2(slide, -slide * 0.5), 84, PI * 0.6, PI * 1.6, 30, Color(1.0, 0.9, 0.65, 0.7), 4.0)
	for k: float in [-1.0, 1.0]: c.draw_colored_polygon(PackedVector2Array([at + Vector2(slide + k * 34 - 12, -slide * 0.5 - 74), at + Vector2(slide + k * 62, -slide * 0.5 - 128), at + Vector2(slide + k * 34 + 14, -slide * 0.5 - 66)]), Color("6b5578"))


## Aurelio se ha traído un poco de mañana.
static func _sunbeam(c: Stage.Layer, s: Stage) -> void:
	var a := 0.34 + 0.06 * sin(s.clock * 0.03)
	c.draw_polygon(PackedVector2Array([Vector2(-60, -400), Vector2(60, -400), Vector2(-150, 60), Vector2(-430, 60)]), PackedColorArray([Color(1.0, 0.86, 0.5, a), Color(1.0, 0.86, 0.5, a), Color(1.0, 0.86, 0.5, 0.04), Color(1.0, 0.86, 0.5, 0.04)]))
	for i in 12:
		var u := fposmod(Ink.noise(i) + s.clock * 0.0015, 1.0)
		Ink.dot(c, Vector2(lerpf(0, -290, u) + (Ink.noise(i * 3) - 0.5) * 160 * u, lerpf(-380, 20, u)), 2.4, Color(1.0, 0.95, 0.75, 0.8 * sin(u * PI)))


## Los tres barcos, fondeados con la bandera de la casa.
static func _fleet(c: Stage.Layer, s: Stage) -> void:
	for i in 3:
		var at := Vector2(-190 + i * 190.0, -96 + 4.0 * sin(s.clock * 0.03 + i * 1.7))
		var col: Color = [Color("a86a5e"), Color("7d8f70"), Color("6d8793")][i]
		c.draw_set_transform(at, sin(s.clock * 0.026 + i) * 0.04)
		c.draw_line(Vector2(0, 0), Vector2(0, -126), Color("6f6a5e"), 6.0)
		var f := PackedVector2Array([Vector2(0, -126), Vector2(52, -120 + 4 * sin(s.clock * 0.1 + i)), Vector2(50, -88 + 4 * sin(s.clock * 0.1 + i)), Vector2(0, -92)])
		Stage.form(c, Array(f), Color("8a3a5a"), 2.5, 0.3)
		c.draw_colored_polygon(PackedVector2Array([Vector2(25, -118), Vector2(35, -106), Vector2(25, -94), Vector2(15, -106)]), Color("f0dcae"))
		Stage.round_form(c, [Vector2(-74, -14), Vector2(-30, -6), Vector2(40, -6), Vector2(82, -20), Vector2(62, 26), Vector2(-56, 26)], col, 3)
		Ink.text_center(c, Vector2(2, 15), ["I", "II", "III"][i], 20, Color("f0e4c8"), 0)
		c.draw_set_transform(Vector2.ZERO)


## Mesas de póquer con proa.
static func _tables(c: Stage.Layer, _s: Stage) -> void:
	for i in 3:
		var x := -430.0 + i * 430.0
		var col: Color = [Color("a86a5e"), Color("7d8f70"), Color("6d8793")][i]
		Stage.round_form(c, [Vector2(x - 150, -100), Vector2(x - 70, -86), Vector2(x + 80, -86), Vector2(x + 168, -108), Vector2(x + 118, -26), Vector2(x - 108, -26)], col, 3.5)
		c.draw_line(Vector2(x - 138, -78), Vector2(x + 146, -84), Color("f0e4c8"), 6.0)
		Ink.disc(c, Vector2(x + 4, -98), Vector2(132, 17), Color("7da88e"))
		for k in 4: c.draw_colored_polygon(PackedVector2Array([Vector2(x - 70 + k * 40, -100), Vector2(x - 50 + k * 40, -106), Vector2(x - 38 + k * 40, -100), Vector2(x - 58 + k * 40, -94)]), Color("f8f0dc"))
		c.draw_line(Vector2(x - 20, -106), Vector2(x - 20, -196), Color("8a6a4a"), 7.0)
		Stage.form(c, [Vector2(x - 14, -192), Vector2(x + 54, -130), Vector2(x - 14, -124)], Color("e2dcc6"), 3)


## En la ciudad del mañana le han hecho una estatua. Con casco de obra.
static func _statue(c: Stage.Layer, s: Stage) -> void:
	var o := Vector2(0, 70)
	var rock := Color("93a0b0")
	Stage.box(c, o.x - 90, -40, 180, 700, Color("6f83a0"), 0)
	Stage.round_form(c, [o + Vector2(-60, -108), o + Vector2(-66, -330), o + Vector2(-50, -366), o + Vector2(50, -366), o + Vector2(66, -330), o + Vector2(60, -108)], rock, 3, 0.2)
	Stage.form(c, [o + Vector2(-56, -292), o + Vector2(56, -292), o + Vector2(50, -274), o + Vector2(-50, -274)], rock.lightened(0.15), 0)
	Stage.form(c, [o + Vector2(-10, -278), o + Vector2(10, -278), o + Vector2(22, -206), o + Vector2(-22, -206)], rock.lightened(0.1), 0)
	c.draw_line(o + Vector2(-26, -176), o + Vector2(26, -176), rock.darkened(0.3), 8.0)
	for k: float in [-1.0, 1.0]: Ink.disc(c, o + Vector2(k * 28, -256), Vector2(15, 9), rock.darkened(0.35))
	Stage.round_form(c, [o + Vector2(-70, -352), o + Vector2(-54, -398), o + Vector2(0, -416), o + Vector2(54, -398), o + Vector2(70, -352)], Color("e0b64c"), 3)
	c.draw_line(o + Vector2(-82, -352), o + Vector2(82, -352), Color("c89a38"), 9.0)
	glow_lamp(c, o + Vector2(0, -388), s)


static func glow_lamp(c: CanvasItem, at: Vector2, s: Stage) -> void:
	Stage.glow(c, at, Vector2(46, 46) * (1.0 + 0.12 * sin(s.clock * 0.05)), Color(1.0, 0.96, 0.75, 0.7))
	Ink.disc(c, at, Vector2(9, 9), Color("fff8dc"))


## Voltia ha puesto una meta. Toki va por delante de la salida.
static func _finish(c: Stage.Layer, s: Stage) -> void:
	for x: float in [-250.0, 250.0]: c.draw_line(Vector2(x, -30), Vector2(x, -392), Color("7a6a50"), 11.0)
	var w := 4.0 * sin(s.clock * 0.05)
	Stage.form(c, [Vector2(-256, -392), Vector2(0, -384 + w), Vector2(256, -392), Vector2(256, -334), Vector2(0, -326 + w), Vector2(-256, -334)], Color("f3ead2"), 3, 0.35)
	for i in 32:
		for r in 2:
			if (i + r) % 2 == 0: c.draw_rect(Rect2(-254 + i * 15.9, (-390 if r == 0 else -380) + w * (1.0 - absf(i - 16) / 16.0), 15.9, 10), Color("4a4038"))
	Ink.text_center(c, Vector2(0, -343 + w), "META  ·  VUELTA 3 DE 1000", 26, Color("a8453a"), 0)


## La tumba de la fila tres, limpia y con un cinturón negro.
static func _grave(c: Stage.Layer, s: Stage) -> void:
	var o := Vector2(20, -30)
	Stage.glow(c, o + Vector2(0, -70), Vector2(150, 130), Color(1.0, 0.86, 0.86, 0.5))
	Stage.form(c, [o + Vector2(-56, 10), o + Vector2(-56, -112), o + Vector2(-38, -146), o + Vector2(38, -146), o + Vector2(56, -112), o + Vector2(56, 10)], Color("b9c0ae"), 3.5)
	Ink.text_center(c, o + Vector2(0, -98), "MAESTRO", 21, Color("66705e"), 0)
	c.draw_line(o + Vector2(-57, -62), o + Vector2(57, -62), Color("37332f"), 13.0)
	for k: float in [-1.0, 1.0]: c.draw_line(o + Vector2(0, -60), o + Vector2(k * 17, -20), Color("37332f"), 9.0)
	Ink.disc(c, o + Vector2(0, -61), Vector2(9, 8), Color("4c4741"))
	for i in 9: Ink.disc(c, o + Vector2(-80 + i * 20, 12 - 5 * Ink.noise(i)), Vector2(6, 3.5), Color("eeb0c0"))
	for i in 5:
		var u := fposmod(s.clock * 0.004 + i * 0.2, 1.0)
		Ink.disc(c, o + Vector2(-90 + i * 44 - 40 * u, -210 + 220 * u), Vector2(5, 3), Color(0.95, 0.72, 0.78, sin(u * PI)))


## Un altarcito con una vela y una pala apoyada.
static func _altar(c: Stage.Layer, s: Stage) -> void:
	var o := Vector2(-400, -34)
	Stage.box(c, o.x - 62, -100, 124, 68, Color("8f6e52"), 3)
	Stage.box(c, o.x - 72, -112, 144, 14, Color("a98a6b"), 3)
	Stage.box(c, o.x - 24, -190, 48, 70, Color("4a3a34"), 3)
	c.draw_rect(Rect2(o.x - 17, -183, 34, 56), Color("e9dfc8"))
	Ink.text_center(c, Vector2(o.x, -146), "?", 34, Color("8a7a68"), 0)
	for k: float in [-46.0, 46.0]:
		c.draw_line(Vector2(o.x + k, -112), Vector2(o.x + k, -138), Color("f0e6d2"), 9.0)
		Stage.glow(c, Vector2(o.x + k, -148), Vector2(46, 46), Color(1.0, 0.8, 0.5, 0.6))
		Ink.disc(c, Vector2(o.x + k + sin(s.clock * 0.2 + k) * 1.5, -147), Vector2(4, 8), Color("ffe6a0"))
	c.draw_line(Vector2(o.x + 96, -40), Vector2(o.x + 78, -196), Color("8a6a4a"), 9.0)
	Stage.form(c, [Vector2(o.x + 80, -56), Vector2(o.x + 116, -60), Vector2(o.x + 114, -26), Vector2(o.x + 98, -14), Vector2(o.x + 82, -24)], Color("8d9693"), 3)


## Cubos de agua por todas partes. Idea de Don Astilla.
static func _buckets(c: Stage.Layer, _s: Stage) -> void:
	for i: int in [-7, -6, -5, -3, 3, 5, 6, 7]:
		var x := i * 92.0
		var y := -34.0
		Stage.form(c, [Vector2(x - 27, y - 48), Vector2(x + 27, y - 48), Vector2(x + 20, y), Vector2(x - 20, y)], Color("b5574a"), 3)
		Ink.disc(c, Vector2(x, y - 48), Vector2(27, 7), Color("7d3a34"))
		Ink.disc(c, Vector2(x, y - 47), Vector2(22, 5), Color("a9d0d6"))
		c.draw_arc(Vector2(x, y - 46), 27, PI, TAU, 14, Color("6f6a64"), 3.5)
		Ink.text_center(c, Vector2(x, y - 14), "AGUA", 14, Color("f3e6cc"), 0)
	c.draw_line(Vector2(0, -40), Vector2(0, -190), Color("7a5a40"), 9.0)
	_sign(c, Vector2(0, -194), "PROHIBIDO ESTORNUDAR", 21)


static func _telegrams(c: Stage.Layer, s: Stage) -> void:
	# Una ventanilla nueva que echa chispas
	var o := Vector2(0, -46)
	Stage.box(c, o.x - 105, -238, 210, 194, Color("55688a"), 4)
	Stage.box(c, o.x - 82, -188, 164, 106, Color("27344e"), 3)
	_sign(c, Vector2(o.x, -210), "TELEGRAMAS", 25, Color("ffe08a"), Color("2d3d5c"))
	for k: float in [-46.0, 0.0, 46.0]:
		Stage.box(c, o.x + k - 9, -120, 18, 36, Color("d9b45a"), 3)
		Ink.disc(c, Vector2(o.x + k, -128), Vector2(14, 13), Color("bccbdc"))
	var hot := int(s.clock / 14) % 3
	if not Acceso.soft(): Ink.bolt(c, Vector2(o.x - 46 + hot * 46.0 - (46 if hot == 2 else 0), -134), Vector2(o.x + hot * 46.0 - (46 if hot == 2 else 0), -134), 8.0, s.clock / 6, 3.0, Color("d8efff"), false)
	c.draw_colored_polygon(PackedVector2Array([Vector2(o.x - 70, -60), Vector2(o.x + 74, -66), Vector2(o.x + 76, -46), Vector2(o.x - 68, -42)]), Color("f8f1dc"))


static func _mailbox(c: Stage.Layer, s: Stage) -> void:
	# Un buzón a reventar de postales
	var x := -345.0
	Stage.round_form(c, [Vector2(x - 40, -34), Vector2(x - 42, -170), Vector2(x - 28, -200), Vector2(x + 28, -200), Vector2(x + 42, -170), Vector2(x + 40, -34)], Color("b5574a"), 3.5)
	Stage.box(c, x - 46, -44, 92, 14, Color("8a3f38"), 3)
	c.draw_rect(Rect2(x - 26, -168, 52, 9), Color("3c2624"))
	Ink.text_center(c, Vector2(x, -110), "CORREO", 17, Color("f3e0b8"), 0)
	for i in 11:
		var d := Transform2D((Ink.noise(i * 3) - 0.5) * 1.8, Vector2(x + (Ink.noise(i) - 0.5) * 74, -168 - 26 * Ink.noise(i * 5)))
		c.draw_colored_polygon(d * PackedVector2Array([Vector2(-16, -10), Vector2(16, -10), Vector2(16, 10), Vector2(-16, 10)]), [Color("f8f1dc"), Color("e6dcc2"), Color("d9e2de"), Color("f3d3a8")][i % 4])
		c.draw_line(d * Vector2(-9, -2), d * Vector2(7, -2), Color("9a8a78"), 2.0)
	for i in 6: c.draw_colored_polygon(Transform2D(Ink.noise(i * 7) * 3.0, Vector2(x - 90 + i * 34, -34 + 6 * Ink.noise(i))) * PackedVector2Array([Vector2(-14, -5), Vector2(14, -5), Vector2(14, 5), Vector2(-14, 5)]), Color("f3ead2"))
	glow_lamp(c, Vector2(x, -214), s)


static func _pending(c: Stage.Layer, _s: Stage) -> void:
	# La estantería de lo pendiente, con telarañas
	Stage.box(c, -120, -262, 240, 216, Color("8a6a4a"), 4)
	for r in 3:
		c.draw_rect(Rect2(-108, -236 + r * 66, 216, 54), Color("5c4532"))
		for k in 5:
			var h := 20.0 + 26.0 * Ink.noise(r * 7 + k)
			Stage.box(c, -100 + k * 42, -182 + r * 66 - h, 34, h, [Color("cbb890"), Color("b9a27c"), Color("d9cba8")][(k + r) % 3], 2.5)
	for k in 5: c.draw_line(Vector2(-108, -236), Vector2(-108 + 70 * cos(k * 0.39), -236 + 60 * sin(k * 0.39)), Color(1, 1, 1, 0.45), 2.0)
	for q: float in [22.0, 42.0]: c.draw_arc(Vector2(-108, -236), q, 0, PI / 2, 8, Color(1, 1, 1, 0.45), 2.0)
	_sign(c, Vector2(0, -262), "PENDIENTE: 800 AÑOS", 21)


static func _letter(c: Stage.Layer, _s: Stage) -> void:
	# La carta. Con los siglos, los sellos ya no caben
	var x := Transform2D(-0.16, Vector2(70, -120))
	Stage.form(c, Array(x * PackedVector2Array([Vector2(-120, -78), Vector2(120, -78), Vector2(120, 78), Vector2(-120, 78)])), Color("e6d6b0"), 4, 0.35)
	c.draw_polyline(x * PackedVector2Array([Vector2(-118, -76), Vector2(0, 10), Vector2(118, -76)]), Color("b09a72"), 5.0)
	for i in 6: Stage.form(c, Array(x * PackedVector2Array([Vector2(28 + (i % 3) * 30, -68 + (i / 3) * 34), Vector2(54 + (i % 3) * 30, -68 + (i / 3) * 34), Vector2(54 + (i % 3) * 30, -38 + (i / 3) * 34), Vector2(28 + (i % 3) * 30, -38 + (i / 3) * 34)])), [Color("b5574a"), Color("6f93b0"), Color("7fa070")][i % 3], 2.5)
	for k in 3: c.draw_line(x * Vector2(-96, 26 + k * 16), x * Vector2(-6 - k * 18, 26 + k * 16), Color("8a7a68"), 5.0)
	for i in 5: Ink.disc(c, x * Vector2(-118 + i * 14, 72 - i * 3), Vector2(17, 9), Color("9ba266"))


static func _reserved(c: Stage.Layer, _s: Stage) -> void:
	# Hoyo abierto, lápida con cuentas y cartel
	var o := Vector2(10, -34)
	Ink.disc(c, o + Vector2(-90, 0), Vector2(110, 26), Color("8a7a5e"))
	Ink.disc(c, o + Vector2(-90, -2), Vector2(92, 17), Color("2f2a26"))
	Stage.form(c, [o + Vector2(30, 10), o + Vector2(30, -140), o + Vector2(50, -176), o + Vector2(130, -176), o + Vector2(150, -140), o + Vector2(150, 10)], Color("a9b09e"), 3.5)
	Ink.text_center(c, o + Vector2(90, -132), "MORVANE", 23, Color("5c6456"), 0)
	for i in 23:
		var q := o + Vector2(44 + (i % 12) * 8.2 + (i % 12) / 5 * 3.0, -112 + (i / 12) * 28)
		if i % 5 == 4: c.draw_line(q + Vector2(-34, 18), q + Vector2(-2, 2), Color("5c6456"), 3.0)
		else: c.draw_line(q, q + Vector2(0, 19), Color("5c6456"), 3.0)
	c.draw_line(o + Vector2(-70, 6), o + Vector2(-70, -80), Color("7a6248"), 8.0)
	_sign(c, o + Vector2(-70, -84), "RESERVADO", 21)


static func _coffin(c: Stage.Layer, _s: Stage) -> void:
	# De regalo, con su lazo
	var x := Transform2D(0.12, Vector2(-410, -120))
	Stage.form(c, Array(x * PackedVector2Array([Vector2(-34, -108), Vector2(34, -108), Vector2(58, -52), Vector2(38, 92), Vector2(-38, 92), Vector2(-58, -52)])), Color("7a5a50"), 4, 0.35)
	Stage.form(c, Array(x * PackedVector2Array([Vector2(-26, -96), Vector2(26, -96), Vector2(46, -50), Vector2(30, 80), Vector2(-30, 80), Vector2(-46, -50)])), Color("937064"), 3, 0.3)
	c.draw_line(x * Vector2(0, -108), x * Vector2(0, 92), Color("b04a68"), 12.0)
	c.draw_line(x * Vector2(-56, -40), x * Vector2(56, -40), Color("b04a68"), 12.0)
	for k: float in [-1.0, 1.0]: Stage.form(c, Array(x * PackedVector2Array([Vector2(0, -40), Vector2(k * 34, -66), Vector2(k * 38, -28)])), Color("d0647f"), 3)
	Ink.text_center(c, x * Vector2(0, 30), "N.º 24", 21, Color("f0e0d0"), 0)


static func _belt(c: Stage.Layer, _s: Stage) -> void:
	# El moái del centro es cinturón negro. Nadie sabe desde cuándo
	var o := Vector2(0, -52)
	c.draw_line(o + Vector2(-92, -66), o + Vector2(92, -66), Color("3a3236"), 21.0)
	c.draw_line(o + Vector2(-92, -72), o + Vector2(92, -72), Color("5a5056"), 4.0)
	Stage.round_form(c, [o + Vector2(-15, -80), o + Vector2(15, -80), o + Vector2(17, -52), o + Vector2(-17, -52)], Color("4a4046"), 3)
	for k: float in [-1.0, 1.0]: c.draw_line(o + Vector2(k * 6, -56), o + Vector2(k * 26, -8), Color("3a3236"), 15.0)


static func _pupil(c: Stage.Layer, s: Stage) -> void:
	# Un moái en el jardín, estudiando muy concentrado
	var o := Vector2(135, -56)
	var rock := Color("aaa79c")
	Stage.round_form(c, [o + Vector2(-70, 10), o + Vector2(-78, -70), o + Vector2(-54, -112), o + Vector2(-54, -196), o + Vector2(-40, -226), o + Vector2(40, -226), o + Vector2(54, -196), o + Vector2(54, -112), o + Vector2(78, -70), o + Vector2(70, 10)], rock, 3.5, 0.25)
	Stage.form(c, [o + Vector2(-46, -182), o + Vector2(46, -182), o + Vector2(42, -168), o + Vector2(-42, -168)], rock.lightened(0.12), 0)
	Stage.form(c, [o + Vector2(-9, -172), o + Vector2(9, -172), o + Vector2(19, -124), o + Vector2(-19, -124)], rock.lightened(0.08), 2.5)
	c.draw_line(o + Vector2(-20, -106), o + Vector2(20, -106), rock.darkened(0.3), 6.0)
	for k: float in [-1.0, 1.0]: c.draw_line(o + Vector2(k * 34, -156), o + Vector2(k * 14, -156), rock.darkened(0.45), 5.0)
	c.draw_line(o + Vector2(-56, -204), o + Vector2(56, -204), Color("f4efe4"), 13.0)
	Ink.disc(c, o + Vector2(0, -204), Vector2(9, 7), Color("c4545a"))
	c.draw_line(o + Vector2(56, -204), o + Vector2(82, -190 + 5 * sin(s.clock * 0.05)), Color("f4efe4"), 8.0)
