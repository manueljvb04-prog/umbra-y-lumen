class_name Training
extends RefCounted
## Modo entrenamiento: qué hace el rival, grabaciones y datos medidos.
## Solo produce entradas y lee el combate; las reglas no saben que existe.

const OPTIONS := [
	["stance", "POSTURA", ["DE PIE", "AGACHADO", "SALTANDO", "CPU"]],
	["guard", "BLOQUEO", ["NUNCA", "TODO", "TRAS EL PRIMER GOLPE", "AL AZAR"]],
	["react", "AL RECUPERARSE", ["NADA", "GOLPE LIGERO", "ANTIAÉREO (623)", "AGARRE", "ÚNICO", "SALTO"]],
	["tech", "RECUPERACIÓN AÉREA", ["NO", "EN EL SITIO", "HACIA ATRÁS", "HACIA DELANTE"]],
	["escape", "ESCAPA DE AGARRES", ["NO", "SÍ"]],
	["ink", "TINTA", ["SE RECUPERA", "SIEMPRE LLENA"]],
	["boxes", "CAJAS DE GOLPE", ["NO", "SÍ"]],
	["meter", "BARRA DE FRAMES", ["NO", "SÍ"]],
	["inputs", "ENTRADAS EN PANTALLA", ["NO", "SÍ"]],
]
## Las grabaciones tienen su propia pantalla.
const TAPE_OPTIONS := [
	["when", "CUÁNDO SALEN", ["EN BUCLE", "AL LEVANTARSE", "TRAS BLOQUEAR", "AL LEVANTARSE Y AL BLOQUEAR"]],
	["start", "EMPIEZA A GRABAR", ["CON EL PRIMER BOTÓN", "AL MOMENTO"]],
]
const SLOTS := 4
const DEFAULTS := {"when": 0, "start": 0, "stance": 0, "guard": 0, "react": 0, "tech": 1, "escape": 0, "ink": 0, "boxes": 0, "meter": 1, "inputs": 1}
const CPU := 3
const FWD := 1 << 16
const BACK := 1 << 17
const MAX_TAPE := 900            # 15 segundos de grabación
const BUTTONS := 0x7F            # los golpes, sin las direcciones
const CELLS := 72

enum Tape { OFF, RECORD, PLAY }
## Colores de la barra de frames
enum Cell { FREE, STARTUP, ACTIVE, RECOVERY, HIT, BLOCK, DOWN, MOVE }

var opts := DEFAULTS.duplicate()
var trial: Trial                # reto en marcha, si lo hay
var ensayo: Ensayo              # lección del tutorial, si la hay
var frozen := false              # pausa frame a frame
var spot := 0                    # -1 esquina izquierda, 0 centro, 1 derecha
var rival := ""                  # de quién son las grabaciones cargadas
var slots: Array = _blank()      # entradas grabadas, relativas a hacia dónde mira
var on := [false, false, false, false]   # huecos que entran al reproducir
var slot := 0                    # hueco en el que se graba
var tape: Array[int]:            # lo que hay en ese hueco
	get: return slots[slot]
var tape_mode: int = Tape.OFF
var waiting := false             # grabando, pero aún no se ha pulsado nada
var playing := -1                # hueco que está sonando
var tape_at := 0
var note := 0                    # frames que le quedan al aviso
var note_text := ""

# Datos en pantalla
var history: Array = []          # [bits, frames]
var cells: Array = []            # [mío, rival]
var quiet := 99
var last_move := ""
var last_damage := 0
var best_damage := 0
var best_hits := 0

var _guard_serial := -1
var _guard_yes := true
var _since_hit := 999
var _queue: Array = []
var _reacted := -1
var _next := -1                  # hueco que saldrá la próxima vez
var _rest := 0                   # respiro entre dos grabaciones al azar
var _from := -1                  # estado del rival cuando empezó a sonar
var _teched := false


func _init() -> void:
	for k: String in DEFAULTS:
		opts[k] = int(Prefs.read("entrenamiento", k, DEFAULTS[k]))


