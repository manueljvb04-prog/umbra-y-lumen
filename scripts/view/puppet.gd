class_name Puppet
extends RefCounted
## Dibuja un personaje a partir de una pose. No guarda estado del combate.

var c: CanvasItem
var key := "aurelio"
var rig := {}
var pal := {}
var jaw := 0.0                   # boca del muñeco abierta al hablar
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
	if key in ["toki", "kaze"]:
		# Sin arma: la estela sale del puño
		var arm: Vector2 = p.hf
		return [x * (shoulder(p) + arm * 0.6), x * (h + arm.normalized() * 24.0)]
	if key in ["lumen", "umbra"]:
		if float(p.ln) < 5.0:
			return [x * (shoulder(p) + (p.hf as Vector2) * 0.6), x * (h + (p.hf as Vector2).normalized() * 26.0)]
		return [x * (h + dir * float(p.ln) * 0.6), x * (h + dir * (float(p.ln) + 10.0))]
	if key == "voltia":
		return [x * (h + dir * (rig.blade_to + p.ln) * 0.5), x * (h + dir * (rig.blade_to + p.ln))]
	if key == "osario":
		return [x * (h + dir * (rig.blade_to + p.ln) * 0.55), x * (h + dir * (rig.blade_to + p.ln))]
	if key == "salitre":
		var reach: float = (118.0 if p.prop == "anchor" else rig.blade_to + p.ln)
		return [x * (h + dir * reach * 0.6), x * (h + dir * reach)]
	return [x * (h + dir * lerpf(rig.blade_from, rig.blade_to, 0.38)), x * (h + dir * (rig.blade_to + 6.0))]


## Lo mismo para una patada: de la rodilla a la punta del pie.
func kick(p: Dictionary, x: Transform2D) -> Array:
	var rear: bool = p.get("rear", 0.0) > 0.5
	var foot: Vector2 = (p.fb if rear else p.ff) + Vector2(22, -8).rotated(deg_to_rad(p.fba if rear else p.ffa))
	return [x * (p.hip as Vector2).lerp(foot, 0.62), x * foot]


func draw(p: Dictionary, x: Transform2D, t: int) -> void:
	_x = x
	c.draw_set_transform_matrix(x)
	var sh := shoulder(p)
	var hip: Vector2 = p.hip
	var hf: Vector2 = sh + p.hf
	var hb: Vector2 = sh + p.hb
	var sdir := Vector2.from_angle(deg_to_rad(p.sw))
	hb = hb.lerp(hf - sdir * {"aurelio": 14.0, "morvane": 24.0, "voltia": 12.0, "flambe": 12.0}.get(key, 30.0), p.grip)
	var lean := deg_to_rad(p.lean)
	var wide: float = {"aurelio": 10.0, "morvane": 20.0, "voltia": 9.0, "toki": 27.0, "osario": 14.0, "flambe": 10.0, "kaze": 11.0, "filomena": 8.0, "astilla": 14.0, "lumen": 12.0, "umbra": 18.0, "fortuna": 9.0, "misiva": 10.0}.get(key, 22.0)
	var far_sh := sh + Vector2(wide, 9).rotated(lean)
	var near_sh := sh + Vector2(-wide, 10).rotated(lean)
	var arm_col: Color = {"aurelio": pal.cloth_hi, "morvane": pal.cloth, "voltia": pal.cloth_hi, "toki": pal.cloth, "osario": pal.cloth, "flambe": pal.skin, "kaze": pal.plate, "filomena": pal.cloth, "astilla": pal.plate, "lumen": pal.cloth, "umbra": pal.cloth, "fortuna": pal.cape, "misiva": pal.plate}.get(key, pal.plate_lo)
	var leg_col: Color = pal.cape if key in ["lumen", "umbra"] else pal.cloth
	# Brazo lejano
	Ink.hose(c, Ink.hose_curve(far_sh, hb, rig.arm, 1.0), rig.arm_w, arm_col.darkened(0.28))
	if key == "filomena":
		_cruceta(hb, t)
	if p.grip < 0.5:
		_glove(hb, (hb - far_sh).angle(), true, p.get("chop", 0.0) > 1.5)
	# Llamas de las botas
	if p.get("jet", 0.0) > 0.05:
		_jet(p.fb, p.fba, p.jet, t)
		_jet(p.ff, p.ffa, p.jet, t + 3)
	if key in ["lumen", "umbra"]:
		_tails(p, t)
	# Piernas
	# Cada muslo sale del lado de la cadera hacia el que va su pie, sin cruzarse.
	var side := clampf((p.ff.x - p.fb.x) * 0.12, -8.0, 8.0)
	_leg(hip + Vector2(-side, 0), p.fb, p.fba, leg_col.darkened(0.25), true)
	_leg(hip + Vector2(side, 0), p.ff, p.ffa, leg_col, false)
	if key == "osario":
		_robe(p, t)
	elif key == "filomena":
		_gown(p, t)
	# Torso y cabeza
	var tx := x * Transform2D(lean, hip)
	c.draw_set_transform_matrix(tx)
	match key:
		"aurelio": _torso_light(t)
		"morvane": _torso_dark(t)
		"voltia": _torso_volt(t)
		"toki": _torso_stone(t)
		"osario": _torso_monk(t)
		"flambe": _torso_acrobat(t)
		"kaze": _torso_gi(t)
		"filomena": _torso_lady(t)
		"astilla": _torso_dummy(t)
		"lumen", "umbra": _torso_tailcoat(t)
		"fortuna": _torso_vest(t)
		"misiva": _torso_post(t)
		_: _torso_water(t)
	var hx := x * Transform2D(deg_to_rad(p.lean * 0.4 + p.head), sh + Vector2(0, -rig.neck).rotated(lean * 0.8) + p.hoff)
	c.draw_set_transform_matrix(hx)
	head(p.face, t)
	# Arma
	c.draw_set_transform_matrix(x * Transform2D(deg_to_rad(p.sw), hf))
	match key:
		"aurelio": _sword_light(p.sl, t)
		"morvane": _sword_dark(p.sl, t)
		"voltia": _baton(p.ln, t)
		"toki", "kaze", "astilla": pass
		"filomena": _fan(p.fan, p.sl)
		"lumen", "umbra": _filmstrip(p.ln, t)
		"fortuna": _hand_of_cards(p.fan)
		"misiva": _mailbag(p, hb, x, t)
		"osario": _shackles(p, hf, x, t)
		"flambe": _club(p, t)
		_: _tackle(p, hf, x, t)
	c.draw_set_transform_matrix(x)
	if p.grip >= 0.5:
		_glove(hb, p.sw * PI / 180.0 + PI / 2, true)
	# Brazo cercano
	Ink.hose(c, Ink.hose_curve(near_sh, hf, rig.arm, 1.0), rig.arm_w, arm_col, arm_col.lightened(0.18))
	_pauldron(near_sh, lean)
	c.draw_set_transform_matrix(x)
	_glove(hf, (hf - near_sh).angle(), false, p.get("chop", 0.0) > 0.5)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _leg(from: Vector2, foot: Vector2, ang: float, col: Color, far: bool) -> void:
	var a := deg_to_rad(ang)
	var ankle := foot + Vector2(-3, -20).rotated(a)
	# La rodilla siempre dobla hacia delante.
	Ink.hose(c, Ink.hose_curve(from, ankle, rig.leg, 1.0), rig.leg_w, col)
	var boot: Color = pal.boot.darkened(0.25) if far else pal.boot
	var pts: Array
	if key == "aurelio":
		pts = [Vector2(-13, -30), Vector2(9, -30), Vector2(11, -20), Vector2(28, -17), Vector2(33, -6), Vector2(27, 0), Vector2(-12, 0), Vector2(-16, -10)]
	elif key == "voltia":
		pts = [Vector2(-12, -34), Vector2(9, -34), Vector2(9, -20), Vector2(26, -15), Vector2(34, -5), Vector2(29, 0), Vector2(-13, 0), Vector2(-17, -9)]
	elif key == "toki":
		pts = [Vector2(-22, -30), Vector2(17, -31), Vector2(22, -19), Vector2(40, -16), Vector2(47, -6), Vector2(44, 0), Vector2(-22, 0), Vector2(-27, -14)]
	elif key == "fortuna":
		pts = [Vector2(-10, -26), Vector2(7, -26), Vector2(12, -14), Vector2(28, -8), Vector2(34, -1), Vector2(14, 0), Vector2(3, -6), Vector2(-7, -7), Vector2(-8, 0), Vector2(-14, 0), Vector2(-14, -13)]
	elif key == "misiva":
		pts = [Vector2(-13, -27), Vector2(9, -27), Vector2(12, -18), Vector2(28, -16), Vector2(36, -7), Vector2(31, 0), Vector2(-13, 0), Vector2(-17, -10)]
	elif key == "filomena":
		pts = [Vector2(-9, -22), Vector2(6, -22), Vector2(11, -13), Vector2(27, -7), Vector2(31, -1), Vector2(12, 0), Vector2(2, -6), Vector2(-7, -7), Vector2(-8, 0), Vector2(-13, 0), Vector2(-13, -12)]
	elif key == "astilla":
		pts = [Vector2(-14, -22), Vector2(8, -22), Vector2(14, -17), Vector2(30, -18), Vector2(39, -8), Vector2(34, 0), Vector2(-14, 0), Vector2(-18, -9)]
	elif key in ["lumen", "umbra"]:
		pts = [Vector2(-13, -26), Vector2(8, -26), Vector2(12, -17), Vector2(30, -14), Vector2(41, -5), Vector2(36, 0), Vector2(-13, 0), Vector2(-17, -10)]
	elif key == "kaze":
		pts = [Vector2(-9, -19), Vector2(7, -19), Vector2(11, -12), Vector2(26, -9), Vector2(33, -5), Vector2(30, 0), Vector2(-10, 0), Vector2(-14, -8)]
	elif key == "flambe":
		pts = [Vector2(-10, -24), Vector2(7, -24), Vector2(9, -14), Vector2(26, -9), Vector2(36, -9), Vector2(33, -1), Vector2(22, 0), Vector2(-11, 0), Vector2(-14, -9)]
	elif key == "osario":
		pts = [Vector2(-10, -20), Vector2(6, -20), Vector2(12, -12), Vector2(27, -9), Vector2(30, -3), Vector2(24, 0), Vector2(-11, 0), Vector2(-14, -8)]
	elif key == "salitre":
		pts = [Vector2(-18, -36), Vector2(15, -36), Vector2(16, -24), Vector2(34, -21), Vector2(42, -8), Vector2(36, 0), Vector2(-16, 0), Vector2(-20, -12)]
	else:
		pts = [Vector2(-16, -34), Vector2(12, -34), Vector2(14, -22), Vector2(30, -18), Vector2(44, -3), Vector2(30, 0), Vector2(-15, 0), Vector2(-19, -12)]
	c.draw_set_transform_matrix(_x * Transform2D(a, foot))
	Ink.blob(c, pts, boot)
	c.draw_set_transform_matrix(_x)
	# Vuelta de la bota
	if key == "toki":
		# Pie de roca: dedos tallados y una grieta
		var cut := Color(Ink.INK, 0.85)
		for q: Array in [[Vector2(26, -14), Vector2(27, -2)], [Vector2(35, -13), Vector2(37, -2)], [Vector2(-12, -27), Vector2(-6, -16)], [Vector2(-6, -16), Vector2(-13, -8)]]:
			c.draw_line(foot + (q[0] as Vector2).rotated(a), foot + (q[1] as Vector2).rotated(a), cut, 3.0)
		return
	if key == "fortuna":
		# Botín de tacón con polaina blanca
		c.draw_line(foot + Vector2(-10, -25).rotated(a), foot + Vector2(7, -25).rotated(a), Ink.INK, 11.0)
		c.draw_line(foot + Vector2(-9, -25).rotated(a), foot + Vector2(6, -25).rotated(a), pal.cape.darkened(0.25 if far else 0.0), 6.0)
		Ink.dot(c, foot + Vector2(3, -14).rotated(a), 2.4, pal.trim)
		return
	if key == "misiva":
		# Calcetín a rayas y bota de mucho andar
		for k in 3:
			var y := -29.0 - k * 7.0
			c.draw_line(foot + Vector2(-13, y).rotated(a), foot + Vector2(7, y).rotated(a), Ink.INK, 10.0)
		for k in 3:
			var y := -29.0 - k * 7.0
			c.draw_line(foot + Vector2(-10.5, y).rotated(a), foot + Vector2(4.5, y).rotated(a), (pal.gem if k % 2 == 0 else pal.steel).darkened(0.25 if far else 0.0), 6.5)
		c.draw_line(foot + Vector2(-12, -3).rotated(a), foot + Vector2(30, -3).rotated(a), boot.darkened(0.35), 4.0)
		for k in 2: c.draw_line(foot + Vector2(8 + k * 7, -17 + k * 2).rotated(a), foot + Vector2(13 + k * 7, -11 + k * 2).rotated(a), pal.trim, 2.6)
		return
	if key in ["lumen", "umbra"]:
		c.draw_line(foot + Vector2(-12, -25).rotated(a), foot + Vector2(8, -25).rotated(a), Ink.INK, 12.0)
		c.draw_line(foot + Vector2(-11, -25).rotated(a), foot + Vector2(7, -25).rotated(a), pal.cloth.darkened(0.25 if far else 0.0), 6.5)
		c.draw_line(foot + Vector2(17, -11).rotated(a), foot + Vector2(29, -8).rotated(a), boot.lightened(0.4), 3.5)
		return
	if key == "filomena":
		c.draw_line(foot + Vector2(-9, -21).rotated(a), foot + Vector2(6, -21).rotated(a), pal.trim, 4.0)
		return
	if key == "astilla":
		# Zapatón de charol con polaina, y la articulación a la vista
		c.draw_line(foot + Vector2(-12, -21).rotated(a), foot + Vector2(8, -21).rotated(a), Ink.INK, 10.0)
		c.draw_line(foot + Vector2(-11, -21).rotated(a), foot + Vector2(7, -21).rotated(a), Color("efe6d4").darkened(0.25 if far else 0.0), 5.0)
		c.draw_line(foot + Vector2(18, -13).rotated(a), foot + Vector2(28, -11).rotated(a), boot.lightened(0.4), 3.5)
		return
	if key == "kaze":
		# Pie descalzo: dedos, y el bajo del pantalón por encima
		for x: float in [22.0, 27.0]:
			c.draw_line(foot + Vector2(x, -7).rotated(a), foot + Vector2(x + 1, -1).rotated(a), Ink.INK, 2.4)
		var hem: Color = pal.cloth.darkened(0.25) if far else pal.cloth
		Ink.shape(c, PackedVector2Array([foot + Vector2(-15, -40).rotated(a), foot + Vector2(11, -40).rotated(a), foot + Vector2(17, -15).rotated(a), foot + Vector2(-19, -15).rotated(a)]), hem, 4.5)
		return
	if key == "flambe":
		# Zapatilla de acróbata con la punta vuelta y un lazo
		c.draw_line(foot + Vector2(-11, -21).rotated(a), foot + Vector2(8, -21).rotated(a), Ink.INK, 9.0)
		c.draw_line(foot + Vector2(-10, -21).rotated(a), foot + Vector2(7, -21).rotated(a), pal.trim.darkened(0.25 if far else 0.0), 4.0)
		Ink.dot(c, foot + Vector2(35, -11).rotated(a), 4.5, Ink.INK)
		Ink.dot(c, foot + Vector2(35, -11).rotated(a), 2.5, pal.trim)
		return
	if key == "osario":
		# Pie de hueso con su grillete
		for q: Array in [[Vector2(15, -10), Vector2(17, -1)], [Vector2(22, -9), Vector2(24, -1)]]:
			c.draw_line(foot + (q[0] as Vector2).rotated(a), foot + (q[1] as Vector2).rotated(a), Ink.INK, 2.5)
		c.draw_line(foot + Vector2(-12, -23).rotated(a), foot + Vector2(9, -23).rotated(a), Ink.INK, 13.0)
		c.draw_line(foot + Vector2(-10, -23).rotated(a), foot + Vector2(7, -23).rotated(a), pal.steel.darkened(0.3 if far else 0.1), 6.0)
		return
	if key == "voltia":
		# Bota cromada con suela de neón y tobillera
		var neon: Color = pal.glow.darkened(0.3 if far else 0.0)
		c.draw_line(foot + Vector2(-13, -2).rotated(a), foot + Vector2(29, -2).rotated(a), neon, 4.5)
		c.draw_line(foot + Vector2(-12, -24).rotated(a), foot + Vector2(9, -24).rotated(a), Ink.INK, 9.0)
		c.draw_line(foot + Vector2(-11, -24).rotated(a), foot + Vector2(8, -24).rotated(a), neon, 3.5)
		return
	var cuff := Vector2(-19, 16) if key == "salitre" else Vector2(-15, 12)
	var l := foot + Vector2(cuff.x, -31).rotated(a)
	var r := foot + Vector2(cuff.y, -31).rotated(a)
	c.draw_line(l, r, Ink.INK, 12.0)
	c.draw_line(l.lerp(r, 0.08), l.lerp(r, 0.92), pal.trim.darkened(0.3 if far else 0.0), 5.0)
	if not far:
		c.draw_line(foot + Vector2(16, -11).rotated(a), foot + Vector2(24, -9).rotated(a), boot.lightened(0.35), 3.5)


