class_name Ink
extends RefCounted
## Pinceles compartidos: formas con contorno de tinta, mangueras y texto rotulado.

const INK := Color("171014")
const PAPER := Color("e9e0c8")
const GOLD := Color("c9983a")
const VIOLET := Color("8a4fc4")
const BLOOD := Color("8c2636")

static var _display: SystemFont
static var _body: SystemFont


static func display() -> Font:
	if _display == null:
		_display = SystemFont.new()
		_display.font_names = PackedStringArray(["Rockwell Extra Bold", "Cooper Black", "Rockwell", "Georgia", "serif"])
		_display.font_weight = 800
	return _display


static func body() -> Font:
	if _body == null:
		_body = SystemFont.new()
		_body.font_names = PackedStringArray(["Rockwell", "Georgia", "serif"])
		_body.font_weight = 700
	return _body


## Curva cerrada suave que pasa por los puntos de control.
static func smooth(p: Array, seg := 5) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := p.size()
	for i in n:
		var a: Vector2 = p[(i - 1 + n) % n]
		var b: Vector2 = p[i]
		var c: Vector2 = p[(i + 1) % n]
		var d: Vector2 = p[(i + 2) % n]
		for k in seg:
			out.append(b.cubic_interpolate(c, a, d, float(k) / seg))
	return out


static var _cache := {}          # hash de la forma -> [contorno, triángulos]
static var _circles := {}        # n -> círculo unidad


static func ellipse_points(at: Vector2, r: Vector2, n := 24, ang := 0.0) -> PackedVector2Array:
	if not _circles.has(n):
		var unit := PackedVector2Array()
		for i in n:
			unit.append(Vector2.from_angle(TAU * i / n))
		_circles[n] = unit
	return Transform2D(ang, r, 0.0, at) * (_circles[n] as PackedVector2Array)


## Polígono relleno. Se triangula una sola vez y se manda directo al servidor.
static func fill(c: CanvasItem, pts: PackedVector2Array, col: Color, tris := PackedInt32Array()) -> void:
	if tris.is_empty():
		tris = Geometry2D.triangulate_polygon(pts)
	if not tris.is_empty():
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), tris, pts, PackedColorArray([col]))


