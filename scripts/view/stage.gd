class_name Stage
extends Node2D
## Base de los escenarios: capas con profundidad que se deslizan según la cámara.
## Solo es decorado: no toca el combate, así que cambiarlo no afecta al online.
##
## Un escenario nuevo: un archivo en stages/ que rellene build(), y su línea en NAMES.
## Los colores de detrás de los luchadores van claros y suaves; los contornos negros
## se reservan para los personajes.

const WALL_C := Color("f3efe4")
## En el mismo orden que Menu.ROSTER: el escenario n es la casa del personaje n.
const NAMES := {
	"castillo": "Almenas del Alba", "catedral": "Catedral Rota", "muelle": "Muelle de la Bruma",
	"ciudad": "Metrópolis Voltaica", "ladera": "Ladera de los Guardianes", "cementerio": "Camposanto Danzante",
	"circo": "Gran Circo Ceniza", "dojo": "Dojo de los Cerezos", "teatro": "Teatro del Hilo Rojo",
	"casino": "Casino La Buena Estrella", "correos": "Central de Correos", "cine": "La Última Sesión",
	"sala": "Sala Blanca"}

static var haze := WALL_C        # tono del aire: tiñe las estelas de los dashes
static var _soft: GradientTexture2D

var game: Match
var clock := 0
var layers: Array[Layer] = []

# Lo que el lugar siente del combate. Todo es de mirar: nada de esto vuelve a las reglas.
var thrill := 0.0                # emoción: sube con los combos y los supers, y se pasa sola
var jolt := 0.0                  # el último golpe fuerte, que hace temblar las cosas
var blow := Vector2.ZERO         # y dónde ha sido
var idle := [0, 0]               # frames que lleva cada uno sin atacar ni recibir
var dull := 0                    # lo mismo, para el combate entero
var party := 0                   # frames desde el final del asalto; 0 = se está peleando
var victor := -1
var bits: Array = []             # cosas que vuelan: tomates, fichas, cartas…
var back: Layer                  # detrás de los luchadores
var front: Layer                 # y por delante
const BORED := 480               # ocho segundos sin hacer nada son muchos


class Layer extends Node2D:
	var depth := 0.0             # 0 = pegada al suelo del combate, 1 = infinitamente lejos
	var paint := Callable()
	var every := 0               # se redibuja cada n frames; 0 = una sola vez
	var drift := 0.0             # deriva horizontal por frame (nubes, niebla)
	var span := 0.0              # recorrido tras el que vuelve a empezar
	var slide := 0.0

	func _draw() -> void:
		paint.call(self)


static func make(id: String) -> Stage:
	var s: Stage = load("res://scripts/view/stages/%s.gd" % id).new()
	s.build()
	s.back = s.layer(0.0, s._draw_bits.bind(false))
	s.front = s.layer(0.0, s._draw_bits.bind(true))
	s.front.z_index = 4
	return s


func build() -> void:
	pass


func layer(depth: float, paint: Callable, every := 0, drift := 0.0, span := 0.0) -> Layer:
	var l := Layer.new()
	l.depth = depth
	l.paint = paint
	l.every = every
	l.drift = drift
	l.span = span
	add_child(l)
	layers.append(l)
	return l


## Una vez por frame de combate.
func step(cam: Vector2) -> void:
	clock += 1
	_feel()
	for i in layers.size():
		var l := layers[i]
		if l.drift != 0.0:
			l.slide = fposmod(l.slide + l.drift + l.span, l.span * 2.0) - l.span
		l.position = Vector2(cam.x * l.depth + l.slide, minf(0.0, cam.y + 180.0) * l.depth)
		if l.every > 0 and (clock + i) % l.every == 0:
			l.queue_redraw()


## Un aviso del combate. Cada escenario hace lo suyo en _on().
func react(e: Dictionary) -> void:
	match e.type:
		"hit":
			idle = [0, 0]
			dull = 0
			blow = e.pos
			jolt = maxf(jolt, clampf((e.level - 1) / 4.0, 0.0, 1.0))
			thrill = maxf(thrill, clampf((e.combo - 2) / 6.0, 0.0, 1.0))
			if e.ko: jolt = 1.0
		"block":
			dull = 0
			idle = [0, 0]
		"move":
			if e.id != "taunt":
				idle[e.fighter] = 0
				dull = 0
		"super_flash": thrill = 1.0
		"round_end":
			party = 1
			victor = e.winner
			idle = [0, 0]
			dull = 0
		"round_start":
			party = 0
			victor = -1
			idle = [0, 0]
			dull = 0
	_on(e)


