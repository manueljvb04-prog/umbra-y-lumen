class_name Entrance
extends RefCounted
## La llegada de cada personaje antes del primer asalto. Es puro teatro: mueve la
## vista, no al luchador, que ya está colocado en su sitio.

const LEN := 100

var fx: Fx
var battle: Battle
var last := [0, 0]


func _init(b: Battle) -> void:
	battle = b
	fx = b.fx


## t: frames desde que le toca entrar. Coloca la vista y suelta los efectos a su hora.
func step(i: int, t: int) -> void:
	var v := battle.views[i]
	if t > LEN + 4:
		v.release()
		last[i] = t
		return
	v.staged = true
	v.away = t < 1
	v.shift = Vector2.ZERO
	if t >= 1:
		call("_" + v.f.data.key, v, float(t), i)
	last[i] = t


func _cue(i: int, t: float, at: int) -> bool:
	return last[i] < at and t >= at


func _p(v: FighterView, d: Dictionary) -> Dictionary:
	return Anims.full(v.f.data.anims.idle.keys[0][1], d)


func _play(v: FighterView, keys: Array, t: float) -> void:
	v.pose = v.sample({"keys": keys}, t)


func _aurelio(v: FighterView, t: float, i: int) -> void:
	# Entra andando, saluda con la espada y se cuadra
	var walk := 58.0
	if t < walk:
		v.shift.x = -v.f.facing * 470.0 * (1.0 - t / walk)
		v.pose = v.sample(v.f.data.anims.walk_f, t + 6.0)
		return
	var up := _p(v, {"hf": Vector2(30, -20), "sw": -90.0, "lean": -3.0, "hb": Vector2(-38, 40)})
	_play(v, [[0, _p(v, {}), "h"], [9, up, "o"], [20, Anims.full(up, {"face": "happy"}), "s"], [28, _p(v, {"hf": Vector2(56, 24), "sw": 36.0, "lean": 20.0, "face": "happy"}), "o"], [42, _p(v, {}), "s"]], t - walk)
	if _cue(i, t, 68):
		var tip: Vector2 = v.puppet.blade(v.pose, v.xform())[1]
		fx.add({"kind": "rays", "pos": tip, "size": 170.0, "life": 22, "col": Color("ffe08a")})
		fx.add({"kind": "spark4", "pos": tip, "size": 34.0, "life": 18, "col": Color("fff3c4"), "spin": 0.12})
		Sfx.play("cast_light", 1.3, -4.0)


func _morvane(v: FighterView, t: float, i: int) -> void:
	# Brota de un charco de sombra y suelta una carcajada
	var at := v.f.pos
	if _cue(i, t, 2):
		fx.add({"kind": "ring", "pos": at, "size": 150.0, "life": 34, "col": Color("8a4fc4"), "flat": true})
		Sfx.play("cast_dark", 0.8)
	if int(t) % 3 == 0 and t < 44:
		fx.add({"kind": "shadow", "pos": at + Vector2(randf_range(-70, 70), -6), "vel": Vector2(randf_range(-1, 1), -randf_range(3, 8)), "size": randf_range(12, 24), "life": 24, "col": Color("8a4fc4")})
	v.away = t < 14
	var flat := _p(v, {"sq": Vector2(1.5, 0.06), "lean": 0.0})
	var laugh := _p(v, {"hf": Vector2(-34, 6), "sw": 236.0, "lean": -14.0, "head": -16.0, "face": "shout", "hb": Vector2(60, 30)})
	_play(v, [[14, flat, "h"], [32, _p(v, {"sq": Vector2(0.86, 1.2), "lean": 4.0, "face": "angry"}), "o"], [42, _p(v, {"face": "smug"}), "s"], [54, laugh, "s"],
		[60, Anims.full(laugh, {"lean": -8.0, "sq": Vector2(1.05, 0.95)}), "s"], [66, laugh, "s"], [72, Anims.full(laugh, {"lean": -8.0, "sq": Vector2(1.05, 0.95)}), "s"], [78, laugh, "s"], [98, _p(v, {}), "s"]], t)
	if _cue(i, t, 32):
		battle.shake = 7.0
		fx.handle({"type": "slam", "pos": at})
		Sfx.play("huge", 0.7)
	for k in 3:
		if _cue(i, t, 54 + k * 9): Sfx.play("voz", 0.62 - k * 0.05, 2.0)


