class_name Match
extends RefCounted
## Reglas del combate: rondas, colisiones, proyectiles y cámara lógica.
## Es determinista y no depende de nodos, así que se puede probar sin gráficos.

enum Phase { INTRO, FIGHT, ROUND_END, MATCH_END }

const WALL := 980.0
const MAX_GAP := 1060.0          # separación máxima (ancho de pantalla útil)
const ROUND_TIME := 99
const ROUNDS_TO_WIN := 2
const INTRO_FRAMES := 130
const SHOW_ENTER := 95           # frames entre la llegada del primero y la del segundo
const SHOW_TALK := 200           # empieza el diálogo
const SHOW_LINE := 130           # lo que dura cada frase
const SHOW := SHOW_TALK + SHOW_LINE * 2   # presentación completa, antes de anunciar el asalto

var fighters: Array[Fighter] = []
var projectiles: Array[Projectile] = []
var events: Array[Dictionary] = []
var phase: int = Phase.INTRO
var phase_frame := 0
var timer := ROUND_TIME * 60
var round_no := 1
var wins := [0, 0]
var round_winner := -1           # -1 empate / sin decidir
var match_winner := -1
var perfect := false
var training := false
var grand := false               # presentación con entradas y diálogo en el primer asalto
var locked := false              # sin control: intro y fin de ronda
var freeze := 0                  # pausa global (super, corte de tinta)
var freeze_owner := -1
var tick_no := 0
var advantage := 0               # ventaja de frames medida (entrenamiento)
var _adv_from := [-1, -1]
var _adv_open := false


func setup(a: CharacterData, b: CharacterData, is_training := false) -> void:
	training = is_training
	fighters = [Fighter.new(), Fighter.new()]
	fighters[0].setup(0, a, self)
	fighters[1].setup(1, b, self)
	fighters[0].opp = fighters[1]
	fighters[1].opp = fighters[0]
	start_round()


func start_round() -> void:
	projectiles.clear()
	fighters[0].reset_round(-210)
	fighters[1].reset_round(210)
	phase = Phase.INTRO
	phase_frame = 0
	timer = ROUND_TIME * 60
	round_winner = -1
	perfect = false
	freeze = 0
	locked = true
	emit({"type": "round_start", "round": round_no})
	if training:
		_begin_fight()


func _begin_fight() -> void:
	phase = Phase.FIGHT
	phase_frame = 0
	locked = false
	for f in fighters:
		f.set_state(Fighter.St.IDLE)
	emit({"type": "fight"})


func emit(e: Dictionary) -> void:
	events.append(e)


func take_events() -> Array[Dictionary]:
	var out := events
	events = []
	return out


func clamp_x(x: float) -> float:
	return clampf(x, -WALL + 40.0, WALL - 40.0)


func tick(p1: int, p2: int) -> void:
	tick_no += 1
	var bits := [p1, p2]
	for i in 2:
		fighters[i].buf.push(bits[i], freeze > 0 or fighters[i].hitstop > 0)
	if freeze > 0:
		freeze -= 1
		return
	phase_frame += 1
	if phase == Phase.INTRO:
		var lead := show_frames()
		if lead > 0 and phase_frame > 15 and phase_frame < lead and _wants_skip():
			phase_frame = lead + 1
		if phase_frame == lead + 1:
			emit({"type": "round_card", "round": round_no})
		if phase_frame >= lead + INTRO_FRAMES:
			_begin_fight()
	for f in fighters:
		f.tick()
	for f in fighters:
		if f.doll:
			f.doll.tick()
	_push_apart()
	_bounds()
	_hoops()
	for p in projectiles:
		p.tick()
	_strikes()
	_puppets()
	_projectile_hits()
	_shots_on_dolls()
	projectiles = projectiles.filter(func(p: Projectile) -> bool: return not p.dead)
	_measure_advantage()
	_rounds()


## Lo que dura la presentación antes de anunciar este asalto.
func show_frames() -> int:
	return SHOW if grand and round_no == 1 else 0


func _wants_skip() -> bool:
	for f in fighters:
		for b in [Controls.L, Controls.M, Controls.H, Controls.U]:
			if f.buf.pressed(b, 0):
				return true
	return false


