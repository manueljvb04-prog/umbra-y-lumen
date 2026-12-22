class_name CpuPlayer
extends RefCounted
## Rival controlado por la máquina. Solo produce entradas, como un humano:
## no lee botones del rival ni se salta reglas, y tiene tiempo de reacción.

const FWD := 1 << 16
const BACK := 1 << 17
const REACTION := [22, 15, 10]       # frames según dificultad
const GUARD := [0.35, 0.62, 0.82]
const COMBO := [0.35, 0.7, 0.92]

var me: Fighter
var level := 1                       # 0 fácil, 1 normal, 2 difícil
var rng := RandomNumberGenerator.new()
var queue: Array = []                # [bits relativos, frames]
var guard_serial := -1
var guard_now := false
var combo_serial := -1
var wait := 0


func _init(f: Fighter, lvl := 1, seed_ := 0) -> void:
	me = f
	level = lvl
	if seed_: rng.seed = seed_
	else: rng.randomize()


func read() -> int:
	var rel := _decide()
	var bits := rel & 0xFFFF
	var fwd: int = Controls.RIGHT if me.facing > 0 else Controls.LEFT
	var back: int = Controls.LEFT if me.facing > 0 else Controls.RIGHT
	if rel & FWD: bits |= fwd
	if rel & BACK: bits |= back
	return Controls.clean(bits)


func _chance(p: float) -> bool:
	return rng.randf() < p


func _decide() -> int:
	var o := me.opp
	if me.game.locked:
		queue.clear()
		return 0
	var guard := _guard()
	if guard != 0:
		queue.clear()
		return guard
	if me.state == Fighter.St.ATTACK and me.contact != "" and combo_serial != me.state_serial:
		combo_serial = me.state_serial
		_follow_up()
	if not queue.is_empty():
		var q: Array = queue[0]
		q[1] -= 1
		if q[1] <= 0:
			queue.pop_front()
		return q[0]
	if me.state == Fighter.St.AIR_HIT:
		return Controls.L if me.frame % 8 == 0 and _chance(0.6) else 0
	if me.state == Fighter.St.THROWN and me.frame == 6 and _chance(GUARD[level] * 0.5):
		return Controls.THROW
	if not me.actionable():
		return 0
	if wait > 0:
		wait -= 1
		return BACK if wait % 40 > 26 else 0
	if me.airborne():
		_air_plan(absf(o.pos.x - me.pos.x))
	else:
		_ground_plan(absf(o.pos.x - me.pos.x))
	return 0


func _guard() -> int:
	var o := me.opp
	var threat := false
	var how := "mid"
	var dist := absf(o.pos.x - me.pos.x)
	if o.state == Fighter.St.ATTACK and o.move.kind != "throw" and not o.move.hits.is_empty():
		var last: HitData = o.move.hits[-1]
		threat = dist < 330.0 and o.frame <= last.to and (o.frame >= REACTION[level] or me.state == Fighter.St.BLOCK
			or o.move.kind == "normal")
		how = last.guard if o.frame >= REACTION[level] or last.guard == "mid" else ("low" if guard_serial % 2 else "mid")
	for p in me.game.projectiles:
		if p.owner == o and p.dying == 0 and p.age > REACTION[level] - 8 \
				and absf(p.pos.x - me.pos.x) < 230.0 + absf(p.vel.x) * 6.0:
			threat = true
	if not threat:
		return BACK if me.state == Fighter.St.BLOCK else 0
	if not me.can_guard_state():
		return 0
	if guard_serial != o.state_serial:
		guard_serial = o.state_serial
		guard_now = _chance(GUARD[level])
	if not guard_now and me.state != Fighter.St.BLOCK:
		return 0
	return BACK | (Controls.DOWN if how != "high" and not o.airborne() else 0)


func _press(b: int, frames := 2, gap := 2) -> void:
	queue.append([b, frames])
	if gap > 0:
		queue.append([b & (FWD | BACK | Controls.DOWN), gap])


