class_name Doll
extends RefCounted
## Don Astilla: el segundo cuerpo de Filomena. Tiene sitio, aguante y golpes propios, y
## obedece a los botones de su dueña cuando ella mantiene pulsado el Único.
## Igual que Fighter: sin dibujo, sin azar y sin reloj.

enum St { IDLE, WALK, ATTACK, RETURN, HURT, LIMP, BROKEN }

const LEASH := 620.0             # lo que dan de sí los hilos
const HEEL := 60.0               # a esta distancia la acompaña
const REPAIR := 420              # frames que pasa roto
const REST := 8                  # respiro entre dos órdenes
const TAP := 14                  # soltar el Único antes de esto es un toque

var owner: Fighter
var data: CharacterData
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var facing := 1
var state: int = St.IDLE
var frame := 0
var serial := 0
var hitstop := 0
var hp := 100
var planted := false             # se queda donde está en vez de seguirla
var move: Move
var hits_done := {}
var rest := 0
var guard := 0                   # respiro tras recibir un golpe
var held := 0                    # frames que lleva el Único pulsado
var used := false                # esa pulsación ya ha dado una orden
var steer := 0


func _init(f: Fighter) -> void:
	owner = f
	data = f.data.doll


func reset() -> void:
	facing = owner.facing
	pos = Vector2(owner.pos.x - facing * HEEL, 0)
	vel = Vector2.ZERO
	hp = data.hp
	planted = false
	hitstop = 0
	rest = 0
	guard = 0
	held = 0
	used = false
	steer = 0
	hits_done = {}
	_enter(St.IDLE)


func _enter(s: int) -> void:
	state = s
	frame = 0
	serial += 1
	if s != St.ATTACK:
		move = null


# --- Consultas ---------------------------------------------------------------

func broken() -> bool:
	return state == St.BROKEN


## Puede cumplir una orden ahora mismo.
func ready() -> bool:
	return state in [St.IDLE, St.WALK, St.RETURN] and rest == 0 and pos.y > -0.01


## Se le puede golpear.
func solid() -> bool:
	return guard == 0 and not state in [St.BROKEN, St.LIMP]


## Ella tiene las riendas: las direcciones son para él.
func reined() -> bool:
	return held > 6 and not broken()


func world_rect(r: Rect2) -> Rect2:
	var x := pos.x + (r.position.x if facing > 0 else -r.position.x - r.size.x)
	return Rect2(x, pos.y + r.position.y, r.size.x, r.size.y)


func hurtbox() -> Rect2:
	return world_rect(Rect2(-32, -138, 64, 138))


func hitboxes() -> Array:
	var out: Array = []
	if state == St.ATTACK and hitstop == 0:
		var i := move.hit_index(frame)
		if i >= 0 and not hits_done.has(i):
			for b: Rect2 in move.hits[i].boxes:
				out.append(world_rect(b))
	return out


# --- Avance ------------------------------------------------------------------

func tick() -> void:
	_orders()
	if hitstop > 0:
		hitstop -= 1
		return
	frame += 1
	rest = maxi(0, rest - 1)
	guard = maxi(0, guard - 1)
	var fallen := owner.in_hitstun() or owner.state in [Fighter.St.DOWN, Fighter.St.KO]
	if state == St.BROKEN:
		vel.x *= 0.9
		if frame >= REPAIR and not fallen:
			reset()
			owner.game.emit({"type": "doll", "what": "mend", "pos": pos, "fighter": owner.index})
		return
	if fallen and not state in [St.LIMP, St.HURT]:
		_enter(St.LIMP)              # sin manos que tiren de los hilos, se desploma
	match state:
		St.LIMP:
			vel.x *= 0.8
			if not fallen: _enter(St.IDLE)
		St.HURT:
			vel.x *= 0.92
			if frame >= 26 and pos.y > -0.01: _enter(St.IDLE)
		St.ATTACK: _attack()
		St.RETURN: _return()
		_: _stand()
	if pos.y < -0.01 or vel.y < 0.0:
		vel.y = minf(vel.y + 1.05, 22.0)
	pos += vel
	if pos.y >= 0.0:
		pos.y = 0.0
		vel.y = maxf(vel.y, 0.0) * 0.0
	pos.x = owner.game.clamp_x(clampf(pos.x, owner.pos.x - LEASH, owner.pos.x + LEASH))
	# A su lado, ella lo va remendando
	if hp < data.hp and frame % 6 == 0 and state == St.IDLE and absf(pos.x - owner.pos.x) < 110.0:
		hp += 1


