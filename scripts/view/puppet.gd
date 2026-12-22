class_name Puppet
extends RefCounted
## Dibuja un personaje a partir de una pose. No guarda estado del combate.

var c: CanvasItem
var key := "aurelio"
var rig := {}
var pal := {}
var _x := Transform2D.IDENTITY


func _init(canvas: CanvasItem, data: CharacterData, palette := 0) -> void:
	c = canvas
	key = data.key
	rig = data.rig
	pal = data.rig.palettes[palette]


## Mancha de color interior, sin contorno.
func _soft(p: Array, col: Color) -> void:
	Ink.blob(c, p, col, 0.0)


# --- Esqueleto ---------------------------------------------------------------

## Transformación del cuerpo: posición, orientación, tamaño, aplastamiento y giro.
func body_xform(p: Dictionary, pos: Vector2, facing: int, size := 1.0) -> Transform2D:
	var s: float = rig.scale * size
	var sq: Vector2 = p.sq
	var base := Transform2D(0.0, Vector2(facing * s * sq.x, s * sq.y), 0.0, pos)
	var hip: Vector2 = p.hip
	var spin := Transform2D(deg_to_rad(p.rot), Vector2.ZERO)
	return base * Transform2D(0.0, hip) * spin * Transform2D(0.0, -hip)


func shoulder(p: Dictionary) -> Vector2:
	return p.hip + Vector2(0, -rig.torso).rotated(deg_to_rad(p.lean))


func hand(p: Dictionary) -> Vector2:
	return shoulder(p) + p.hf


## Dos puntos de la hoja en el mundo (medio y punta), para las estelas.
func blade(p: Dictionary, x: Transform2D) -> Array:
	var dir := Vector2.from_angle(deg_to_rad(p.sw)) * float(p.sl)
	var h := hand(p)
	return [x * (h + dir * lerpf(rig.blade_from, rig.blade_to, 0.38)), x * (h + dir * (rig.blade_to + 6.0))]


