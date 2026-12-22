class_name DollView
extends Node2D
## Dibuja a Don Astilla y los hilos que lo unen a la cruceta de Filomena.

var d: Doll
var lady: FighterView
var puppet: Puppet
var pose := {}
var from_pose := {}
var serial := -1
var anim_id := ""
var clock := 0
var talk := 0                    # frames que le quedan moviendo la boca
var staged := false              # manda la presentación
var shift := Vector2.ZERO
var tint := 0.0


func setup(doll: Doll, view: FighterView, palette: int) -> void:
	d = doll
	lady = view
	puppet = Puppet.new(self, d.data, palette)
	pose = d.data.anims.idle.keys[0][1].duplicate()
	from_pose = pose


func _anim_for() -> String:
	match d.state:
		Doll.St.WALK: return "walk_f" if d.vel.x * d.facing >= 0.0 else "walk_b"
		Doll.St.ATTACK: return d.move.anim
		Doll.St.RETURN: return "back"
		Doll.St.HURT: return "air_hurt"
		Doll.St.LIMP, Doll.St.BROKEN: return "limp"
	return "win" if d.owner.state == Fighter.St.WIN else "idle"


func step(frozen: bool) -> void:
	clock += 1
	var id := _anim_for()
	if id != anim_id or (d.serial != serial and not d.data.anims[id].has("loop")):
		from_pose = pose
		anim_id = id
		clock = 0 if d.data.anims[id].has("loop") else clock
	serial = d.serial
	if not staged and not frozen:
		pose = FighterView.at_time(d.data.anims[id], float(clock if d.data.anims[id].has("loop") else d.frame), from_pose)
	talk = maxi(0, talk - 1)
	puppet.jaw = 1.0 if talk > 0 and (Engine.get_physics_frames() / 4) % 2 == 0 else 0.0
	tint = maxf(0.0, tint - 0.14)
	self_modulate = Color.WHITE.lerp(Color("fff4d0") * (2.2 if not Acceso.soft() else 1.15), tint * (0.8 if not Acceso.soft() else 0.4))
	z_index = 1 if d.state == Doll.St.ATTACK else 0
	queue_redraw()


func xform() -> Transform2D:
	var shake := Vector2.ZERO
	if d.hitstop > 0 and d.state in [Doll.St.HURT, Doll.St.BROKEN]:
		shake.x = 4.0 if d.hitstop % 4 < 2 else -4.0
	return puppet.body_xform(pose, d.pos + shift + shake * Acceso.shake(), d.facing)


func _draw() -> void:
	if d == null or lady.away:
		return
	var at := d.pos + shift
	var k := clampf(1.0 + at.y / 700.0, 0.35, 1.0)
	Ink.disc(self, Vector2(at.x, 6), Vector2(42 * k, 8 * k), Color(0.1, 0.07, 0.08, 0.4 * k))
	if d.broken():
		_pieces()
		return
	var x := xform()
	if d.state == Doll.St.ATTACK and d.move.id in ["roll", "leap", "spin"] and d.frame > 5:
		# Estela de la carrera
		for i in 3:
			var y := -30.0 - i * 34.0
			var len_ := 46.0 + 16.0 * Ink.noise(d.frame / 2 + i)
			draw_line(at + Vector2(-d.facing * 44, y), at + Vector2(-d.facing * (44 + len_), y), Color(Ink.INK, 0.7), 4.0)
	_threads(x)
	puppet.draw(pose, x, clock)


