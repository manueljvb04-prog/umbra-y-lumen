class_name HitData
extends RefCounted
## Una ventana de golpe dentro de un movimiento.

## Nivel de ataque -> [hitstun, blockstun, hitstop]
const LEVELS := [[12, 10, 7], [14, 12, 8], [17, 14, 9], [20, 17, 11], [23, 19, 12], [27, 21, 14]]

var from := 1
var to := 1
var boxes: Array = []            # Rect2 en espacio local, mirando a la derecha
var damage := 30
var level := 0
var guard := "mid"               # mid | low | high | none (no se puede bloquear)
var push := 9.0                  # retroceso horizontal en suelo
var launch := Vector2.ZERO       # si no es cero, levanta al rival
var air_launch := Vector2(4, -10)  # velocidad al golpear a un rival en el aire
var untech_bonus := 0
var hit_bonus := 0               # hitstun de más en suelo; no cambia nada si lo bloquean
var knockdown := false           # derribo sin recuperación aérea
var ground_bounce := false
var wall_bounce := false
var wall_pop := Vector2.ZERO    # rebote en pared propio, más alto; una vez por combo (cero = el normal)
var trap := 0                    # frames atrapado en la red (una vez por combo)
var pull := false                # arrastra al rival hacia el atacante
var proration := 1.0             # penalización si inicia el combo
var chip := 0.0
var burn := 0                    # frames que deja ardiendo a quien lo recibe
var meter := 1.0               # multiplica la tinta que gana quien golpea
var element := "steel"           # steel | light | dark | water | volt | earth | soul | fire | petal | thread | wood | luck


static func make(d: Dictionary) -> HitData:
	var h := HitData.new()
	for k: String in d:
		assert(k in h, "HitData sin campo: " + k)
		h.set(k, d[k])
	return h


var lucky := true                # si gasta la carta de Fortuna


func copy() -> HitData:
	var h := HitData.new()
	for k: String in ["from", "to", "boxes", "damage", "level", "guard", "push", "launch", "air_launch", "untech_bonus", "hit_bonus", "knockdown", "ground_bounce", "wall_bounce", "wall_pop", "trap", "pull", "proration", "chip", "burn", "meter", "element"]:
		h.set(k, get(k))
	return h


## Regla «Por los aires»: lo que no lanzaba, ahora levanta.
func lofted() -> HitData:
	var h := copy()
	if launch == Vector2.ZERO: h.launch = Vector2(3, -14)
	h.air_launch = Vector2(air_launch.x, minf(air_launch.y, -10.0))
	return h


## Este mismo golpe, con el efecto de una carta de Fortuna.
func with_card(card: int) -> HitData:
	var h := copy()
	if card == 1 or card == 5:
		h.damage = int(damage * (1.45 if card == 1 else 1.3))
		h.level = mini(5, level + 1)
	if card == 2 or card == 5:
		if launch == Vector2.ZERO: h.launch = Vector2(2.5, -17)
		h.air_launch = Vector2(2.5, -16)
		h.untech_bonus = untech_bonus + 14
		h.knockdown = false
	h.element = "luck"
	return h


func hitstun() -> int: return LEVELS[level][0]
func blockstun() -> int: return LEVELS[level][1]
func hitstop() -> int: return LEVELS[level][2]
