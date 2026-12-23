class_name Torre
extends RefCounted
## La Torre infinita: una subida de principio a fin. Cada piso es un combate a un asalto; la
## vida y la tinta se arrastran, y tras cada victoria se elige una mejora. Al caer, se acabó.
## Lo que hace cada mejora en combate está en Fighter, preguntando perk("fuerza"): devuelve
## el número de "v" que toca a su nivel, así que tocar una cifra aquí cambia texto y efecto.

## n: nombre · d: explicación ({v} es la cifra) · v: cifra de cada nivel · r: rareza
const PERKS := {
	"fuerza": {"n": "Puño de plomo", "d": "Pegas un {v} % más fuerte", "v": [12, 24, 36, 48], "r": 0},
	"corazon": {"n": "Corazón de repuesto", "d": "Un {v} % más de vida máxima", "v": [15, 30, 45, 60], "r": 0},
	"piel": {"n": "Piel de elefante", "d": "Recibes un {v} % menos de daño", "v": [10, 19, 27], "r": 0},
	"pajita": {"n": "Pajita", "d": "Recuperas el {v} % del daño que haces", "v": [6, 11, 16], "r": 0},
	"tintero": {"n": "Tintero sin fondo", "d": "Tus golpes dan un {v} % más de tinta", "v": [30, 60, 90], "r": 0},
	"patines": {"n": "Patines", "d": "Andas, corres y te lanzas un {v} % más rápido", "v": [12, 24], "r": 0},
	"caldo": {"n": "Caldo de la abuela", "d": "Recuperas {v} de vida por segundo", "v": [2, 4, 6], "r": 0},
	"erizo": {"n": "Traje de erizo", "d": "Quien te pega se lleva de vuelta el {v} %", "v": [20, 40], "r": 0},
	"fiambrera": {"n": "Fiambrera", "d": "Entre pisos recuperas un {v} % más de vida", "v": [8, 16], "r": 0},
	"remate": {"n": "Mala sombra", "d": "Un {v} % más de daño a quien le queda poca vida", "v": [35, 60], "r": 0},
	"contrapie": {"n": "A contrapié", "d": "Un {v} % más de daño si interrumpes un ataque", "v": [30, 60], "r": 0},
	"eco": {"n": "Buena puntería", "d": "Lo que lanzas pega un {v} % más", "v": [30, 60], "r": 0},
	"ovacion": {"n": "Ovación", "d": "Cada burla completa te cura {v}", "v": [70, 120], "r": 0},
	"fuego": {"n": "Nudillos en llamas", "d": "Tus golpes prenden fuego al rival", "d2": "Y ahora arde el doble de rápido", "v": [4, 2], "r": 1},
	"as": {"n": "As en la manga", "d": "{v} de cada 100 golpes hacen el doble de daño", "v": [12, 22, 32], "r": 1},
	"carrerilla": {"n": "Carrerilla", "d": "Los combos largos pierden menos fuerza", "d2": "Los combos largos casi no pierden fuerza", "v": [935, 955], "r": 1},
	"armadura": {"n": "Cacerola en el pecho", "d": "El primer golpe de cada piso apenas te duele", "d2": "Los {v} primeros golpes de cada piso apenas te duelen", "v": [1, 2, 3], "r": 1},
	"muelles": {"n": "Zapatos con muelle", "d": "Un salto más en el aire", "d2": "Dos saltos más en el aire", "v": [1, 2], "r": 1},
	"furia": {"n": "Segundo aliento", "d": "Con menos de un tercio de vida, pegas un {v} % más", "v": [35, 60], "r": 1},
	"saludo": {"n": "Saludo cordial", "d": "Tu primer golpe de cada piso hace el triple", "v": [200], "r": 1},
	"paraguas": {"n": "Paraguas", "d": "Cubrirte no te quita vida y te da el triple de tinta", "v": [1], "r": 1},
	"trebol": {"n": "Trébol de cuatro hojas", "d": "Salen mejores cartas, y un reparto extra", "v": [1, 2], "r": 1},
	"estiron": {"n": "Estirón", "d": "Creces: llegas más lejos, pero vas más lento", "v": [1], "r": 1},
	"encoger": {"n": "De bolsillo", "d": "Encoges: pegas más y corres más, pero llegas menos", "v": [1], "r": 1},
	"red": {"n": "Red de seguridad", "d": "Una vez por piso, el golpe mortal te deja en pie", "v": [15], "r": 2},
	"rebajas": {"n": "Supers de rebajas", "d": "Supers y Cortes de Tinta cuestan un {v} % menos", "v": [30], "r": 2},
	"topo": {"n": "Topo amaestrado", "d": "Cada {v} segundos levanta el suelo bajo el rival", "v": [8, 5], "r": 2},
	"cristal": {"n": "Pacto de cristal", "d": "Pegas el doble, pero con un tercio menos de vida", "v": [100], "r": 2},
}
const RARITY := [["Común", Color("8a6a4a"), 10.0], ["Rara", Color("4a6fa8"), 4.0], ["Joya", Color("b8862c"), 1.4]]
## Las que también pueden tocarle a un rival.
const FOE_POOL := ["fuerza", "corazon", "piel", "pajita", "tintero", "patines", "caldo", "erizo", "fuego", "as", "armadura", "muelles", "furia", "paraguas", "red", "topo"]
const RULES := ["luna", "hielo", "aires", "tinta", "cristal"]
const REST := 0.20               # vida que se recupera al ganar
const REST_GUARD := 0.30         # y de más, si era un guardián
const SNACK := 0.40              # el bocadillo, en vez de mejora
const KINDS := {"": "", "giant": "Guardián: sale más grande y con más aguante", "mirror": "Tu reflejo: lleva las mismas mejoras que tú", "boss": "Dos actos y muy mal genio"}