## open: la mano abierta y de canto (solo Kaze).
func _glove(at: Vector2, ang: float, far: bool, open := false) -> void:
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
	elif key == "misiva":
		# Bocamanga con galón y manopla blanca
		c.draw_line(at - d * 14.0 - n * 12.0, at - d * 14.0 + n * 12.0, Ink.INK, 16.0)
		c.draw_line(at - d * 14.0 - n * 10.5, at - d * 14.0 + n * 10.5, pal.plate_lo.darkened(0.2 if far else 0.0), 9.0)
		c.draw_line(at - d * 11.0 - n * 10.0, at - d * 11.0 + n * 10.0, pal.trim.darkened(0.2 if far else 0.0), 3.5)
		Ink.ellipse(c, at + d * 2.0, Vector2(14, 13), col, 5.0)
		for k in [-4.0, 1.5]: c.draw_line(at + d * 5.0 + n * k, at + d * 11.0 + n * k, Ink.INK, 2.2)
	elif key == "voltia":
		# Guantelete cromado con anillo de bobina
		var cuff := at - d * 13.0
		c.draw_line(cuff - n * 11.0, cuff + n * 11.0, Ink.INK, 13.0)
		c.draw_line(cuff - n * 9.0, cuff + n * 9.0, pal.glow.darkened(0.2 if far else 0.0), 5.0)
		Ink.ellipse(c, at + d * 2.0, Vector2(13, 12), col, 4.5)
		for k in [-4.0, 1.0]:
			c.draw_line(at + d * 5.0 + n * k, at + d * 10.0 + n * k, Ink.INK, 2.2)
	elif key == "toki":
		# Puño de roca con dedos largos tallados
		var out: Array = []
		for q: Vector2 in [Vector2(-18, -15), Vector2(4, -20), Vector2(24, -14), Vector2(28, 3), Vector2(21, 18), Vector2(-4, 21), Vector2(-20, 13)]:
			out.append(at + q.rotated(snappedf(ang, 0.12)))
		Ink.shape(c, PackedVector2Array(out), col, 5.5)
		for k in [-8.0, 0.0, 8.0]:
			c.draw_line(at + d * 6.0 + n * k, at + d * 23.0 + n * k, Ink.INK, 2.8)
		if not far:
			c.draw_line(at - d * 9.0 - n * 9.0, at - d * 2.0 - n * 12.0, col.lightened(0.3), 4.0)
	elif key == "fortuna":
		# Puño de camisa con gemelo; un anillo en la mano desnuda
		c.draw_line(at - d * 14.0 - n * 10.5, at - d * 14.0 + n * 10.5, Ink.INK, 15.0)
		c.draw_line(at - d * 14.0 - n * 9.0, at - d * 14.0 + n * 9.0, pal.cape.darkened(0.25 if far else 0.0), 8.0)
		Ink.dot(c, at - d * 14.0 + n * 5.0, 2.6, pal.trim)
		Ink.ellipse(c, at + d * 2.0, Vector2(12, 11), col, 4.5)
		for k in [-4.0, 1.0]:
			c.draw_line(at + d * 5.0 + n * k, at + d * 11.0 + n * k, Ink.INK, 2.0)
		Ink.dot(c, at + d * 8.0 - n * 6.0, 2.8, pal.trim)
	elif key in ["lumen", "umbra"]:
		# Puño de camisa y guante; los de Umbra acaban en garras
		c.draw_line(at - d * 15.0 - n * 12.0, at - d * 15.0 + n * 12.0, Ink.INK, 15.0)
		c.draw_line(at - d * 15.0 - n * 10.0, at - d * 15.0 + n * 10.0, pal.trim.darkened(0.25 if far else 0.0), 7.0)
		if key == "umbra":
			for k in 4:
				var root := at + d * 6.0 + n * (k * 8.0 - 12.0)
				Ink.shape(c, PackedVector2Array([root - n * 4.5, root + d * 25.0 + n * (k - 1.5) * 2.5, root + n * 4.5]), Ink.PAPER.darkened(0.2), 3.5)
		Ink.ellipse(c, at + d * 2.0, Vector2(15, 14), col, 5.0)
		for k in [-5.0, 0.0, 5.0]:
			c.draw_line(at + d * 5.0 + n * k, at + d * 12.0 + n * k, Ink.INK, 2.2)
	elif key == "filomena":
		# Guante largo de ópera con un botón
		var cuff := at - d * 20.0
		c.draw_line(cuff - d * 6.0, at, Ink.INK, 22.0)
		c.draw_line(cuff - d * 6.0, at, col, 13.0)
		c.draw_line(cuff - d * 7.0 - n * 8.5, cuff - d * 7.0 + n * 8.5, Ink.INK, 9.0)
		c.draw_line(cuff - d * 7.0 - n * 7.0, cuff - d * 7.0 + n * 7.0, pal.trim.darkened(0.25 if far else 0.0), 4.0)
		Ink.ellipse(c, at + d * 3.0, Vector2(11, 10), col, 4.5)
		for k in [-3.5, 1.5]:
			c.draw_line(at + d * 5.0 + n * k, at + d * 11.0 + n * k, Ink.INK, 2.0)
	elif key == "astilla":
		# Bola de madera con su pasador
		c.draw_line(at - d * 13.0 - n * 8.0, at - d * 13.0 + n * 8.0, Ink.INK, 13.0)
		c.draw_line(at - d * 13.0 - n * 7.0, at - d * 13.0 + n * 7.0, Color("efe6d4").darkened(0.25 if far else 0.0), 6.5)
		Ink.ellipse(c, at + d * 2.0, Vector2(13, 12.5), col, 4.5)
		Ink.arc(c, at + d * 2.0, 7.0, ang - 1.2, ang + 0.6, 6, col.darkened(0.25), 2.5)
	elif key == "kaze":
		# Manga remangada, venda y puño cerrado (o la mano de canto, con los dedos juntos)
		var sl := at - d * 24.0
		var cloth: Color = pal.plate.darkened(0.24) if far else pal.plate
		Ink.shape(c, PackedVector2Array([sl - d * 14.0 - n * 11.0, sl + d * 5.0 - n * 15.0, sl + d * 8.0 + n * 15.0, sl - d * 14.0 + n * 11.0]), cloth, 4.5)
		c.draw_line(at - d * 12.0 - n * 7.5, at - d * 12.0 + n * 7.5, Ink.INK, 13.0)
		c.draw_line(at - d * 12.0 - n * 6.5, at - d * 12.0 + n * 6.5, pal.trim.darkened(0.25 if far else 0.0), 7.0)
		if open:
			Ink.blob(c, [at - d * 7.0 - n * 8.0, at + d * 10.0 - n * 10.0, at + d * 28.0 - n * 7.0, at + d * 36.0 - n * 1.0, at + d * 30.0 + n * 5.0, at + d * 10.0 + n * 9.0, at - d * 7.0 + n * 8.0], col, 4.5)
			c.draw_line(at + d * 14.0 - n * 1.0, at + d * 29.0 - n * 1.0, Ink.INK, 2.2)
			# El pulgar, recogido por arriba
			Ink.blob(c, [at + n * 5.0, at + d * 5.0 + n * 12.0, at + d * 15.0 + n * 11.0, at + d * 14.0 + n * 5.0], col, 3.5)
			return
		Ink.blob(c, [at - d * 7.0 - n * 9.0, at + d * 5.0 - n * 12.0, at + d * 13.0 - n * 7.0, at + d * 14.0 + n * 6.0, at + d * 6.0 + n * 12.0, at - d * 7.0 + n * 9.0], col, 4.5)
		for k in [-4.0, 1.0, 6.0]:
			c.draw_line(at + d * 6.0 + n * k, at + d * 12.0 + n * k, Ink.INK, 2.2)
	elif key == "flambe":
		# Guante corto con muñequera dorada
		var cuff := at - d * 13.0
		c.draw_line(cuff - n * 10.0, cuff + n * 10.0, Ink.INK, 13.0)
		c.draw_line(cuff - n * 8.5, cuff + n * 8.5, pal.trim.darkened(0.2 if far else 0.0), 6.0)
		Ink.ellipse(c, at + d * 2.0, Vector2(13, 12), col, 4.5)
		for k in [-4.0, 1.0]:
			c.draw_line(at + d * 5.0 + n * k, at + d * 10.0 + n * k, Ink.INK, 2.2)
	elif key == "osario":
		# Mano de esqueleto asomando de una manga ancha, con el grillete en la muñeca
		var sl := at - d * 20.0
		var cloth: Color = pal.cloth.darkened(0.28) if far else pal.cloth
		Ink.shape(c, PackedVector2Array([sl - d * 22.0 - n * 9.0, sl + d * 8.0 - n * 19.0, sl + d * 4.0, sl + d * 11.0 + n * 22.0, sl - d * 22.0 + n * 10.0]), cloth, 5.0)
		c.draw_line(at - d * 9.0 - n * 9.0, at - d * 9.0 + n * 9.0, Ink.INK, 12.0)
		c.draw_line(at - d * 9.0 - n * 7.5, at - d * 9.0 + n * 7.5, pal.steel.darkened(0.25 if far else 0.0), 5.5)
		for k in 4:
			var q := n * (k * 6.0 - 9.0)
			var tip := at + d * (19.0 - absf(k - 1.5) * 2.5) + q * 1.25
			c.draw_line(at + q * 0.6, tip, Ink.INK, 9.0)
			Ink.dot(c, tip, 4.5, Ink.INK)
			c.draw_line(at + q * 0.6, tip, col, 4.5)
			Ink.dot(c, tip, 2.4, col)
		Ink.ellipse(c, at + d * 1.0, Vector2(10, 10), col, 4.0)
	elif key == "salitre":
		# Manaza desnuda con la manga remangada
		var cuff := at - d * 15.0
		c.draw_line(cuff - n * 15.0, cuff + n * 15.0, Ink.INK, 15.0)
		c.draw_line(cuff - n * 13.0, cuff + n * 13.0, pal.plate.darkened(0.2 if far else 0.0), 7.5)
		Ink.ellipse(c, at + d * 3.0, Vector2(20, 19), col, 5.0)
		for k in [-7.0, 0.0, 7.0]:
			c.draw_line(at + d * 9.0 + n * k, at + d * 17.0 + n * k, Ink.INK, 2.6)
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
	elif key == "voltia":
		# Hombrera esférica de aerodeslizador
		Ink.ellipse(c, Vector2(0, 0), Vector2(14, 14), pal.plate, 4.5)
		Ink.arc(c, Vector2(0, 0), 8.0, PI * 1.05, PI * 1.65, 6, pal.hair_hi, 3.0)
		c.draw_line(Vector2(-11, 5), Vector2(11, 5), pal.glow, 3.5)
	elif key == "toki":
		# Hombro: un canto rodado con espiral grabada
		Ink.blob(c, [Vector2(-24, 13), Vector2(-25, -10), Vector2(-8, -23), Vector2(15, -18), Vector2(24, -2), Vector2(17, 16), Vector2(-4, 20)], pal.plate, 5.5)
		c.draw_polyline(_spiral(Vector2(-1, -1), 12.0), pal.plate_lo, 3.2)
	elif key == "misiva":
		# Hombrera de uniforme con galón y botón
		Ink.blob(c, [Vector2(-16, 11), Vector2(-16, -6), Vector2(-3, -15), Vector2(11, -11), Vector2(16, 4), Vector2(9, 14), Vector2(-4, 14)], pal.plate, 4.5)
		Ink.shape(c, PackedVector2Array([Vector2(-13, -9), Vector2(8, -13), Vector2(11, -5), Vector2(-11, 0)]), pal.trim, 3.0)
		Ink.dot(c, Vector2(5, -8), 2.2, pal.gem)
	elif key == "fortuna":
		# Manga abullonada con su liga de crupier
		Ink.blob(c, [Vector2(-14, 13), Vector2(-17, -4), Vector2(-8, -16), Vector2(8, -15), Vector2(15, -2), Vector2(11, 14), Vector2(-2, 16)], pal.cape, 4.5)
		c.draw_line(Vector2(-13, 14), Vector2(11, 14), Ink.INK, 9.0)
		c.draw_line(Vector2(-12, 14), Vector2(10, 14), pal.plate, 4.5)
	elif key in ["lumen", "umbra"]:
		# Charretera: una bobina pequeña
		Ink.ellipse(c, Vector2(0, 0), Vector2(18, 17), pal.steel, 5.0)
		for k in 4:
			Ink.dot(c, Vector2.from_angle(TAU * k / 4.0 + 0.4) * 9.0, 4.2, Ink.INK)
		Ink.dot(c, Vector2.ZERO, 3.2, pal.trim)
	elif key == "filomena":
		# Manga de farol
		Ink.blob(c, [Vector2(-15, 14), Vector2(-20, -4), Vector2(-10, -19), Vector2(8, -18), Vector2(17, -4), Vector2(12, 14), Vector2(-2, 17)], pal.cloth, 5.0)
		for q: Array in [[Vector2(-10, 10), Vector2(-9, -11)], [Vector2(1, 12), Vector2(2, -13)]]:
			c.draw_line(q[0], q[1], pal.plate_lo, 3.0)
		c.draw_line(Vector2(-13, 14), Vector2(11, 14), pal.trim, 4.5)
	elif key == "astilla":
		# Hombrera de la chaqueta a cuadros
		Ink.blob(c, [Vector2(-15, 11), Vector2(-15, -7), Vector2(-2, -15), Vector2(12, -9), Vector2(15, 6), Vector2(2, 14)], pal.plate, 4.5)
		c.draw_line(Vector2(-10, 1), Vector2(10, 0), pal.plate_lo, 3.0)
		c.draw_line(Vector2(0, -10), Vector2(0, 10), pal.plate_lo, 3.0)
	elif key == "kaze":
		# Hombro del karategi con su costura
		Ink.blob(c, [Vector2(-16, 11), Vector2(-15, -7), Vector2(-2, -15), Vector2(12, -9), Vector2(16, 5), Vector2(10, 15), Vector2(-4, 14)], pal.plate, 4.5)
		c.draw_line(Vector2(-9, 8), Vector2(9, 9), pal.plate_lo, 3.0)
	elif key == "flambe":
		# Hombrera de flecos
		for k in 4:
			var q := Vector2(-11 + k * 7, 9)
			c.draw_line(Vector2(-9 + k * 6, 0), q + Vector2(0, 7), Ink.INK, 6.0)
			c.draw_line(Vector2(-9 + k * 6, 0), q + Vector2(0, 6), pal.trim, 2.8)
		Ink.ellipse(c, Vector2(0, -1), Vector2(14, 10), pal.plate, 4.5)
		Ink.dot(c, Vector2(-3, -3), 3.0, pal.trim)
	elif key == "osario":
		# Caída del hábito sobre el hombro
		Ink.blob(c, [Vector2(-20, 15), Vector2(-20, -7), Vector2(-6, -17), Vector2(13, -12), Vector2(19, 5), Vector2(12, 19), Vector2(-4, 16)], pal.plate, 5.0)
		c.draw_line(Vector2(-10, 8), Vector2(-6, -8), pal.plate_lo, 4.0)
	elif key == "salitre":
		# Hombro del jersey a rayas
		Ink.blob(c, [Vector2(-21, 11), Vector2(-20, -10), Vector2(-2, -20), Vector2(18, -11), Vector2(20, 9), Vector2(0, 17)], pal.plate, 5.0)
		Ink.arc(c, Vector2(-1, 6), 13.0, PI * 1.05, PI * 1.92, 9, pal.plate_lo, 5.0)
		c.draw_line(Vector2(-15, 9), Vector2(15, 8), pal.plate_lo, 5.0)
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


# --- Salitre -----------------------------------------------------------------

func _torso_water(t: int) -> void:
	var breathe := snappedf(sin(t * 0.08) * 1.5, 0.5)
	# Jersey marinero a rayas sobre un corpachón de barril
	Ink.blob(c, [Vector2(-24, -4), Vector2(-36 - breathe, -30), Vector2(-35, -60), Vector2(-16, -78), Vector2(16, -78), Vector2(37, -58), Vector2(41 + breathe, -28), Vector2(27, -2), Vector2(0, 6)], pal.plate, 5.5)
	for y: float in [-66.0, -54.0, -42.0]:
		var w := 27.0 if y < -60.0 else 32.0
		c.draw_line(Vector2(-w, y + 1), Vector2(w + 3, y), pal.plate_lo, 5.5)
	# Peto impermeable
	Ink.blob(c, [Vector2(-29, 8), Vector2(-34 - breathe, -22), Vector2(-20, -40), Vector2(-14, -52), Vector2(26, -52), Vector2(33, -38), Vector2(39 + breathe, -20), Vector2(31, 9), Vector2(16, 17), Vector2(0, 11), Vector2(-16, 17)], pal.cloth, 5.5)
	_soft([Vector2(-26, 6), Vector2(-30, -20), Vector2(-18, -36), Vector2(-14, -20), Vector2(-14, 10)], pal.cloth.darkened(0.25))
	# Tirantes con botones
	for q: Array in [[Vector2(-11, -50), Vector2(-17, -73)], [Vector2(23, -50), Vector2(21, -72)]]:
		c.draw_line(q[0], q[1], Ink.INK, 13.0)
		c.draw_line(q[0], q[1], pal.cloth_hi, 6.5)
		Ink.ellipse(c, q[0], Vector2(5.5, 5.5), pal.trim, 3.5)
	# Bolsillo con un pez asomando
	Ink.blob(c, [Vector2(9, -30), Vector2(8, -44), Vector2(15, -50), Vector2(22, -43), Vector2(21, -30)], pal.steel, 4.0)
	Ink.dot(c, Vector2(16, -42), 2.4, Ink.INK)
	Ink.blob(c, [Vector2(0, -32), Vector2(30, -32), Vector2(28, -12), Vector2(15, -7), Vector2(2, -12)], pal.cloth_hi, 4.5)


## Caña, ancla o red, según la pose. Se dibuja en el espacio de la mano.
func _tackle(p: Dictionary, hf: Vector2, x: Transform2D, t: int) -> void:
	match p.prop:
		"none":
			return
		"anchor":
			var L: float = 112.0 * p.sl
			c.draw_line(Vector2(-26, 0), Vector2(L - 6, 0), Ink.INK, 20.0)
			c.draw_line(Vector2(-24, 0), Vector2(L - 6, 0), pal.steel, 11.0)
			c.draw_line(Vector2(-20, -3), Vector2(L - 12, -3), pal.steel.lightened(0.3), 3.0)
			Ink.ellipse(c, Vector2(-34, 0), Vector2(11, 11), pal.steel, 5.0)
			Ink.dot(c, Vector2(-34, 0), 5.0, Ink.INK)
			c.draw_line(Vector2(12, -27), Vector2(12, 27), Ink.INK, 16.0)
			c.draw_line(Vector2(12, -25), Vector2(12, 25), pal.trim, 8.0)
			Ink.blob(c, [Vector2(L + 14, 0), Vector2(L + 2, 28), Vector2(L - 26, 50), Vector2(L - 42, 46), Vector2(L - 38, 60), Vector2(L - 8, 58), Vector2(L + 22, 32), Vector2(L + 34, 0),
				Vector2(L + 22, -32), Vector2(L - 8, -58), Vector2(L - 38, -60), Vector2(L - 42, -46), Vector2(L - 26, -50), Vector2(L + 2, -28)], pal.steel, 5.5)
		"bucket":
			# Cubo de cinc, boca hacia delante
			Ink.shape(c, PackedVector2Array([Vector2(8, -17), Vector2(52, -26), Vector2(52, 26), Vector2(8, 17)]), pal.steel.lightened(0.15), 5.0)
			c.draw_line(Vector2(22, -19), Vector2(22, 19), pal.steel.darkened(0.25), 4.0)
			c.draw_line(Vector2(38, -22), Vector2(38, 22), pal.steel.darkened(0.25), 4.0)
			Ink.ellipse(c, Vector2(52, 0), Vector2(9, 27), pal.glow, 5.0)
		"net":
			_mesh(Vector2(34, 10), 34.0, t)
		_:
			var L: float = rig.blade_to * p.sl
			# Caña de bambú con anillas, corcho y carrete
			var tip := Vector2(L, -5)
			c.draw_line(Vector2(-34, 0), Vector2(16, 0), Ink.INK, 17.0)
			c.draw_line(Vector2(-32, 0), Vector2(14, 0), pal.trim.lightened(0.15), 9.0)
			c.draw_polyline(PackedVector2Array([Vector2(12, 0), Vector2(L * 0.55, 0), tip]), Ink.INK, 10.0)
			c.draw_line(Vector2(12, 0), Vector2(L * 0.55, 0), pal.cape.lightened(0.15), 4.5)
			c.draw_line(Vector2(L * 0.55, 0), tip, pal.cape.lightened(0.3), 3.0)
			for k: float in [0.3, 0.55, 0.8]:
				Ink.dot(c, Vector2(L * k, 3), 4.0, Ink.INK)
			Ink.ellipse(c, Vector2(22, 13), Vector2(12, 12), pal.steel, 4.5)
			var a := t * 0.35 if p.ln > 5.0 else 0.6
			c.draw_line(Vector2(22, 13), Vector2(22, 13) + Vector2.from_angle(a) * 13.0, Ink.INK, 4.0)
			Ink.dot(c, Vector2(22, 13) + Vector2.from_angle(a) * 13.0, 4.0, pal.gem)
			# Sedal: extendido en los latigazos, colgando en reposo
			c.draw_set_transform_matrix(x)
			var dir := Vector2.from_angle(deg_to_rad(p.sw))
			var top: Vector2 = hf + Transform2D(deg_to_rad(p.sw), Vector2.ZERO) * tip
			var end: Vector2 = top + (dir * p.ln if p.ln > 5.0 else Vector2(sin(t * 0.07) * 5.0, 30))
			c.draw_polyline(Ink.hose_curve(top, end, top.distance_to(end) * 1.02, 1.0), Ink.INK, 3.0)
			Ink.ellipse(c, end, Vector2(6.5, 6.5), pal.gem, 3.5)
			Ink.arc(c, end + Vector2(0, 13), 6.0, -0.2, PI * 1.1, 7, Ink.INK, 3.0)