func _salitre(v: FighterView, t: float, i: int) -> void:
	# Un géiser lo escupe; aterriza, se sacude y saluda
	var at := v.f.pos
	if _cue(i, t, 4):
		fx.add({"kind": "geyser", "pos": at, "size": 1.0, "life": 34, "col": Color("4fb3b8")})
		fx._splash(at, 22, 18.0)
		Sfx.play("splash", 0.7, 2.0)
	v.away = t < 9
	if t < 44:
		var u := (t - 9.0) / 35.0
		v.shift.y = -920.0 * u * (1.0 - u) if u < 1.0 else 0.0
		v.pose = v.sample({"keys": [[1, _p(v, {"rot": -30.0, "hf": Vector2(30, -60), "sw": -60.0, "hb": Vector2(-50, -40), "ff": Vector2(30, -20), "fb": Vector2(-26, -30), "face": "shout"}), "h"], [35, _p(v, {"rot": -360.0, "hf": Vector2(20, -50), "hb": Vector2(-40, -40), "face": "shout"}), "s"]]}, t - 9.0)
		return
	if _cue(i, t, 44):
		battle.shake = 9.0
		fx.handle({"type": "slam", "pos": at})
		fx._splash(at, 12, 11.0)
		Sfx.play("land", 0.7)
	v.from_pose = _p(v, {})
	_play(v, [[0, _p(v, {"sq": Vector2(1.3, 0.72), "hip": Vector2(0, -50)}), "h"], [10, _p(v, {}), "o"], [20, _p(v, {"hb": Vector2(40, -84), "lean": -6.0, "face": "happy"}), "o"], [34, _p(v, {"hb": Vector2(54, -92), "lean": -8.0, "face": "happy"}), "s"], [52, _p(v, {}), "s"]], t - 44.0)


func _voltia(v: FighterView, t: float, i: int) -> void:
	# Llega tan deprisa que se pasa de largo
	var dir := v.f.facing
	v.away = t < 16
	if t < 34:
		v.shift.x = dir * lerpf(-900.0, 150.0, (t - 16.0) / 18.0)
		v.pose = v.sample(v.f.data.anims.run, t * 1.6 + 6.0)
		if int(t) % 2 == 0:
			v.ghosts.append([v.pose, v.xform(), 0])
			fx.add({"kind": "zig", "pos": v.f.pos + v.shift + Vector2(0, -randf_range(20, 170)), "vel": Vector2(-dir * 4.0, 0), "size": randf_range(18, 34), "life": 12, "col": Color("5aa2f5")})
	elif t < 58:
		var u := (t - 34.0) / 24.0
		v.shift.x = dir * 150.0 * (1.0 - u * u * (3.0 - 2.0 * u))
		v.pose = v.sample(v.f.data.anims.skid if t < 44 else v.f.data.anims.backdash, 2.0 if t < 44 else (t - 44.0))
		if int(t) % 3 == 0 and t < 46: fx._puff(v.f.pos + v.shift + Vector2(dir * 40, -6), Vector2(dir * 3.0, -1.0), 16.0)
	else:
		v.from_pose = _p(v, {})
		_play(v, [[8, _p(v, {"hf": Vector2(34, 6), "sw": -70.0, "ln": 60.0, "lean": -4.0, "face": "happy"}), "o"], [24, _p(v, {"hf": Vector2(36, 2), "sw": -64.0, "ln": 70.0, "lean": -6.0, "face": "happy"}), "s"], [40, _p(v, {}), "s"]], t - 58.0)
	if _cue(i, t, 16): Sfx.play("dash", 1.3)
	if _cue(i, t, 32): Sfx.play("blink", 0.9)
	if _cue(i, t, 64): Sfx.play("zap_volt", 1.2, -4.0)