func _on(_e: Dictionary) -> void:
	pass


## Una vez por frame, después de actualizar lo que se siente.
func _alive() -> void:
	pass


func _feel() -> void:
	thrill = maxf(0.0, thrill - 0.007)
	jolt *= 0.9
	if party > 0: party += 1
	if game and game.phase == Match.Phase.FIGHT and not game.training and not game.locked:
		dull += 1
		for i in 2: idle[i] += 1
	_alive()
	if bits.is_empty(): return
	for b: Dictionary in bits:
		b.age += 1
		b.vel.y += b.grav
		b.pos += b.vel
		b.rot += b.spin
		if b.kind == "tomato" and b.age >= b.life: _splat(b)
		elif b.pos.y > b.floor and b.vel.y > 0.0:
			b.pos.y = b.floor
			b.vel = Vector2(b.vel.x * 0.4, -b.vel.y * b.bounce)
			b.spin *= 0.5
			if absf(b.vel.y) < 1.0:
				b.vel = Vector2.ZERO
				b.spin = 0.0
				b.grav = 0.0
	bits = bits.filter(func(b: Dictionary) -> bool: return b.age < b.life)
	back.queue_redraw()
	front.queue_redraw()


## Suelta algo por el aire. Con el movimiento reducido no vuela nada.
func toss(d: Dictionary) -> void:
	if Acceso.still() or bits.size() > 150: return
	var b := {"kind": "paper", "pos": Vector2.ZERO, "vel": Vector2.ZERO, "grav": 0.25, "life": 120, "age": 0, "size": 12.0, "col": Color.WHITE, "rot": randf() * TAU, "spin": randf_range(-0.15, 0.15), "front": false, "floor": 1e6, "bounce": 0.35}
	b.merge(d, true)
	bits.append(b)


## Deja algo en el suelo durante el resto de la presentación y un rato más.
func keep(kind: String, at: Vector2, col: Color) -> void:
	bits.append({"kind": kind, "pos": at, "vel": Vector2.ZERO, "grav": 0.0, "life": 1500, "age": 0, "size": 13.0, "col": col, "rot": -0.5, "spin": 0.0, "front": false, "floor": 1e6, "bounce": 0.0})


## El público pierde la paciencia: un tomate a quien no pelea. Mancha, pero no duele.
func heckle(from_y := -300.0) -> void:
	for i in 2:
		var f := game.fighters[i] if game else null
		if f == null or idle[i] < BORED or (idle[i] - BORED) % 95 != 0 or f.state in [Fighter.St.DOWN, Fighter.St.KO]: continue
		var to := f.pos + Vector2(randf_range(-16, 16), randf_range(-190, -120))
		var from := Vector2(f.pos.x + randf_range(260, 460) * (1.0 if randf() < 0.5 else -1.0), from_y)
		var n := 34.0
		toss({"kind": "tomato", "pos": from, "vel": (to - from) / n - Vector2(0, 0.3 * n / 2.0), "grav": 0.3, "life": int(n), "front": true, "size": 15.0, "who": i})


func _splat(b: Dictionary) -> void:
	var f := game.fighters[b.who]
	# Si se ha apartado a tiempo, acaba en el suelo
	var got: bool = absf(b.pos.x - f.pos.x) < 60.0 and b.pos.y > f.pos.y - 230.0
	b.kind = "splat"
	b.age = 0
	b.life = 80
	b.vel = Vector2.ZERO
	b.grav = 0.0
	b.spin = 0.0
	b.stuck = got
	b.off = b.pos - f.pos
	if not got: b.pos.y = 14.0
	Sfx.play("splat", randf_range(0.9, 1.15), -4.0)


