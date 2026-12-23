class_name FighterView
extends Node2D
## Representa a un Fighter: elige la animación, interpola poses, simula la capa
## y pinta la estela de la espada. Solo lee el estado del combate.

const TRAIL_LIFE := 7.0
const CAPE_NODES := 7

var f: Fighter
var puppet: Puppet
var pose := {}
var from_pose := {}
var serial := -1
var anim_id := ""
var clock := 0
var trail: Array = []            # [medio, punta, edad]
var last_pos := Vector2.ZERO
var last_t := 0.0
var _offset := 0.0
var cape: Array[Vector2] = []
var cape_prev: Array[Vector2] = []
var ghosts: Array = []           # [pose, xform, edad]
var tint := 0.0
var tint_col := Color.WHITE
var drags: Array = []            # cadenas que arrastra Osario: [nodos, nodos previos]
var staged := false              # la presentación manda sobre la pose y el sitio
var away := false                # aún no ha entrado en escena
var shift := Vector2.ZERO
var bar := Vector2.ZERO          # de dónde cuelga su trapecio; cero = no hay
var zap := 0                     # frames electrocutado


var girth := 1.0                 # talla dibujada: crece y encoge poco a poco


func setup(fighter: Fighter, palette: int) -> void:
	f = fighter
	puppet = Puppet.new(self, f.data, palette)
	pose = f.data.anims.idle.keys[0][1].duplicate()
	from_pose = pose
	last_pos = f.pos


## El jefe cambia de cuerpo: se rehace el dibujo con su nueva ficha.
func reform(palette := 0) -> void:
	puppet = Puppet.new(self, f.data, palette)
	pose = f.data.anims.intro.keys[0][1].duplicate()
	from_pose = pose
	anim_id = ""
	serial = -1
	cape.clear()
	trail.clear()
	ghosts.clear()


func release() -> void:
	if staged:
		staged = false
		away = false
		shift = Vector2.ZERO
		bar = Vector2.ZERO
		from_pose = pose
		anim_id = ""


func _anim_for() -> String:
	match f.state:
		Fighter.St.IDLE:
			# Quieto un buen rato, se entretiene solo; con poca vida, resuella
			if f.hp < f.data.hp * 0.25: return "tired"
			return "fidget" if f.frame % 460 >= 370 else "idle"
		Fighter.St.INTRO: return "intro"
		Fighter.St.WIN: return "win"
		Fighter.St.WALK: return "walk_f" if f.vel.x * f.facing >= 0 else "walk_b"
		Fighter.St.CROUCH: return "crouch"
		Fighter.St.PREJUMP: return "prejump"
		Fighter.St.AIR: return "jump_up" if f.vel.y < -3.0 else "jump_fall"
		Fighter.St.RUN: return "run"
		Fighter.St.SKID: return "skid"
		Fighter.St.BACKDASH: return "backdash"
		Fighter.St.AIRDASH: return "airdash_f" if f.jump_dir > 0 else "airdash_b"
		Fighter.St.LAND: return "land"
		Fighter.St.ATTACK: return f.move.anim
		Fighter.St.BLOCK:
			if f.airborne(): return "block_air"
			return "block_crouch" if f.crouching else "block_stand"
		Fighter.St.HIT: return "hurt_low" if f.crouching else "hurt"
		Fighter.St.AIR_HIT: return "air_hurt"
		Fighter.St.DOWN: return "down"
		Fighter.St.KO: return "air_hurt" if f.airborne() else "down"
		Fighter.St.WAKEUP: return "wakeup"
		Fighter.St.TECH: return "tech" if f.airborne() else "skid"
		Fighter.St.GRAB:
			var own := "grab_" + str(f.data.moves[f.grab_id].anim) if f.grab_id != "" else ""
			return own if f.data.anims.has(own) else "grab"
		Fighter.St.THROWN: return "thrown"
	return "idle"


