class_name Fighter
extends RefCounted
## Estado y reglas de un luchador. No dibuja nada: las vistas leen este objeto.
## Avanza un frame por llamada a tick() (60 por segundo).

enum St { INTRO, IDLE, WALK, CROUCH, PREJUMP, AIR, RUN, SKID, BACKDASH, AIRDASH, LAND,
	ATTACK, BLOCK, HIT, AIR_HIT, DOWN, WAKEUP, TECH, GRAB, THROWN, KO, WIN }

const GROUND := 0.0
const PREJUMP := 4
const MAX_METER := 100.0
const CANCEL_COST := 50.0
const THROW_RANGE := 118.0
const THROW_TECH := 10
const THROW_TIME := 24
const PARRY_FREEZE := 24         # lo que queda vendido quien golpea a un desvío
const CHARGE := 240              # frames que tarda en llenarse una carga de velocidad
const PUDDLE_TIME := 540         # 9 segundos de charco
const PUDDLE_HALF := 105.0
const ZANSHIN := 150            # lo que dura el premio por esquivar
const CARRY := 14.0              # inercia máxima que la carrera pasa al salto
const HUNGER_TIME := 420         # duración del Hambre de Morvane

var index := 0
var data: CharacterData
var game: Match
var opp: Fighter
var buf := InputBuffer.new()
var doll: Doll                   # solo Filomena

var pos := Vector2.ZERO
var vel := Vector2.ZERO
var facing := 1
var state: int = St.IDLE
var frame := 0
var hitstop := 0
var hp := 1000
var meter := 0.0
var air_jumps := 0
var air_dashes := 0
var jump_dir := 0
var jump_momentum := 0.0

var move: Move
var source := ""                 # con qué estoy golpeando: lo leen los retos
var contact := ""                # "", "hit", "block"
var hits_done := {}              # índice de golpe -> true
var damage_scale := 1.0
var armor_used := 0
var super_jump := false
var power := 0                   # frames restantes de un refuerzo (Hambre)
var charge := 0                  # reserva de velocidad (Voltia)
var plates := 0                  # placas de roca: cada una absorbe un golpe
var hold_time := 0               # frames que lleva cargando el golpe actual
var hold_button := 0
var zanshin := 0                 # frames con el próximo golpe garantizado en Kime
var card := 0                    # carta robada por Fortuna (0 = ninguna)
var luck := 1                    # semilla de la suerte: forma parte del estado, así es igual en los dos PCs
var origin: CharacterData        # ficha del primer acto
var act := 0                     # acto en que está (solo El Proyeccionista pasa al 1)
var burn := 0                    # frames que me quedan ardiendo
var size := 1.0                  # talla: solo cambia en el Modo Caos y en la Torre
# La Torre: mejoras (nombre -> nivel) y lo que traen puesto
var perks := {}
var might := 1.0                 # fuerza del rival según el piso
var full_hp := 0                 # vida entera, contando los dos actos; 0 = fuera de la Torre
var start_left := 1.0            # con cuánta de esa vida empieza el piso
var perk_clock := 0
var opened := false              # ya ha dado su primer golpe del piso
var saved := false               # ya ha gastado la Red de seguridad
var safe := 0                    # frames intocable después de gastarla
var swing_x := 0.0               # punto del que cuelga el trapecio
var swung := false               # ya lo ha usado en este salto
var puddle_x := 0.0              # charco de Salitre
var puddle_time := 0
var move_dir := 1                # -1 si el movimiento se ha dirigido hacia atrás
var grab_id := ""                # movimiento con el que estoy agarrando
var trapped := false             # envuelto en la red
var net_used := false            # la red ya ha atrapado en este combo
var landing_lag := 4

var stun := 0
var crouching := false
var guard_flash := 0
var doll_block := false          # lo último que bloqueé venía del muñeco
var throw_protect := 0
var tech_bits := 0
var bounce_ground := false
var bounce_wall := false
var wall_pop := Vector2.ZERO
var hard_down := false
var bounced := false
var back_tech := 0

# Combo que ESTE luchador está recibiendo
var combo_hits := 0
var combo_damage := 0
var combo_prorate := 1.0
var counter_hit := false
var state_serial := 0            # cambia con cada set_state; lo usan las vistas


func setup(i: int, d: CharacterData, m: Match) -> void:
	index = i
	data = d
	game = m
	origin = d
	luck = 97 + i * 31
	doll = Doll.new(self) if d.doll else null


func reset_round(x: float) -> void:
	pos = Vector2(x, GROUND)
	vel = Vector2.ZERO
	facing = 1 if index == 0 else -1
	data = origin
	act = 0
	hp = data.hp
	if full_hp > 0: hp = maxi(1, int(data.hp * start_left))
	perk_clock = 0
	opened = false
	saved = false
	safe = 0
	card = 0
	hitstop = 0
	stun = 0
	throw_protect = 0
	power = 0
	puddle_time = 0
	burn = 0
	zanshin = 0
	swung = false
	plates = perk("armadura")
	charge = mini(data.charge_max, CHARGE * 2)
	super_jump = false
	trapped = false
	clear_combo()
	buf.reset()
	set_state(St.INTRO)
	doll_block = false
	if doll:
		doll.reset()


func set_state(s: int) -> void:
	state = s
	frame = 0
	state_serial += 1
	if s != St.ATTACK:
		move = null
	if not s in [St.HIT, St.AIR_HIT, St.THROWN]:
		trapped = false


func clear_combo() -> void:
	combo_hits = 0
	combo_damage = 0
	combo_prorate = 1.0
	counter_hit = false
	net_used = false


# --- Consultas ---------------------------------------------------------------

func airborne() -> bool:
	return pos.y < GROUND - 0.01 or (vel.y < 0.0 and state in [St.AIR, St.AIR_HIT])


## Tengo los pies en el charco del rival: ando despacio y no puedo correr.
func soaked() -> bool:
	return opp.puddle_time > 0 and pos.y >= GROUND - 0.01 and absf(pos.x - opp.puddle_x) < PUDDLE_HALF


## Un cadáver de Osario me sujeta los tobillos: ni saltar ni correr.
func clutched() -> bool:
	if pos.y < GROUND - 0.01:
		return false
	for p in game.projectiles:
		if p.kind == "corpse" and p.owner == opp and p.dying == 0 and not p.loosed and p.age >= p.delay \
				and absf(pos.x - p.pos.x) < 66.0:
			return true
	return false


func in_hitstun() -> bool:
	return state in [St.HIT, St.AIR_HIT, St.THROWN]


func actionable() -> bool:
	return state in [St.IDLE, St.WALK, St.CROUCH, St.RUN, St.SKID, St.AIR]