func _draw_bits(c: Layer, fore: bool) -> void:
	for b: Dictionary in bits:
		if b.front != fore: continue
		var at: Vector2 = b.pos
		var fade := minf(1.0, (b.life - b.age) / 14.0)
		var s: float = b.size
		var d := Vector2.from_angle(b.rot)
		match b.kind:
			"tomato":
				s *= 0.45 + 0.75 * b.age / b.life          # viene desde el fondo
				Ink.ellipse(c, at, Vector2(s, s * 0.9), Color("d8412f"), 4.0)
				for k in 3: c.draw_line(at + d * s * 0.2, at + Vector2.from_angle(b.rot + (k - 1) * 0.8) * s, Color("5f9a48"), 3.5)
			"splat":
				if b.stuck: at = game.fighters[b.who].pos + b.off + Vector2(0, b.age * 0.35)
				var w := Vector2(1.25, 0.95) if b.stuck else Vector2(1.7, 0.45)
				for k in 7: Ink.disc(c, at + Vector2.from_angle(TAU * k / 7.0 + b.rot) * w * s * (0.9 + 0.5 * Ink.noise(k * 3)), Vector2(6, 5), Color("d8412f", fade))
				Ink.disc(c, at, w * s, Color("d8412f", fade))
				Ink.disc(c, at + Vector2(-4, -3), w * s * 0.45, Color("f08a5a", fade))
				if b.stuck: c.draw_line(at, at + Vector2(3, 14 + b.age * 0.3), Color("d8412f", fade), 6.0)
			"chip":
				Ink.ellipse(c, at, Vector2(s, s * maxf(0.2, absf(cos(b.rot * 2.0)))), Color(b.col, fade), 3.0)
				Ink.disc(c, at, Vector2(s, s * maxf(0.2, absf(cos(b.rot * 2.0)))) * 0.45, Color((b.col as Color).lightened(0.45), fade))
			"paper", "confetti", "petal":
				var n := d.orthogonal() * s * (0.66 if b.kind == "paper" else 0.45) * maxf(0.15, absf(cos(b.rot * 1.7 + b.age * 0.1)))
				c.draw_colored_polygon(PackedVector2Array([at - d * s - n, at + d * s - n, at + d * s + n, at - d * s + n]), Color(b.col, fade))
			"corn":
				for k in 3: Ink.disc(c, at + Vector2.from_angle(b.rot + k * 2.1) * s * 0.5, Vector2(s, s) * 0.6, Color(b.col, fade))
			"flower":
				c.draw_line(at, at - d * s * 2.0, Color(Color("6f9a58"), fade), 3.5)
				for k in 5: Ink.disc(c, at + Vector2.from_angle(b.rot + TAU * k / 5.0) * s * 0.6, Vector2(s, s) * 0.5, Color(b.col, fade))
				Ink.disc(c, at, Vector2(s, s) * 0.38, Color(Color("f3d27a"), fade))
			"hat":
				c.draw_line(at - d * s * 1.5, at + d * s * 1.5, Color(b.col, fade), 6.0)
				var up := d.orthogonal() * -1.0
				c.draw_colored_polygon(PackedVector2Array([at - d * s, at + d * s, at + d * s * 0.85 + up * s * 1.4, at - d * s * 0.85 + up * s * 1.4]), Color(b.col, fade))
			"bird", "bat":
				var f := sin(b.age * 0.55 + b.rot) * s * 0.7
				if b.kind == "bird": c.draw_polyline(PackedVector2Array([at + Vector2(-s, -f), at + Vector2(-s * 0.35, -s * 0.2), at, at + Vector2(s * 0.35, -s * 0.2), at + Vector2(s, -f)]), Color(b.col, fade), 5.0)
				else: c.draw_colored_polygon(PackedVector2Array([at + Vector2(-s, -f), at + Vector2(-s * 0.5, -s * 0.12), at + Vector2(0, -s * 0.3), at + Vector2(s * 0.5, -s * 0.12), at + Vector2(s, -f), at + Vector2(s * 0.4, s * 0.3), at + Vector2(0, s * 0.22), at + Vector2(-s * 0.4, s * 0.3)]), Color(b.col, fade))
			"puff": Ink.disc(c, at, Vector2(s, s * 0.8) * (0.5 + b.age * 0.02), Color(b.col, b.col.a * fade))
			"fish":
				var dir := signf(b.vel.x + 0.001)
				var x := Transform2D(b.vel.angle(), at)
				Ink.disc(c, at, Vector2(s, s * 0.45), Color(b.col, fade))
				c.draw_colored_polygon(x * PackedVector2Array([Vector2(-s * 0.7, 0), Vector2(-s * 1.5, -s * 0.5), Vector2(-s * 1.5, s * 0.5)]), Color(b.col, fade))
				Ink.dot(c, at + Vector2(dir * s * 0.5, -2), 2.0, Color(0.2, 0.2, 0.25, fade))


## Pulso de la música que suena: 0 justo en el golpe, hasta 1.
func beat() -> float:
	return Sfx.bgm.get_playback_position() * float(Sfx.BPM.get(Sfx.song, 196.0)) / 60.0 if Sfx.bgm.playing else clock / 18.4


# --- Pinceles de decorado ----------------------------------------------------

