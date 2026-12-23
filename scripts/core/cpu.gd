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
var parry_serial := -1
var whiff_serial := -1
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
	if me.data.key == "kaze" and me.zanshin > 0 and me.actionable() and not me.airborne() \
			and o.state == Fighter.St.ATTACK and o.hitstop > 8 and absf(o.pos.x - me.pos.x) < 250.0:
		# Parry con premio: el rival está congelado y vendido, así que se contesta en vez de cubrirse
		queue.clear()
		return Controls.H if me.frame % 4 < 2 else 0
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
				and absf(p.pos.x - me.pos.x) < 230.0 + absf(p.vel.x) * 6.0 and not (p.shut and p.fuse < 4):
			threat = true
	var foe := o.doll
	if foe and foe.state == Doll.St.ATTACK and absf(foe.pos.x - me.pos.x) < 190.0 + absf(foe.vel.x) * 8.0 and foe.frame <= int(foe.move.hits[-1].to) and (foe.frame >= REACTION[level] / 2 or me.state == Fighter.St.BLOCK):
		threat = true
		if foe.frame >= REACTION[level]: how = foe.move.hits[0].guard
	if not threat:
		return BACK if me.state == Fighter.St.BLOCK else 0
	if not me.can_guard_state():
		return 0
	if how == "none":
		# Imbloqueable: solo queda apartarse
		return Controls.UP | BACK if me.actionable() and _chance(GUARD[level] * 0.4) else 0
	var serial := o.state_serial + (foe.serial * 1000 if foe else 0)
	if guard_serial != serial:
		guard_serial = serial
		guard_now = _chance(GUARD[level])
	if me.data.key == "aurelio" and me.actionable() and not me.airborne() and parry_serial != o.state_serial:
		parry_serial = o.state_serial
		if _chance(0.05 + 0.06 * level):
			return Controls.U      # Égida: desviar en vez de cubrirse
	# Harai-uke: la ventana es corta, así que espera a que el golpe esté a punto de llegar
	var eta: int = o.move.hits[0].from - o.frame if o.state == Fighter.St.ATTACK and not o.move.hits.is_empty() else 5
	if me.data.key == "kaze" and me.actionable() and not me.airborne() and parry_serial != o.state_serial and eta >= 3 and eta <= 9:
		parry_serial = o.state_serial
		if _chance(0.05 + 0.05 * level):
			return Controls.U | (Controls.DOWN if how == "low" else 0)
	if not guard_now and me.state != Fighter.St.BLOCK:
		return 0
	return BACK | (Controls.DOWN if how != "high" and not o.airborne() else 0)


func _press(b: int, frames := 2, gap := 2) -> void:
	queue.append([b, frames])
	if gap > 0:
		queue.append([b & (FWD | BACK | Controls.DOWN), gap])


## Cola un especial con su movimiento completo, igual que haría una persona.
func _special(motion: String, button: int) -> void:
	var dirs: Array = {
		"236": [Controls.DOWN, Controls.DOWN | FWD, FWD],
		"214": [Controls.DOWN, Controls.DOWN | BACK, BACK],
		"623": [FWD, Controls.DOWN, Controls.DOWN | FWD],
		"63214": [FWD, Controls.DOWN | FWD, Controls.DOWN, Controls.DOWN | BACK, BACK],
		"super": [Controls.DOWN, Controls.DOWN | FWD, FWD, Controls.DOWN, Controls.DOWN | FWD, FWD],
	}[motion]
	for d: int in dirs:
		queue.append([d, 2])
	queue.append([dirs[-1] | button, 2])


func _any() -> int:
	return [Controls.L, Controls.M, Controls.H][rng.randi() % 3]


func _follow_up() -> void:
	var m := me.move
	var hit := me.contact == "hit"
	var who := me.data.key
	queue.clear()
	if not _chance(COMBO[level] if hit else 0.55):
		return
	if me.airborne():
		if who == "flambe" and hit and m.jump_cancel and me.air_jumps > 0 and m.id != "jL" and _chance(0.5):
			queue = [[Controls.UP | FWD, 4], [FWD, 3], [Controls.M, 2]]
			return
		if "jH" in m.gatling:
			if m.id != "jL" and "j2H" in m.gatling and _chance(0.4):
				_press(Controls.DOWN | Controls.H)
			else:
				_press(Controls.M if m.id == "jL" else Controls.H)
		elif m.special_cancel and _chance(0.4):
			_special("236", Controls.M)
		return
	if hit and who != "salitre" and me.meter >= 50.0 and m.special_cancel and _chance(0.5 if me.opp.hp < 350 else 0.2):
		_special("super", Controls.H)
		return
	if who == "voltia":
		_voltia_follow(m, hit)
		return
	if who == "toki":
		_toki_follow(m, hit)
		return
	if who == "osario":
		_osario_follow(m, hit)
		return
	if who == "flambe":
		_flambe_follow(m, hit)
		return
	if who == "kaze":
		_kaze_follow(m, hit)
		return
	if who == "filomena":
		_filomena_follow(m, hit)
		return
	if who == "fortuna":
		_fortuna_follow(m, hit)
		return
	if who == "misiva":
		_misiva_follow(m, hit)
		return
	if who in ["lumen", "umbra"]:
		_boss_follow(m, hit)
		return
	match m.id:
		"5L", "2L":
			if who == "salitre" and _chance(0.2):
				queue.append([0, 14])     # corta la cadena y agarra
				_special("63214", Controls.L)
			else:
				_press(Controls.M | (Controls.DOWN if _chance(0.4) else 0))
		"4M":
			_special("236", Controls.M)
		"5M", "2M":
			if hit and _chance(0.5): _press(Controls.DOWN | Controls.H)
			elif who == "morvane" and _chance(0.4): _press(Controls.DOWN | FWD | Controls.H)
			else: _press(Controls.H)
		"2H":
			if hit:  # salto cancelado y combo aéreo
				queue = [[Controls.UP | FWD, 15], [FWD, 5], [Controls.M, 2]]
			elif _chance(0.5):
				_special("236", Controls.L)
		"5H", "3H":
			if who == "salitre":
				if not hit and me.puddle_time == 0 and _chance(0.4): _press(Controls.U | BACK)
				else: _special("236", Controls.M)
			else:
				_special("214" if hit or _chance(0.4) else "236", Controls.H if hit else Controls.L)


