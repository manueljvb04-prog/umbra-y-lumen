class_name Encuentro
extends Entrance
## La llegada conjunta de una pareja con historia. Dura lo mismo que las dos entradas
## normales (LONG frames), para que el diálogo y el combate empiecen cuando siempre.
## a y b van en el orden del nombre de la pareja, estén en el lado que estén.

const LONG := 192

var pair := ""
var was := 0.0
var a: FighterView
var b: FighterView
var ia := 0
var ib := 1


func _init(battle_: Battle, id: String) -> void:
	super(battle_)
	pair = id


func duet(t: int) -> void:
	if a == null:
		ia = 0 if battle.views[0].f.data.key == pair.get_slice("+", 0) else 1
		ib = 1 - ia
		a = battle.views[ia]
		b = battle.views[ib]
	if t > LONG:
		for v in [a, b]: v.release()
		was = t
		return
	for v: FighterView in [a, b]:
		v.staged = true
		v.away = t < 1
		v.shift = Vector2.ZERO
		v.bar = Vector2.ZERO
	call("_" + pair.replace("+", "_"), float(t))
	was = t


## ¿Acaba de llegar ese momento?
func at(t: float, when: int) -> bool:
	return was < when and t >= when


func _still(v: FighterView, d := {}) -> void:
	v.pose = _p(v, d)


## Entra andando desde fuera; devuelve true mientras camina.
func _walk(v: FighterView, t: float, from: float, to: float, far := 560.0) -> bool:
	v.away = t < from
	if t >= to: return false
	v.shift.x = -v.f.facing * far * (1.0 - clampf((t - from) / (to - from), 0.0, 1.0))
	v.pose = v.sample(v.f.data.anims.walk_f, t * 1.1 + 6.0)
	return true


## Respira, parado en su sitio.
func _rest(v: FighterView, t: float) -> void:
	v.pose = v.sample(v.f.data.anims.idle, fmod(t, 44.0))


## Entran a la vez, como cada noche. Aurelio estornuda en plena reverencia.
func _aurelio_morvane(t: float) -> void:
	var walking := _walk(a, t, 1, 78)
	_walk(b, t, 1, 78)
	if walking:
		if int(t) % 19 == 3: Sfx.play("land", 0.8, -14.0)
		return
	var bow := {"lean": 36.0, "head": 12.0, "hf": Vector2(-34, 30), "sw": 158.0, "hb": Vector2(44, 20), "face": "calm"}
	var sneeze := {"lean": -22.0, "head": -20.0, "hb": Vector2(20, -34), "face": "hurt", "sq": Vector2(0.95, 1.06)}
	var achoo := {"lean": 40.0, "head": 24.0, "hb": Vector2(34, -20), "face": "shout", "sq": Vector2(1.1, 0.93)}
	_play(a, [[0, _p(a, {}), "h"], [14, _p(a, bow), "o"], [34, _p(a, bow), "s"], [50, _p(a, sneeze), "o"], [58, _p(a, sneeze), "s"], [61, _p(a, achoo), "i"], [72, _p(a, achoo), "s"], [92, _p(a, {}), "s"]], t - 78.0)
	_play(b, [[0, _p(b, {}), "h"], [16, _p(b, {"lean": 30.0, "head": 10.0, "hf": Vector2(-30, 20), "sw": 210.0, "hb": Vector2(40, 34)}), "o"], [38, _p(b, {"lean": 30.0, "head": 10.0, "hf": Vector2(-30, 20), "sw": 210.0, "hb": Vector2(40, 34)}), "s"], [54, _p(b, {}), "s"],
		[64, _p(b, {"lean": -20.0, "head": -8.0, "hb": Vector2(62, -20), "face": "shout"}), "o"], [80, _p(b, {"lean": 6.0, "head": 8.0, "hb": Vector2(84, 0), "face": "calm"}), "s"], [98, _p(b, {"hb": Vector2(84, 0), "lean": 6.0, "face": "calm"}), "s"], [112, _p(b, {}), "s"]], t - 78.0)
	if at(t, 139):
		Sfx.play("cut", 0.6)
		battle.shake = 6.0
		for k in 5: fx._puff(a.f.pos + Vector2(a.f.facing * 60, -170), Vector2(a.f.facing * (4 + k * 2), -1.5 + k * 0.7), 13.0)