static func grad(c: CanvasItem, y0: float, y1: float, top: Color, low: Color, half := 1700.0) -> void:
	c.draw_polygon(PackedVector2Array([Vector2(-half, y0), Vector2(half, y0), Vector2(half, y1), Vector2(-half, y1)]), PackedColorArray([top, top, low, low]))


## Mancha de luz o de niebla con el borde difuminado.
static func glow(c: CanvasItem, at: Vector2, r: Vector2, col: Color) -> void:
	if _soft == null:
		var g := Gradient.new()
		g.set_color(0, Color.WHITE)
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.45, Color(1, 1, 1, 0.5))
		_soft = GradientTexture2D.new()
		_soft.gradient = g
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.width = 128
		_soft.height = 128
	c.draw_texture_rect(_soft, Rect2(at - r, r * 2.0), false, col)


## Forma con contorno del mismo tono, más discreto que el de los personajes.
static func form(c: CanvasItem, pts: Array, col: Color, w := 3.0, dark := 0.3) -> void:
	var p := PackedVector2Array(pts)
	Ink.shape(c, p, col, 0.0)
	if w > 0.0:
		Ink.stroke(c, p, w, col.darkened(dark), true, false)


static func round_form(c: CanvasItem, pts: Array, col: Color, w := 3.0, dark := 0.3) -> void:
	form(c, Array(Ink.smooth(pts, 6)), col, w, dark)


static func box(c: CanvasItem, x: float, y: float, w: float, h: float, col: Color, line := 3.0, dark := 0.3) -> void:
	c.draw_rect(Rect2(x, y, w, h), col)
	if line > 0.0:
		c.draw_rect(Rect2(x, y, w, h), col.darkened(dark), false, line)


## Cordillera: la semilla cambia el perfil.
static func ridge(c: CanvasItem, base: float, amp: float, step_: float, seed_: int, col: Color, soft := true) -> void:
	var pts: Array = []
	var n := int(3200.0 / step_)
	for i in n + 1:
		pts.append(Vector2(-1600 + i * step_, base - amp * Ink.noise(seed_ * 31 + i * 3)))
	var line := PackedVector2Array(pts)
	if soft:
		line = PackedVector2Array()
		for i in range(1, n - 1):
			for k in 6:
				line.append((pts[i] as Vector2).cubic_interpolate(pts[i + 1], pts[i - 1], pts[i + 2], k / 6.0))
	line.append(Vector2(line[-1].x, 700))
	line.append(Vector2(line[0].x, 700))
	Ink.fill(c, line, col)


static func cloud(c: CanvasItem, at: Vector2, s: float, col: Color) -> void:
	for q: Array in [[-70, 0, 46, 24], [-28, -18, 48, 36], [24, -26, 54, 42], [72, -4, 44, 28], [0, 4, 100, 20]]:
		Ink.disc(c, at + Vector2(q[0], q[1]) * s, Vector2(q[2], q[3]) * s, col)


## Suelo en perspectiva. La fila de los pies queda en y = 0.
const FLOOR_TOP := -36.0
const ROWS := [-36.0, -20.0, 2.0, 32.0, 74.0, 134.0, 220.0, 400.0]


static func px(x: float, y: float) -> float:
	return x * (1.0 + (y - FLOOR_TOP) * 0.0022)


static func ground(c: CanvasItem, far: Color, near: Color) -> void:
	grad(c, FLOOR_TOP, 60, far, far.lerp(near, 0.6), 2200)
	grad(c, 60, 700, far.lerp(near, 0.6), near, 2200)


## Baldosas: "odd" devuelve si esa casilla va oscurecida.
static func tiles(c: CanvasItem, w: float, line: Color, shade: Color, odd: Callable) -> void:
	var n := int(1500.0 / w)
	for r in ROWS.size() - 1:
		var y0: float = ROWS[r]
		var y1: float = ROWS[r + 1]
		for i in range(-n, n):
			if odd.call(i, r):
				c.draw_colored_polygon(PackedVector2Array([Vector2(px(i * w, y0), y0), Vector2(px((i + 1) * w, y0), y0), Vector2(px((i + 1) * w, y1), y1), Vector2(px(i * w, y1), y1)]), shade)
	if line.a > 0.0:
		for y: float in ROWS:
			c.draw_line(Vector2(-2200, y), Vector2(2200, y), line, 1.5 + (y + 36.0) * 0.012)
		for i in range(-n, n + 1):
			c.draw_line(Vector2(i * w, FLOOR_TOP), Vector2(px(i * w, 400), 400), line, 2.0)