func draw(p: Dictionary, x: Transform2D, t: int) -> void:
	_x = x
	c.draw_set_transform_matrix(x)
	var sh := shoulder(p)
	var hip: Vector2 = p.hip
	var hf: Vector2 = sh + p.hf
	var hb: Vector2 = sh + p.hb
	var sdir := Vector2.from_angle(deg_to_rad(p.sw))
	hb = hb.lerp(hf - sdir * (14.0 if key == "aurelio" else 24.0), p.grip)
	var lean := deg_to_rad(p.lean)
	var wide := 10.0 if key == "aurelio" else 20.0
	var far_sh := sh + Vector2(wide, 9).rotated(lean)
	var near_sh := sh + Vector2(-wide, 10).rotated(lean)
	var arm_col: Color = pal.cloth_hi if key == "aurelio" else pal.cloth
	var leg_col: Color = pal.cloth
	# Brazo lejano
	Ink.hose(c, Ink.hose_curve(far_sh, hb, rig.arm, 1.0), rig.arm_w, arm_col.darkened(0.28))
	if p.grip < 0.5:
		_glove(hb, (hb - far_sh).angle(), true)
	# Piernas
	_leg(hip + Vector2(9, 2), p.fb, p.fba, leg_col.darkened(0.25), true)
	_leg(hip + Vector2(-7, 2), p.ff, p.ffa, leg_col, false)
	# Torso y cabeza
	var tx := x * Transform2D(lean, hip)
	c.draw_set_transform_matrix(tx)
	if key == "aurelio": _torso_light(t)
	else: _torso_dark(t)
	var hx := x * Transform2D(deg_to_rad(p.lean * 0.4 + p.head), sh + Vector2(0, -rig.neck).rotated(lean * 0.8) + p.hoff)
	c.draw_set_transform_matrix(hx)
	head(p.face, t)
	# Espada
	c.draw_set_transform_matrix(x * Transform2D(deg_to_rad(p.sw), hf))
	if key == "aurelio": _sword_light(p.sl, t)
	else: _sword_dark(p.sl, t)
	c.draw_set_transform_matrix(x)
	if p.grip >= 0.5:
		_glove(hb, p.sw * PI / 180.0 + PI / 2, true)
	# Brazo cercano
	Ink.hose(c, Ink.hose_curve(near_sh, hf, rig.arm, 1.0), rig.arm_w, arm_col, arm_col.lightened(0.18))
	_pauldron(near_sh, lean)
	c.draw_set_transform_matrix(x)
	_glove(hf, (hf - near_sh).angle(), false)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _leg(from: Vector2, foot: Vector2, ang: float, col: Color, far: bool) -> void:
	var a := deg_to_rad(ang)
	var ankle := foot + Vector2(-3, -20).rotated(a)
	Ink.hose(c, Ink.hose_curve(from, ankle, rig.leg, -1.0), rig.leg_w, col)
	var boot: Color = pal.boot.darkened(0.25) if far else pal.boot
	var pts: Array
	if key == "aurelio":
		pts = [Vector2(-13, -30), Vector2(9, -30), Vector2(11, -20), Vector2(28, -17), Vector2(33, -6), Vector2(27, 0), Vector2(-12, 0), Vector2(-16, -10)]
	else:
		pts = [Vector2(-16, -34), Vector2(12, -34), Vector2(14, -22), Vector2(30, -18), Vector2(44, -3), Vector2(30, 0), Vector2(-15, 0), Vector2(-19, -12)]
	c.draw_set_transform_matrix(_x * Transform2D(a, foot))
	Ink.blob(c, pts, boot)
	c.draw_set_transform_matrix(_x)
	# Vuelta de la bota
	var l := foot + Vector2(-15, -30).rotated(a)
	var r := foot + Vector2(12, -30).rotated(a)
	c.draw_line(l, r, Ink.INK, 12.0)
	c.draw_line(l.lerp(r, 0.08), l.lerp(r, 0.92), pal.trim.darkened(0.3 if far else 0.0), 5.0)
	if not far:
		c.draw_line(foot + Vector2(16, -11).rotated(a), foot + Vector2(24, -9).rotated(a), boot.lightened(0.35), 3.5)


func _glove(at: Vector2, ang: float, far: bool) -> void:
	var col: Color = pal.glove.darkened(0.2) if far else pal.glove
	var d := Vector2.from_angle(ang)
	var n := d.orthogonal()
	if key == "aurelio":
		# Guante blanco de cartoon, con puño vuelto
		var cuff := at - d * 13.0
		c.draw_line(cuff - n * 12.0, cuff + n * 12.0, Ink.INK, 14.0)
		c.draw_line(cuff - n * 10.0, cuff + n * 10.0, col, 6.5)
		Ink.ellipse(c, at + d * 2.0, Vector2(15, 14), col, 5.0)
		for k in [-5.0, 0.0, 5.0]:
			c.draw_line(at + d * 5.0 + n * k, at + d * 11.0 + n * k, Ink.INK, 2.2)
	else:
		# Guantelete con garras
		for k in 3:
			var base := at + d * 8.0 + n * (k * 9.0 - 9.0)
			Ink.shape(c, PackedVector2Array([base - n * 5.0, base + d * 17.0 + n * 2.0, base + n * 5.0]), Ink.PAPER.darkened(0.25), 3.5)
		Ink.ellipse(c, at, Vector2(18, 17), col, 5.0)
		Ink.arc(c, at, 10.0, ang - 1.1, ang + 1.1, 8, col.lightened(0.3), 3.0)