## Cifra de una mejora de la Torre a su nivel; 0 si no la lleva.
func perk(id: String) -> int:
	return Torre.val(id, perks.get(id, 0)) if not perks.is_empty() else 0


func invulnerable(against_air := false) -> bool:
	if safe > 0: return true
	match state:
		St.DOWN, St.WAKEUP, St.TECH, St.GRAB, St.THROWN, St.KO, St.WIN, St.INTRO:
			return true
		St.BACKDASH:
			return frame <= 8
		St.ATTACK:
			return move.invuln_at(frame, against_air)
	return false


## Esquivando a propósito, con invencibilidad.
func dodging() -> bool:
	return state == St.ATTACK and move.dodge and move.invuln_at(frame, false)


## Ha visto pasar un ataque: gana el Kime y puede contestar ya. Una vez por esquiva.
func dodged(at: Vector2) -> void:
	if hits_done.has(-1):
		return
	hits_done[-1] = true
	zanshin = ZANSHIN
	frame = maxi(frame, int(move.free_cancel[0]) - 1)
	gain_meter(8.0)
	game.emit({"type": "dodge", "pos": at, "fighter": index})


## Este golpe lleva Kime: por distancia o por haber esquivado antes.
func keen() -> bool:
	return not move.tip_hits.is_empty() and (zanshin > 0 or absf(opp.pos.x - pos.x) >= float(move.tip.from))


func holding_back(from_dir: int) -> bool:
	# from_dir: lado desde el que llega el golpe (-1 izquierda, 1 derecha)
	return buf.held(Controls.LEFT if from_dir > 0 else Controls.RIGHT)


func can_guard_state() -> bool:
	return state in [St.IDLE, St.WALK, St.CROUCH, St.SKID, St.LAND, St.BLOCK, St.AIR] \
		or (state == St.AIRDASH and frame > 12)


func would_block(hit: HitData, from_dir: int, by_doll := false) -> bool:
	# Dos cuerpos a la vez: quien acaba de cubrirse de uno no pierde la guardia con el otro.
	if state == St.BLOCK and frame <= 10 and by_doll != doll_block and hit.guard != "none":
		return true
	if not can_guard_state():
		return false
	if state != St.BLOCK and not holding_back(from_dir):
		return false
	if hit.guard == "none":
		return false
	if airborne():
		return true
	var low_guard := buf.held(Controls.DOWN)
	if hit.guard == "low":
		return low_guard
	if hit.guard == "high":
		return not low_guard
	return true


func world_rect(r: Rect2) -> Rect2:
	if size != 1.0: r = Rect2(r.position * size, r.size * size)
	var x := pos.x + (r.position.x if facing > 0 else -r.position.x - r.size.x)
	return Rect2(x, pos.y + r.position.y, r.size.x, r.size.y)


func hurtboxes() -> Array:
	var out: Array = []
	var w: float = data.rig.get("hurt_w", 68.0)
	var h: float = data.rig.get("hurt_h", 215.0)
	var low := state == St.CROUCH or (state in [St.BLOCK, St.HIT] and crouching) \
		or (state == St.ATTACK and move.kind == "normal" and (move.id.begins_with("2") or move.id.begins_with("3"))) or (state == St.ATTACK and move.id == "2U" and not move.parry.is_empty())
	if state in [St.DOWN, St.KO]:
		return out
	if pos.y < GROUND - 0.01:
		out.append(world_rect(Rect2(-w / 2, -h + 5, w, h - 45)))
	elif low:
		out.append(world_rect(Rect2(-w / 2 - 4, -h * 0.64, w + 8, h * 0.64)))
	else:
		out.append(world_rect(Rect2(-w / 2, -h, w, h)))
	# Un normal extendido también expone el brazo: se puede castigar un fallo.
	if state == St.ATTACK and move.kind == "normal" and frame >= move.startup \
			and frame <= move.startup + move.active + 7 and not move.hits.is_empty():
		var b: Rect2 = move.hits[0].boxes[0]
		out.append(world_rect(Rect2(b.position.x, b.position.y + b.size.y * 0.2,
			b.size.x * 0.55, b.size.y * 0.6)))
	return out


func hitboxes() -> Array:
	var out: Array = []
	if state == St.ATTACK:
		var i := move.hit_index(frame)
		if i >= 0 and not hits_done.has(i):
			for b: Rect2 in move.hits[i].boxes:
				var q := world_rect(b)
				# El gigante golpea hacia abajo: si no, todo le pasaría por encima al pequeño
				if size > 1.0 and not airborne(): q.size.y = maxf(q.size.y, pos.y - 100.0 - q.position.y)
				out.append(q)
	return out


func push_rect() -> Rect2:
	var w: float = data.rig.get("push_w", 72.0) * size
	if airborne():
		return Rect2(pos.x - w / 2, pos.y - 190, w, 130)
	return Rect2(pos.x - w / 2, pos.y - 190, w, 190)


# --- Avance por frame --------------------------------------------------------

func tick() -> void:
	if hitstop > 0:
		hitstop -= 1
		if state == St.ATTACK:
			_try_cancels(true)
		return
	frame += 1
	var before := vel.x
	if not perks.is_empty() and not game.locked and hp > 0: _perk_tick()
	if safe > 0: safe -= 1
	if not game.rules.is_empty() and not game.locked:
		if game.on("tinta"): meter = MAX_METER
		if game.on("fuego") and burn < 63: burn = 126
	if throw_protect > 0:
		throw_protect -= 1
	if guard_flash > 0:
		guard_flash -= 1
	if power > 0:
		power -= 1
	if puddle_time > 0:
		puddle_time -= 1
	if zanshin > 0:
		zanshin -= 1
	if burn > 0:
		burn -= 1
		if burn % (opp.perk("fuego") if opp.perks.has("fuego") else 7) == 0 and hp > 1 and not game.locked:
			hp -= 1                # el fuego no remata: siempre deja un punto
	if charge < data.charge_max:
		# Moverse deprisa recarga el triple.
		charge = mini(data.charge_max, charge + (3 if state in [St.RUN, St.AIRDASH] else 1))
	match state:
		St.INTRO, St.WIN:
			vel.x *= 0.8
			if airborne():
				_fall(data.gravity)
		St.IDLE, St.WALK, St.CROUCH, St.SKID: _ground_neutral()
		St.RUN: _run()
		St.PREJUMP: _prejump()
		St.AIR: _air()
		St.BACKDASH: _backdash()
		St.AIRDASH: _airdash()
		St.LAND: _land()
		St.ATTACK: _attack()
		St.BLOCK: _block()
		St.HIT: _hit()
		St.AIR_HIT: _air_hit()
		St.DOWN: _down()
		St.WAKEUP:
			vel.x = 0
			if frame >= 16:
				throw_protect = 6
				_to_neutral()
		St.TECH: _tech()
		St.GRAB: _grab()
		St.THROWN: pass  # lo mueve quien agarra
		St.KO: _ko()
	if game.on("hielo"): _slide(before)
	pos += vel
	if pos.y >= GROUND and vel.y >= 0.0:
		pos.y = GROUND
		_on_ground()