func _toki(v: FighterView, t: float, i: int) -> void:
	# Cae del cielo como la estatua que es, y luego despierta
	var at := v.f.pos
	var statue := _p(v, {"lean": 0.0, "face": "happy"})
	v.away = t < 6
	if t < 28:
		var u := clampf((t - 6.0) / 22.0, 0.0, 1.0)
		v.shift.y = -900.0 * (1.0 - u * u)
		v.pose = statue
		return
	if _cue(i, t, 28):
		battle.shake = 17.0
		fx.handle({"type": "slam", "pos": at})
		fx._chunks(at + Vector2(0, -8), 16, 15.0, -PI * 0.5)
		Sfx.play("quake", 0.8, 3.0)
	if _cue(i, t, 66):
		fx.handle({"type": "stone", "pos": at + Vector2(0, -120)})
		Sfx.play("zap_earth", 0.9)
	v.from_pose = statue
	_play(v, [[0, Anims.full(statue, {"sq": Vector2(1.12, 0.88)}), "h"], [8, statue, "o"], [34, statue, "s"], [40, _p(v, {"hf": Vector2(-54, 10), "hb": Vector2(58, 4), "lean": -8.0, "face": "shout", "sq": Vector2(0.94, 1.07)}), "o"], [54, _p(v, {"hf": Vector2(-50, 14), "hb": Vector2(54, 8), "lean": -6.0, "face": "angry"}), "s"], [70, _p(v, {}), "s"]], t - 28.0)


func _flambe(v: FighterView, t: float, i: int) -> void:
	# Llega colgado de su trapecio, se suelta con un mortal y saluda
	var dir := v.f.facing
	var base := _p(v, {"hf": Vector2(20, -84), "hb": Vector2(-16, -84), "lean": 0.0, "hip": Vector2(0, -90), "prop": "none", "face": "happy", "sq": Vector2(0.95, 1.06)})
	v.bar = Vector2.ZERO
	if t < 40:
		var u := t / 40.0
		var s := u * u * (3.0 - 2.0 * u)
		v.shift = Vector2(-dir * 640.0 * (1.0 - s), -150.0 - 170.0 * pow(1.0 - 2.0 * u, 2.0) * (1.0 if u < 0.5 else 0.5))
		v.bar = v.f.pos + Vector2(-dir * 300.0, -1500)
		v.pose = Anims.full(base, {"rot": lerpf(40.0, -34.0, s), "ff": Vector2(20 - 30 * (1 - s), -10), "fb": Vector2(-4 - 30 * (1 - s), -12), "ffa": 40.0, "fba": 40.0})
	elif t < 60:
		var u := (t - 40.0) / 20.0
		v.shift.y = -235.0 * (1.0 - u) - 4.0 * 90.0 * u * (1.0 - u)
		v.pose = _p(v, {"rot": -34.0 - 326.0 * u, "ff": Vector2(40, -60), "fb": Vector2(10, -50), "lean": 24.0, "hf": Vector2(24, 40), "hb": Vector2(14, 44), "prop": "none", "face": "happy", "hip": Vector2(0, -92)})
	else:
		v.from_pose = _p(v, {"hip": Vector2(0, -56), "sq": Vector2(1.2, 0.8), "prop": "none"})
		var ta := _p(v, {"hf": Vector2(58, -58), "hb": Vector2(-58, -56), "lean": -8.0, "head": -10.0, "face": "happy"})
		_play(v, [[8, ta, "o"], [24, ta, "s"], [40, _p(v, {}), "s"]], t - 60.0)
	if _cue(i, t, 1): Sfx.play("trapeze", 0.8)
	if _cue(i, t, 60):
		fx.handle({"type": "land", "pos": v.f.pos})
		Sfx.play("land", 1.0, -4.0)
	if _cue(i, t, 66):
		for k in 12:
			fx.add({"kind": "tongue", "pos": v.f.pos + Vector2(-90 + k * 16, -4), "vel": Vector2(0, -randf_range(5, 11)), "size": randf_range(16, 28), "life": 26, "col": v.puppet.pal.glow})
		Sfx.play("cast_fire", 1.0)