## Red hecha un ovillo o abierta.
func _mesh(at: Vector2, r: float, t: int) -> void:
	Ink.draw_net(c, at, Vector2(r, r), t * 0.03, pal.hair)


# --- Misiva ------------------------------------------------------------------

## Chaquetilla de cartera: botonadura doble, faldón corto y la correa cruzada.
func _torso_post(_t: int) -> void:
	# Faldón
	Ink.shape(c, PackedVector2Array([Vector2(-18, -14), Vector2(18, -14), Vector2(29, 17), Vector2(12, 21), Vector2(-3, 18), Vector2(-20, 21), Vector2(-28, 14)]), pal.plate, 5.0)
	_soft([Vector2(-16, -8), Vector2(-24, 13), Vector2(-14, 17), Vector2(-8, -8)], pal.plate_lo)
	c.draw_polyline(PackedVector2Array([Vector2(-26, 13), Vector2(-19, 17), Vector2(-3, 14), Vector2(12, 17), Vector2(27, 14)]), pal.trim, 3.5)
	# Cuerpo
	Ink.blob(c, [Vector2(-18, -6), Vector2(-17, -24), Vector2(-22, -44), Vector2(-17, -60), Vector2(-2, -66), Vector2(15, -62), Vector2(24, -47), Vector2(21, -26), Vector2(19, -6), Vector2(0, -2)], pal.plate, 5.0)
	_soft([Vector2(-14, -9), Vector2(-13, -25), Vector2(-18, -44), Vector2(-13, -54), Vector2(-7, -34), Vector2(-7, -8)], pal.plate_lo)
	# Solapas, camisa y corbata
	Ink.shape(c, PackedVector2Array([Vector2(-4, -63), Vector2(17, -62), Vector2(9, -38)]), pal.gem, 3.5)
	Ink.shape(c, PackedVector2Array([Vector2(4, -61), Vector2(12, -61), Vector2(12, -45), Vector2(8, -38), Vector2(4, -46)]), pal.steel, 3.0)
	for q: Vector2 in [Vector2(3, -29), Vector2(3, -17), Vector2(17, -30), Vector2(16, -18)]:
		Ink.dot(c, q, 4.2, Ink.INK)
		Ink.dot(c, q, 2.8, pal.trim)
	# Cinturón
	c.draw_line(Vector2(-18, -8), Vector2(19, -8), Ink.INK, 12.0)
	c.draw_line(Vector2(-16, -8), Vector2(17, -8), pal.boot.lightened(0.12), 6.5)
	Ink.shape(c, PackedVector2Array([Vector2(5, -13), Vector2(14, -13), Vector2(14, -3), Vector2(5, -3)]), pal.trim, 3.0)
	# Correa cruzada
	c.draw_line(Vector2(-16, -57), Vector2(19, -13), Ink.INK, 12.0)
	c.draw_line(Vector2(-15, -56), Vector2(18, -14), pal.cape, 6.5)


## La bolsa al extremo de su correa, y lo que lleve en la otra mano: sello o corneta.
func _mailbag(p: Dictionary, hb: Vector2, x: Transform2D, t: int) -> void:
	if p.prop != "none":
		var s := float(p.sl)
		var o := 30.0 * s
		for y: float in [-9.0, 9.0]:
			c.draw_line(Vector2(2, y * 0.2), Vector2(o + 2, y), Ink.INK, 8.0)
			c.draw_line(Vector2(2, y * 0.2), Vector2(o + 2, y), pal.cape_in, 3.5)
		# Cartas que asoman por la boca
		for q: Array in [[-14.0, -0.18, pal.gem], [2.0, 0.1, Color("dfe9f2")], [13.0, 0.3, pal.gem]]:
			var lx := Transform2D(q[1], Vector2(o + 3, q[0]))
			Ink.shape(c, lx * PackedVector2Array([Vector2(-15, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-15, 8)]), q[2], 3.5)
			c.draw_rect(Rect2(lx * Vector2(-12, -5), Vector2(4, 5)), pal.steel)
		Ink.blob(c, [Vector2(o + 1, -24), Vector2(o + 20, -27), Vector2(o + 42, -22), Vector2(o + 47, 0), Vector2(o + 42, 23), Vector2(o + 20, 28), Vector2(o + 1, 24), Vector2(o - 1, 0)], pal.cape, 5.0)
		_soft([Vector2(o + 34, -18), Vector2(o + 42, 0), Vector2(o + 34, 20), Vector2(o + 30, 0)], pal.cape_in)
		# Solapa con la corneta de postas
		c.draw_polyline(PackedVector2Array([Vector2(o + 14, -26), Vector2(o + 20, 0), Vector2(o + 14, 27)]), pal.cape_in, 4.0)
		Ink.arc(c, Vector2(o + 29, 0), 6.5, 0.4, TAU - 0.4, 12, pal.trim, 3.5)
		c.draw_line(Vector2(o + 24, 8), Vector2(o + 38, 11), pal.trim, 3.5)
	c.draw_set_transform_matrix(x)
	if float(p.stamp) > 0.05:
		# Matasellos: mango torneado y goma empapada en tinta
		var d: Vector2 = (p.hb as Vector2).normalized()
		var n := d.orthogonal()
		var z := float(p.stamp)
		c.draw_line(hb, hb + d * 24.0 * z, Ink.INK, 15.0 * z)
		c.draw_line(hb, hb + d * 22.0 * z, Color("b9793f"), 8.0 * z)
		var e := hb + d * 26.0 * z
		Ink.shape(c, PackedVector2Array([e - n * 19.0 * z, e + d * 11.0 * z - n * 21.0 * z, e + d * 11.0 * z + n * 21.0 * z, e + n * 19.0 * z]), Color("8a5a30"), 4.5)
		Ink.shape(c, PackedVector2Array([e + d * 11.0 * z - n * 19.0 * z, e + d * 18.0 * z - n * 18.0 * z, e + d * 18.0 * z + n * 18.0 * z, e + d * 11.0 * z + n * 19.0 * z]), pal.steel, 3.5)
		_glove(hb, d.angle(), false)
	elif p.prop == "horn":
		# Corneta de postas, a pleno pulmón
		var o := hb + Vector2(16, -2)
		Ink.arc(c, o, 14.0, 0.0, TAU, 20, Ink.INK, 13.0)
		c.draw_line(o + Vector2(-26, -8), o + Vector2(-4, -13), Ink.INK, 11.0)
		Ink.shape(c, PackedVector2Array([o + Vector2(2, 8), o + Vector2(40, -14), o + Vector2(50, 12), o + Vector2(6, 18)]), pal.trim, 5.0)
		Ink.arc(c, o, 14.0, 0.0, TAU, 20, pal.trim, 6.0)
		c.draw_line(o + Vector2(-25, -8), o + Vector2(-4, -13), pal.trim, 5.0)
		Ink.arc(c, o, 14.0, PI, PI * 1.5, 6, pal.trim.lightened(0.5), 2.5)
		c.draw_line(o + Vector2(41, -9), o + Vector2(47, 9), pal.trim.darkened(0.4), 5.0)
		_glove(hb, -0.4, false)


## Gorra de plato con visera, rizos cortos, pecas y un lápiz en la oreja.
func _head_post(face: String, t: int) -> void:
	var hair: Color = pal.hair
	var skin: Color = pal.skin
	# Rizos de la nuca
	for q: Array in [[Vector2(-26, 14), 12.0], [Vector2(-32, -2), 13.0], [Vector2(-20, 24), 10.0]]:
		Ink.ellipse(c, q[0], Vector2(q[1], q[1]), hair, 4.5)
	Ink.blob(c, [Vector2(-20, 14), Vector2(-30, -8), Vector2(-24, -30), Vector2(0, -38), Vector2(22, -30), Vector2(4, -8), Vector2(-8, 12)], hair, 4.5)
	# Cara redonda y mofletes
	Ink.blob(c, [Vector2(-19, -12), Vector2(-2, -28), Vector2(19, -25), Vector2(30, -8), Vector2(31, 12), Vector2(20, 27), Vector2(6, 32), Vector2(-9, 26), Vector2(-19, 11)], skin, 5.0)
	_soft([Vector2(-15, 4), Vector2(-11, 16), Vector2(2, 28), Vector2(9, 27), Vector2(0, 17), Vector2(-7, 5)], skin.darkened(0.13))
	for q: Vector2 in [Vector2(0, 13), Vector2(28, 12)]: Ink.dot(c, q, 5.5, Color(0.92, 0.38, 0.32, 0.38))
	for q: Vector2 in [Vector2(-4, 8), Vector2(1, 6), Vector2(4, 10), Vector2(25, 7), Vector2(29, 7)]: Ink.dot(c, q, 1.6, skin.darkened(0.36))
	var e1 := Vector2(7, -3)
	var e2 := Vector2(23, -3)
	match face:
		"hurt":
			for e: Array in [[e1, 1.0], [e2, -1.0]]:
				var s: float = e[1]
				c.draw_polyline(PackedVector2Array([e[0] + Vector2(-6 * s, -6), e[0] + Vector2(5 * s, 0), e[0] + Vector2(-6 * s, 6)]), Ink.INK, 4.5)
		"ko":
			_cross(e1, 5.5)
			_cross(e2, 5.0)
		_:
			var closed := t % 190 in range(100, 106)
			if face == "happy" and t % 330 < 40:
				for e: Vector2 in [e1, e2]: Ink.arc(c, e + Vector2(0, 4), 6.5, PI * 1.05, PI * 1.95, 8, Ink.INK, 4.5)
			else:
				_pie_eye(e1, Vector2(8, 11), Color("fbf6ec"), Vector2(2.2, 0.5), closed)
				_pie_eye(e2, Vector2(6.5, 10.5), Color("fbf6ec"), Vector2(1.8, 0.5), closed)
			var up := -4.0 if face in ["happy", "calm", "smug"] else 0.0
			var tilt := 5.0 if face in ["angry", "shout"] else -1.0
			Ink.brush(c, PackedVector2Array([e1 + Vector2(-7, -14 + up), e1 + Vector2(6, -14 + up + tilt)]), 5.0, hair.darkened(0.3))
			Ink.brush(c, PackedVector2Array([e2 + Vector2(-5, -14 + up + tilt), e2 + Vector2(6, -14 + up)]), 4.5, hair.darkened(0.3))
	# Naricita respingona
	Ink.blob(c, [Vector2(25, 2), Vector2(31, 0), Vector2(37, 3), Vector2(35, 10), Vector2(27, 11)], skin.lightened(0.05), 3.5)
	match face:
		"shout":
			Ink.blob(c, [Vector2(8, 14), Vector2(26, 13), Vector2(25, 24), Vector2(16, 29), Vector2(8, 22)], Color("4a1420"), 4.0)
			c.draw_line(Vector2(12, 16), Vector2(23, 15), Color("fbf6ec"), 4.0)
		"hurt", "ko": c.draw_polyline(PackedVector2Array([Vector2(8, 22), Vector2(12, 18), Vector2(17, 22), Vector2(22, 18)]), Ink.INK, 4.0)
		"angry": c.draw_polyline(PackedVector2Array([Vector2(10, 21), Vector2(17, 18), Vector2(24, 20)]), Ink.INK, 4.5)
		"calm": c.draw_polyline(PackedVector2Array([Vector2(9, 18), Vector2(16, 21), Vector2(25, 17)]), Ink.INK, 4.0)
		_:
			# Sonrisa de atención al público, con los paletos separados
			Ink.blob(c, [Vector2(6, 14), Vector2(16, 17), Vector2(28, 13), Vector2(24, 23), Vector2(14, 26)], Color("6a1c28"), 3.5)
			c.draw_rect(Rect2(12, 16, 4.5, 5), Color("fbf6ec"))
			c.draw_rect(Rect2(17.5, 16, 4.5, 5), Color("fbf6ec"))
	# Oreja, rizo y lápiz
	Ink.ellipse(c, Vector2(-14, 3), Vector2(5.5, 7), skin, 3.5)
	Ink.brush(c, PackedVector2Array([Vector2(-36, 1), Vector2(2, -12)]), 8.0, Ink.INK)
	c.draw_line(Vector2(-34, 0.5), Vector2(-4, -10), Color("f2c230"), 4.0)
	c.draw_line(Vector2(-37, 1.5), Vector2(-32, 0), Color("ee92ab"), 5.0)
	for q: Array in [[Vector2(-15, -17), 9.0], [Vector2(-4, -23), 8.0]]:
		Ink.ellipse(c, q[0], Vector2(q[1], q[1]), hair, 4.0)
		Ink.arc(c, q[0], q[1] * 0.5, PI, PI * 1.6, 5, pal.hair_hi, 2.5)
	# Gorra: plato ancho, banda, visera de charol y la corneta en la chapa
	Ink.blob(c, [Vector2(-34, -26), Vector2(-40, -44), Vector2(-22, -58), Vector2(8, -62), Vector2(32, -52), Vector2(32, -36), Vector2(24, -26), Vector2(-4, -22)], pal.plate, 5.0)
	_soft([Vector2(-31, -30), Vector2(-35, -43), Vector2(-22, -53), Vector2(-12, -44), Vector2(-14, -28)], pal.plate_lo)
	Ink.brush(c, PackedVector2Array([Vector2(-32, -24), Vector2(-10, -26), Vector2(12, -28), Vector2(28, -30)]), 13.0, Ink.INK)
	Ink.brush(c, PackedVector2Array([Vector2(-32, -24), Vector2(-10, -26), Vector2(12, -28), Vector2(28, -30)]), 6.5, pal.trim)
	Ink.blob(c, [Vector2(8, -26), Vector2(28, -31), Vector2(45, -25), Vector2(54, -14), Vector2(38, -17), Vector2(20, -18)], pal.boot.darkened(0.35), 4.5)
	c.draw_line(Vector2(26, -26), Vector2(42, -20), Color(1, 1, 1, 0.35), 3.0)
	Ink.ellipse(c, Vector2(12, -42), Vector2(9.5, 9.5), pal.trim, 4.0)
	Ink.arc(c, Vector2(12, -42), 4.5, 0.3, TAU - 0.5, 10, pal.plate_lo, 2.6)


# --- Fortuna -----------------------------------------------------------------

## Chaleco de rombos, corbata de lazo y el mazo en la cadera.
func _torso_vest(_t: int) -> void:
	# Camisa
	Ink.blob(c, [Vector2(-15, -8), Vector2(-14, -24), Vector2(-20, -46), Vector2(-16, -64), Vector2(-2, -70), Vector2(14, -66), Vector2(24, -50), Vector2(20, -34), Vector2(14, -22), Vector2(16, -8), Vector2(0, -4)], pal.cape, 5.0)
	# Chaleco
	Ink.blob(c, [Vector2(-17, 0), Vector2(-15, -22), Vector2(-20, -44), Vector2(-13, -60), Vector2(-4, -54), Vector2(4, -30), Vector2(12, -56), Vector2(18, -58), Vector2(22, -44), Vector2(16, -24), Vector2(18, 0), Vector2(9, 9), Vector2(3, 2), Vector2(-5, 9)], pal.plate, 4.5)
	_soft([Vector2(-14, -2), Vector2(-12, -22), Vector2(-17, -44), Vector2(-12, -54), Vector2(-7, -34), Vector2(-6, -2)], pal.plate_lo)
	for q: Vector2 in [Vector2(-7, -34), Vector2(-7, -16), Vector2(13, -36), Vector2(12, -16)]:
		c.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -7), q + Vector2(4.5, 0), q + Vector2(0, 7), q + Vector2(-4.5, 0)]), pal.trim)
	for y: float in [-24.0, -14.0, -4.0]: Ink.dot(c, Vector2(4, y), 2.6, pal.trim)
	# Lazo
	for s: float in [-1.0, 1.0]:
		Ink.shape(c, PackedVector2Array([Vector2(6, -64), Vector2(6 + 13 * s, -71), Vector2(6 + 13 * s, -57)]), pal.steel, 3.5)
	Ink.ellipse(c, Vector2(6, -64), Vector2(4, 4), pal.steel.darkened(0.3), 3.0)
	# Cinturón con el mazo
	c.draw_line(Vector2(-16, -2), Vector2(17, -2), Ink.INK, 11.0)
	c.draw_line(Vector2(-14, -2), Vector2(15, -2), pal.cloth_hi, 5.0)
	Ink.shape(c, PackedVector2Array([Vector2(-20, -6), Vector2(-6, -8), Vector2(-4, 14), Vector2(-18, 16)]), pal.cape, 4.0)
	c.draw_line(Vector2(-19, 2), Vector2(-5, 0), pal.plate, 5.0)


## Cartas en abanico en la mano; "open" va de cerradas (0) a desplegadas (2).
func _hand_of_cards(open: float) -> void:
	var n := 5
	var half := 0.36 * open
	for i in n:
		var a := lerpf(-half, half, float(i) / (n - 1))
		var x := Transform2D(a, Vector2.ZERO)
		var q := x * PackedVector2Array([Vector2(8, -12), Vector2(46, -14), Vector2(46, 14), Vector2(8, 12)])
		Ink.shape(c, q, Color("fbf5e6"), 4.0)
		if open > 0.5 or i == n - 1:
			_suit(x * Vector2(37, -5), 1 + i % 4, 0.42, a + PI / 2)


## Los cuatro palos de la baraja española, y la estrella del comodín.
func _suit(at: Vector2, s: int, z: float, ang := 0.0) -> void:
	suit(c, at, s, z, ang)


static func suit(cv: CanvasItem, at: Vector2, s: int, z: float, ang := 0.0) -> void:
	var x := Transform2D(ang, Vector2(z, z), 0.0, at)
	match s:
		1:
			# Espadas
			cv.draw_colored_polygon(x * PackedVector2Array([Vector2(-3.5, 6), Vector2(-3.5, -14), Vector2(0, -21), Vector2(3.5, -14), Vector2(3.5, 6)]), Color("4a78c8"))
			cv.draw_line(x * Vector2(-9, 7), x * Vector2(9, 7), Color("c8963a"), 4.5 * z)
			cv.draw_line(x * Vector2(0, 7), x * Vector2(0, 18), Color("8a5a2c"), 5.0 * z)
		2:
			# Bastos
			cv.draw_colored_polygon(x * PackedVector2Array([Vector2(-4, 18), Vector2(-9, -12), Vector2(-3, -20), Vector2(6, -18), Vector2(9, -9), Vector2(4, 18)]), Color("5a9a48"))
			cv.draw_line(x * Vector2(-7, -4), x * Vector2(-13, -10), Color("5a9a48"), 4.5 * z)
			cv.draw_line(x * Vector2(6, 3), x * Vector2(12, -2), Color("5a9a48"), 4.5 * z)
		3:
			# Copas
			cv.draw_colored_polygon(x * PackedVector2Array([Vector2(-12, -17), Vector2(12, -17), Vector2(10, -4), Vector2(3, 4), Vector2(-3, 4), Vector2(-10, -4)]), Color("d0464a"))
			cv.draw_line(x * Vector2(0, 3), x * Vector2(0, 13), Color("d0464a"), 5.0 * z)
			cv.draw_line(x * Vector2(-9, 15), x * Vector2(9, 15), Color("d0464a"), 5.0 * z)
		4:
			# Oros
			Ink.dot(cv, at, 15.0 * z, Color("d8982c"))
			Ink.dot(cv, at, 11.0 * z, Color("f6d060"))
			cv.draw_colored_polygon(x * Ink.star(Vector2.ZERO, 3.0, 8.0, 8), Color("c07a1c"))
		5:
			for k in 5: cv.draw_colored_polygon(x * PackedVector2Array([Vector2.ZERO, Vector2.from_angle(-PI / 2 + TAU * (k - 0.4) / 5.0) * 8.0, Vector2.from_angle(-PI / 2 + TAU * k / 5.0) * 20.0, Vector2.from_angle(-PI / 2 + TAU * (k + 0.4) / 5.0) * 8.0]), [Color("4a78c8"), Color("5a9a48"), Color("d0464a"), Color("f0b83a"), Color("b04ac0")][k])