## Lo que hacen las mejoras por su cuenta mientras se pelea.
func _perk_tick() -> void:
	perk_clock += 1
	var soup := perk("caldo")
	if soup > 0 and perk_clock % (60 / soup) == 0: hp = mini(data.hp, hp + 1)
	var mole := perk("topo")
	if mole > 0 and perk_clock % (mole * 60) == 0 and not opp.invulnerable():
		game.spawn_projectile(self, {"kind": "pillar", "grounded": true, "track": true, "clashes": false, "offset": Vector2.ZERO, "box": Rect2(-42, -190, 84, 190), "life": 40, "delay": 17,
			"hit": {"damage": 55, "level": 3, "push": 6.0, "chip": 0.1, "element": "earth", "launch": Vector2(1, -15)}})


## Por cuánto se multiplica el daño que me hace "a", contando las mejoras de los dos.
func _edge(a: Fighter, counter: bool) -> float:
	var k := a.might
	if a.perks.is_empty() and perks.is_empty(): return k
	k *= 1.0 + (a.perk("fuerza") + a.perk("cristal")) / 100.0
	if hp < data.hp * 0.35: k *= 1.0 + a.perk("remate") / 100.0
	if a.hp * 3 < a.data.hp: k *= 1.0 + a.perk("furia") / 100.0
	if counter: k *= 1.0 + a.perk("contrapie") / 100.0
	if not a.opened and a.perks.has("saludo"):
		k *= 1.0 + a.perk("saludo") / 100.0
		game.emit({"type": "perk", "id": "saludo", "fighter": a.index, "pos": pos + Vector2(0, -140)})
	a.opened = true
	if a.perks.has("as") and a.roll(100) < a.perk("as"):
		k *= 2.0
		game.emit({"type": "perk", "id": "as", "fighter": a.index, "pos": pos + Vector2(0, -140)})
	return k * (1.0 - perk("piel") / 100.0)


func _fall(g: float) -> void:
	vel.y = minf(vel.y + g * (0.5 if game.on("luna") else 1.0), 22.0)


## Suelo helado: cuesta arrancar, cuesta girar y sobre todo cuesta parar.
func _slide(before: float) -> void:
	if airborne() or state in [St.INTRO, St.WIN, St.GRAB, St.THROWN]:
		return
	if signf(vel.x) * signf(before) >= 0.0 and absf(vel.x) < absf(before):
		vel.x = signf(before) * maxf(absf(vel.x), absf(before) * 0.955)
	elif state in [St.IDLE, St.WALK, St.CROUCH, St.RUN, St.SKID]:
		vel.x = lerpf(before, vel.x, 0.1)


## Los pequeños corren más; los gigantes, menos.
func _pace() -> float:
	return 1.0 if size == 1.0 else (0.8 if size > 1.0 else 1.25)


func face_opponent() -> void:
	if absf(opp.pos.x - pos.x) > 2.0:
		facing = 1 if opp.pos.x > pos.x else -1


func _to_neutral() -> void:
	if airborne():
		set_state(St.AIR)
	else:
		vel.y = 0
		face_opponent()
		set_state(St.CROUCH if buf.held(Controls.DOWN) else St.IDLE)


func _change(s: int) -> void:
	if state != s:
		set_state(s)


func _ground_neutral() -> void:
	face_opponent()
	swung = false
	if game.locked:
		vel.x *= 0.7
		_change(St.IDLE)
		return
	if _try_attack("ground"):
		return
	var held := clutched()
	if buf.held(Controls.UP) and not held:
		_start_jump()
		return
	var reins := doll != null and doll.reined()
	var dd := 0 if reins else buf.dash_dir(facing)
	if dd != 0 and (held or soaked()):
		buf.consume_dash()
		dd = 0
		game.emit({"type": "clutch" if held else "slip", "pos": pos})
	if dd != 0 and not buf.held(Controls.DOWN):
		buf.consume_dash()
		if dd > 0:
			set_state(St.RUN)
			game.emit({"type": "dash", "pos": pos, "dir": facing})
		else:
			set_state(St.BACKDASH)
			vel = Vector2(-facing * data.back_speed, 0)
			game.emit({"type": "dash", "pos": pos, "dir": -facing})
		return
	if state == St.SKID and frame < data.skid:
		vel.x *= 0.75
		return
	var x := 0 if reins else buf.rel_x(facing)
	if buf.held(Controls.DOWN):
		vel.x *= 0.6
		_change(St.CROUCH)
	elif x != 0:
		vel.x = _pace() * facing * (data.walk_f if x > 0 else -data.walk_b) * (0.45 if held or soaked() else 1.0) * (0.8 if doll and doll.broken() else 1.0)
		_change(St.WALK)
	else:
		vel.x *= 0.6
		_change(St.IDLE)


func _run() -> void:
	vel.x = _pace() * facing * clampf(data.run_start + frame * data.run_accel, data.run_start * 0.68, data.run_speed)
	var held := clutched()
	if held or soaked():
		vel.x *= 0.3
		set_state(St.SKID)
		game.emit({"type": "clutch" if held else "slip", "pos": pos})
		return
	if game.locked:
		set_state(St.SKID)
		return
	if _try_attack("ground"):
		return
	if buf.held(Controls.UP):
		_start_jump()
		return
	if frame % 9 == 1:
		game.emit({"type": "step", "pos": pos, "dir": facing})
	var keep := buf.rel_x(facing) > 0 or buf.held(Controls.DASH)
	if (not keep and frame >= data.run_min) or buf.rel_x(facing) < 0 or buf.held(Controls.DOWN):
		set_state(St.SKID)
	elif signf(opp.pos.x - pos.x) != facing:
		set_state(St.SKID)


func _start_jump() -> void:
	jump_dir = buf.rel_x(facing) * facing
	jump_momentum = vel.x if signf(vel.x) == jump_dir else 0.0
	buf.up_age = 99
	super_jump = buf.super_up
	buf.super_up = false
	set_state(St.PREJUMP)