func _fortuna(v: FighterView, t: float, i: int) -> void:
	# Una lluvia de naipes se arremolina, y cuando cae la última carta ella está debajo
	var at := v.f.pos
	v.away = t < 26
	if t < 34 and int(t) % 2 == 0:
		var a := t * 0.5
		fx.add({"kind": "frame", "pos": at + Vector2(cos(a) * 80, -110 + sin(a) * 110), "vel": Vector2(-sin(a), cos(a)) * 8.0, "size": randf_range(16, 24), "life": 24, "col": Color("fbf5e6"), "spin": 0.2})
	if _cue(i, t, 26):
		fx.add({"kind": "burst", "pos": at + Vector2(0, -110), "size": 120.0, "col": v.puppet.pal.glow, "life": 14})
		fx._chips(at + Vector2(0, -90), 14, 13.0)
	var toss := _p(v, {"hb": Vector2(44, -36), "head": -14.0, "lean": -6.0, "face": "happy"})
	_play(v, [[26, _p(v, {"hf": Vector2(40, -30), "sw": -90.0, "fan": 1.9, "sq": Vector2(0.92, 1.1)}), "h"], [38, _p(v, {"hf": Vector2(46, -10), "fan": 1.8}), "o"], [50, toss, "o"], [68, toss, "s"], [74, _p(v, {"hb": Vector2(46, -2), "face": "smug"}), "i"], [98, _p(v, {}), "s"]], t)
	# La moneda
	if t > 50 and t < 74:
		var u := (t - 50.0) / 24.0
		fx.add({"kind": "chip", "pos": at + Vector2(v.f.facing * 46, -176 - 480.0 * u * (1.0 - u)), "size": 12.0, "life": 2, "drag": 1.0, "seed": 2, "col": Color.WHITE})
	if _cue(i, t, 4): Sfx.play("shuffle", 0.9)
	if _cue(i, t, 50): Sfx.play("zap_light", 1.3, -6.0)
	if _cue(i, t, 74): Sfx.play("card")


func _misiva(v: FighterView, t: float, i: int) -> void:
	# Llega a la carrera con Remite mordiéndole los talones, lo despista y se cuadra
	var at := v.f.pos
	var dir := float(v.f.facing)
	var run := 44.0
	if t < run:
		v.shift.x = -dir * 620.0 * (1.0 - t / run)
		v.pose = v.sample(v.f.data.anims.run, t)
		v.pose = Anims.full(v.pose, {"face": "shout", "head": -8.0})
	else:
		var hop := _p(v, {"hip": Vector2(0, -92), "ff": Vector2(26, -44), "fb": Vector2(-22, -48), "hb": Vector2(50, -60), "hf": Vector2(-40, -40), "sw": -140.0, "face": "shout"})
		var salute := _p(v, {"hb": Vector2(34, -46), "head": -6.0, "lean": -5.0, "hip": Vector2(0, -83), "ff": Vector2(14, 0), "fb": Vector2(-14, 0)})
		v.from_pose = _p(v, {"lean": 24.0})
		_play(v, [[5, hop, "o"], [14, hop, "s"], [20, _p(v, {"sq": Vector2(1.14, 0.87)}), "i"], [30, salute, "o"], [44, salute, "s"], [56, _p(v, {}), "s"]], t - run)
		var u := clampf((t - run) / 20.0, 0.0, 1.0)
		v.shift.y = -4.0 * 105.0 * u * (1.0 - u)
	# El perro: por detrás de ella, y pasa de largo por debajo del salto
	var px := -dir * 800.0 + dir * t * 15.5
	if t < 104.0 and absf(px) < 900.0:
		fx.add({"kind": "pup", "pos": Vector2(at.x + px, 0), "size": 1.0, "life": 2, "drag": 1.0, "col": Color.WHITE, "seed": 1 if dir > 0 else 0})
	if int(t) % 6 == 0 and t < run: fx._sheets(at + v.shift + Vector2(-dir * 30, -120), 1, 6.0)
	if _cue(i, t, 6): Sfx.play("bark", 1.0, -2.0)
	if _cue(i, t, 20): Sfx.play("bark", 1.1, -2.0)
	if _cue(i, t, 48): Sfx.play("bark", 0.95)
	if _cue(i, t, 64):
		fx.handle({"type": "land", "pos": at})
		Sfx.play("land", 1.0, -4.0)
	if _cue(i, t, 76): Sfx.play("card")