## El aro de Flambé transforma lo que lo atraviesa: su llamarada sale hecha un fénix, y
## él mismo, por el aire, sale disparado en llamas.
func _hoops() -> void:
	for p: Projectile in projectiles.duplicate():
		var f := p.owner
		if p.kind != "hoop" or p.dying > 0 or p.age < p.delay:
			continue
		if _flame_through(p, f):
			continue
		if not f.airborne():
			continue
		var free: bool = f.state in [Fighter.St.AIR, Fighter.St.AIRDASH] or (f.state == Fighter.St.ATTACK and (not f.move.swing.is_empty() or f.move.kind == "normal" or f.move.id == "j236"))
		if not free or absf(f.vel.x) < 3.0 or absf(f.pos.x - p.pos.x) > 44.0 or absf(f.pos.y - 100.0 - p.pos.y) > 105.0:
			continue
		p.kill()
		f.facing = 1 if f.vel.x > 0.0 else -1
		f.start_move("j236F" if f.state == Fighter.St.ATTACK and f.move.id == "j236" else "jT")
		emit({"type": "hoop", "pos": p.pos, "fighter": f.index})


func _flame_through(hoop: Projectile, f: Fighter) -> bool:
	if f.state != Fighter.St.ATTACK or f.move.through.is_empty():
		return false
	for q in projectiles:
		if q.owner == f and q.kind == "flame" and q.dying == 0 and q.age >= 3 and q.rect().intersects(hoop.rect()):
			hoop.kill()
			# La llamarada acaba en el aro; de ahí en adelante, el fuego es el fénix
			var reach := (hoop.pos.x - f.pos.x) * f.facing
			q.hits_left = mini(q.hits_left, 1)
			q.box.size.x = maxf(20.0, reach - q.box.position.x)
			var d: Dictionary = f.move.through.duplicate()
			d.offset = Vector2(reach, -140.0 - f.pos.y)
			spawn_projectile(f, d)
			projectiles[-1].src += "*"
			emit({"type": "hoop", "pos": hoop.pos, "fighter": f.index, "big": true})
			return true
	return false


func _push_apart() -> void:
	var a := fighters[0]
	var b := fighters[1]
	for f in fighters:
		if f.state in [Fighter.St.THROWN, Fighter.St.GRAB, Fighter.St.DOWN, Fighter.St.KO] \
				or (f.state == Fighter.St.ATTACK and f.move.phases_at(f.frame)):
			return
	var ra := a.push_rect()
	var rb := b.push_rect()
	if not ra.intersects(rb):
		return
	var overlap := minf(ra.end.x, rb.end.x) - maxf(ra.position.x, rb.position.x)
	var dir := signf(b.pos.x - a.pos.x)
	if dir == 0.0:
		dir = float(a.facing)
	var step := minf(overlap / 2.0, 9.0)
	a.pos.x -= dir * step
	b.pos.x += dir * step
	# Contra la pared, todo el empuje se lo lleva el otro.
	for pair in [[a, b, dir], [b, a, -dir]]:
		var over: float = pair[0].pos.x - clamp_x(pair[0].pos.x)
		if over != 0.0:
			pair[0].pos.x -= over
			pair[1].pos.x -= over


func _bounds() -> void:
	var a := fighters[0]
	var b := fighters[1]
	for f in fighters:
		f.pos.x = clamp_x(f.pos.x)
	var gap := absf(a.pos.x - b.pos.x)
	if gap > MAX_GAP:
		var mid := (a.pos.x + b.pos.x) / 2.0
		for f in fighters:
			f.pos.x = mid + signf(f.pos.x - mid) * MAX_GAP / 2.0
			f.pos.x = clamp_x(f.pos.x)