## Condiciones fijas para los retos: rival quieto que se recupera en cuanto puede.
static func school() -> Training:
	var t := Training.new()
	t.opts = DEFAULTS.duplicate()
	t.opts.meter = 0
	return t


func change(key: String, step: int) -> void:
	for o: Array in OPTIONS + TAPE_OPTIONS:
		if o[0] == key:
			opts[key] = posmod(opts[key] + step, o[2].size())
			Prefs.write("entrenamiento", key, opts[key])


## Se llama al empezar o reiniciar: borra lo medido, no las opciones.
func clear() -> void:
	history.clear()
	cells.clear()
	quiet = 99
	last_move = ""
	last_damage = 0
	best_damage = 0
	best_hits = 0
	_queue.clear()
	_since_hit = 999
	if tape_mode == Tape.RECORD: _stop_record()
	_rewind()


func place(game: Match) -> void:
	if ensayo:
		ensayo.setup(game)
		return
	if trial:
		trial.setup(game)
		return
	if spot == 0:
		return
	game.fighters[1].pos.x = spot * 920.0
	game.fighters[0].pos.x = spot * 700.0
	for f in game.fighters:
		f.face_opponent()


# --- Entradas ----------------------------------------------------------------

static func to_abs(rel: int, facing: int) -> int:
	var bits := rel & 0xFFFF
	if rel & FWD: bits |= Controls.RIGHT if facing > 0 else Controls.LEFT
	if rel & BACK: bits |= Controls.LEFT if facing > 0 else Controls.RIGHT
	return Controls.clean(bits)


static func to_rel(bits: int, facing: int) -> int:
	var out := bits & ~(Controls.LEFT | Controls.RIGHT)
	if bits & Controls.RIGHT: out |= FWD if facing > 0 else BACK
	if bits & Controls.LEFT: out |= BACK if facing > 0 else FWD
	return out


## Reparte las entradas de este frame. "cpu" se llama solo si hace falta.
func inputs(game: Match, mine: int, cpu: Callable) -> Array:
	var d := game.fighters[1]
	if ensayo:
		return [mine, to_abs(ensayo.dummy(game, self), d.facing)]
	if trial and trial.demo_on:
		return [trial.demo_bits(), to_abs(_dummy(game, d), d.facing)]
	match tape_mode:
		Tape.RECORD:
			# Al grabar manejo yo al rival y mi luchador se queda quieto.
			if waiting:
				if mine == 0: return [0, 0]
				_begin()
			tape.append(to_rel(mine, d.facing))
			if tape.size() >= MAX_TAPE: _stop_record()
			return [0, mine]
		Tape.PLAY:
			var rel := _playback(d)
			if rel >= 0: return [mine, to_abs(rel, d.facing)]
	if opts.stance == CPU:
		return [mine, cpu.call()]
	return [mine, to_abs(_dummy(game, d), d.facing)]


func toggle_record() -> void:
	if tape_mode == Tape.RECORD: _stop_record()
	else:
		tape_mode = Tape.RECORD
		waiting = true
		note = 0
		if opts.start == 1: _begin()


func toggle_play() -> void:
	if tape_mode == Tape.RECORD: _stop_record()
	if tape_mode == Tape.PLAY: tape_mode = Tape.OFF
	elif not pool().is_empty(): tape_mode = Tape.PLAY
	elif slots.all(func(t: Array) -> bool: return t.is_empty()): tell("Aún no hay nada grabado: pulsa %s para grabar" % Controls.lab_label(Controls.TAPE))
	else: tell("Ningún hueco activado: actívalos en Esc > Grabaciones")
	_rewind()


func tell(text: String) -> void:
	note = 130
	note_text = text


# --- Huecos ------------------------------------------------------------------

static func _blank() -> Array:
	var out: Array = []
	for i in SLOTS:
		var t: Array[int] = []
		out.append(t)
	return out


