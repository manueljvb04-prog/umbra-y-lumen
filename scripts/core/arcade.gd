class_name Arcade
extends RefCounted
## Una partida del modo Arcade: a quién toca, con qué dificultad y qué se consigue.

const BOSS := "lumen"
## El penúltimo combate es siempre contra quien más cuentas pendientes tiene.
const RIVAL := {"aurelio": "morvane", "morvane": "aurelio", "salitre": "voltia", "voltia": "salitre", "toki": "kaze",
	"osario": "toki", "flambe": "filomena", "kaze": "osario", "filomena": "flambe",
	"fortuna": "salitre", "proyec": "aurelio"}
const FOES := 8                  # rivales antes del jefe
## Terminarlo con tantos luchadores distintos abre a El Proyeccionista en la selección.
const NEED := 9
const PRIZE := "proyec"
## Hay dos versiones del juego. La normal: El Proyeccionista y los colores Oro se ganan en el
## Arcade. La desbloqueada es igual, pero con este archivo en su carpeta, y lo trae todo abierto.
const OPEN_FILE := "res://todo-desbloqueado.txt"
static var all_open := FileAccess.file_exists(OPEN_FILE)

var who := ""
var order: Array = []            # rivales, con el jefe al final
var step := 0
var continues := 0
var ticks := 0                   # frames de combate, para el tiempo final
var base := 1                    # dificultad elegida en el menú
var news := false                # esta victoria ha abierto a El Proyeccionista


func _init(hero: String, level: int) -> void:
	who = hero
	base = level
	order = Menu.ROSTER.filter(func(k: String) -> bool: return k != hero and k != RIVAL[hero] and k != PRIZE)
	order.shuffle()
	order.resize(FOES - 1)
	order.append(RIVAL[hero])
	order.append(BOSS)


func foe() -> String:
	return order[step]


func at_boss() -> bool:
	return foe() == BOSS


func over() -> bool:
	return step >= order.size()


## Empieza por debajo de la dificultad elegida y acaba por encima.
func level() -> int:
	if at_boss(): return clampi(base, 0, 2)
	return clampi(base + (-1 if step < 3 else (0 if step < 6 else 1)), 0, 2)


func stage() -> String:
	return "cine" if at_boss() else Stage.NAMES.keys()[Menu.ROSTER.find(foe())]


func win() -> void:
	step += 1
	if over():
		var before := unlocked()
		Prefs.write("arcade", who, true)
		news = unlocked() and not before
		var best: Array = Prefs.read("arcade_mejor", who, [])
		# El mejor es el de menos continuaciones; a igualdad, el más rápido
		if best.is_empty() or continues < int(best[0]) or (continues == int(best[0]) and ticks < int(best[1])):
			Prefs.write("arcade_mejor", who, [continues, ticks])


## Con cuántos se ha terminado.
static func crowned() -> int:
	return Menu.ROSTER.filter(func(k: String) -> bool: return k != PRIZE and Paletas.gold_open(k)).size()


static func unlocked() -> bool:
	return all_open or crowned() >= NEED


static func clock(t: int) -> String:
	return "%d:%02d" % [t / 3600, (t / 60) % 60]