func _prejump() -> void:
	vel.x *= 0.7
	if frame >= PREJUMP:
		var vx := jump_dir * data.jump_vx
		if absf(jump_momentum) > data.jump_vx:
			vx = clampf(jump_momentum * 0.9, -CARRY, CARRY)
		if soaked():
			vx *= 0.65
		air_jumps = data.air_jumps
		air_dashes = data.air_dashes
		set_state(St.AIR)
		vel = Vector2(vx, -data.jump_vy)
		if super_jump:
			# Supersalto: mucho más alto, a cambio del doble salto.
			vel = Vector2(vx * 1.2, -data.jump_vy * 1.32)
			air_jumps = 0
		game.emit({"type": "superjump" if super_jump else "jump", "pos": pos})


func _air() -> void:
	_fall(data.gravity)
	if game.locked:
		return
	if _try_attack("air"):
		return
	_try_air_options()


func _try_air_options() -> bool:
	if buf.up_age <= 5 and air_jumps > 0 and frame > 1:
		buf.up_age = 99
		air_jumps -= 1
		var jx := buf.rel_x(facing) * facing
		face_opponent()
		set_state(St.AIR)
		vel = Vector2(jx * data.jump_vx, -data.jump_vy * 0.88)
		game.emit({"type": "airjump", "pos": pos})
		return true
	var dd := buf.dash_dir(facing)
	if dd != 0 and air_dashes > 0 and pos.y < -46.0:
		buf.consume_dash()
		air_dashes -= 1
		set_state(St.AIRDASH)
		jump_dir = dd
		vel = Vector2(facing * dd * data.airdash_speed * (1.0 if dd > 0 else 0.85), 0)
		game.emit({"type": "airdash", "pos": pos + Vector2(0, -100), "dir": facing * dd})
		return true
	return false


func _airdash() -> void:
	vel.y = 0
	vel.x *= 0.985
	var dur := 17 if jump_dir > 0 else 13
	if frame >= 5 and _try_attack("air"):
		return
	if frame >= dur:
		vel.x *= 0.6
		set_state(St.AIR)


func _backdash() -> void:
	vel.x *= 0.9
	if frame >= data.back_free and not game.locked:
		# Kaze contesta desde el paso atrás, o vuelve a entrar
		if _try_attack("ground"):
			return
		if buf.dash_dir(facing) > 0:
			buf.consume_dash()
			face_opponent()
			set_state(St.RUN)
			game.emit({"type": "dash", "pos": pos, "dir": facing})
			return
	if frame >= data.back_time:
		_to_neutral()


func _land() -> void:
	vel.x *= 0.6
	if frame >= landing_lag:
		_to_neutral()
	elif landing_lag <= 4 and frame >= 2:
		_try_attack("ground")


func _on_ground() -> void:
	match state:
		St.AIR, St.AIRDASH:
			vel.y = 0
			landing_lag = 3
			face_opponent()
			set_state(St.LAND)
			game.emit({"type": "land", "pos": pos})
		St.ATTACK:
			if vel.y > 0.0 or move.air:
				vel.y = 0
				if move.air or not move.motion.is_empty():
					if move.air or frame > move.startup + move.active:
						if not move.landing_shot.is_empty():
							game.spawn_projectile(self, move.landing_shot)
						landing_lag = move.landing
						set_state(St.LAND)
						game.emit({"type": "land", "pos": pos})
		St.BLOCK:
			vel.y = 0
		St.AIR_HIT:
			if trapped and hp > 0:
				# La red lo deja de pie y enredado en vez de derribarlo.
				vel = Vector2.ZERO
				set_state(St.HIT)
				crouching = false
				stun = 34
				game.emit({"type": "slam", "pos": pos})
			elif bounce_ground and not bounced:
				bounced = true
				bounce_ground = false
				vel = Vector2(vel.x * 0.6, -15.0)
				stun = maxi(stun, 24)
				game.emit({"type": "slam", "pos": pos})
			else:
				vel = Vector2(vel.x * 0.4, 0)
				if hp <= 0:
					set_state(St.KO)
				else:
					set_state(St.DOWN)
				game.emit({"type": "slam", "pos": pos})
		St.TECH, St.INTRO, St.WIN, St.KO:
			vel.y = 0


# --- Ataques -----------------------------------------------------------------

func _try_attack(where: String) -> bool:
	var id := _wanted_move(where)
	if id == "" or not _can_afford(id):
		return false
	start_move(id)
	return true


## Lo que cuesta de verdad algo que se paga con tinta.
func price(cost: float) -> float:
	return cost * (1.0 - perk("rebajas") / 100.0)


func _can_afford(id: String) -> bool:
	return meter >= price(data.moves[id].cost) and charge >= data.moves[id].charge


## Tirada de 0 a n-1. Mezcla el momento exacto en que se pide, así que depende de cuándo
## pulsa cada persona, pero con las mismas entradas da siempre lo mismo.
func roll(n: int) -> int:
	luck = (luck * 1103515245 + 12345 + game.tick_no * 7919) & 0x7FFFFFFF
	return (luck >> 12) % n


## Pulsado para mí: con el Único mantenido, el golpe era para el muñeco.
func _mine(b: int) -> bool:
	return buf.pressed(b) and not (doll and buf.press_bits[b] & Controls.U)


## Traduce el buffer de entrada a un identificador de movimiento (o "").
func _wanted_move(where: String) -> String:
	var air := where == "air"
	var pre := "j" if air else ""
	if not air and buf.pressed(Controls.U) and buf.pressed(Controls.THROW):
		return "taunt"
	# Con muertos en el campo, el Único de Osario les da la orden de atacar.
	if buf.pressed(Controls.U) and data.moves.has(pre + "UO") and not game.undead_of(self).is_empty():
		return pre + "UO"
	if air and swung and buf.pressed(Controls.U) and not data.moves.jU.swing.is_empty():
		buf.consume(Controls.U)    # un solo trapecio por salto
	if not air and buf.pressed(Controls.U) and data.moves.has("2U") and buf.pressed_down(Controls.U) and (data.second or not data.moves["2U"].parry.is_empty()):
		return "2U"
	if buf.pressed(Controls.U) and data.moves.has(pre + "U") \
			and not (power > 0 and not data.moves[pre + "U"].effect.is_empty()):
		# Con el charco puesto, el mismo botón es zambullirse en él.
		return "UD" if puddle_time > 0 and data.moves.has("UD") else pre + "U"
	var l := _mine(Controls.L)
	var m := _mine(Controls.M)
	var h := _mine(Controls.H)
	if not (l or m or h):
		if not air and buf.pressed(Controls.THROW):
			return "throw"
		return ""
	var main: int = Controls.H if h else (Controls.M if m else Controls.L)
	var down := buf.pressed_down(main)
	var x := buf.pressed_x(main, facing)
	var strength := "H" if h else ("M" if m else "L")
	var mot := buf.pressed_motion(main, facing)
	if mot == "super" and not air and _can_afford("super"):
		return "super"
	if air:
		if mot != "" and mot != "623":
			return "j214" if mot != "236" and mot != "super" and data.moves.has("j214") else "j236"
		if down and data.moves.has("j2" + strength):
			return "j2" + strength
		return "j" + strength
	if l and m and not h:
		return "throw"
	if mot == "super":
		mot = "236"
	if mot == "63214" and not data.moves.has("63214" + strength):
		mot = "214"
	if mot != "":
		return mot + strength
	# Normales con dirección: 3H, 2M, 6H, 4M... solo si el personaje los tiene.
	if down:
		if x > 0 and data.moves.has("3" + strength):
			return "3" + strength
		return "2" + strength
	if x > 0 and data.moves.has("6" + strength):
		return "6" + strength
	if x < 0 and data.moves.has("4" + strength):
		return "4" + strength
	return "5" + strength