func _air_plan(dist: float) -> void:
	var falling := me.vel.y > 1.0
	if me.data.key == "flambe" and _flambe_air(dist):
		return
	if me.air_dashes > 0 and dist > 230.0 and me.pos.y < -60.0 and _chance(0.09 + level * 0.03):
		_press(Controls.DASH | FWD, 2, 6)
		_press([Controls.H, Controls.M][rng.randi() % 2])
	elif falling and dist < 90.0 and me.data.moves.has("j2H") and _chance(0.5):
		_press(Controls.DOWN | Controls.H)
	elif falling and dist < 230.0 and me.pos.y > -190.0:
		_press(_any())
		wait = 0
	elif me.data.key == "kaze" and dist > 110.0 and dist < 300.0 and _chance(0.25):
		_special("214", Controls.M)
	elif dist > 300.0 and _chance(0.02):
		_special("236", Controls.M)


func _ground_plan(dist: float) -> void:
	var o := me.opp
	var who := me.data.key
	# Rival atrapado en la red: acercarse y aprovecharlo.
	if o.trapped:
		if dist > 150.0:
			queue = [[Controls.DASH | FWD, 2], [FWD, 6]]
		elif who == "salitre" and me.meter >= 50.0 and _chance(0.6):
			_special("super", Controls.H)
		elif who == "salitre" and _chance(0.45):
			_special("63214", Controls.M)
		else:
			_press(Controls.M)
		return
	# Antiaéreo
	if o.airborne() and o.vel.y > -3.0 and dist < 210.0 and not o.in_hitstun() and o.state != Fighter.St.TECH:
		if _chance(0.05 + 0.09 * level):
			if _chance(0.55): _press(Controls.DOWN | Controls.H)
			else: _special("623", _any())
			return
	var r := rng.randf()
	if o.state == Fighter.St.DOWN and dist > 320.0 and _chance(0.03):
		_press(Controls.U | Controls.THROW)
		return
	if who == "osario" and _osario_grave(dist, r):
		return
	if o.state in [Fighter.St.DOWN, Fighter.St.WAKEUP] and dist < 260.0:
		if who == "morvane" and me.power == 0 and me.hp > 300 and r < 0.4: _press(Controls.U)
		elif r < 0.25: queue = [[0, 12], [Controls.DOWN | Controls.L, 2], [Controls.DOWN, 3]]
		elif r < 0.45: queue = [[BACK, 16]]
		else: queue = [[FWD, 8]]
		return
	if who == "morvane" and dist > 420.0 and me.power == 0 and me.hp > 300 and r < 0.12:
		_press(Controls.U)
		return
	if who == "salitre":
		_salitre_plan(dist, r)
		return
	if who == "voltia":
		_voltia_plan(dist, r)
		return
	if who == "toki":
		_toki_plan(dist, r)
		return
	if who == "osario":
		_osario_plan(dist, r)
		return
	if who == "flambe":
		_flambe_plan(dist, r)
		return
	if who == "kaze":
		_kaze_plan(dist, r)
		return
	if who == "filomena":
		_filomena_plan(dist, r)
		return
	if who == "fortuna":
		_fortuna_plan(dist, r)
		return
	if who == "misiva":
		_misiva_plan(dist, r)
		return
	if who == "lumen":
		_lumen_plan(dist, r)
		return
	if who == "umbra":
		_umbra_plan(dist, r)
		return
	if dist > 520.0:
		if r < 0.30: _special("236", _any())
		elif r < 0.70: queue = [[Controls.DASH | FWD, 2], [FWD, rng.randi_range(12, 26)]]
		elif r < 0.80: queue = [[Controls.UP | FWD, 5], [FWD, 6]]
		elif r < 0.88: queue = [[Controls.DOWN, 3], [Controls.UP | FWD, 5], [FWD, 6]]
		else: wait = rng.randi_range(6, 24)
	elif who == "morvane" and dist > 210.0 and dist < 350.0 and r < 0.62:
		# Morvane vive de su alcance: castiga con el espadón desde donde no le llegan.
		if r < 0.20: _press(Controls.M)
		elif r < 0.30: _press(Controls.DOWN | Controls.M)
		elif r < 0.38: _press(Controls.DOWN | FWD | Controls.H)
		elif r < 0.46: _press(Controls.H)
		elif r < 0.54: _special("214", _any())
		else: _special("236", _any())
	elif dist > 240.0:
		if who == "aurelio" and dist < 350.0 and r < 0.22: _press(BACK | Controls.M)
		elif r < 0.30: queue = [[Controls.DASH | FWD, 2], [FWD, 9], [Controls.M, 2], [0, 4]]
		elif r < 0.50: queue = [[Controls.UP | FWD, 5], [FWD, 3], [Controls.DASH | FWD, 2], [0, 6], [Controls.H, 2]]
		elif r < 0.62: queue = [[Controls.UP | FWD, 5], [FWD, 10]]
		elif r < 0.76: _special("214" if _chance(0.4) else "236", _any())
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