func _strikes() -> void:
	# Primero se detectan los dos y luego se aplican: permite los intercambios.
	var found: Array = []
	for f in fighters:
		var o := f.opp
		if f.state != Fighter.St.ATTACK or f.hitstop > 0 or f.move.kind == "throw":
			continue
		var i := f.move.hit_index(f.frame)
		if i < 0 or f.hits_done.has(i):
			continue
		var at: Variant = _overlap(f.hitboxes(), o.hurtboxes())
		if at == null:
			continue
		if o.invulnerable(f.airborne()):
			if o.dodging():
				o.dodged(at)
				f.hits_done[i] = true      # lo esquivado, esquivado está
			continue
		var keen := f.keen()
		found.append([f, i, at, f.move.tip_hits[i] if keen else f.move.hits[i], f.facing, keen])
	for c: Array in found:
		var f: Fighter = c[0]
		var hit: HitData = c[3]
		var dir: int = c[4]
		f.source = f.move.id + ("*" if c[5] else "") if f.state == Fighter.St.ATTACK else f.source
		var result := f.opp.receive(hit, f, dir, f.damage_scale, c[2])
		if f.state == Fighter.St.ATTACK:
			if result == "parry":
				f.hits_done[c[1]] = true
				f.hitstop = Fighter.PARRY_FREEZE
				continue
			f.on_contact(c[1], result)
			if c[5] and result == "hit":
				f.zanshin = 0
				emit({"type": "kime", "pos": c[2], "fighter": f.index})
			f.hitstop = hit.hitstop()
			_corner_pushback(f, hit, dir)


## Lo que hacen y lo que reciben los muñecos, y los hilos tensos entre los dos cuerpos.
func _puppets() -> void:
	for f in fighters:
		var o := f.opp
		if o.doll and o.doll.solid():
			_strike_doll(f, o.doll)
		if f.doll == null:
			continue
		_wire(f, o)
		var d := f.doll
		var at: Variant = _overlap(d.hitboxes(), o.hurtboxes())
		if at == null:
			continue
		var i := d.move.hit_index(d.frame)
		if o.invulnerable(d.pos.y < -1.0):
			if o.dodging():
				o.dodged(at)
				d.hits_done[i] = true
			continue
		var hit: HitData = d.move.hits[i]
		d.hits_done[i] = true
		f.source = "@" + d.move.id
		if o.receive(hit, f, d.facing, f.damage_scale, at, 1 if f.pos.x > o.pos.x else -1) == "parry":
			d.hurt(45, -d.facing, Fighter.PARRY_FREEZE)
		else:
			d.hitstop = hit.hitstop()


## Un golpe que alcanza al muñeco lo daña a él; cuenta como contacto, así que se puede cancelar.
func _strike_doll(f: Fighter, d: Doll) -> void:
	if f.state != Fighter.St.ATTACK or f.move.kind == "throw":
		return
	var i := f.move.hit_index(f.frame)
	if i < 0 or f.hits_done.has(100 + i):
		return
	var at: Variant = _overlap(f.hitboxes(), [d.hurtbox()])
	if at == null:
		return
	f.hits_done[100 + i] = true
	if f.contact == "":
		f.contact = "block"
	f.hitstop = maxi(f.hitstop, 7)
	d.hurt(f.move.hits[i].damage, f.facing, 7)


func _wire(f: Fighter, o: Fighter) -> void:
	if f.state != Fighter.St.ATTACK or f.move.wire.is_empty() or f.hitstop > 0 or not f.hits_done.is_empty():
		return
	var w: Dictionary = f.move.wire
	var d := f.doll
	if f.frame < int(w.from) or f.frame > int(w.to) or d.broken() or absf(d.pos.x - f.pos.x) < 130.0:
		return
	var x0 := minf(f.pos.x, d.pos.x)
	var band := Rect2(x0, w.band[0], absf(d.pos.x - f.pos.x), w.band[1] - w.band[0])
	var at: Variant = _overlap([band], o.hurtboxes())
	if at == null or signf(o.pos.x - f.pos.x) != signf(d.pos.x - f.pos.x):
		return
	if o.invulnerable(false):
		if o.dodging(): o.dodged(at)
		return
	var hit: HitData = w.hit
	at = Vector2(o.pos.x, at.y)
	f.hits_done[0] = true
	f.source = f.move.id + "*"
	var result := o.receive(hit, f, f.facing, f.damage_scale, at)
	if result == "parry":
		f.hitstop = Fighter.PARRY_FREEZE
		return
	f.contact = result
	f.hitstop = hit.hitstop()
	emit({"type": "wire", "pos": at, "fighter": f.index})