## Visera de crupier, moño alto y dados por pendientes.
func _head_gambler(face: String, t: int) -> void:
	var hair: Color = pal.hair
	var skin: Color = pal.skin
	# Moño y recogido
	Ink.ellipse(c, Vector2(-25, -40), Vector2(18, 17), hair, 5.0)
	Ink.arc(c, Vector2(-25, -40), 10.0, PI * 0.95, PI * 1.7, 7, pal.hair_hi, 3.5)
	Ink.blob(c, [Vector2(-22, 17), Vector2(-32, -2), Vector2(-32, -24), Vector2(-16, -40), Vector2(12, -40), Vector2(27, -24), Vector2(6, -10), Vector2(-9, 12)], hair, 5.0)
	# Cara
	Ink.blob(c, [Vector2(-18, -13), Vector2(-2, -28), Vector2(18, -25), Vector2(28, -9), Vector2(27, 11), Vector2(18, 26), Vector2(10, 32), Vector2(-5, 25), Vector2(-16, 11)], skin, 5.0)
	_soft([Vector2(-14, 4), Vector2(-9, 15), Vector2(4, 27), Vector2(11, 27), Vector2(3, 17), Vector2(-6, 6)], skin.darkened(0.16))
	Ink.dot(c, Vector2(1, 12), 4.5, Color(0.85, 0.3, 0.4, 0.3))
	var e1 := Vector2(6, -1)
	var e2 := Vector2(22, -1)
	match face:
		"hurt":
			for e: Array in [[e1, 1.0], [e2, -1.0]]:
				var s: float = e[1]
				c.draw_polyline(PackedVector2Array([e[0] + Vector2(-6 * s, -6), e[0] + Vector2(5 * s, 0), e[0] + Vector2(-6 * s, 6)]), Ink.INK, 4.5)
		"ko":
			_cross(e1, 5.5)
			_cross(e2, 5.0)
		"happy":
			for e: Vector2 in [e1, e2]: Ink.arc(c, e + Vector2(0, 4), 6.5, PI * 1.05, PI * 1.95, 8, Ink.INK, 4.5)
		_:
			var wink := face == "smug" and t % 210 < 22
			_pie_eye(e1, Vector2(8, 11), Color("fbf6ec"), Vector2(2.2, 1.5), t % 210 in range(120, 126))
			_pie_eye(e2, Vector2(6.5, 10.5), Color("fbf6ec"), Vector2(1.8, 1.5), wink or t % 210 in range(120, 126))
			for l: Array in [[Vector2(0, -8), Vector2(-8, -12)], [Vector2(2, -11), Vector2(-4, -17)], [Vector2(27, -8), Vector2(33, -12)]]:
				c.draw_line(l[0], l[1], Ink.INK, 3.2)
	# Nariz, lunar y boca
	Ink.blob(c, [Vector2(24, 0), Vector2(30, 3), Vector2(35, 8), Vector2(30, 11), Vector2(24, 10)], skin.lightened(0.05), 3.5)
	c.draw_colored_polygon(PackedVector2Array([Vector2(20, 0), Vector2(26, 1), Vector2(26, 9), Vector2(20, 9)]), skin)
	Ink.dot(c, Vector2(4, 21), 2.2, Ink.INK)
	match face:
		"shout":
			Ink.blob(c, [Vector2(9, 14), Vector2(24, 13), Vector2(23, 23), Vector2(15, 27), Vector2(9, 21)], Color("4a1420"), 4.0)
			c.draw_line(Vector2(12, 15.5), Vector2(22, 14.7), Color("f4eedb"), 3.0)
		"hurt", "ko": c.draw_polyline(PackedVector2Array([Vector2(8, 22), Vector2(12, 18), Vector2(17, 22), Vector2(22, 18)]), Ink.INK, 4.0)
		"happy": Ink.blob(c, [Vector2(8, 14), Vector2(16, 17), Vector2(25, 13), Vector2(21, 23), Vector2(13, 24)], Color("c0304a"), 3.0)
		"angry": Ink.blob(c, [Vector2(10, 18), Vector2(17, 17), Vector2(23, 17), Vector2(17, 21)], Color("b02a44"), 2.5)
		_:
			# Media sonrisa de quien ya sabe qué carta tienes
			Ink.blob(c, [Vector2(9, 19), Vector2(15, 17), Vector2(20, 16), Vector2(27, 11), Vector2(23, 19), Vector2(15, 22)], Color("b02a44"), 2.5)
	# Flequillo y dado pendiente
	Ink.blob(c, [Vector2(-26, -8), Vector2(-20, -32), Vector2(4, -40), Vector2(24, -31), Vector2(28, -18), Vector2(14, -23), Vector2(0, -20), Vector2(-9, -8), Vector2(-12, 12), Vector2(-19, 10)], hair, 4.5)
	Ink.ellipse(c, Vector2(-13, 4), Vector2(5, 7), skin, 3.5)
	var sway := deg_to_rad(snappedf(sin(t * 0.1) * 10.0, 2.0))
	var dx := Transform2D(sway, Vector2(-13, 10))
	Ink.shape(c, dx * PackedVector2Array([Vector2(-7, 3), Vector2(7, 3), Vector2(7, 17), Vector2(-7, 17)]), Color("fbf5e6"), 3.5)
	for q: Vector2 in [Vector2(-3, 7), Vector2(0, 10), Vector2(3, 13)]: Ink.dot(c, dx * q, 1.7, Color("c0304a"))
	# Visera translúcida
	Ink.brush(c, PackedVector2Array([Vector2(-30, -20), Vector2(-12, -31), Vector2(12, -32), Vector2(27, -24)]), 13.0, Ink.INK)
	Ink.brush(c, PackedVector2Array([Vector2(-30, -20), Vector2(-12, -31), Vector2(12, -32), Vector2(27, -24)]), 6.5, pal.trim)
	var peak := PackedVector2Array([Vector2(6, -30), Vector2(29, -27), Vector2(54, -14), Vector2(49, -8), Vector2(24, -15), Vector2(6, -20)])
	c.draw_colored_polygon(peak, Color(pal.steel, 0.72))
	Ink.stroke(c, peak, 4.5)
	c.draw_line(Vector2(20, -24), Vector2(42, -15), Color(1, 1, 1, 0.6), 3.0)


# --- El Proyeccionista -------------------------------------------------------

## Faldones del frac.
func _tails(p: Dictionary, t: int) -> void:
	var hip: Vector2 = p.hip
	var w := snappedf(sin(t * 0.08) * 5.0, 1.0)
	for q: Array in [[Vector2(8, 0), 0.16, 78.0], [Vector2(-10, 0), 0.0, 92.0]]:
		var o: Vector2 = hip + q[0]
		var L: float = minf(q[2], -hip.y - (26.0 if key == "lumen" else 34.0))      # nunca toca el suelo
		var end := o + Vector2(-34 + w, L)
		var pts := PackedVector2Array([o + Vector2(-16, -12), o + Vector2(14, -12), o + Vector2(6, L * 0.5), end + Vector2(14, 0), end + Vector2(-2, 12 if key == "lumen" else 26), end + Vector2(-14, -4), o + Vector2(-26, L * 0.45)])
		if key == "umbra":
			pts.insert(5, end + Vector2(-8, 8))
			pts.insert(4, end + Vector2(6, 4))
		Ink.shape(c, pts, (pal.cloth as Color).darkened(q[1]), 5.0)


func _torso_tailcoat(t: int) -> void:
	Ink.blob(c, [Vector2(-19, -4), Vector2(-20, -24), Vector2(-28, -50), Vector2(-22, -70), Vector2(-4, -78), Vector2(18, -75), Vector2(32, -58), Vector2(27, -36), Vector2(20, -20), Vector2(21, -4), Vector2(0, 2)], pal.plate, 5.5)
	_soft([Vector2(-16, -6), Vector2(-16, -24), Vector2(-24, -50), Vector2(-17, -66), Vector2(-9, -44), Vector2(-7, -6)], pal.plate_lo)
	# Pechera con una tira de fotogramas por corbata
	Ink.shape(c, PackedVector2Array([Vector2(-3, -72), Vector2(21, -70), Vector2(17, -34), Vector2(9, -20), Vector2(3, -34)]), Color("fbf7ec") if key == "lumen" else Color("5c2a3a"), 4.0)
	c.draw_line(Vector2(10, -66), Vector2(10, -28), Ink.INK, 13.0)
	for k in 4:
		c.draw_rect(Rect2(6, -64 + k * 9.5, 8, 6.5), pal.glow if (t / 8 + k) % 4 != 0 else pal.gem)
	# Pajarita
	for s: float in [-1.0, 1.0]:
		Ink.shape(c, PackedVector2Array([Vector2(9, -73), Vector2(9 + 17 * s, -82), Vector2(9 + 17 * s, -64)]), pal.trim, 4.0)
	Ink.ellipse(c, Vector2(9, -73), Vector2(5, 5), pal.trim.darkened(0.3), 3.0)
	c.draw_line(Vector2(-19, -6), Vector2(20, -6), Ink.INK, 12.0)
	c.draw_line(Vector2(-17, -6), Vector2(18, -6), pal.trim, 5.5)


## Cinta de película en el espacio de la mano: enrollada en reposo, látigo al atacar.
func _filmstrip(ln: float, t: int) -> void:
	if ln < 5.0:
		Ink.arc(c, Vector2(3, 0), 19.0, -2.2, 2.4, 12, Ink.INK, 12.0)
		Ink.arc(c, Vector2(3, 0), 19.0, -2.2, 2.4, 12, pal.cape.lightened(0.12), 6.5)
		return
	var n := maxi(4, int(ln / 13.0))
	var pts := PackedVector2Array()
	for i in n + 1:
		var u := float(i) / n
		pts.append(Vector2(ln * u, sin(u * 8.0 - t * 0.7) * 9.0 * (1.0 - u * 0.5) * u))
	Ink.brush(c, pts, 27.0, Ink.INK)
	Ink.brush(c, pts, 20.0, pal.cape.lightened(0.08))
	for i in n:
		var a := pts[i]
		var b := pts[i + 1]
		var d := (b - a).normalized()
		var q := d.orthogonal()
		var m := (a + b) * 0.5
		c.draw_line(m - d * 3.8, m + d * 3.8, pal.glow, 8.5)
		for s: float in [-1.0, 1.0]:
			c.draw_line(m + q * 7.8 * s - d * 1.8, m + q * 7.8 * s + d * 1.8, Ink.PAPER, 2.6)


## Una bobina con sus ventanas; "a" es el giro.
func _bobbin(at: Vector2, r: float, a: float, broken := false) -> void:
	Ink.ellipse(c, at, Vector2(r, r), pal.steel, 5.0)
	Ink.dot(c, at, r * 0.78, pal.cape)
	for k in 5:
		var q := at + Vector2.from_angle(a + TAU * k / 5.0) * r * 0.56
		Ink.dot(c, q, r * 0.2, pal.steel.lightened(0.25))
	for k in 5:
		c.draw_line(at, at + Vector2.from_angle(a + TAU * (k + 0.5) / 5.0) * r * 0.86, pal.steel, r * 0.17)
	Ink.dot(c, at, r * 0.22, pal.trim)
	if broken:
		c.draw_colored_polygon(PackedVector2Array([at, at + Vector2.from_angle(-1.9) * r * 1.3, at + Vector2.from_angle(-1.2) * r * 1.3]), Ink.INK)


## Un proyector por cabeza: caja, dos bobinas y la lente, que es su único ojo.
func _head_projector(face: String, t: int) -> void:
	var dark := key == "umbra"
	var speed := 0.0 if face == "ko" else (0.16 if face in ["shout", "angry"] else 0.05)
	var a := snappedf(t * speed, 0.05)
	_bobbin(Vector2(-26, -62), 23.0, a, dark)
	_bobbin(Vector2(16, -72), 29.0, a * 0.8, false)
	# Película que pasa de una a otra
	c.draw_polyline(PackedVector2Array([Vector2(-26, -40), Vector2(-14, -34), Vector2(2, -36), Vector2(12, -44)]), Ink.INK, 6.0)
	# Caja
	var box_ := PackedVector2Array([Vector2(-40, -30), Vector2(-33, -38), Vector2(22, -38), Vector2(30, -30), Vector2(30, 24), Vector2(22, 33), Vector2(-32, 33), Vector2(-40, 25)])
	Ink.shape(c, box_, pal.skin, 5.5)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-37, -28), Vector2(-26, -34), Vector2(-26, 29), Vector2(-37, 24)]), (pal.skin as Color).darkened(0.22))
	for k in 3:
		c.draw_line(Vector2(-31, 4 + k * 8), Vector2(-14, 4 + k * 8), Ink.INK, 3.0)
	for q: Vector2 in [Vector2(-32, -31), Vector2(23, -31), Vector2(-32, 26)]:
		Ink.dot(c, q, 2.6, pal.trim)
	if dark:
		c.draw_polyline(PackedVector2Array([Vector2(-20, -37), Vector2(-12, -22), Vector2(-19, -12), Vector2(-9, 1)]), Ink.INK, 4.0)
		c.draw_polyline(PackedVector2Array([Vector2(-20, -37), Vector2(-12, -22), Vector2(-19, -12)]), pal.glow, 1.8)
	# Objetivo
	Ink.shape(c, PackedVector2Array([Vector2(12, -28), Vector2(38, -31), Vector2(47, -27), Vector2(47, 3), Vector2(38, 7), Vector2(12, 4)]), pal.steel, 5.0)
	c.draw_line(Vector2(27, -28), Vector2(27, 4), Ink.INK, 3.5)
	var eye := Vector2(41, -12)
	var lit: Color = pal.glow if face != "ko" else Color("6a5f58")
	Ink.ellipse(c, eye, Vector2(12, 18), lit, 5.0)
	match face:
		"ko": _cross(eye, 7.0)
		"hurt": c.draw_polyline(PackedVector2Array([eye + Vector2(6, -9), eye + Vector2(-5, 0), eye + Vector2(6, 9)]), Ink.INK, 4.5)
		"happy": Ink.arc(c, eye + Vector2(0, 5), 8.0, PI * 1.05, PI * 1.95, 8, Ink.INK, 4.5)
		_:
			if dark:
				# Pupila de rendija
				Ink.disc(c, eye + Vector2(1, 0), Vector2(3.6, 13), Ink.INK)
				Ink.dot(c, eye + Vector2(-4, -8), 2.2, Color.WHITE)
			else:
				Ink.disc(c, eye + Vector2(1.5, 1), Vector2(5.5, 9), Ink.INK)
				Ink.dot(c, eye + Vector2(-1, -4), 2.6, Color.WHITE)
	# Ceja: la visera del objetivo
	var brow := 7.0 if face in ["angry", "shout"] or dark else (-5.0 if face == "hurt" else 1.0)
	c.draw_line(Vector2(24, -36 - brow * 0.3), Vector2(55, -36 + brow), Ink.INK, 8.5)
	c.draw_line(Vector2(26, -36 - brow * 0.3), Vector2(53, -36 + brow), pal.trim, 3.5)
	# Boca: la ventanilla por donde pasa la película
	match face:
		"shout":
			Ink.shape(c, PackedVector2Array([Vector2(0, 11), Vector2(29, 9), Vector2(29, 28), Vector2(3, 29)]), Color("4a1420") if not dark else Color("1a0c22"), 4.0)
			for k in 4: c.draw_rect(Rect2(3 + k * 6.5, 11, 4.5, 5), Ink.PAPER)
			if dark:
				for k in 4: c.draw_colored_polygon(PackedVector2Array([Vector2(4 + k * 6.5, 28), Vector2(9 + k * 6.5, 28), Vector2(6.5 + k * 6.5, 20)]), Ink.PAPER)
		"hurt", "ko": c.draw_polyline(PackedVector2Array([Vector2(2, 22), Vector2(9, 16), Vector2(16, 22), Vector2(23, 16), Vector2(29, 20)]), Ink.INK, 4.0)
		_:
			if dark:
				Ink.shape(c, PackedVector2Array([Vector2(-1, 12), Vector2(29, 15), Vector2(28, 24), Vector2(3, 24)]), Color("1a0c22"), 3.5)
				for k in 5: c.draw_colored_polygon(PackedVector2Array([Vector2(1 + k * 5.6, 13), Vector2(6 + k * 5.6, 14), Vector2(3.5 + k * 5.6, 22)]), Ink.PAPER)
			else:
				c.draw_line(Vector2(1, 19), Vector2(28, 17), Ink.INK, 9.0)
				for k in 4: c.draw_rect(Rect2(4 + k * 6.2, 16, 3.8, 4), Ink.PAPER)
				Ink.arc(c, Vector2(4, 14), 5.0, PI * 0.5, PI * 1.1, 5, Ink.INK, 3.0)


# --- Filomena ----------------------------------------------------------------

## Falda larga de campana con el bajo de encaje.
func _gown(p: Dictionary, t: int) -> void:
	var hip: Vector2 = p.hip
	var l: Vector2 = p.fb
	var r: Vector2 = p.ff
	if l.x > r.x:
		l = p.ff
		r = p.fb
	var sway := snappedf(sin(t * 0.07) * 4.0, 1.0)
	var a := (l + Vector2(-32 + sway, -9)).snapped(Vector2.ONE)
	var b := (r + Vector2(24 + sway, -10)).snapped(Vector2.ONE)
	var tl := hip + Vector2(-15, -14)
	var tr := hip + Vector2(17, -14)
	# Enaguas de encaje
	var lace := PackedVector2Array([a + Vector2(6, -14)])
	for i in 13:
		lace.append(a.lerp(b, i / 12.0) + Vector2(0, 9.0 if i % 2 else 2.0))
	lace.append(b + Vector2(-6, -14))
	Ink.shape(c, lace, pal.glove, 4.0)
	# Polisón por detrás y caída por delante
	var pts: Array = [tl, hip + Vector2(-34, -4), hip + Vector2(-42, 16), a.lerp(hip + Vector2(-36, 20), 0.4) + Vector2(-3, 0), a]
	for i in range(1, 6):
		pts.append(a.lerp(b, i / 6.0) + Vector2(0, 4.0 * sin(i * PI / 6.0)))
	pts.append_array([b, b.lerp(tr, 0.5) + Vector2(5, 0), tr])
	Ink.shape(c, Ink.smooth(pts, 3), pal.cloth, 5.0)
	# Pliegues y sobrefalda roja recogida
	for u: float in [0.2, 0.42, 0.66]:
		c.draw_polyline(PackedVector2Array([hip + Vector2((u - 0.5) * 34.0, 4), a.lerp(b, u).lerp(hip, 0.35) + Vector2((u - 0.5) * 12.0, 0), a.lerp(b, u) + Vector2(0, -7)]), pal.plate_lo, 3.8)
	c.draw_line(a.lerp(b, 0.05) + Vector2(2, -9), a.lerp(b, 0.95) + Vector2(-2, -9), pal.trim, 4.0)
	Ink.blob(c, [tl + Vector2(2, 2), hip + Vector2(-36, 2), hip + Vector2(-30, 22), hip + Vector2(-8, 20), hip + Vector2(12, 26), hip + Vector2(27, 14), tr + Vector2(0, 3)], pal.trim, 4.5)
	c.draw_polyline(PackedVector2Array([hip + Vector2(-26, 14), hip + Vector2(-8, 13), hip + Vector2(12, 18)]), pal.cape_in, 3.5)


