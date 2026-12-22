class_name Move
extends RefCounted
## Datos de un movimiento. "startup" es el primer frame activo (convención FG).

var id := ""
var title := ""
var kind := "normal"             # normal | special | super | throw
var anim := ""
var startup := 5
var active := 3
var recovery := 10
var air := false
var hits: Array = []
var gatling: Array = []          # normales a los que encadena al conectar
var special_cancel := false
var super_cancel := false
var jump_cancel := false
var motion := {}                 # frame -> Vector2: fija la velocidad
var float_until := 0             # sin gravedad hasta ese frame
var friction := 0.82
var invuln: Array = []           # [desde, hasta, "all" | "air"]
var armor: Array = []            # [desde, hasta]
var projectile := {}             # {frame, type, offset, ...}
var landing := 4
var cost := 0
var flash := 0                   # frame del destello de super (0 = no)
var stop_on_contact := false     # frena el avance al conectar
var sound := "slash"


static func make(id_: String, d: Dictionary) -> Move:
	var m := Move.new()
	m.id = id_
	m.anim = id_
	for k: String in d:
		if k == "hit":
			var one: Dictionary = d.hit.duplicate()
			one.merge({"from": d.startup, "to": d.startup + d.active - 1})
			m.hits = [HitData.make(one)]
		elif k == "hits":
			for h: Dictionary in d.hits:
				m.hits.append(HitData.make(h))
		else:
			assert(k in m, "Move sin campo: " + k)
			m.set(k, d[k])
	return m


func total() -> int:
	return startup - 1 + active + recovery


## Índice del golpe activo en ese frame o -1.
func hit_index(f: int) -> int:
	for i in hits.size():
		if f >= hits[i].from and f <= hits[i].to:
			return i
	return -1


func invuln_at(f: int, against_air: bool) -> bool:
	if invuln.is_empty() or f < invuln[0] or f > invuln[1]:
		return false
	return invuln[2] == "all" or against_air


func armored_at(f: int) -> bool:
	return not armor.is_empty() and f >= armor[0] and f <= armor[1]