## Salitre: incordia con la caña y la red hasta poder agarrar.
func _salitre_plan(dist: float, r: float) -> void:
	var o := me.opp
	if me.puddle_time > 0:
		# Géiser si el rival está encima del charco, o para acercarse desde lejos
		if absf(o.pos.x - me.puddle_x) < 75.0 and not o.airborne() and _chance(0.05 + 0.04 * level):
			_press(Controls.U)
			return
	elif dist > 260.0 and _chance(0.12):
		_press(Controls.U | (FWD if dist > 520.0 else 0), 18)
		return
	if dist > 480.0:
		if r < 0.26: _special("214", Controls.M)
		elif r < 0.42: _special("236", Controls.H)
		elif r < 0.78: queue = [[Controls.DASH | FWD, 2], [FWD, rng.randi_range(12, 24)]]
		elif r < 0.88: queue = [[Controls.DOWN, 3], [Controls.UP | FWD, 5], [FWD, 6]]
		else: wait = rng.randi_range(6, 20)
	elif dist > 200.0:
		if r < 0.16: _press(Controls.M)
		elif r < 0.27: _press(Controls.DOWN | Controls.M)
		elif r < 0.40: _special("236", Controls.M if dist > 320.0 else Controls.L)
		elif r < 0.52: _special("214", Controls.L)
		elif r < 0.66:
			queue = [[Controls.DASH | FWD, 2], [FWD, 8]]
			if _chance(0.6): _special("63214", Controls.M)
			else: _press(Controls.L)
		elif r < 0.84: queue = [[Controls.DASH | FWD, 2], [FWD, 9], [Controls.DOWN | Controls.L, 2], [0, 4]]
		elif r < 0.93: queue = [[Controls.UP | FWD, 5], [FWD, 10]]
		else: queue = [[BACK, rng.randi_range(8, 18)]]
	else:
		if r < 0.22: _special("63214", Controls.L if dist < 130.0 else Controls.H)
		elif r < 0.27 and me.meter >= 50.0: _special("super", Controls.H)
		elif r < 0.34 and dist < 125.0: _press(Controls.THROW)
		elif r < 0.52: _press(Controls.L)
		elif r < 0.68: _press(Controls.DOWN | Controls.L)
		elif r < 0.78: _press(Controls.M)
		elif r < 0.86: _press(FWD | Controls.H)
		else: wait = rng.randi_range(4, 22 - level * 6)


## Voltia: siempre encima. Mezcla alto, bajo, agarre y aparecer por la espalda.
func _voltia_plan(dist: float, r: float) -> void:
	if dist > 420.0:
		if r < 0.55: queue = [[Controls.DASH | FWD, 2], [FWD, rng.randi_range(10, 20)]]
		elif r < 0.72: queue = [[Controls.UP | FWD, 5], [FWD, 3], [Controls.DASH | FWD, 2], [0, 7], [Controls.H, 2]]
		elif r < 0.82: _special("236", Controls.M)
		elif r < 0.90 and me.charge >= Fighter.CHARGE * 2: queue = [[Controls.U, 2], [0, 6], [Controls.DASH | FWD, 2], [FWD, 8]]
		else: wait = rng.randi_range(4, 14)
	elif dist > 170.0:
		if r < 0.28: queue = [[Controls.DASH | FWD, 2], [FWD, 6], [Controls.DOWN | Controls.L, 2], [0, 3]]
		elif r < 0.42: queue = [[Controls.DASH | FWD, 2], [FWD, 6], [Controls.M, 2], [0, 3]]
		elif r < 0.52: queue = [[Controls.DASH | FWD, 2], [FWD, 7], [Controls.THROW, 2], [0, 3]]
		elif r < 0.68: queue = [[Controls.UP | FWD, 5], [FWD, 3], [Controls.DASH | FWD, 2], [0, 5], [Controls.M, 2], [0, 6], [Controls.H, 2]]
		elif r < 0.78: _special("214", _any())
		elif r < 0.86: _special("236", Controls.L)
		elif r < 0.93: _press(Controls.DOWN | Controls.M)
		else: queue = [[Controls.DASH | BACK, 2], [0, 10]]
	else:
		if r < 0.24: _press(Controls.L)
		elif r < 0.46: _press(Controls.DOWN | Controls.L)
		elif r < 0.56: _press(FWD | Controls.H)
		elif r < 0.68 and dist < 125.0: _press(Controls.THROW)
		elif r < 0.80: _press(Controls.DOWN | Controls.M)
		elif r < 0.90: _special("214", Controls.L if _chance(0.6) else Controls.H)
		else: queue = [[Controls.UP, 5], [0, 14], [Controls.M, 2]]


func _voltia_follow(m: Move, hit: bool) -> void:
	match m.id:
		"5L", "2L":
			if _chance(0.4): _press(Controls.L)
			else: _press(Controls.M | (Controls.DOWN if _chance(0.5) else 0))
		"5M", "2M":
			if hit and _chance(0.45): _press(Controls.DOWN | Controls.H)
			else: _press(Controls.H)
		"2H":
			if hit: queue = [[Controls.UP | FWD, 15], [FWD, 4], [Controls.M, 2]]
			elif me.charge >= Fighter.CHARGE: _press(Controls.U | BACK)
		"5H":
			# El destello alarga el combo o mantiene la presión
			if me.charge >= Fighter.CHARGE and _chance(0.65):
				queue = [[Controls.U, 3], [0, 15], [Controls.L if hit else Controls.DOWN | Controls.L, 2]]
			else:
				_special("236", Controls.H if hit else Controls.L)
		"6H":
			if hit and me.charge >= Fighter.CHARGE: queue = [[Controls.U, 3], [0, 15], [Controls.M, 2]]


## Toki: despacio y con buena letra. Carga cuando está lejos o el rival no puede castigarle.
func _hold(b: int, frames: int) -> void:
	queue.append([b, frames])
	queue.append([b & (FWD | BACK | Controls.DOWN), 2])


func _special_hold(motion: String, button: int, frames: int) -> void:
	_special(motion, button)
	queue[-1][1] = frames