func _effect(type: String) -> void:
	match type:
		"hunger":
			# Morvane paga vida para pegar más y robarla.
			hp = maxi(1, hp - 50)
			power = HUNGER_TIME
		"stone":
			plates = mini(data.plates_max, plates + int(move.effect.get("n", 1)))
		"puddle":
			# Adelante lo lanza lejos; atrás lo derrama a sus pies.
			var x := buf.rel_x(facing)
			puddle_x = game.clamp_x(pos.x + facing * (430.0 if x > 0 else (0.0 if x < 0 else 235.0)))
			puddle_time = PUDDLE_TIME
			game.emit({"type": "puddle", "pos": Vector2(puddle_x, 0), "fighter": index})
			return
		"surface":
			game.emit({"type": "splash", "pos": pos, "fighter": index})
			pos.x = puddle_x
			puddle_time = 0
			face_opponent()
			return
		"taunt":
			gain_meter(12.0)
			hp = mini(data.hp, hp + perk("ovacion"))
		"command":
			for p in game.undead_of(self):
				p.obey(move.effect)
				game.emit({"type": "obey", "pos": p.pos, "kind": p.kind, "fighter": index})
			return
		"draw":
			# 6 de 25 Espadas o Bastos, 5 de 25 Copas u Oros y 3 de 25 el Comodín
			var r := roll(25)
			card = 5 if r >= 22 else 1 + r % 4
			game.emit({"type": "draw", "pos": pos + Vector2(0, -230), "fighter": index, "card": card})
			return
		"act":
			game.begin_turn(index, hp / 3)
			return
		"cut":
			# Salto de montaje: atrás, delante o a la espalda
			game.emit({"type": "cut", "pos": pos + Vector2(0, -120), "fighter": index})
			var side := 1.0 if opp.pos.x > pos.x else -1.0
			match str(move.effect.to):
				"back": pos.x -= side * 270.0
				"front": pos.x = opp.pos.x - side * 125.0
				"behind": pos.x = opp.pos.x + side * 125.0
			pos.x = game.clamp_x(pos.x)
			vel = Vector2.ZERO
			face_opponent()
			game.emit({"type": "cut", "pos": pos + Vector2(0, -120), "fighter": index})
			return
		"send":
			if doll: doll.send(move.effect.id)
			return
		"zip":
			# Por los hilos hasta el muñeco; sin él, un picado corto
			var v := Vector2(facing * 13.0, 9.0)
			if doll and not doll.broken():
				var way := doll.pos + Vector2(0, -40) - pos
				if absf(way.x) > 60.0:
					v = Vector2(clampf(way.x / 15.0, -26.0, 26.0), clampf(way.y / 15.0, 2.0, 16.0))
					facing = 1 if v.x > 0.0 else -1
			vel = v
			return
		"lift":
			# Reaparece en el aire con un dash disponible.
			air_dashes = 1
			air_jumps = 0
	game.emit({"type": type, "pos": pos + Vector2(0, -120), "fighter": index})


func start_move(id: String) -> void:
	var keep_vel := vel
	armor_used = 0
	hold_time = 0
	hold_button = _button_of(id)
	var was_ground := not airborne()
	var rushing := state == St.RUN
	if was_ground:
		face_opponent()
	set_state(St.ATTACK)
	move = data.moves[id]
	contact = ""
	hits_done = {}
	meter -= price(move.cost)
	if not move.swing.is_empty():
		# Se cuelga: el trapecio pende por delante y devuelve las opciones de aire
		swung = true
		swing_x = game.clamp_x(pos.x + facing * float(move.swing.reach))
		air_jumps = maxi(air_jumps, 1)
		air_dashes = data.air_dashes
	charge -= move.charge
	move_dir = -1 if move.steer and buf.rel_x(facing) < 0 else 1
	vel = keep_vel
	if was_ground:
		vel.x *= data.slide if rushing else 0.55
	buf.consume_attacks()
	game.emit({"type": "move", "id": id, "pos": pos, "fighter": index, "sound": move.sound})


static func _button_of(id: String) -> int:
	if "U" in id:
		return Controls.U
	return {"L": Controls.L, "M": Controls.M}.get(id.right(1), Controls.H)


## Mientras se mantenga el botón, el golpe espera en su preparación acumulando carga.
## Devuelve true si sigue cargando.
func _charge_up(m: Move) -> bool:
	if m.hold.is_empty() or frame != int(m.hold.at):
		return false
	var levels: Array = m.hold.levels
	if buf.held(hold_button) and hold_time < int(levels[-1]) and not game.locked:
		hold_time += 1
		if hold_time in levels:
			game.emit({"type": "charged", "pos": pos + Vector2(0, -120), "fighter": index, "id": str(levels.find(hold_time) + 1)})
		frame -= 1
		if airborne():
			_fall(data.gravity * 0.6)
		else:
			vel.x *= m.friction
		return true
	var level := 0
	for t: int in levels:
		level += int(hold_time >= t)
	hold_time = 0
	if level > 0:
		move = data.moves[m.id + "+".repeat(level)]
	return false