func _orders() -> void:
	var b := owner.buf
	steer = 0
	if owner.game.locked or owner.in_hitstun() or owner.state in [Fighter.St.DOWN, Fighter.St.KO, Fighter.St.BLOCK, Fighter.St.THROWN]:
		held = 0
		used = true
		return
	for q: Array in [[Controls.H, "H"], [Controls.M, "M"], [Controls.L, "L"]]:
		if b.pressed(q[0]) and b.press_bits[q[0]] & Controls.U:
			used = true
			if ready():
				start(q[1])
				for k: int in [Controls.L, Controls.M, Controls.H]: b.consume(k)
				break
	if b.held(Controls.U):
		held += 1
		used = used or b.held(Controls.THROW)
		if reined():
			steer = int(b.held(Controls.RIGHT)) - int(b.held(Controls.LEFT))
			if steer != 0:
				used = true
				planted = true
		return
	if held > 0 and held <= TAP and not used and not broken():
		planted = not planted
		if not planted and state in [St.IDLE, St.WALK] and absf(pos.x - owner.pos.x) > 130.0:
			_enter(St.RETURN)
			vel.y = -7.0
		owner.game.emit({"type": "doll", "what": "stay" if planted else "come", "pos": pos, "fighter": owner.index})
	held = 0
	used = false


func start(id: String) -> void:
	var o := owner.opp
	if absf(o.pos.x - pos.x) > 2.0:
		facing = 1 if o.pos.x > pos.x else -1
	_enter(St.ATTACK)
	move = data.moves[id]
	hits_done = {}
	owner.game.emit({"type": "doll", "what": "move", "id": id, "pos": pos, "fighter": owner.index})


## Filomena lo lanza a escena: se queda allí donde acabe.
func send(id: String) -> void:
	if state in [St.IDLE, St.WALK, St.RETURN] or (state == St.ATTACK and frame > move.startup + move.active):
		planted = true
		start(id)


func _attack() -> void:
	if move.motion.has(frame):
		var v: Vector2 = move.motion[frame]
		vel = Vector2(v.x * facing, v.y)
	elif pos.y > -0.01:
		vel.x *= move.friction
	if frame >= move.total() and pos.y > -0.01:
		rest = REST
		_enter(St.IDLE)


func _return() -> void:
	var goal := owner.pos.x - owner.facing * HEEL
	facing = 1 if goal > pos.x else -1
	vel.x = clampf(goal - pos.x, -18.0, 18.0)
	if absf(goal - pos.x) < 20.0 or frame > 70:
		_enter(St.IDLE)


func _stand() -> void:
	var o := owner.opp
	if planted:
		if steer != 0:
			vel.x = steer * data.walk_f
		else:
			vel.x *= 0.5
	else:
		var gap := owner.pos.x - owner.facing * HEEL - pos.x
		vel.x = clampf(gap * 0.35, -15.0, 15.0) if absf(gap) > 6.0 else 0.0
	if absf(o.pos.x - pos.x) > 2.0:
		facing = 1 if o.pos.x > pos.x else -1
	var want: int = St.WALK if absf(vel.x) > 1.2 else St.IDLE
	if want != state:
		_enter(want)


func hurt(dmg: int, dir: int, stop: int) -> void:
	hp -= dmg
	guard = 14
	hitstop = stop
	facing = -dir
	if hp <= 0:
		hp = 0
		planted = false
		_enter(St.BROKEN)
		vel = Vector2(dir * 5.0, 0)
		pos.y = 0.0
	else:
		_enter(St.HURT)
		vel = Vector2(dir * 8.0, -8.0)
	owner.game.emit({"type": "doll", "what": "break" if hp == 0 else "hurt", "pos": pos + Vector2(0, -70), "dir": dir, "fighter": owner.index})
