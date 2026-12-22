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
	"casino": "Casino La Buena Estrella", "cine": "La Última Sesión",
	"sala": "Sala Blanca"}

static var haze := WALL_C        # tono del aire: tiñe las estelas de los dashes
static var _soft: GradientTexture2D

var game: Match
var clock := 0
var layers: Array[Layer] = []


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
	for i in layers.size():
		var l := layers[i]
		if l.drift != 0.0:
			l.slide = fposmod(l.slide + l.drift + l.span, l.span * 2.0) - l.span
		l.position = Vector2(cam.x * l.depth + l.slide, minf(0.0, cam.y + 180.0) * l.depth)
		if l.every > 0 and (clock + i) % l.every == 0:
			l.queue_redraw()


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