func _pauldron(at: Vector2, lean: float) -> void:
	c.draw_set_transform_matrix(_x * Transform2D(lean, at))
	if key == "aurelio":
		Ink.blob(c, [Vector2(-17, 9), Vector2(-15, -9), Vector2(1, -16), Vector2(16, -7), Vector2(16, 9), Vector2(0, 14)], pal.plate)
		Ink.arc(c, Vector2(0, 2), 11.0, PI * 1.1, PI * 1.7, 8, pal.trim, 4.0)
		Ink.dot(c, Vector2(1, 5), 3.5, pal.trim)
	else:
		for s: Array in [[Vector2(-22, -10), Vector2(-34, -40), Vector2(-6, -18)], [Vector2(-8, -16), Vector2(4, -50), Vector2(16, -14)]]:
			Ink.shape(c, PackedVector2Array(s), Ink.PAPER.darkened(0.18), 4.5)
		Ink.blob(c, [Vector2(-27, 14), Vector2(-26, -11), Vector2(-4, -23), Vector2(21, -14), Vector2(26, 10), Vector2(0, 20)], pal.plate, 5.5)
		Ink.arc(c, Vector2(-1, 6), 19.0, PI * 1.15, PI * 1.75, 10, pal.plate.lightened(0.28), 4.0)
		c.draw_line(Vector2(-20, 11), Vector2(20, 9), pal.trim, 4.5)


# --- Aurelio -----------------------------------------------------------------

func _torso_light(t: int) -> void:
	var sway := snappedf(sin(t * 0.09) * 2.0, 0.5)
	# Faldón de la túnica
	Ink.blob(c, [Vector2(-19, -14), Vector2(19, -14), Vector2(27 + sway, 20), Vector2(13 + sway, 25), Vector2(3, 17), Vector2(-10 + sway, 26), Vector2(-26 + sway, 21)], pal.cloth)
	c.draw_polyline(PackedVector2Array([Vector2(25 + sway, 15), Vector2(13 + sway, 19), Vector2(3, 11), Vector2(-10 + sway, 20), Vector2(-23 + sway, 15)]), pal.trim, 3.5)
	# Coraza
	Ink.blob(c, [Vector2(-20, -12), Vector2(-26, -44), Vector2(-20, -68), Vector2(0, -74), Vector2(20, -68), Vector2(28, -46), Vector2(20, -12), Vector2(0, -7)], pal.plate)
	_soft([Vector2(-17, -14), Vector2(-23, -44), Vector2(-17, -64), Vector2(-8, -60), Vector2(-12, -36), Vector2(-6, -12)], pal.plate_lo)
	# Emblema del sol
	var sun := Vector2(7, -44)
	c.draw_colored_polygon(Ink.star(sun, 7.0, 14.0, 8, 0.2), pal.trim)
	Ink.dot(c, sun, 7.0, pal.glow)
	Ink.arc(c, sun, 7.0, 0, TAU, 16, Ink.INK, 2.0)
	# Cinturón
	c.draw_line(Vector2(-20, -12), Vector2(20, -12), Ink.INK, 13.0)
	c.draw_line(Vector2(-18, -12), Vector2(18, -12), pal.boot, 6.0)
	c.draw_rect(Rect2(1, -18, 12, 12), Ink.INK)
	c.draw_rect(Rect2(3.5, -15.5, 7, 7), pal.trim)
	# Cuello
	Ink.blob(c, [Vector2(-15, -66), Vector2(-9, -78), Vector2(9, -78), Vector2(15, -66), Vector2(0, -60)], pal.cape)


