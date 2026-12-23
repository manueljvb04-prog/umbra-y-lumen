class_name Trofeos
extends RefCounted
## Los trofeos y las cifras de siempre. Se guardan en los ajustes.

const LIST := [
	["estreno", "Debut", "Gana tu primer combate"],
	["impecable", "Sin una arruga", "Gana un asalto sin perder ni un punto de vida"],
	["pelos", "Por los pelos", "Gana un asalto con menos del 5 % de la vida"],
	["suelo", "Pies en la tierra", "Gana un combate sin saltar ni una vez"],
	["super", "De película", "Gana un combate con el super"],
	["burla", "Con recochineo", "Gana un asalto en el que te hayas burlado"],
	["rayo", "Ni para palomitas", "Gana un asalto en menos de 12 segundos"],
	["tiempo", "El público ronca", "Gana un asalto por tiempo"],
	["remontada", "Giro de guion", "Pierde el primer asalto y gana el combate"],
	["combo", "Diez seguidos", "Haz un combo de 10 golpes"],
	["dano", "Eso ha dolido", "Haz un combo de 300 de daño"],
	["gordo", "La banca llora", "Que te toque el premio gordo dos veces"],
	["elenco", "Todo el reparto", "Gana con los doce luchadores"],
	["ruleta", "Hagan juego", "Pelea con las ocho reglas del Modo Caos"],
	["doble", "Doble o nada", "Gana un asalto decisivo en el Modo Caos"],
	["arcade", "Fin", "Termina el Arcade"],
	["invicto", "A la primera toma", "Termina el Arcade sin continuar"],
	["dificil", "Sesión golfa", "Termina el Arcade en difícil"],
	["piso5", "Con vistas", "Vence al primer guardián de la Torre"],
	["piso10", "Ático", "Vence a El Proyeccionista en la Torre"],
	["piso20", "Por encima de las nubes", "Supera el piso 20 de la Torre"],
	["maleta", "Exceso de equipaje", "Lleva diez mejoras distintas en una subida"],
	["ensayo", "Astilla, satisfecho", "Completa El Ensayo"],
	["retos", "Matrícula de honor", "Completa todos los retos de combos"],
]

static var fresh: Array = []     # recién ganados, a la espera de su aviso


static func has(id: String) -> bool:
	return bool(Prefs.read("trofeos", id, false))


static func award(id: String, quiet := false) -> void:
	if has(id): return
	Prefs.write("trofeos", id, true)
	if not quiet: fresh.append(id)


static func count() -> int:
	return LIST.filter(func(t: Array) -> bool: return has(t[0])).size()


static func info(id: String) -> Array:
	return LIST.filter(func(t: Array) -> bool: return t[0] == id)[0]


static func number(k: String) -> int:
	return int(Prefs.read("cifras", k, 0))


static func add(k: String, n := 1) -> void:
	Prefs.write("cifras", k, number(k) + n)


## En cada golpe y cada fin de asalto. "people" dice quién es una persona.
static func watch(c: Cronica, game: Match, e: Dictionary, people: Array) -> void:
	match e.type:
		"hit":
			var i: int = 1 - e.fighter
			if people[i] and e.combo >= 10: award("combo")
			if people[i] and game.fighters[e.fighter].combo_damage >= 300: award("dano")
		"roll":
			if people[e.fighter] and e.what == "slots" and e.roll == 3:
				add("gordos")
				if number("gordos") >= 2: award("gordo")
		"rule":
			var seen: Array = Prefs.read("cifras", "reglas", [])
			if not e.rule in seen: Prefs.write("cifras", "reglas", seen + [e.rule])
			if seen.size() + int(not e.rule in seen) >= Caos.RULES.size(): award("ruleta")
		"round_end":
			var w: int = e.winner
			if w < 0 or not people[w] or c.rounds.is_empty(): return
			var r: Dictionary = c.rounds[-1]
			if r.perfect: award("impecable")
			if r.left < 0.05: award("pelos")
			if r.taunted: award("burla")
			if r.secs < 12 and r.how == "ko": award("rayo")
			if r.how == "time": award("tiempo")
			if game.chaos and r.rules.size() == 2: award("doble")


## Al acabar el combate. "cast" son los personajes elegidos, aunque luego se hayan cambiado.
static func finish(c: Cronica, w: int, people: Array, cast: Array) -> void:
	add("combates")
	add("segundos", c.ticks / 60)
	if w < 0 or not people[w]: return
	award("estreno")
	if c.jumps[w] == 0: award("suelo")
	if c.rounds[-1].by.begins_with("super") and c.rounds[-1].how == "ko": award("super")
	if c.comeback(w): award("remontada")
	add("gana_" + String(cast[w]))
	if not people[1 - w]: add("victorias")
	if Menu.ROSTER.all(func(k: String) -> bool: return number("gana_" + k) > 0): award("elenco")


## En la Torre solo cuentan las cifras y sus propios trofeos.
static func climb(c: Cronica) -> void:
	add("combates")
	add("segundos", c.ticks / 60)


static func tower(t: Torre) -> void:
	add("pisos")
	if t.floor_ > 5: award("piso5")
	if t.floor_ > 10: award("piso10")
	if t.floor_ > 20: award("piso20")


static func arcade(a: Arcade) -> void:
	award("arcade")
	if a.continues == 0: award("invicto")
	if a.base == 2: award("dificil")


static func trials() -> void:
	if Trials.LIST.keys().all(func(k: String) -> bool: return Trial.count(k) == Trials.LIST[k].size()): award("retos")


## Lo que ya estaba hecho antes de que existieran los trofeos.
static func catch_up() -> void:
	if Menu.ROSTER.any(func(k: String) -> bool: return Paletas.gold_open(k)):
		award("arcade", true)
		award("estreno", true)
	for k: String in Menu.ROSTER:
		var best: Array = Prefs.read("arcade_mejor", k, [])
		if not best.is_empty() and int(best[0]) == 0: award("invicto", true)
	if not has("retos"): trials()