## Corpiño con botones, cuello alto y camafeo.
func _torso_lady(_t: int) -> void:
	Ink.blob(c, [Vector2(-14, -8), Vector2(-13, -24), Vector2(-21, -48), Vector2(-17, -66), Vector2(-2, -72), Vector2(15, -68), Vector2(26, -52), Vector2(22, -38), Vector2(14, -24), Vector2(16, -8), Vector2(0, -4)], pal.cloth, 5.0)
	_soft([Vector2(-11, -10), Vector2(-10, -24), Vector2(-17, -48), Vector2(-13, -62), Vector2(-6, -44), Vector2(-4, -10)], pal.plate_lo)
	# Pechera de encaje
	Ink.blob(c, [Vector2(4, -66), Vector2(17, -64), Vector2(22, -50), Vector2(13, -28), Vector2(8, -34), Vector2(4, -50)], pal.glove, 3.5)
	for y: float in [-52.0, -42.0, -33.0]:
		Ink.dot(c, Vector2(12.5, y), 2.6, pal.trim)
	# Cuello y camafeo
	Ink.shape(c, PackedVector2Array([Vector2(-9, -64), Vector2(-7, -84), Vector2(9, -85), Vector2(12, -66)]), pal.cloth, 4.5)
	c.draw_line(Vector2(-8, -82), Vector2(9, -83), pal.glove, 4.0)
	Ink.ellipse(c, Vector2(7, -69), Vector2(6, 7), pal.trim, 3.5)
	Ink.dot(c, Vector2(7, -70), 2.4, pal.gem)


## Abanico: open 0 = varilla cerrada, 1 = media luna. Nace en la mano y mira en +x.
func _fan(open: float, sl: float) -> void:
	var r: float = 62.0 * sl
	if open < 0.3:
		c.draw_line(Vector2(-10, 0), Vector2(r, 0), Ink.INK, 15.0)
		c.draw_line(Vector2(-8, 0), Vector2(r - 2, 0), pal.trim, 7.0)
		c.draw_line(Vector2(-8, -1.5), Vector2(r * 0.55, -1.5), pal.gem, 2.5)
		return
	var half := 1.02 * minf(open, 1.4)
	var n := 8
	var rim := PackedVector2Array([Vector2.ZERO])
	for i in n * 2 + 1:
		var a := lerpf(-half, half, i / (n * 2.0))
		rim.append(Vector2.from_angle(a) * (r if i % 2 == 0 else r - 5.0))
	Ink.shape(c, rim, pal.trim, 5.0)
	var band := PackedVector2Array()
	for i in 11: band.append(Vector2.from_angle(lerpf(-half * 0.95, half * 0.95, i / 10.0)) * r * 0.8)
	c.draw_polyline(band, pal.gem, 6.0)
	for i in n + 1:
		c.draw_line(Vector2.ZERO, Vector2.from_angle(lerpf(-half, half, float(i) / n)) * r * 0.95, Color(Ink.INK, 0.75), 2.2)
	Ink.dot(c, Vector2.ZERO, 6.0, Ink.INK)
	Ink.dot(c, Vector2.ZERO, 3.5, pal.gem)


## La cruz de madera de la que cuelgan los hilos.
func _cruceta(at: Vector2, t: int) -> void:
	var a := snappedf(sin(t * 0.09) * 0.12, 0.02)
	for q: Array in [[Vector2(-22, -3), Vector2(26, -9)], [Vector2(-5, -18), Vector2(9, 6)]]:
		var u: Vector2 = at + (q[0] as Vector2).rotated(a)
		var v: Vector2 = at + (q[1] as Vector2).rotated(a)
		c.draw_line(u, v, Ink.INK, 13.0)
		c.draw_line(u.lerp(v, 0.06), u.lerp(v, 0.94), pal.steel, 6.5)


func _head_lady(face: String, t: int) -> void:
	var hair: Color = pal.hair
	var skin: Color = pal.skin
	# Pluma, moño y melena recogida
	var bob := snappedf(sin(t * 0.08) * 4.0, 1.0)
	Ink.blob(c, [Vector2(-10, -46), Vector2(-34, -66 + bob), Vector2(-64, -70 + bob), Vector2(-74, -56 + bob), Vector2(-54, -48 + bob), Vector2(-30, -42), Vector2(-10, -36)], pal.trim, 4.5)
	c.draw_polyline(PackedVector2Array([Vector2(-14, -42), Vector2(-38, -56 + bob), Vector2(-66, -60 + bob)]), pal.cape_in, 3.0)
	Ink.ellipse(c, Vector2(-33, 4), Vector2(16, 17), hair, 5.0)
	Ink.arc(c, Vector2(-33, 4), 9.0, PI * 0.9, PI * 1.7, 7, pal.hair_hi, 3.5)
	Ink.blob(c, [Vector2(-22, 18), Vector2(-31, 0), Vector2(-30, -24), Vector2(-12, -38), Vector2(16, -36), Vector2(27, -20), Vector2(8, -10), Vector2(-8, 12)], hair, 5.0)
	# Cara alargada
	Ink.blob(c, [Vector2(-18, -14), Vector2(-2, -29), Vector2(17, -26), Vector2(27, -10), Vector2(26, 11), Vector2(18, 27), Vector2(10, 34), Vector2(-3, 26), Vector2(-16, 11)], skin, 5.0)
	_soft([Vector2(-14, 4), Vector2(-9, 15), Vector2(4, 29), Vector2(10, 29), Vector2(3, 18), Vector2(-6, 6)], skin.darkened(0.13))
	Ink.dot(c, Vector2(1, 12), 5.0, Color(0.85, 0.3, 0.35, 0.28))
	var e1 := Vector2(6, -2)
	var e2 := Vector2(21, -2)
	match face:
		"hurt":
			for e: Array in [[e1, 1.0], [e2, -1.0]]:
				var s: float = e[1]
				c.draw_polyline(PackedVector2Array([e[0] + Vector2(-6 * s, -6), e[0] + Vector2(5 * s, 0), e[0] + Vector2(-6 * s, 6)]), Ink.INK, 4.5)
		"ko":
			_cross(e1, 5.5)
			_cross(e2, 5.0)
		"happy":
			for e: Vector2 in [e1, e2]: Ink.arc(c, e + Vector2(0, 3), 6.5, PI * 1.05, PI * 1.95, 8, Ink.INK, 4.5)
		_:
			var shut := t % 170 < 7 and face in ["calm", "smug"]
			_pie_eye(e1, Vector2(8.0, 11.5), Color("fbf6ec"), Vector2(2.4, 2.5), shut)
			_pie_eye(e2, Vector2(6.5, 11.0), Color("fbf6ec"), Vector2(2.0, 2.5), shut)
			if not shut and face in ["angry", "shout"]:
				# Ojos bien abiertos: se acabó la compostura
				for l: Array in [[Vector2(-1, -8), Vector2(-8, -12)], [Vector2(1, -12), Vector2(-4, -18)], [Vector2(26, -9), Vector2(32, -13)]]:
					c.draw_line(l[0], l[1], Ink.INK, 3.0)
			elif not shut:
				# Párpados caídos de quien ya ha visto esta función
				var lid := -1.0
				for q: Array in [[e1, 7.5], [e2, 6.0]]:
					var w: float = q[1]
					c.draw_colored_polygon(PackedVector2Array([q[0] + Vector2(-w, -3 + lid), q[0] + Vector2(-w * 0.8, -10), q[0] + Vector2(w * 0.8, -10), q[0] + Vector2(w, -3 + lid)]), Color("a77d96"))
					c.draw_line(q[0] + Vector2(-w - 1, -3 + lid), q[0] + Vector2(w + 1, -3 + lid), Ink.INK, 3.5)
				for l: Array in [[Vector2(-2, -5), Vector2(-9, -9)], [Vector2(-1, -8), Vector2(-7, -14)], [Vector2(26, -6), Vector2(32, -10)]]:
					c.draw_line(l[0], l[1], Ink.INK, 3.0)
	var brow := 3.0 if face in ["angry", "shout"] else (-4.0 if face == "hurt" else -1.0)
	c.draw_polyline(PackedVector2Array([Vector2(-2, -18 - brow), Vector2(5, -21), Vector2(12, -18 + brow)]), hair, 3.4)
	c.draw_polyline(PackedVector2Array([Vector2(18, -18 + brow), Vector2(23, -21), Vector2(29, -18 - brow)]), hair, 3.4)
	# Nariz fina y lunar
	Ink.blob(c, [Vector2(23, -2), Vector2(29, 2), Vector2(35, 8), Vector2(29, 11), Vector2(23, 9)], skin.lightened(0.04), 3.5)
	c.draw_colored_polygon(PackedVector2Array([Vector2(19, -1), Vector2(25, 0), Vector2(25, 8), Vector2(19, 8)]), skin)
	Ink.dot(c, Vector2(6, 22), 2.2, Ink.INK)
	match face:
		"shout":
			Ink.blob(c, [Vector2(11, 16), Vector2(23, 15), Vector2(22, 24), Vector2(16, 28), Vector2(11, 23)], Color("6a1626"), 4.0)
		"hurt", "ko":
			c.draw_polyline(PackedVector2Array([Vector2(9, 22), Vector2(13, 18), Vector2(17, 22), Vector2(22, 18)]), Ink.INK, 4.0)
		"happy":
			Ink.blob(c, [Vector2(10, 16), Vector2(16, 19), Vector2(24, 15), Vector2(20, 23), Vector2(14, 23)], Color("b3283f"), 3.0)
		_:
			# Labios apretados: la que habla no es ella
			Ink.blob(c, [Vector2(11, 19), Vector2(15, 16.5), Vector2(18, 18), Vector2(21, 16), Vector2(24, 18), Vector2(17, 22)], Color("b3283f"), 2.5)
	# Mechón blanco y rizo de la sien
	Ink.blob(c, [Vector2(-24, -14), Vector2(-14, -34), Vector2(10, -38), Vector2(26, -28), Vector2(28, -18), Vector2(12, -26), Vector2(-4, -24), Vector2(-12, -8), Vector2(-12, 14), Vector2(-19, 10)], hair, 4.5)
	c.draw_polyline(PackedVector2Array([Vector2(-6, -30), Vector2(8, -33), Vector2(20, -29)]), Color("efe6d4"), 5.0)
	Ink.ellipse(c, Vector2(-13, 6), Vector2(5, 7), skin, 3.5)
	Ink.ellipse(c, Vector2(-13, 17), Vector2(3.5, 5), pal.gem, 3.0)
	# Chistera pequeña, ladeada
	Ink.shape(c, PackedVector2Array([Vector2(-22, -40), Vector2(-26, -72), Vector2(12, -80), Vector2(15, -47)]), hair.lightened(0.06), 5.0)
	c.draw_line(Vector2(-20, -47), Vector2(13, -54), pal.trim, 8.0)
	c.draw_line(Vector2(-19, -68), Vector2(-17, -54), pal.hair_hi, 4.0)
	Ink.blob(c, [Vector2(-38, -31), Vector2(-20, -42), Vector2(14, -50), Vector2(34, -48), Vector2(30, -40), Vector2(8, -38), Vector2(-20, -30), Vector2(-34, -26)], hair.lightened(0.06), 5.0)


## Chaqueta a cuadros, chaleco y una pajarita más grande que él.
func _torso_dummy(_t: int) -> void:
	Ink.blob(c, [Vector2(-20, 4), Vector2(-19, -20), Vector2(-23, -44), Vector2(-14, -60), Vector2(12, -60), Vector2(24, -44), Vector2(20, -20), Vector2(22, 4), Vector2(8, 9), Vector2(-8, 9)], pal.plate, 5.5)
	for x: float in [-13.0, -4.0]: c.draw_line(Vector2(x, -52), Vector2(x, 4), pal.plate_lo, 3.0)
	for y: float in [-42.0, -28.0, -14.0]: c.draw_line(Vector2(-19, y), Vector2(4, y), pal.plate_lo, 3.0)
	# Camisa y botones
	Ink.shape(c, PackedVector2Array([Vector2(1, -58), Vector2(16, -56), Vector2(20, -38), Vector2(15, -10), Vector2(8, -18)]), Color("efe6d4"), 3.5)
	for y: float in [-34.0, -24.0]: Ink.dot(c, Vector2(13, y), 2.8, Ink.INK)
	# Pajarita
	for s: float in [-1.0, 1.0]:
		Ink.shape(c, PackedVector2Array([Vector2(8, -57), Vector2(8 + 20 * s, -69), Vector2(8 + 20 * s, -46)]), pal.trim, 4.0)
	Ink.ellipse(c, Vector2(8, -57), Vector2(5.5, 6), pal.cape_in, 3.5)


## Cabeza de madera: ojos enormes, chapetas y mandíbula de bisagra.
func _head_dummy(face: String, t: int) -> void:
	var wood: Color = pal.skin
	var open: float = maxf(jaw, {"shout": 1.0, "ko": 0.7, "hurt": 0.8, "happy": 0.4}.get(face, 0.0)) * 15.0
	# Mandíbula: baja recta, como un cajón
	Ink.shape(c, PackedVector2Array([Vector2(4, 12), Vector2(28, 12), Vector2(27, 31), Vector2(6, 31)]), Color("5a1a24"), 0.0)
	Ink.shape(c, PackedVector2Array([Vector2(4, 17 + open), Vector2(28, 17 + open), Vector2(27, 35 + open), Vector2(20, 39 + open), Vector2(8, 38 + open)]), wood.lightened(0.05), 4.5)
	# Cabeza
	Ink.blob(c, [Vector2(-34, 2), Vector2(-33, -24), Vector2(-14, -41), Vector2(14, -41), Vector2(34, -25), Vector2(37, 0), Vector2(31, 16), Vector2(2, 19), Vector2(-3, 34), Vector2(-20, 29)], wood, 5.5)
	for q: Array in [[Vector2(-27, 8), Vector2(-18, 12), Vector2(-14, 24)], [Vector2(-29, -4), Vector2(-20, 0)]]:
		c.draw_polyline(PackedVector2Array(q), wood.darkened(0.2), 3.0)
	c.draw_line(Vector2(3, 17), Vector2(1, 34), Ink.INK, 3.2)
	c.draw_line(Vector2(5, 17), Vector2(29, 16), Ink.INK, 4.0)
	Ink.dot(c, Vector2(-3, 9), 8.0, Color(0.85, 0.25, 0.2, 0.55))
	# Pelo pintado
	Ink.blob(c, [Vector2(-36, 0), Vector2(-37, -26), Vector2(-14, -45), Vector2(18, -44), Vector2(34, -29), Vector2(12, -31), Vector2(-10, -28), Vector2(-20, -14), Vector2(-24, 4)], pal.hair, 5.0)
	c.draw_polyline(PackedVector2Array([Vector2(-27, -22), Vector2(-12, -36), Vector2(8, -38)]), pal.hair_hi, 4.5)
	var e1 := Vector2(5, -10)
	var e2 := Vector2(25, -11)
	match face:
		"ko", "hurt":
			for e: Vector2 in [e1, e2]:
				Ink.ellipse(c, e, Vector2(10, 12), Color("fbf6ec"), 4.0)
			_cross(e1, 5.5)
			_cross(e2, 5.0)
		_:
			# Los ojos van de lado a lado: no se fía de nadie
			var look := Vector2(3.2 if t % 160 < 110 else -3.0, 1.5)
			_pie_eye(e1, Vector2(10.5, 13), Color("fbf6ec"), look, t % 90 < 5 and face == "calm")
			_pie_eye(e2, Vector2(8.5, 12.5), Color("fbf6ec"), look, t % 90 < 5 and face == "calm")
	var brow := 5.0 if face in ["angry", "shout", "smug"] else 0.0
	c.draw_line(Vector2(-6, -26 - brow * 0.4), Vector2(12, -26 + brow), Ink.INK, 5.5)
	c.draw_line(Vector2(19, -26 + brow), Vector2(33, -26 - brow * 0.4), Ink.INK, 5.5)
	# Nariz de bola
	Ink.ellipse(c, Vector2(38, 0), Vector2(8.5, 8), pal.trim.lightened(0.1), 4.0)
	Ink.dot(c, Vector2(36, -3), 2.4, Color("ffd9d0"))
	# Bombín
	Ink.blob(c, [Vector2(-21, -39), Vector2(-20, -59), Vector2(-4, -69), Vector2(14, -66), Vector2(23, -52), Vector2(24, -40)], Color("3a2c30"), 5.0)
	c.draw_line(Vector2(-19, -44), Vector2(23, -44), pal.trim, 6.0)
	Ink.brush(c, PackedVector2Array([Vector2(-31, -36), Vector2(-8, -39), Vector2(18, -39), Vector2(35, -36)]), 13.0, Ink.INK)
	Ink.brush(c, PackedVector2Array([Vector2(-30, -37), Vector2(-8, -40), Vector2(18, -40), Vector2(34, -37)]), 5.0, Color("5a474d"))


# --- Kaze --------------------------------------------------------------------

## Karategi cruzado y cinturón negro con las puntas al viento.
func _torso_gi(t: int) -> void:
	# Faldón
	Ink.shape(c, PackedVector2Array([Vector2(-19, -8), Vector2(20, -8), Vector2(27, 22), Vector2(8, 17), Vector2(3, 24), Vector2(-24, 21)]), pal.plate, 4.5)
	Ink.blob(c, [Vector2(-18, 0), Vector2(-17, -14), Vector2(-22, -38), Vector2(-19, -60), Vector2(-4, -69), Vector2(15, -66), Vector2(24, -50), Vector2(21, -32), Vector2(17, -14), Vector2(19, 0), Vector2(0, 4)], pal.plate, 5.0)
	_soft([Vector2(-14, -2), Vector2(-13, -14), Vector2(-18, -38), Vector2(-15, -56), Vector2(-7, -40), Vector2(-7, -2)], pal.plate_lo)
	# Solapas sobre una camiseta del color de la cinta
	Ink.shape(c, PackedVector2Array([Vector2(-4, -67), Vector2(16, -66), Vector2(9, -44)]), pal.trim, 3.0)
	for q: Array in [[Vector2(-9, -67), Vector2(13, -34), Vector2(18, -10)], [Vector2(19, -64), Vector2(9, -42), Vector2(-13, -12)]]:
		c.draw_polyline(PackedVector2Array(q), Ink.INK, 12.0)
		c.draw_polyline(PackedVector2Array(q), pal.cloth_hi, 6.0)
	# Cinturón
	var sway := sin(t * 0.09) * 4.0
	for q: Array in [[Vector2(7, -4), Vector2(15 + sway, 13), Vector2(12 + sway * 1.6, 32)], [Vector2(5, -4), Vector2(3 + sway * 0.7, 15), Vector2(-3 + sway * 1.3, 29)]]:
		Ink.brush(c, PackedVector2Array(q), 10.0, Ink.INK)
		Ink.brush(c, PackedVector2Array(q), 5.0, pal.steel.lightened(0.12))
		c.draw_line((q[2] as Vector2) + Vector2(-2, -4), (q[2] as Vector2) + Vector2(3, -4), pal.trim, 3.0)
	c.draw_line(Vector2(-19, -6), Vector2(20, -6), Ink.INK, 14.0)
	c.draw_line(Vector2(-17, -6), Vector2(18, -6), pal.steel.lightened(0.12), 7.5)
	Ink.ellipse(c, Vector2(6, -5), Vector2(8, 7), pal.steel.lightened(0.2), 3.5)


