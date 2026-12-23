class_name Move
extends RefCounted
## Datos de un movimiento. "startup" es el primer frame activo (convención FG).

var id := ""
var title := ""
var kind := "normal"             # normal | special | super | throw | unique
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
var armor_max := 99              # golpes que aguanta la armadura
var parry: Array = []            # [desde, hasta]: desvía golpes y proyectiles
var free_cancel: Array = []      # [desde, hasta]: cancelable en cualquier cosa sin conectar
var from_normals := false        # un Único que se puede encadenar tras un normal
var phase: Array = []            # [desde, hasta]: atraviesa al rival
var steer := false               # manteniendo atrás, el movimiento va hacia atrás
var charge := 0                  # cargas de velocidad que gasta (Voltia)
var rush := false                # cancela cualquier golpe conectado o en recuperación
var hold := {}                   # {at, levels}: mantener el botón carga el golpe; al soltar pasa a "id+" o "id++"
var tip := {}                    # Kime: {from, hit}: a partir de esa distancia el golpe mejora
var tip_hits: Array = []         # las mismas ventanas de golpe, ya mejoradas
var dodge := false               # esquivar algo con su invencibilidad da Kime
var parry_guard: Array = []      # alturas que desvía (mid, low, high, none); vacío = todas
var riposte := false             # desviar algo con su parry da Kime
var pierce: Array = []           # [desde, hasta]: los proyectiles no le dan
var wire := {}                   # tirón de hilos: {from, to, band, hit}, golpea entre Filomena y su muñeco
var through := {}                # proyectil en que se convierte su llamarada al cruzar el aro
var swing := {}                  # trapecio: {from, to, reach, low, rise}
var landing_shot := {}           # proyectil que suelta al caer al suelo
var rebound := Vector2.ZERO      # al conectar, sale rebotada en el aire
var effect := {}                 # {frame, type}: efecto propio sobre el luchador
var grab := {}                   # agarre de comando: range, air, time, end, path, hit, fx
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
		elif k == "grab":
			m.grab = d.grab.duplicate()
			m.grab.hit = HitData.make(d.grab.hit)
		elif k == "wire":
			m.wire = d.wire.duplicate()
			m.wire.hit = HitData.make(d.wire.hit)
		else:
			assert(k in m, "Move sin campo: " + k)
			m.set(k, d[k])
	if not m.tip.is_empty():
		var better: Dictionary = d.hit.duplicate()
		better.merge({"from": d.startup, "to": d.startup + d.active - 1})
		better.merge(d.tip.hit, true)
		m.tip_hits = [HitData.make(better)]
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


func _within(r: Array, f: int) -> bool:
	return not r.is_empty() and f >= r[0] and f <= r[1]


func parries_at(f: int) -> bool: return _within(parry, f)
func parries(guard: String) -> bool: return parry_guard.is_empty() or guard in parry_guard
func phases_at(f: int) -> bool: return _within(phase, f)
func free_at(f: int) -> bool: return _within(free_cancel, f)


func pierces_at(f: int) -> bool: return _within(pierce, f)


func armored_at(f: int) -> bool:
	return not armor.is_empty() and f >= armor[0] and f <= armor[1]
