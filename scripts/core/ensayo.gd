class_name Ensayo
extends RefCounted
## El tutorial. Sir Aurelio ensaya en el teatro de Filomena: Don Astilla grita, ella se
## disculpa y cada lección se supera haciéndola. Solo lee el combate, como los retos.

## goal: texto con {L} {M} {H} {U} {DASH} {THROW} {CANCEL} {UP} {DOWN} {LEFT} {RIGHT} por la tecla real.
## tasks: [qué, texto, veces]. foe: qué hace Filomena (quieta, bloquea, ataca, bajo_alto).
const LESSONS := [
	{"name": "Entrar en escena", "goal": "Camina con {LEFT} y {RIGHT}", "gap": 420,
		"tasks": [["walk_f", "Adelante", 30], ["walk_b", "Atrás", 30]],
		"say": "¡Un, dos! ¡Las piernas van debajo del cuerpo! — Don Astilla quiere decir «bienvenido».",
		"win": "¡Anda! ¡Como si lo hubiera hecho siempre! — Lo ha hecho siempre, querido."},
	{"name": "Por las alturas", "goal": "Salta con {UP}. En el aire, otra vez {UP}", "gap": 420,
		"tasks": [["jump", "Saltar", 2], ["airjump", "Doble salto", 1]],
		"say": "¡Más alto! ¡He visto taburetes con más brío! — Tómese su tiempo.",
		"win": "¡No está mal para llevar esa armadura! — Eso ha sido casi un cumplido."},
	{"name": "Con más garbo", "goal": "Toca dos veces {RIGHT}, o {DASH} con una dirección", "gap": 600,
		"tasks": [["run", "Correr adelante", 1], ["backdash", "Paso atrás", 1], ["airdash", "Dash en el aire", 1]],
		"say": "¡Andando así llegas para los aplausos de mañana! — Pruebe a correr, por favor.",
		"win": "¡Eso, eso! ¡Que parezca que hay prisa! — Muy elegante."},
	{"name": "Los tres golpes", "goal": "Ligero {L}, medio {M} y fuerte {H}", "gap": 125,
		"tasks": [["L", "Ligero", 1], ["M", "Medio", 1], ["H", "Fuerte", 1]],
		"say": "¡Pégale a ella! ¡A MÍ NO! — Adelante. Estoy acostumbrada.",
		"win": "¡Ay! ¡Eso ha sonado a caro! — Estoy perfectamente, gracias."},
	{"name": "Cubrirse", "goal": "Mantén la dirección contraria al rival para bloquear", "gap": 135, "foe": "ataca",
		"tasks": [["block", "Bloquea tres golpes", 3]],
		"say": "¡Ahora pega ella! ¡JA! ¡Atrás, atrás, atrás! — Le aviso antes de cada golpe.",
		"win": "¡Aburrido! ¡Yo quería ver sangre! — Muy bien hecho."},
	{"name": "Arriba y abajo", "goal": "Golpe bajo: agáchate ({DOWN}) y atrás. Golpe alto: de pie y atrás", "gap": 125, "foe": "bajo_alto",
		"tasks": [["low", "Bloquea uno bajo", 2], ["high", "Bloquea uno alto", 1]],
		"say": "¡A los tobillos! ¡Y luego a la cabeza! ¡No falla nunca! — No le dé ideas a nadie.",
		"win": "¡Tramposo, tenía ojos! — Se llama atención, Don Astilla."},
	{"name": "Un abrazo", "goal": "Se cubre de todo. Acércate y agárrala con {THROW}", "gap": 150, "foe": "bloquea",
		"tasks": [["throw", "Agarrar", 2]],
		"say": "¡Se ha hecho una bola! ¡Así no hay quien pegue! — Contra eso, un buen agarre.",
		"win": "¡Por los aires! ¡Otra vez, otra vez! — Una y no más, si es tan amable."},
	{"name": "Todo seguido", "goal": "Sin parar: {L}, {M} y {H}. Pulsa cada uno cuando acierte el anterior", "gap": 120,
		"tasks": [["chain", "Ligero, medio y fuerte en un combo", 2]],
		"say": "¡De uno en uno no! ¡Que parece que estás llamando a la puerta! — Se encadenan, de menor a mayor.",
		"win": "¡Eso es un combo y lo demás, tonterías! — Hay retos con muchos más."},
	{"name": "El truco", "goal": "Rueda de {DOWN} a {RIGHT} y pulsa un golpe: sale la Bola Solar", "gap": 330, "show": "236M",
		"tasks": [["special", "Acierta con un especial", 2]],
		"say": "¡Haz lo de la bola esa! ¡La que brilla! — Abajo, abajo y delante, delante... y golpe.",
		"win": "¡MI SOMBRERO! ¡Está ardiendo! — No lleva sombrero, Don Astilla."},
	{"name": "La traca final", "goal": "La tinta de abajo paga los supers. Haz dos veces el movimiento y pulsa un golpe", "gap": 220, "show": "super", "ink": true,
		"tasks": [["super", "Acierta con el super", 1], ["cancel", "Corta un golpe tuyo que acierte con {CANCEL}", 1]],
		"say": "¡Vacía el tintero! ¡Sin miedo! ¡Paga ella! — El Corte de Tinta te deja libre para seguir pegando.",
		"win": "¡BRAVO! ¡Digo... pse! ¡Regular! — Está llorando de emoción."},
]