func _attack() -> void:
	if _charge_up(move):
		return
	var m := move
	if not m.swing.is_empty() and frame <= int(m.swing.to):
		_swing(m.swing)
	elif m.motion.has(frame):
		var v: Vector2 = m.motion[frame]
		vel = Vector2(v.x * facing * move_dir, v.y)
	elif airborne() or vel.y < 0.0:
		if frame > m.float_until:
			_fall(data.gravity)
	else:
		vel.x *= m.friction
	if m.stop_on_contact and contact != "" and not airborne():
		vel.x *= 0.4
	if m.rebound != Vector2.ZERO and contact != "":
		vel = Vector2(m.rebound.x * facing, m.rebound.y)
		set_state(St.AIR)
		return
	if m.flash == frame:
		game.super_flash(self)
	if m.projectile.get("frame", -1) == frame:
		game.spawn_projectile(self, m.projectile)
	if m.hit_index(frame) >= 0 and m.hit_index(frame - 1) < 0:
		game.emit({"type": "swing", "pos": pos, "fighter": index, "sound": m.sound})
	if m.effect.get("frame", -1) == frame:
		_effect(m.effect.type)
	if m.kind == "throw" or not m.grab.is_empty():
		if frame >= m.startup and frame < m.startup + m.active:
			_attempt_throw()
			if state != St.ATTACK:
				return
	if frame <= 4 and (m.kind == "throw" or m.kind == "unique") and not airborne() and buf.held(Controls.U) and buf.held(Controls.THROW):
		charge = mini(data.charge_max, charge + m.charge)
		start_move("taunt")     # el otro botón de la burla llegó un pelín tarde
		return
	if m.kind == "normal" and not m.air and frame <= 3 and _wanted_throw():
		start_move("throw")  # el segundo botón del agarre llegó un pelín tarde
		return
	if _try_cancels(false):
		return
	if frame >= m.total():
		if airborne():
			set_state(St.AIR)
			frame = 6
		else:
			_to_neutral()


## Vaivén del trapecio, sin senos: una curva suave de ida y otra de vuelta.
func _swing(s: Dictionary) -> void:
	var from := int(s.from)
	if frame < 4:
		vel = Vector2.ZERO
		return
	var u := clampf(float(frame - from) / float(int(s.to) - from), 0.0, 1.0) * 2.0
	var k := u if u < 1.0 else 2.0 - u
	var side := -1.0 + 2.0 * k * k * (3.0 - 2.0 * k)
	var goal := Vector2(game.clamp_x(swing_x + facing * float(s.reach) * side), -float(s.low) - float(s.rise) * side * side)
	# Los primeros frames suben hasta la barra; después la siguen al milímetro
	vel = (goal - pos) * (1.0 / float(from - frame + 1) if frame < from else 1.0)


func swinging() -> bool:
	return state == St.ATTACK and not move.swing.is_empty() and frame >= int(move.swing.from) - 2


func _wanted_throw() -> bool:
	return (buf.held(Controls.L) and buf.held(Controls.M)
		and (buf.age[Controls.L] <= 4 or buf.age[Controls.M] <= 4))


func _try_cancels(in_hitstop: bool) -> bool:
	if game.locked:
		return false
	# Corte de Tinta (roman cancel): cancela cualquier ataque que haya conectado.
	var ink := buf.pressed(Controls.CANCEL) or (buf.held(Controls.M) and buf.held(Controls.H)
		and buf.pressed(Controls.M, 3) and buf.pressed(Controls.H, 3))
	if ink and contact != "" and meter >= price(CANCEL_COST) and move.kind != "super":
		meter -= price(CANCEL_COST)
		buf.consume_attacks()
		hitstop = 0
		game.ink_cancel(self)
		if airborne():
			air_dashes = maxi(air_dashes, 1)
			vel = Vector2(vel.x * 0.4, -7.0)
			set_state(St.AIR)
		else:
			vel.x = 0
			_to_neutral()
		return true
	if in_hitstop:
		return false
	# Destello: corta cualquier golpe que haya conectado o que ya se esté recuperando.
	var quick := "jU" if airborne() else "U"
	if buf.pressed(Controls.U) and data.moves.has(quick) and data.moves[quick].rush and _can_afford(quick) \
			and move.kind != "super" and not move.rush and (contact != "" or frame >= move.startup + move.active):
		start_move(quick)
		return true
	if not move.swing.is_empty() and move.free_at(frame) and airborne():
		if buf.held(Controls.DOWN) and buf.down_age == 0 and not buf.pressed(Controls.L) and not buf.pressed(Controls.M) and not buf.pressed(Controls.H) and frame > int(move.swing.from) + 12:
			set_state(St.AIR)
			return true
		if _try_air_options():
			return true
	if move.free_at(frame):
		var any := _wanted_move("air" if airborne() else "ground")
		if any != "" and any != move.id and _can_afford(any):
			start_move(any)
			return true
	if contact == "":
		return false
	var want := _wanted_move("air" if airborne() else "ground")
	if want != "" and want != "throw" and _can_afford(want):
		var target: Move = data.moves[want]
		var ok := false
		match target.kind:
			"normal": ok = want in move.gatling
			"special": ok = move.special_cancel or want in move.gatling
			"super": ok = move.special_cancel or move.super_cancel
			"unique": ok = target.from_normals and move.special_cancel
		if ok:
			start_move(want)
			return true
	if move.jump_cancel and buf.up_age <= 8 and not clutched():
		if airborne():
			return _try_air_options()
		_start_jump()
		return true
	return false


func on_contact(i: int, result: String) -> void:
	hits_done[i] = true
	if result == "hit" or contact == "":
		contact = result


# --- Agarres -----------------------------------------------------------------

func _attempt_throw() -> void:
	var o := opp
	var g := move.grab
	var in_air: bool = g.get("air", false)
	var dx := (o.pos.x - pos.x) * facing
	if absf(dx) > float(g.get("range", THROW_RANGE)) or dx < -30.0 or airborne() or o.airborne() != in_air:
		return
	if o.invulnerable():
		return
	if in_air:
		# Pesca en el aire: también sirve para rematar un combo.
		if o.pos.y < -float(g.get("height", 330.0)):
			return
	elif (o.in_hitstun() and not o.trapped) or (o.throw_protect > 0 and not o.trapped) \
			or o.state in [St.BLOCK, St.PREJUMP, St.BACKDASH]:
		return
	var back := buf.rel_x(facing) < 0
	grab_id = move.id
	set_state(St.GRAB)
	vel = Vector2.ZERO
	back_tech = -1 if back and g.is_empty() else 1
	o.set_state(St.THROWN)
	o.facing = -facing
	o.vel = Vector2.ZERO
	o.hitstop = 0
	game.emit({"type": "grab", "pos": (pos + o.pos) / 2 + Vector2(0, -130)})


## Agarres de comando: sin escape. El rival recorre una ruta de puntos
## [frame, x, y] respecto a quien agarra y al final recibe el golpe.
func _command_grab() -> void:
	var g: Dictionary = data.moves[grab_id].grab
	var o := opp
	if frame < g.time and o.state != St.THROWN:
		_to_neutral()
		return
	for e: Array in g.get("fx", []):
		if e[0] == frame:
			game.emit({"type": e[1], "pos": o.pos, "dir": facing, "fighter": index})
	if frame < g.time:
		var path: Array = g.path
		for i in range(1, path.size()):
			if frame <= path[i][0]:
				var a: Array = path[i - 1]
				var b: Array = path[i]
				var t := float(frame - a[0]) / float(b[0] - a[0])
				var want := Vector2(game.clamp_x(pos.x + facing * lerpf(a[1], b[1], t)), lerpf(a[2], b[2], t))
				o.pos = o.pos.lerp(want, 0.6) if frame < 6 else want
				break
	elif frame == g.time:
		o.pos.y = minf(o.pos.y, -2.0)
		source = grab_id
		o.set_state(St.AIR_HIT)
		o.apply_hit(g.hit, self, facing, 1.0, o.pos + Vector2(0, -80))
	elif frame >= g.end:
		_to_neutral()