## Ella baraja sin mirarlo. Él llega pisando fuerte y se le vuelan las cartas.
func _salitre_fortuna(t: float) -> void:
	var mix_ := {"hf": Vector2(36, 12), "hb": Vector2(40, 34 if int(t / 7.0) % 2 else 6), "sw": -40.0, "fan": 0.3, "face": "smug"}
	if t < 100.0: _still(b, mix_)
	else:
		_play(b, [[0, _p(b, {"lean": -16.0, "head": -10.0, "hf": Vector2(40, -40), "hb": Vector2(-40, -40), "face": "hurt"}), "o"], [22, _p(b, {"lean": -10.0, "hf": Vector2(40, -20), "face": "calm"}), "s"], [44, _p(b, {"hb": Vector2(44, -36), "head": -10.0, "face": "happy"}), "o"], [70, _p(b, {"face": "smug", "hf": Vector2(48, -10), "fan": 1.8}), "s"], [90, _p(b, {}), "s"]], t - 100.0)
	if int(t) % 14 == 0 and t < 90: Sfx.play("card", 1.3, -12.0)
	if _walk(a, t, 14, 92, 640.0):
		if t > 14 and int(t) % 15 == 0:
			battle.shake = maxf(battle.shake, 3.5)
			Sfx.play("land", 0.65, -4.0)
			fx._puff(a.f.pos + a.shift + Vector2(0, -4), Vector2(-a.f.facing * 2, -1), 14.0)
		a.pose = Anims.full(a.pose, {"face": "angry"})
		return
	_play(a, [[0, _p(a, {"face": "angry"}), "h"], [6, _p(a, {"hip": Vector2(0, -90), "ff": Vector2(30, -46), "lean": -10.0, "face": "shout"}), "o"], [9, _p(a, {"hip": Vector2(6, -52), "ff": Vector2(48, 0), "lean": 20.0, "face": "shout", "sq": Vector2(1.12, 0.88)}), "i"], [34, _p(a, {"hb": Vector2(84, -20), "lean": 14.0, "face": "angry"}), "o"], [64, _p(a, {"hb": Vector2(88, -18), "lean": 16.0, "face": "angry"}), "s"], [90, _p(a, {}), "s"]], t - 92.0)
	if at(t, 101):
		battle.shake = 13.0
		fx.handle({"type": "slam", "pos": a.f.pos})
		Sfx.play("huge", 0.7)
		Sfx.play("shuffle", 1.2)
		for k in 14: fx.add({"kind": "frame", "pos": b.f.pos + Vector2(randf_range(-20, 40), -130), "vel": Vector2(randf_range(-7, 7), -randf_range(5, 14)), "size": randf_range(13, 20), "life": 60, "grav": 0.3, "col": Color("fbf5e6"), "spin": 0.2})


## Toki no se ha movido. Voltia pasa por delante tres veces antes de parar.
func _voltia_toki(t: float) -> void:
	# Él duerme de pie y acaba abriendo un ojo
	if t < 150.0: _still(b, {"lean": 5.0 + 2.0 * sin(t * 0.05), "head": 12.0, "face": "happy"})
	else: _play(b, [[0, _p(b, {"lean": 5.0, "head": 12.0, "face": "happy"}), "h"], [12, _p(b, {"head": -4.0, "face": "calm"}), "o"], [36, _p(b, {}), "s"]], t - 150.0)
	if int(t) % 46 == 20 and t < 140: fx.add({"kind": "zzz", "pos": b.f.pos + Vector2(20, -250), "vel": Vector2(0.6, -1.2), "size": 26.0, "life": 50, "drag": 1.0, "col": Color("fff6dc")})
	var dir := float(a.f.facing)
	if t < 126.0:
		# Tres vueltas al ruedo, de lado a lado
		var lap := int(t / 42.0)
		var u := fmod(t, 42.0) / 26.0
		a.away = u > 1.0
		var way := 1.0 if lap % 2 == 0 else -1.0
		a.shift.x = (dir * way * lerpf(-1000.0, 1000.0, clampf(u, 0.0, 1.0))) - a.f.pos.x
		a.pose = a.sample(a.f.data.anims.run, t * 1.7)
		if way < 0.0: a.pose = Anims.full(a.pose, {"sq": Vector2(-1, 1)})
		if int(t) % 2 == 0 and not a.away:
			a.ghosts.append([a.pose, a.xform(), 0])
			fx.add({"kind": "zig", "pos": a.f.pos + a.shift + Vector2(0, -randf_range(20, 170)), "vel": Vector2.ZERO, "size": randf_range(18, 32), "life": 12, "col": Color("5aa2f5")})
		if fmod(t, 42.0) < 1.0:
			Sfx.play("dash", 1.2 + 0.1 * lap)
		return
	_voltia(a, 16.0 + (t - 126.0) * 1.35, ia)
	last[ia] = 16.0 + (t - 126.0) * 1.35


