class_name Trial
extends RefCounted
## Un reto en marcha: coloca a los luchadores, sigue los golpes y dice si va bien.
## No toca las reglas: lee los avisos del combate.

var key := ""
var index := 0
var spec := {}
var steps: Array = []
var at := 0                      # próximo paso
var done := false
var struck := false              # ya ha conectado algo en este intento
var broken := false              # un golpe que no tocaba
var last_by := ""
var seen := {}                   # lo que ya ha contado: un multigolpe puede seguir pegando
var last_serial := -1
var demo_on := false
var demo_frame := 0


func _init(who: String, i: int) -> void:
	key = who
	index = i
	spec = Trials.LIST[who][i]
	steps = spec.steps


func setup(game: Match) -> void:
	at = 0
	done = false
	struck = false
	broken = false
	last_by = ""
	last_serial = -1
	demo_frame = 0
	var me := game.fighters[0]
	var o := game.fighters[1]
	var gap: float = spec.get("gap", 130.0)
	o.pos.x = 930.0 if spec.get("corner", false) else gap - 65.0
	me.pos.x = o.pos.x - gap
	for f in game.fighters:
		f.face_opponent()
	me.meter = float(spec.get("meter", 0))
	me.charge = me.data.charge_max
	me.card = int(spec.get("card", 0))
	if me.doll:
		me.doll.reset()
		if spec.has("doll"):
			me.doll.planted = true
			me.doll.pos.x = o.pos.x + float(spec.doll)


## Devuelve "done", "fail" o "".
func feed(game: Match, events: Array) -> String:
	if done:
		return ""
	var o := game.fighters[1]
	for e: Dictionary in events:
		match e.type:
			"hit":
				if e.fighter == 1: _hit(e)
			"move":
				if e.fighter == 0: _gesture(e.id)
			"jump", "superjump", "airjump": _gesture("salto")
			"dash": _gesture("dash")
			"airdash": _gesture("aire")
	if at >= steps.size():
		done = true
		return "done"
	if struck and o.combo_hits == 0:
		at = 0
		struck = false
		broken = false
		last_by = ""
		return "fail"
	return ""


func _gesture(id: String) -> void:
	if at < steps.size() and steps[at] == "~" + id and not broken:
		at += 1


func _hit(e: Dictionary) -> void:
	if e.combo == 1:
		# Combo nuevo: solo valen los gestos previos al primer golpe
		var first := 0
		while (steps[first] as String).begins_with("~"): first += 1
		if struck or at > first: at = 0
		broken = false
		last_by = ""
		seen = {}
	struck = true
	var n := at
	while n < steps.size() and (steps[n] as String).begins_with("~"): n += 1
	var by: String = e.by
	if n < steps.size() and matches(steps[n], by) and not broken and not (by == last_by and e.serial == last_serial):
		at = n + 1
		last_by = by
		last_serial = e.serial
		seen[by] = true
	elif by != last_by and not (seen.has(by) and (by.begins_with("@") or by.length() > 3)):
		broken = true
		at = 0


## "5M" acepta también la versión especial; "5M*", solo esa.
static func matches(step: String, by: String) -> bool:
	return step == by or (not step.ends_with("*") and step == by.trim_suffix("*"))


# --- Demostración ------------------------------------------------------------

func has_demo() -> bool:
	return Demos.INPUTS.has(key) and Demos.INPUTS[key].size() > index


func demo_length() -> int:
	var n := 0
	for q: Array in Demos.INPUTS[key][index]: n += q[1]
	return n


func demo_bits() -> int:
	var t := demo_frame
	demo_frame += 1
	for q: Array in Demos.INPUTS[key][index]:
		if t < q[1]:
			return q[0]
		t -= q[1]
	return 0


# --- Progreso guardado -------------------------------------------------------

static func solved(who: String, i: int) -> bool:
	return bool(Prefs.read("retos", "%s_%s" % [who, Trials.LIST[who][i].name], false))


static func mark(who: String, i: int) -> void:
	Prefs.write("retos", "%s_%s" % [who, Trials.LIST[who][i].name], true)


static func count(who: String) -> int:
	var n := 0
	for i in Trials.LIST[who].size(): n += int(solved(who, i))
	return n