func _toki_plan(dist: float, r: float) -> void:
	var o := me.opp
	var busy := o.state in [Fighter.St.DOWN, Fighter.St.WAKEUP] or (o.state == Fighter.St.ATTACK and dist > 420.0)
	if me.plates == 0 and dist > 380.0 and _chance(0.35):
		_hold(Controls.U, 52 if dist > 600.0 else 26)
		return
	if dist > 480.0:
		if r < 0.24: _special_hold("236", _any(), [2, 18, 42][rng.randi() % 3])
		elif r < 0.40: _special_hold("623", Controls.H, 38)
		elif r < 0.50: _hold(Controls.DOWN | Controls.M, 36)
		elif r < 0.80: queue = [[Controls.DASH | FWD, 2], [FWD, rng.randi_range(12, 26)]]
		elif r < 0.90: queue = [[Controls.UP | FWD, 5], [FWD, 8]]
		else: queue = [[FWD, 20]]
	elif dist > 210.0:
		if r < 0.16: _special_hold("214", _any(), 20 if _chance(0.4) else 2)
		elif r < 0.28: _hold(Controls.H, 18 if _chance(0.5) else 2)
		elif r < 0.38: _hold(Controls.DOWN | Controls.M, 15)
		elif r < 0.50: _special_hold("623", Controls.M, 2)
		elif r < 0.60: _special_hold("236", Controls.L, 2)
		elif r < 0.72: queue = [[Controls.UP | FWD, 5], [FWD, 12], [Controls.H, 12 if _chance(0.3) else 2]]
		elif r < 0.90: queue = [[Controls.DASH | FWD, 2], [FWD, 10], [Controls.L, 2]]
		else: queue = [[BACK, 12]]
	else:
		if busy and r < 0.5: _hold([Controls.H, FWD | Controls.H, Controls.M][rng.randi() % 3], 40)
		elif r < 0.24: _press(Controls.L)
		elif r < 0.42: _press(Controls.DOWN | Controls.L)
		elif r < 0.56: _hold(Controls.M, 15 if _chance(0.3) else 2)
		elif r < 0.68 and dist < 125.0: _press(Controls.THROW)
		elif r < 0.78: _hold(FWD | Controls.H, 14 if _chance(0.4) else 2)
		elif r < 0.88: _hold(Controls.H, 16 if _chance(0.4) else 2)
		else: wait = rng.randi_range(4, 18)


func _toki_follow(m: Move, hit: bool) -> void:
	match m.anim:
		"5L", "2L":
			_press(Controls.M | (Controls.DOWN if _chance(0.35) else 0))
		"5M", "2M":
			if hit and _chance(0.5): _press(Controls.DOWN | Controls.H)
			else: _press(Controls.H)
		"2H":
			if hit: queue = [[Controls.UP | FWD, 15], [FWD, 5], [Controls.M, 2]]
			elif _chance(0.4): _special("214", Controls.L)
		"5H":
			if hit: _special("214", Controls.M)
			elif _chance(0.5): _special("623", Controls.L)


## Osario: derribar, sembrar la fosa y atacar mientras el cadáver sujeta al rival.
func _dead(kind: String) -> Projectile:
	for p in me.game.undead_of(me):
		if p.kind == kind:
			return p
	return null


func _osario_grave(dist: float, r: float) -> bool:
	var o := me.opp
	var body := _dead("corpse")
	if o.state == Fighter.St.DOWN and body == null and _chance(0.35 + 0.25 * level):
		_special("214", Controls.H if o.frame < 6 and _chance(0.4) else (Controls.M if o.frame < 12 else Controls.L))
		return true
	if body == null:
		return false
	# Ya hay cadáver: pegarse y repartir arriba, abajo o agarre de orden
	if dist > 135.0:
		queue = [[FWD, 5]]
	elif body.age < body.delay - 6 or (o.state in [Fighter.St.DOWN, Fighter.St.WAKEUP] and o.frame < 6):
		queue = [[Controls.DOWN, 3]]
	elif o.state == Fighter.St.HIT: _press(Controls.M)      # ya ha entrado un golpe: a por el combo
	elif r < 0.34: _press(FWD | Controls.H)
	elif r < 0.62: _press(Controls.DOWN | Controls.L)
	elif r < 0.72: _press(Controls.DOWN | FWD | Controls.H)
	elif r < 0.86: queue = [[Controls.UP | FWD, 5], [FWD, 12], [Controls.H, 2]]
	else: _press(Controls.U)
	return true


func _osario_plan(dist: float, r: float) -> void:
	var o := me.opp
	var soul := _dead("soul")
	if soul and _chance(0.14 + 0.09 * level) and (o.airborne() or o.state == Fighter.St.ATTACK or absf(o.pos.x - soul.pos.x) < 260.0):
		_press(Controls.U)
		return
	if dist > 440.0:
		if soul == null and r < 0.55: _special("236", _any())
		elif r < 0.92: queue = [[Controls.DASH | FWD, 2], [FWD, rng.randi_range(10, 24)]]
		else: wait = rng.randi_range(4, 12)
	elif dist > 230.0:
		if soul == null and r < 0.12: _special("236", Controls.L if _chance(0.5) else Controls.M)
		elif soul == null and r < 0.26: _press(Controls.U)      # arrastre
		elif r < 0.46: _press(Controls.M)
		elif r < 0.54: _press(Controls.DOWN | FWD | Controls.H)
		elif r < 0.68: _press(Controls.DOWN | Controls.M)
		elif r < 0.80: queue = [[Controls.DASH | FWD, 2], [FWD, 10], [Controls.DOWN | Controls.L, 2]]
		elif r < 0.90: queue = [[Controls.UP | FWD, 5], [FWD, 12], [Controls.H, 2]]
		else: queue = [[BACK, 14]]
	else:
		if r < 0.24: _press(Controls.L)
		elif r < 0.44: _press(Controls.DOWN | Controls.L)
		elif r < 0.56: _press(Controls.M)
		elif r < 0.68 and dist < 125.0: _press(Controls.THROW)
		elif r < 0.76: _press(FWD | Controls.H)
		elif r < 0.84: _press(Controls.DOWN | FWD | Controls.H)
		elif r < 0.92: queue = [[Controls.DASH | BACK, 2], [0, 14]]
		else: wait = rng.randi_range(4, 16)