## Punto del que cuelga la coleta, en el espacio del cuerpo.
func ponytail(p: Dictionary) -> Vector2:
	var tilt := deg_to_rad(p.lean * 0.4 + p.head)
	return shoulder(p) + Vector2(0, -rig.neck).rotated(deg_to_rad(p.lean) * 0.8) + p.hoff + Vector2(-27, -31).rotated(tilt)


func _head_karate(face: String, t: int) -> void:
	var hair: Color = pal.hair
	var skin: Color = pal.skin
	# Casco de pelo recogido hacia la coleta
	Ink.blob(c, [Vector2(-22, 16), Vector2(-32, -2), Vector2(-33, -22), Vector2(-22, -38), Vector2(2, -43), Vector2(22, -35), Vector2(28, -18), Vector2(4, -8), Vector2(-10, 10)], hair, 5.0)
	# Cara
	Ink.blob(c, [Vector2(-18, -12), Vector2(-2, -27), Vector2(18, -25), Vector2(29, -8), Vector2(28, 11), Vector2(18, 26), Vector2(9, 30), Vector2(-7, 23), Vector2(-17, 10)], skin, 5.0)
	_soft([Vector2(-14, 4), Vector2(-9, 15), Vector2(4, 26), Vector2(12, 25), Vector2(4, 17), Vector2(-6, 7)], skin.darkened(0.16))
	var e1 := Vector2(7, -1)
	var e2 := Vector2(22, -1)
	match face:
		"hurt":
			for e: Array in [[e1, 1.0], [e2, -1.0]]:
				var s: float = e[1]
				c.draw_polyline(PackedVector2Array([e[0] + Vector2(-6 * s, -6), e[0] + Vector2(5 * s, 0), e[0] + Vector2(-6 * s, 6)]), Ink.INK, 4.5)
		"ko":
			_cross(e1, 5.5)
			_cross(e2, 5.0)
		"happy":
			for e: Vector2 in [e1, e2]: Ink.arc(c, e + Vector2(0, 4), 6.5, PI * 1.05, PI * 1.95, 8, Ink.INK, 4.5)
		_:
			if t % 240 < 7 and face == "calm":
				for e: Vector2 in [e1, e2]: c.draw_line(e + Vector2(-7, 1), e + Vector2(6, 1), Ink.INK, 3.5)
			else:
				_pie_eye(e1, Vector2(8, 12), Color("f9f4e8"), Vector2(2.0, 1.5), false)
				_pie_eye(e2, Vector2(6.5, 11.5), Color("f9f4e8"), Vector2(1.8, 1.5), false)
			# Pestañas
			for l: Array in [[Vector2(0, -8), Vector2(-7, -12)], [Vector2(2, -11), Vector2(-3, -17)], [Vector2(27, -8), Vector2(32, -12)]]:
				c.draw_line(l[0], l[1], Ink.INK, 3.2)
	var brow := 3.5 if face in ["angry", "shout"] else (-3.0 if face == "hurt" else 0.5)
	c.draw_line(Vector2(0, -19 - brow), Vector2(12, -18 + brow * 0.7), hair.darkened(0.2), 3.8)
	c.draw_line(Vector2(19, -18 + brow * 0.7), Vector2(28, -19 - brow), hair.darkened(0.2), 3.8)
	Ink.dot(c, Vector2(0, 11), 4.5, Color(0.8, 0.3, 0.3, 0.28))
	# Nariz con su tirita: gajes del oficio
	Ink.blob(c, [Vector2(25, 0), Vector2(31, 2), Vector2(36, 7), Vector2(31, 11), Vector2(25, 10)], skin.lightened(0.05), 3.5)
	c.draw_colored_polygon(PackedVector2Array([Vector2(21, 0), Vector2(27, 1), Vector2(27, 9), Vector2(21, 9)]), skin)
	c.draw_line(Vector2(22, 3), Vector2(32, 5), Color("f1dcc4"), 5.5)
	match face:
		"shout":
			Ink.blob(c, [Vector2(9, 14), Vector2(24, 13), Vector2(23, 23), Vector2(15, 27), Vector2(9, 21)], Color("4a1420"), 4.0)
			c.draw_line(Vector2(12, 15.5), Vector2(22, 14.7), Color("f4eedb"), 3.0)
		"hurt", "ko":
			c.draw_polyline(PackedVector2Array([Vector2(8, 21), Vector2(12, 17), Vector2(17, 21), Vector2(22, 17)]), Ink.INK, 4.0)
		"happy":
			Ink.arc(c, Vector2(15, 12), 8.0, PI * 0.1, PI * 0.9, 8, Ink.INK, 4.0)
		_:
			Ink.blob(c, [Vector2(11, 18), Vector2(15, 16), Vector2(18, 17), Vector2(21, 15.5), Vector2(24, 18), Vector2(17, 21)], Color("b4525a"), 2.5)
	# Flequillo partido y mechón junto a la oreja
	Ink.blob(c, [Vector2(-26, -10), Vector2(-20, -32), Vector2(2, -41), Vector2(22, -34), Vector2(31, -19), Vector2(20, -25), Vector2(9, -26), Vector2(3, -18), Vector2(0, -27), Vector2(-10, -20), Vector2(-14, -4), Vector2(-13, 13), Vector2(-19, 10)], hair, 4.5)
	c.draw_polyline(Ink.hose_curve(Vector2(-20, -22), Vector2(12, -35), 38.0, -1.0), pal.hair_hi, 4.5)
	Ink.ellipse(c, Vector2(-13, 5), Vector2(5.5, 7.5), skin, 3.5)
	# Lazo de la coleta
	var o := Vector2(-28, -30)
	for q: Array in [[Vector2(-4, -17), Vector2(-17, -13)], [Vector2(8, -15), Vector2(-2, -21)]]:
		Ink.shape(c, PackedVector2Array([o, o + q[0], o + q[1]]), pal.trim, 4.0)
	Ink.ellipse(c, o, Vector2(7, 7), pal.trim, 4.0)


# --- Flambé ------------------------------------------------------------------

## Maillot de circo: escote en pico, rombos y una estrella dorada.
func _torso_acrobat(_t: int) -> void:
	Ink.blob(c, [Vector2(-16, 12), Vector2(-15, -10), Vector2(-22, -38), Vector2(-20, -60), Vector2(-3, -69), Vector2(17, -66), Vector2(27, -50), Vector2(22, -30), Vector2(15, -10), Vector2(18, 11), Vector2(1, 17)], pal.cloth, 5.0)
	_soft([Vector2(-12, 10), Vector2(-12, -10), Vector2(-18, -38), Vector2(-15, -55), Vector2(-7, -38), Vector2(-5, 11)], pal.plate_lo)
	# Pecho al aire, faltaría más
	Ink.blob(c, [Vector2(-8, -66), Vector2(20, -65), Vector2(18, -52), Vector2(9, -38), Vector2(1, -50)], pal.skin, 3.5)
	c.draw_line(Vector2(7, -56), Vector2(8, -47), pal.skin.darkened(0.35), 3.0)
	c.draw_polyline(PackedVector2Array([Vector2(-10, -67), Vector2(0, -49), Vector2(9, -35), Vector2(19, -51), Vector2(22, -64)]), pal.trim, 4.0)
	c.draw_colored_polygon(Ink.star(Vector2(6, -20), 5.5, 13.0, 5, -PI / 2), pal.trim)
	# Fajín
	c.draw_line(Vector2(-16, -3), Vector2(17, -3), Ink.INK, 13.0)
	c.draw_line(Vector2(-14, -3), Vector2(15, -3), pal.trim, 7.0)
	for k in 3: c.draw_line(Vector2(-9 + k * 9, -6), Vector2(-7 + k * 9, 0), pal.cape_in, 2.5)


## Maza de malabares con la cabeza ardiendo.
func _club(p: Dictionary, t: int) -> void:
	if p.prop == "none":
		return
	var L: float = rig.blade_to * p.sl
	c.draw_line(Vector2(-14, 0), Vector2(L * 0.45, 0), Ink.INK, 11.0)
	c.draw_line(Vector2(-12, 0), Vector2(L * 0.45, 0), pal.glove, 5.0)
	Ink.blob(c, [Vector2(L * 0.3, -5), Vector2(L * 0.55, -10), Vector2(L * 0.86, -9), Vector2(L * 0.95, 0), Vector2(L * 0.86, 9), Vector2(L * 0.55, 10), Vector2(L * 0.3, 5)], pal.plate, 4.5)
	c.draw_line(Vector2(L * 0.56, -8), Vector2(L * 0.56, 8), pal.trim, 5.0)
	Ink.dot(c, Vector2(-15, 0), 6.0, Ink.INK)
	Ink.dot(c, Vector2(-15, 0), 3.5, pal.trim)
	# La llama siempre sube, gire como gire la maza
	c.draw_set_transform_matrix(_x * Transform2D(0.0, _flame_at(p, L)))
	Ink.flame(c, Vector2(0, 8), 14.0, 40.0, Acceso.tick(t, 3), pal.hair, pal.gem, 4.5)


func _flame_at(p: Dictionary, L: float) -> Vector2:
	return hand(p) + Vector2.from_angle(deg_to_rad(p.sw)) * L * 0.9


## Melena de fuego, bigote de manillar y la barbilla bien alta.
func _head_fire(face: String, t: int) -> void:
	var skin: Color = pal.skin
	# Llamas de atrás hacia delante
	for q: Array in [[Vector2(-26, 2), 13.0, 40.0, 0], [Vector2(-18, -14), 16.0, 52.0, 1], [Vector2(14, -20), 14.0, 44.0, 2], [Vector2(-2, -18), 18.0, 66.0, 3]]:
		Ink.flame(c, q[0], q[1], q[2], Acceso.tick(t, 3) + q[3], pal.hair, pal.hair_hi, 5.0, -0.22)
	Ink.blob(c, [Vector2(-26, 6), Vector2(-26, -14), Vector2(-10, -28), Vector2(14, -27), Vector2(29, -12), Vector2(29, 8), Vector2(24, 24), Vector2(10, 34), Vector2(-8, 30), Vector2(-20, 20)], skin, 5.0)
	_soft([Vector2(-21, 6), Vector2(-21, -10), Vector2(-13, -20), Vector2(-14, 2), Vector2(-7, 24), Vector2(-16, 17)], skin.darkened(0.14))
	# Patilla en punta y oreja con aro
	Ink.blob(c, [Vector2(-22, -18), Vector2(-8, -24), Vector2(8, -25), Vector2(24, -19), Vector2(12, -17), Vector2(-4, -17), Vector2(-12, -6), Vector2(-14, 8), Vector2(-20, -2)], pal.hair, 4.0)
	Ink.ellipse(c, Vector2(-16, 6), Vector2(6, 8), skin, 3.5)
	Ink.arc(c, Vector2(-16, 17), 4.5, 0, TAU, 9, pal.trim, 2.5)
	var e1 := Vector2(6, -4)
	var e2 := Vector2(22, -4)
	match face:
		"hurt":
			for e: Array in [[e1, 1.0], [e2, -1.0]]:
				var s: float = e[1]
				c.draw_polyline(PackedVector2Array([e[0] + Vector2(-6 * s, -6), e[0] + Vector2(5 * s, 0), e[0] + Vector2(-6 * s, 6)]), Ink.INK, 4.0)
		"ko":
			_cross(e1, 5.5)
			_cross(e2, 5.0)
		"happy":
			for e: Vector2 in [e1, e2]: Ink.arc(c, e + Vector2(0, 4), 6.5, PI * 1.05, PI * 1.95, 8, Ink.INK, 4.0)
		_:
			var blink := t % 210 < 7
			_pie_eye(e1, Vector2(7.5, 10), Color("fbf5e4"), Vector2(1.6, 1), blink)
			_pie_eye(e2, Vector2(6.2, 10), Color("fbf5e4"), Vector2(1.4, 1), blink)
			if face == "smug" and not blink:
				for e: Vector2 in [e1, e2]: c.draw_line(e + Vector2(-9, -6), e + Vector2(8, -5), skin.darkened(0.12), 7.0)
	# Cejas encendidas
	var tilt := 5.0 if face in ["angry", "shout"] else (-3.0 if face in ["hurt", "happy"] else 0.0)
	c.draw_line(e1 + Vector2(-8, -15 - tilt * 0.6), e1 + Vector2(7, -15 + tilt), Ink.INK, 6.5)
	c.draw_line(e2 + Vector2(-6, -15 + tilt), e2 + Vector2(8, -16 - tilt * 0.6), Ink.INK, 6.0)
	Ink.dot(c, Vector2(-1, 12), 4.5, Color(0.88, 0.42, 0.32, 0.4))
	# Narizota aguileña
	Ink.blob(c, [Vector2(14, -2), Vector2(24, -1), Vector2(38, 7), Vector2(36, 13), Vector2(24, 13), Vector2(14, 9)], skin.lightened(0.05), 4.5)
	# Boca bajo el bigote
	if face in ["shout", "happy"]:
		Ink.blob(c, [Vector2(8, 20), Vector2(20, 19), Vector2(29, 20), Vector2(25, 30), Vector2(16, 32), Vector2(9, 27)], Color("5e1f24"), 3.5)
		c.draw_line(Vector2(11, 22), Vector2(27, 21), Color("fbf5e4"), 3.5)
	elif face in ["hurt", "ko"]:
		c.draw_polyline(PackedVector2Array([Vector2(9, 27), Vector2(15, 23), Vector2(21, 27), Vector2(27, 23)]), Ink.INK, 3.5)
	else:
		c.draw_polyline(PackedVector2Array([Vector2(12, 25), Vector2(20, 27), Vector2(27, 24)]), Ink.INK, 3.5)
	# Bigote de manillar
	var twirl := sin(t * 0.08) * 1.5
	for s: float in [-1.0, 1.0]:
		var m := PackedVector2Array([Vector2(21, 15), Vector2(21 + s * 10, 18), Vector2(21 + s * 21, 15), Vector2(21 + s * 26, 7 + twirl * s), Vector2(21 + s * 21, 3 + twirl * s)])
		Ink.brush(c, m, 7.0, Ink.INK)
		Ink.brush(c, m, 2.2, pal.hair)


# --- Osario ------------------------------------------------------------------

## Faldón del hábito: cae de la cadera a los pies y acaba en jirones.
func _robe(p: Dictionary, t: int) -> void:
	var hip: Vector2 = p.hip
	var l: Vector2 = p.fb
	var r: Vector2 = p.ff
	if l.x > r.x:
		l = p.ff
		r = p.fb
	var sway := snappedf(sin(t * 0.08) * 3.0, 1.0)
	var a := (l + Vector2(-20 + sway, -13)).snapped(Vector2.ONE)
	var b := (r + Vector2(17 + sway, -15)).snapped(Vector2.ONE)
	var top := [hip + Vector2(23, -8), hip + Vector2(-23, -8)]
	var pts := PackedVector2Array([top[1], (top[1] as Vector2).lerp(a, 0.55) + Vector2(-5, 0), a])
	for i in range(1, 8):
		var u := i / 8.0
		pts.append(a.lerp(b, u) + Vector2(0, (9.0 + 7.0 * Ink.noise(i)) if i % 2 else -7.0))
	pts.append_array(PackedVector2Array([b, (top[0] as Vector2).lerp(b, 0.55) + Vector2(5, 0), top[0]]))
	Ink.shape(c, pts, pal.cloth, 5.0)
	# Pliegues
	c.draw_colored_polygon(PackedVector2Array([top[1] + Vector2(4, 4), (top[1] as Vector2).lerp(a, 0.55) + Vector2(0, 0), a + Vector2(5, -5), a.lerp(b, 0.24) + Vector2(0, -9), hip + Vector2(-9, 0)]), pal.plate_lo)
	for u: float in [0.5, 0.74]:
		c.draw_line(hip + Vector2((u - 0.5) * 30.0, 6), a.lerp(b, u) + Vector2(0, -11), pal.plate_lo, 3.5)


func _torso_monk(t: int) -> void:
	Ink.blob(c, [Vector2(-22, 10), Vector2(-23, -16), Vector2(-28, -46), Vector2(-21, -66), Vector2(-2, -74), Vector2(20, -69), Vector2(29, -50), Vector2(25, -18), Vector2(24, 10), Vector2(0, 15)], pal.cloth, 5.5)
	_soft([Vector2(-18, 8), Vector2(-19, -16), Vector2(-24, -46), Vector2(-17, -60), Vector2(-10, -40), Vector2(-10, 9)], pal.plate_lo)
	# Escapulario
	Ink.shape(c, PackedVector2Array([Vector2(-6, -66), Vector2(17, -66), Vector2(19, -4), Vector2(12, 2), Vector2(5, -3), Vector2(-3, 3)]), pal.cape, 3.5)
	# Cadena cruzada al pecho
	Ink.chain(c, PackedVector2Array([Vector2(-24, -54), Vector2(0, -36), Vector2(25, -14)]), 14.0, pal.steel.darkened(0.12))
	# Cíngulo con un manojo de llaves y una calaverita
	c.draw_line(Vector2(-22, 0), Vector2(23, 0), Ink.INK, 11.0)
	c.draw_line(Vector2(-20, 0), Vector2(21, 0), pal.trim, 5.0)
	var sw := sin(t * 0.09) * 0.16
	for k in 2:
		var d := Vector2.from_angle(PI * 0.5 + sw + 0.35 - k * 0.6)
		var q := Vector2(-12, 5)
		c.draw_line(q, q + d * 24.0, Ink.INK, 7.0)
		c.draw_line(q, q + d * 23.0, pal.steel, 3.0)
		c.draw_line(q + d * 20.0, q + d * 20.0 + d.orthogonal() * 7.0, Ink.INK, 6.0)
	Ink.ellipse(c, Vector2(12, 3), Vector2(9, 9), pal.skin, 3.5)
	c.draw_rect(Rect2(7.5, 8, 9, 7), Ink.INK)
	c.draw_rect(Rect2(9.5, 8, 5, 5), pal.skin)
	Ink.dot(c, Vector2(9, 3), 2.6, Ink.INK)
	Ink.dot(c, Vector2(15, 3), 2.4, Ink.INK)