func _shots_on_dolls() -> void:
	for p in projectiles:
		var d := p.owner.opp.doll
		if d == null or not d.solid() or not p.active() or not p.rect().intersects(d.hurtbox()):
			continue
		d.hurt(p.hit.damage, p.facing, 6)
		if p.clashes and not p.attached and not p.tether:
			p.spend_hit()


func _corner_pushback(f: Fighter, hit: HitData, dir: int) -> void:
	var o := f.opp
	if absf(o.pos.x) >= WALL - 45.0 and signf(o.pos.x) == dir and not f.airborne():
		f.vel.x = -dir * hit.push * 0.9


func _overlap(hit: Array, hurt: Array) -> Variant:
	for h: Rect2 in hit:
		for r: Rect2 in hurt:
			if h.intersects(r):
				return h.intersection(r).get_center()
	return null


func _projectile_hits() -> void:
	for p in projectiles:
		if not p.active():
			continue
		for q in projectiles:
			if q.owner != p.owner and q.active() and p.clashes and q.clashes \
					and p.rect().intersects(q.rect()):
				emit({"type": "clash", "pos": (p.rect().get_center() + q.rect().get_center()) / 2})
				p.spend_hit()
				q.spend_hit()
		if not p.active():
			continue
		var o := p.owner.opp
		if o.state == Fighter.St.ATTACK and o.move.pierces_at(o.frame):
			continue
		if o.invulnerable(false):
			if o.dodging():
				var near: Variant = _overlap([p.rect()], o.hurtboxes())
				if near != null:
					o.dodged(near)
					p.missed = p.hits_left <= 1
					p.cooldown = 16
			continue
		if p.kind == "corpse" and not p.loosed and o.throw_protect > 3 and o.state != Fighter.St.BLOCK:
			continue               # recién levantado hay dos frames para un golpe invencible
		var at: Variant = _overlap([p.rect()], o.hurtboxes())
		if at == null:
			continue
		var dir := p.facing
		if p.kind in ["beam", "maw", "storm", "parade", "strings"]:
			at = Vector2(o.pos.x, clampf(o.pos.y - 110.0, p.rect().position.y, p.rect().end.y))
		var data := p.final_hit if p.final_hit and p.hits_left == 1 else p.hit
		p.owner.source = p.src
		var result := o.receive(data, p.owner, dir, p.scale, at)
		if result == "parry":
			p.kill()
			continue
		if p.owner.state == Fighter.St.ATTACK and p.owner.contact != "hit":
			p.owner.contact = result
		p.hitstop = 0 if p.attached else (3 if p.kind in ["maw", "storm", "corpse", "parade", "strings"] else p.hit.hitstop())
		p.spend_hit()


func spawn_projectile(f: Fighter, d: Dictionary) -> void:
	# Solo un proyectil normal en pantalla por jugador.
	if not d.get("attached", false):
		for p in projectiles:
			if p.owner == f and p.kind == d.kind and p.dying == 0:
				p.kill()
	var p := Projectile.new()
	p.owner = f
	p.src = f.move.id if f.move else ""
	p.facing = f.facing
	p.scale = f.damage_scale
	var off: Vector2 = d.get("offset", Vector2(90, -120))
	p.pos = Vector2(f.pos.x + off.x * f.facing, f.pos.y + off.y)
	if d.get("track", false):
		p.pos.x = f.opp.pos.x   # nace bajo los pies del rival
		if d.has("reach"):
			p.pos.x = clampf(p.pos.x, f.pos.x - float(d.reach), f.pos.x + float(d.reach))
	if d.get("grounded", false):
		p.pos.y = 0.0
	var v: Vector2 = d.get("vel", Vector2.ZERO)
	p.vel = Vector2(v.x * f.facing, v.y)
	p.hit = HitData.make(d.hit)
	if d.has("final"):
		p.final_hit = HitData.make(d.final)
	for k in ["kind", "box", "hits_left", "hit_gap", "life", "delay", "attached", "clashes", "grav", "tether", "undead", "chase"]:
		if d.has(k):
			p.set(k, d[k])
	if p.kind == "corpse" and not f.opp.state in [Fighter.St.DOWN, Fighter.St.WAKEUP, Fighter.St.AIR_HIT, Fighter.St.THROWN]:
		p.hits_left = mini(p.hits_left, 2)   # solo se ceba con quien ha caído
	projectiles.append(p)
	emit({"type": "projectile", "kind": p.kind, "pos": p.pos})