func _osario_follow(m: Move, hit: bool) -> void:
	match m.anim:
		"5L", "2L":
			_press(Controls.M | (Controls.DOWN if _chance(0.5) else 0))
		"5M", "2M":
			if hit and _chance(0.4): _press(Controls.DOWN | Controls.H)
			elif hit or _chance(0.4): _press(Controls.DOWN | FWD | Controls.H)
			elif _dead("soul"): _press(Controls.U)
			else: _special("236", Controls.L)
		"5H":
			_press(Controls.DOWN | FWD | Controls.H)
		"3H", "623":
			if hit: _special("214", Controls.M if _chance(0.6) else Controls.L)
			elif _dead("soul"): _press(Controls.U)
		"2H":
			if hit: queue = [[Controls.UP | FWD, 15], [FWD, 5], [Controls.M, 2]]
		"U":
			if hit: _press(Controls.DOWN | Controls.L)


## Flambé: subir cuanto antes, colgarse del trapecio y caer desde cualquier ángulo.
func _swing_in(wait_: int) -> void:
	# Trapecio y, a mitad del vaivén, un ataque
	queue.append([Controls.U, 2])
	queue.append([0, wait_])
	var r := rng.randf()
	if r < 0.34: _press(Controls.H)
	elif r < 0.52: _press(Controls.M)
	elif r < 0.70: _press(Controls.DOWN | Controls.H)
	elif r < 0.88: _special("236", Controls.M)
	else: queue.append([Controls.DASH | FWD, 2])


func _flambe_air(dist: float) -> bool:
	if not me.swung and me.pos.y < -80.0 and dist > 120.0 and dist < 560.0 and _chance(0.05 + 0.02 * level):
		_swing_in(rng.randi_range(12, 34))
		return true
	if me.vel.y > 2.0 and dist < 70.0 and me.pos.y < -130.0 and _chance(0.5):
		_press(Controls.DOWN | Controls.H)
		return true
	if me.air_jumps > 0 and me.vel.y > 5.0 and dist > 180.0 and _chance(0.06):
		_press(Controls.UP | FWD, 3)
		return true
	return false


func _flambe_plan(dist: float, r: float) -> void:
	var hoop: Projectile = null
	for p in me.game.projectiles:
		if p.owner == me and p.kind == "hoop" and p.dying == 0: hoop = p
	# Llamarada a través del aro si está a tiro y el rival detrás
	if hoop and hoop.age >= hoop.delay:
		var gap := (hoop.pos.x - me.pos.x) * me.facing
		if gap > 70.0 and gap < 330.0 and dist > gap - 40.0 and _chance(0.3 + 0.1 * level):
			_special("236", Controls.H if gap > 240.0 else (_any() if gap < 170.0 else Controls.M))
			return
	# Un aro entre los dos: a por él
	if hoop and (hoop.pos.x - me.pos.x) * me.facing > 60.0 and _chance(0.35):
		queue = [[Controls.UP | FWD, 5], [FWD, 6], [Controls.DASH | FWD, 2], [FWD, 14]]
		return
	if dist > 440.0:
		if hoop == null and r < 0.32: _special("214", _any())
		elif r < 0.56: queue = [[Controls.DASH | FWD, 2], [FWD, rng.randi_range(10, 22)]]
		elif r < 0.80: queue = [[Controls.UP | FWD, 5], [FWD, 5], [Controls.DASH | FWD, 2], [0, 8]]
		elif r < 0.90: queue = [[Controls.UP | FWD, 5], [FWD, 10]]
		else: wait = rng.randi_range(4, 16)
	elif dist > 190.0:
		if r < 0.24: _swing_in(rng.randi_range(14, 30))
		elif r < 0.36: _special("236", Controls.M if dist < 270.0 else Controls.H)
		elif r < 0.60: queue = [[Controls.UP | FWD, 5], [FWD, 3], [Controls.DASH | FWD, 2], [0, 6], [Controls.M if _chance(0.5) else Controls.H, 2]]
		elif r < 0.74: queue = [[Controls.DASH | FWD, 2], [FWD, 9], [Controls.DOWN | Controls.M, 2]]
		elif r < 0.82 and hoop == null: _special("214", Controls.L)
		elif r < 0.92: queue = [[Controls.UP | FWD, 5], [FWD, 10]]
		else: queue = [[BACK, 14]]
	else:
		if r < 0.22: _press(Controls.L)
		elif r < 0.44: _press(Controls.DOWN | Controls.L)
		elif r < 0.56: _press(Controls.DOWN | Controls.M)
		elif r < 0.66 and dist < 125.0: _press(Controls.THROW)
		elif r < 0.76: _press(FWD | Controls.H)
		elif r < 0.84: _swing_in(rng.randi_range(10, 40))
		elif r < 0.92: queue = [[Controls.UP, 5], [0, 12], [Controls.H, 2]]
		else: wait = rng.randi_range(4, 14)


func _flambe_follow(m: Move, hit: bool) -> void:
	match m.anim:
		"5L", "2L":
			_press(Controls.M | (Controls.DOWN if _chance(0.5) else 0))
		"5M", "2M":
			if hit and _chance(0.65): _press(Controls.DOWN | Controls.H)
			elif _chance(0.7): _press(Controls.H)
			else: _press(FWD | Controls.H)
		"2H":
			if hit: queue = [[Controls.UP | FWD, 14], [FWD, 4], [Controls.M, 2]]
			elif _chance(0.4): _special("236", Controls.L)
		"5H":
			if hit and _chance(0.4): _press(Controls.U)
			else: _special("236", Controls.L if hit or _chance(0.5) else Controls.M)