func _lumen(v: FighterView, t: float, i: int) -> void:
	# Un rectángulo de luz se abre en el aire y él sale andando de la película
	var at := v.f.pos
	v.away = t < 22
	if _cue(i, t, 2): Sfx.play("cast_light", 0.7)
	if t < 60 and int(t) % 4 == 0:
		fx.add({"kind": "frame", "pos": at + Vector2(randf_range(-90, 90), -randf_range(20, 260)), "vel": Vector2(0, -2.5), "size": randf_range(12, 22), "life": 26, "col": v.puppet.pal.glow, "spin": 0.08})
	if _cue(i, t, 14):
		fx.add({"kind": "rays", "pos": at + Vector2(0, -140), "size": 330.0, "life": 44, "col": v.puppet.pal.glow})
	var thin := _p(v, {"sq": Vector2(0.05, 1.2), "face": "smug"})
	var bow := _p(v, {"lean": 40.0, "head": 12.0, "hf": Vector2(-44, 20), "hb": Vector2(60, 16), "hip": Vector2(-6, -76), "face": "happy"})
	_play(v, [[22, thin, "h"], [32, _p(v, {"sq": Vector2(1.12, 0.95), "face": "smug"}), "o"], [40, _p(v, {}), "s"], [56, bow, "o"], [70, bow, "s"], [84, _p(v, {"face": "smug"}), "s"], [98, _p(v, {}), "s"]], t)
	if _cue(i, t, 28): Sfx.play("cut", 0.8)


## Umbra no entra: se levanta a mitad del combate.
func _umbra(v: FighterView, _t: float, _i: int) -> void:
	v.away = false


func _filomena(v: FighterView, t: float, i: int) -> void:
	# Entra arrastrando al muñeco inerte; un tirón y él despierta, saluda y se queja
	var dv: DollView = battle.dolls[i]
	var walk := 46.0
	var limp: Dictionary = dv.d.data.anims.limp.keys[2][1]
	var stand: Dictionary = dv.d.data.anims.idle.keys[0][1]
	dv.staged = true
	if t < walk:
		v.shift.x = -v.f.facing * 430.0 * (1.0 - t / walk)
		dv.shift = Vector2(v.shift.x - v.f.facing * 26.0, 0)
		v.pose = v.sample(v.f.data.anims.walk_f, t + 6.0)
		dv.pose = Anims.full(limp, {"head": limp.head + sin(t * 0.5) * 10.0})
		return
	var u := t - walk
	var tug := _p(v, {"hb": Vector2(40, -66), "lean": -10.0, "hip": Vector2(0, -86), "face": "smug"})
	var bow := _p(v, {"lean": 30.0, "head": 10.0, "hf": Vector2(50, 40), "sw": 20.0, "fan": 1.0, "hip": Vector2(-4, -70), "ff": Vector2(34, 0), "face": "happy"})
	_play(v, [[0, _p(v, {}), "h"], [7, tug, "o"], [16, _p(v, {}), "s"], [28, bow, "o"], [38, bow, "s"], [52, _p(v, {}), "s"]], u)
	var hop := clampf((u - 5.0) / 13.0, 0.0, 1.0)
	dv.shift = Vector2(-v.f.facing * 26.0 * (1.0 - hop), -120.0 * 4.0 * hop * (1.0 - hop))
	dv.pose = FighterView.at_time({"keys": [[5, limp, "h"], [11, Anims.full(stand, {"hf": Vector2(50, -40), "hb": Vector2(-46, -40), "ff": Vector2(36, -16), "fb": Vector2(-36, -16), "face": "shout"}), "o"], [18, Anims.full(stand, {"sq": Vector2(1.15, 0.85), "face": "shout"}), "i"], [28, Anims.full(stand, {"lean": 46.0, "head": 20.0, "hf": Vector2(40, 40), "hb": Vector2(-40, 10)}), "o"],
		[36, Anims.full(stand, {"lean": -14.0, "head": -12.0, "hf": Vector2(-22, 26), "hb": Vector2(-10, 26), "face": "angry"}), "s"], [52, stand, "s"]]}, u, limp)
	if _cue(i, t, 52): Sfx.play("order_doll")
	if _cue(i, t, 64):
		Sfx.play("zap_wood", 0.9)
		for k in 4: fx._puff(dv.d.pos + Vector2(k * 12 - 18, -6), Vector2(k * 2 - 3, -1), 13.0)