func _grab() -> void:
	vel.x = 0
	if grab_id != "throw":
		_command_grab()
		return
	var o := opp
	if o.state != St.THROWN:
		_to_neutral()
		return
	if frame <= THROW_TECH and (o.buf.pressed(Controls.THROW)
			or (o.buf.pressed(Controls.L) and o.buf.pressed(Controls.M))):
		o.buf.consume_attacks()
		for f: Fighter in [self, o]:
			f.set_state(St.TECH)
			f.vel = Vector2(-f.facing * 11.0, 0)
		game.emit({"type": "throw_tech", "pos": (pos + o.pos) / 2 + Vector2(0, -130)})
		return
	if frame == THROW_TECH + 1 and back_tech < 0:
		facing = -facing
		o.facing = -facing
	if frame > THROW_TECH and frame < THROW_TIME:
		var t := float(frame - THROW_TECH) / (THROW_TIME - THROW_TECH)
		var target := game.clamp_x(pos.x + facing * 78.0)
		o.pos.x = lerpf(o.pos.x, target, 0.5)
		o.pos.y = -280.0 * t * (1.0 - t * 0.85) * 0.95
	if frame == THROW_TIME:
		var h := HitData.make({"damage": data.throw_damage, "level": 4, "launch": Vector2(7.5, -11),
			"knockdown": true, "proration": 0.6, "element": data.rig.element})
		o.pos.y = -20
		source = grab_id
		o.set_state(St.AIR_HIT)
		o.apply_hit(h, self, facing, 1.0, o.pos + Vector2(0, -90))
	if frame >= THROW_TIME + 18:
		_to_neutral()


# --- Recibir golpes ----------------------------------------------------------

## Resuelve un golpe. Devuelve "hit", "block" o "armor".
func receive(hit: HitData, attacker: Fighter, dir: int, scale: float, at: Vector2, doll_side := 0) -> String:
	# dir: hacia dónde empuja el golpe. doll_side: si pega el muñeco, de qué lado está
	# Filomena; uno se cubre siempre respecto a ella.
	if state == St.ATTACK and move.parries_at(frame) and move.parries(hit.guard):
		game.emit({"type": "parry", "pos": at, "fighter": index})
		gain_meter(15.0)
		if move.riposte: zanshin = ZANSHIN
		facing = -dir
		buf.consume_attacks()
		if airborne():
			vel = Vector2(0, -6)
			air_dashes = maxi(air_dashes, 1)
			set_state(St.AIR)
		else:
			vel = Vector2.ZERO
			set_state(St.IDLE)
		return "parry"
	if would_block(hit, doll_side if doll_side != 0 else -dir, doll_side != 0):
		doll_block = doll_side != 0
		_apply_block(hit, attacker, dir, scale, at)
		return "block"
	# Placa de roca: se rompe en su lugar. Los golpes más fuertes las arrancan todas.
	if plates > 0 and combo_hits == 0 and hit.trap == 0 and not in_hitstun() and state != St.BLOCK:
		plates = 0 if hit.level >= 5 else plates - 1
		hp = maxi(1, hp - int(hit.damage * scale * 0.4))
		hitstop = hit.hitstop()
		game.emit({"type": "plate", "pos": at, "fighter": index})
		return "armor"
	if state == St.ATTACK and move.armored_at(frame) and armor_used < move.armor_max and hit.level < 5 \
			and hit.trap == 0:
		armor_used += 1
		var dmg := int(hit.damage * scale * 0.5)
		hp = maxi(1, hp - dmg)
		hitstop = hit.hitstop()
		game.emit({"type": "armor", "pos": at})
		return "armor"
	if attacker.card > 0 and hit.lucky:
		hit = hit.with_card(attacker.card)
		attacker.cash_in(at)
	if game.on("aires") and hit.trap == 0 and not hit.pull: hit = hit.lofted()
	apply_hit(hit, attacker, dir, scale, at)
	return "hit"


## Cobra la carta: Copas cura y Oros da tinta. Los otros palos ya van en el golpe.
func cash_in(at: Vector2) -> void:
	if card == 3 or card == 5: hp = mini(data.hp, hp + (90 if card == 3 else 60))
	if card == 4 or card == 5: gain_meter(35.0 if card == 4 else 25.0)
	game.emit({"type": "card", "pos": at, "fighter": index, "card": card})
	card = 0


func _apply_block(hit: HitData, attacker: Fighter, dir: int, scale: float, at: Vector2) -> void:
	var air := airborne()
	crouching = buf.held(Controls.DOWN) and not air
	set_state(St.BLOCK)
	facing = -dir
	stun = hit.blockstun() + (4 if air else 0)
	vel.x = dir * hit.push * (0.8 if not air else 0.6)
	if air:
		vel.y = minf(vel.y, -3.0)
	hitstop = hit.hitstop()
	guard_flash = 8
	var chip := int(hit.damage * hit.chip * scale * attacker.might) if not perks.has("paraguas") else 0
	hp = maxi(1, hp - chip)
	gain_meter(hit.damage * (0.05 if not perks.has("paraguas") else 0.15))
	attacker.gain_meter(hit.damage * 0.06 * hit.meter)
	game.emit({"type": "block", "pos": at, "element": hit.element, "level": hit.level})