## Carga las grabaciones de ese rival. Cada personaje tiene las suyas.
func load_slots(key: String) -> void:
	if key == rival: return
	if tape_mode == Tape.RECORD: _stop_record()
	rival = key
	slots = _blank()
	on = [false, false, false, false]
	slot = 0
	waiting = false
	_rewind()
	var saved: Variant = Prefs.read("grabaciones", key, {})
	if saved is Dictionary and saved.has("t"):
		for i in mini(SLOTS, saved.t.size()):
			var runs: Array = saved.t[i]
			for k in range(0, runs.size() - 1, 2):
				for n in mini(int(runs[k + 1]), MAX_TAPE - slots[i].size()): slots[i].append(int(runs[k]))
			on[i] = bool(saved.on[i]) and not slots[i].is_empty()
	if tape_mode != Tape.OFF and pool().is_empty(): tape_mode = Tape.OFF


## Se guardan por tramos: [entrada, frames, entrada, frames…]
func save_slots() -> void:
	if rival == "": return
	var out: Array = []
	for t: Array in slots:
		var runs: Array = []
		for bits: int in t:
			if not runs.is_empty() and runs[-2] == bits: runs[-1] += 1
			else: runs.append_array([bits, 1])
		out.append(runs)
	Prefs.write("grabaciones", rival, {"t": out, "on": on.duplicate()})


func step_slot(by: int) -> void:
	slot = posmod(slot + by, SLOTS)
	tell("Grabas en el hueco %d%s" % [slot + 1, "" if tape.is_empty() else ": ya tiene algo, y se cambiará"])


func toggle_slot(i: int) -> void:
	if slots[i].is_empty(): return
	on[i] = not on[i]
	_rewind()
	save_slots()


func erase_slot(i: int) -> void:
	slots[i].clear()
	on[i] = false
	_rewind()
	save_slots()


## Huecos que pueden salir al reproducir.
func pool() -> Array:
	return range(SLOTS).filter(func(i: int) -> bool: return on[i] and not slots[i].is_empty())


func _begin() -> void:
	waiting = false
	tape.clear()


func _stop_record() -> void:
	tape_mode = Tape.OFF
	# Sin haber pulsado nada, lo que hubiera en el hueco se queda como estaba
	if waiting:
		waiting = false
		return
	on[slot] = not tape.is_empty()
	save_slots()


func _rewind() -> void:
	playing = -1
	tape_at = 0
	_next = -1
	_rest = 0
	_teched = false


## Entrada grabada que toca en este frame, o -1 si el rival va por libre.
func _playback(d: Fighter) -> int:
	var all := pool()
	if all.is_empty():
		tape_mode = Tape.OFF
		return -1
	if playing >= 0 and not playing in all: _rewind()
	if opts.when > 0:
		# Si le interrumpen, la próxima respuesta empieza de cero
		if playing >= 0 and d.state_serial != _from and d.state in [Fighter.St.BLOCK, Fighter.St.HIT, Fighter.St.AIR_HIT, Fighter.St.THROWN, Fighter.St.DOWN, Fighter.St.KO]: _rewind()
		if playing < 0: _answer(d, all)
	elif _rest > 0: _rest -= 1
	elif playing < 0: playing = all[randi() % all.size()]
	if playing < 0: return -1
	var bits: int = slots[playing][tape_at]
	tape_at += 1
	if tape_at >= slots[playing].size():
		tape_at = 0
		if opts.when > 0 or all.size() > 1:
			_rewind()
			# Al azar y en bucle, un respiro distinto cada vez: si no, se vería venir
			if opts.when == 0: _rest = randi_range(12, 50)
	return bits


