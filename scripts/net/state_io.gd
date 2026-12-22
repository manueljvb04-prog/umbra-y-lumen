class_name StateIO
extends RefCounted
## Fotografía completa del combate, para rebobinar. Recorre las variables de cada
## objeto, así que un campo nuevo en Fighter o Match queda cubierto sin tocar esto.

const SKIP := ["data", "game", "opp", "buf", "doll", "origin", "index", "fighters", "projectiles", "events"]

static var _names := {}


static func _fields(o: Object) -> Array:
	var k: Script = o.get_script()
	if not _names.has(k):
		var out: Array = []
		for p in o.get_property_list():
			if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not p.name in SKIP:
				out.append(p.name)
		_names[k] = out
	return _names[k]


static func _grab(o: Object) -> Array:
	var out: Array = []
	for n: String in _fields(o):
		var v: Variant = o.get(n)
		out.append(v.duplicate() if v is Array or v is Dictionary else v)
	return out


static func _put(o: Object, vals: Array) -> void:
	var names := _fields(o)
	for i in names.size():
		var v: Variant = vals[i]
		o.set(names[i], v.duplicate() if v is Array or v is Dictionary else v)


static func save(m: Match) -> Array:
	var shots: Array = []
	for p in m.projectiles:
		shots.append(_grab(p))
	var dolls: Array = []
	for f in m.fighters:
		dolls.append(_grab(f.doll) if f.doll else [])
	return [_grab(m), _grab(m.fighters[0]), _grab(m.fighters[1]),
		_grab(m.fighters[0].buf), _grab(m.fighters[1].buf), shots, dolls]


static func restore(m: Match, s: Array) -> void:
	_put(m, s[0])
	for i in 2:
		_put(m.fighters[i], s[1 + i])
		_put(m.fighters[i].buf, s[3 + i])
		# La ficha no se guarda: sale del acto en que estaba
		var f := m.fighters[i]
		f.data = f.origin.second if f.act == 1 else f.origin
		if m.fighters[i].doll:
			_put(m.fighters[i].doll, s[6][i])
	m.projectiles.clear()
	for vals: Array in s[5]:
		var p := Projectile.new()
		_put(p, vals)
		m.projectiles.append(p)
	m.events.clear()


## Huella de lo que importa. Si difiere entre los dos PCs, la partida se ha desincronizado.
static func checksum(s: Array) -> int:
	var flat: Array = []
	for part: Array in [s[0], s[1], s[2], s[6][0], s[6][1]]:
		for v: Variant in part:
			if v is int or v is float or v is Vector2 or v is bool or v is String:
				flat.append(v)
	for shot: Array in s[5]:
		for v: Variant in shot:
			if v is int or v is float or v is Vector2:
				flat.append(v)
	return hash(flat) & 0x7FFFFFFF