var index := 0
var done := {}                   # tarea -> veces
var over := false                # superada
var warn := 0                    # frames de aviso antes de que ella pegue
var low_next := true

var _serial := -1
var _chain := ""
var _t := 0
var _swing := ""
var _hold := 0                   # frames que le quedan pulsando su golpe
var _bits := 0


func spec() -> Dictionary:
	return LESSONS[index]


func setup(game: Match) -> void:
	done = {}
	over = false
	warn = 0
	low_next = true
	_t = -220                    # primero, que hablen
	_serial = -1
	_chain = ""
	_swing = ""
	_hold = 0
	var gap: float = spec().gap
	game.fighters[0].pos.x = -gap / 2.0
	game.fighters[1].pos.x = gap / 2.0
	for f in game.fighters:
		f.face_opponent()
		f.hp = f.data.hp
		f.meter = 100.0 if spec().get("ink", false) and f.index == 0 else 0.0


func left(task: Array) -> int:
	return maxi(0, int(task[2]) - int(done.get(task[0], 0)))


func _did(what: String, n := 1) -> void:
	done[what] = int(done.get(what, 0)) + n


## Devuelve true en el frame en que se supera.
func feed(game: Match, events: Array) -> bool:
	if over: return false
	var me := game.fighters[0]
	if spec().get("ink", false) and me.state != Fighter.St.ATTACK and game.freeze == 0: me.meter = minf(100.0, me.meter + 2.0)
	if me.state == Fighter.St.WALK:
		_did("walk_f" if me.vel.x * me.facing > 0.0 else "walk_b")
	if me.state == Fighter.St.RUN and me.frame == 6: _did("run")
	if me.state_serial != _serial:
		_serial = me.state_serial
		match me.state:
			Fighter.St.PREJUMP: _did("jump")
			Fighter.St.BACKDASH: _did("backdash")
			Fighter.St.BLOCK:
				_did("block")
				if _swing != "": _did(_swing)
	for e: Dictionary in events:
		match e.type:
			"airjump": _did("airjump")
			"airdash": _did("airdash")
			"ink_cancel":
				if e.fighter == 0: _did("cancel")
			"hit":
				if e.fighter == 1: _hit(game, e)
	for t: Array in spec().tasks:
		if left(t) > 0: return false
	over = true
	return true


func _hit(game: Match, e: Dictionary) -> void:
	var by: String = e.by
	if by == "throw": _did("throw")
	elif by.begins_with("super"): _did("super")
	elif by.length() >= 4: _did("special")
	if by.length() != 2: return
	var b := by.right(1)
	_did(b)
	_chain = b if e.combo == 1 else _chain + b
	# L, M y H en ese orden dentro del mismo combo, aunque haya alguno de más
	var i := 0
	for c in _chain:
		if i < 3 and c == "LMH"[i]: i += 1
	if i == 3:
		_did("chain")
		_chain = ""


## Lo que pulsa Filomena.
func dummy(game: Match, school: Training) -> int:
	var f := game.fighters[1]
	var gap := absf(f.pos.x - f.opp.pos.x)
	_t += 1
	warn = maxi(0, warn - 1)
	var foe: String = spec().get("foe", "")
	school.opts.guard = 1 if foe == "bloquea" else 0
	if foe in ["", "bloquea"] or over:
		return school._dummy(game, f)
	if _hold > 0:
		_hold -= 1
		return _bits
	if not f.actionable() or f.opp.in_hitstun() or f.opp.state in [Fighter.St.DOWN, Fighter.St.WAKEUP]:
		_t = mini(_t, 40)
		return 0
	if gap > 150.0:
		_t = mini(_t, 40)
		return Training.FWD
	# Avisa, espera un poco y pega
	if _t == 50: warn = 45
	if _t >= 95:
		_t = 0
		_hold = 2
		_bits = Controls.M
		if foe == "bajo_alto":
			_swing = "low" if low_next else "high"
			_bits = Controls.DOWN | Controls.M if low_next else Training.FWD | Controls.H
			low_next = not low_next
		return _bits
	return 0


## Cambia {L} y compañía por la tecla que tenga puesta el jugador.
static func keys(text: String) -> String:
	var pad := not Input.get_connected_joypads().is_empty()
	for a: Array in [["{LEFT}", Controls.LEFT], ["{RIGHT}", Controls.RIGHT], ["{UP}", Controls.UP], ["{DOWN}", Controls.DOWN], ["{L}", Controls.L], ["{M}", Controls.M], ["{H}", Controls.H],
			["{U}", Controls.U], ["{DASH}", Controls.DASH], ["{THROW}", Controls.THROW], ["{CANCEL}", Controls.CANCEL]]:
		if text.contains(a[0]):
			var k: String = Controls.label(0, a[1]).get_slice(" o ", 0)
			if pad: k += " / " + Controls.label(2, a[1]).get_slice(" o ", 0)
			text = text.replace(a[0], "[" + k + "]")
	return text


static func finished() -> bool:
	return bool(Prefs.read("ensayo", "hecho", false))