func _sword_light(sl: float, t: int) -> void:
	var a: float = rig.blade_from
	var b: float = rig.blade_to * sl
	var pulse := 0.5 + 0.5 * sin(t * 0.15)
	# Hoja
	var bl := PackedVector2Array([Vector2(a, -7), Vector2(b - 16, -6), Vector2(b, 0), Vector2(b - 16, 6), Vector2(a, 7)])
	Ink.stroke(c, bl, 13.0, Color(pal.glow, 0.16 + 0.1 * pulse))
	Ink.shape(c, bl, pal.steel)
	c.draw_line(Vector2(a, -2.5), Vector2(b - 14, -2.5), Color(1, 1, 0.94), 3.0)
	c.draw_line(Vector2(a + 4, 1.5), Vector2(b * 0.7, 1.5), pal.glow, 2.5)
	# Empuñadura
	c.draw_line(Vector2(-20, 0), Vector2(a, 0), Ink.INK, 12.0)
	c.draw_line(Vector2(-18, 0), Vector2(a, 0), pal.boot.lightened(0.15), 5.0)
	Ink.ellipse(c, Vector2(-23, 0), Vector2(6.5, 6.5), pal.gem, 4.0)
	Ink.blob(c, [Vector2(a - 5, -25), Vector2(a + 5, -23), Vector2(a + 3, 0), Vector2(a + 5, 23), Vector2(a - 5, 25), Vector2(a - 4, 0)], pal.trim, 4.5)


# --- Morvane -----------------------------------------------------------------

func _torso_dark(t: int) -> void:
	var sway := snappedf(sin(t * 0.08) * 3.0, 0.5)
	# Taparrabos raído
	Ink.shape(c, PackedVector2Array([Vector2(-23, -12), Vector2(23, -12), Vector2(31 + sway, 18), Vector2(20 + sway, 12), Vector2(15 + sway, 36), Vector2(4 + sway, 16),
		Vector2(-5 + sway, 38), Vector2(-14 + sway, 15), Vector2(-27 + sway, 28)]), pal.cloth)
	# Peto en triángulo invertido
	Ink.blob(c, [Vector2(-20, -10), Vector2(-33, -40), Vector2(-39, -66), Vector2(-14, -80), Vector2(18, -78), Vector2(40, -62), Vector2(34, -38), Vector2(21, -10), Vector2(0, -5)], pal.plate, 5.5)
	_soft([Vector2(-17, -12), Vector2(-29, -40), Vector2(-34, -62), Vector2(-20, -70), Vector2(-14, -40), Vector2(-5, -10)], pal.plate_lo)
	# Grieta que arde
	var g: Color = pal.glow.lightened(0.15 + 0.15 * sin(t * 0.12))
	var crack := PackedVector2Array([Vector2(3, -70), Vector2(13, -58), Vector2(4, -48), Vector2(15, -36), Vector2(9, -24)])
	c.draw_polyline(crack, Ink.INK, 9.0)
	c.draw_polyline(crack, g, 4.0)
	c.draw_line(Vector2(24, -66), Vector2(29, -46), pal.plate.lightened(0.25), 4.0)
	# Cinturón con calavera
	c.draw_line(Vector2(-22, -10), Vector2(22, -10), Ink.INK, 15.0)
	c.draw_line(Vector2(-20, -10), Vector2(20, -10), pal.trim, 7.0)
	Ink.ellipse(c, Vector2(7, -10), Vector2(10, 10), Ink.PAPER.darkened(0.15), 4.0)
	Ink.dot(c, Vector2(4, -11), 2.8, Ink.INK)
	Ink.dot(c, Vector2(11, -11), 2.8, Ink.INK)
	# Gorguera
	Ink.blob(c, [Vector2(-20, -70), Vector2(-14, -86), Vector2(14, -86), Vector2(22, -70), Vector2(0, -62)], pal.plate_lo)