## Grillete abierto en la punta de una cadena.
func _manacle(at: Vector2, d: Vector2, size: float) -> void:
	var o := at + d * size
	c.draw_arc(o, size, d.angle() + 0.5, d.angle() + TAU - 0.5, 20, Ink.INK, size * 0.8)
	c.draw_arc(o, size, d.angle() + 0.62, d.angle() + TAU - 0.62, 20, pal.steel, size * 0.36)


## Cadena de la mano: colgando en reposo, recta como un látigo al atacar.
func _shackles(p: Dictionary, hf: Vector2, x: Transform2D, t: int) -> void:
	c.draw_set_transform_matrix(x)
	if p.ln < 6.0:
		var end := hf + Vector2(sin(t * 0.07) * 4.0, 30).rotated(-deg_to_rad(p.rot))
		Ink.chain(c, PackedVector2Array([hf, end]), 15.0, pal.steel)
		_manacle(end, (end - hf).normalized(), 10.0)
		return
	var dir := Vector2.from_angle(deg_to_rad(p.sw))
	var L: float = rig.blade_to + p.ln
	var pts := PackedVector2Array()
	for i in 9:
		var u := i / 8.0
		pts.append(hf + dir * L * u + dir.orthogonal() * sin(u * PI * 2.0 + t * 0.5) * 7.0 * sin(u * PI))
	Ink.chain(c, pts, 19.0, pal.steel)
	_manacle(pts[-1], dir, 14.0)


## Capucha honda: dentro solo hay negrura y dos brasas verdes.
func _head_hood(face: String, t: int) -> void:
	# Pico de la capucha caído hacia atrás
	Ink.blob(c, [Vector2(-18, -30), Vector2(-38, -34), Vector2(-60, -18), Vector2(-66, 6), Vector2(-52, -2), Vector2(-36, 4), Vector2(-26, 10)], pal.plate_lo, 5.0)
	Ink.blob(c, [Vector2(-32, 32), Vector2(-38, 2), Vector2(-30, -28), Vector2(-6, -46), Vector2(20, -44), Vector2(39, -26), Vector2(44, 0), Vector2(38, 26), Vector2(24, 42), Vector2(-6, 46)], pal.hair, 5.5)
	_soft([Vector2(-27, 28), Vector2(-33, 2), Vector2(-25, -24), Vector2(-12, -34), Vector2(-18, -4), Vector2(-12, 38)], pal.cape_in)
	c.draw_polyline(PackedVector2Array([Vector2(-8, -40), Vector2(8, -43), Vector2(22, -38)]), pal.hair_hi, 4.5)
	# Hueco
	Ink.blob(c, [Vector2(-9, 24), Vector2(-13, 0), Vector2(-4, -21), Vector2(14, -29), Vector2(31, -20), Vector2(38, -2), Vector2(34, 19), Vector2(20, 33), Vector2(4, 33)], Color("0b0e0d"), 5.0)
	c.draw_polyline(PackedVector2Array([Vector2(-15, 24), Vector2(-19, 0), Vector2(-9, -25), Vector2(13, -35)]), pal.hair_hi, 3.0)
	var g: Color = pal.gem
	var e1 := Vector2(6, -2)
	var e2 := Vector2(25, -2)
	match face:
		"hurt":
			for e: Array in [[e1, 1.0], [e2, -1.0]]:
				var s: float = e[1]
				c.draw_polyline(PackedVector2Array([e[0] + Vector2(-6 * s, -7), e[0] + Vector2(5 * s, 0), e[0] + Vector2(-6 * s, 7)]), g, 4.5)
		"ko":
			_cross(e1, 6.0, g)
			_cross(e2, 5.5, g)
		"happy":
			for e: Vector2 in [e1, e2]:
				Ink.arc(c, e + Vector2(0, 4), 7.0, PI * 1.05, PI * 1.95, 8, g, 4.5)
		_:
			if t % 230 < 8 and face == "calm":
				for e: Vector2 in [e1, e2]: c.draw_line(e + Vector2(-6, 2), e + Vector2(6, 2), g, 3.5)
			else:
				var pulse := 0.2 + 0.08 * sin(t * 0.13)
				for e: Array in [[e1, 8.0], [e2, 7.0]]:
					Ink.dot(c, e[0], 16.0, Color(pal.glow, pulse))
					Ink.disc(c, e[0], Vector2(e[1], 11.0), g)
					Ink.disc(c, e[0] + Vector2(1.5, 2.5), Vector2(e[1] * 0.55, 6.5), Color("0b0e0d"))
					c.draw_colored_polygon(PackedVector2Array([e[0] + Vector2(1, 2), e[0] + Vector2(-4.5, -4), e[0] + Vector2(0.5, -5.5)]), g)
				if face in ["angry", "shout", "smug"]:
					c.draw_line(e1 + Vector2(-10, -14), e1 + Vector2(9, -6), Color("0b0e0d"), 8.0)
					c.draw_line(e2 + Vector2(-9, -6), e2 + Vector2(10, -14), Color("0b0e0d"), 8.0)
	# Dentadura de calabaza, solo cuando grita o sonríe
	if face in ["shout", "happy"]:
		Ink.shape(c, PackedVector2Array([Vector2(3, 14), Vector2(9, 18), Vector2(13, 14), Vector2(18, 18), Vector2(23, 14), Vector2(29, 13), Vector2(25, 24), Vector2(19, 21), Vector2(15, 26), Vector2(10, 22)]), g, 0.0)


# --- Toki --------------------------------------------------------------------