func _follow_up() -> void:
	var m := me.move
	var hit := me.contact == "hit"
	queue.clear()
	if not _chance(COMBO[level] if hit else 0.55):
		return
	if me.airborne():
		if "jH" in m.gatling:
			_press(Controls.M if m.id == "jL" else Controls.H)
		elif m.special_cancel and _chance(0.4):
			_press(Controls.S)
		return
	if hit and me.meter >= 50.0 and m.special_cancel and _chance(0.5 if me.opp.hp < 350 else 0.2):
		_press(Controls.DOWN | Controls.S)
		return
	match m.id:
		"5L", "2L":
			_press(Controls.M | (Controls.DOWN if _chance(0.4) else 0))
		"5M", "2M":
			if hit and _chance(0.5): _press(Controls.DOWN | Controls.H)
			else: _press(Controls.H)
		"2H":
			if hit:  # salto cancelado y combo aéreo
				queue = [[Controls.UP | FWD, 15], [FWD, 5], [Controls.M, 2]]
			elif _chance(0.5):
				_press(Controls.S)
		"5H":
			_press(Controls.S | (BACK if hit or _chance(0.4) else 0))


func _air_plan(dist: float) -> void:
	var falling := me.vel.y > 1.0
	if me.air_dashes > 0 and dist > 230.0 and me.pos.y < -60.0 and _chance(0.09 + level * 0.03):
		_press(Controls.DASH | FWD, 2, 6)
		_press([Controls.H, Controls.M][rng.randi() % 2])
	elif falling and dist < 230.0 and me.pos.y > -190.0:
		_press([Controls.H, Controls.M, Controls.L][rng.randi() % 3])
		wait = 0
	elif dist > 300.0 and _chance(0.02):
		_press(Controls.S)


func _ground_plan(dist: float) -> void:
	var o := me.opp
	var aggressive := me.data.key == "morvane"
	# Antiaéreo
	if o.airborne() and o.vel.y > -3.0 and dist < 210.0 and not o.in_hitstun() and o.state != Fighter.St.TECH:
		if _chance(0.05 + 0.09 * level):
			_press(Controls.DOWN | Controls.H if _chance(0.6) else FWD | Controls.S)
			return
	var r := rng.randf()
	if o.state in [Fighter.St.DOWN, Fighter.St.WAKEUP] and dist < 260.0:
		if r < 0.25: queue = [[0, 12], [Controls.DOWN | Controls.L, 2], [Controls.DOWN, 3]]
		elif r < 0.45: queue = [[BACK, 16]]
		else: queue = [[FWD, 8]]
		return
	if dist > 520.0:
		if r < 0.30: _press(Controls.S, 2, 10)
		elif r < 0.72: queue = [[Controls.DASH | FWD, 2], [FWD, rng.randi_range(12, 26)]]
		elif r < 0.88: queue = [[Controls.UP | FWD, 5], [FWD, 6]]
		else: wait = rng.randi_range(6, 24)
	elif aggressive and dist > 210.0 and dist < 350.0 and r < 0.62:
		# Morvane vive de su alcance: castiga con el espadón desde donde no le llegan.
		if r < 0.22: _press(Controls.M)
		elif r < 0.34: _press(Controls.DOWN | Controls.M)
		elif r < 0.44: _press(Controls.H)
		elif r < 0.52: _press(BACK | Controls.S)
		else: _press(Controls.S)
	elif dist > 240.0:
		if r < 0.30: queue = [[Controls.DASH | FWD, 2], [FWD, 9], [Controls.M, 2], [0, 4]]
		elif r < 0.50: queue = [[Controls.UP | FWD, 5], [FWD, 3], [Controls.DASH | FWD, 2], [0, 6], [Controls.H, 2]]
		elif r < 0.62: queue = [[Controls.UP | FWD, 5], [FWD, 10]]
		elif r < 0.76: _press(BACK | Controls.S if aggressive or _chance(0.4) else Controls.S, 2, 8)
		elif r < 0.88: queue = [[FWD, 14]]
		else: queue = [[BACK, rng.randi_range(8, 22)]]
	else:
		if r < 0.24: _press(Controls.L)
		elif r < 0.42: _press(Controls.DOWN | Controls.L)
		elif r < 0.56: _press(Controls.M)
		elif r < 0.66: _press(Controls.DOWN | Controls.M)
		elif r < 0.75 and dist < 125.0: _press(Controls.THROW)
		elif r < 0.81: _press(FWD | Controls.H)
		elif r < 0.86: queue = [[Controls.DASH | BACK, 2], [0, 14]]
		else: wait = rng.randi_range(4, 24 - level * 6)
