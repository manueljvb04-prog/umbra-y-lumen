class_name Grabacion
extends RefCounted
## Una repetición: los dos luchadores, el escenario y las teclas de cada frame. Como las
## reglas son deterministas, con eso basta para volver a jugar el combate igual.
## Se guardan solas las últimas KEEP; las marcadas como favoritas no se borran.

const KEEP := 12
const EXT := ".rep"

static var _print := 0           # huella de las reglas: si cambian, una grabación vieja no vale

var info := {}                   # a, b, tints, place, grand, chaos, seed, winner, when, print, fav, mode
var runs: Array = []             # [teclas J1, teclas J2, frames]
var marks: Array = []            # en qué frame empieza cada asalto
var ticks := 0
var id := ""

var _run := 0
var _left := 0


static func rules_print() -> int:
	if _print == 0: _print = Online.fingerprint()
	return _print


static func folder() -> String:
	# Las pruebas no tocan las grabaciones reales
	return "user://repeticiones" if Prefs.enabled else OS.get_temp_dir().path_join("umbra_lumen_pruebas_%d" % OS.get_process_id())


func push(p1: int, p2: int) -> void:
	ticks += 1
	if not runs.is_empty() and runs[-1][0] == p1 and runs[-1][1] == p2: runs[-1][2] += 1
	else: runs.append([p1, p2, 1])


func rewind() -> void:
	_run = 0
	_left = runs[0][2] if not runs.is_empty() else 0


## Las teclas del frame siguiente; vacío si se acabó.
func next() -> Array:
	while _left <= 0:
		_run += 1
		if _run >= runs.size(): return []
		_left = runs[_run][2]
	_left -= 1
	return runs[_run]


func playable() -> bool:
	return info.get("print", 0) == rules_print()


func save() -> void:
	DirAccess.make_dir_recursive_absolute(folder())
	if id == "":
		id = "%d_%03d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_msec() % 1000]
	var f := FileAccess.open_compressed(folder().path_join(id + EXT), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null: return
	f.store_var({"info": info, "runs": runs, "marks": marks, "ticks": ticks})
	f.close()
	_prune()


static func read(id_: String) -> Grabacion:
	var f := FileAccess.open_compressed(folder().path_join(id_ + EXT), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null: return null
	var d: Variant = f.get_var()
	if not d is Dictionary or not d.has("runs") or d.runs.is_empty() or not d.info.get("a", "") in Menu.ROSTER: return null
	var g := Grabacion.new()
	g.id = id_
	g.info = d.info
	g.runs = d.runs
	g.marks = d.marks
	g.ticks = d.ticks
	g.rewind()
	return g


## Todas, de la más nueva a la más vieja.
static func list() -> Array:
	var out: Array = []
	var names := Array(DirAccess.get_files_at(folder())) if DirAccess.dir_exists_absolute(folder()) else []
	names.sort()
	names.reverse()
	for n: String in names:
		if n.ends_with(EXT):
			var g := read(n.trim_suffix(EXT))
			if g: out.append(g)
	return out


static func _prune() -> void:
	var loose := list().filter(func(g: Grabacion) -> bool: return not g.info.get("fav", false))
	for g: Grabacion in loose.slice(KEEP): DirAccess.remove_absolute(folder().path_join(g.id + EXT))


func toggle_fav() -> void:
	info.fav = not info.get("fav", false)
	save()