func _sword_dark(sl: float, t: int) -> void:
	var a: float = rig.blade_from
	var b: float = rig.blade_to * sl
	var L := b - a
	var pulse := 0.5 + 0.5 * sin(t * 0.13)
	# Hoja ancha tipo cuchilla, mellada por el filo
	var bl := PackedVector2Array([Vector2(a, -20), Vector2(a + L * 0.20, -26), Vector2(a + L * 0.62, -29), Vector2(a + L * 0.90, -27), Vector2(b + 4, -6),
		Vector2(a + L * 0.93, 22), Vector2(a + L * 0.76, 27), Vector2(a + L * 0.70, 19), Vector2(a + L * 0.62, 27), Vector2(a + L * 0.40, 26), Vector2(a + L * 0.34, 18), Vector2(a + L * 0.26, 25), Vector2(a, 20)])
	Ink.stroke(c, bl, 18.0, Color(pal.glow, 0.12 + 0.12 * pulse))
	Ink.shape(c, bl, pal.steel, 6.0)
	c.draw_colored_polygon(PackedVector2Array([Vector2(a, -17), Vector2(a + L * 0.62, -25), Vector2(a + L * 0.88, -23), Vector2(a + L * 0.94, -12), Vector2(a, -8)]), pal.steel.lightened(0.22))
	c.draw_line(Vector2(a + 6, 2), Vector2(a + L * 0.82, -2), Ink.INK, 10.0)
	c.draw_line(Vector2(a + 6, 2), Vector2(a + L * 0.80, -2), pal.glow.darkened(0.25 * (1.0 - pulse)), 4.5)
	# Empuñadura larga y guarda de colmillos
	c.draw_line(Vector2(-36, 0), Vector2(a, 0), Ink.INK, 15.0)
	c.draw_line(Vector2(-34, 0), Vector2(a, 0), pal.trim, 7.0)
	Ink.ellipse(c, Vector2(-39, 0), Vector2(8, 8), pal.plate, 4.5)
	Ink.shape(c, PackedVector2Array([Vector2(a - 7, -12), Vector2(a + 14, -40), Vector2(a + 7, -10), Vector2(a + 7, 10), Vector2(a + 14, 40), Vector2(a - 7, 12)]), Ink.PAPER.darkened(0.22), 5.0)
	# Ojo en la guarda
	Ink.ellipse(c, Vector2(a + 2, 0), Vector2(9, 11), pal.gem, 4.0)
	c.draw_line(Vector2(a + 2, -6), Vector2(a + 2, 6), Ink.INK, 4.0)


# --- Cabezas -----------------------------------------------------------------

func head(face: String, t: int) -> void:
	if key == "aurelio": _head_light(face, t)
	else: _head_dark(face, t)


## Ojo de cartoon años 30: óvalo con la pupila en forma de tarta.
func _pie_eye(at: Vector2, r: Vector2, white: Color, look: Vector2, blink: bool) -> void:
	if blink:
		Ink.arc(c, at, r.x, 0.15 * PI, 0.85 * PI, 8, Ink.INK, 3.5)
		return
	Ink.ellipse(c, at, r, white, 3.5)
	var pr := r * Vector2(0.62, 0.68)
	var pc := at + look
	Ink.disc(c, pc, pr, Ink.INK)
	c.draw_colored_polygon(PackedVector2Array([pc + Vector2(-pr.x * 0.15, pr.y * 0.05), pc + Vector2(-pr.x * 0.95, -pr.y * 0.8), pc + Vector2(-pr.x * 0.1, -pr.y * 1.02)]), white)


func _cross(at: Vector2, r: float, col := Ink.INK, w := 4.5) -> void:
	c.draw_line(at + Vector2(-r, -r), at + Vector2(r, r), col, w)
	c.draw_line(at + Vector2(-r, r), at + Vector2(r, -r), col, w)