## Ella medita. Él llega sin hacer ruido, deja una flor en el suelo, y los dos se inclinan.
func _osario_kaze(t: float) -> void:
	var seat := _p(b, {"hip": Vector2(-6, -30), "lean": 0.0, "ff": Vector2(24, -2), "ffa": 60.0, "fb": Vector2(-34, -2), "fba": 60.0, "hf": Vector2(16, 48), "hb": Vector2(30, 48), "face": "happy"})
	var stand := _p(b, {"hip": Vector2(0, -85), "ff": Vector2(14, 0), "fb": Vector2(-14, 0), "hf": Vector2(4, 58), "hb": Vector2(14, 58), "lean": 0.0})
	_play(b, [[0, seat, "h"], [104, seat, "s"], [124, stand, "o"], [142, Anims.full(stand, {"lean": 38.0, "head": 18.0, "hf": Vector2(20, 50), "hb": Vector2(28, 50), "face": "happy"}), "s"], [164, Anims.full(stand, {"lean": 38.0, "head": 18.0, "hf": Vector2(20, 50), "hb": Vector2(28, 50), "face": "happy"}), "s"], [180, _p(b, {}), "s"]], t)
	if int(t) % 5 == 0: fx.add({"kind": "petal", "pos": b.f.pos + Vector2(randf_range(-160, 160), -320), "vel": Vector2(-1.2, 2.6), "size": randf_range(7, 12), "life": 90, "drag": 1.0, "col": b.puppet.pal.glow, "spin": 0.06})
	if _walk(a, t, 1, 88, 520.0): return
	var kneel := {"lean": 44.0, "head": 16.0, "hip": Vector2(4, -50), "hb": Vector2(62, 62), "hf": Vector2(30, 50)}
	_play(a, [[0, _p(a, {}), "h"], [16, _p(a, kneel), "o"], [28, _p(a, kneel), "s"], [44, _p(a, {}), "s"], [58, _p(a, {"lean": 32.0, "head": 14.0, "hf": Vector2(20, 44), "hb": Vector2(28, 48)}), "s"], [78, _p(a, {"lean": 32.0, "head": 14.0, "hf": Vector2(20, 44), "hb": Vector2(28, 48)}), "s"], [94, _p(a, {}), "s"]], t - 88.0)
	if at(t, 106):
		battle.stage.keep("flower", a.f.pos + Vector2(a.f.facing * 92, -8), Color("e8505e"))
		Sfx.play("zap_petal", 1.2, -6.0)
	if at(t, 150): Sfx.play("bell", 0.7, -8.0)


## Él entra por el trapecio, encendido. Le recibe un cubo de agua.
func _flambe_filomena(t: float) -> void:
	_filomena(b, minf(t * 1.25, 104.0), ib)
	last[ib] = minf(t * 1.25, 104.0)
	var dv: DollView = battle.dolls[ib]
	var from := 66.0
	a.away = t < from
	if t >= from and t < 128.0:
		_flambe(a, t - from, ia)
		last[ia] = t - from
	if t >= 100.0 and dv:
		# Don Astilla brinca detrás de su dueña y señala
		var u := clampf((t - 100.0) / 16.0, 0.0, 1.0)
		var stand: Dictionary = dv.d.data.anims.idle.keys[0][1]
		dv.shift = Vector2(-b.f.facing * 60.0 * u, -120.0 * u * (1.0 - u))
		dv.pose = Anims.full(stand, {"hf": Vector2(50, -44), "hb": Vector2(-44, -40), "lean": -12.0 + 5.0 * sin(t * 0.9), "face": "shout"})
		b.pose = _p(b, {"hf": Vector2(44, -20), "sw": -30.0, "fan": 1.1, "lean": -8.0, "face": "hurt" if t < 124.0 else "calm"})
	if at(t, 112): Sfx.play("order_doll", 1.2)
	if at(t, 128):
		fx._splash(a.f.pos + Vector2(0, -190), 30, 14.0)
		Sfx.play("splash", 0.9, 3.0)
		battle.shake = 7.0
	if t >= 128.0:
		var wet := {"lean": 6.0, "head": 14.0, "hf": Vector2(20, 50), "hb": Vector2(-20, 52), "sw": 60.0, "face": "hurt"}
		_play(a, [[0, _p(a, {"lean": -16.0, "hf": Vector2(40, -40), "hb": Vector2(-40, -40), "face": "hurt"}), "h"], [10, _p(a, wet), "o"], [34, _p(a, wet), "s"], [46, _p(a, {"hf": Vector2(50, -54), "sw": -62.0, "lean": -8.0, "head": -10.0, "face": "happy"}), "o"], [62, _p(a, {}), "s"]], t - 128.0)
		if int(t) % 3 == 0 and t < 172: fx._puff(a.f.pos + Vector2(randf_range(-18, 18), -200), Vector2(0, -3), 12.0)