static func mix(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {}
	for k: String in b:
		if b[k] is String:
			out[k] = b[k] if t > 0.4 else a[k]
		else:
			out[k] = lerp(a[k], b[k], t)
	return out


static func ease_t(kind: String, t: float) -> float:
	match kind:
		"o": return 1.0 - pow(1.0 - t, 3.0)
		"i": return t * t
		"h": return 1.0 if t >= 1.0 else 0.0
	return t * t * (3.0 - 2.0 * t)


func sample(anim: Dictionary, t: float) -> Dictionary:
	return at_time(anim, t, from_pose)


## Pose de una animación en el frame t, viniendo de la pose "from".
static func at_time(anim: Dictionary, t: float, from: Dictionary) -> Dictionary:
	var keys: Array = anim.keys
	if anim.has("loop"):
		var lt := fposmod(t, float(anim.loop))
		var out: Dictionary = keys[-1][1]
		for i in range(1, keys.size()):
			if lt <= keys[i][0]:
				var a: Array = keys[i - 1]
				out = mix(a[1], keys[i][1], ease_t(keys[i][2], (lt - a[0]) / float(keys[i][0] - a[0])))
				break
		# Entrada suave al bucle desde la pose anterior
		return mix(_unwrapped(from, out), out, ease_t("o", t / 6.0)) if t < 6.0 else out
	var pt := 0.0
	var pp: Dictionary = _unwrapped(from, keys[0][1])
	for k: Array in keys:
		if t < k[0]:
			return mix(pp, k[1], ease_t(k[2], (t - pt) / (k[0] - pt)))
		pt = k[0]
		pp = k[1]
	return pp


static func _unwrapped(p: Dictionary, target: Dictionary) -> Dictionary:
	var out := p.duplicate()
	out.sw = Anims.near(p.sw, target.sw)
	out.rot = Anims.near(p.rot, target.rot)
	return out


## Se llama una vez por frame de juego, después de Match.tick().
func step(frozen: bool) -> void:
	clock += 1
	girth = lerpf(girth, f.size, 0.12) if absf(girth - f.size) > 0.004 else f.size
	var id := _anim_for()
	var looping: bool = f.data.anims[id].has("loop")
	if id == anim_id and looping:
		if f.state_serial != serial:
			_offset = f.frame - last_t - 1.0   # el bucle continúa sin saltos
	elif id != anim_id or f.state_serial != serial:
		if f.state == Fighter.St.TECH or anim_id == "tech":
			pose.rot = 0.0
		from_pose = pose
		last_t = 0.0
		_offset = 0.0 if f.state == Fighter.St.ATTACK else float(f.frame)
		anim_id = id
	serial = f.state_serial
	var t := float(f.frame) - _offset
	var anim: Dictionary = f.data.anims[id]
	# La respiración va animada "a doses", como el celuloide.
	var before := pose
	if not staged:
		pose = sample(anim, floorf(t / 2.0) * 2.0 if id in ["idle", "crouch", "tired"] else t)
	_step_trail(anim, t, before, frozen)
	_step_cape(frozen)
	if not frozen and f.hitstop == 0:
		for g in ghosts:
			g[2] += 1
		ghosts = ghosts.filter(func(g: Array) -> bool: return g[2] < 12)
		var fast: bool = f.state == Fighter.St.AIRDASH or (f.data.key == "voltia" and f.state == Fighter.St.RUN and f.frame > 6) or (f.data.key == "kaze" and (f.state == Fighter.St.RUN or (f.state == Fighter.St.BACKDASH and f.frame < 11))) or (f.state == Fighter.St.ATTACK and f.move.kind != "normal" and f.move.swing.is_empty() and absf(f.vel.x) + absf(f.vel.y) > 11.0)
		if fast and f.frame % 3 == 1:
			ghosts.append([pose, xform(), 0])
	tint = maxf(0.0, tint - 0.12)
	zap = maxi(0, zap - 1)
	self_modulate = Color.WHITE.lerp(tint_col * (2.4 if not Acceso.soft() else 1.15), tint * (0.8 if not Acceso.soft() else 0.4))
	last_pos = f.pos
	last_t = t
	queue_redraw()


func xform() -> Transform2D:
	var shake := Vector2.ZERO
	if f.hitstop > 0 and (f.in_hitstun() or f.state == Fighter.St.BLOCK):
		shake = Vector2((4.0 if clock % 4 < 2 else -4.0), 0)
	elif f.hold_time > 0:
		# Cargando: tiembla cada vez más
		var amp := minf(5.0, 1.0 + f.hold_time * 0.1)
		shake = Vector2((amp if clock % 4 < 2 else -amp), 0)
	return puppet.body_xform(pose, f.pos + shift + shake * Acceso.shake(), f.facing, girth)


func _step_trail(anim: Dictionary, t: float, _before: Dictionary, frozen: bool) -> void:
	# Al conectar empieza el hitstop, pero falta pintar el último tramo del arco.
	if frozen or (f.hitstop > 0 and t <= last_t):
		return
	for e in trail:
		e[2] += 1.0
	trail = trail.filter(func(e: Array) -> bool: return e[2] < TRAIL_LIFE)
	if f.state != Fighter.St.ATTACK or f.move.id in ["5L", "2L", "jL", "throw", "U", "jU", "taunt"] or m_id_is_shoulder() or not f.move.grab.is_empty() or (f.data.key == "salitre" and f.move.kind != "normal") \
			or (f.data.key == "voltia" and f.move.id.begins_with("236")):
		return
	var m := f.move
	if m.id == "super" and f.data.key in ["aurelio", "lumen"]:
		return
	if f.data.key == "toki" and (m.kind != "normal" or m.anim in ["2M", "6H"]):
		return
	if f.data.key == "osario" and (m.kind == "unique" or m.anim in ["236", "214", "j236"]):
		return
	if f.data.key == "flambe" and (m.kind == "unique" or m.anim in ["236", "214", "j214"]):
		return
	if f.data.key == "filomena" and m.anim in ["236", "214", "j214", "j236", "super"]:
		return
	if f.data.key == "fortuna" and m.anim in ["236", "214", "j236", "super"]:
		return
	if f.data.key == "misiva" and m.anim in ["236", "j236", "214", "j214", "623", "5L", "jL", "U", "super"]:
		return
	if f.data.key in ["lumen", "umbra"] and m.anim in ["236", "j236", "214", "623", "super"] and not (f.data.key == "umbra" and m.anim == "623"):
		return
	if f.data.key == "aurelio" and m.id == "4M" and t > m.startup:
		return
	if t < m.startup - 2 or t > m.startup + mini(m.active, 8) + 1:
		return
	for i in 8:
		var u := (i + 1) / 8.0
		var p := sample(anim, lerpf(last_t, t, u))
		var x := puppet.body_xform(p, last_pos.lerp(f.pos, u), f.facing, girth)
		var b := puppet.kick(p, x) if m.id in f.data.rig.get("kicks", []) else puppet.blade(p, x)
		trail.append([b[0], b[1], 1.0 - u])


## La embestida de hombro de Morvane no mueve la espada.
func m_id_is_shoulder() -> bool:
	return f.move.id == "214L" and f.data.key == "morvane"


func _step_cape(frozen: bool) -> void:
	if f.data.key == "osario":
		_step_drags(frozen)
	if f.data.key in ["salitre", "toki", "osario", "flambe", "filomena", "fortuna", "misiva"]:
		return
	if away:
		cape.clear()
		return
	var x := xform()
	var back: Vector2 = {"aurelio": Vector2(-14, 6), "voltia": Vector2(-8, -6)}.get(f.data.key, Vector2(-24, 4))
	var top := x * (puppet.shoulder(pose) + back)
	var seg := 17.0 if f.data.key == "aurelio" else 20.0
	if f.data.key == "kaze":
		top = x * puppet.ponytail(pose)
		seg = 13.0
	seg *= girth
	if cape.is_empty():
		for i in CAPE_NODES:
			cape.append(top + Vector2(-f.facing * i * 5.0, i * seg))
		cape_prev = cape.duplicate()
	if frozen or f.hitstop > 0:
		var shift := top - cape[0]
		for i in CAPE_NODES:
			cape[i] += shift
			cape_prev[i] += shift
		return
	var wind := Vector2(-f.facing * (0.5 + 0.35 * sin(clock * 0.07)), 1.1)
	for i in range(1, CAPE_NODES):
		var v := (cape[i] - cape_prev[i]) * 0.86
		cape_prev[i] = cape[i]
		cape[i] += v + wind + Vector2(-f.facing * 0.25 * sin(clock * 0.16 - i * 0.8), 0)
	cape[0] = top
	for it in 4:
		for i in range(1, CAPE_NODES):
			var d := cape[i] - cape[i - 1]
			var l := maxf(d.length(), 0.01)
			var fix := d * ((l - seg) / l)
			if i > 1:
				cape[i - 1] += fix * 0.4
				cape[i] -= fix * 0.6
			else:
				cape[i] -= fix
		for i in range(1, CAPE_NODES):
			cape[i].y = minf(cape[i].y, -4.0 - (CAPE_NODES - i) * 0.5)


## Trapecio: dos cuerdas hasta el techo y una barra entre las manos.
func _draw_bar(from: Vector2) -> void:
	var x := xform()
	var sh := puppet.shoulder(pose)
	var a: Vector2 = x * (sh + pose.hf)
	var b: Vector2 = x * (sh + pose.hb)
	var n := (a - b).normalized()
	for q: Array in [[a + n * 12.0, n * 26.0], [b - n * 12.0, n * -26.0]]:
		draw_line(q[0], from + q[1], Ink.INK, 7.0)
		draw_line(q[0], from + q[1], Color("d8bd8a"), 3.0)
	draw_line(b - n * 24.0, a + n * 24.0, Ink.INK, 14.0)
	draw_line(b - n * 21.0, a + n * 21.0, Color("e2b04a"), 7.0)


## Las cadenas de Osario: una le cuelga de la muñeca y la otra tira de una bola de
## hierro. Tocan el suelo, rozan y se quedan atrás cuando camina.
func _step_drags(frozen: bool) -> void:
	if away:
		drags = []
		return
	var x := xform()
	var tops := [x * (puppet.shoulder(pose) + pose.hb + Vector2(-6, 6)), x * (pose.fb + Vector2(-8, -22).rotated(deg_to_rad(pose.fba)))]
	if drags.is_empty() or tops[0].distance_to(drags[0][0][0]) > 420.0:
		drags = []
		for r in 2:
			var nodes: Array[Vector2] = []
			for i in [11, 7][r]:
				nodes.append(tops[r] + Vector2(-f.facing * i * [9.0, 16.0][r], minf(i * 14.0, -4.0 - tops[r].y)))
			drags.append([nodes, nodes.duplicate()])
	for r in 2:
		var now: Array = drags[r][0]
		var old: Array = drags[r][1]
		if frozen or f.hitstop > 0:
			var shift: Vector2 = tops[r] - now[0]
			now[0] = tops[r]
			old[0] += shift
			continue
		var seg: float = [18.0, 17.0][r]
		var n := now.size()
		for i in range(1, n):
			var v: Vector2 = (now[i] - old[i]) * 0.94
			var heavy: bool = r == 1 and i == n - 1
			if now[i].y > (-19.0 if heavy else -5.0):
				v.x *= 0.45 if heavy else 0.6      # roce con el suelo
			old[i] = now[i]
			now[i] += v + Vector2(0, 1.9 if heavy else 1.4)
		now[0] = tops[r]
		for it in 8:
			for i in range(1, n):
				var d: Vector2 = now[i] - now[i - 1]
				var l := maxf(d.length(), 0.01)
				var fix := d * (maxf(0.0, l - seg) / l)
				var share := 0.0 if i == 1 else (0.8 if r == 1 and i == n - 1 else 0.5)
				now[i - 1] += fix * share
				now[i] -= fix * (1.0 - share)
			for i in range(1, n):
				now[i].y = minf(now[i].y, -18.0 if r == 1 and i == n - 1 else -4.0)


func _draw_drags() -> void:
	var steel: Color = puppet.pal.steel
	for r in 2:
		var pts := PackedVector2Array(drags[r][0])
		Ink.chain(self, pts, 15.0, steel.darkened(0.2 if r == 0 else 0.32))
		if r == 1:
			var at := pts[-1]
			Ink.ellipse(self, at, Vector2(21, 21), Color("4c5150"), 5.5)
			Ink.arc(self, at, 13.0, PI * 1.05, PI * 1.5, 7, Color("8f9893"), 4.5)


func flash(col: Color, amount := 1.0) -> void:
	tint_col = col
	tint = amount


func _draw() -> void:
	if f == null or away:
		return
	# Sombra en el suelo
	var k := clampf(1.0 + (f.pos.y + shift.y) / 700.0, 0.35, 1.0)
	Ink.disc(self, Vector2(f.pos.x + shift.x, 6), Vector2(66 * k * puppet.rig.scale * girth, 11 * k), Color(0.1, 0.07, 0.08, 0.42 * k))
	var elem: Color = puppet.pal.glow
	for g: Array in ghosts:
		_silhouette(g[0], g[1], elem.darkened(0.1).lerp(Stage.haze, 0.35 + 0.65 * g[2] / 12.0 if not Acceso.soft() else 0.8 + 0.2 * g[2] / 12.0))
	# Con el Kime preparado, brilla
	if f.zanshin > 0 and (f.zanshin > 40 or Acceso.blink(clock, 8, 4)):
		_silhouette(pose, xform(), Color("f3a0b8").lerp(Color.WHITE, 0.4 + 0.3 * sin(clock * 0.25)), 15.0)
	# Halo de invencibilidad / armadura
	if f.power > 0 and (f.power > 60 or Acceso.blink(clock, 8, 4)):
		_silhouette(pose, xform(), Color("c23a4a").lerp(elem, 0.5 + 0.5 * sin(clock * 0.2)), 16.0)
	if f.state == Fighter.St.ATTACK and (f.move.parries_at(f.frame) or f.move.invuln_at(f.frame, false)
			or (f.move.armored_at(f.frame) and f.armor_used < f.move.armor_max)):
		_silhouette(pose, xform(), elem.lightened(0.25), 22.0)
	if f.swinging():
		_draw_bar(Vector2(f.swing_x, -1500))
	elif bar != Vector2.ZERO:
		_draw_bar(bar)
	_draw_cape()
	if not drags.is_empty():
		_draw_drags()
	if xray():
		_draw_skeleton()
	else:
		puppet.draw(pose, xform(), clock)
	if f.plates > 0:
		_draw_plates()
	if f.card > 0:
		_draw_card()
	_draw_trail()
	if f.trapped and f.opp.doll:
		_draw_tangle()
	elif f.trapped:
		var squeeze := 1.0 + 0.04 * sin(clock * 0.9)
		Ink.draw_net(self, f.pos + Vector2(0, -112), Vector2(78 * squeeze, 122 / squeeze), 0.0, Color("d8d2c0"), 0.16)


## La carta robada, flotando sobre su cabeza: también el rival la ve.
func _draw_card() -> void:
	var at := f.pos + shift + Vector2(-f.facing * 8.0, -268.0 * girth + sin(clock * 0.09) * 5.0 + (74.0 if f.state == Fighter.St.CROUCH else 0.0))
	var turn := sin(clock * 0.05) * 0.1
	var x := Transform2D(turn, at)
	var joker := f.card == 5
	Ink.dot(self, at, 40.0, Color(1.0, 0.86, 0.5, 0.25 + 0.1 * sin(clock * 0.2)) if joker else Color(1, 0.6, 0.86, 0.2))
	Ink.shape(self, x * PackedVector2Array([Vector2(-19, -27), Vector2(19, -27), Vector2(19, 27), Vector2(-19, 27)]), Color("fbf5e6"), 5.0)
	draw_polyline(x * PackedVector2Array([Vector2(-14, -22), Vector2(14, -22), Vector2(14, 22), Vector2(-14, 22), Vector2(-14, -22)]), Color("d8b04c"), 1.8)
	Puppet.suit(self, at, f.card, 0.82, turn)


## Enredado en los hilos de Filomena.
func _draw_tangle() -> void:
	var red: Color = Color("f0647c")
	var squeeze := 1.0 + 0.05 * sin(clock * 0.9)
	for i in 6:
		var y := -34.0 - i * 30.0
		var tilt := (Ink.noise(i * 7) - 0.5) * 34.0
		var w := (44.0 + 10.0 * Ink.noise(i)) * squeeze
		var line := PackedVector2Array([f.pos + Vector2(-w, y - tilt), f.pos + Vector2(-w * 0.3, y + 9), f.pos + Vector2(w * 0.4, y + 7), f.pos + Vector2(w, y + tilt)])
		draw_polyline(line, Ink.INK, 8.0)
		draw_polyline(line, red, 4.0)


## Silueta simplificada para estelas de movimiento, halos y destellos.
func _silhouette(p: Dictionary, x: Transform2D, col: Color, grow := 0.0) -> void:
	draw_set_transform_matrix(x)
	var sh := puppet.shoulder(p)
	var hip: Vector2 = p.hip
	var w: float = {"aurelio": 48.0, "morvane": 66.0, "voltia": 38.0, "osario": 54.0, "flambe": 38.0, "kaze": 42.0, "filomena": 40.0, "lumen": 46.0, "umbra": 54.0, "fortuna": 40.0, "misiva": 44.0}.get(f.data.key, 72.0)
	draw_polyline(PackedVector2Array([hip, sh]), col, w + grow)
	Ink.dot(self, sh, (w + grow) * 0.5, col)
	Ink.dot(self, hip, (w + grow) * 0.5, col)
	Ink.dot(self, sh + Vector2(0, -puppet.rig.neck).rotated(deg_to_rad(p.lean) * 0.8), 34.0 + grow * 0.5, col)
	for q: Vector2 in [p.ff, p.fb]:
		draw_polyline(PackedVector2Array([hip, q + Vector2(0, -8)]), col, 24.0 + grow * 0.6)
	var h: Vector2 = sh + p.hf
	draw_line(sh, h, col, 20.0 + grow * 0.6)
	draw_line(h, h + Vector2.from_angle(deg_to_rad(p.sw)) * puppet.rig.blade_to * p.sl, col, {"aurelio": 16.0, "morvane": 44.0}.get(f.data.key, 9.0) + grow * 0.5)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Placas de roca flotando pegadas al cuerpo: se ve cuántos golpes le quedan.
func _draw_plates() -> void:
	var x := xform()
	var sh := puppet.shoulder(pose)
	for i in f.plates:
		var bob := Vector2(sin(clock * 0.06 + i * 2.1) * 3.0, cos(clock * 0.07 + i * 1.7) * 3.0)
		var at: Vector2 = [Vector2(58, 34), Vector2(-60, 26), Vector2(8, 74)][i] + sh + bob
		var turn := deg_to_rad([6.0, -8.0, 3.0][i]) + sin(clock * 0.05 + i) * 0.05
		draw_set_transform_matrix(x * Transform2D(turn, at))
		var s: float = [1.0, 0.95, 0.8][i]
		var pts := PackedVector2Array()
		for q: Vector2 in [Vector2(-15, -33), Vector2(9, -37), Vector2(21, -12), Vector2(16, 27), Vector2(-7, 36), Vector2(-20, 8)]:
			pts.append(q * s)
		Ink.shape(self, pts, puppet.pal.trim.lerp(puppet.pal.plate, 0.45), 5.5)
		draw_line(Vector2(-6, -26) * s, Vector2(7, -28) * s, Color("ead9bd"), 4.0)
		draw_polyline(PackedVector2Array([Vector2(6, -14) * s, Vector2(-2, 0) * s, Vector2(6, 9) * s, Vector2(0, 22) * s]), Ink.INK, 3.0)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## La cinta que lleva el Proyeccionista por bufanda: fotogramas al viento.
func _draw_filmtail() -> void:
	var pts := PackedVector2Array(cape)
	Ink.brush(self, pts, 33.0, Ink.INK)
	Ink.brush(self, pts, 25.0, puppet.pal.cape)
	for i in range(1, CAPE_NODES):
		var a := cape[i - 1]
		var b := cape[i]
		var d := (b - a).normalized()
		var n := d.orthogonal()
		for k: float in [0.28, 0.78]:
			var m := a.lerp(b, k)
			draw_line(m - d * 3.4, m + d * 3.4, Color(puppet.pal.glow, 0.9), 11.0)
			for s: float in [-1.0, 1.0]: draw_line(m + n * 9.6 * s - d * 1.8, m + n * 9.6 * s + d * 1.8, Ink.PAPER, 2.8)


## Coleta: un mechón que se afina, con su brillo.
func _draw_ponytail() -> void:
	for pass_: Array in [[Ink.INK, 9.0], [puppet.pal.hair, 0.0]]:
		for i in range(1, CAPE_NODES):
			var w := lerpf(19.0, 6.0, float(i - 1) / (CAPE_NODES - 2)) + float(pass_[1])
			if i == 2 or i == 3: w += 3.0
			draw_line(cape[i - 1], cape[i], pass_[0], w)
			Ink.dot(self, cape[i], w * 0.5, pass_[0])
	draw_polyline(PackedVector2Array([cape[1] + Vector2(-2, -3), cape[2] + Vector2(-2, -3), cape[3] + Vector2(-1, -2), cape[4]]), puppet.pal.hair_hi, 4.0)


## Bufanda luminosa: una cinta que delata lo rápido que va.
func _draw_scarf() -> void:
	var pts := PackedVector2Array(cape)
	Ink.brush(self, pts, 21.0, Ink.INK)
	Ink.brush(self, pts, 12.0, puppet.pal.cape)
	draw_polyline(pts, puppet.pal.glow, 4.0)
	var end := (cape[-1] - cape[-2]).normalized()
	var n := end.orthogonal()
	for s: float in [-1.0, 1.0]:
		Ink.shape(self, PackedVector2Array([cape[-1] + n * 8.0 * s, cape[-1] + end * 24.0 + n * 11.0 * s, cape[-1] - n * 2.0 * s]), puppet.pal.cape, 4.0)


## En este frame se le ven los huesos. También lo consulta su retrato.
func xray() -> bool:
	return zap > 0 and Acceso.blink(clock, 6, 3)      # en suave, los huesos se quedan fijos


## Radiografía de cartoon: el esqueleto del electrocutado, a parpadeos.
func _draw_skeleton() -> void:
	var x := xform()
	var glow := Color("ffe45c") if Acceso.blink(clock, 4, 2, false) else Color("6fb4ff")
	_silhouette(pose, x, glow, 20.0)
	_silhouette(pose, x, Ink.INK, 6.0)
	draw_set_transform_matrix(x)
	var bone := Color("f7f3e6")
	var sh := puppet.shoulder(pose)
	var hip: Vector2 = pose.hip
	var up := (sh - hip).normalized()
	var n := up.orthogonal()
	draw_line(hip, sh, bone, 6.0)
	for k in 4:
		var q := hip.lerp(sh, 0.38 + k * 0.17)
		draw_line(q - n * 17.0, q + n * 17.0, bone, 5.0)
	draw_line(hip - n * 13.0, hip + n * 13.0, bone, 8.0)
	for q: Array in [[hip, pose.ff + Vector2(-3, -10)], [hip, pose.fb + Vector2(-3, -10)], [sh, sh + pose.hf], [sh, sh + pose.hb]]:
		var knee: Vector2 = (q[0] as Vector2).lerp(q[1], 0.5) + Vector2(6, 0)
		for l: Array in [[q[0], knee], [knee, q[1]]]:
			draw_line(l[0], l[1], bone, 6.0)
			Ink.dot(self, l[1], 6.5, bone)
	var skull: Vector2 = sh + Vector2(0, -puppet.rig.neck).rotated(deg_to_rad(pose.lean) * 0.8) + pose.hoff
	Ink.dot(self, skull, 25.0, bone)
	draw_rect(Rect2(skull + Vector2(-8, 14), Vector2(26, 16)), bone)
	Ink.disc(self, skull + Vector2(1, 0), Vector2(6.5, 8), Ink.INK)
	Ink.disc(self, skull + Vector2(17, 0), Vector2(5.5, 8), Ink.INK)
	for k in 3:
		draw_line(skull + Vector2(-2 + k * 7, 17), skull + Vector2(-2 + k * 7, 29), Ink.INK, 2.5)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_cape() -> void:
	if cape.is_empty():
		return
	if f.data.key == "voltia":
		_draw_scarf()
		return
	if f.data.key == "kaze":
		_draw_ponytail()
		return
	if f.data.key in ["lumen", "umbra"]:
		_draw_filmtail()
		return
	var dark := f.data.key == "morvane"
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in CAPE_NODES:
		var a := cape[maxi(0, i - 1)]
		var b := cape[mini(CAPE_NODES - 1, i + 1)]
		var n := (b - a).normalized().orthogonal() * f.facing
		var u := float(i) / (CAPE_NODES - 1)
		var w := lerpf(13.0, 31.0, sqrt(u)) if not dark else lerpf(20.0, 41.0, sqrt(u))
		w += sin(clock * 0.12 + i) * 2.0 * u
		left.append(cape[i] + n * w)
		right.append(cape[i] - n * w)
	for i in CAPE_NODES:  # la tela se posa en el suelo, no lo atraviesa
		left[i].y = minf(left[i].y, 2.0)
		right[i].y = minf(right[i].y, 2.0)
	var pal := puppet.pal
	for i in CAPE_NODES - 1:
		var q := [left[i], left[i + 1], right[i + 1], right[i]]
		for tri: Array in [[0, 1, 2], [0, 2, 3]]:
			draw_primitive(PackedVector2Array([q[tri[0]], q[tri[1]], q[tri[2]]]), PackedColorArray([pal.cape, pal.cape, pal.cape]), PackedVector2Array())
		# Pliegue interior
		var m0 := left[i].lerp(right[i], 0.62)
		var m1 := left[i + 1].lerp(right[i + 1], 0.62)
		for tri2: Array in [[m0, m1, right[i + 1]], [m0, right[i + 1], right[i]]]:
			draw_primitive(PackedVector2Array(tri2), PackedColorArray([pal.cape_in, pal.cape_in, pal.cape_in]), PackedVector2Array())
	# Bajo: ondas nobles o jirones
	var hem := PackedVector2Array()
	var dir := (cape[-1] - cape[-2]).normalized()
	var parts := 6 if dark else 4
	for i in range(0, parts * 2 + 1):
		var u := float(i) / (parts * 2)
		var e := left[-1].lerp(right[-1], u)
		var out := (22.0 + 9.0 * Ink.noise(i)) if dark else 2.0
		var tip := e + dir * (out if i % 2 else 0.0)
		hem.append(Vector2(tip.x, minf(tip.y, 4.0)))
	for i in range(1, hem.size() - 1, 2):
		var col: Color = pal.cape if float(i) / hem.size() < 0.6 else pal.cape_in
		draw_primitive(PackedVector2Array([hem[i - 1], hem[i], hem[i + 1]]), PackedColorArray([col, col, col]), PackedVector2Array())
	var edge := left.duplicate()
	edge.append_array(hem)
	var r2 := right.duplicate()
	r2.reverse()
	edge.append_array(r2)
	Ink.stroke(self, edge, 5.0, Ink.INK, false)
	if not dark:
		draw_polyline(PackedVector2Array([left[-1] - dir * 9, right[-1] - dir * 9]), pal.trim, 4.0)


func _draw_trail() -> void:
	if trail.size() < 3:
		return
	var dark := f.data.key in ["morvane", "umbra"]
	var glow: Color = puppet.pal.glow
	var core: Color = {"morvane": Color("2a1236"), "salitre": Color("e6f7f2"), "voltia": Color("f2f8ff"), "toki": Color("ead9bd"), "osario": Color("e4f7d8"), "flambe": Color("fff0b0"), "kaze": Color("fff4f6"), "filomena": Color("ffe9e4"), "lumen": Color("fffbe6"), "umbra": Color("2a1236"), "fortuna": Color("fff0fa"), "misiva": Color("fff6dc")}.get(f.data.key, Color("fff7dc"))
	# En suave, el tajo se insinúa: no pinta media pantalla de claro
	var dim := 0.38 if Acceso.soft() else 1.0
	var tips := PackedVector2Array()
	for i in trail.size():
		var e: Array = trail[i]
		var k := 1.0 - float(e[2]) / TRAIL_LIFE
		tips.append(e[1])
		if i == 0:
			continue
		var p: Array = trail[i - 1]
		var pk := 1.0 - float(p[2]) / TRAIL_LIFE
		if e[1].distance_to(p[1]) > 260.0:
			continue
		_quad((p[1] as Vector2).lerp(p[0], pk), p[1], (e[1] as Vector2).lerp(e[0], k), e[1], Color(glow, dim * 0.88 * pk), Color(glow, dim * 0.88 * k))
		_quad((p[1] as Vector2).lerp(p[0], pk * 0.45), p[1], (e[1] as Vector2).lerp(e[0], k * 0.45), e[1], Color(core, dim * 0.95 * pk), Color(core, dim * 0.95 * k))
	for i in range(1, tips.size()):
		if tips[i].distance_to(tips[i - 1]) < 260.0:
			var k := 1.0 - float(trail[i][2]) / TRAIL_LIFE
			draw_line(tips[i - 1], tips[i], Color(Ink.INK, dim * minf(1.0, k * 1.6)), 5.5 * k + 1.0)
			Ink.dot(self, tips[i], (5.5 * k + 1.0) / 2.0, Color(Ink.INK, dim * minf(1.0, k * 1.6)))


func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, c0: Color, c1: Color) -> void:
	draw_primitive(PackedVector2Array([a, b, d]), PackedColorArray([c0, c0, c1]), PackedVector2Array())
	draw_primitive(PackedVector2Array([a, d, c]), PackedColorArray([c0, c1, c1]), PackedVector2Array())