func _head_light(face: String, t: int) -> void:
	var bob := snappedf(sin(t * 0.09) * 1.5, 0.5)
	var hair: Color = pal.hair
	# Melena trasera en bucles
	Ink.blob(c, [Vector2(-4, -34), Vector2(-30, -30), Vector2(-42, -10), Vector2(-38, 4), Vector2(-50 + bob, 12), Vector2(-54 + bob, 26), Vector2(-42 + bob, 34), Vector2(-35 + bob, 27),
		Vector2(-34 + bob, 40), Vector2(-20 + bob, 45), Vector2(-12, 34), Vector2(0, 16)], hair.darkened(0.2))
	Ink.arc(c, Vector2(-42 + bob, 23), 6.0, -0.4, PI * 1.2, 10, Ink.INK, 3.0)
	Ink.arc(c, Vector2(-23 + bob, 35), 5.0, -0.4, PI * 1.1, 10, Ink.INK, 3.0)
	# Cara
	Ink.blob(c, [Vector2(-24, -14), Vector2(-4, -32), Vector2(22, -26), Vector2(34, -4), Vector2(32, 16), Vector2(18, 31), Vector2(-2, 32), Vector2(-20, 20)], pal.skin)
	_soft([Vector2(-20, 6), Vector2(-14, 20), Vector2(0, 28), Vector2(16, 28), Vector2(4, 22), Vector2(-10, 12)], pal.skin.darkened(0.16))
	Ink.dot(c, Vector2(1, 12), 5.5, Color(pal.cape, 0.35))
	# Oreja
	Ink.ellipse(c, Vector2(-18, 5), Vector2(7, 9), pal.skin, 4.0)
	# Ojos
	var e1 := Vector2(7, -3)
	var e2 := Vector2(24, -3)
	var blink := t % 170 < 7 and face in ["calm", "smug"]
	match face:
		"hurt":
			for e: Array in [[e1, 1.0], [e2, -1.0]]:
				var s: float = e[1]
				c.draw_polyline(PackedVector2Array([e[0] + Vector2(-6 * s, -7), e[0] + Vector2(5 * s, 0), e[0] + Vector2(-6 * s, 7)]), Ink.INK, 4.5)
		"ko":
			_cross(e1, 6.0)
			_cross(e2, 5.5)
		"happy":
			for e: Vector2 in [e1, e2]:
				Ink.arc(c, e + Vector2(0, 4), 7.0, PI * 1.05, PI * 1.95, 8, Ink.INK, 4.5)
		_:
			_pie_eye(e1, Vector2(7.5, 12), Color("f4eedb"), Vector2(1.8, 1.5), blink)
			_pie_eye(e2, Vector2(6.5, 11.5), Color("f4eedb"), Vector2(1.6, 1.5), blink)
	# Cejas
	var brow := 4.0 if face in ["angry", "shout"] else (-3.0 if face == "hurt" else 0.0)
	c.draw_line(Vector2(-3, -20 - brow), Vector2(12, -18 + brow), hair.darkened(0.4), 5.0)
	c.draw_line(Vector2(20, -18 + brow), Vector2(32, -19 - brow), hair.darkened(0.4), 5.0)
	# Nariz recta y aristocrática
	Ink.blob(c, [Vector2(29, -1), Vector2(37, 3), Vector2(43, 9), Vector2(37, 13), Vector2(30, 11)], pal.skin.darkened(0.05), 4.0)
	c.draw_colored_polygon(PackedVector2Array([Vector2(25, 0), Vector2(32, 1), Vector2(32, 11), Vector2(25, 10)]), pal.skin)
	# Boca
	match face:
		"shout":
			Ink.blob(c, [Vector2(8, 15), Vector2(26, 14), Vector2(26, 25), Vector2(16, 30), Vector2(8, 24)], Color("4a1420"), 4.0)
			Ink.disc(c, Vector2(17, 25), Vector2(6, 3.5), Color("b4505a"))
			c.draw_line(Vector2(11, 16.5), Vector2(24, 15.5), Color("f4eedb"), 3.0)
		"hurt", "ko":
			c.draw_polyline(PackedVector2Array([Vector2(7, 23), Vector2(12, 18), Vector2(17, 23), Vector2(22, 18), Vector2(27, 22)]), Ink.INK, 4.0)
		"angry":
			c.draw_line(Vector2(9, 21), Vector2(25, 19), Ink.INK, 4.0)
		_:
			Ink.arc(c, Vector2(16, 9), 12.0, PI * 0.18, PI * 0.72, 10, Ink.INK, 4.0)
			c.draw_line(Vector2(26, 13), Vector2(29, 16), Ink.INK, 3.0)
	# Patilla y tupé ondulado, con mechones separados
	Ink.blob(c, [Vector2(-26, -14), Vector2(-14, -16), Vector2(-11, -2), Vector2(-16, 9), Vector2(-20, 1), Vector2(-28, 2)], hair, 4.0)
	Ink.blob(c, [Vector2(-28, -8), Vector2(-39, -20), Vector2(-33, -38), Vector2(-19, -42), Vector2(-12, -56), Vector2(6, -58), Vector2(16, -68 + bob), Vector2(36, -66 + bob), Vector2(49, -52 + bob),
		Vector2(47, -38 + bob), Vector2(37, -36 + bob), Vector2(38, -46 + bob), Vector2(30, -45), Vector2(30, -31), Vector2(12, -24), Vector2(-8, -20)], hair)
	for l: Array in [[Vector2(-30, -26), Vector2(-16, -34), Vector2(-2, -30)], [Vector2(-10, -47), Vector2(6, -46), Vector2(16, -34)], [Vector2(14, -57), Vector2(26, -54), Vector2(29, -44)]]:
		c.draw_polyline(Ink.hose_curve(l[0], l[2], (l[0] as Vector2).distance_to(l[2]) * 1.06, -1.0), Ink.INK, 3.0)
	c.draw_polyline(Ink.hose_curve(Vector2(-8, -52), Vector2(10, -53), 20.0, -1.0), pal.hair_hi, 4.5)
	c.draw_polyline(Ink.hose_curve(Vector2(20, -61 + bob), Vector2(40, -55 + bob), 22.0, -1.0), pal.hair_hi, 4.5)
	c.draw_polyline(Ink.hose_curve(Vector2(-32, -31), Vector2(-20, -36), 14.0, -1.0), pal.hair_hi, 4.0)
	# Diadema con gema
	c.draw_polyline(PackedVector2Array([Vector2(-29, -12), Vector2(-10, -23), Vector2(12, -26), Vector2(27, -23)]), Ink.INK, 9.5)
	c.draw_polyline(PackedVector2Array([Vector2(-28, -12), Vector2(-10, -23), Vector2(12, -26), Vector2(26, -23)]), pal.trim, 4.5)
	Ink.ellipse(c, Vector2(15, -26), Vector2(5.5, 6.5), pal.gem, 3.5)