## De la cruceta a la cabeza, las manos y un pie. Flojos cuelgan; en el tirón se tensan y brillan.
func _threads(x: Transform2D) -> void:
	var f := d.owner
	if f.state in [Fighter.St.DOWN, Fighter.St.KO, Fighter.St.THROWN]:
		return
	var from: Vector2 = lady.xform() * (lady.puppet.shoulder(lady.pose) + lady.pose.hb + Vector2(0, -8))
	var sh := puppet.shoulder(pose)
	var pull: bool = f.state == Fighter.St.ATTACK and not f.move.wire.is_empty() and f.frame >= int(f.move.wire.from) - 3 and f.frame <= int(f.move.wire.to) + 5
	var limp := d.state == Doll.St.LIMP
	var ends := [sh + Vector2(0, -puppet.rig.neck - 40.0) + pose.hoff, sh + pose.hf, sh + pose.hb, pose.ff + Vector2(0, -20)]
	for i in 4:
		var a := from + Vector2((i - 1.5) * 9.0, absf(i - 1.5) * 2.0)
		var b: Vector2 = x * (ends[i] as Vector2)
		var span := absf(b.x - a.x)
		var sag := 0.0 if pull else (90.0 if limp else clampf(60.0 - span * 0.06, 8.0, 60.0)) * minf(1.0, span / 120.0)
		var pts := PackedVector2Array()
		for k in 13:
			var u := k / 12.0
			var q := a.lerp(b, u) + Vector2(0, sag * 4.0 * u * (1.0 - u))
			if pull:
				q.y += sin(u * 25.0 + f.frame * 2.4) * 5.0 * sin(u * PI)
			pts.append(Vector2(q.x, minf(q.y, 4.0)))
		if pull:
			draw_polyline(pts, Ink.INK, 9.0)
			draw_polyline(pts, lady.puppet.pal.glow, 5.0)
			draw_polyline(pts, Color("fff4f0"), 2.0)
		else:
			draw_polyline(pts, Color(Ink.INK, 0.5), 3.6)
			draw_polyline(pts, lady.puppet.pal.trim.lightened(0.15), 2.0)


## Hecho trizas. En los últimos instantes las piezas vuelven solas a su sitio.
func _pieces() -> void:
	var out := FighterView.ease_t("o", clampf(d.frame / 16.0, 0.0, 1.0))
	var back := clampf((d.frame - Doll.REPAIR + 40) / 40.0, 0.0, 1.0)
	var to: Vector2 = Vector2(d.owner.pos.x - d.owner.facing * Doll.HEEL, 0) - d.pos
	var jolt := sin(clock * 1.3) * 2.0 if d.frame > Doll.REPAIR - 90 else 0.0
	var s: float = puppet.rig.scale
	# [sitio desperdigado, sitio en el cuerpo, giro]
	var bits := [[Vector2(-58, -8), Vector2(-12, -14), 1.4], [Vector2(74, -8), Vector2(12, -14), -1.2], [Vector2(-20, -7), Vector2(-26, -60), 0.3], [Vector2(40, -7), Vector2(26, -60), 2.7]]
	for i in 4:
		var q: Array = bits[i]
		var hop := -90.0 * 4.0 * out * (1.0 - out) - 120.0 * back * (1.0 - back) * 4.0
		var p: Vector2 = d.pos + (q[0] as Vector2) * out * (1.0 - back) + ((q[1] as Vector2) + to) * back + Vector2(jolt, minf(0.0, hop))
		var v := Vector2.from_angle(float(q[2]) + out * 6.0 * (1.0 - back)) * 17.0
		draw_line(p - v, p + v, Ink.INK, 17.0)
		draw_line(p - v, p + v, puppet.pal.skin if i > 1 else puppet.pal.cloth, 9.0)
		Ink.ellipse(self, p + v, Vector2(8, 8), puppet.pal.glove if i > 1 else puppet.pal.boot, 4.0)
	for q: Array in [[Vector2(-6, 14), Vector2(0, -26), PI * 0.5, true], [Vector2(26, -20), Vector2(0, -86), -0.5, false]]:
		var hop := -130.0 * 4.0 * out * (1.0 - out) - 140.0 * back * (1.0 - back) * 4.0
		var p: Vector2 = d.pos + (q[0] as Vector2) * (1.0 - back) + ((q[1] as Vector2) + to) * back + Vector2(-jolt, minf(0.0, hop) - (18.0 * (1.0 - back) if q[3] else 0.0))
		var turn := (float(q[2]) + (1.0 - out) * 7.0) * (1.0 - back)
		draw_set_transform_matrix(Transform2D(turn, Vector2(s * d.facing, s), 0.0, p))
		if q[3]: puppet._torso_dummy(0)
		else: puppet.head("ko", clock)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if d.frame > 16 and back == 0.0:
		# Pajaritos no: astillas y estrellas girando
		for i in 3:
			var a := clock * 0.09 + TAU * i / 3.0
			Ink.shape(self, Ink.star(d.pos + Vector2(26 + cos(a) * 34, -62 + sin(a) * 9), 3.5, 8.5, 5, a), Ink.GOLD, 3.0)