## Kaze: rondar el límite de su patada, castigar lo que falle el rival y no regalar nada.
func _kaze_plan(dist: float, r: float) -> void:
	var o := me.opp
	# Castigar un golpe fallado
	# Se decide una sola vez por golpe y con tiempo de reacción, como haría una persona.
	var late: bool = o.state == Fighter.St.ATTACK and not o.move.hits.is_empty() and o.frame > int(o.move.hits[-1].to) + REACTION[level] / 2
	var punish := false
	if late and whiff_serial != o.state_serial:
		whiff_serial = o.state_serial
		punish = dist < 330.0 and _chance(0.2 + 0.2 * level)
	if punish:
		if dist < 215.0: _press(Controls.H)
		else: _special("236", Controls.M)
		return
	if dist > 480.0:
		if r < 0.60: queue = [[Controls.DASH | FWD, 2], [FWD, rng.randi_range(10, 20)]]
		elif r < 0.72: queue = [[Controls.UP | FWD, 5], [FWD, 8]]
		elif r < 0.80: _special("236", Controls.H)
		else: queue = [[FWD, rng.randi_range(10, 24)]]
	elif dist > 255.0:
		if r < 0.52: queue = [[FWD, rng.randi_range(4, 12)]]
		elif r < 0.64: _special("236", Controls.M if dist < 340.0 else Controls.H)
		elif r < 0.76: queue = [[Controls.DASH | FWD, 2], [FWD, 7], [Controls.DOWN | Controls.M, 2]]
		elif r < 0.84: queue = [[Controls.UP | FWD, 5], [FWD, 12], [Controls.H, 2]]
		else: queue = [[BACK, rng.randi_range(4, 12)]]
	elif dist > 165.0:
		# Aquí vive: la punta de la patada
		if r < 0.20: _press(Controls.M)
		elif r < 0.40: _press(Controls.DOWN | Controls.M)
		elif r < 0.52: _press(FWD | Controls.M)
		elif r < 0.62: _press(Controls.H)
		elif r < 0.71: _press(Controls.DOWN | FWD | Controls.H)
		elif r < 0.78: _special("214", _any())
		elif r < 0.84: queue = [[FWD, 5]]
		else: queue = [[BACK, rng.randi_range(5, 12)]]
	else:
		if r < 0.24: _press(Controls.L)
		elif r < 0.46: _press(Controls.DOWN | Controls.L)
		elif r < 0.60 and dist < 125.0: _press(Controls.THROW)
		elif r < 0.70: _press(FWD | Controls.H)
		elif r < 0.92: queue = [[BACK, rng.randi_range(8, 16)]]      # recuperar su distancia
		else: queue = [[Controls.DASH | BACK, 2], [0, 14]]


func _kaze_follow(m: Move, hit: bool) -> void:
	match m.anim:
		"5L", "2L":
			_press(Controls.M | (Controls.DOWN if _chance(0.5) else 0))
		"5M", "2M", "6M":
			if hit and me.opp.pos.distance_to(me.pos) < 150.0 and _chance(0.4): _press(Controls.DOWN | Controls.H)
			elif hit: _press(Controls.H if _chance(0.6) else Controls.DOWN | FWD | Controls.H)
			elif _chance(0.35): _special("236", Controls.L)
		"5H":
			_special("236" if hit else "214", (Controls.H if _chance(0.5) else Controls.M) if hit else Controls.L)
		"3H":
			if hit: _special("236", Controls.M)
		"2H":
			if hit: queue = [[Controls.UP | FWD, 15], [FWD, 5], [Controls.M, 2]]


## Filomena: colocar a Don Astilla al otro lado y apretar desde los dos.
func _order(b: int, dir := 0) -> void:
	queue.append([Controls.U | b | dir, 2])
	queue.append([0, 2])


func _filomena_plan(dist: float, r: float) -> void:
	var o := me.opp
	var d := me.doll
	var free := d.ready()
	var reach := absf(o.pos.x - d.pos.x)
	var between := (o.pos.x - me.pos.x) * (o.pos.x - d.pos.x) < 0.0
	if d.broken():
		# Sin él, a ganar tiempo
		if dist < 170.0 and r < 0.5: _press(Controls.L if r < 0.25 else Controls.DOWN | Controls.M)
		elif dist < 230.0 and r < 0.6: _press(Controls.H)
		elif r < 0.75: queue = [[BACK, rng.randi_range(10, 24)]]
		elif dist < 300.0: queue = [[Controls.DASH | BACK, 2], [0, 14]]
		else: wait = rng.randi_range(8, 22)
		return
	if o.state == Fighter.St.HIT and dist < 330.0 and _chance(0.35 + 0.2 * level):
		# Astilla lo tiene ocupado: rematar
		if dist < 170.0: _press(Controls.M)
		elif dist < 205.0: _press(Controls.H)
		else: queue = [[Controls.DASH | FWD, 2], [FWD, 4], [Controls.M, 2]]
		return
	if between:
		if r < 0.16 + 0.05 * level:
			_special("236", _any())
			return
		if free and reach < 130.0 and r < 0.62:
			# Él golpea y ella entra detrás
			_order([Controls.L, Controls.M, Controls.H][rng.randi() % 3])
			if dist < 175.0: _press(Controls.DOWN | Controls.M if _chance(0.5) else Controls.M)
			elif dist < 330.0: queue.append_array([[Controls.DASH | FWD, 2], [FWD, 6], [Controls.M, 2]])
			return
	elif reach > 230.0 and d.planted and absf(d.pos.x - me.pos.x) > 200.0 and r < 0.3:
		queue = [[Controls.U, 3], [0, 6]]
		return
	if free and reach < 120.0 and r < 0.30:
		_order([Controls.L, Controls.M, Controls.H][rng.randi() % 3])
		return
	if dist > 520.0:
		if r < 0.62: queue = [[Controls.DASH | FWD, 2], [FWD, rng.randi_range(8, 18)]]
		elif r < 0.84: queue = [[FWD, rng.randi_range(12, 26)]]
		else: wait = rng.randi_range(4, 14)
	elif dist > 190.0:
		if free and reach < 520.0 and r < 0.42:
			# Cada lanzamiento tiene su distancia; detrás entra ella
			_special("214", Controls.M if reach > 350.0 else (Controls.L if _chance(0.6) else Controls.H))
			queue.append_array([[0, 18], [Controls.DASH | FWD, 2], [FWD, 8]])
		elif r < 0.48: _press(Controls.H)
		elif r < 0.64: queue = [[Controls.DASH | FWD, 2], [FWD, 7], [Controls.M, 2]]
		elif r < 0.76: queue = [[Controls.UP | FWD, 5], [FWD, 12], [Controls.H, 2]]
		elif r < 0.88: queue = [[FWD, 10]]
		else: queue = [[BACK, rng.randi_range(6, 14)]]
	else:
		if r < 0.46: _press(Controls.L)
		elif r < 0.62: _press(Controls.DOWN | Controls.L)
		elif r < 0.72 and dist < 125.0: _press(Controls.THROW)
		elif r < 0.80: _press(FWD | Controls.H)
		elif r < 0.94: _press(Controls.M)
		else: queue = [[Controls.DASH | BACK, 2], [0, 14]]