func _head_dark(face: String, t: int) -> void:
	var bone: Color = pal.hair
	# Cuerno lejano
	Ink.blob(c, [Vector2(14, -24), Vector2(30, -36), Vector2(36, -56), Vector2(30, -74), Vector2(48, -58), Vector2(48, -36), Vector2(30, -16)], bone.darkened(0.25))
	# Yelmo
	Ink.blob(c, [Vector2(-32, 16), Vector2(-37, -10), Vector2(-22, -34), Vector2(4, -41), Vector2(28, -31), Vector2(38, -8), Vector2(36, 14), Vector2(20, 34), Vector2(-4, 36), Vector2(-24, 28)], pal.plate, 5.5)
	_soft([Vector2(-29, 14), Vector2(-32, -8), Vector2(-20, -28), Vector2(-14, -20), Vector2(-20, 0), Vector2(-14, 26)], pal.plate_lo)
	# Hueco de la visera
	Ink.blob(c, [Vector2(-10, -14), Vector2(8, -21), Vector2(28, -18), Vector2(37, -4), Vector2(35, 14), Vector2(20, 30), Vector2(2, 29), Vector2(-9, 12)], pal.skin, 4.0)
	# Ojos encendidos
	var e1 := Vector2(5, -3)
	var e2 := Vector2(24, -3)
	var gem: Color = pal.gem
	match face:
		"hurt":
			for e: Array in [[e1, 1.0], [e2, -1.0]]:
				var s: float = e[1]
				c.draw_polyline(PackedVector2Array([e[0] + Vector2(-6 * s, -7), e[0] + Vector2(5 * s, 0), e[0] + Vector2(-6 * s, 7)]), gem, 4.5)
		"ko":
			_cross(e1, 6.0, gem)
			_cross(e2, 5.5, gem)
		_:
			var glow := 0.18 + 0.08 * sin(t * 0.2)
			Ink.dot(c, e1, 14.0, Color(gem, glow))
			Ink.dot(c, e2, 13.0, Color(gem, glow))
			var sq := 0.75 if face == "smug" else 1.0
			for e: Array in [[e1, 8.0], [e2, 7.0]]:
				var w: float = e[1]
				# Óvalo con el párpado cortado en diagonal: mirada malévola
				var cut := -6.0 * sq if e[0] == e1 else -2.0 * sq
				var pts := PackedVector2Array()
				for q in Ink.ellipse_points(e[0], Vector2(w, 11), 20):
					var lid: float = e[0].y + cut + (q.x - e[0].x) * (0.55 if e[0] == e1 else -0.55)
					pts.append(Vector2(q.x, maxf(q.y, lid)))
				Ink.fill(c, pts, gem.lightened(0.15))
				Ink.disc(c, e[0] + Vector2(1.5, 3), Vector2(w * 0.45, 5.5), Ink.INK)
	# Sonrisa dentada
	var open := 7.0 if face in ["shout", "happy"] else (4.0 if face == "smug" else 3.0)
	var teeth := bone.lightened(0.12)
	if face in ["hurt", "ko"]:
		c.draw_polyline(PackedVector2Array([Vector2(1, 20), Vector2(8, 15), Vector2(14, 21), Vector2(20, 15), Vector2(28, 19)]), teeth, 4.5)
	else:
		var up_l := PackedVector2Array()
		var lo_l := PackedVector2Array()
		for i in 7:
			var u := i / 6.0
			var x := lerpf(-3, 32, u)
			var y := 11.0 + sin(u * PI) * 7.0
			up_l.append(Vector2(x, y - (open if i % 2 else open * 0.4)))
			lo_l.append(Vector2(x, y + (open if i % 2 == 0 else open * 0.7) * (0.4 if i in [0, 6] else 1.0)))
		var band := up_l.duplicate()
		lo_l.reverse()
		band.append_array(lo_l)
		Ink.fill(c, band, teeth)
		var zig := PackedVector2Array()
		for i in 13:
			var u := i / 12.0
			zig.append(Vector2(lerpf(-3, 32, u), 11.0 + sin(u * PI) * 7.0 + (2.6 if i % 2 else -2.6)))
		c.draw_polyline(zig, pal.skin, 2.6)
	# Cresta y remaches
	c.draw_polyline(PackedVector2Array([Vector2(-12, -14), Vector2(8, -23), Vector2(29, -20)]), Ink.INK, 9.0)
	c.draw_polyline(PackedVector2Array([Vector2(-11, -14), Vector2(8, -23), Vector2(28, -20)]), pal.trim, 4.0)
	Ink.dot(c, Vector2(-19, 14), 3.0, pal.plate.lightened(0.35))
	# Cuerno cercano
	Ink.blob(c, [Vector2(-28, -16), Vector2(-48, -26), Vector2(-60, -48), Vector2(-54, -78), Vector2(-42, -54), Vector2(-28, -42), Vector2(-9, -34), Vector2(-12, -18)], bone, 5.5)
	for k: Array in [[Vector2(-44, -28), Vector2(-34, -40)], [Vector2(-55, -42), Vector2(-44, -52)]]:
		c.draw_line(k[0], k[1], bone.darkened(0.35), 3.5)