var who := ""
var tint := 0
var floor_ := 1
var left := 1.0                  # vida que queda, de 0 a 1
var meter := 0.0
var perks := {}                  # mejora -> nivel
var offers: Array = []           # las tres cartas sobre la mesa; vacío si no toca elegir
var deals := 1                   # veces que se pueden volver a repartir
var bag: Array = []              # rivales que quedan por salir antes de repetir
var foe := {}                    # el del piso actual
var beaten: Array = []           # a quién se ha vencido
var ticks := 0
var combo := 0
var record := false              # esta subida ha batido la marca
var visit := {}                  # quien espera en el rellano antes del próximo piso: ver Rellano
var landing := 0                 # piso de la última parada
var last_host := ""


static func val(id: String, level: int) -> int:
	return PERKS[id].v[mini(level, PERKS[id].v.size()) - 1] if level > 0 else 0


static func text(id: String, level: int) -> String:
	var p: Dictionary = PERKS[id]
	return String(p.d2 if level > 1 and p.has("d2") else p.d).replace("{v}", str(val(id, level))).replace(" %", "\u00a0%")


static func start(hero: String, tint_: int) -> Torre:
	var t := Torre.new()
	t.who = hero
	t.tint = tint_
	t._meet()
	return t


static func guardian(n: int) -> String:
	if n % 10 == 0: return "boss"
	if n % 5 == 0: return "mirror" if n % 20 == 15 else "giant"
	return ""


