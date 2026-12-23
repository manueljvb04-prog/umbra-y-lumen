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
const DEFAULTS := {"stance": 0, "guard": 0, "react": 0, "tech": 1, "escape": 0, "ink": 0, "boxes": 0, "meter": 1, "inputs": 1}
const CPU := 3
const FWD := 1 << 16
const BACK := 1 << 17
const MAX_TAPE := 900            # 15 segundos de grabación
const CELLS := 72

enum Tape { OFF, RECORD, PLAY }
## Colores de la barra de frames
enum Cell { FREE, STARTUP, ACTIVE, RECOVERY, HIT, BLOCK, DOWN, MOVE }

var opts := DEFAULTS.duplicate()
var trial: Trial                # reto en marcha, si lo hay
var ensayo: Ensayo              # lección del tutorial, si la hay
var frozen := false              # pausa frame a frame
var spot := 0                    # -1 esquina izquierda, 0 centro, 1 derecha
var tape: Array[int] = []        # entradas grabadas, relativas a hacia dónde mira
var tape_mode: int = Tape.OFF
var tape_at := 0
var note := 0                    # frames que queda el aviso de que no hay nada grabado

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
	for o: Array in OPTIONS:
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
	if tape_mode == Tape.RECORD:
		tape_mode = Tape.OFF
	tape_at = 0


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
			tape.append(to_rel(mine, d.facing))
			if tape.size() >= MAX_TAPE:
				tape_mode = Tape.OFF
			return [0, mine]
		Tape.PLAY:
			if tape.is_empty():
				tape_mode = Tape.OFF
			else:
				var rel := tape[tape_at]
				tape_at = (tape_at + 1) % tape.size()
				return [mine, to_abs(rel, d.facing)]
	if opts.stance == CPU:
		return [mine, cpu.call()]
	return [mine, to_abs(_dummy(game, d), d.facing)]


func toggle_record() -> void:
	if tape_mode == Tape.RECORD:
		tape_mode = Tape.OFF
	else:
		tape.clear()
		tape_mode = Tape.RECORD


func toggle_play() -> void:
	if tape.is_empty(): note = 130
	tape_mode = Tape.OFF if tape_mode == Tape.PLAY or tape.is_empty() else Tape.PLAY
	tape_at = 0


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
	if opts.react > 0 and _reacted != f.state_serial and f.hitstop == 0:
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
	match opts.guard:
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