## ¿Toca responder con lo grabado? Empieza lo justo antes para que el primer golpe salga en
## cuanto el rival pueda moverse.
func _answer(d: Fighter, all: Array) -> void:
	if d.state == Fighter.St.TECH:
		_teched = true
		return
	if d.hitstop > 0: return
	if not _next in all: _next = all[randi() % all.size()]
	var wakes: bool = opts.when in [1, 3]
	var left := 99
	if d.airborne():
		if d.state != Fighter.St.AIR: _teched = false
		# Cayendo tras recuperarse: el movimiento se hace en el aire y el golpe sale al pisar
		elif _teched and wakes and not _jumps(slots[_next]): left = _to_floor(d) + 3
		if left > _lead(slots[_next]): return
	match d.state:
		Fighter.St.WAKEUP:
			if wakes: left = 16 - d.frame
		Fighter.St.BLOCK:
			if opts.when in [2, 3]: left = d.stun - d.frame
			if _pinned(d.opp, left): return
		Fighter.St.AIR: _teched = false
		Fighter.St.IDLE, Fighter.St.WALK, Fighter.St.CROUCH, Fighter.St.LAND:
			# Se recuperó en el aire: cuenta como levantarse
			if _teched and wakes: left = 0
			_teched = false
	if left > _lead(slots[_next]) or _reacted == d.state_serial: return
	_reacted = d.state_serial
	_from = d.state_serial
	playing = _next
	tape_at = 0


## Frames de movimiento que hay antes del primer golpe (un 236 o un 623, no un paseo).
static func _lead(t: Array) -> int:
	for i in mini(15, t.size()):
		if t[i] & BUTTONS: return i + 1
	return 1


## Frames que le faltan para tocar el suelo.
static func _to_floor(d: Fighter) -> int:
	var y := d.pos.y
	var v := d.vel.y
	for n in 60:
		v = minf(v + d.data.gravity, 22.0)
		y += v
		if y >= Fighter.GROUND: return n + 1
	return 60


## Si antes del primer golpe hay un salto, no se puede adelantar en el aire: saltaría otra vez.
static func _jumps(t: Array) -> bool:
	for i in mini(_lead(t), t.size()):
		if t[i] & Controls.UP: return true
	return false


## El siguiente golpe llega antes de que pueda moverse: no hay hueco, hay que seguir cubriéndose.
static func _pinned(o: Fighter, left: int) -> bool:
	if o.state != Fighter.St.ATTACK: return false
	for i in o.move.hits.size():
		var h: HitData = o.move.hits[i]
		if not o.hits_done.has(i) and h.to >= o.frame: return h.from - o.frame < left
	return false


func _dummy(game: Match, f: Fighter) -> int:
	var o := f.opp
	if f.state == Fighter.St.THROWN and opts.escape == 1 and o.grab_id == "throw" and o.frame == 5:
		return Controls.THROW
	if f.state == Fighter.St.AIR_HIT:
		_queue.clear()
		# Se recupera en cuanto las reglas lo permiten: delata los combos falsos.
		if opts.tech == 0 or f.frame < f.stun - 1:
			return 0
		return Controls.L | [0, 0, BACK, FWD][opts.tech]
	if not _queue.is_empty():
		var q: Array = _queue[0]
		q[1] -= 1
		if q[1] <= 0:
			_queue.pop_front()
		return q[0]
	var answers: bool = tape_mode == Tape.PLAY and opts.when > 0
	if opts.react > 0 and not answers and _reacted != f.state_serial and f.hitstop == 0:
		var left := 99
		match f.state:
			Fighter.St.BLOCK, Fighter.St.HIT: left = f.stun - f.frame
			Fighter.St.WAKEUP: left = 16 - f.frame
		# El especial necesita 6 frames de movimiento; los botones, el buffer.
		if left <= (7 if opts.react == 2 else 2) and not _threat(game, f):
			_reacted = f.state_serial
			_queue = _reaction()
	var out := _guard(game, f)
	if out != 0:
		return out
	match opts.stance:
		1: return Controls.DOWN
		2: return Controls.UP
	return 0


func _reaction() -> Array:
	match opts.react:
		1: return [[Controls.L, 3]]
		2: return [[FWD, 2], [Controls.DOWN, 2], [Controls.DOWN | FWD, 2], [Controls.DOWN | FWD | Controls.M, 3]]
		3: return [[Controls.THROW, 3]]
		4: return [[Controls.U, 3]]
		5: return [[Controls.UP, 5]]
	return []