## Ella llega con las cartas ordenadas. Voltia le pasa por al lado.
func _misiva_voltia(t: float) -> void:
	if t < 84.0:
		_misiva(a, t, ia)
		last[ia] = t
	else:
		_play(a, [[0, _p(a, {}), "h"], [4, _p(a, {"rot": 14.0, "hf": Vector2(50, -40), "hb": Vector2(-50, -30), "lean": -10.0, "face": "hurt", "sq": Vector2(0.95, 1.06)}), "o"], [26, _p(a, {"head": 20.0, "lean": 16.0, "hb": Vector2(40, 40), "face": "hurt"}), "s"], [48, _p(a, {"head": 20.0, "lean": 16.0, "hb": Vector2(40, 40), "face": "hurt"}), "s"], [58, _p(a, {"hb": Vector2(56, -52), "lean": 12.0, "face": "shout"}), "o"], [68, _p(a, {"hb": Vector2(50, -40), "lean": 14.0, "face": "shout"}), "s"], [78, _p(a, {"hb": Vector2(56, -52), "lean": 12.0, "face": "shout"}), "s"], [98, _p(a, {}), "s"]], t - 84.0)
	b.away = t < 78.0
	if t < 78.0: return
	if t < 98.0:
		# Entra por detrás de Misiva y cruza hasta su sitio
		b.shift.x = -b.f.facing * -1300.0 * (1.0 - (t - 78.0) / 20.0)
		b.pose = Anims.full(b.sample(b.f.data.anims.run, t * 1.7), {"sq": Vector2(-1, 1)})
		b.ghosts.append([b.pose, b.xform(), 0])
		return
	_play(b, [[0, _p(b, {"lean": -14.0, "ff": Vector2(44, 0), "hip": Vector2(-10, -66), "sq": Vector2(-1, 1)}), "h"], [10, _p(b, {}), "h"], [24, _p(b, {"hb": Vector2(44, -36), "head": -8.0, "face": "happy"}), "o"], [60, _p(b, {"hb": Vector2(48, -30), "lean": -4.0, "face": "happy"}), "s"], [84, _p(b, {}), "s"]], t - 98.0)
	if at(t, 78): Sfx.play("dash", 1.35)
	if at(t, 86):
		Sfx.play("shuffle", 0.8, 3.0)
		Sfx.play("blink", 0.9)
		fx._sheets(a.f.pos + Vector2(0, -120), 34, 15.0)
		battle.shake = 6.0


## Le tiende la carta. Él tarda. Tarda muchísimo.
func _misiva_toki(t: float) -> void:
	var stone := {"lean": 0.0, "face": "happy"}
	_play(b, [[0, _p(b, stone), "h"], [84, _p(b, stone), "s"], [92, _p(b, {"face": "calm"}), "s"], [156, _p(b, {"hb": Vector2(78, -4), "lean": 4.0, "face": "calm"}), "s"], [166, _p(b, {"hb": Vector2(78, -4), "lean": 4.0, "face": "calm"}), "s"], [186, _p(b, {}), "s"]], t)
	if t < 74.0:
		_misiva(a, t, ia)
		last[ia] = t
		return
	var offer := {"hb": Vector2(86, -10), "lean": 14.0, "face": "happy"}
	var tap := 6.0 * absf(sin(t * 0.25)) if t > 100.0 else 0.0
	_play(a, [[0, _p(a, {}), "h"], [14, _p(a, offer), "o"], [40, _p(a, Anims.full(offer, {"ff": Vector2(29, 0), "ffa": -tap})), "s"], [70, _p(a, {"hb": Vector2(34, -20), "head": 14.0, "lean": 4.0, "face": "calm"}), "s"], [82, _p(a, offer), "s"], [92, _p(a, offer), "s"], [104, _p(a, {"hb": Vector2(34, -46), "head": -6.0, "face": "happy"}), "o"], [116, _p(a, {}), "s"]], t - 74.0)
	if at(t, 92): fx.handle({"type": "stone", "pos": b.f.pos + Vector2(0, -130)})
	if t > 96 and t < 156 and int(t) % 12 == 0:
		Sfx.play("zap_earth", 0.6, -14.0)
		fx._puff(b.f.pos + Vector2(b.f.facing * 40, -150), Vector2(0, 1), 8.0)
	if at(t, 160):
		fx._sheets(b.f.pos + Vector2(b.f.facing * 90, -150), 1, 3.0)
		Sfx.play("card", 0.8)