static func _spiral(at: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 22:
		var u := i / 21.0
		out.append(at + Vector2.from_angle(u * TAU * 1.9) * r * u)
	return out


## Bloque de basalto con petroglifos y un cordel ocre a la cintura.
func _torso_stone(t: int) -> void:
	Ink.blob(c, [Vector2(-30, 12), Vector2(-37, -14), Vector2(-42, -44), Vector2(-33, -70), Vector2(-6, -79), Vector2(26, -75), Vector2(43, -52), Vector2(41, -18), Vector2(32, 12), Vector2(0, 18)], pal.skin, 6.0)
	_soft([Vector2(-26, 9), Vector2(-33, -14), Vector2(-37, -44), Vector2(-29, -64), Vector2(-20, -44), Vector2(-20, -10), Vector2(-12, 12)], pal.plate_lo)
	_soft([Vector2(6, -70), Vector2(26, -68), Vector2(37, -50), Vector2(26, -56)], pal.cloth_hi)
	# Collar y pectorales tallados
	c.draw_polyline(Ink.hose_curve(Vector2(-22, -60), Vector2(34, -58), 66.0, 1.0), Ink.INK, 3.5)
	# Petroglifos: espiral y olas
	c.draw_polyline(_spiral(Vector2(10, -33), 13.0), pal.plate_lo, 4.0)
	for k in 2:
		c.draw_polyline(PackedVector2Array([Vector2(-12, -14 + k * 8), Vector2(-3, -18 + k * 8), Vector2(6, -13 + k * 8), Vector2(15, -18 + k * 8), Vector2(25, -13 + k * 8)]), pal.plate_lo, 3.0)
	# Grietas y musgo
	c.draw_polyline(PackedVector2Array([Vector2(35, -40), Vector2(28, -30), Vector2(33, -22), Vector2(27, -12)]), Ink.INK, 3.0)
	_soft([Vector2(-33, -58), Vector2(-22, -70), Vector2(-10, -72), Vector2(-20, -62), Vector2(-28, -50)], Color(0.38, 0.47, 0.28))
	# Cordel y faldellín
	Ink.shape(c, PackedVector2Array([Vector2(-12, 2), Vector2(20, 2), Vector2(23, 26), Vector2(12, 22), Vector2(4, 31), Vector2(-4, 22), Vector2(-14, 26)]), pal.trim, 4.5)
	c.draw_line(Vector2(-33, 2), Vector2(35, 2), Ink.INK, 12.0)
	c.draw_line(Vector2(-31, 2), Vector2(33, 2), pal.trim.lightened(0.18), 5.5)
	for k in 7:
		c.draw_line(Vector2(-27 + k * 10, -1), Vector2(-23 + k * 10, 5), Ink.INK, 2.2)


# --- Voltia ------------------------------------------------------------------

func _jet(foot: Vector2, ang: float, power: float, t: int) -> void:
	var a := deg_to_rad(ang)
	var from := foot + Vector2(-14, -8).rotated(a)
	var out := Vector2(-1, 0.25).rotated(a)
	var n := out.orthogonal()
	var L := power * (30.0 + 12.0 * sin(t * 1.3))
	Ink.shape(c, PackedVector2Array([from - n * 9.0, from + out * L * 0.5 - n * 6.0, from + out * L * 1.25, from + out * L * 0.5 + n * 6.0, from + n * 9.0]), pal.glow, 4.0)
	c.draw_line(from, from + out * L * 0.7, Color(1, 1, 1), 5.0)


func _torso_volt(t: int) -> void:
	# Mono de piloto con placas cromadas
	Ink.blob(c, [Vector2(-15, 10), Vector2(-14, -10), Vector2(-19, -36), Vector2(-17, -60), Vector2(-4, -68), Vector2(14, -65), Vector2(22, -50), Vector2(19, -32), Vector2(14, -12), Vector2(17, 9), Vector2(1, 14)], pal.cloth, 5.0)
	_soft([Vector2(-12, 7), Vector2(-11, -10), Vector2(-15, -36), Vector2(-13, -56), Vector2(-6, -40), Vector2(-5, 8)], pal.cloth.darkened(0.3))
	# Peto con el rayo
	Ink.blob(c, [Vector2(-15, -54), Vector2(-2, -65), Vector2(14, -62), Vector2(23, -48), Vector2(17, -34), Vector2(2, -29), Vector2(-13, -36)], pal.plate, 4.5)
	Ink.shape(c, PackedVector2Array([Vector2(9, -60), Vector2(-1, -46), Vector2(6, -46), Vector2(0, -33), Vector2(15, -49), Vector2(8, -49), Vector2(14, -60)]), pal.gem, 3.0)
	# Costuras de neón
	var pulse := 0.65 + 0.35 * sin(t * 0.2)
	c.draw_line(Vector2(5, -26), Vector2(3, -8), Color(pal.glow, pulse), 3.0)
	c.draw_line(Vector2(-11, -28), Vector2(-9, -8), Color(pal.glow, pulse * 0.7), 3.0)
	# Cinturón con pila
	c.draw_line(Vector2(-16, -3), Vector2(16, -3), Ink.INK, 12.0)
	c.draw_line(Vector2(-14, -3), Vector2(14, -3), pal.plate_lo, 6.0)
	Ink.ellipse(c, Vector2(4, -3), Vector2(7.5, 7.5), pal.gem, 3.5)
	Ink.dot(c, Vector2(4, -3), 3.0, Color(1, 1, 1, pulse))


## Vara Tesla: mango, espiras y bola. Con "ln" escupe un filo de rayo.
func _baton(ln: float, t: int) -> void:
	var L: float = rig.blade_to
	if ln > 4.0:
		Ink.bolt(c, Vector2(L - 4, 0), Vector2(L + ln, 0), 13.0, Acceso.tick(t, 2), 11.0, pal.glow)
		Ink.bolt(c, Vector2(L - 4, 0), Vector2(L + ln * 0.8, 0), 20.0, Acceso.tick(t, 2) + 50, 4.0, pal.gem, false)
	c.draw_line(Vector2(-18, 0), Vector2(L - 8, 0), Ink.INK, 13.0)
	c.draw_line(Vector2(-16, 0), Vector2(16, 0), pal.cloth_hi, 6.0)
	c.draw_line(Vector2(18, 0), Vector2(L - 10, 0), pal.steel, 6.0)
	for k in 3:
		var x := 24.0 + k * 11.0
		c.draw_line(Vector2(x, -9), Vector2(x + 2, 9), Ink.INK, 7.5)
		c.draw_line(Vector2(x, -8), Vector2(x + 2, 8), pal.trim, 3.5)
	Ink.ellipse(c, Vector2(L - 4, 0), Vector2(10, 10), pal.glow, 4.5)
	Ink.dot(c, Vector2(L - 7, -3), 3.5, Color.WHITE)
	if t % 14 < 6:
		var a := noise_angle(t / 14)
		Ink.bolt(c, Vector2(L - 4, 0), Vector2(L - 4, 0) + Vector2.from_angle(a) * 27.0, 6.0, Acceso.tick(t, 3), 3.0, pal.gem, false)


static func noise_angle(i: int) -> float:
	return Ink.noise(i * 3 + 1) * TAU


# --- Cabezas -----------------------------------------------------------------

func head(face: String, t: int) -> void:
	match key:
		"aurelio": _head_light(face, t)
		"morvane": _head_dark(face, t)
		"voltia": _head_volt(face, t)
		"toki": _head_stone(face, t)
		"osario": _head_hood(face, t)
		"flambe": _head_fire(face, t)
		"kaze": _head_karate(face, t)
		"filomena": _head_lady(face, t)
		"astilla": _head_dummy(face, t)
		"lumen", "umbra": _head_projector(face, t)
		"fortuna": _head_gambler(face, t)
		"misiva": _head_post(face, t)
		_: _head_water(face, t)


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


func _head_water(face: String, t: int) -> void:
	var bob := snappedf(sin(t * 0.08) * 1.5, 0.5)
	# Nuca y oreja
	Ink.blob(c, [Vector2(-26, -14), Vector2(-4, -30), Vector2(22, -26), Vector2(33, -8), Vector2(32, 14), Vector2(16, 28), Vector2(-6, 28), Vector2(-25, 14)], pal.skin)
	Ink.ellipse(c, Vector2(-20, 4), Vector2(8, 10), pal.skin, 4.5)
	# Ojos
	var e1 := Vector2(7, -5)
	var e2 := Vector2(24, -5)
	match face:
		"hurt":
			for e: Array in [[e1, 1.0], [e2, -1.0]]:
				var s: float = e[1]
				c.draw_polyline(PackedVector2Array([e[0] + Vector2(-6 * s, -6), e[0] + Vector2(5 * s, 0), e[0] + Vector2(-6 * s, 6)]), Ink.INK, 4.5)
		"ko":
			_cross(e1, 6.0)
			_cross(e2, 5.5)
		"happy":
			for e: Vector2 in [e1, e2]:
				Ink.arc(c, e + Vector2(0, 4), 7.0, PI * 1.05, PI * 1.95, 8, Ink.INK, 4.5)
		_:
			var blink := t % 190 < 7 and face == "calm"
			_pie_eye(e1, Vector2(7, 10), Color("f4eedb"), Vector2(1.6, 1.5), blink)
			_pie_eye(e2, Vector2(6, 9.5), Color("f4eedb"), Vector2(1.4, 1.5), blink)
	# Barba enorme
	Ink.blob(c, [Vector2(-25, 4), Vector2(-14, 8), Vector2(2, 10), Vector2(20, 9), Vector2(34, 6), Vector2(41, 18), Vector2(35 + bob, 33), Vector2(27 + bob, 30), Vector2(22 + bob, 47), Vector2(12 + bob, 41), Vector2(2 + bob, 53),
		Vector2(-7 + bob, 42), Vector2(-19, 42), Vector2(-22, 28), Vector2(-32, 22)], pal.hair)
	c.draw_line(Vector2(-12, 24), Vector2(-6, 36), pal.hair.darkened(0.28), 3.5)
	c.draw_line(Vector2(4, 32), Vector2(6, 43), pal.hair.darkened(0.28), 3.5)
	c.draw_line(Vector2(25, 26), Vector2(23, 36), pal.hair.darkened(0.28), 3.5)
	# Boca
	match face:
		"shout":
			Ink.blob(c, [Vector2(8, 19), Vector2(28, 18), Vector2(27, 29), Vector2(17, 34), Vector2(8, 28)], Color("4a1420"), 4.0)
			c.draw_line(Vector2(12, 20.5), Vector2(25, 19.5), Color("f4eedb"), 3.0)
		"hurt", "ko":
			c.draw_polyline(PackedVector2Array([Vector2(9, 27), Vector2(14, 22), Vector2(19, 27), Vector2(25, 22)]), Ink.INK, 4.0)
		_:
			Ink.arc(c, Vector2(18, 17), 8.0, PI * 0.15, PI * 0.8, 8, Ink.INK, 4.0)
			# Pipa de maíz con su humo
			c.draw_line(Vector2(25, 23), Vector2(44, 28), Ink.INK, 7.0)
			c.draw_line(Vector2(25, 23), Vector2(44, 28), pal.trim, 3.0)
			Ink.blob(c, [Vector2(41, 17), Vector2(55, 17), Vector2(54, 31), Vector2(43, 32)], pal.cape, 4.0)
			if face == "calm":
				for i in 3:
					var u := fposmod(t * 0.012 + i / 3.0, 1.0)
					Ink.ellipse(c, Vector2(48 + sin(u * 7.0 + i) * 5.0, 12 - u * 40.0), Vector2(3 + u * 6, 3 + u * 6), Color("e9e0c8"), 2.5 * (1.0 - u) + 0.5)
	# Bigote y narizota
	Ink.blob(c, [Vector2(30, 7), Vector2(18, 7), Vector2(4, 13), Vector2(-6, 21), Vector2(6, 21), Vector2(18, 18), Vector2(27, 17), Vector2(37, 19), Vector2(43, 15), Vector2(37, 8)], pal.hair_hi, 4.0)
	Ink.ellipse(c, Vector2(35, 3), Vector2(11, 10), pal.skin.lerp(pal.gem, 0.35), 4.5)
	Ink.dot(c, Vector2(32, 0), 2.8, Color(1, 1, 1, 0.55))
	# Cejas pobladas
	var brow := 5.0 if face in ["angry", "shout"] else (-3.0 if face == "hurt" else 0.0)
	Ink.brush(c, PackedVector2Array([Vector2(-3, -17 - brow), Vector2(13, -16 + brow)]), 11.0, Ink.INK)
	Ink.brush(c, PackedVector2Array([Vector2(-3, -17 - brow), Vector2(13, -16 + brow)]), 5.0, pal.hair)
	Ink.brush(c, PackedVector2Array([Vector2(21, -16 + brow), Vector2(33, -17 - brow)]), 11.0, Ink.INK)
	Ink.brush(c, PackedVector2Array([Vector2(21, -16 + brow), Vector2(33, -17 - brow)]), 5.0, pal.hair)
	# Gorro de pescador: copa blanda y ala caída, con un anzuelo prendido
	Ink.blob(c, [Vector2(-27, -20), Vector2(-25, -44), Vector2(-12, -58), Vector2(10, -61), Vector2(28, -52), Vector2(33, -24), Vector2(4, -17)], pal.cape, 5.5)
	_soft([Vector2(-22, -22), Vector2(-20, -42), Vector2(-9, -53), Vector2(-12, -36), Vector2(-10, -22)], pal.cape_in)
	c.draw_line(Vector2(-27, -26), Vector2(32, -29), Ink.INK, 13.0)
	c.draw_line(Vector2(-25, -26), Vector2(30, -29), pal.cape_in, 6.5)
	Ink.blob(c, [Vector2(-28, -25), Vector2(4, -29), Vector2(34, -27), Vector2(50, -13), Vector2(53, -5), Vector2(38, -10), Vector2(6, -17), Vector2(-24, -13), Vector2(-45, -2), Vector2(-47, -11)], pal.cape, 5.5)
	c.draw_line(Vector2(-34, -13), Vector2(-14, -19), pal.cape.lightened(0.25), 3.5)
	Ink.ellipse(c, Vector2(17, -40), Vector2(5, 5), pal.gem, 3.5)
	Ink.arc(c, Vector2(21, -33), 5.0, -0.6, PI * 0.9, 7, pal.hair_hi, 2.8)


func _head_volt(face: String, t: int) -> void:
	var bob := snappedf(sin(t * 0.14) * 2.0, 0.5)
	var hair: Color = pal.hair
	# Melena corta por detrás, cortada en punta de rayo
	Ink.blob(c, [Vector2(-2, -36), Vector2(-26, -30), Vector2(-38, -10), Vector2(-36, 6), Vector2(-50 + bob, 14), Vector2(-33, 17), Vector2(-40 + bob, 30), Vector2(-22, 25), Vector2(-8, 20)], hair.darkened(0.2), 5.0)
	# Cara
	Ink.blob(c, [Vector2(-22, -14), Vector2(-2, -30), Vector2(20, -25), Vector2(31, -6), Vector2(29, 13), Vector2(17, 28), Vector2(8, 31), Vector2(-8, 24), Vector2(-20, 10)], pal.skin, 5.0)
	_soft([Vector2(-18, 4), Vector2(-12, 16), Vector2(4, 27), Vector2(13, 26), Vector2(4, 18), Vector2(-9, 8)], pal.skin.darkened(0.18))
	Ink.dot(c, Vector2(1, 12), 4.5, Color(0.75, 0.25, 0.25, 0.32))
	var e1 := Vector2(7, -1)
	var e2 := Vector2(23, -1)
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
			var blink := t % 130 < 6 and face in ["calm", "smug"]
			_pie_eye(e1, Vector2(8, 12), Color("f7f3e6"), Vector2(2.0, 1.5), blink)
			_pie_eye(e2, Vector2(6.5, 11.5), Color("f7f3e6"), Vector2(1.8, 1.5), blink)
			# Pestañas de estrella de cine
			for l: Array in [[Vector2(-1, -8), Vector2(-8, -13)], [Vector2(2, -12), Vector2(-3, -19)], [Vector2(28, -9), Vector2(34, -13)]]:
				c.draw_line(l[0], l[1], Ink.INK, 3.5)
	var brow := 4.0 if face in ["angry", "shout"] else (-3.0 if face == "hurt" else 1.0)
	c.draw_line(Vector2(0, -18 - brow), Vector2(13, -17 + brow), hair.darkened(0.55), 4.0)
	c.draw_line(Vector2(20, -17 + brow), Vector2(30, -18 - brow), hair.darkened(0.55), 4.0)
	# Nariz y boca
	Ink.blob(c, [Vector2(27, 1), Vector2(33, 3), Vector2(38, 7), Vector2(33, 11), Vector2(27, 10)], pal.skin.lightened(0.05), 3.5)
	c.draw_colored_polygon(PackedVector2Array([Vector2(23, 1), Vector2(29, 2), Vector2(29, 9), Vector2(23, 9)]), pal.skin)
	match face:
		"shout":
			Ink.blob(c, [Vector2(10, 14), Vector2(25, 13), Vector2(24, 22), Vector2(16, 26), Vector2(10, 21)], Color("4a1420"), 4.0)
			c.draw_line(Vector2(13, 15.5), Vector2(23, 14.7), Color("f4eedb"), 3.0)
		"hurt", "ko":
			c.draw_polyline(PackedVector2Array([Vector2(9, 21), Vector2(13, 17), Vector2(18, 21), Vector2(23, 17)]), Ink.INK, 4.0)
		"angry":
			c.draw_line(Vector2(11, 19), Vector2(23, 17), Ink.INK, 4.5)
		_:
			# Media sonrisa de quien ya ha llegado antes que tú
			Ink.arc(c, Vector2(15, 9), 10.0, PI * 0.08, PI * 0.62, 8, Ink.INK, 4.0)
			c.draw_line(Vector2(24, 10), Vector2(27, 7), Ink.INK, 3.0)
	# Flequillo asimétrico
	Ink.blob(c, [Vector2(-28, 2), Vector2(-34, -18), Vector2(-22, -38), Vector2(2, -46), Vector2(24, -42), Vector2(36, -26 + bob), Vector2(30, -20), Vector2(38, -8 + bob), Vector2(24, -18), Vector2(8, -23), Vector2(-6, -19), Vector2(-13, -6), Vector2(-15, 10), Vector2(-22, 12)], hair, 5.0)
	c.draw_polyline(Ink.hose_curve(Vector2(-20, -24), Vector2(14, -38), 40.0, -1.0), pal.hair_hi, 4.5)
	Ink.shape(c, PackedVector2Array([Vector2(8, -42), Vector2(0, -30), Vector2(7, -30), Vector2(3, -20), Vector2(16, -33), Vector2(9, -33), Vector2(15, -42)]), pal.glow, 3.0)
	# Visor subido a la frente
	Ink.brush(c, PackedVector2Array([Vector2(-27, -20), Vector2(-6, -31)]), 11.0, Ink.INK)
	Ink.brush(c, PackedVector2Array([Vector2(-27, -20), Vector2(-6, -31)]), 5.0, pal.plate_lo)
	# Auricular con bobina y antena
	Ink.ellipse(c, Vector2(-19, 0), Vector2(11, 12), pal.plate, 4.5)
	Ink.ellipse(c, Vector2(-19, 0), Vector2(5.5, 6), pal.gem, 3.0)
	var tip := Vector2(-31, -54)
	c.draw_line(Vector2(-22, -10), tip, Ink.INK, 8.0)
	c.draw_line(Vector2(-22, -10), tip, pal.steel, 3.5)
	for k: float in [0.35, 0.6]:
		var q := Vector2(-22, -10).lerp(tip, k)
		c.draw_line(q + Vector2(-7, -1), q + Vector2(7, 2), Ink.INK, 6.0)
		c.draw_line(q + Vector2(-6, -1), q + Vector2(6, 2), pal.trim, 2.8)
	Ink.ellipse(c, tip, Vector2(7, 7), pal.glow, 4.0)
	if t % 22 < 7:
		Ink.bolt(c, tip, tip + Vector2.from_angle(noise_angle(t / 22 + 9)) * 26.0, 6.0, Acceso.tick(t, 3), 3.0, pal.gem, false)


## Cabeza en radiografía: calavera sobre negro con lo que distingue a cada uno.
func skull() -> void:
	var bone := Color("f7f3e6")
	var wire: Color = Color("8a93a8")
	Ink.disc(c, Vector2(0, -2), Vector2(47, 45), Ink.INK)
	match key:
		"morvane":
			# Los cuernos también son hueso
			for h: Array in [[Vector2(14, -24), Vector2(30, -36), Vector2(36, -56), Vector2(30, -74), Vector2(48, -58), Vector2(48, -36), Vector2(30, -16)],
					[Vector2(-28, -16), Vector2(-48, -26), Vector2(-60, -48), Vector2(-54, -78), Vector2(-42, -54), Vector2(-28, -42), Vector2(-9, -34), Vector2(-12, -18)]]:
				Ink.blob(c, h, bone, 5.0)
		"aurelio":
			# Tupé y diadema al trasluz
			c.draw_polyline(Ink.smooth([Vector2(-34, -10), Vector2(-33, -38), Vector2(-12, -54), Vector2(16, -64), Vector2(42, -58), Vector2(46, -40), Vector2(36, -38), Vector2(30, -30), Vector2(0, -26)], 4), wire, 3.5)
			c.draw_line(Vector2(-25, -20), Vector2(26, -26), wire, 5.0)
		"salitre":
			# Ala y copa del gorro, y la pipa
			c.draw_polyline(PackedVector2Array([Vector2(-46, -8), Vector2(-27, -22), Vector2(-24, -46), Vector2(-8, -59), Vector2(14, -60), Vector2(30, -48), Vector2(34, -25), Vector2(52, -8)]), wire, 4.0)
			c.draw_line(Vector2(-46, -8), Vector2(52, -8), wire, 3.0)
			c.draw_polyline(PackedVector2Array([Vector2(24, 24), Vector2(42, 28), Vector2(42, 16), Vector2(54, 16), Vector2(53, 30), Vector2(42, 30)]), wire, 3.5)
		"toki":
			# Cabeza de piedra y pukao al trasluz
			Ink.disc(c, Vector2(2, -34), Vector2(40, 46), Ink.INK)
			c.draw_polyline(PackedVector2Array([Vector2(-28, 30), Vector2(-32, -58), Vector2(-26, -66), Vector2(-28, -92), Vector2(22, -94), Vector2(26, -66), Vector2(32, -40), Vector2(48, 4), Vector2(32, 14), Vector2(34, 34)]), wire, 4.5)
		"kaze":
			# Coleta y lazo al trasluz
			c.draw_polyline(PackedVector2Array([Vector2(28, -20), Vector2(14, -42), Vector2(-14, -44), Vector2(-28, -30), Vector2(-48, -26), Vector2(-60, -6), Vector2(-56, 16)]), wire, 5.0)
			c.draw_polyline(PackedVector2Array([Vector2(-28, -30), Vector2(-46, -46), Vector2(-32, -48), Vector2(-28, -30)]), wire, 4.0)
		"fortuna":
			# Visera, recogido y dados al trasluz
			c.draw_polyline(PackedVector2Array([Vector2(-32, -18), Vector2(-10, -40), Vector2(20, -38), Vector2(50, -22), Vector2(28, -20)]), wire, 5.0)
			Ink.ellipse(c, Vector2(-26, -40), Vector2(17, 16), wire, 4.0)
			c.draw_rect(Rect2(-22, 12, 12, 12), wire, false, 3.5)
		"misiva":
			# Gorra con visera y el lápiz al trasluz
			c.draw_polyline(PackedVector2Array([Vector2(-34, -20), Vector2(-34, -44), Vector2(-8, -58), Vector2(24, -50), Vector2(30, -28), Vector2(52, -18), Vector2(28, -16), Vector2(-34, -20)]), wire, 4.5)
			c.draw_line(Vector2(-34, 2), Vector2(0, -8), wire, 4.0)
		"filomena":
			# Sombrero ladeado, pluma y moño
			c.draw_polyline(PackedVector2Array([Vector2(-34, -26), Vector2(-16, -36), Vector2(-20, -66), Vector2(18, -72), Vector2(20, -42), Vector2(38, -44)]), wire, 4.5)
			c.draw_polyline(PackedVector2Array([Vector2(-16, -44), Vector2(-40, -66), Vector2(-62, -62), Vector2(-46, -48), Vector2(-16, -38)]), wire, 3.5)
			Ink.ellipse(c, Vector2(-36, 2), Vector2(14, 15), wire, 4.0)
		"flambe":
			# Bigote y melena al trasluz
			c.draw_polyline(PackedVector2Array([Vector2(-34, 0), Vector2(-42, -40), Vector2(-24, -34), Vector2(-20, -76), Vector2(0, -46), Vector2(8, -84), Vector2(20, -44), Vector2(34, -58), Vector2(34, -20)]), wire, 4.5)
		"osario":
			# Capucha al trasluz
			c.draw_polyline(PackedVector2Array([Vector2(-26, 40), Vector2(-38, 2), Vector2(-60, -14), Vector2(-34, -32), Vector2(-6, -46), Vector2(20, -44), Vector2(39, -26), Vector2(44, 0), Vector2(32, 36)]), wire, 4.0)
		"voltia":
			# Antena y auricular
			c.draw_line(Vector2(-22, -10), Vector2(-31, -54), Ink.INK, 10.0)
			c.draw_line(Vector2(-22, -10), Vector2(-31, -54), wire, 5.0)
			Ink.ellipse(c, Vector2(-31, -54), Vector2(7, 7), bone, 4.0)
			Ink.ellipse(c, Vector2(-25, 0), Vector2(9, 11), wire, 4.0)
	Ink.blob(c, [Vector2(-24, -4), Vector2(-20, -24), Vector2(2, -34), Vector2(24, -27), Vector2(33, -8), Vector2(29, 9), Vector2(23, 14), Vector2(22, 29), Vector2(-3, 30), Vector2(-5, 16), Vector2(-18, 11)], bone, 0.0)
	Ink.disc(c, Vector2(5, -3), Vector2(8.5, 10.5), Ink.INK)
	Ink.disc(c, Vector2(23, -3), Vector2(6.5, 10), Ink.INK)
	c.draw_colored_polygon(PackedVector2Array([Vector2(15, 6), Vector2(11, 14), Vector2(19, 14)]), Ink.INK)
	c.draw_line(Vector2(-3, 20), Vector2(22, 19), Ink.INK, 2.5)
	for k in 4:
		c.draw_line(Vector2(1 + k * 6, 15.5), Vector2(1 + k * 6, 27), Ink.INK, 2.5)
	if key == "flambe":
		for s: float in [-1.0, 1.0]:
			Ink.brush(c, PackedVector2Array([Vector2(16, 15), Vector2(16 + s * 12, 18), Vector2(16 + s * 23, 13), Vector2(16 + s * 25, 4)]), 5.0, Ink.INK)


## Cabeza de moái: frente plana, ceño que da sombra, nariz larga, labios finos,
## orejas alargadas, ojos de coral y pukao de escoria roja.
func _head_stone(face: String, t: int) -> void:
	var stone: Color = pal.skin
	var dark: Color = pal.plate_lo
	# Oreja lejana no se ve; cráneo alargado
	Ink.blob(c, [Vector2(-27, 26), Vector2(-33, -4), Vector2(-33, -44), Vector2(-27, -66), Vector2(-4, -73), Vector2(22, -70), Vector2(31, -56), Vector2(32, -34), Vector2(35, 8), Vector2(38, 26), Vector2(29, 43), Vector2(4, 48), Vector2(-18, 42)], stone, 6.0)
	_soft([Vector2(-23, 24), Vector2(-28, -6), Vector2(-28, -44), Vector2(-22, -61), Vector2(-14, -44), Vector2(-14, 4), Vector2(-8, 36)], dark)
	_soft([Vector2(4, -66), Vector2(21, -64), Vector2(26, -52), Vector2(8, -54)], pal.cloth_hi)
	# Cuencas en sombra bajo el ceño
	_soft([Vector2(-7, -26), Vector2(10, -28), Vector2(31, -26), Vector2(33, -8), Vector2(18, -2), Vector2(0, -3), Vector2(-9, -11)], dark.darkened(0.25))
	var e1 := Vector2(4, -14)
	var e2 := Vector2(24, -14)
	match face:
		"hurt":
			for e: Array in [[e1, 1.0], [e2, -1.0]]:
				var s: float = e[1]
				c.draw_polyline(PackedVector2Array([e[0] + Vector2(-6 * s, -6), e[0] + Vector2(5 * s, 0), e[0] + Vector2(-6 * s, 6)]), pal.gem, 4.5)
		"ko":
			_cross(e1, 5.5, pal.gem)
			_cross(e2, 5.0, pal.gem)
		"happy":
			for e: Vector2 in [e1, e2]:
				Ink.arc(c, e + Vector2(0, 3), 6.5, PI * 1.05, PI * 1.95, 8, pal.gem, 4.5)
		_:
			var blink := t % 260 < 9 and face == "calm"
			if blink:
				for e: Vector2 in [e1, e2]: c.draw_line(e + Vector2(-7, 2), e + Vector2(6, 2), pal.gem, 3.5)
			else:
				# Coral blanco con pupila de tarta
				_pie_eye(e1, Vector2(8, 8.5), pal.gem, Vector2(1.6, 1.0), false)
				_pie_eye(e2, Vector2(6.5, 8.5), pal.gem, Vector2(1.4, 1.0), false)
	# Ceño: una sola repisa de roca
	var drop := 5.0 if face in ["angry", "shout"] else 0.0
	Ink.blob(c, [Vector2(-14, -31), Vector2(6, -37), Vector2(30, -36), Vector2(41, -28), Vector2(38, -20 + drop), Vector2(20, -22 + drop * 1.6), Vector2(2, -22 + drop * 0.6), Vector2(-13, -21)], stone.lightened(0.06), 5.0)
	c.draw_line(Vector2(-5, -31), Vector2(28, -32), pal.cloth_hi, 4.0)
	# Nariz larga y ancha
	Ink.blob(c, [Vector2(20, -24), Vector2(31, -24), Vector2(38, -8), Vector2(52, 6), Vector2(51, 15), Vector2(37, 18), Vector2(22, 15), Vector2(19, 4)], stone.lightened(0.04), 5.0)
	c.draw_polyline(PackedVector2Array([Vector2(27, -18), Vector2(33, -5), Vector2(43, 6)]), pal.cloth_hi, 4.0)
	Ink.arc(c, Vector2(34, 11), 5.0, PI * 0.2, PI * 1.1, 6, Ink.INK, 3.5)
	# Labios
	match face:
		"shout":
			Ink.blob(c, [Vector2(4, 25), Vector2(20, 23), Vector2(38, 25), Vector2(37, 37), Vector2(20, 41), Vector2(5, 37)], Color("2a1a16"), 4.5)
			c.draw_line(Vector2(9, 28), Vector2(34, 27.5), pal.gem, 4.0)
		"hurt", "ko":
			c.draw_polyline(PackedVector2Array([Vector2(5, 32), Vector2(12, 26), Vector2(20, 32), Vector2(28, 26), Vector2(37, 31)]), Ink.INK, 4.0)
		_:
			Ink.blob(c, [Vector2(3, 26), Vector2(20, 23), Vector2(38, 25), Vector2(41, 29), Vector2(37, 34), Vector2(20, 35), Vector2(4, 32)], stone.darkened(0.12), 4.0)
			c.draw_line(Vector2(3, 29), Vector2(39, 29 if face != "happy" else 27), Ink.INK, 3.5)
	# Oreja alargada con su adorno
	Ink.blob(c, [Vector2(-21, -30), Vector2(-11, -31), Vector2(-9, -16), Vector2(-11, 6), Vector2(-9, 21), Vector2(-15, 28), Vector2(-22, 22), Vector2(-20, 4), Vector2(-24, -14)], stone, 4.5)
	c.draw_line(Vector2(-16, -22), Vector2(-16, 6), dark, 3.5)
	Ink.ellipse(c, Vector2(-15, 18), Vector2(5, 6), pal.gem, 3.0)
	# Musgo y grieta
	_soft([Vector2(-30, -52), Vector2(-20, -66), Vector2(-8, -68), Vector2(-18, -58), Vector2(-24, -44)], Color(0.38, 0.47, 0.28))
	c.draw_polyline(PackedVector2Array([Vector2(12, -68), Vector2(7, -58), Vector2(14, -50), Vector2(9, -42)]), Ink.INK, 3.0)
	# Pukao
	Ink.blob(c, [Vector2(-29, -66), Vector2(-33, -80), Vector2(-28, -95), Vector2(0, -101), Vector2(26, -97), Vector2(33, -82), Vector2(30, -67), Vector2(2, -62)], pal.hair, 5.5)
	_soft([Vector2(-26, -69), Vector2(-28, -82), Vector2(-22, -92), Vector2(-14, -82), Vector2(-14, -68)], pal.cape_in)
	Ink.blob(c, [Vector2(-14, -98), Vector2(-12, -110), Vector2(2, -114), Vector2(14, -109), Vector2(15, -98), Vector2(0, -95)], pal.hair, 4.5)
	for q: Vector2 in [Vector2(6, -84), Vector2(18, -78), Vector2(-4, -74), Vector2(20, -90)]:
		Ink.dot(c, q, 2.6, pal.cape_in)
	c.draw_line(Vector2(0, -94), Vector2(18, -92), pal.hair_hi, 4.0)