func _kaze(v: FighterView, t: float, i: int) -> void:
	# Un remolino de pétalos la descubre meditando. Se levanta, saluda y se pone en guardia
	var at := v.f.pos
	if int(t) % 2 == 0 and t < 26:
		var a := t * 0.55
		fx.add({"kind": "petal", "pos": at + Vector2(cos(a) * 90, -80 + sin(a) * 90), "vel": Vector2(-sin(a), cos(a)) * 9.0, "size": randf_range(9, 15), "life": 30, "col": v.puppet.pal.glow, "spin": 0.1})
	v.away = t < 10
	var seat := _p(v, {"hip": Vector2(-6, -30), "lean": 0.0, "ff": Vector2(24, -2), "ffa": 60.0, "fb": Vector2(-34, -2), "fba": 60.0, "hf": Vector2(16, 48), "hb": Vector2(30, 48), "face": "happy"})
	var stand := _p(v, {"hip": Vector2(0, -85), "ff": Vector2(14, 0), "fb": Vector2(-14, 0), "hf": Vector2(4, 58), "hb": Vector2(14, 58), "lean": 0.0})
	_play(v, [[10, seat, "h"], [34, seat, "s"], [48, stand, "o"], [58, Anims.full(stand, {"lean": 36.0, "head": 18.0, "hf": Vector2(20, 50), "hb": Vector2(28, 50), "face": "happy"}), "s"], [66, stand, "s"], [74, _p(v, {"sq": Vector2(1.08, 0.94), "face": "shout"}), "i"], [98, _p(v, {}), "s"]], t)
	if _cue(i, t, 6): Sfx.play("sway", 0.7)
	if _cue(i, t, 74):
		fx.add({"kind": "ring", "pos": at + Vector2(0, -4), "size": 190.0, "life": 20, "col": v.puppet.pal.glow, "flat": true})
		fx._blossom(at + Vector2(0, -20), 16, 12.0)
		battle.shake = 6.0
		Sfx.play("kiai", 1.0)


func _osario(v: FighterView, t: float, i: int) -> void:
	# Sale de su propia tumba, con las cadenas detrás
	var at := v.f.pos
	if _cue(i, t, 2):
		fx.add({"kind": "grave", "pos": at, "size": 1.0, "life": 92, "col": Color("7fd374")})
		Sfx.play("bones", 0.7)
	if int(t) % 4 == 0 and t < 70:
		fx.add({"kind": "wisp", "pos": at + Vector2(randf_range(-60, 60), -4), "vel": Vector2(0, -randf_range(3, 7)), "size": randf_range(8, 15), "life": 26, "col": Color("7fd374")})
	v.away = t < 20
	var low := _p(v, {"sq": Vector2(0.9, 0.06), "hf": Vector2(40, -70), "hb": Vector2(-34, -70), "lean": 0.0})
	_play(v, [[20, low, "h"], [50, _p(v, {"sq": Vector2(0.95, 1.08), "hf": Vector2(44, -74), "hb": Vector2(-44, -70), "lean": -6.0, "head": -8.0, "face": "shout"}), "o"], [62, _p(v, {"hf": Vector2(30, 40), "hb": Vector2(26, 44), "lean": 30.0, "head": 14.0}), "s"], [78, _p(v, {"hf": Vector2(30, 40), "hb": Vector2(26, 44), "lean": 28.0, "head": 14.0}), "s"], [98, _p(v, {}), "s"]], t)
	if _cue(i, t, 24): Sfx.play("cast_soul", 0.8)
	if _cue(i, t, 54): Sfx.play("chain", 0.8)