func _filomena_follow(m: Move, hit: bool) -> void:
	var d := me.doll
	var near := absf(me.opp.pos.x - d.pos.x) < 130.0 and d.ready()
	match m.anim:
		"5L", "2L":
			_press(Controls.M | (Controls.DOWN if _chance(0.5) else 0))
		"5M", "2M":
			if near and _chance(0.6): _order(Controls.L if hit else Controls.M)
			if hit and _chance(0.4): _press(Controls.DOWN | Controls.H)
			else: _press(Controls.H if _chance(0.6) else Controls.DOWN | FWD | Controls.H)
		"5H":
			if d.ready() and _chance(0.7): _special("214", Controls.H if hit else _any())
			else: _special("236", Controls.M)
		"3H":
			if d.ready(): _special("214", Controls.M)
		"2H":
			if hit: queue = [[Controls.UP | FWD, 15], [FWD, 5], [Controls.M, 2]]
		"236":
			if hit: _press(Controls.H if me.opp.trapped else Controls.M)


## Fortuna: robar cuando hay sitio, molestar con naipes y dados, y cobrar de cerca.
func _fortuna_plan(dist: float, r: float) -> void:
	if me.card == 0 and dist > 330.0 and r < 0.42:
		_press(Controls.U)
	elif dist > 430.0:
		if r < 0.56: _special("236", Controls.M if _chance(0.6) else Controls.H)
		elif r < 0.70: _special("214", Controls.H)
		elif r < 0.86: queue = [[Controls.DASH | FWD, 2], [FWD, rng.randi_range(8, 18)]]
		else: queue = [[FWD, rng.randi_range(10, 24)]]
	elif dist > 200.0:
		if r < 0.16: _special("214", Controls.L if dist < 300.0 else Controls.M)
		elif r < 0.28: _special("236", _any())
		elif r < 0.44: queue = [[Controls.DASH | FWD, 2], [FWD, 7], [Controls.M, 2]]
		elif r < 0.56: _press(Controls.DOWN | FWD | Controls.H)
		elif r < 0.68: queue = [[Controls.UP | FWD, 5], [FWD, 12], [Controls.H, 2]]
		elif r < 0.86: queue = [[FWD, rng.randi_range(5, 12)]]
		else: queue = [[BACK, rng.randi_range(6, 14)]]
	else:
		if r < 0.28: _press(Controls.L)
		elif r < 0.46: _press(Controls.DOWN | Controls.L)
		elif r < 0.58 and dist < 125.0: _press(Controls.THROW)
		elif r < 0.68: _press(FWD | Controls.H)
		elif r < 0.84: _press(Controls.M)
		elif r < 0.92: _press(Controls.H)
		else: queue = [[Controls.DASH | BACK, 2], [0, 14]]


func _fortuna_follow(m: Move, hit: bool) -> void:
	match m.anim:
		"5L", "2L":
			_press(Controls.M | (Controls.DOWN if _chance(0.5) else 0))
		"5M", "2M":
			if hit and _chance(0.4): _press(Controls.DOWN | Controls.H)
			else: _press(Controls.H if _chance(0.6) else Controls.DOWN | FWD | Controls.H)
		"5H":
			# Bloqueada, roba a cubierto; si ha entrado, cobra
			if hit: _special("214" if _chance(0.5) else "236", Controls.L)
			elif me.card == 0 and _chance(0.5): _press(Controls.U)
			else: _special("236", Controls.L)
		"3H":
			if me.card == 0: _press(Controls.U)
			else: _special("214", Controls.L)
		"2H":
			if hit: queue = [[Controls.UP | FWD, 15], [FWD, 5], [Controls.M, 2]]


## Misiva: cuanto más lejos, mejor. Cartas, un paquete de por medio y el perro cuando está listo.
func _misiva_plan(dist: float, r: float) -> void:
	var o := me.opp
	var mine: Array = me.game.projectiles.filter(func(p: Projectile) -> bool: return p.owner == me and p.dying == 0)
	# Que Remite no la alcance a ella: saltarlo a tiempo
	for p: Projectile in mine:
		if p.kind == "dog" and absf(p.pos.x - me.pos.x) < 215.0:
			if _chance(0.3 + 0.2 * level): queue = [[Controls.UP, 4], [0, 10]]
			return
	var box_: bool = mine.any(func(p: Projectile) -> bool: return p.kind == "parcel")
	var post: bool = mine.any(func(p: Projectile) -> bool: return p.kind == "letter")
	if dist > 300.0 and me.charge >= Fighter.CHARGE and r < 0.30:
		_press(Controls.U)
	elif dist > 380.0:
		if not post and r < 0.62: _special("236", Controls.H if dist > 620.0 else _any())
		elif not box_ and r < 0.84: _special("214", Controls.H if dist > 560.0 else Controls.M)
		elif r < 0.92: wait = rng.randi_range(6, 22 - level * 5)
		else: queue = [[BACK, rng.randi_range(8, 18)]]
	elif dist > 190.0:
		if r < 0.22: _press(Controls.M)
		elif r < 0.36: _press(Controls.DOWN | Controls.M)
		elif r < 0.50: _special("236", Controls.L)
		elif r < 0.62 and not box_: _special("214", Controls.L)
		elif r < 0.74: queue = [[Controls.DASH | BACK, 2], [0, 16]]
		elif r < 0.84: queue = [[Controls.UP | BACK, 5], [BACK, 14]] + [[Controls.DOWN, 2], [Controls.DOWN | FWD, 2], [FWD | Controls.M, 2]]
		elif r < 0.92: _press(Controls.H)
		else: queue = [[BACK, rng.randi_range(8, 18)]]
	else:
		if r < 0.28: _press(Controls.L)
		elif r < 0.46: _press(Controls.DOWN | Controls.L)
		elif r < 0.58 and dist < 125.0: _press(Controls.THROW)
		elif r < 0.70: _press(Controls.M)
		elif r < 0.76: _press(FWD | Controls.H)
		else: queue = [[Controls.DASH | BACK, 2], [0, 14]]