## Muertos de f que aún pueden recibir una orden.
func undead_of(f: Fighter) -> Array[Projectile]:
	var out: Array[Projectile] = []
	for p in projectiles:
		if p.owner == f and p.undead and not p.loosed and p.dying == 0:
			out.append(p)
	return out


func super_flash(f: Fighter) -> void:
	freeze = 42
	freeze_owner = f.index
	emit({"type": "super_flash", "fighter": f.index, "pos": f.pos + Vector2(0, -150)})


func ink_cancel(f: Fighter) -> void:
	freeze = 14
	freeze_owner = f.index
	emit({"type": "ink_cancel", "fighter": f.index, "pos": f.pos + Vector2(0, -110)})


func _measure_advantage() -> void:
	# Ventaja = diferencia entre los frames en que cada uno recupera el control.
	var a := fighters[0]
	var b := fighters[1]
	var stunned := func(f: Fighter) -> bool:
		return f.state in [Fighter.St.HIT, Fighter.St.BLOCK]
	if stunned.call(a) or stunned.call(b):
		_adv_open = true
	if not _adv_open:
		return
	for i in 2:
		if not fighters[i].actionable():
			_adv_from[i] = -1
		elif _adv_from[i] < 0:
			_adv_from[i] = tick_no
	if _adv_from[0] >= 0 and _adv_from[1] >= 0:
		advantage = _adv_from[1] - _adv_from[0]
		_adv_open = false


func _rounds() -> void:
	match phase:
		Phase.FIGHT:
			if training:
				_training_regen()
				return
			timer -= 1
			var a := fighters[0]
			var b := fighters[1]
			if a.hp <= 0 or b.hp <= 0:
				_end_round(-1 if a.hp <= 0 and b.hp <= 0 else (0 if b.hp <= 0 else 1), "ko")
			elif timer <= 0:
				var ra := float(a.hp) / a.data.hp
				var rb := float(b.hp) / b.data.hp
				_end_round(-1 if is_equal_approx(ra, rb) else (0 if ra > rb else 1), "time")
		Phase.ROUND_END:
			if phase_frame == 70 and round_winner >= 0:
				var w := fighters[round_winner]
				if not w.airborne() and w.state != Fighter.St.KO:
					w.set_state(Fighter.St.WIN)
			if phase_frame >= 215:
				if match_winner >= 0 or wins[0] >= ROUNDS_TO_WIN or wins[1] >= ROUNDS_TO_WIN:
					phase = Phase.MATCH_END
					phase_frame = 0
					emit({"type": "match_end", "winner": match_winner})
				else:
					round_no += 1
					start_round()


func _end_round(w: int, how: String) -> void:
	phase = Phase.ROUND_END
	phase_frame = 0
	round_winner = w
	locked = true
	if w >= 0:
		wins[w] += 1
		perfect = fighters[w].hp == fighters[w].data.hp
	else:
		# Doble K.O.: ambos suman, salvo que eso decidiera un empate final.
		if wins[0] < ROUNDS_TO_WIN - 1 or wins[1] < ROUNDS_TO_WIN - 1:
			wins[0] = mini(wins[0] + 1, ROUNDS_TO_WIN - 1)
			wins[1] = mini(wins[1] + 1, ROUNDS_TO_WIN - 1)
	if wins[0] >= ROUNDS_TO_WIN: match_winner = 0
	if wins[1] >= ROUNDS_TO_WIN: match_winner = 1
	emit({"type": "round_end", "winner": w, "how": how, "perfect": perfect})


func _training_regen() -> void:
	for f in fighters:
		if not f.in_hitstun() and f.combo_hits == 0 and f.state != Fighter.St.DOWN \
				and f.state != Fighter.St.BLOCK:
			f.hp = mini(f.data.hp, f.hp + 12)
		f.meter = minf(Fighter.MAX_METER, f.meter + 0.6)