## Prepara al rival del piso.
func _meet() -> void:
	var n := floor_
	var kind := guardian(n)
	if bag.is_empty():
		bag = Menu.ROSTER.filter(func(k: String) -> bool: return k != who and k != Arcade.PRIZE)
		bag.shuffle()
	var key: String = {"boss": Arcade.BOSS, "mirror": who}.get(kind, "")
	if key == "": key = bag.pop_back()
	foe = {"key": key, "kind": kind, "level": 0 if n < 5 else (1 if n < 10 else 2), "tint": randi() % Paletas.COUNT if kind != "boss" else 0,
		"hp": toughness(n), "might": strength(n), "size": 1.0, "perks": {}, "rules": []}
	if kind == "giant":
		foe.size = Caos.BIG
		foe.hp *= 1.2
	elif kind == "mirror":
		foe.perks = perks.duplicate()
		for id: String in ["fiambrera", "trebol"]: foe.perks.erase(id)
		foe.hp *= 0.7
		foe.might *= 0.75
		foe.tint = (tint + 1) % Paletas.COUNT
	if kind != "mirror":
		for i in clampi((n - 3) / 3, 0, 12):
			var pool := FOE_POOL.filter(func(id: String) -> bool: return foe.perks.get(id, 0) < PERKS[id].v.size())
			if pool.is_empty(): break
			var id: String = pool[randi() % pool.size()]
			foe.perks[id] = foe.perks.get(id, 0) + 1
	if n % 5 == 3: foe.rules = [RULES[randi() % RULES.size()]]


## Vida y fuerza de los rivales según el piso. Los primeros van de paseo.
static func toughness(n: int) -> float:
	return 0.45 + 0.045 * mini(n, 10) + 0.07 * maxi(0, n - 10)


static func strength(n: int) -> float:
	return 0.60 + 0.032 * mini(n, 10) + 0.045 * maxi(0, n - 10)


func foe_name() -> String:
	if foe.kind == "mirror": return "Tu reflejo"
	return Prensa.NAME[foe.key]


func place() -> String:
	return "cine" if foe.kind == "boss" else Stage.NAMES.keys()[Menu.ROSTER.find(foe.key)]


## Lo que necesita el combate. Va tal cual en la repetición.
func setup() -> Dictionary:
	return {"floor": floor_, "kind": foe.kind, "rules": foe.rules.duplicate(), "sides": [
		{"perks": perks.duplicate(), "hp": 1.0, "might": 1.0, "size": 1.0, "left": left, "meter": meter},
		{"perks": foe.perks.duplicate(), "hp": foe.hp, "might": foe.might, "size": foe.size, "left": 1.0, "meter": 0.0}]}


## Viste a un luchador con sus mejoras. Su ficha es solo suya: se puede cambiar.
static func gear(f: Fighter, s: Dictionary) -> void:
	f.perks = s.perks
	f.might = s.might
	f.size = s.size
	if f.perks.has("estiron"): f.size = Caos.BIG
	if f.perks.has("encoger"): f.size = Caos.SMALL
	var k: float = s.hp * (1.0 + f.perk("corazon") / 100.0) * (0.67 if f.perks.has("cristal") else 1.0)
	var pace := 1.0 + f.perk("patines") / 100.0
	for d: CharacterData in [f.data, f.data.second]:
		if d == null: continue
		d.hp = maxi(1, int(d.hp * k))
		d.air_jumps += f.perk("muelles")
		d.meter_gain *= 1.0 + f.perk("tintero") / 100.0
		d.plates_max = maxi(d.plates_max, f.perk("armadura"))
		d.walk_f *= pace
		d.walk_b *= pace
		d.run_speed *= pace
		d.run_start *= pace
		d.airdash_speed *= pace
	f.data.second_hp = int(f.data.second_hp * k)
	f.full_hp = f.data.hp + f.data.second_hp
	f.start_left = s.left
	f.data.second_hp = int(f.data.second_hp * s.left)
	f.meter = s.meter


## Piso superado: se cura un poco, se reparten cartas y sube.
func win(m: Match) -> void:
	var f := m.fighters[0]
	left = clampf(m._left(f), 0.01, 1.0)
	meter = f.meter
	beaten.append(foe.key)
	left = minf(1.0, left + REST + f.perk("fiambrera") / 100.0 + (REST_GUARD if foe.kind != "" else 0.0))
	if foe.kind != "": deals += 1
	floor_ += 1
	best(who, floor_)
	_meet()
	deal()