func apply_hit(hit: HitData, attacker: Fighter, dir: int, scale: float, at: Vector2) -> void:
	var was_air := airborne() or state == St.AIR_HIT
	var was_crouch := state == St.CROUCH or (state in [St.HIT, St.BLOCK] and crouching)
	var counter := state == St.ATTACK
	if combo_hits == 0:
		counter_hit = counter
		combo_prorate = hit.proration
	combo_hits += 1
	# Escalado: cada golpe del combo hace un 9% menos, con suelo del 25%.
	var prorate := maxf(0.25, (combo_prorate if combo_hits > 1 else 1.0) * _decay(combo_hits - 1, attacker.perk("carrerilla") / 1000.0 if attacker.perks.has("carrerilla") else 0.91))
	var dmg := maxi(1, int(round(hit.damage * scale * prorate * (1.1 if counter else 1.0)
		* (2.0 if game.on("cristal") else 1.0) * (1.0 if attacker.size == 1.0 else (0.88 if attacker.size > 1.0 else 1.35))
		* (1.2 if attacker.power > 0 else 1.0) * (0.85 if attacker.doll and attacker.doll.broken() else 1.0) * _edge(attacker, counter))))
	if attacker.power > 0:
		attacker.hp = mini(attacker.data.hp, attacker.hp + int(dmg * 0.3))
	combo_damage += dmg
	burn = maxi(burn, hit.burn)
	if attacker.perks.has("fuego"): burn = maxi(burn, 120)
	if attacker.perks.has("pajita") and attacker.hp > 0: attacker.hp = mini(attacker.data.hp, attacker.hp + int(ceil(dmg * attacker.perk("pajita") / 100.0)))
	if perks.has("erizo") and attacker.hp > 1: attacker.hp = maxi(1, attacker.hp - int(dmg * perk("erizo") / 100.0))
	hp -= dmg
	if hp <= 0 and perks.has("red") and not saved:
		saved = true
		safe = 80
		hp = maxi(1, data.hp * perk("red") / 100)
		game.emit({"type": "perk", "id": "red", "fighter": index, "pos": pos + Vector2(0, -140)})
	if game.training:
		hp = maxi(hp, 1)
	hp = maxi(hp, 0)
	if not ((attacker.state == St.ATTACK and attacker.move.kind == "super")
			or (attacker.state == St.GRAB and attacker.grab_id == "super")):
		attacker.gain_meter(hit.damage * 0.11 * attacker.data.meter_gain * hit.meter)
	attacker.charge = mini(attacker.data.charge_max, attacker.charge + 24)
	gain_meter(hit.damage * 0.05)
	facing = -dir
	hitstop = hit.hitstop() + (4 if counter else 0)
	bounced = false if combo_hits == 1 else bounced
	hard_down = hit.knockdown
	var ko := hp <= 0
	var from := pos.x - attacker.pos.x
	trapped = false
	if hit.trap > 0 and not net_used and not ko:
		net_used = true
		set_state(St.AIR_HIT if was_air else St.HIT)
		trapped = true
		crouching = false
		stun = 90 if was_air else hit.trap
		vel = Vector2(0, -2.0) if was_air else Vector2.ZERO
		bounce_ground = false
		bounce_wall = false
		game.emit({"type": "trap", "pos": pos + Vector2(0, -110), "by": attacker.data.key})
	elif was_air or hit.launch != Vector2.ZERO or ko:
		var v := hit.launch if not was_air or hit.launch != Vector2.ZERO else hit.air_launch
		if ko and v == Vector2.ZERO:
			v = Vector2(8, -13)
		set_state(St.AIR_HIT)
		vel = Vector2(dir * v.x, v.y)
		if hit.pull:
			vel = Vector2(-clampf(from, -640.0, 640.0) / 26.0, -10.0)
		if pos.y >= GROUND:
			pos.y = -1.0
		# El tiempo sin recuperación mengua para que no existan infinitos.
		var decay := clampf(1.0 - combo_hits * 0.045, 0.2, 1.0)
		stun = int((hit.hitstun() + 14 + hit.untech_bonus + (8 if counter else 0)) * decay)
		bounce_ground = hit.ground_bounce and not bounced
		bounce_wall = hit.wall_bounce
		wall_pop = Vector2.ZERO if bounced else hit.wall_pop
	else:
		set_state(St.HIT)
		crouching = was_crouch
		stun = maxi(7, hit.hitstun() + hit.hit_bonus + (4 if counter else 0) - int(maxf(0, combo_hits - 6)))
		vel.x = dir * hit.push
		if hit.pull:
			# La fricción de _hit (0.84) recorre 5.25 veces la velocidad inicial.
			vel.x = -signf(from) * maxf(0.0, absf(from) - 112.0) / 5.25
	if combo_hits == 1 and counter:
		game.emit({"type": "counter", "pos": at, "fighter": attacker.index})
	game.emit({"type": "hit", "pos": at, "element": hit.element, "level": hit.level,
		"dir": dir, "damage": dmg, "fighter": index, "ko": ko, "by": attacker.source, "combo": combo_hits, "serial": attacker.state_serial})


## 0.91^n con multiplicaciones: pow() puede variar entre sistemas y rompería el online.
static func _decay(n: int, keep := 0.91) -> float:
	var out := 1.0
	for i in mini(n, 40):
		out *= keep
	return out


func gain_meter(v: float) -> void:
	meter = clampf(meter + v, 0.0, MAX_METER)


func _block() -> void:
	if airborne():
		_fall(data.gravity)
	else:
		vel.x *= 0.84
		vel.y = 0
		crouching = buf.held(Controls.DOWN)
	if frame >= stun:
		throw_protect = 5
		_to_neutral()


func _hit() -> void:
	vel.x *= 0.84
	if frame >= stun:
		throw_protect = 5
		clear_combo()
		_to_neutral()


func _air_hit() -> void:
	_fall(0.92 + minf(combo_hits * 0.035, 0.5))
	vel.x *= 0.99
	if bounce_wall and absf(pos.x) >= Match.WALL - 42.0:
		bounce_wall = false
		vel = Vector2(-signf(pos.x) * 5.0, -13.0)
		stun = maxi(stun, frame + 26)
		if wall_pop != Vector2.ZERO:
			vel = Vector2(-signf(pos.x) * wall_pop.x, wall_pop.y)
			stun = maxi(stun, frame + 46)
			bounced = true
		game.emit({"type": "slam", "pos": pos + Vector2(0, -90), "wall": true})
	if hp > 0 and frame >= stun and not hard_down and pos.y < -30.0:
		var pressing := false
		for b in [Controls.L, Controls.M, Controls.H, Controls.U, Controls.DASH]:
			pressing = pressing or buf.held(b)
		if pressing:
			back_tech = buf.rel_x(facing) * facing
			buf.consume_attacks()
			clear_combo()
			set_state(St.TECH)
			vel = Vector2(back_tech * 7.0, -11.0)
			air_jumps = 1
			air_dashes = 1
			game.emit({"type": "tech", "pos": pos + Vector2(0, -100)})


func _down() -> void:
	vel.x *= 0.8
	if frame == 1:
		clear_combo()
	if frame >= (26 if hard_down else 18):
		hard_down = false
		face_opponent()
		set_state(St.WAKEUP)


func _tech() -> void:
	if airborne():
		_fall(data.gravity * 0.9)
		if frame >= 14:
			set_state(St.AIR)
	else:
		vel.x *= 0.88
		if frame >= 16:
			_to_neutral()


func _ko() -> void:
	vel.x *= 0.85
	if airborne():
		_fall(data.gravity)