## Los polígonos convexos se dibujan en abanico, sin triangular.
static func fill_convex(c: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	RenderingServer.canvas_item_add_polygon(c.get_canvas_item(), pts, PackedColorArray([col]))


## corners: redondea las esquinas vivas (innecesario en curvas suaves).
static func stroke(c: CanvasItem, pts: PackedVector2Array, w: float, col := INK, closed := true, corners := true) -> void:
	var line := pts.duplicate()
	if closed:
		line.append(pts[0])
	c.draw_polyline(line, col, w)
	if not corners:
		return
	var n := pts.size()
	for i in n:
		var ends := not closed and (i == 0 or i == n - 1)
		var sharp := false
		if not ends:
			var u := pts[i] - pts[(i - 1 + n) % n]
			var v := pts[(i + 1) % n] - pts[i]
			sharp = absf(u.angle_to(v)) > 0.5
		if ends or sharp:
			dot(c, pts[i], w * 0.5, col)


static var _disc_small: ImageTexture
static var _disc_big: ImageTexture


static func _make_disc(px: int) -> ImageTexture:
	var img := Image.create(px, px, false, Image.FORMAT_RGBA8)
	var r := px / 2.0
	for y in px:
		for x in px:
			var d := Vector2(x + 0.5 - r, y + 0.5 - r).length()
			img.set_pixel(x, y, Color(1, 1, 1, clampf(r - 0.5 - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


## Óvalo macizo a partir de una textura: se agrupa en lotes, y cuesta unas
## cincuenta veces menos que un polígono (cada polígono crea su propio buffer).
static func disc(c: CanvasItem, at: Vector2, r: Vector2, col: Color) -> void:
	if _disc_small == null:
		_disc_small = _make_disc(24)
		_disc_big = _make_disc(160)
	var small := r.x < 12.0
	var e := r * (24.0 / 22.0 if small else 160.0 / 158.0)
	c.draw_texture_rect(_disc_small if small else _disc_big, Rect2(at - e, e * 2.0), false, col)


static func dot(c: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	disc(c, at, Vector2(r, r), col)


## Trazo abierto con extremos y uniones redondos, hecho de líneas sueltas.
static func brush(c: CanvasItem, pts: PackedVector2Array, w: float, col: Color) -> void:
	var r := Vector2(w, w) * 0.5
	disc(c, pts[0], r, col)
	for i in range(1, pts.size()):
		c.draw_line(pts[i - 1], pts[i], col, w)
		disc(c, pts[i], r, col)


static func arc(c: CanvasItem, at: Vector2, r: float, a0: float, a1: float, n: int, col: Color, w: float) -> void:
	var prev := at + Vector2.from_angle(a0) * r
	dot(c, prev, w * 0.5, col)
	for i in range(1, n):
		var q := at + Vector2.from_angle(lerpf(a0, a1, float(i) / (n - 1))) * r
		c.draw_line(prev, q, col, w)
		prev = q
	dot(c, prev, w * 0.5, col)


static func _remember(k: int, pts: PackedVector2Array, corners: bool) -> Array:
	if _cache.size() > 3000:
		_cache.clear()
	var line := pts.duplicate()
	line.append(pts[0])
	var sharp := PackedVector2Array()
	if corners:
		var n := pts.size()
		for i in n:
			if absf((pts[i] - pts[i - 1]).angle_to(pts[(i + 1) % n] - pts[i])) > 0.5:
				sharp.append(pts[i])
	var body_ := pts
	var tris := Geometry2D.triangulate_polygon(pts)
	if tris.is_empty():
		# El contorno se cruza consigo mismo (la punta de una llama): se rellena ya desenredado
		for q: PackedVector2Array in Geometry2D.offset_polygon(pts, 0.05):
			var t := Geometry2D.triangulate_polygon(q)
			if t.size() > tris.size():
				tris = t
				body_ = q
	var e := [body_, tris, line, sharp]
	_cache[k] = e
	return e


static func _paint(c: CanvasItem, e: Array, col: Color, w: float) -> void:
	if not e[1].is_empty():
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), e[1], e[0], PackedColorArray([col]))
	if w > 0.0:
		c.draw_polyline(e[2], INK, w)
		for q: Vector2 in e[3]:
			dot(c, q, w * 0.5, INK)


## Forma angulosa con contorno y esquinas redondeadas.
static func shape(c: CanvasItem, pts: PackedVector2Array, col: Color, w := 5.0) -> void:
	var k := hash(pts)
	var e: Variant = _cache.get(k)
	_paint(c, e if e != null else _remember(k, pts, true), col, w)


## Forma orgánica: curva suave por los puntos dados.
static func blob(c: CanvasItem, p: Array, col: Color, w := 5.0) -> void:
	var k := hash(p)
	var e: Variant = _cache.get(k)
	_paint(c, e if e != null else _remember(k, smooth(p), false), col, w)


static func ellipse(c: CanvasItem, at: Vector2, r: Vector2, col: Color, w := 5.0) -> void:
	if w > 0.0:
		var h := Vector2(w, w) * 0.5
		disc(c, at, r + h, INK)
		disc(c, at, r - h, col)
	else:
		disc(c, at, r, col)


## Extremidad de goma: un tubo que se curva cuando le sobra longitud.
static func hose_curve(a: Vector2, b: Vector2, length: float, side: float) -> PackedVector2Array:
	var d := b - a
	var dist := d.length()
	var slack := sqrt(maxf(0.0, length * length - dist * dist)) * 0.62
	var mid := (a + b) / 2.0 + (d.orthogonal().normalized() if dist > 0.1 else Vector2.RIGHT) * slack * side
	var out := PackedVector2Array()
	for i in 11:
		var t := i / 10.0
		out.append(a.lerp(mid, t).lerp(mid.lerp(b, t), t))
	return out


static func hose(c: CanvasItem, curve: PackedVector2Array, w: float, col: Color, hi := Color.TRANSPARENT) -> void:
	brush(c, curve, w + 9.0, INK)
	brush(c, curve, w, col)
	if hi.a > 0.0:
		var off := Vector2(-w * 0.2, -w * 0.18)
		for i in range(2, curve.size() - 1):
			c.draw_line(curve[i - 1] + off, curve[i] + off, hi, w * 0.22)


## Chispazo: línea quebrada con borde de tinta y alma blanca. "seed_" cambia la forma.
static func bolt(c: CanvasItem, a: Vector2, b: Vector2, amp: float, seed_: int, w: float, col: Color, outline := true) -> void:
	var n := maxi(3, int(a.distance_to(b) / 26.0))
	var side := (b - a).normalized().orthogonal()
	var pts := PackedVector2Array([a])
	for i in range(1, n):
		var u := float(i) / n
		pts.append(a.lerp(b, u) + side * (noise(seed_ * 13 + i * 7) - 0.5) * 2.0 * amp * (1.0 if i % 2 else -0.6))
	pts.append(b)
	if outline:
		c.draw_polyline(pts, INK, w + 5.0)
	c.draw_polyline(pts, col, w)
	c.draw_polyline(pts, Color(1, 1, 1, col.a), w * 0.4)


## Llama de cartoon: lengua ondulante de cuatro dibujos, con alma clara. "at" es la base.
static func flame(c: CanvasItem, at: Vector2, w: float, h: float, step: int, out: Color, core: Color, line := 5.0, lean := 0.0) -> void:
	var q := posmod(step, 4)
	var a: float = [0.0, 0.22, 0.05, -0.2][q]
	var b: float = [0.12, -0.1, -0.22, 0.05][q]
	for lay: Array in [[1.0, out, line], [0.56, core, 0.0]]:
		var s: float = lay[0]
		var ww := w * s
		var hh := h * s
		var tip := Vector2(ww * a * 1.4 + lean * hh, -hh * (1.0 + 0.1 * (q % 2)))
		blob(c, [at + Vector2(-ww * 0.55, -hh * 0.02), at + Vector2(-ww, -hh * 0.3), at + Vector2(-ww * (0.62 + a) + lean * hh * 0.4, -hh * 0.62), at + tip + Vector2(-2, 4), at + tip, at + Vector2(ww * (0.5 + b) + lean * hh * 0.4, -hh * 0.58), at + Vector2(ww * 0.96, -hh * 0.27), at + Vector2(ww * 0.55, 0)], lay[1], lay[2])


static var _links: ImageTexture


## Un tramo de cadena: un eslabón de frente y otro de canto, que encajan al repetirse.
static func _make_links() -> ImageTexture:
	var W := 72
	var H := 52
	var img := Image.create(W, H, true, Image.FORMAT_RGBA8)
	var seg := func(q: Vector2, a: float, b: float) -> float:
		return Vector2(q.x - clampf(q.x, a, b), q.y).length()
	for y in H:
		for x in W:
			var ring := 99.0
			var side := 99.0
			for k in [-1, 0, 1]:
				var q := Vector2(x + 0.5 + k * W, y + 0.5 - H / 2.0)
				ring = minf(ring, absf(seg.call(q, 21.0, 37.0) - 14.0))
				side = minf(side, seg.call(q, 46.0, 84.0))
			var d := side if side < 10.5 else ring
			var core := 5.5 if side < 10.5 else 4.6
			var shine: float = 1.0 if y < H / 2.0 else 0.72
			var ink := clampf(core + 0.5 - d, 0.0, 1.0)
			var alpha := clampf(core + 5.5 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(INK.lerp(Color(shine, shine, shine), ink), alpha))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Cadena a lo largo de una línea. Cada tramo es un rectángulo con textura: muy barato.
static func chain(c: CanvasItem, pts: PackedVector2Array, h: float, col: Color) -> void:
	if _links == null:
		_links = _make_links()
	var step := h * 72.0 / 52.0
	var from := pts[0]
	var at := pts[0]
	var need := step
	var cols := PackedColorArray([col, col, col, col])
	for i in range(1, pts.size()):
		var left := at.distance_to(pts[i])
		while left >= need and left > 0.001:
			at = at.lerp(pts[i], need / left)
			left = at.distance_to(pts[i])
			need = step
			_link(c, from, at, h, 1.0, cols)
			from = at
		need -= left
		at = pts[i]
	if need < step * 0.95:
		_link(c, from, at, h, 1.0 - need / step, cols)


static func _link(c: CanvasItem, a: Vector2, b: Vector2, h: float, u: float, cols: PackedColorArray) -> void:
	if a.distance_squared_to(b) < 1.0:
		return
	var n := (b - a).normalized().orthogonal() * h * 0.5
	c.draw_primitive(PackedVector2Array([a + n, b + n, b - n, a - n]), cols, PackedVector2Array([Vector2(0, 0), Vector2(u, 0), Vector2(u, 1), Vector2(0, 1)]), _links)


## Red de pesca: óvalo de malla con plomos en el borde.
static func draw_net(c: CanvasItem, at: Vector2, r: Vector2, ang: float, rope: Color, back := 0.0) -> void:
	if back > 0.0:
		disc(c, at, r, Color(rope, back))
	for pass_: Array in [[INK, 5.0], [rope, 2.2]]:
		for i in 5:
			var u := (i + 1) / 6.0 * 2.0 - 1.0
			var w := sqrt(1.0 - u * u)
			var a := Vector2(u, -w).rotated(ang) * r
			var b := Vector2(u, w).rotated(ang) * r
			var d := Vector2(-w, u).rotated(ang) * r
			var e := Vector2(w, u).rotated(ang) * r
			c.draw_line(at + a, at + b, pass_[0], pass_[1])
			c.draw_line(at + d, at + e, pass_[0], pass_[1])
	var rim := ellipse_points(at, r, 14, ang)
	stroke(c, rim, 7.0, INK, true, false)
	stroke(c, rim, 3.0, rope, true, false)
	for i in range(0, 14, 2):
		ellipse(c, rim[i], Vector2(5, 5), Color("6f7a80"), 3.0)


static func star(at: Vector2, r_in: float, r_out: float, n: int, ang := 0.0, jag := 0.0, seed_ := 0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n * 2:
		var r := r_out if i % 2 == 0 else r_in
		if jag > 0.0 and i % 2 == 0:
			r *= 1.0 - jag * noise(i * 7 + seed_)
		out.append(at + Vector2.from_angle(ang + TAU * i / (n * 2)) * r)
	return out


## Ruido determinista 0..1.
static func noise(i: int) -> float:
	return fposmod(sin(i * 127.1 + 311.7) * 43758.5453, 1.0)


static func text(c: CanvasItem, at: Vector2, s: String, size: int, col := PAPER, align := HORIZONTAL_ALIGNMENT_LEFT,
		width := -1.0, outline := 10, font: Font = null) -> void:
	var f := font if font else display()
	if outline > 0:
		c.draw_string_outline(f, at + Vector2(0, 2), s, align, width, size, outline, INK)
	c.draw_string(f, at, s, align, width, size, col)


## Texto que termina en "at".
static func text_right(c: CanvasItem, at: Vector2, s: String, size: int, col := PAPER, outline := 10, font: Font = null) -> void:
	var f := font if font else display()
	text(c, at - Vector2(f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x, 0), s, size, col, HORIZONTAL_ALIGNMENT_LEFT, -1, outline, f)


static func text_center(c: CanvasItem, at: Vector2, s: String, size: int, col := PAPER, outline := 10, font: Font = null) -> void:
	var f := font if font else display()
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	text(c, at - Vector2(w / 2.0, 0), s, size, col, HORIZONTAL_ALIGNMENT_LEFT, -1, outline, f)