func _misiva_follow(m: Move, hit: bool) -> void:
	match m.anim:
		"5L", "2L":
			_press(Controls.M | (Controls.DOWN if _chance(0.5) else 0))
		"5M", "2M":
			if hit and _chance(0.4): _press(Controls.DOWN | Controls.H)
			else: _press(Controls.H if _chance(0.7) else Controls.DOWN | FWD | Controls.H)
		"5H":
			# Si ha entrado, carta; bloqueada, llama al perro o deja un paquete a los pies
			if hit: _special("236", Controls.H if _chance(0.5) else Controls.M)
			elif me.charge >= Fighter.CHARGE: _press(Controls.U)
			else: _special("236" if _chance(0.5) else "214", Controls.L)
		"3H":
			_special("214", Controls.L)
		"2H":
			if hit: queue = [[Controls.UP | FWD, 15], [FWD, 5], [Controls.M, 2]]


## Lumen: mantener la distancia con luz y desaparecer cuando se le echan encima.
func _lumen_plan(dist: float, r: float) -> void:
	# Casi vencido y con espacio, mejor cambiar de acto por las buenas
	if me.data.moves.has("2U") and me.hp < 170 and dist > 300.0 and r < 0.3:
		_press(Controls.DOWN | Controls.U)
		return
	if dist > 430.0:
		if r < 0.34: _special("236", _any())
		elif r < 0.56: _special("623", Controls.H if _chance(0.6) else Controls.M)
		elif r < 0.66: _special("214", Controls.M)
		elif r < 0.84: queue = [[FWD, rng.randi_range(10, 24)]]
		else: wait = rng.randi_range(8, 24 - level * 5)
	elif dist > 200.0:
		if r < 0.18: _press(Controls.M)
		elif r < 0.32: _press(Controls.DOWN | Controls.M)
		elif r < 0.42: _press(Controls.U)
		elif r < 0.52: _special("236", _any())
		elif r < 0.62: _special("214", Controls.H)
		elif r < 0.72: _press(Controls.DOWN | FWD | Controls.H)
		elif r < 0.84: queue = [[Controls.UP | FWD, 5], [FWD, 12], [Controls.H, 2]]
		else: queue = [[BACK, rng.randi_range(8, 18)]]
	else:
		if r < 0.26: _press(Controls.L)
		elif r < 0.44: _press(Controls.DOWN | Controls.L)
		elif r < 0.56 and dist < 125.0: _press(Controls.THROW)
		elif r < 0.66: _press(FWD | Controls.H)
		elif r < 0.84: _special("214", Controls.L if _chance(0.6) else Controls.H)
		else: queue = [[Controls.DASH | BACK, 2], [0, 14]]


## Umbra: avanza sin prisa, aguanta y castiga.
func _umbra_plan(dist: float, r: float) -> void:
	if dist > 460.0:
		if r < 0.24: _special("236", _any())
		elif r < 0.42: _press(Controls.U)
		elif r < 0.56: _special("214", Controls.H)
		elif r < 0.90: queue = [[FWD, rng.randi_range(14, 30)]]
		else: wait = rng.randi_range(10, 26 - level * 5)
	elif dist > 230.0:
		if r < 0.18: _press(Controls.M)
		elif r < 0.32: _press(Controls.DOWN | Controls.M)
		elif r < 0.42: _press(Controls.H)
		elif r < 0.52: _press(Controls.DOWN | FWD | Controls.H)
		elif r < 0.66: _special("214", _any())
		elif r < 0.76: _special("236", Controls.M)
		elif r < 0.86: queue = [[Controls.UP | FWD, 5], [FWD, 12], [Controls.H, 2]]
		else: queue = [[FWD, 12]]
	else:
		if r < 0.24: _press(Controls.L)
		elif r < 0.42: _press(Controls.DOWN | Controls.L)
		elif r < 0.60 and dist < 125.0: _press(Controls.THROW)
		elif r < 0.72: _press(FWD | Controls.H)
		elif r < 0.86: _press(Controls.H)
		else: wait = rng.randi_range(4, 18 - level * 4)


func _boss_follow(m: Move, hit: bool) -> void:
	var dark := me.data.key == "umbra"
	match m.anim:
		"5L", "2L":
			_press(Controls.M | (Controls.DOWN if _chance(0.5) else 0))
		"5M", "2M":
			if hit and me.opp.pos.distance_to(me.pos) < 170.0 and _chance(0.4): _press(Controls.DOWN | Controls.H)
			else: _press(Controls.H if _chance(0.6) else Controls.DOWN | FWD | Controls.H)
		"5H":
			if dark: _special("214" if hit else "236", Controls.L)
			elif hit: _press(Controls.U)
			else: _special("236", Controls.H)
		"3H":
			if not dark: _special("623", Controls.L)
		"2H":
			if hit: queue = [[Controls.UP | FWD, 15], [FWD, 5], [Controls.M, 2]]