## Sale de la tumba, como tantas veces. Osario ya le está tomando las medidas.
func _morvane_osario(t: float) -> void:
	if at(t, 2):
		fx.add({"kind": "grave", "pos": a.f.pos, "size": 1.0, "life": 120, "col": Color("8a4fc4")})
		Sfx.play("bones", 0.6)
	a.away = t < 34.0
	if t >= 34.0:
		_morvane(a, minf(t - 20.0, 99.0), ia)
		last[ia] = minf(t - 20.0, 99.0)
	if t > 122.0:
		_play(a, [[0, _p(a, {}), "h"], [10, _p(a, {"lean": -10.0, "head": 10.0, "hb": Vector2(-20, 56), "face": "hurt"}), "o"], [30, _p(a, {"lean": -14.0, "head": 6.0, "hb": Vector2(-24, 50), "face": "angry"}), "s"], [56, _p(a, {}), "s"]], t - 122.0)
	if _walk(b, t, 20, 104, 460.0): return
	# Abre los brazos, calcula a ojo y apunta
	var span := {"hf": Vector2(70, -30), "hb": Vector2(74, 34), "lean": 10.0, "head": 4.0}
	_play(b, [[0, _p(b, {}), "h"], [14, _p(b, span), "o"], [34, _p(b, Anims.full(span, {"hf": Vector2(80, -52), "hb": Vector2(82, 48)})), "s"], [54, _p(b, {"hf": Vector2(38, 6), "hb": Vector2(44, 20), "head": 20.0, "lean": 12.0}), "s"], [70, _p(b, {"hf": Vector2(38, 6), "hb": Vector2(48, 14), "head": 20.0, "lean": 12.0}), "s"], [86, _p(b, {}), "s"]], t - 104.0)
	if at(t, 118) or at(t, 138): Sfx.play("chain", 1.2, -8.0)


## Una reverencia larguísima. Él contesta con el mínimo movimiento posible.
func _kaze_toki(t: float) -> void:
	var stand := {"hip": Vector2(0, -85), "ff": Vector2(14, 0), "fb": Vector2(-14, 0), "hf": Vector2(4, 58), "hb": Vector2(14, 58), "lean": 0.0}
	_play(b, [[0, _p(b, {"face": "happy", "lean": 0.0}), "h"], [138, _p(b, {"face": "happy", "lean": 0.0}), "s"], [148, _p(b, {"lean": 0.0}), "s"], [162, _p(b, {"head": 7.0, "lean": 2.0}), "s"], [184, _p(b, {}), "s"]], t)
	if at(t, 150):
		Sfx.play("zap_earth", 0.6, -4.0)
		for k in 5: fx._puff(b.f.pos + Vector2(k * 14 - 28, -230), Vector2(0, 1.5), 9.0)
	if _walk(a, t, 1, 74, 520.0): return
	var bow := Anims.full(stand, {"lean": 44.0, "head": 20.0, "hf": Vector2(20, 48), "hb": Vector2(28, 48), "face": "happy"})
	_play(a, [[0, _p(a, {}), "h"], [14, _p(a, stand), "o"], [32, _p(a, bow), "s"], [90, _p(a, bow), "s"], [104, _p(a, stand), "s"], [116, _p(a, {}), "s"]], t - 74.0)
	if int(t) % 7 == 0: fx.add({"kind": "petal", "pos": a.f.pos + Vector2(randf_range(-120, 120), -300), "vel": Vector2(-1.0, 2.8), "size": randf_range(7, 11), "life": 80, "drag": 1.0, "col": a.puppet.pal.glow, "spin": 0.06})