## Un ataque que todavía puede golpear.
func _threat(game: Match, f: Fighter) -> bool:
	var o := f.opp
	if o.state == Fighter.St.ATTACK and not o.move.hits.is_empty() and o.frame <= o.move.hits[-1].to \
			and not o.hits_done.has(o.move.hits.size() - 1):
		return true
	# Un proyectil a punto de salir también cuenta: a quemarropa golpea al nacer.
	if o.state == Fighter.St.ATTACK and o.frame <= int(o.move.projectile.get("frame", -1)):
		return true
	for p in game.projectiles:
		if p.owner == o and p.dying == 0:
			return true
	return false


func _guard(game: Match, f: Fighter) -> int:
	var o := f.opp
	var threat := _threat(game, f)
	if not threat and f.state != Fighter.St.BLOCK:
		return 0
	if _guard_serial != o.state_serial and threat:
		_guard_serial = o.state_serial
		_guard_yes = randf() < 0.5
	var yes := false
	var guard: int = opts.guard
	# Para responder tras bloquear, algo tiene que bloquear
	if guard == 0 and tape_mode == Tape.PLAY: guard = [0, 0, 1, 3][opts.when]
	match guard:
		1: yes = true
		2: yes = _since_hit < 90
		3: yes = _guard_yes
	if not yes and f.state != Fighter.St.BLOCK:
		return 0
	var low := not o.airborne()
	if o.move:
		var i := maxi(0, o.move.hit_index(o.frame))
		if not o.move.hits.is_empty() and o.move.hits[i].guard == "high":
			low = false
	return BACK | (Controls.DOWN if low else 0)


# --- Mediciones --------------------------------------------------------------

func after_tick(game: Match) -> void:
	var me := game.fighters[0]
	var o := game.fighters[1]
	if opts.ink == 1:
		me.meter = Fighter.MAX_METER
		o.meter = Fighter.MAX_METER
	_since_hit = 0 if o.in_hitstun() else _since_hit + 1
	if me.move:
		last_move = me.move.id
	elif me.state == Fighter.St.GRAB:
		last_move = me.grab_id
	if o.combo_damage > best_damage:
		best_damage = o.combo_damage
		best_hits = o.combo_hits
	var now := me.buf.now()
	if history.is_empty() or history[0][0] != now:
		history.push_front([now, 1])
		if history.size() > 14:
			history.pop_back()
	else:
		history[0][1] = mini(history[0][1] + 1, 99)
	# En el hitstop de los dos no pasa el tiempo; el del proyectil sí cuenta.
	if game.freeze > 0 or (me.hitstop > 0 and o.hitstop > 0):
		return
	var pair := [_cell(me), _cell(o)]
	if pair[0] == Cell.FREE and pair[1] == Cell.FREE:
		quiet += 1
		if quiet > 20 or cells.is_empty():
			return
	else:
		if quiet > 20:
			cells.clear()
		quiet = 0
	cells.append(pair)
	if cells.size() > CELLS:
		cells.pop_front()


func on_hit(e: Dictionary) -> void:
	if e.type == "hit" and e.fighter == 1:
		last_damage = e.damage


static func _cell(f: Fighter) -> int:
	match f.state:
		Fighter.St.IDLE, Fighter.St.WALK, Fighter.St.CROUCH, Fighter.St.RUN, Fighter.St.SKID, Fighter.St.AIR:
			return Cell.FREE
		Fighter.St.ATTACK:
			var m := f.move
			if m.hit_index(f.frame) >= 0:
				return Cell.ACTIVE
			var first: int = m.hits[0].from if not m.hits.is_empty() else m.startup
			if f.frame < first:
				return Cell.STARTUP
			if m.hits.is_empty() and f.frame < m.startup + m.active:
				return Cell.ACTIVE
			return Cell.RECOVERY
		Fighter.St.HIT, Fighter.St.AIR_HIT, Fighter.St.THROWN, Fighter.St.KO:
			return Cell.HIT
		Fighter.St.BLOCK:
			return Cell.BLOCK
		Fighter.St.DOWN, Fighter.St.WAKEUP:
			return Cell.DOWN
	return Cell.MOVE