func deal() -> void:
	offers = []
	for i in 3:
		var pool := PERKS.keys().filter(func(id: String) -> bool: return id not in offers and fits(id))
		if pool.is_empty(): break
		offers.append(_draw(pool))
	for id: String in offers: Prefs.write("torre_vistas", id, true)


## ¿Tiene sentido ofrecerla?
func fits(id: String) -> bool:
	if perks.get(id, 0) >= PERKS[id].v.size(): return false
	if id == "eco": return who != "kaze"
	if id in ["estiron", "encoger"]: return not perks.has("estiron") and not perks.has("encoger")
	return true


func _draw(pool: Array) -> String:
	var luck: float = 1.0 + 0.8 * val("trebol", perks.get("trebol", 0))
	var total := 0.0
	var odds: Array = []
	for id: String in pool:
		var r: int = PERKS[id].r
		total += RARITY[r][2] * (luck if r > 0 else 1.0)
		odds.append(total)
	var x := randf() * total
	for i in pool.size():
		if x < odds[i]: return pool[i]
	return pool[-1]


func reroll() -> bool:
	if deals <= 0: return false
	deals -= 1
	deal()
	return true


func take(i: int) -> void:
	var id: String = offers[i]
	gain(id)
	if id == "trebol": deals += 1
	offers = []
	_stop()


func snack() -> void:
	left = minf(1.0, left + SNACK)
	offers = []
	_stop()


## Una mejora más, venga de donde venga.
func gain(id: String) -> void:
	perks[id] = perks.get(id, 0) + 1
	_copy(id)


func lose(id: String) -> void:
	perks[id] = perks.get(id, 0) - 1
	if perks[id] <= 0: perks.erase(id)
	_copy(id)


## El reflejo ya estaba en la puerta: que copie también lo último.
func _copy(id: String) -> void:
	if foe.kind != "mirror" or id in ["fiambrera", "trebol"]: return
	if perks.has(id): foe.perks[id] = perks[id]
	else: foe.perks.erase(id)


## Con la carta ya elegida, quizá el ascensor se pare en un rellano.
func _stop() -> void:
	visit = {}
	if not Rellano.due(self): return
	visit = Rellano.make(self)
	landing = floor_
	last_host = visit.id


# --- Marcas y partida guardada ------------------------------------------------

## Pisos: se guarda el más alto pisado con cada uno.
func best(k: String, n: int) -> void:
	if n > top(): record = beaten.size() > 0
	if n > int(Prefs.read("torre", k, 0)): Prefs.write("torre", k, n)


static func mark(k: String) -> int:
	return int(Prefs.read("torre", k, 0))


static func top() -> int:
	return Menu.ROSTER.map(func(k: String) -> int: return mark(k)).max()


func save() -> void:
	var d := {}
	for k: String in ["who", "tint", "floor_", "left", "meter", "perks", "offers", "deals", "bag", "foe", "beaten", "ticks", "combo", "record", "visit", "landing", "last_host"]: d[k] = get(k)
	Prefs.write("torre", "partida", d.duplicate(true))


static func resume() -> Torre:
	var d: Dictionary = Prefs.read("torre", "partida", {})
	if d.is_empty() or not d.get("who", "") in Menu.ROSTER or not d.has("foe"): return null
	var t := Torre.new()
	for k: String in d:
		if k in t: t.set(k, d[k].duplicate(true) if d[k] is Array or d[k] is Dictionary else d[k])
	# Por si una versión nueva quita alguna mejora
	for list: Dictionary in [t.perks, t.foe.perks]:
		for id: String in list.keys():
			if not PERKS.has(id): list.erase(id)
	t.offers = t.offers.filter(func(id: String) -> bool: return PERKS.has(id))
	if not t.visit.is_empty() and (not Rellano.HOSTS.has(t.visit.id) or [t.visit.a, t.visit.b].any(func(id: String) -> bool: return id != "" and not PERKS.has(id))): t.visit = {}
	return t


static func forget() -> void:
	Prefs.write("torre", "partida", {})
