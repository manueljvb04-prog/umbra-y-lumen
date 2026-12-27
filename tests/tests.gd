extends Node
## Pruebas sin gráficos. Uso:
##   godot --headless --path . res://tests/tests.tscn -- rules|new|frames|trials|arcade|boss|solve <quién>|probe|flow|net [semilla]|lobby host/join|soak [semilla] [-v]

const F := 1 << 16
const B := 1 << 17
var fails := 0
var checks := 0


const ALL := ["aurelio", "morvane", "salitre", "voltia", "toki", "osario", "flambe", "kaze", "filomena", "fortuna", "misiva"]


func _ready() -> void:
	# Nunca tocar los ajustes reales del jugador.
	Prefs.enabled = false
	Prefs._file = ConfigFile.new()
	Controls.load_binds()
	Prefs.write("acceso", "avisado", true)
	var args := OS.get_cmdline_user_args()
	var what: String = args[0] if args.size() > 0 else "rules"
	match what:
		"rules": rules()
		"soak": soak(int(args[1]) if args.size() > 1 else 1, int(args[2]) if args.size() > 2 and args[2].is_valid_int() else 0)
		"frames": frames()
		"new": novelties()
		"solve": solve(args[1])
		"probe": probe(args[1], args.slice(2))
		"trials": trials()
		"arcade": arcade()
		"luck": gamble()
		"mail": post()
		"alive": alive()
		"supers": supers()
		"extras": await extras()
		"chaos": chaos(int(args[1]) if args.size() > 1 else 0)
		"boss": boss(int(args[1]) if args.size() > 1 else 1)
		"training": training()
		"tower": await tower()
		"climb": climb(int(args[1]), int(args[2]), args[3] if args.size() > 3 and not args[3].begins_with("-") else "")
		"flow": await flow()
		"net": net(int(args[1]) if args.size() > 1 else 1)
		"lobby": await lobby(args[1])
	_sweep()
	print("%s: %d comprobaciones, %d fallos" % [what, checks, fails])
	get_tree().quit(1 if fails else 0)


## Borra las carpetas temporales de esta prueba.
func _sweep() -> void:
	for dir: String in [Grabacion.folder(), Hemeroteca.folder()]:
		if dir.begins_with("user://") or not DirAccess.dir_exists_absolute(dir): continue
		for f in DirAccess.get_files_at(dir): DirAccess.remove_absolute(dir.path_join(f))
		DirAccess.remove_absolute(dir)


func ok(cond: bool, text: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("  FALLO: ", text)


func new_match(a := "aurelio", b := "morvane", gap := 150.0) -> Match:
	var m := Match.new()
	m.setup(CharacterData.load_by_key(a), CharacterData.load_by_key(b))
	m._begin_fight()
	m.fighters[0].pos.x = -gap / 2
	m.fighters[1].pos.x = gap / 2
	return m


func bits(f: Fighter, rel: int) -> int:
	var out := rel & 0xFFFF
	if rel & F: out |= Controls.RIGHT if f.facing > 0 else Controls.LEFT
	if rel & B: out |= Controls.LEFT if f.facing > 0 else Controls.RIGHT
	return out


## script: [[bits p1, bits p2, frames], ...]
func play(m: Match, script: Array, each := Callable()) -> void:
	for s: Array in script:
		for i in int(s[2]):
			m.tick(bits(m.fighters[0], s[0]), bits(m.fighters[1], s[1]))
			if each.is_valid():
				each.call()


func rules() -> void:
	var D := Controls.DOWN
	var U := Controls.UP
	for who: String in ALL:
		# Cada normal y especial sale con su entrada.
		for t: Array in [
			[[[Controls.L, 0, 1]], "5L"], [[[D | Controls.L, 0, 1]], "2L"], [[[Controls.M, 0, 1]], "5M"],
			[[[D | Controls.H, 0, 1]], "2H"], [[[F | Controls.H, 0, 1]], "6H"], [[[Controls.U, 0, 1]], "U"], [[[Controls.H, 0, 1]], "5H"],
			[[[D, 0, 3], [D | F, 0, 3], [F, 0, 2], [F | Controls.L, 0, 1]], "236L"],
			[[[F, 0, 3], [D, 0, 3], [D | F, 0, 2], [D | F | Controls.H, 0, 1]], "623H"],
			[[[D, 0, 3], [D | B, 0, 3], [B, 0, 2], [B | Controls.M, 0, 1]], "214M"],
			[[[F, 0, 12], [D, 0, 3], [D | F, 0, 3], [F, 0, 2], [F | Controls.M, 0, 1]], "236M"],
			[[[Controls.THROW, 0, 1]], "throw"], [[[Controls.L | Controls.M, 0, 1]], "throw"],
			[[[Controls.L, 0, 1], [Controls.L | Controls.M, 0, 2]], "throw"]]:
			var m := new_match(who, "morvane", 700)
			if t[1] == "U" and m.fighters[0].doll:
				continue              # su Único son las riendas del muñeco
			play(m, t[0])
			play(m, [[0, 0, 1]])
			var mv := m.fighters[0].move
			ok(mv != null and mv.id == t[1], "%s: entrada de %s dio %s" % [who, t[1], mv.id if mv else "nada"])
		# Super con y sin medidor
		var ms := new_match(who, "aurelio", 200)
		play(ms, [[D, 0, 2], [D | F, 0, 2], [F, 0, 2], [D, 0, 2], [D | F, 0, 2], [F, 0, 1], [F | Controls.H, 0, 2]])
		ok(ms.fighters[0].move != null and ms.fighters[0].move.id == "236H", who + ": super sin medidor da 236")
		ms = new_match(who, "aurelio", 200)
		ms.fighters[0].meter = 100
		var hp0 := ms.fighters[1].hp
		play(ms, [[D, 0, 2], [D | F, 0, 2], [F, 0, 2], [D, 0, 2], [D | F, 0, 2], [F, 0, 1], [F | Controls.H, 0, 1], [0, 0, 190]])
		ok(hp0 - ms.fighters[1].hp > 180, "%s: daño del super %d" % [who, hp0 - ms.fighters[1].hp])
		ok(ms.fighters[0].meter < 75, who + ": el super gasta medidor")
		# Todos los movimientos terminan y vuelven a neutro.
		for id: String in CharacterData.load_by_key(who).moves:
			var mt := new_match(who, "aurelio", 1000)
			var f := mt.fighters[0]
			f.meter = 100
			if id.begins_with("j"):
				f.pos.y = -260
				f.set_state(Fighter.St.AIR)
			f.start_move(id)
			play(mt, [[0, 0, 170]])
			ok(f.state == Fighter.St.IDLE, "%s %s acaba en estado %d" % [who, id, f.state])
			ok(CharacterData.load_by_key(who).anims.has(f.data.moves[id].anim), "%s sin animación %s" % [who, id])
		# Movimiento aéreo
		var ma := new_match(who, "aurelio", 900)
		var fa := ma.fighters[0]
		play(ma, [[U, 0, 5], [0, 0, 8]])
		ok(fa.airborne(), who + ": salta")
		play(ma, [[U, 0, 2]])
		ok(fa.air_jumps == fa.data.air_jumps - 1, who + ": doble salto")
		play(ma, [[0, 0, 4], [F, 0, 2], [0, 0, 2], [F, 0, 2]])
		ok(fa.state == Fighter.St.AIRDASH, who + ": airdash con 66")
		play(ma, [[0, 0, 24], [F, 0, 2], [0, 0, 2], [F, 0, 2]])
		ok((fa.state == Fighter.St.AIRDASH) == (fa.data.air_dashes > 1), who + ": número de airdashes por salto")
		# Airdash instantáneo 9-5-6
		var mi := new_match(who, "aurelio", 900)
		play(mi, [[U | F, 0, 5], [0, 0, 2], [F, 0, 3]])
		ok(mi.fighters[0].state == Fighter.St.AIRDASH, who + ": IAD 956")
		# Carrera y backdash
		var mr := new_match(who, "aurelio", 900)
		play(mr, [[F, 0, 2], [0, 0, 2], [F, 0, 6]])
		ok(mr.fighters[0].state == Fighter.St.RUN, who + ": correr 66")
		mr = new_match(who, "aurelio", 900)
		play(mr, [[B, 0, 2], [0, 0, 2], [B, 0, 3]])
		ok(mr.fighters[0].state == Fighter.St.BACKDASH and mr.fighters[0].invulnerable(), who + ": backdash invencible")

	# Bloqueo alto / bajo
	for t: Array in [["5M", B, true], ["5M", B | D, true], ["2L", B, false], ["2L", B | D, true],
			["6H", B, true], ["6H", B | D, false], ["5M", 0, false]]:
		var m := new_match("aurelio", "morvane", 120)
		m.fighters[0].start_move(t[0])
		var hp := m.fighters[1].hp
		play(m, [[0, t[1], 34]])
		ok((m.fighters[1].hp == hp) == t[2], "bloqueo de %s con %d" % [t[0], t[1]])
	# Agarre: gana al bloqueo en neutro y se puede escapar
	var mg := new_match("aurelio", "morvane", 100)
	play(mg, [[Controls.THROW, B, 2], [0, B, 60]])
	ok(mg.fighters[1].hp < 950, "el agarre vence a bloquear")
	mg = new_match("aurelio", "morvane", 100)
	play(mg, [[Controls.THROW, 0, 2], [0, 0, 6], [0, Controls.THROW, 2], [0, 0, 40]])
	ok(mg.fighters[1].hp == 950, "escape de agarre")
	# Gatling 5L > 5M > 5H > 236 es un combo
	var top := [0]
	for who: String in ALL:
		var mc := new_match(who, "aurelio", 110)
		top[0] = 0
		var see := func() -> void: top[0] = maxi(top[0], mc.fighters[1].combo_hits)
		play(mc, [[Controls.L, 0, 2], [0, 0, 8], [Controls.M, 0, 2], [0, 0, 14], [Controls.H, 0, 2], [0, 0, 20], [D, 0, 1], [D | (F if who in ["voltia", "flambe", "misiva"] else B), 0, 1], [F if who in ["voltia", "flambe", "misiva"] else B, 0, 1], [(F if who in ["voltia", "flambe", "misiva"] else B) | Controls.L, 0, 2], [0, 0, 60]], see)
		ok(top[0] >= (3 if who in ["osario", "filomena"] else 4), "%s: gatling de 4 golpes, salieron %d" % [who, top[0]])
		# 2H, salto cancelado, jM, jH
		var mj := new_match(who, "aurelio", 110)
		top[0] = 0
		see = func() -> void: top[0] = maxi(top[0], mj.fighters[1].combo_hits)
		play(mj, [[D | Controls.H, 0, 2], [0, 0, 14], [U | F, 0, 12], [F, 0, 8], [Controls.M, 0, 2], [0, 0, 12], [Controls.H, 0, 2], [0, 0, 60]], see)
		ok(top[0] >= 2, "%s: combo aéreo, salieron %d" % [who, top[0]])
	# Pulsar 2H en el hitstop y soltar abajo antes de que acabe debe dar 2H, no 5H
	var mb := new_match("aurelio", "morvane", 110)
	var got := [""]
	play(mb, [[Controls.M, 0, 2], [0, 0, 7], [D | Controls.H, 0, 2], [0, 0, 12]], func() -> void: got[0] = mb.fighters[0].move.id if mb.fighters[0].move else got[0])
	ok(got[0] == "2H", "buffer con dirección en hitstop: " + got[0])
	# Lo mismo con un especial completo: 5H y 236 dentro del hitstop
	mb = new_match("aurelio", "morvane", 110)
	var mb2 := mb
	var seen := {}
	play(mb2, [[Controls.H, 0, 2], [0, 0, 9], [D, 0, 2], [D | F, 0, 2], [F | Controls.L, 0, 1], [0, 0, 20]], func() -> void:
		if mb2.fighters[0].move: seen[mb2.fighters[0].move.id] = true)
	ok(seen.has("236L"), "especial guardado en hitstop: " + str(seen.keys()))
	# El 623 M atraviesa un ataque
	var md := new_match("aurelio", "morvane", 120)
	md.fighters[1].start_move("5M")
	play(md, [[0, 0, 5]])
	md.fighters[0].start_move("623M")
	play(md, [[0, 0, 20]])
	ok(md.fighters[0].hp == 1000 and md.fighters[1].hp < 950, "623M invencible")
	ok(md.fighters[1].counter_hit, "counter hit registrado")
	# Armadura de la Embestida
	var mz := new_match("morvane", "aurelio", 210)
	mz.fighters[0].start_move("214L")
	play(mz, [[0, 0, 3]])
	mz.fighters[1].start_move("5M")
	play(mz, [[0, 0, 40]])
	ok(mz.fighters[0].hp < 950 and mz.fighters[1].hp < 1000, "armadura del 214L aguanta y conecta")
	# Corte de Tinta
	var mk := new_match("aurelio", "morvane", 120)
	mk.fighters[0].meter = 60
	play(mk, [[Controls.H, 0, 2], [0, 0, 14], [Controls.CANCEL, 0, 2], [0, 0, 16]])
	ok(mk.fighters[0].meter < 25 and mk.fighters[0].actionable(), "corte de tinta")
	# Choque de proyectiles
	var mp := new_match("aurelio", "aurelio", 700)
	mp.fighters[0].start_move("236M")
	mp.fighters[1].start_move("236M")
	play(mp, [[0, 0, 80]])
	ok(mp.fighters[0].hp == 1000 and mp.fighters[1].hp == 1000 and mp.projectiles.is_empty(), "los soles se anulan")
	# Los supers y rebotes contra la esquina no sacan a nadie del escenario
	var me := new_match("morvane", "aurelio", 120)
	me.fighters[0].pos.x = 800
	me.fighters[1].pos.x = 930
	me.fighters[0].start_move("214H")
	play(me, [[0, 0, 90]], func() -> void: ok(absf(me.fighters[1].pos.x) <= Match.WALL, "dentro del escenario"))
	# K.O. y partida completa
	var mo := new_match("aurelio", "morvane", 120)
	for r in 2:
		mo.fighters[1].hp = 10
		mo.fighters[0].pos.x = -60
		mo.fighters[1].pos.x = 60
		play(mo, [[Controls.M, 0, 2], [0, 0, 60]])
		ok(mo.wins[0] == r + 1, "ronda ganada %d" % (r + 1))
		play(mo, [[0, 0, 340]])
	ok(mo.phase == Match.Phase.MATCH_END and mo.match_winner == 0, "fin de partida")
	# Tiempo agotado
	var mt2 := new_match()
	mt2.fighters[0].hp = 500
	mt2.timer = 2
	play(mt2, [[0, 0, 4]])
	ok(mt2.round_winner == 1, "victoria por tiempo")


## Entrada con movimiento: "236", "214", "623", "63214" + botón.
func _cmd(m: String, b: int) -> Array:
	var D := Controls.DOWN
	var seq: Array = {"236": [D, D | F, F], "214": [D, D | B, B], "623": [F, D, D | F], "63214": [F, D | F, D, D | B, B],
		"super": [D, D | F, F, D, D | F, F]}[m]
	var out: Array = []
	for d: int in seq: out.append([d, 0, 2])
	out.append([seq[-1] | b, 0, 2])
	return out


func novelties() -> void:
	var D := Controls.DOWN
	var U := Controls.UP
	# Supersalto: más alto, sin doble salto, y solo si se toca abajo antes
	for who: String in ALL:
		var tops: Array = []
		for pre: Array in [[], [[D, 0, 2]]]:
			var m := new_match(who, "aurelio", 900)
			var top := [0.0]
			play(m, pre + [[U, 0, 6], [0, 0, 60]], func() -> void: top[0] = minf(top[0], m.fighters[0].pos.y))
			tops.append(-top[0])
		ok(tops[1] > tops[0] * 1.5, "%s: supersalto %d frente a %d" % [who, tops[1], tops[0]])
		var ms := new_match(who, "aurelio", 900)
		play(ms, [[D, 0, 2], [U, 0, 6], [0, 0, 10], [U, 0, 3]])
		ok(ms.fighters[0].super_jump and ms.fighters[0].vel.y > -26 and ms.fighters[0].air_jumps == 0, who + ": supersalto sin doble salto")
	# Normales nuevos con su entrada
	for t: Array in [["morvane", D | F | Controls.H, "3H"], ["aurelio", B | Controls.M, "4M"], ["aurelio", D | F | Controls.H, "2H"], ["morvane", B | Controls.M, "5M"]]:
		var m := new_match(t[0], "salitre", 700)
		play(m, [[t[1], 0, 2]])
		ok(m.fighters[0].move != null and m.fighters[0].move.id == t[2], "%s: sale %s" % [t[0], t[2]])
	var mj := new_match("morvane", "aurelio", 60)
	play(mj, [[U, 0, 6], [0, 0, 16], [D | Controls.H, 0, 2]])
	ok(mj.fighters[0].move != null and mj.fighters[0].move.id == "j2H", "j2H de Morvane")
	play(mj, [[0, 0, 30]])
	ok(mj.fighters[1].hp < 1000, "j2H golpea debajo")
	# 3H: bajo y derriba. 4M: llega lejísimos. 214M: derriba
	var m3 := new_match("morvane", "aurelio", 220)
	m3.fighters[0].start_move("3H")
	play(m3, [[0, B, 45]])
	ok(m3.fighters[1].hp < 1000, "3H hay que bloquearlo agachado")
	for t: Array in [["morvane", "3H", 220], ["aurelio", "214M", 200]]:
		var m := new_match(t[0], "aurelio", t[2])
		var down := [false]
		m.fighters[0].start_move(t[1])
		# El rival machaca botones: aun así no puede recuperarse en el aire
		for i in 110:
			m.tick(0, Controls.L if i > 45 and i % 4 < 2 else 0)
			down[0] = down[0] or m.fighters[1].state == Fighter.St.DOWN
		ok(down[0], "%s %s derriba" % [t[0], t[1]])
	var m4 := new_match("aurelio", "morvane", 330)
	m4.fighters[0].start_move("4M")
	play(m4, [[0, 0, 20]])
	ok(m4.fighters[1].hp < 950, "4M alcanza a 330")
	m4 = new_match("aurelio", "morvane", 330)
	m4.fighters[0].start_move("5M")
	play(m4, [[0, 0, 20]])
	ok(m4.fighters[1].hp == 950, "5M no llega tan lejos")
	# Égida: desvía golpe, proyectil y super; el agarre la vence
	for t: Array in [["5H", 150.0], ["236M", 400.0]]:
		var m := new_match("aurelio", "morvane", t[1])
		var got := [false]
		m.fighters[1].start_move(t[0])
		for i in 80:
			var hit: bool = (t[0] == "5H" and m.fighters[1].frame == 8) or (t[0] != "5H" and not m.projectiles.is_empty() and m.projectiles[0].age == 12)
			m.tick(Controls.U if hit else 0, 0)
			for e in m.take_events(): got[0] = got[0] or e.type == "parry"
		ok(got[0] and m.fighters[0].hp == 1000, "Égida desvía " + t[0])
	var mg := new_match("aurelio", "morvane", 100)
	mg.fighters[0].start_move("U")
	play(mg, [[0, 0, 2]])
	mg.fighters[1].start_move("throw")
	play(mg, [[0, 0, 40]])
	ok(mg.fighters[0].hp < 1000, "el agarre vence a la Égida")
	# Hambre: cuesta vida, sube el daño y la recupera, y se acaba
	var dm: Array = []
	for fed: bool in [false, true]:
		var m := new_match("morvane", "aurelio", 700)
		if fed:
			play(m, [[Controls.U, 0, 2], [0, 0, 40]])
			ok(m.fighters[0].hp == 900 and m.fighters[0].power > 0, "Hambre cuesta 50 de vida")
		m.fighters[1].pos.x = m.fighters[0].pos.x + 150
		var before := m.fighters[0].hp
		play(m, [[Controls.H, 0, 2], [0, 0, 30]])
		dm.append(1000 - m.fighters[1].hp)
		if fed:
			ok(m.fighters[0].hp > before, "Hambre roba vida")
			play(m, [[0, 0, 440]])
			ok(m.fighters[0].power == 0, "Hambre se acaba")
	ok(dm[1] > dm[0], "Hambre pega más: %s" % [dm])
	# Charco: tres distancias
	for t: Array in [[0, 235.0], [F, 430.0], [B, 0.0]]:
		var m := new_match("salitre", "aurelio", 700)
		var x := m.fighters[0].pos.x
		play(m, [[Controls.U | t[0], 0, 2], [t[0], 0, 16]])
		var at := m.fighters[0].puddle_x - x
		ok(m.fighters[0].puddle_time > 0 and absf(at - t[1]) < 35.0, "charco a %d: %d" % [t[1], at])
	# Quien lo pisa anda más despacio y no corre, pero puede saltar; a Salitre no le afecta
	var far: Array = []
	for wet: bool in [false, true]:
		var m := new_match("salitre", "aurelio", 700)
		if wet:
			m.fighters[0].puddle_x = m.fighters[1].pos.x
			m.fighters[0].puddle_time = 500
		var x := m.fighters[1].pos.x
		play(m, [[0, F, 12]])
		far.append(absf(m.fighters[1].pos.x - x))
	ok(far[1] < far[0] * 0.55, "charco frena: %d frente a %d" % [far[1], far[0]])
	var mu := new_match("salitre", "aurelio", 700)
	mu.fighters[0].puddle_x = mu.fighters[1].pos.x
	mu.fighters[0].puddle_time = 500
	var ran := [false]
	play(mu, [[0, F, 2], [0, 0, 2], [0, F, 8]], func() -> void: ran[0] = ran[0] or mu.fighters[1].state == Fighter.St.RUN)
	ok(not ran[0], "no se puede correr en el charco")
	play(mu, [[0, U | F, 8]])
	ok(mu.fighters[1].airborne(), "se puede salir saltando")
	mu = new_match("salitre", "aurelio", 700)
	mu.fighters[0].puddle_x = mu.fighters[0].pos.x
	mu.fighters[0].puddle_time = 500
	play(mu, [[F, 0, 2], [0, 0, 2], [F, 0, 6]])
	ok(mu.fighters[0].state == Fighter.St.RUN, "Salitre corre por su charco")
	# Entrar corriendo en el charco te frena en seco
	mu = new_match("salitre", "voltia", 900)
	mu.fighters[0].puddle_x = mu.fighters[1].pos.x - 260
	mu.fighters[0].puddle_time = 500
	play(mu, [[0, F, 2], [0, 0, 2], [0, F, 26]])
	ok(mu.fighters[1].state != Fighter.St.RUN and mu.fighters[1].soaked(), "correr hacia el charco te atasca")
	# Zambullida: sale por el charco, golpea a quien esté encima, y lo gasta
	for on_it: bool in [true, false]:
		var m := new_match("salitre", "aurelio", 800)
		m.fighters[0].puddle_x = m.fighters[1].pos.x - (20.0 if on_it else 300.0)
		m.fighters[0].puddle_time = 500
		var goal := m.fighters[0].puddle_x
		play(m, [[Controls.U, 0, 2], [0, 0, 22]])
		ok(absf(m.fighters[0].pos.x - goal) < 60.0 and m.fighters[0].puddle_time == 0, "la zambullida sale por el charco")
		play(m, [[0, 0, 60]])
		ok((m.fighters[1].hp < 1000) == on_it, "géiser con el rival encima: %s" % on_it)
	mu = new_match("salitre", "aurelio", 800)
	mu.fighters[0].puddle_x = mu.fighters[1].pos.x
	mu.fighters[0].puddle_time = 500
	mu.fighters[0].start_move("UD")
	play(mu, [[0, B, 60]])
	ok(mu.fighters[1].hp > 985, "el géiser se bloquea")
	mu = new_match("salitre", "aurelio", 150)
	mu.fighters[0].puddle_x = -500.0
	mu.fighters[0].puddle_time = 500
	mu.fighters[0].start_move("UD")
	play(mu, [[0, 0, 4]])
	mu.fighters[1].start_move("5M")
	play(mu, [[0, 0, 50]])
	ok(mu.fighters[0].hp == 1050 and mu.fighters[0].pos.x < -350, "bajo el agua no le pegan")
	mu = new_match("salitre", "aurelio", 900)
	play(mu, [[Controls.U, 0, 2], [0, 0, 570]])
	ok(mu.fighters[0].puddle_time == 0, "el charco se seca")
	play(mu, [[Controls.U, 0, 2]])
	ok(mu.fighters[0].move != null and mu.fighters[0].move.id == "U", "y se puede poner otro")
	# Red: atrapa y da tiempo a seguir el combo
	var mn := new_match("salitre", "morvane", 330)
	var seen := {"trap": false, "max": 0}
	var watch := func() -> void:
		seen.trap = seen.trap or mn.fighters[1].trapped
		seen.max = maxi(seen.max, mn.fighters[1].combo_hits)
	play(mn, _cmd("236", Controls.M) + [[0, 0, 40]], watch)
	ok(seen.trap, "la red atrapa")
	play(mn, [[F, 0, 2], [0, 0, 2], [F, 0, 14], [Controls.M, 0, 2], [0, 0, 20], [Controls.H, 0, 2], [0, 0, 40]], watch)
	ok(seen.max >= 3, "combo tras la red: %d golpes" % seen.max)
	# Red bloqueada no atrapa; red en el aire deja al rival enredado en el suelo
	mn = new_match("salitre", "aurelio", 330)
	seen.trap = false
	for i in 90:
		var step: Array = [0]
		if i == 0: mn.fighters[0].start_move("236M")
		mn.tick(step[0], bits(mn.fighters[1], B))
		seen.trap = seen.trap or mn.fighters[1].trapped
	ok(not seen.trap and mn.fighters[1].hp >= 990, "la red se bloquea")
	# Anzuelo: de lejos y atrae
	var mh := new_match("salitre", "aurelio", 560)
	play(mh, _cmd("214", Controls.M) + [[0, 0, 60]])
	var gap := absf(mh.fighters[0].pos.x - mh.fighters[1].pos.x)
	ok(mh.fighters[1].hp < 1000 and gap < 190, "el anzuelo trae al rival: quedan a %d" % gap)
	# Remolino: gana al bloqueo en neutro, falla contra un salto; el normal no se confunde
	var mr := new_match("salitre", "aurelio", 120)
	for q: Array in _cmd("63214", Controls.L) + [[0, 0, 70]]:
		for i in int(q[2]): mr.tick(bits(mr.fighters[0], q[0]), bits(mr.fighters[1], B | D))
	ok(mr.fighters[1].hp <= 840, "Remolino vence al bloqueo: %d" % mr.fighters[1].hp)
	mr = new_match("salitre", "aurelio", 120)
	mr.fighters[0].start_move("63214H")
	play(mr, [[0, U, 60]])
	ok(mr.fighters[1].hp == 1000, "Remolino falla contra un salto")
	# Pesca al Vuelo: agarra en el aire y no en el suelo
	for air: bool in [true, false]:
		var m := new_match("salitre", "aurelio", 140)
		if air:
			play(m, [[0, U, 6], [0, 0, 8]])
		m.fighters[0].start_move("623M")
		play(m, [[0, 0, 70]])
		ok((m.fighters[1].hp < 1000) == air, "Pesca al Vuelo, rival en el aire: %s" % air)
	# La Gran Captura
	var mk := new_match("salitre", "aurelio", 160)
	mk.fighters[0].meter = 50
	play(mk, _cmd("super", Controls.H) + [[0, 0, 200]])
	ok(mk.fighters[1].hp <= 690 and mk.fighters[0].state == Fighter.St.IDLE, "super de Salitre: %d" % mk.fighters[1].hp)
	# Nadie acaba fuera del escenario agarrando en la esquina
	for id: String in ["63214H", "623H", "super", "throw"]:
		var m := new_match("salitre", "aurelio", 100)
		m.fighters[0].meter = 100
		m.fighters[0].pos.x = 830
		m.fighters[1].pos.x = 935
		if id == "623H": m.fighters[1].pos.y = -200; m.fighters[1].set_state(Fighter.St.AIR)
		m.fighters[0].start_move(id)
		play(m, [[0, 0, 190]], func() -> void:
			if absf(m.fighters[1].pos.x) > Match.WALL: ok(false, id + " saca al rival del escenario"))
		ok(m.fighters[0].state == Fighter.St.IDLE and m.fighters[1].hp < 1000, id + " en la esquina")
	# --- Voltia: la más rápida en todo
	var vo := CharacterData.load_by_key("voltia")
	for who: String in ["aurelio", "morvane", "salitre"]:
		var o := CharacterData.load_by_key(who)
		ok(vo.run_speed > o.run_speed and vo.walk_f > o.walk_f and vo.airdash_speed > o.airdash_speed and vo.air_dashes > o.air_dashes
			and vo.moves["5L"].startup < o.moves["5L"].startup and vo.moves["5M"].startup < o.moves["5M"].startup and vo.hp < o.hp, "Voltia más rápida y frágil que " + who)
	# Arco Voltaico: L atraviesa, M reaparece en el aire, H golpea al cruzar
	var m2 := new_match("voltia", "aurelio", 150)
	m2.fighters[0].start_move("214L")
	play(m2, [[0, 0, 26]])
	ok(m2.fighters[0].pos.x > m2.fighters[1].pos.x + 40 and m2.fighters[0].facing == -1, "214L aparece a la espalda")
	m2 = new_match("voltia", "aurelio", 150)
	m2.fighters[0].start_move("214M")
	play(m2, [[0, 0, 13]])
	ok(m2.fighters[0].state == Fighter.St.AIR and m2.fighters[0].air_dashes == 1, "214M queda libre en el aire")
	m2 = new_match("voltia", "aurelio", 150)
	m2.fighters[0].start_move("214H")
	play(m2, [[0, 0, 40]])
	ok(m2.fighters[1].hp < 1000 and m2.fighters[0].pos.x > m2.fighters[1].pos.x, "214H golpea y cruza")
	# En la esquina no se sale del escenario
	m2 = new_match("voltia", "aurelio", 120)
	m2.fighters[0].pos.x = 830
	m2.fighters[1].pos.x = 935
	for id: String in ["214L", "214H", "236H", "super"]:
		m2.fighters[0].meter = 100
		m2.fighters[0].start_move(id)
		play(m2, [[0, 0, 160]])
		ok(absf(m2.fighters[0].pos.x) <= Match.WALL and m2.fighters[0].state == Fighter.St.IDLE, id + " de Voltia en la esquina")
	# Picado: al conectar rebota y puede seguir
	m2 = new_match("voltia", "aurelio", 260)
	m2.fighters[0].pos.y = -190
	m2.fighters[0].set_state(Fighter.St.AIR)
	m2.fighters[0].start_move("j236")
	var bounce := [false]
	play(m2, [[0, 0, 45]], func() -> void: bounce[0] = bounce[0] or (m2.fighters[0].state == Fighter.St.AIR and m2.fighters[0].vel.y < -8 and m2.fighters[1].hp < 1000))
	ok(bounce[0], "el picado rebota al conectar")
	# Destello: gasta carga, corta golpes conectados y recuperaciones, y con atrás retrocede
	for t: Array in [[0, 1.0], [B, -1.0]]:
		m2 = new_match("voltia", "aurelio", 700)
		var x0 := m2.fighters[0].pos.x
		play(m2, [[Controls.U | t[0], 0, 2], [t[0], 0, 8]])
		ok(signf(m2.fighters[0].pos.x - x0) == t[1] and absf(m2.fighters[0].pos.x - x0) > 90, "destello hacia %d" % t[1])
	m2 = new_match("voltia", "aurelio", 700)
	play(m2, [[Controls.H, 0, 2], [0, 0, 4], [Controls.U, 0, 2]])
	ok(m2.fighters[0].move.id == "5H", "no corta un golpe que aún no ha salido")
	play(m2, [[0, 0, 7], [Controls.U, 0, 2], [0, 0, 1]])
	ok(m2.fighters[0].move != null and m2.fighters[0].move.id == "U", "corta la recuperación de un golpe fallado")
	m2 = new_match("voltia", "aurelio", 700)
	var used := [0]
	for i in 200:
		m2.tick(Controls.U if i % 16 == 0 else 0, 0)
		for e in m2.take_events(): used[0] += int(e.type == "move" and e.id == "U")
	ok(used[0] <= 3, "las cargas se agotan: %d destellos" % used[0])
	# Combo que solo existe gracias al destello: 5H, destello, 5L, 5M
	m2 = new_match("voltia", "aurelio", 110)
	var chain := [0]
	play(m2, [[Controls.H, 0, 2], [0, 0, 9], [Controls.U, 0, 3], [0, 0, 18], [Controls.L, 0, 2], [0, 0, 10], [Controls.M, 0, 2], [0, 0, 20]], func() -> void: chain[0] = maxi(chain[0], m2.fighters[1].combo_hits))
	ok(chain[0] >= 3, "combo con destello: %d golpes" % chain[0])
	# Super
	m2 = new_match("voltia", "aurelio", 180)
	m2.fighters[0].meter = 50
	play(m2, _cmd("super", Controls.H) + [[0, 0, 240]])
	ok(m2.fighters[1].hp < 780 and m2.fighters[1].hp > 600 and m2.fighters[0].state == Fighter.St.IDLE, "Tormenta Perfecta: %d" % m2.fighters[1].hp)
	# --- Toki: cargar cambia cada golpe
	var tk := CharacterData.load_by_key("toki")
	var bases: Array = []
	for id: String in tk.moves:
		if not tk.moves[id].hold.is_empty(): bases.append(id)
	ok(bases.size() == 16, "golpes cargables: %d" % bases.size())
	for id: String in bases:
		var kinds := {}
		var levels: Array = tk.moves[id].hold.levels
		for lvl in 3:
			var m := new_match("toki", "aurelio", 900)
			var me_ := m.fighters[0]
			if id.begins_with("j"):
				me_.pos.y = -420
				me_.set_state(Fighter.St.AIR)
			me_.start_move(id)
			var wait: int = tk.moves[id].hold.at + [0, levels[0] + 1, levels[1] + 20][lvl]
			var got := ""
			for i in 120:
				m.tick(Fighter._button_of(id) if i < wait and lvl > 0 else 0, 0)
				if me_.move and me_.frame > int(tk.moves[id].hold.at): got = me_.move.id
			ok(got == id + "+".repeat(lvl), "%s nivel %d sale %s" % [id, lvl, got])
			var q: Move = tk.moves[id + "+".repeat(lvl)]
			var h: HitData = q.hits[0] if not q.hits.is_empty() else null
			var shot: Dictionary = q.projectile
			kinds[str([q.effect, q.armor_max, q.recovery, h.damage if h else 0, h.guard if h else "", h.launch if h else 0, h.wall_bounce if h else 0, shot.get("kind", ""), shot.get("track", 0), shot.get("life", 0), shot.get("hit", {}).get("damage", 0), q.landing_shot.size()])] = true
		ok(kinds.size() == 3, id + ": los tres niveles son distintos")
	# Propiedades concretas: 5H completo no se bloquea; 2M cargado llega lejos; pilar completo persigue
	for lvl in 3:
		var m := new_match("toki", "aurelio", 190)
		m.fighters[0].start_move("5H" + "+".repeat(lvl))
		play(m, [[0, B, 40]])
		ok((m.fighters[1].hp < 1000) == (lvl == 2), "5H nivel %d contra bloqueo: %d" % [lvl, m.fighters[1].hp])
		m = new_match("toki", "aurelio", 620)
		m.fighters[0].start_move("2M" + "+".repeat(lvl))
		play(m, [[0, 0, 80]])
		ok((m.fighters[1].hp < 1000) == (lvl == 2), "2M nivel %d a 620 de distancia" % lvl)
		m = new_match("toki", "aurelio", 860)
		m.fighters[0].start_move("623L" + "+".repeat(lvl))
		play(m, [[0, 0, 60]])
		ok((m.fighters[1].hp < 1000) == (lvl == 2), "Pilar L nivel %d a 860" % lvl)
	# Golpearle mientras carga: la armadura del 5H aguanta uno, y el segundo lo corta
	var mt := new_match("toki", "aurelio", 160)
	play(mt, [[Controls.H, 0, 14]])
	mt.fighters[1].start_move("5M")
	play(mt, [[Controls.H, 0, 12]])
	ok(mt.fighters[0].state == Fighter.St.ATTACK and mt.fighters[0].hp < 1100, "aguanta un golpe cargando")
	mt.fighters[1].set_state(Fighter.St.IDLE)
	mt.fighters[1].start_move("5L")
	play(mt, [[Controls.H, 0, 9]])
	ok(mt.fighters[0].state == Fighter.St.HIT, "el segundo golpe corta la carga")
	# Piel de Roca: 1, 2 o 3 placas
	for t: Array in [[2, 1], [40, 2], [80, 3]]:
		mt = new_match("toki", "aurelio", 800)
		play(mt, [[Controls.U, 0, t[0]], [0, 0, 40]])
		ok(mt.fighters[0].plates == t[1], "%d frames de carga: %d placas" % [t[0], mt.fighters[0].plates])
	# Cada placa absorbe un golpe sin inmutarse; un golpe de nivel máximo las rompe todas
	mt = new_match("toki", "aurelio", 130)
	mt.fighters[0].plates = 2
	for left: int in [1, 0]:
		mt.fighters[1].start_move("5M")
		play(mt, [[0, 0, 30]])
		ok(mt.fighters[0].plates == left and mt.fighters[0].combo_hits == 0 and mt.fighters[0].state != Fighter.St.HIT, "placa absorbe, quedan %d" % left)
	var before := mt.fighters[0].hp
	mt.fighters[1].start_move("5M")
	play(mt, [[0, 0, 12]])
	ok(mt.fighters[0].hp <= before - 48, "sin placas el golpe entra entero")
	mt = new_match("toki", "morvane", 180)
	mt.fighters[0].plates = 3
	mt.fighters[1].start_move("5H")
	play(mt, [[0, 0, 40]])
	ok(mt.fighters[0].plates == 0, "un golpe de nivel 5 arranca todas las placas")
	# Los agarres y la red las ignoran
	mt = new_match("toki", "aurelio", 95)
	mt.fighters[0].plates = 3
	mt.fighters[1].start_move("throw")
	play(mt, [[0, 0, 50]])
	ok(mt.fighters[0].hp < 1000, "el agarre ignora las placas")
	# 214 cargado da una placa; el super conecta entero
	mt = new_match("toki", "aurelio", 900)
	mt.fighters[0].start_move("214L+")
	play(mt, [[0, 0, 70]])
	ok(mt.fighters[0].plates == 1, "214 cargado da una placa")
	mt = new_match("toki", "aurelio", 220)
	mt.fighters[0].meter = 50
	play(mt, _cmd("super", Controls.H) + [[0, 0, 220]])
	ok(mt.fighters[1].hp < 720 and mt.fighters[1].hp > 600 and mt.fighters[0].state == Fighter.St.IDLE, "El Despertar: %d" % mt.fighters[1].hp)
	# --- Osario
	var graves := {}
	for k: String in ["L", "M", "H"]:
		# Tras un derribo, el cadáver sale justo al levantarse y encierra a quien se cubre
		var m := new_match("osario", "aurelio", 200)
		var os_ := m.fighters[0]
		var o_ := m.fighters[1]
		os_.start_move("3H")
		play(m, [[0, 0, 16]])
		ok(o_.state == Fighter.St.AIR_HIT and o_.hard_down, "la Siega derriba")
		while o_.state != Fighter.St.DOWN: m.tick(0, 0)
		os_.start_move("214" + k)
		var held := 0
		var free := 0
		var jumped := false
		var hp := o_.hp
		var up := 0
		for i in 190:
			m.tick(0, bits(o_, B | (U if i % 3 == 0 else 0)))
			up += int(o_.state == Fighter.St.IDLE or o_.state == Fighter.St.WALK)
			held += int(o_.state == Fighter.St.BLOCK)
			free += int(o_.state == Fighter.St.BLOCK and os_.actionable())
			jumped = jumped or (o_.airborne() and held < 20)
		graves[k] = held
		ok(held > 30 and free > 25, "Fosa %s: %d frames cubriéndose, %d con Osario libre" % [k, held, free])
		ok(not jumped, "Fosa %s: sujeta, no se puede saltar" % k)
		ok(o_.hp > hp - 20, "Fosa %s: cubrirse funciona (%d)" % [k, hp - o_.hp])
	ok(graves.L < graves.M and graves.M < graves.H, "la Fosa dura más cuanto más fuerte: %s" % graves)
	# Mientras está sujeto, hay que acertar entre alto y bajo
	for t: Array in [["2L", B, true], ["2L", B | D, false], ["6H", B | D, true], ["6H", B, false]]:
		var m := new_match("osario", "aurelio", 120)
		m.fighters[1].pos.y = -2
		m.fighters[1].set_state(Fighter.St.DOWN)
		m.fighters[0].start_move("214M")
		play(m, [[0, t[1], 62]])
		m.fighters[1].hp = 1000
		m.fighters[0].start_move(t[0])
		play(m, [[0, t[1], 34]])
		ok((m.fighters[1].hp < 960) == t[2], "Fosa + %s contra %d: vida %d" % [t[0], t[1], m.fighters[1].hp])
	# De pie, la Fosa solo muerde dos veces: no se puede encerrar sin derribo
	var mo := new_match("osario", "aurelio", 300)
	mo.fighters[0].start_move("214H")
	var bites := [0]
	for i in 120:
		mo.tick(0, 0)
		for e in mo.take_events():
			if e.type == "hit": bites[0] += 1
	ok(bites[0] == 2, "sin derribo muerde %d veces" % bites[0])
	# Salidas: un golpe invencible a tiempo, o pegarle a Osario, que hace que se desvanezca
	mo = new_match("osario", "aurelio", 110)
	mo.fighters[1].set_state(Fighter.St.DOWN)
	mo.fighters[0].start_move("214L")
	var hit_him := false
	for i in 80:
		mo.tick(0, 0)
		if mo.fighters[1].state == Fighter.St.IDLE and not hit_him and mo.fighters[1].throw_protect >= 4:
			mo.fighters[1].start_move("623H")
			hit_him = true
	ok(hit_him and mo.fighters[0].hp < 920, "un antiaéreo invencible al levantarse castiga a Osario")
	ok(mo.projectiles.is_empty(), "al golpear a Osario, sus muertos se van")
	# Ánima: espera, estorba y obedece
	for k: Array in [["L", 120.0], ["M", 270.0], ["H", 440.0]]:
		mo = new_match("osario", "aurelio", 1000)
		var x0 := mo.fighters[0].pos.x
		mo.fighters[0].start_move("236" + k[0])
		play(mo, [[0, 0, 17]])
		ok(mo.projectiles.size() == 1 and absf(mo.projectiles[0].pos.x - x0 - k[1]) < 12.0, "Ánima %s a su distancia" % k[0])
		play(mo, [[0, 0, 150]])
		ok(mo.projectiles.size() == 1 and mo.fighters[0].state == Fighter.St.IDLE, "el ánima %s sigue flotando" % k[0])
		play(mo, [[Controls.U, 0, 2]])
		ok(mo.fighters[0].move != null and mo.fighters[0].move.id == "UO", "con un muerto fuera, el Único es la orden")
		play(mo, [[0, 0, 60]])
		ok(mo.fighters[1].hp < 1000, "el ánima %s se lanza y golpea" % k[0])
	# La orden también vale en el aire, y el cadáver salta de la fosa
	mo = new_match("osario", "aurelio", 700)
	mo.fighters[0].start_move("236M")
	play(mo, [[0, 0, 45], [U, 0, 6], [0, 0, 4], [Controls.U, 0, 2]])
	ok(mo.fighters[0].move != null and mo.fighters[0].move.id == "jUO", "orden desde el aire")
	mo = new_match("osario", "aurelio", 300)
	mo.fighters[0].start_move("214M")
	play(mo, [[0, 0, 38], [Controls.U, 0, 2], [0, 0, 20]])
	ok(mo.fighters[1].state == Fighter.St.AIR_HIT, "el cadáver lanza al rival al salir de la fosa")
	# Sin muertos, el Único arrastra al rival
	mo = new_match("osario", "aurelio", 360)
	play(mo, [[Controls.U, 0, 2], [0, 0, 60]])
	ok(absf(mo.fighters[0].pos.x - mo.fighters[1].pos.x) < 190, "Arrastre trae al rival: %d" % absf(mo.fighters[0].pos.x - mo.fighters[1].pos.x))
	# Los derribos encadenan directamente con la Fosa
	for id: String in ["3H", "623L"]:
		mo = new_match("osario", "aurelio", 120)
		mo.fighters[0].start_move(id)
		play(mo, [[0, 0, mo.fighters[0].move.startup], [D, 0, 3], [D | B, 0, 3], [B, 0, 2], [B | Controls.M, 0, 2], [0, 0, 14]])
		ok(mo.fighters[0].move != null and mo.fighters[0].move.id == "214M", id + " encadena con la Fosa")
		play(mo, [[0, 0, 90]])
		ok(mo.fighters[1].combo_hits >= 2, "%s > Fosa: %d golpes al levantarse" % [id, mo.fighters[1].combo_hits])
	# Velocidad de Voltia en carrera: la mayor con diferencia, pero salta igual que antes
	var dist_run := {}
	for who: String in ALL:
		mo = new_match(who, "aurelio", 1050)
		var from := mo.fighters[0].pos.x
		play(mo, [[F, 0, 2], [0, 0, 2], [F, 0, 26]])
		dist_run[who] = mo.fighters[0].pos.x - from
	for who: String in ALL:
		ok(who == "voltia" or dist_run.voltia > dist_run[who] * 1.4, "Voltia corre %d y %s %d" % [dist_run.voltia, who, dist_run[who]])
	scenery()
	personality()
	circus()
	karate()
	puppets()
	# Controles: cambiar, intercambiar y restaurar
	Controls.rebind(0, Controls.U, KEY_X)
	ok(Controls.binds[0][Controls.U] == [KEY_X], "asignar X al Único")
	Controls.rebind(0, Controls.L, KEY_K)
	ok(Controls.binds[0][Controls.L] == [KEY_K] and Controls.binds[0][Controls.M] == [KEY_J], "tecla repetida: se intercambian")
	Controls.rebind(0, Controls.H, KEY_KP_1)
	ok(Controls.binds[1][Controls.L] == [KEY_L], "intercambio entre jugadores")
	Controls.rebind(2, Controls.U, Controls.AXIS + JOY_AXIS_TRIGGER_LEFT)
	ok(Controls.label(2, Controls.U) == "L2 / LT" and Controls.binds[3][Controls.U] == [JOY_BUTTON_A], "gatillo en el mando 1 sin tocar el 2")
	Controls.load_binds()
	ok(Controls.binds[0][Controls.U] == [KEY_X] and Controls.binds[0][Controls.M] == [KEY_J], "los cambios se recuerdan")
	for col in 4: Controls.reset_binds(col)
	ok(Controls.binds[0][Controls.U] == [KEY_I] and Controls.binds[2][Controls.U] == [JOY_BUTTON_A], "restaurar; Único = cruz del mando")
	# Grabar y reproducir en el mando: sueltos de fábrica, asignables, y sin pisar lo que ya use el jugador
	ok(Controls.binds[2][Controls.TAPE] == [JOY_BUTTON_BACK] and Controls.binds[2][Controls.LOOP] == [JOY_BUTTON_RIGHT_STICK] and not Controls.binds[0].has(Controls.TAPE), "Select y R3, solo en los mandos")
	ok(Controls.binds[2][Controls.RESET] == [Controls.AXIS + JOY_AXIS_TRIGGER_LEFT], "L2 reinicia")
	Controls.rebind(2, Controls.TAPE, JOY_BUTTON_LEFT_STICK)
	Controls.rebind(2, Controls.LOOP, JOY_BUTTON_A)
	ok(Controls.binds[2][Controls.LOOP] == [JOY_BUTTON_A] and Controls.binds[2][Controls.U] == [JOY_BUTTON_RIGHT_STICK], "si estaba en uso, se intercambian")
	Controls.load_binds()
	ok(Controls.binds[2][Controls.TAPE] == [JOY_BUTTON_LEFT_STICK] and Controls.binds[2][Controls.LOOP] == [JOY_BUTTON_A] and Controls.binds[3][Controls.TAPE] == [JOY_BUTTON_BACK], "se recuerdan, cada mando los suyos")
	Controls.reset_binds(2)
	Prefs.write("controles2", str(Controls.TAPE), [])
	Prefs.write("controles2", str(Controls.LOOP), [])
	Prefs.write("controles2", str(Controls.RESET), [])
	Prefs.write("controles2", str(Controls.U), [JOY_BUTTON_BACK])
	Controls.load_binds()
	ok(Controls.binds[2][Controls.TAPE] == [JOY_BUTTON_RIGHT_STICK] and Controls.binds[2][Controls.LOOP] == [Controls.AXIS + JOY_AXIS_TRIGGER_LEFT], "con controles de antes, coge botones libres")
	ok(Controls.binds[2][Controls.RESET] == [JOY_BUTTON_LEFT_STICK], "y reiniciar, el siguiente")
	Prefs.write("controles2", str(Controls.U), [JOY_BUTTON_A])
	Prefs.write("controles2", str(Controls.LOOP), [JOY_BUTTON_BACK])
	Controls.load_binds()
	ok(Controls.LAB.map(func(a: int) -> int: return Controls.binds[2][a][0]) == [JOY_BUTTON_RIGHT_STICK, JOY_BUTTON_BACK, Controls.AXIS + JOY_AXIS_TRIGGER_LEFT], "lo guardado manda, y lo demás se aparta")
	Controls.reset_binds(2)
	# Volumen
	Sfx.set_level("musica", 0)
	ok(AudioServer.is_bus_mute(AudioServer.get_bus_index("musica")), "música a cero")
	Sfx.set_level("musica", 10)
	ok(absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("musica"))) < 0.1 and int(Prefs.read("volumen", "musica", -1)) == 10, "música al máximo")


func training() -> void:
	# Entrenamiento con opciones dadas; devuelve combate y ayudante.
	var make := func(o: Dictionary, a := "aurelio", b := "morvane", gap := 120.0) -> Array:
		var m := Match.new()
		m.setup(CharacterData.load_by_key(a), CharacterData.load_by_key(b), true)
		m.fighters[0].pos.x = -gap / 2
		m.fighters[1].pos.x = gap / 2
		var tr := Training.new()
		tr.opts.merge(o, true)
		return [m, tr]
	var run := func(k: Array, script: Array, each := Callable()) -> void:
		for s: Array in script:
			for i in int(s[1]):
				var p: Array = k[1].inputs(k[0], bits(k[0].fighters[0], s[0]), func() -> int: return 0)
				k[0].tick(p[0], p[1])
				k[1].after_tick(k[0])
				for e: Dictionary in k[0].take_events(): k[1].on_hit(e)
				if each.is_valid(): each.call()
	var D := Controls.DOWN
	var full := 950
	# Bloqueo: nunca, todo (alto, bajo y aéreo) y tras el primer golpe
	var k: Array = make.call({"guard": 0})
	run.call(k, [[Controls.M, 2], [0, 14]])
	ok(k[0].fighters[1].hp < full, "bloqueo NUNCA recibe")
	for id: String in ["5M", "2L", "6H", "236M", "214M"]:
		k = make.call({"guard": 1})
		k[0].fighters[0].start_move(id)
		var least := [full]
		run.call(k, [[0, 60]], func() -> void: least[0] = mini(least[0], k[0].fighters[1].hp))
		ok(least[0] >= full - 12, "bloqueo TODO contra %s: %d" % [id, least[0]])
	k = make.call({"guard": 2})
	run.call(k, [[Controls.L, 2], [0, 34]])
	ok(k[0].fighters[1].combo_hits == 0 and k[1].last_damage > 0, "TRAS EL PRIMER GOLPE recibe el primero")
	var hits := [0]
	k[1].last_damage = 0
	run.call(k, [[Controls.L, 2], [0, 14]])
	ok(k[1].last_damage == 0, "y bloquea el siguiente")
	# Recuperación aérea: el rival se levanta en el aire si el combo no es real
	for t: Array in [[0, false], [1, true], [2, true]]:
		k = make.call({"tech": t[0]})
		k[0].fighters[1].pos.y = -170
		k[0].fighters[1].set_state(Fighter.St.AIR)
		k[0].fighters[0].start_move("5M")
		var saw := [false, 0.0]
		run.call(k, [[0, 110]], func() -> void:
			if k[0].fighters[1].state == Fighter.St.TECH:
				saw[0] = true
				saw[1] = k[0].fighters[1].vel.x)
		ok(saw[0] == t[1] and (t[0] != 2 or saw[1] > 0.0), "recuperación aérea %d" % t[0])
	# Reacción tras bloquear: sale en su primer frame libre
	for t: Array in [[1, "5L"], [2, "623M"], [3, "throw"], [4, "U"]]:
		k = make.call({"guard": 1, "react": t[0]})
		k[0].fighters[0].start_move("5H")
		var did := ["", 0, 0]
		run.call(k, [[0, 60]], func() -> void:
			var o: Fighter = k[0].fighters[1]
			if o.state == Fighter.St.BLOCK: did[2] = k[0].tick_no
			if o.move and did[0] == "":
				did[0] = o.move.id
				did[1] = k[0].tick_no - did[2])
		ok(did[0] == t[1] and did[1] <= 2, "reacción %s: %s a los %d" % [t[1], did[0], did[1]])
	# Reacción al levantarse
	k = make.call({"react": 2})
	k[0].fighters[0].start_move("214M")
	var up := [false]
	run.call(k, [[0, 130]], func() -> void:
		var o: Fighter = k[0].fighters[1]
		up[0] = up[0] or (o.move != null and o.move.id == "623M"))
	ok(up[0], "623 al levantarse")
	_tapes(make, run)
	# Escapar de agarres
	for e in 2:
		k = make.call({"escape": e}, "aurelio", "morvane", 90.0)
		k[0].fighters[0].start_move("throw")
		var least := [full]
		run.call(k, [[0, 50]], func() -> void: least[0] = mini(least[0], k[0].fighters[1].hp))
		ok((least[0] == full) == (e == 1), "escape de agarres %d" % e)
	# Tinta, posiciones y barra de frames
	k = make.call({"ink": 1})
	run.call(k, [[0, 2]])
	ok(k[0].fighters[0].meter == 100.0, "tinta siempre llena")
	for s: int in [-1, 1]:
		k[1].spot = s
		k[1].place(k[0])
		ok(signf(k[0].fighters[1].pos.x) == s and k[0].fighters[0].facing == s and absf(k[0].fighters[1].pos.x) <= Match.WALL, "esquina %d" % s)
	k = make.call({}, "aurelio", "morvane", 700.0)
	run.call(k, [[Controls.H, 1], [0, 60]])
	var count := {}
	for c: Array in k[1].cells: count[c[0]] = count.get(c[0], 0) + 1
	var mv: Move = k[0].fighters[0].data.moves["5H"]
	ok(count.get(Training.Cell.STARTUP, 0) in [mv.startup - 1, mv.startup] and count.get(Training.Cell.ACTIVE, 0) == mv.active and absi(count.get(Training.Cell.RECOVERY, 0) - mv.recovery) <= 1,
		"la barra mide el 5H: %s" % [count])
	k = make.call({})
	run.call(k, [[Controls.M, 2], [0, 48]])
	ok(k[1].history.size() >= 2 and k[1].history[1][0] == Controls.M and k[1].history[1][1] == 2, "entradas en pantalla")
	ok(k[1].last_move == "5M" and k[1].last_damage == 48 and k[0].advantage == 1, "datos del golpe: %s %d %+d" % [k[1].last_move, k[1].last_damage, k[0].advantage])


## Grabaciones del rival: huecos, azar, respuesta y guardado.
func _tapes(make: Callable, run: Callable) -> void:
	var F := Training.FWD
	var D := Controls.DOWN
	var roll := func(l: Array) -> Array[int]:
		var out: Array[int] = []
		for q: Array in l:
			for i in q[1]: out.append(q[0])
		return out
	var kinds := {"5L": roll.call([[Controls.L, 3], [0, 5]]), "623M": roll.call([[F, 3], [D, 3], [D | F, 3], [D | F | Controls.M, 3], [0, 5]]), "throw": roll.call([[Controls.THROW, 3]]), "U": roll.call([[Controls.U, 3]])}
	# Tras bloquear, con el bloqueo apagado en las opciones: bloquea igual y responde en su primer frame libre
	for id: String in kinds:
		var k: Array = make.call({"when": 2, "guard": 0})
		k[1].slots[2] = kinds[id]
		k[1].on[2] = true
		k[1].toggle_play()
		k[0].fighters[0].start_move("5H")
		var did := ["", 0, 0]
		run.call(k, [[0, 60]], func() -> void:
			var o: Fighter = k[0].fighters[1]
			if o.state == Fighter.St.BLOCK: did[2] = k[0].tick_no
			if o.move and did[0] == "":
				did[0] = o.move.id
				did[1] = k[0].tick_no - did[2])
		ok(did[0] == id and did[1] <= 2 and k[0].fighters[1].hp >= 950 - 12 - (50 if id == "U" else 0), "grabado tras bloquear %s: %s a los %d" % [id, did[0], did[1]])
	# Al levantarse, del suelo y también si se recupera en el aire; tras bloquear no
	for c: Array in [[0, "623M"], [1, "623M"], [1, "5L"], [1, "throw"], [0, "throw"]]:
		var tech: int = c[0]
		var k: Array = make.call({"when": 1, "tech": tech})
		k[1].slots[0] = kinds[c[1]]
		k[1].on[0] = true
		k[1].toggle_play()
		if tech:
			k[0].fighters[1].pos.y = -170
			k[0].fighters[1].set_state(Fighter.St.AIR)
			k[0].fighters[0].start_move("5M")
		else: k[0].fighters[0].start_move("214M")
		var up := [-1, "", -1]
		run.call(k, [[0, 150]], func() -> void:
			var o: Fighter = k[0].fighters[1]
			if o.state in [Fighter.St.WAKEUP, Fighter.St.LAND]: up[0] = k[0].tick_no
			if o.move and up[1] == "":
				up[1] = o.move.id
				up[2] = k[0].tick_no - up[0])
		ok(up[0] > 0 and up[1] == c[1] and up[2] <= 2, "grabado al levantarse (%s) %s: %s a los %d" % ["en el aire" if tech else "suelo", c[1], up[1], up[2]])
	var kb: Array = make.call({"when": 1, "guard": 1})
	kb[1].slots[0] = kinds["5L"]
	kb[1].on[0] = true
	kb[1].toggle_play()
	kb[0].fighters[0].start_move("5H")
	var acts := [0]
	run.call(kb, [[0, 60]], func() -> void: acts[0] += int(kb[0].fighters[1].move != null))
	ok(acts[0] == 0, "al levantarse no es tras bloquear")
	# Una cadena sin huecos se bloquea entera aunque el rival esté deseando responder
	for id: String in kinds:
		var k: Array = make.call({"when": 2})
		k[1].slots[0] = kinds[id]
		k[1].on[0] = true
		k[1].toggle_play()
		var said := [false, 0]
		run.call(k, [[Controls.L, 2], [0, 7], [Controls.M, 2], [0, 10], [Controls.H, 2], [0, 14]], func() -> void:
			var o: Fighter = k[0].fighters[1]
			said[1] = maxi(said[1], o.combo_hits)
			said[0] = said[0] or o.move != null and k[0].fighters[0].move != null and k[0].fighters[0].move.id != "5H")
		ok(not said[0] and said[1] == 0, "cadena L > M > H bloqueada entera contra %s" % id)
	# Con hueco entre dos golpes, se cuela
	var kg: Array = make.call({"when": 2})
	kg[1].slots[0] = kinds["5L"]
	kg[1].on[0] = true
	kg[1].toggle_play()
	var cut := [false]
	run.call(kg, [[Controls.L, 2], [0, 32], [Controls.H, 2], [0, 40]], func() -> void: cut[0] = cut[0] or kg[0].fighters[1].move != null)
	ok(cut[0], "con hueco, responde")
	# Al azar: salen todos los activados y ningún otro, con respiros distintos
	seed(11)
	var kr: Array = make.call({})
	var tr: Training = kr[1]
	for i in 4: tr.slots[i] = roll.call([[Controls.L << i, 2], [0, 6]])
	tr.on = [true, true, false, true]
	tr.toggle_play()
	var seen := {}
	var gaps := {}
	var last := 0
	for i in 5000:
		var was := tr.playing
		var bits := tr._playback(kr[0].fighters[1])
		if tr.playing >= 0 and was < 0:
			seen[tr.playing] = seen.get(tr.playing, 0) + 1
			gaps[i - last] = true
			last = i
	ok(seen.keys().size() == 3 and not seen.has(2) and seen.values().min() > 15 and gaps.size() > 10, "al azar entre los activados: %s, %d ritmos" % [seen, gaps.size()])
	tr.on = [false, true, false, false]
	tr.toggle_play()
	tr.toggle_play()
	var line: Array = []
	for i in 24: line.append(tr._playback(kr[0].fighters[1]))
	ok(line.slice(0, 8) == Array(tr.slots[1]) and line.slice(0, 8) == line.slice(8, 16) and line.slice(8, 16) == line.slice(16, 24), "uno solo se repite sin pausas")
	# Grabar desde el primer botón; si no se pulsa nada, no se pierde lo que había
	var t2 := Training.new()
	var m2 := new_match("aurelio", "morvane", 700)
	var none := func() -> int: return 0
	t2.load_slots("morvane")
	t2.toggle_record()
	for i in 40: t2.inputs(m2, 0, none)
	ok(t2.waiting and t2.tape.is_empty(), "espera al primer botón")
	for i in 5: t2.inputs(m2, Controls.L, none)
	for i in 9: t2.inputs(m2, 0, none)
	t2.toggle_record()
	ok(t2.tape.size() == 14 and t2.tape[0] == Controls.L and t2.on[0], "graba desde ahí: %d" % t2.tape.size())
	t2.toggle_record()
	for i in 20: t2.inputs(m2, 0, none)
	t2.toggle_record()
	ok(t2.tape.size() == 14 and t2.tape_mode == Training.Tape.OFF, "arrepentirse no borra nada")
	t2.change("start", 1)
	t2.step_slot(1)
	t2.toggle_record()
	for i in 1200: t2.inputs(m2, D if i % 50 < 25 else 0, none)
	ok(t2.slots[1].size() == Training.MAX_TAPE and t2.tape_mode == Training.Tape.OFF, "al momento, y se para a los 15 segundos")
	t2.change("start", 1)
	t2.toggle_slot(1)
	# Se guardan por rival y vuelven igual
	var t3 := Training.new()
	t3.load_slots("morvane")
	ok(str(t3.slots) == str(t2.slots) and t3.on == [true, false, false, false], "se guardan y se leen: %s" % [t3.on])
	t3.load_slots("toki")
	ok(t3.slots.all(func(t: Array) -> bool: return t.is_empty()), "cada rival tiene las suyas")
	t3.toggle_play()
	ok(t3.tape_mode == Training.Tape.OFF and "nada grabado" in t3.note_text, "sin grabaciones avisa")
	t3.load_slots("morvane")
	t3.toggle_slot(0)
	t3.toggle_play()
	ok(t3.tape_mode == Training.Tape.OFF and "activado" in t3.note_text, "sin huecos activados avisa de otra cosa")
	t3.toggle_slot(0)
	t3.toggle_record()
	for i in 3: t3.inputs(m2, Controls.H, none)
	t3.load_slots("toki")
	t3.load_slots("morvane")
	ok(t3.slots[0].size() == 3 and t3.tape_mode == Training.Tape.OFF, "cambiar de rival a media grabación la guarda")
	for i in 4: t3.erase_slot(i)
	t2.rival = ""
	t2.load_slots("morvane")
	ok(t2.pool().is_empty() and t2.slots[1].is_empty(), "borrar, borra")


func puppets() -> void:
	# Mantener el Único y un golpe es orden para el muñeco; ella no se mueve
	for t: Array in [[Controls.L, "L"], [Controls.M, "M"], [Controls.H, "H"]]:
		var m := new_match("filomena", "aurelio", 130)
		var d := m.fighters[0].doll
		play(m, [[0, 0, 25]])
		var hers := false
		var his := ""
		for i in 70:
			m.tick(Controls.U | t[0] if i in [2, 3] else 0, 0)
			hers = hers or m.fighters[0].state == Fighter.St.ATTACK
			if d.move: his = d.move.id
		ok(his == t[1] and not hers, "U + %s mueve al muñeco (%s) y no a ella" % [t[1], his])
		ok(m.fighters[1].hp < 1000, "%s del muñeco acierta desde su lado" % t[1])
	# Sin el Único, el golpe es de ella
	var ma := new_match("filomena", "aurelio", 130)
	play(ma, [[0, 0, 2], [Controls.L, 0, 2]])
	ok(ma.fighters[0].state == Fighter.St.ATTACK and ma.fighters[0].doll.move == null, "L a secas es de Filomena")
	# Toque: se planta y vuelve
	var mt := new_match("filomena", "aurelio", 700)
	var dt := mt.fighters[0].doll
	play(mt, [[Controls.U, 0, 4], [0, 0, 3]])
	ok(dt.planted, "un toque lo planta")
	var post := dt.pos.x
	play(mt, [[B, 0, 50]])
	ok(absf(dt.pos.x - post) < 2.0 and absf(mt.fighters[0].pos.x - dt.pos.x) > 120.0, "plantado no la sigue")
	play(mt, [[Controls.U, 0, 4], [0, 0, 60]])
	ok(not dt.planted and absf(mt.fighters[0].pos.x - dt.pos.x) < Doll.HEEL + 12.0, "otro toque lo trae")
	# Riendas: con el Único mantenido anda él y ella se queda
	var x0 := mt.fighters[0].pos.x
	play(mt, [[Controls.U, 0, 10]])
	x0 = mt.fighters[0].pos.x
	post = dt.pos.x
	play(mt, [[Controls.U | F, 0, 40], [0, 0, 5]])
	ok(dt.pos.x > post + 150.0 and absf(mt.fighters[0].pos.x - x0) < 3.0 and dt.planted, "las riendas lo mueven a él: %d" % (dt.pos.x - post))
	# ¡A escena!: rueda y salto acaban al otro lado del rival
	for id: String in ["214L", "214M", "214H"]:
		var m := new_match("filomena", "aurelio", 190 if id != "214M" else 260)
		m.fighters[0].start_move(id)
		play(m, [[0, 0, 90]])
		ok(m.fighters[1].hp < 1000, id + " acierta")
		ok(m.fighters[0].doll.planted and (id == "214H" or m.fighters[0].doll.pos.x > m.fighters[1].pos.x - 20.0), "%s lo deja detrás: %d y rival en %d" % [id, m.fighters[0].doll.pos.x, m.fighters[1].pos.x])
	# Tirón de Hilos: solo golpea a quien esté en medio
	for id: String in ["236L", "236M", "236H"]:
		for mid_ in [true, false]:
			var m := new_match("filomena", "aurelio", 330)
			var d := m.fighters[0].doll
			d.pos.x = m.fighters[1].pos.x + (160.0 if mid_ else -120.0)
			d.planted = true
			var wired := false
			var gap := absf(m.fighters[1].pos.x - m.fighters[0].pos.x)
			var tied := false
			m.fighters[0].start_move(id)
			for i in 45:
				m.tick(0, 0)
				tied = tied or m.fighters[1].trapped
				for e in m.take_events(): wired = wired or e.type == "wire"
			ok(wired == mid_ and (m.fighters[1].hp < 1000) == mid_, "%s con el rival %s" % [id, "en medio" if mid_ else "fuera"])
			if mid_ and id == "236M": ok(absf(m.fighters[1].pos.x - m.fighters[0].pos.x) < gap - 120.0, "M lo atrae")
			if mid_ and id == "236H": ok(tied, "H lo enreda")
	# Romperlo, sus consecuencias y la reparación
	var mb := new_match("filomena", "aurelio", 420)
	var db := mb.fighters[0].doll
	db.planted = true
	db.pos.x = mb.fighters[1].pos.x - 110.0
	var hits := 0
	for i in 5:
		if db.broken(): break
		mb.fighters[1].start_move("5H")
		play(mb, [[0, 0, 60]])
		db.pos.x = mb.fighters[1].pos.x - 110.0
		hits += 1
	ok(db.broken() and hits >= 2, "se rompe tras %d golpes fuertes" % hits)
	ok(mb.fighters[0].hp == mb.fighters[0].data.hp, "y a ella no le duele")
	mb.fighters[0].start_move("214L")
	play(mb, [[0, 0, 40], [Controls.U | Controls.L, 0, 2], [0, 0, 20]])
	ok(db.broken() and mb.fighters[0].state == Fighter.St.IDLE, "roto no obedece")
	play(mb, [[0, 0, Doll.REPAIR]])
	ok(not db.broken() and db.hp == db.data.hp, "se arregla solo")
	# Un proyectil se gasta en él
	var mp := new_match("filomena", "aurelio", 500)
	mp.fighters[0].doll.planted = true
	mp.fighters[0].doll.pos.x = mp.fighters[0].pos.x + 200.0
	mp.fighters[1].start_move("236M")
	play(mp, [[0, 0, 90]])
	ok(mp.fighters[0].hp == mp.fighters[0].data.hp and mp.fighters[0].doll.hp < mp.fighters[0].doll.data.hp, "el muñeco para un proyectil")
	# Si la golpean a ella, él se desploma y su ataque se corta
	var ml := new_match("filomena", "aurelio", 110)
	ml.fighters[0].doll.start("H")
	ml.fighters[1].start_move("5L")
	play(ml, [[0, 0, 14]])
	ok(ml.fighters[0].in_hitstun() and ml.fighters[0].doll.state == Doll.St.LIMP, "al golpearla se desploma")
	play(ml, [[0, 0, 60]])
	ok(ml.fighters[0].doll.state == Doll.St.IDLE, "y luego se levanta")
	# Guardia justa: cubrirse respecto a ella aunque él pegue por la espalda
	var mg := new_match("filomena", "aurelio", 330)
	var dg := mg.fighters[0].doll
	dg.planted = true
	dg.pos.x = mg.fighters[1].pos.x + 90.0
	play(mg, [[0, B, 3]])
	dg.pos.x = mg.fighters[1].pos.x + 90.0
	dg.start("L")
	play(mg, [[0, B, 40]])
	ok(mg.fighters[1].hp == 1000, "se bloquea hacia atrás de Filomena")
	# Bajo de ella y alto de él en el mismo instante: basta con cubrirse de uno
	var both := HitData.make({"damage": 40, "guard": "high", "level": 3})
	var low_ := HitData.make({"damage": 40, "guard": "low", "level": 3})
	var mh := new_match("filomena", "aurelio", 150)
	play(mh, [[0, B | Controls.DOWN, 4]])
	var side := 1 if mh.fighters[0].pos.x > mh.fighters[1].pos.x else -1
	ok(mh.fighters[1].receive(low_, mh.fighters[0], 1, 1.0, Vector2.ZERO) == "block" and mh.fighters[1].receive(both, mh.fighters[0], -1, 1.0, Vector2.ZERO, side) == "block", "alto y bajo a la vez se bloquean")
	play(mh, [[0, B | Controls.DOWN, 70]])
	ok(mh.fighters[1].receive(both, mh.fighters[0], -1, 1.0, Vector2.ZERO, side) == "hit", "pero el alto solo sí abre la guardia baja")
	# Tramoya: vuela hasta él
	var mz := new_match("filomena", "aurelio", 700)
	mz.fighters[0].doll.planted = true
	mz.fighters[0].doll.pos.x = mz.fighters[0].pos.x + 380.0
	mz.fighters[0].pos.y = -220.0
	mz.fighters[0].set_state(Fighter.St.AIR)
	var from_ := mz.fighters[0].pos.x
	mz.fighters[0].start_move("j236")
	play(mz, [[0, 0, 45]])
	ok(mz.fighters[0].pos.x > from_ + 280.0 and mz.fighters[0].state == Fighter.St.IDLE, "Tramoya avanza %d" % (mz.fighters[0].pos.x - from_))
	# Super
	var mu := new_match("filomena", "aurelio", 400)
	mu.fighters[0].meter = 100
	mu.fighters[0].start_move("super")
	play(mu, [[0, 0, 220]])
	ok(mu.fighters[1].hp < 850 and mu.fighters[1].hp > 650, "Función de Gala: %d de daño" % (1000 - mu.fighters[1].hp))
	# Rebobinar el combate deja al muñeco igual
	var mr := new_match("filomena", "aurelio", 200)
	mr.fighters[0].start_move("214H")
	play(mr, [[0, 0, 20]])
	var shot := StateIO.save(mr)
	var sum := StateIO.checksum(shot)
	play(mr, [[0, 0, 40]])
	var after := StateIO.checksum(StateIO.save(mr))
	StateIO.restore(mr, shot)
	ok(StateIO.checksum(StateIO.save(mr)) == sum, "la foto guarda al muñeco")
	play(mr, [[0, 0, 40]])
	ok(StateIO.checksum(StateIO.save(mr)) == after, "y al repetir sale lo mismo")


func karate() -> void:
	var kz := CharacterData.load_by_key("kaze")
	# Ni un proyectil
	var clean := true
	for id: String in kz.moves:
		clean = clean and kz.moves[id].projectile.is_empty() and kz.moves[id].landing_shot.is_empty()
	ok(clean, "Kaze no lanza nada")
	# Kime: de lejos pega más que de cerca, y las dos distancias conectan
	for id: String in ["5M", "2M", "6M", "5H", "3H"]:
		var tip: float = kz.moves[id].tip.from
		var dmg: Array = []
		for gap: float in [110.0, tip + 6.0]:
			var m := new_match("kaze", "aurelio", gap)
			var got := [0]
			m.fighters[0].start_move(id)
			if id == "6M" and gap > 150.0: m.fighters[1].pos.x += 48.0      # el paso adelante acorta la distancia
			for i in 40:
				m.tick(0, 0)
				for e in m.take_events(): got[0] += int(e.type == "kime")
			dmg.append(1000 - m.fighters[1].hp)
			ok(got[0] == int(gap > 150.0), "%s a %d: kime %d" % [id, gap, got[0]])
		ok(dmg[0] > 0 and dmg[1] > dmg[0] * 1.2, "%s: %d de cerca y %d en la punta" % [id, dmg[0], dmg[1]])
	# Harai-uke: desvía golpe y proyectil, da el premio y se gasta al acertar
	for what: String in ["5M", "236M"]:
		var m := new_match("kaze", "aurelio", 150 if what == "5M" else 420)
		var k := m.fighters[0]
		m.fighters[1].start_move(what)
		var armed := false
		for i in 80:
			var near := false
			if what == "5M": near = m.fighters[1].frame == 3
			else:
				for p in m.projectiles: near = near or p.pos.x - k.pos.x < 120.0
			m.tick(Controls.U if near and k.state == Fighter.St.IDLE else 0, 0)
			armed = armed or k.zanshin > 0
		ok(armed and k.hp == kz.hp, "Harai-uke contra %s: premio %s, vida %d" % [what, armed, k.hp])
	var ms := new_match("kaze", "aurelio", 110)
	ms.fighters[0].zanshin = 100
	ms.fighters[0].start_move("5H")
	play(ms, [[0, 0, 30]])
	ok(ms.fighters[1].hp <= 1000 - 84 and ms.fighters[0].zanshin == 0, "el premio da Kime de cerca y se gasta")
	ms = new_match("kaze", "aurelio", 700)
	play(ms, [[Controls.U, 0, 2], [0, 0, 40]])
	ok(ms.fighters[0].zanshin == 0, "un parry al aire no da nada")
	# Cada altura pide el suyo: de pie, altos y medios; agachada, solo los bajos. Un agarre los vence a los dos
	for t: Array in [["U", "5M", true], ["U", "6H", true], ["U", "2L", false], ["2U", "2L", true], ["2U", "5M", false], ["2U", "6H", false], ["U", "throw", false], ["2U", "throw", false]]:
		var m := new_match("kaze", "aurelio", 105)
		var k := m.fighters[0]
		m.fighters[1].start_move(t[1])
		for i in 70:
			if m.fighters[1].frame == m.fighters[1].move.startup - 3 if m.fighters[1].move else false: k.start_move(t[0])
			m.tick(0, 0)
		ok((k.hp == kz.hp) == t[2] and (k.zanshin > 0) == t[2], "%s contra %s: vida %d, premio %d" % [t[0], t[1], k.hp, k.zanshin])
	# Abajo y Único a la vez saca el parry bajo; Aurelio y los demás no tienen tal cosa
	ms = new_match("kaze", "aurelio", 700)
	play(ms, [[Controls.DOWN, 0, 4], [Controls.DOWN | Controls.U, 0, 2]])
	ok(ms.fighters[0].move != null and ms.fighters[0].move.id == "2U", "2U sale agachada")
	# El rebote alto en la pared es una vez por combo
	ms = new_match("kaze", "aurelio", 130)
	ms.fighters[1].pos.x = Match.WALL - 120.0
	ms.fighters[0].pos.x = Match.WALL - 260.0
	var top := 0.0
	ms.fighters[0].start_move("236H")
	for i in 90:
		ms.tick(0, 0)
		top = minf(top, ms.fighters[1].pos.y)
	ok(top < -200.0 and ms.fighters[1].bounced, "la pared lo levanta hasta %.0f" % -top)
	# Oi-zuki M atraviesa un proyectil; el L no
	for t: Array in [["236L", false], ["236M", true], ["236H", true]]:
		var m := new_match("kaze", "aurelio", 420)
		m.fighters[1].start_move("236M")
		var done := false
		for i in 90:
			if not done and not m.projectiles.is_empty() and m.projectiles[0].pos.x - m.fighters[0].pos.x < 190.0:
				m.fighters[0].start_move(t[0])
				done = true
			m.tick(0, 0)
		ok((m.fighters[0].hp == kz.hp) == t[1], "%s contra proyectil: vida %d" % [t[0], m.fighters[0].hp])
	# Cuadrícula de selección
	var mn := Menu.new()
	ok(mn._roam(0, Controls.DOWN) == 6 and mn._roam(6, Controls.DOWN) == 0 and mn._roam(5, Controls.DOWN) == 11 and mn._roam(1, Controls.UP) == 7, "arriba y abajo cambian de fila")
	ok(mn._roam(11, Controls.RIGHT) == 0 and mn._roam(0, Controls.LEFT) == 11 and mn._roam(5, Controls.RIGHT) == 6, "los lados recorren todos")
	# Ajustes guardados por la 0.5.1 con números
	for t: Array in [[0, 0], [3, 3], [8, Stage.NAMES.size()], ["ciudad", 4], ["", 0], ["sala", Stage.NAMES.size()]]:
		Prefs.write("combate", "escenario", t[0])
		ok(mn._recall("combate", "") == t[1], "escenario guardado %s" % [t[0]])
	Prefs._file = ConfigFile.new()
	mn.free()


func circus() -> void:
	var U := Controls.UP
	var D := Controls.DOWN
	# Trapecio: ida y vuelta por encima del suelo, y vuelve a donde empezó
	for start: Array in [["U", 0.0], ["jU", -200.0]]:
		var m := new_match("flambe", "aurelio", 900)
		var f := m.fighters[0]
		if start[1] < 0.0:
			f.pos.y = start[1]
			f.set_state(Fighter.St.AIR)
		var x0 := f.pos.x
		f.start_move(start[0])
		var far := 0.0
		var lowest := -999.0
		var jump := 0.0
		for i in 76:
			var was := f.pos
			m.tick(0, 0)
			jump = maxf(jump, was.distance_to(f.pos))
			far = maxf(far, f.pos.x - x0)
			if f.frame > 10: lowest = maxf(lowest, f.pos.y)
		ok(absf(far - 450.0) < 12.0, "%s: recorre %d" % [start[0], far])
		ok(lowest < -120.0 and f.pos.y < -190.0, "%s: no roza el suelo (%d)" % [start[0], lowest])
		ok(absf(f.pos.x - x0) < 12.0, "%s: vuelve" % start[0])
		ok(jump < 50.0, "%s: sin tirones (%d)" % [start[0], jump])
		m.tick(Controls.U, 0)
		m.tick(0, 0)
		m.tick(0, 0)
		ok(f.move == null or f.move.swing.is_empty(), "un trapecio por salto")
	# Desde el trapecio sale todo: golpes, especiales, salto, dash y soltarse
	for t: Array in [[[[Controls.H, 0, 2]], "jH"], [[[D | Controls.H, 0, 2]], "j2H"], [[[D, 0, 2], [D | F, 0, 2], [F, 0, 2], [F | Controls.M, 0, 2]], "j236"], [[[D, 0, 2], [D | B, 0, 2], [B, 0, 2], [B | Controls.M, 0, 2]], "j214"],
			[[[U, 0, 2]], "salto"], [[[F, 0, 2], [0, 0, 2], [F, 0, 2]], "dash"], [[[D, 0, 2]], "suelta"]]:
		var m := new_match("flambe", "aurelio", 900)
		play(m, [[Controls.U, 0, 2], [0, 0, 24]])
		ok(m.fighters[0].swinging(), "colgado")
		play(m, t[0])
		var f := m.fighters[0]
		var got: String = f.move.id if f.move else {Fighter.St.AIR: "suelta" if f.vel.y > -5.0 else "salto", Fighter.St.AIRDASH: "dash"}.get(f.state, "?")
		ok(got == t[1], "trapecio > %s dio %s" % [t[1], got])
	# Contra la esquina no se sale del escenario
	var mc := new_match("flambe", "aurelio", 300)
	mc.fighters[0].pos.x = 840
	mc.fighters[1].pos.x = 930
	play(mc, [[Controls.U, 0, 2], [0, 0, 60]])
	ok(absf(mc.fighters[0].pos.x) <= Match.WALL, "trapecio en la esquina")
	# Aro: tres distancias, y atravesarlo dispara el Salto Mortal
	for k: Array in [["L", 150.0], ["M", 300.0], ["H", 460.0]]:
		var m := new_match("flambe", "aurelio", 1000)
		var f := m.fighters[0]
		var x0 := f.pos.x
		f.start_move("214" + k[0])
		play(m, [[0, 0, 32]])
		ok(m.projectiles.size() == 1 and absf(m.projectiles[0].pos.x - x0 - k[1]) < 3.0, "aro %s en su sitio" % k[0])
		f.pos = Vector2(m.projectiles[0].pos.x - 140, -150)
		f.set_state(Fighter.St.AIR)
		f.vel = Vector2(9, -6)
		var launched := false
		for i in 40:
			m.tick(0, 0)
			launched = launched or (f.move != null and f.move.id == "jT")
		ok(launched and m.projectiles.is_empty(), "atraviesa el aro %s" % k[0])
	var mh := new_match("flambe", "aurelio", 1000)
	mh.fighters[0].start_move("214L")
	play(mh, [[0, 0, 32], [F, 0, 60]])
	ok(mh.projectiles.size() == 1, "andando por debajo no pasa nada")
	# Tragafuegos a través del aro: se gasta el aro y sale un fénix distinto con cada fuerza
	var birds: Array = []
	for k: Array in [["L", 150.0], ["M", 220.0], ["H", 300.0]]:
		var m := new_match("flambe", "aurelio", 900)
		var f := m.fighters[0]
		var o := m.fighters[1]
		f.start_move("214L")
		play(m, [[0, 0, 40]])
		m.projectiles[0].pos.x = f.pos.x + k[1]
		f.start_move("236" + k[0])
		var bird: Projectile = null
		var low := 0.0
		var wall := false
		for i in 170:
			m.tick(0, 0)
			for p in m.projectiles:
				if p.kind == "phoenix": bird = p
			low = minf(low, o.pos.y)
			wall = wall or o.bounce_wall
		ok(bird != null, "236%s por el aro da un fénix" % k[0])
		ok(o.hp < 1000 - 60, "el fénix %s llega a 900 de distancia: vida %d" % [k[0], o.hp])
		var gone := true
		for p in m.projectiles: gone = gone and p.kind != "hoop"
		ok(gone, "el aro se gasta")
		birds.append([bird.vel.x, low < -120.0, wall])
	ok(birds[0][0] > birds[1][0] and birds[1][0] > birds[2][0], "velocidades distintas: %s" % [birds])
	ok(not birds[0][1] and birds[1][1] and birds[2][2], "M levanta y H estampa: %s" % [birds])
	# Sin aro, o si el fuego no lo alcanza, el 236 es el de siempre
	for far_ in [false, true]:
		var m := new_match("flambe", "aurelio", 900)
		if far_:
			m.fighters[0].start_move("214H")
			play(m, [[0, 0, 40]])
		m.fighters[0].start_move("236L")
		var any := false
		for i in 60:
			m.tick(0, 0)
			for p in m.projectiles: any = any or p.kind == "phoenix"
		ok(not any and m.fighters[1].hp == 1000, "sin atravesar el aro no hay fénix")
	# Meteoro a través del aro: explota al caer
	var mm := new_match("flambe", "aurelio", 700)
	mm.fighters[0].start_move("214M")
	play(mm, [[0, 0, 40]])
	mm.fighters[0].pos = Vector2(mm.projectiles[0].pos.x - 110, -250)
	mm.fighters[0].set_state(Fighter.St.AIR)
	mm.fighters[0].start_move("j236")
	var saw := {}
	for i in 60:
		mm.tick(0, 0)
		if mm.fighters[0].move: saw[mm.fighters[0].move.id] = true
		for p in mm.projectiles: saw[p.kind] = true
	ok(saw.has("j236F") and saw.has("blast"), "Meteoro por el aro: %s" % [saw.keys()])
	ok(mm.fighters[0].state == Fighter.St.IDLE, "y acaba de pie")
	# Fuego: quema después del golpe, no remata y no quema a quien se cubre
	for guard: bool in [false, true]:
		var m := new_match("flambe", "aurelio", 190)
		m.fighters[0].start_move("236M")
		play(m, [[0, B if guard else 0, 45]])
		var hp := m.fighters[1].hp
		play(m, [[0, 0, 200]])
		ok((hp - m.fighters[1].hp > 15) == not guard, "quemadura con guardia %s: %d" % [guard, hp - m.fighters[1].hp])
	mh = new_match("flambe", "aurelio", 600)
	mh.fighters[1].hp = 5
	mh.fighters[1].burn = 200
	play(mh, [[0, 0, 220]])
	ok(mh.fighters[1].hp == 1 and mh.phase == Match.Phase.FIGHT, "el fuego no remata")
	# Pisotón: rebota y puede seguir
	mh = new_match("flambe", "aurelio", 20)
	mh.fighters[0].pos.y = -330
	mh.fighters[0].set_state(Fighter.St.AIR)
	mh.fighters[0].start_move("j2H")
	var up := 0.0
	for i in 40:
		mh.tick(0, 0)
		up = minf(up, mh.fighters[0].vel.y)
	ok(up < -14.0 and mh.fighters[1].hp < 1000, "el pisotón rebota")
	ok(CharacterData.load_by_key("flambe").air_jumps == 2, "dos saltos en el aire")


func personality() -> void:
	# Frases para todos los cruces, y sin textos kilométricos
	for a: String in ALL:
		for b: String in ALL:
			var t := Voces.talk(a, b)
			ok(t.size() == 2 and t[0][0] != t[1][0] and t[0][1].length() < 85 and t[1][1].length() < 85, "diálogo %s contra %s" % [a, b])
			ok(Voces.win(a, b) != "", "frase de victoria de %s" % a)
		ok(Voces.taunt(a) != "" and Voces.PITCH.has(a), a + ": burla y voz")
		var cd := CharacterData.load_by_key(a)
		for id: String in ["win", "taunt", "fidget", "tired"]:
			var ks: Array = cd.anims[id].keys
			var sorted := true
			for i in range(1, ks.size()): sorted = sorted and ks[i][0] > ks[i - 1][0]
			ok(sorted, "%s: tiempos de %s" % [a, id])
		# La burla sale con los dos botones, aunque uno llegue tarde, y da tinta al acabar
		for late: Array in [[], [[Controls.U, 0, 2]], [[Controls.THROW, 0, 2]]]:
			var m := new_match(a, "aurelio", 700)
			m.fighters[0].charge = m.fighters[0].data.charge_max
			play(m, late + [[Controls.U | Controls.THROW, 0, 3]])
			ok(m.fighters[0].move != null and m.fighters[0].move.id == "taunt", "%s: burla con entrada %s" % [a, late])
			ok(m.fighters[0].charge == m.fighters[0].data.charge_max, a + ": la burla no gasta cargas")
			play(m, [[0, 0, 70]])
			ok(m.fighters[0].meter >= 12.0 and m.fighters[0].state == Fighter.St.IDLE, a + ": la burla da tinta")
	var mb := new_match("aurelio", "morvane", 130)
	mb.fighters[0].start_move("taunt")
	play(mb, [[0, Controls.L, 2], [0, 0, 20]])
	ok(mb.fighters[0].hp < 1000 and mb.fighters[0].meter < 12.0, "burlarse de cerca se paga")
	# Presentación: dura lo suyo solo en el primer asalto, y un golpe la salta
	for skip: bool in [false, true]:
		var m := Match.new()
		m.grand = true
		m.setup(CharacterData.load_by_key("toki"), CharacterData.load_by_key("osario"))
		var n := 0
		var cards := 0
		while m.phase == Match.Phase.INTRO and n < 2000:
			m.tick(0, Controls.L if skip and n == 60 else 0)
			n += 1
			for e in m.take_events(): cards += int(e.type == "round_card")
		ok(cards == 1, "el asalto se anuncia una vez")
		ok(n == (60 + Match.INTRO_FRAMES if skip else Match.SHOW + Match.INTRO_FRAMES), "presentación %s: %d frames" % ["saltada" if skip else "entera", n])
		ok(m.fighters[1].state == Fighter.St.IDLE, "el golpe de saltar no ataca")
		m.round_no = 2
		m.start_round()
		ok(m.show_frames() == 0, "el segundo asalto va directo")


func scenery() -> void:
	# --- Escenarios: uno por personaje, todos se construyen y siguen a la cámara
	ok(Stage.NAMES.size() == Menu.ROSTER.size() + 1, "un escenario por personaje y la sala")
	for id: String in Stage.NAMES:
		var st := Stage.make(id)
		st.game = new_match()
		for x in [-400.0, 400.0]: st.step(Vector2(x, -600.0))
		ok(id == "sala" or st.layers.size() >= 6, "%s tiene %d capas" % [id, st.layers.size()])
		for l in st.layers:
			ok(l.depth >= 0.0 and l.depth < 1.0 and l.position.is_finite(), id + ": capa en su sitio")
		st.free()
	var sel := Menu.new()
	# Pantalla de escenarios: elegir, dar la vuelta, y cada modo recuerda el suyo
	var got: Array = []
	sel.chosen.connect(func(what: String, value: Variant) -> void: got.append([what, value]))
	sel.open("select")
	sel.locked = [true, false]
	sel.input(Controls.L, 0, false, false)
	ok(sel.screen == "stage" and got.is_empty(), "tras los personajes, el escenario")
	sel.input(0, Controls.DOWN, false, false)
	sel.input(Controls.L, 0, false, false)
	ok(sel.place == 1 and sel.pick_place() == "castillo" and got == [["fight", ["aurelio", "morvane"]]], "elegir escenario fijo")
	sel.open("stage")
	ok(sel.index == 1, "recuerda el último")
	# La ruleta de escenarios: salen todos, sala blanca incluida, y la aguja señala el que toca
	var seen := {}
	got.clear()
	for i in 400:
		sel.open("stage")
		if i % 2: sel.input(Controls.DASH, 0, false, false)
		else:
			sel.index = 0
			sel.input(0, 0, true, false)
		if sel.wheel == null or not got.is_empty(): return ok(false, "la ruleta no ha salido")
		if i == 0:
			var turns := 0
			while not sel.wheel.stopped():
				sel.wheel.step()
				turns += 1
			ok(turns == Sorteo.STOP and got.is_empty(), "gira un rato y enseña el resultado antes de seguir")
		else: sel.input(Controls.L, 0, false, false)
		var here: String = sel.wheel.result()
		if sel.wheel.pool[sel.wheel.under()] != here: ok(false, "la aguja señala %s y sale %s" % [sel.wheel.pool[sel.wheel.under()], here])
		for t in Sorteo.HOLD + 2: sel.wheel.step()
		if got.size() != 1 or sel.pick_place() != here: ok(false, "sale %s y se juega en %s (%s)" % [here, sel.pick_place(), got])
		seen[here] = seen.get(here, 0) + 1
		got.clear()
	ok(seen.size() == Stage.NAMES.size() and seen.has("sala") and seen.values().min() >= 10, "salen todos, también la sala: %s" % [seen])
	sel.open("stage")
	sel.input(Controls.DASH, 0, false, false)
	sel.input(0, 0, false, true)
	ok(sel.wheel == null and sel.screen == "stage" and got.is_empty(), "Esc deja la ruleta sin elegir")
	sel.place = 1
	sel.open("stage")
	sel.input(Controls.UP, 0, false, false)
	sel.input(Controls.UP, 0, false, false)
	ok(sel.index == Stage.NAMES.size(), "la lista da la vuelta")
	sel.input(0, 0, false, true)
	ok(sel.screen == "select" and not sel.locked[0] and sel.place == 1, "volver no cambia nada")
	sel.for_training = true
	ok(sel.pick_place() == "sala", "la práctica empieza en la sala blanca")
	sel.open("stage")
	sel.input(Controls.DOWN, 0, false, false)
	sel.input(Controls.DOWN, 0, false, false)
	sel.input(0, 0, true, false)
	ok(sel.lab_place == 1 and sel.place == 1, "la práctica guarda el suyo")
	# Desde la pausa se cambia al vuelo
	got.clear()
	sel.here = "sala"
	sel.open("pause")
	sel.index = 3
	sel.input(Controls.RIGHT, 0, false, false)
	sel.input(Controls.LEFT, 0, false, false)
	sel.input(Controls.LEFT, 0, false, false)
	ok(got == [["place", "castillo"], ["place", "sala"], ["place", Stage.NAMES.keys()[-2]]] and sel.screen == "pause", "la pausa cambia el escenario: %s" % [got])
	sel.free()


func frames() -> void:
	# Ventaja real medida jugando, al bloquear y al golpear en suelo.
	for who: String in ALL:
		print("\n", who, "  mov   inicio activo recup | bloqueo  golpe  daño")
		for id: String in CharacterData.load_by_key(who).moves:
			var mv: Move = CharacterData.load_by_key(who).moves[id]
			if id.begins_with("j") or mv.kind in ["throw", "super", "unique"] or not mv.grab.is_empty() or (mv.hits.is_empty() and mv.projectile.is_empty()):
				continue
			var res: Array = []
			var dmg := 0
			for guard: bool in [true, false]:
				var m := new_match(who, "aurelio", 125)
				m.fighters[0].start_move(id)
				var hold := 0
				if guard:
					hold = B | (Controls.DOWN if mv.hits.is_empty() or mv.hits[0].guard != "high" else 0)
				m.advantage = -99
				var landed := [false]
				for i in 150:
					m.tick(0, bits(m.fighters[1], hold))
					if m.advantage != -99:
						break
				var launched: bool = not guard and not mv.hits.is_empty() and mv.hits[0].launch != Vector2.ZERO
				res.append("KD" if launched else ("--" if m.advantage == -99 else "%+d" % m.advantage))
				dmg = 1000 - m.fighters[1].hp
			print("  %-10s %5d %5d %6d | %6s %6s %6d" % [id, mv.startup, mv.active, mv.recovery, res[0], res[1], dmg])
			# Los pilares de Toki brotan lejos a propósito: ahí no se les exige golpear de cerca.
			var far: bool = mv.projectile.get("kind", "") in ["pillar", "soul", "hoop"] and mv.projectile.offset.x > 200 and not mv.projectile.get("track", false)
			# Y los paquetes M y H de Misiva caen más allá: se colocan, no se tiran a la cara
			far = far or (who == "misiva" and id in ["214M", "214H"])
			ok(dmg > 0 or far, who + " " + id + " no conecta de cerca")


func _key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)


func _pad(code: int, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = 0
	e.button_index = code as JoyButton
	e.pressed = down
	Input.parse_input_event(e)


func _pad_tap(code: int) -> void:
	_pad(code, true)
	await _wait(4)
	_pad(code, false)
	await _wait(3)


func _trigger_tap() -> void:
	for v: float in [1.0, 0.0]:
		var e := InputEventJoypadMotion.new()
		e.device = 0
		e.axis = JOY_AXIS_TRIGGER_LEFT
		e.axis_value = v
		Input.parse_input_event(e)
		await _wait(4)


## Grabar y reproducir con un mando, dentro del juego de verdad.
func _pad_tape(main: Node) -> void:
	Controls.fake_pads = [0]
	var tr: Training = main.battle.training
	var foe: Fighter = main.battle.game.fighters[1]
	var me: Fighter = main.battle.game.fighters[0]
	await _pad_tap(JOY_BUTTON_RIGHT_STICK)
	ok(tr.tape_mode == Training.Tape.OFF and tr.note > 0, "sin nada grabado, avisa")
	await _pad_tap(JOY_BUTTON_BACK)
	ok(tr.tape_mode == Training.Tape.RECORD, "Select empieza a grabar")
	var mine := me.pos.x
	_pad(JOY_BUTTON_DPAD_DOWN, true)
	await _wait(20)
	ok(foe.state == Fighter.St.CROUCH and me.state == Fighter.St.IDLE and absf(me.pos.x - mine) < 0.5, "grabando manejas al rival")
	_pad(JOY_BUTTON_DPAD_DOWN, false)
	await _wait(8)
	await _pad_tap(JOY_BUTTON_BACK)
	ok(tr.tape_mode == Training.Tape.OFF and tr.tape.size() > 25, "otra vez Select, y para")
	await _pad_tap(JOY_BUTTON_RIGHT_STICK)
	ok(tr.tape_mode == Training.Tape.PLAY, "R3 lo reproduce")
	var low := 0
	for i in tr.tape.size() * 2:
		await _wait(1)
		low += int(foe.state == Fighter.St.CROUCH)
	ok(low >= 30, "y el rival repite lo grabado, en bucle: %d" % low)
	await _pad_tap(JOY_BUTTON_RIGHT_STICK)
	ok(tr.tape_mode == Training.Tape.OFF, "R3 otra vez, y se queda quieto")
	# Con una dirección, Grabar cambia de hueco
	_pad(JOY_BUTTON_DPAD_LEFT, true)
	await _pad_tap(JOY_BUTTON_BACK)
	_pad(JOY_BUTTON_DPAD_LEFT, false)
	ok(tr.slot == 3 and tr.tape_mode == Training.Tape.OFF and tr.tape.is_empty() and tr.pool() == [0], "izquierda y Select: hueco 4")
	_pad(JOY_BUTTON_DPAD_RIGHT, true)
	await _pad_tap(JOY_BUTTON_BACK)
	_pad(JOY_BUTTON_DPAD_RIGHT, false)
	ok(tr.slot == 0, "y vuelve al 1")
	# La pantalla de grabaciones, con el teclado
	await _tap(KEY_ESCAPE)
	main.menu.index = main.menu.items().find("GRABACIONES DEL RIVAL")
	await _tap(KEY_ENTER)
	ok(main.menu.screen == "slots", "pantalla de grabaciones")
	await _tap(KEY_D)
	ok(tr.pool().is_empty(), "derecha: que no salga")
	await _tap(KEY_D)
	await _tap(KEY_S)
	await _tap(KEY_ENTER)
	ok(tr.slot == 1 and tr.pool() == [0], "Intro: grabar en el hueco 2")
	await _tap(KEY_W)
	await _tap(KEY_ENTER)
	await _tap(KEY_K)
	ok(main.menu.sure and not tr.slots[0].is_empty(), "borrar pide confirmación")
	await _tap(KEY_S)
	ok(not main.menu.sure, "moverse la cancela")
	for i in 3: await _tap(KEY_S)
	await _tap(KEY_D)
	ok(main.menu.index == 4 and tr.opts.when == 1, "cuándo salen")
	await _tap(KEY_A)
	await _tap(KEY_ESCAPE)
	ok(main.menu.screen == "train" and main.menu.items()[main.menu.index] == "GRABACIONES DEL RIVAL", "Esc vuelve a donde estaba")
	await _tap(KEY_ESCAPE)
	ok(not main.menu.visible and tr.opts.when == 0, "y al combate")
	# Reiniciar con el gatillo: en el sitio, en la esquina y sin perder lo grabado
	var kept := tr.tape.size()
	me.pos.x = 300.0
	await _trigger_tap()
	ok(me.pos.x < -100.0 and foe.pos.x == -me.pos.x and tr.spot == 0 and tr.tape.size() == kept, "L2 devuelve a cada uno a su sitio: %s y %s, %d, cinta %d de %d" % [me.pos.x, foe.pos.x, tr.spot, tr.tape.size(), kept])
	_pad(JOY_BUTTON_DPAD_RIGHT, true)
	await _trigger_tap()
	_pad(JOY_BUTTON_DPAD_RIGHT, false)
	ok(tr.spot == 1 and main.battle.game.fighters[1].pos.x > 800.0, "con derecha, en esa esquina")
	_pad(JOY_BUTTON_DPAD_DOWN, true)
	await _trigger_tap()
	_pad(JOY_BUTTON_DPAD_DOWN, false)
	ok(tr.spot == 0, "con abajo, otra vez al centro")
	await _wait(10)
	await _pad_tap(JOY_BUTTON_RIGHT_STICK)
	await _wait(12)
	await _trigger_tap()
	ok(tr.tape_mode == Training.Tape.PLAY and tr.tape_at < 10, "reiniciar mientras reproduce empieza la grabación desde el principio")
	await _pad_tap(JOY_BUTTON_RIGHT_STICK)
	me = main.battle.game.fighters[0]
	# Mantenerlo pulsado cuenta una sola vez, y en la pausa no hace nada
	_pad(JOY_BUTTON_BACK, true)
	await _wait(30)
	ok(tr.tape_mode == Training.Tape.RECORD, "mantenido no se dispara varias veces")
	_pad(JOY_BUTTON_BACK, false)
	await _wait(3)
	await _pad_tap(JOY_BUTTON_BACK)
	await _tap(KEY_ESCAPE)
	await _pad_tap(JOY_BUTTON_BACK)
	ok(main.menu.visible and tr.tape_mode == Training.Tape.OFF, "en el menú no graba")
	# Cambiarlo desde la pantalla de controles, pulsando el botón nuevo
	main.menu.open("remap")
	main.menu.column = 2
	main.menu.index = Controls.actions_of(2).find(Controls.TAPE) + 1
	await _wait(14)
	await _tap(KEY_ENTER)
	ok(main.menu.listening, "espera el botón nuevo")
	await _pad_tap(JOY_BUTTON_LEFT_STICK)
	ok(Controls.binds[2][Controls.TAPE] == [JOY_BUTTON_LEFT_STICK], "grabar pasa a L3")
	main.menu.column = 0
	await _wait(14)
	main.menu.open("train")
	await _tap(KEY_ESCAPE)
	await _pad_tap(JOY_BUTTON_BACK)
	ok(not main.menu.visible and tr.tape_mode == Training.Tape.OFF, "el de antes ya no graba")
	await _pad_tap(JOY_BUTTON_LEFT_STICK)
	ok(tr.tape_mode == Training.Tape.RECORD, "el nuevo sí")
	await _pad_tap(JOY_BUTTON_LEFT_STICK)
	Controls.reset_binds(2)
	tr.tape.clear()
	Controls.fake_pads = []


func _tap(k: Key, frames_ := 3) -> void:
	_key(k, true)
	for i in frames_: await get_tree().physics_frame
	_key(k, false)
	for i in 3: await get_tree().physics_frame


func _wait(n: int) -> void:
	for i in n: await get_tree().physics_frame


func flow() -> void:
	# El juego real, manejado con pulsaciones de teclado de principio a fin.
	Engine.time_scale = 1.0
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(40)
	ok(main.menu.screen == "title" and main.menu.visible, "arranca en la portada")
	for i in 6: await _tap(KEY_S)
	ok(main.menu.index == 6, "el menú baja con S")
	await _tap(KEY_J)
	ok(main.menu.screen == "learn", "Aprender agrupa tutorial, práctica y retos")
	await _tap(KEY_S)
	await _tap(KEY_J)
	await _wait(70)
	ok(main.menu.screen == "select", "entrenamiento lleva a la selección")
	# El sorteo, jugando de verdad: gira solo, elige y pasa al rival
	await _tap(Controls.binds[0][Controls.DASH][0])
	ok(not main.menu.locked[0] and main.menu.wheel != null, "Dash saca la ruleta")
	await _wait(Sorteo.STOP + Sorteo.HOLD + 20)
	ok(main.menu.locked[0] and main.menu.screen == "select" and not main.menu.shut(main.menu.picks[0]), "sale uno y toca el rival")
	await _tap(KEY_ESCAPE)
	ok(not main.menu.locked[0], "y se puede deshacer")
	main.menu.picks = [0, 1]
	await _tap(KEY_J)
	ok(main.menu.locked[0] and not main.menu.locked[1], "J1 confirma primero")
	await _tap(KEY_D)
	ok(main.menu.picks[1] == 2, "el rival puede ser Salitre")
	await _tap(KEY_ENTER)
	ok(main.menu.screen == "stage" and main.battle == null, "después se elige el escenario")
	await _tap(KEY_S)
	await _tap(KEY_S)
	await _tap(KEY_J)
	await _wait(80)
	ok(main.battle != null and main.battle.game.fighters[1].data.key == "salitre" and not main.menu.visible, "empieza el combate")
	if main.battle == null:
		return
	ok(main.place == "castillo" and main.battle.stage.get_script().resource_path.ends_with("castillo.gd"), "práctica en el escenario elegido")
	var me: Fighter = main.battle.game.fighters[0]
	var x := me.pos.x
	_key(KEY_D, true)
	await _wait(12)
	ok(me.pos.x > x + 20, "camina con D")
	_key(KEY_D, false)
	await _wait(12)
	await _pad_tape(main)
	_key(KEY_J, true)
	await _wait(3)
	ok(me.state == Fighter.St.ATTACK and me.move.id == "5L", "ataca con J")
	_key(KEY_J, false)
	await _wait(30)
	await _tap(KEY_W)
	await _wait(8)
	ok(me.airborne(), "salta con W")
	await _tap(KEY_O)
	ok(me.state == Fighter.St.AIRDASH or me.air_dashes == 0, "dash aéreo con O")
	await _wait(60)
	await _tap(KEY_F2)
	ok(main.training.opts.stance == 1, "F2 cambia la postura del rival")
	await _tap(KEY_ESCAPE)
	ok(main.battle.paused and main.menu.screen == "train", "Esc pausa")
	var t: int = main.battle.game.tick_no
	await _wait(10)
	ok(main.battle.game.tick_no == t, "la pausa detiene la partida")
	await _tap(KEY_ESCAPE)
	ok(not main.battle.paused, "Esc reanuda")
	# Avanzar frame a frame
	await _tap(KEY_F6)
	t = main.battle.game.tick_no
	await _wait(10)
	ok(main.battle.game.tick_no == t, "F6 congela")
	await _tap(KEY_F7)
	await _tap(KEY_F7)
	ok(main.battle.game.tick_no == t + 2, "F7 avanza de uno en uno: %d" % (main.battle.game.tick_no - t))
	await _tap(KEY_F6)
	# Grabar al rival y reproducirlo
	await _tap(KEY_F2)
	await _tap(KEY_F2)
	await _tap(KEY_F2)
	ok(main.training.opts.stance == 0, "la postura da la vuelta")
	await _tap(KEY_F3)
	await _tap(KEY_F4)
	var rx: float = main.battle.game.fighters[1].pos.x
	await _tap(KEY_A, 20)
	ok(main.battle.game.fighters[1].pos.x < rx - 20, "al grabar manejo al rival")
	await _tap(KEY_F4)
	await _tap(KEY_F3)
	rx = main.battle.game.fighters[1].pos.x
	await _tap(KEY_F5)
	await _wait(18)
	ok(main.battle.game.fighters[1].pos.x < rx - 20 and main.training.tape_mode == Training.Tape.PLAY, "F5 reproduce la grabación")
	await _tap(KEY_F5)
	# Cambio de personaje al vuelo, dentro del menú de entrenamiento
	await _tap(KEY_ESCAPE)
	ok(main.menu.screen == "train", "menú de entrenamiento")
	await _tap(KEY_RIGHT)
	ok(main.battle.game.fighters[0].data.key == "morvane" and main.menu.visible and main.battle.paused, "cambio mi personaje sin salir")
	await _tap(KEY_DOWN)
	await _tap(KEY_LEFT)
	ok(main.battle.game.fighters[1].data.key == "morvane" and main.battle.views[1].puppet.pal != main.battle.views[0].puppet.pal, "cambio al rival, con otra paleta")
	await _tap(KEY_DOWN)
	await _tap(KEY_DOWN)
	await _tap(KEY_RIGHT)
	ok(main.training.opts.guard == 1, "opción de bloqueo")
	await _tap(KEY_LEFT)
	me = main.battle.game.fighters[0]
	await _tap(KEY_ESCAPE)
	t = main.battle.game.tick_no
	await _wait(10)
	ok(main.battle.game.tick_no > t and not main.menu.visible, "sigue el entrenamiento")
	# Ajustes desde la pausa: volumen y cambiar una tecla pulsándola
	await _tap(KEY_ESCAPE)
	for i in 2 + Training.OPTIONS.size(): await _tap(KEY_DOWN)
	t = main.battle.game.tick_no
	await _tap(KEY_RIGHT)
	ok(main.battle.stage.get_script().resource_path.ends_with("catedral.gd") and main.battle.game.tick_no == t, "cambio de escenario en plena práctica")
	for i in 4: await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	ok(main.menu.screen == "settings", "ajustes desde la pausa")
	var vol: int = Sfx.levels.general
	await _tap(KEY_LEFT)
	ok(Sfx.levels.general == vol - 1, "bajar volumen")
	for i in 3: await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	ok(main.menu.screen == "remap", "pantalla de controles")
	for i in Controls.ACTIONS.find(Controls.U) + 1: await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	ok(main.menu.listening, "espera la tecla nueva")
	await _tap(KEY_X)
	await _wait(16)
	ok(Controls.binds[0][Controls.U] == [KEY_X] and not main.menu.listening and main.menu.screen == "remap", "Único en la X")
	for i in 3: await _tap(KEY_ESCAPE)
	ok(not main.menu.visible and not main.battle.paused, "vuelta al combate desde ajustes")
	await _wait(5)
	_key(KEY_X, true)
	await _wait(3)
	ok(me.state == Fighter.St.ATTACK and me.move.id == "U", "la X nueva saca el Único")
	_key(KEY_X, false)
	Controls.reset_binds(0)
	await _wait(30)
	# Fin de partida y revancha
	main.battle.game.phase = Match.Phase.MATCH_END
	main._on_finished(0)
	ok(main.menu.screen == "result" and not main.menu.paper.news.is_empty(), "resultado con su periódico")
	await _tap(KEY_J)
	ok(main.menu.screen == "result" and main.menu.visible, "un botonazo tardío no elige nada")
	await _wait(18)
	var old: Battle = main.battle
	await _tap(KEY_J)
	await _wait(80)
	ok(main.battle != null and main.battle != old and not main.menu.visible, "revancha")
	await _tap(KEY_ESCAPE)
	await _tap(KEY_W)
	await _tap(KEY_J)
	await _wait(80)
	ok(main.menu.screen == "title" and main.battle == null, "vuelta al menú")
	# Retos: elegir a Kaze con otro color, ver la demostración y salir a otro reto
	main.menu.open("learn")
	main.menu.index = 2
	await _tap(KEY_J)
	await _wait(70)
	ok(main.menu.screen == "select" and main.menu.for_trials, "los retos piden un solo personaje")
	for i in 7: await _tap(KEY_D)
	ok(main.menu.picks[0] == 7, "Kaze señalada")
	await _tap(KEY_K)
	await _tap(KEY_K)
	ok(main.menu.tint(0) == 2, "el golpe medio cambia el color")
	await _tap(KEY_J)
	ok(main.menu.screen == "trials" and main.menu.index == 0, "lista de retos")
	await _tap(KEY_J)
	await _wait(80)
	ok(main.battle != null and main.battle.training.trial != null and main.battle.game.fighters[0].data.key == "kaze", "empieza el reto")
	if main.battle == null or main.battle.training.trial == null: return
	ok(main.battle.views[0].puppet.pal == main.battle.game.fighters[0].data.rig.palettes[2], "con el color elegido")
	await _tap(KEY_F5)
	ok(main.battle.training.trial.demo_on, "F5 enseña la demostración")
	await _wait(80)
	ok(not Trial.solved("kaze", 0), "verla no cuenta como conseguido")
	await _wait(130)
	ok(not main.battle.training.trial.demo_on and main.battle.training.trial.index == 0, "y luego te toca a ti")
	main.battle.set_trial(1)
	for i in 6: await get_tree().physics_frame
	await _tap(KEY_K)
	await _wait(40)
	ok(Trial.solved("kaze", 1), "un Kime a su distancia supera el segundo reto")
	await _wait(130)
	ok(main.battle.training.trial.index == 2, "y pasa solo al siguiente")
	await _tap(KEY_F4)
	ok(main.battle.training.trial.index == 1, "F4 vuelve al anterior")
	await _tap(KEY_ESCAPE)
	ok(main.menu.screen == "trial_pause" and main.battle.paused, "pausa de los retos")
	main.menu.index = 5
	await _tap(KEY_J)
	await _wait(80)
	ok(main.menu.screen == "trials" and main.battle == null and main.menu.index == 0, "vuelta a la lista")
	# La música acompaña al escenario
	main.mode = "cpu"
	main.place = "circo"
	main.last_pair = ["flambe", "flambe"]
	main.last_tints = [3, 4]
	main.start_battle()
	ok(Sfx.song == "circo", "suena la del circo")
	main._on_menu("place", "dojo")
	ok(Sfx.song == "dojo", "y cambia al cambiar de escenario")
	# Avisos de un golpe que ya se ha cortado: no tienen que dar error
	var loose: Fighter = main.battle.game.fighters[0]
	loose.set_state(Fighter.St.HIT)
	var known := 0
	for id: String in loose.data.moves:
		main.battle._event({"type": "move", "id": id, "pos": Vector2.ZERO, "fighter": 0, "sound": loose.data.moves[id].sound})
		known += 1
	main.battle._event({"type": "super_flash", "fighter": 0, "pos": Vector2.ZERO})
	main.battle._event({"type": "swing", "pos": Vector2.ZERO, "fighter": 0, "sound": "whip"})
	ok(known > 20 and loose.move == null, "golpes cortados en el mismo frame")
	main._drop_battle()
	# Modo Caos contra la CPU: menú, ruleta y partida
	main.menu.open("title")
	await _wait(3)
	main.menu.index = 3
	await _tap(KEY_J)
	ok(main.menu.screen == "chaos", "el Modo Caos tiene su pantalla")
	await _tap(KEY_J)
	await _wait(70)
	ok(main.menu.screen == "select" and not main.menu.two_players and main.mode == "chaos", "caos contra la CPU")
	main.menu.picks = [8, 0]
	await _tap(KEY_J)
	main.menu.picks[1] = 6
	await _tap(KEY_J)
	ok(main.menu.screen == "stage" and main.menu.index == 0, "sin escenario fijo, espera en Al azar")
	await _tap(KEY_J)
	ok(main.menu.wheel != null and main.battle == null, "Al azar saca la ruleta de escenarios")
	await _wait(30)
	await _tap(KEY_J)
	ok(main.menu.wheel.stopped() and main.battle == null, "un golpe la para y enseña lo que ha salido")
	var lands: String = main.menu.wheel.result()
	await _wait(12)
	await _tap(KEY_J)
	await _wait(75)
	if main.battle == null: return ok(false, "el caos no empieza")
	ok(main.place == lands and main.battle.stage.get_script().resource_path.ends_with(lands + ".gd") or lands == "sala", "se pelea donde ha caído: %s" % lands)
	var cg: Match = main.battle.game
	ok(cg.chaos and cg.need == 3 and cg.dealt.size() == 1 and main.battle.ruleta != null, "ruleta lista: %s" % [cg.dealt])
	cg.dealt = ["cambio"]
	await _tap(KEY_J)
	await _wait(150)
	ok(cg.swapped and main.battle.views[0].puppet.key == "flambe" and main.battle.views[1].puppet.key == "filomena" and main.battle.dolls[1] != null and main.battle.dolls[0] == null, "los dibujos también cambian de papel")
	main._on_finished(0)
	ok(main.menu.winner_name == "¡HAS GANADO!" and main.menu.winner_key == "flambe", "el resultado dice quién gana")
	main._drop_battle()
	# Arcade de principio a fin
	main.menu.open("title")
	await _wait(3)
	await _tap(KEY_J)
	await _wait(70)
	ok(main.menu.screen == "select" and main.menu.for_arcade, "el Arcade pide protagonista")
	main.menu.picks = [2, 1]
	await _tap(KEY_J)
	await _wait(70)
	ok(main.menu.screen == "arcade" and main.arcade.who == "salitre" and main.arcade.order.size() == 9 and main.arcade.order[-1] == "lumen", "recorrido de nueve combates")
	ok(main.arcade.order[7] == "fortuna" and main.arcade.order[3] == "voltia" and not "salitre" in main.arcade.order, "su encuentro a mitad y su rival al final")
	for stop in 9:
		await _wait(16)
		await _tap(KEY_J)
		await _wait(80)
		if stop in [3, 7]:
			ok(main.menu.screen == "scene" and main.battle == null and main.menu.part == ("meet" if stop == 3 else "before") and Sfx.song == main.arcade.stage(), "capítulo antes del combate %d" % (stop + 1))
			if stop == 3:
				# Se lee entera, a golpe de botón
				for k in 40:
					if main.menu.screen != "scene" or main.iris.busy(): break
					await _wait(14)
					await _tap(KEY_J)
			else: await _tap(KEY_ESCAPE)
			await _wait(150)
		if main.battle == null:
			ok(false, "combate %d no empieza" % stop)
			return
		var g: Match = main.battle.game
		ok(g.fighters[1].data.key == main.arcade.order[stop] and main.place == main.arcade.stage(), "combate %d: %s en %s" % [stop + 1, g.fighters[1].data.key, main.place])
		ok(g.boss == (stop == 8) and Sfx.song == ("lumen" if stop == 8 else main.place), "música y jefe en su sitio")
		if stop == 0:
			# Perder lleva a continuar, y se repite el mismo combate
			main._on_finished(1)
			await _wait(70)
			ok(main.menu.screen == "continue" and main.arcade.step == 0, "perder pregunta si continuar")
			await _tap(KEY_J)
			await _wait(80)
			ok(main.battle != null and main.arcade.continues == 1 and main.battle.game.fighters[1].data.key == main.arcade.order[0], "se repite el combate")
			await _tap(KEY_ESCAPE)
			ok(main.menu.screen == "arcade_pause", "pausa del Arcade")
			await _tap(KEY_ESCAPE)
		main._on_finished(0)
		ok(main.menu.screen == "press" and Prensa.NAME[main.menu.paper.news.facts.g] == "Tío Salitre", "cada victoria sale en el periódico")
		await _wait(20)
		await _tap(KEY_J)
		await _wait(70)
		if stop == 7:
			ok(main.menu.screen == "scene" and main.menu.part == "after", "y otro después de vencer a su rival")
			await _wait(14)
			await _tap(KEY_ESCAPE)
			await _wait(80)
			ok(main.menu.screen == "arcade" and Historias.count() == 3, "tres capítulos vistos: %d" % Historias.count())
	ok(main.menu.screen == "ending" and Sfx.song == "final" and main.battle == null, "tras el jefe, el final")
	ok(Paletas.gold_open("salitre") and not Paletas.gold_open("toki"), "gana el oro solo quien lo termina")
	for i in 3:
		await _wait(16)
		await _tap(KEY_J)          # termina de escribir
		await _wait(16)
		await _tap(KEY_J)          # siguiente cartel
	ok(main.menu.page == 3, "tres carteles y los créditos")
	await _wait(16)
	await _tap(KEY_J)
	await _wait(70)
	ok(main.menu.screen == "title", "y de vuelta a la portada")
	ok(Trofeos.has("arcade") and not Trofeos.has("invicto"), "trofeo del Arcade; sin continuar, no")
	# Un combate entero contra la CPU, su repetición, y volver
	main.mode = "cpu"
	main.last_pair = ["fortuna", "proyec"]
	main.last_tints = [1, 2]
	main.place = "casino"
	main.fresh = false
	main.start_battle()
	var bt: Battle = main.battle
	var pilot := CpuPlayer.new(bt.game.fighters[0], 2, 5)
	bt.set_physics_process(false)
	for i in 20000:
		if bt.over: break
		bt.forced[0] = pilot.read()
		bt.advance()
	var want := [bt.game.match_winner, bt.game.fighters[0].hp, bt.game.fighters[1].hp, bt.game.fighters[1].data.key, bt.cron.best_combo.duplicate()]
	ok(bt.over and main.menu.screen == "result" and main.last_tape != null and "VER REPETICIÓN" in main.menu.items(), "el combate se graba solo")
	if main.last_tape == null: return
	await _wait(18)
	ok(main.menu.items()[2] == "VER REPETICIÓN" and Hemeroteca.list()[0].news.headline == main.menu.paper.news.headline, "la portada queda archivada")
	main.menu.index = 2
	await _tap(KEY_J)
	await _wait(80)
	ok(main.battle != null and main.battle.play != null and not main.menu.visible, "empieza la repetición")
	if main.battle == null or main.battle.play == null: return
	ok(main.battle.tape == null and main.battle.cron == null, "ver una repetición no graba ni da trofeos")
	await _tap(KEY_J)
	var stop: int = main.battle.game.tick_no
	await _wait(10)
	ok(main.battle.game.tick_no == stop, "pausa")
	await _tap(KEY_O)
	ok(main.battle.game.tick_no == stop + 1, "frame a frame")
	await _tap(KEY_D)
	ok(main.battle.game.tick_no == stop + 301, "cinco segundos adelante")
	await _tap(KEY_A)
	ok(main.battle.game.tick_no == stop + 1 and not main.battle.play.playing, "y atrás, sin perder la pausa: %d" % main.battle.game.tick_no)
	await _tap(KEY_K)
	ok(main.battle.play.clean, "se esconden los mandos")
	await _tap(KEY_W)
	ok(main.battle.play.speed == 3, "más deprisa")
	await _tap(KEY_ESCAPE)
	await _wait(80)
	ok(main.menu.screen == "result" and main.battle == null and main.menu.paper.visible, "al salir vuelve al periódico")
	# La sala, las repeticiones guardadas y El Ensayo
	main.menu.open("extras")
	await _wait(3)
	await _tap(KEY_J)
	ok(main.menu.screen == "trophies" and main.menu.page == 0, "sala de trofeos")
	await _tap(KEY_D)
	ok(main.menu.page == 1, "cifras y récords")
	await _tap(KEY_ESCAPE)
	await _tap(KEY_S)
	await _tap(KEY_J)
	var stored := Hemeroteca.list().size()
	ok(main.menu.screen == "covers" and main.menu.covers.size() == stored and stored >= 10, "hemeroteca con %d portadas" % stored)
	await _tap(KEY_S)
	ok(main.menu.index == 1 and main.menu.paper.news == main.menu.covers[1].news and main.menu.paper.visible, "se hojea")
	await _tap(KEY_K)
	ok(Hemeroteca.list()[1].fav, "se recorta")
	await _tap(KEY_ESCAPE)
	main.menu.index = 2
	await _tap(KEY_J)
	ok(main.menu.screen == "stories", "historias")
	await _tap(KEY_J)
	await _wait(10)
	ok(main.menu.screen == "stories", "lo que no se ha visto no se puede ver")
	main.menu.index = 6
	await _tap(KEY_J)
	await _wait(80)
	ok(main.menu.screen == "scene" and main.menu.hero == "salitre" and main.menu.part == "meet", "lo visto, sí")
	await _tap(KEY_ESCAPE)
	await _wait(80)
	ok(main.menu.screen == "stories" and main.menu.index == 6, "y vuelve a su sitio")
	await _tap(KEY_ESCAPE)
	# El Reparto: se pasa de uno a otro y se le da la vuelta a la ficha
	main.menu.index = 3
	await _tap(KEY_J)
	ok(main.menu.screen == "cast" and main.menu.index == 0 and main.menu.page == 0, "el reparto")
	await _tap(KEY_J)
	ok(main.menu.page == 1, "segunda página")
	await _tap(KEY_D)
	ok(main.menu.index == 1 and main.menu.page == 0, "el siguiente, por la primera")
	await _wait(40)
	ok(main.menu.preview.id == "catedral" and Sfx.song == "catedral", "en su casa y con su música")
	await _tap(KEY_A)
	await _tap(KEY_A)
	ok(main.menu.index == Menu.ROSTER.size() - 1 and main.menu.shut(main.menu.index), "El Proyeccionista, en blanco")
	await _tap(KEY_J)
	ok(main.menu.page == 0, "y no se le puede dar la vuelta")
	await _tap(KEY_ESCAPE)
	ok(main.menu.screen == "extras" and main.menu.index == 3 and Sfx.song == "title", "de vuelta a los extras")
	main.menu.index = 4
	await _tap(KEY_J)
	ok(main.menu.screen == "replays" and main.menu.tapes.size() >= 1, "lista de repeticiones")
	await _tap(KEY_K)
	ok(Grabacion.list()[0].info.fav, "favorita")
	await _tap(KEY_J)
	await _wait(80)
	ok(main.battle != null and main.battle.play != null, "se ve desde la lista")
	main.battle.seek(99999)
	ok(main.battle.play.ended and [main.battle.game.match_winner, main.battle.game.fighters[0].hp, main.battle.game.fighters[1].hp, main.battle.game.fighters[1].data.key] == want.slice(0, 4), "acaba igual que el original")
	await _tap(KEY_ESCAPE)
	await _wait(80)
	ok(main.menu.screen == "replays", "y vuelve a la lista")
	main.menu.open("learn")
	await _wait(3)
	await _tap(KEY_J)
	await _wait(80)
	ok(main.battle != null and main.battle.training.ensayo != null and main.battle.hud.speech.side == 1, "Don Astilla empieza a gritar")
	await _tap(KEY_F6)
	ok(main.battle.training.ensayo.index == 1, "F6 pasa de lección")
	await _tap(KEY_ESCAPE)
	ok(main.menu.screen == "lesson_pause", "pausa del Ensayo")
	main.menu.index = 2
	main.menu.input(Controls.LEFT, 0, false, false)
	ok(main.battle.training.ensayo.index == 0 and not main.battle.paused, "y desde la pausa también")
	main.battle.set_lesson(9)
	main.battle.training.ensayo.done = {"super": 1, "cancel": 1}
	await _wait(200)
	await _wait(80)
	ok(main.menu.screen == "learn" and Ensayo.finished() and Trofeos.has("ensayo"), "al terminar, trofeo y vuelta al menú")
	main.queue_free()
	await _wait(3)


## part: 1 los cinco primeros, 2 los cruces de Osario, 3 los de Flambé, 4 los de Kaze, 5 los de Filomena, 0 todos.
func soak(seed_: int, part := 0) -> void:
	# CPU contra CPU: busca bloqueos, valores imposibles y combos infinitos.
	var max_combo := 0
	var max_dmg := 0
	var won := {}
	var played := {}
	var used := {}
	var secs := 0.0
	var rounds := 0
	var dealt := {}
	var route := [[], []]
	var best: Array = []
	# Partes 6, 7 y 8: Fortuna, El Proyeccionista, Misiva y Kaze contra todos, desde los dos lados
	var solo: String = {6: "fortuna", 7: "proyec", 8: "misiva", 9: "kaze"}.get(part, "")
	var others := ALL.filter(func(k: String) -> bool: return k != solo)
	for n in range([0, 0, 20, 30, 42, 56, 0, 0, 0, 0][part], [72, 20, 30, 42, 56, 72, others.size() * 2, others.size() * 2, others.size() * 2, others.size() * 2][part]):
		var pair: Array = ([solo, others[n / 2]] if n % 2 == 0 else [others[n / 2], solo]) if solo != "" else [["aurelio", "morvane"], ["voltia", "aurelio"], ["morvane", "salitre"], ["voltia", "morvane"], ["aurelio", "salitre"], ["salitre", "voltia"],
			["morvane", "aurelio"], ["aurelio", "voltia"], ["salitre", "morvane"], ["morvane", "voltia"], ["salitre", "aurelio"], ["voltia", "salitre"],
			["toki", "aurelio"], ["morvane", "toki"], ["toki", "salitre"], ["voltia", "toki"], ["aurelio", "toki"], ["toki", "morvane"], ["salitre", "toki"], ["toki", "voltia"],
			["osario", "aurelio"], ["morvane", "osario"], ["osario", "salitre"], ["voltia", "osario"], ["osario", "toki"],
			["aurelio", "osario"], ["osario", "morvane"], ["salitre", "osario"], ["osario", "voltia"], ["toki", "osario"],
			["flambe", "aurelio"], ["morvane", "flambe"], ["flambe", "salitre"], ["voltia", "flambe"], ["flambe", "toki"], ["osario", "flambe"],
			["aurelio", "flambe"], ["flambe", "morvane"], ["salitre", "flambe"], ["flambe", "voltia"], ["toki", "flambe"], ["flambe", "osario"],
			["kaze", "aurelio"], ["morvane", "kaze"], ["kaze", "salitre"], ["voltia", "kaze"], ["kaze", "toki"], ["osario", "kaze"], ["kaze", "flambe"],
			["aurelio", "kaze"], ["kaze", "morvane"], ["salitre", "kaze"], ["kaze", "voltia"], ["toki", "kaze"], ["kaze", "osario"], ["flambe", "kaze"],
			["filomena", "aurelio"], ["morvane", "filomena"], ["filomena", "salitre"], ["voltia", "filomena"], ["filomena", "toki"], ["osario", "filomena"], ["filomena", "flambe"], ["kaze", "filomena"],
			["aurelio", "filomena"], ["filomena", "morvane"], ["salitre", "filomena"], ["filomena", "voltia"], ["toki", "filomena"], ["filomena", "osario"], ["flambe", "filomena"], ["filomena", "kaze"]][n]
		var m := Match.new()
		m.setup(CharacterData.load_by_key(pair[0]), CharacterData.load_by_key(pair[1]))
		var c1 := CpuPlayer.new(m.fighters[0], 1 + (n / 2 + seed_) % 2 if solo != "" else 1 + n % 2, seed_ * 100 + n)
		var c2 := CpuPlayer.new(m.fighters[1], 1 + (n / 2 + seed_) % 2 if solo != "" else 1 + n % 2, seed_ * 777 + n)
		var guard := 0
		while m.phase != Match.Phase.MATCH_END and guard < 60 * 420:
			guard += 1
			m.tick(c1.read(), c2.read())
			for f in m.fighters:
				max_combo = maxi(max_combo, f.combo_hits)
				max_dmg = maxi(max_dmg, f.combo_damage)
				if f.move:
					used[f.data.key + ":" + f.move.id] = true
				if not (is_finite(f.pos.x) and absf(f.pos.x) <= Match.WALL and f.pos.y <= 0.01 and f.pos.y > -900):
					ok(false, "posición imposible %s %s" % [f.data.key, f.pos])
					return
				if f.frame > 400 and f.state not in [Fighter.St.IDLE, Fighter.St.CROUCH, Fighter.St.WALK, Fighter.St.KO, Fighter.St.WIN]:
					ok(false, "%s atascado en estado %d" % [f.data.key, f.state])
					return
			for e in m.take_events():
				if e.type == "hit":
					var by := m.fighters[1 - e.fighter]
					var k: String = by.data.key.left(3) + ":" + ("muñeco" if e.element == "wood" else (by.move.id if by.move else "otros"))
					dealt[k] = dealt.get(k, 0) + e.damage
					if m.fighters[e.fighter].combo_hits <= 1: route[e.fighter] = []
					route[e.fighter].append(k)
					if route[e.fighter].size() > best.size(): best = route[e.fighter].duplicate()
		ok(m.phase == Match.Phase.MATCH_END, "la partida %d no termina" % n)
		secs += guard / 60.0
		rounds += m.round_no
		if m.match_winner >= 0:
			var tag: String = "%s>%s" % [pair[m.match_winner].left(3), pair[1 - m.match_winner].left(3)]
			won[tag] = won.get(tag, 0) + 1
	ok(max_combo < 40, "combo sospechoso de %d golpes" % max_combo)
	ok(max_dmg < 600, "combo de %d de daño" % max_dmg)
	print("  victorias ", won, " · combo máx ", max_combo, " golpes / ", max_dmg, " daño · ronda media %.0f s · movimientos usados %d" % [secs / rounds, used.size()])
	if "-v" in OS.get_cmdline_user_args():
		print("    combo más largo: ", " > ".join(best))
		var ks := dealt.keys()
		ks.sort_custom(func(x: String, y: String) -> bool: return dealt[x] > dealt[y])
		for k: String in ks: print("    %-10s %d" % [k, dealt[k]])


## Dos simulaciones unidas por una red mala. Lo confirmado debe ser idéntico en
## ambas y también a una partida limpia jugada con esas mismas entradas.
func net(seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for cfg: Array in [[0, 0.0, 0], [45, 0.05, 20], [110, 0.15, 70], [180, 0.25, 120]]:
		var lag: int = cfg[0]
		var duo: Array = ["filomena", "proyec"] if lag == 45 else (["misiva", "proyec"] if lag == 110 else (["fortuna", "misiva"] if lag == 180 else ["filomena", ALL[(seed_ + lag) % ALL.size()]]))
		var games: Array = []
		var rolls: Array = []
		var cpus: Array = []
		for i in 2:
			var m := Match.new()
			m.setup(CharacterData.load_by_key(duo[0]), CharacterData.load_by_key(duo[1]))
			games.append(m)
			rolls.append(Rollback.new(m, i))
			cpus.append(CpuPlayer.new(m.fighters[i], 2, seed_ * 50 + i + lag))
		var wire: Array = [[], []]      # paquetes en camino hacia cada lado
		var due := [0.0, 0.0]
		var crit := [[], []]
		var worst := 0
		var steps := 0
		var rewinds := 0
		var slowest := 0
		# J2 arranca 700 ms tarde y su reloj va un 1 % más rápido.
		for ms in 40000:
			for i in 2:
				if i == 1 and ms < 700:
					continue
				for p: Array in wire[i].duplicate():
					if p[0] <= ms:
						wire[i].erase(p)
						rolls[i].receive(p[1], ms)
				if ms < due[i]:
					continue
				due[i] = maxf(due[i], ms - 50.0) + (16.6667 if i == 0 else 16.5)
				var r: Rollback = rolls[i]
				var bits_: int = cpus[i].read()
				var t0 := Time.get_ticks_usec()
				if r.tick(bits_, ms):
					steps += 1
				slowest = maxi(slowest, Time.get_ticks_usec() - t0)
				worst = maxi(worst, r.last_rollback)
				rewinds += int(r.last_rollback > 0)
				for e in r.take_out():
					if e.type in Rollback.CRITICAL: crit[i].append(e.type)
				if rng.randf() >= cfg[1]:
					wire[1 - i].append([ms + lag + rng.randi_range(0, cfg[2]), r.packet(ms)])
		var a: Rollback = rolls[0]
		var b: Rollback = rolls[1]
		var n := mini(a.confirmed(), b.confirmed())
		ok(not a.desynced and not b.desynced, "lag %d: desincronizado" % lag)
		ok(n > 1500, "lag %d: solo %d frames confirmados" % [lag, n])
		ok(absi(a.frame - b.frame) <= Rollback.MAX_AHEAD * 2, "lag %d: un lado se adelanta %d frames" % [lag, a.frame - b.frame])
		ok(worst <= Rollback.MAX_AHEAD, "lag %d: rebobina %d frames" % [lag, worst])
		var clean := Match.new()
		clean.setup(CharacterData.load_by_key(duo[0]), CharacterData.load_by_key(duo[1]))
		var want: Array = []
		var last_at := -1
		var same := true
		var checked := 0
		for f in n:
			for r: Rollback in rolls:
				if r.bad < 0 and r.states.has(f) and f <= r.theirs.size():
					checked += 1
					same = same and StateIO.checksum(r.states[f]) == StateIO.checksum(StateIO.save(clean))
			clean.tick(a.mine[f], b.mine[f])
			for e in clean.take_events():
				if e.type in Rollback.CRITICAL:
					want.append(e.type)
					last_at = f
		ok(same and checked > 10, "lag %d: difiere de la partida limpia (%d estados)" % [lag, checked])
		ok(a.mine.slice(0, n) == b.theirs.slice(0, n) and b.mine.slice(0, n) == a.theirs.slice(0, n), "lag %d: entradas distintas" % lag)
		for i in 2:
			# Un aviso recién confirmado se entrega en el tick siguiente: al cortar aquí puede seguir en cola.
			var r: Rollback = rolls[i]
			if crit[i].size() < want.size():
				print("    J%d: aviso del frame %d de %d confirmados, en cola: %s" % [i + 1, last_at, n, r.held.keys()])
			var keys := r.held.keys()
			keys.sort()
			for f: int in keys:
				if f < n:
					for e in r.held[f]: crit[i].append(e.type)
			ok(crit[i].slice(0, want.size()) == want and crit[i].size() <= want.size() + 1, "lag %d: avisos %s, esperados %s" % [lag, crit[i], want])
		print("  lag %3d ms, pérdida %2d %%: %d frames en 40 s, rebobinado máx %d, en %d %% de los frames, ping medido %d ms, tick más lento %.1f ms" % [lag, cfg[1] * 100, n, worst, 100 * rewinds / steps, a.ping, slowest / 1000.0])


## El juego real en dos procesos que se conectan por 127.0.0.1.
func lobby(role: String) -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var o: Online = main.net
	o.bind_ip = "127.0.0.1"
	o.fake_lag = 60
	o.fake_loss = 0.1
	await _wait(20)
	var me := 0 if role == "host" else 1
	if role == "host":
		main._on_menu("net_host", false)
		ok(main.menu.screen == "hosting", "sala abierta")
	else:
		main.menu.open("joining")
		main._on_menu("net_join", "999.1.1.1")
		ok(not main.menu.net_good, "rechaza una dirección inválida")
		await _wait(60)
		main._on_menu("net_join", "127.0.0.1")
	if not await _until(func() -> bool: return main.menu.screen == "select", 600):
		ok(false, role + " no conecta: " + main.menu.net_text)
		return
	await _wait(40)
	ok(main.menu.side == me and main.menu.online, "cada uno en su lado")
	for round_ in 2:
		if round_ == 0:
			main.menu.input(Controls.L, 0, false, false)
			ok(main.menu.locked[me], "personaje elegido")
		else:
			main.menu.index = 0
			main.menu.input(Controls.L, 0, false, false)
		var old: int = main.battle.get_instance_id() if main.battle else 0
		if not await _until(func() -> bool: return main.battle != null and main.battle.get_instance_id() != old and main.battle.roll != null, 600):
			ok(false, "%s: no empieza el combate %d" % [role, round_])
			return
		var bt: Battle = main.battle
		for f in bt.game.fighters:      # combates cortos, igual en los dos lados
			f.data.hp = 90
			f.hp = 90
		var cpu := CpuPlayer.new(bt.game.fighters[me], 2, 9 + me)
		var limit := 3600
		while not bt.over and limit > 0 and main.battle == bt:
			limit -= 1
			bt.forced[me] = cpu.read()
			await get_tree().physics_frame
		ok(bt.over, "%s: el combate %d termina" % [role, round_])
		if main.battle != bt:
			ok(false, "corte: " + main.menu.net_text)
			return
		print("  %s combate %d: gana J%d, vida %d/%d, frame %d, ping %d ms" % [role, round_, bt.game.match_winner + 1, bt.game.fighters[0].hp, bt.game.fighters[1].hp, bt.roll.frame, bt.roll.ping])
		ok(main.menu.screen == "result", "resultado")
		await _wait(40)
	if role == "host":
		main._on_menu("net_leave", null)
		await _wait(60)
		ok(not o.active() and main.menu.screen == "title", "el anfitrión sale")
	else:
		ok(await _until(func() -> bool: return main.menu.screen == "notice", 600), "aviso de que el rival ha salido")
	main.queue_free()
	await _wait(3)


func _until(cond: Callable, frames_: int) -> bool:
	for i in frames_:
		if cond.call():
			return true
		await get_tree().physics_frame
	return cond.call()


# --- Retos de combos ---------------------------------------------------------

## Entradas (relativas) para cada paso, con las variantes que merece la pena probar.
func _ways(id: String, cd: CharacterData) -> Array:
	var D := Controls.DOWN
	var U := Controls.UP
	if id == "~salto": return [[[U | F, 5]], [[U, 5]]]
	if id == "~dash": return [[[Controls.DASH | F, 2], [F, 6]], [[Controls.DASH | F, 2], [F, 11]], [[Controls.DASH | F, 2], [F, 16]]]
	if id == "~aire": return [[[Controls.DASH | F, 2]]]
	id = id.trim_prefix("~")
	if id in ["U", "UO", "UD"]: return [[[Controls.U, 2]]]
	if id == "throw": return [[[Controls.THROW, 2]]]
	if id == "super": return [[[D, 2], [D | F, 2], [F, 2], [D, 2], [D | F, 2], [F, 1], [F | Controls.H, 3]]]
	if id.begins_with("@"):
		var sent: String = {"@roll": "214L", "@leap": "214M", "@spin": "214H"}.get(id, "")
		if sent == "": return [[[Controls.U | {"L": Controls.L, "M": Controls.M, "H": Controls.H}[id.right(1)], 2]]]
		id = sent
	id = id.trim_suffix("*")
	var level := id.count("+")
	var bare := id.replace("+", "")
	var air := bare.begins_with("j")
	var btn: int = {"L": Controls.L, "M": Controls.M, "H": Controls.H}.get(bare.right(1), Controls.M)
	var cmd := bare.trim_prefix("j").rstrip("LMH")
	var dirs: Array = {"": [0], "5": [0], "2": [D], "3": [D | F], "6": [F], "4": [B], "236": [D, D | F, F], "214": [D, D | B, B], "623": [F, D, D | F],
		"63214": [F, D | F, D, D | B, B]}[cmd]
	var hold := 3
	if level > 0:
		var h: Dictionary = cd.moves[bare].hold
		hold = int(h.at) + int(h.levels[level - 1]) + 3
	var seq: Array = []
	if dirs.size() > 1:
		for d: int in dirs: seq.append([d, 2])
	seq.append([int(dirs[-1]) | btn, hold])
	return [seq] if not air or dirs.size() > 1 else [seq]


var _tape: Array = []
var _budget := 0
var _deep := 0                   # hasta qué paso se ha llegado


func _run_step(m: Match, tr: Trial, school: Training, bits_: int) -> String:
	var pair := school.inputs(m, bits_, func() -> int: return 0)
	m.tick(pair[0], pair[1])
	_budget -= 1
	return tr.feed(m, m.take_events())


func _keep(m: Match, tr: Trial) -> Array:
	return [StateIO.save(m), tr.at, tr.done, tr.struck, tr.broken, tr.last_by, tr.last_serial, _tape.size(), tr.seen.duplicate()]


func _back(m: Match, tr: Trial, k: Array) -> void:
	StateIO.restore(m, k[0])
	tr.at = k[1]; tr.done = k[2]; tr.struck = k[3]; tr.broken = k[4]; tr.last_by = k[5]; tr.last_serial = k[6]; tr.seen = k[8].duplicate()
	_deep = maxi(_deep, tr.at)
	_tape.resize(k[7])


## Busca a fondo: para cada paso, prueba esperas hasta que el golpe entre sin cortar el combo.
func _search(m: Match, tr: Trial, school: Training) -> bool:
	if tr.done: return true
	var i := tr.at
	var shot := _keep(m, tr)
	for wait: int in ([0] if i == 0 else [0, 2, 4, 6, 9, 12, 15, 18, 22, 26, 31, 37]):
		for way: Array in _ways(tr.steps[i], m.fighters[0].data):
			if _budget <= 0: return false
			_back(m, tr, shot)
			var bad := false
			var line: Array = [[0, wait]] if wait > 0 else []
			line.append_array(way)
			line.append([0, 75 if tr.steps[i] != "super" and not "63214" in tr.steps[i] else 230])
			var last := line.size() - 1
			for q in line.size():
				for n in int(line[q][1]):
					var out := bits(m.fighters[0], line[q][0])
					_tape.append(out)
					if _run_step(m, tr, school, out) == "fail": bad = true
					if bad or tr.broken or (tr.at > i and q == last) or (tr.at > i and tr.done): break
				if bad or tr.broken or tr.done: break
			if not bad and not tr.broken and tr.at > i and _search(m, tr, school):
				return true
	return false


func _lesson(who: String, i: int) -> Array:
	var m := Match.new()
	m.setup(CharacterData.load_by_key(who), CharacterData.load_by_key("aurelio"), true)
	var school := Training.school()
	var tr := Trial.new(who, i)
	school.trial = tr
	tr.setup(m)
	m.take_events()
	return [m, tr, school]


## Para equilibrar: lo que quita de verdad cada super, de cerca y de lejos.
func supers() -> void:
	for who: String in ALL + ["proyec"]:
		var row := "%-9s" % who
		for gap: float in [130.0, 420.0]:
			var m := new_match(who, "aurelio", gap)
			m.fighters[0].meter = 100.0
			var o := m.fighters[1]
			var hits := 0
			m.fighters[0].start_move("super")
			for t in 260:
				m.tick(0, 0)
				for e in m.take_events(): hits += int(e.type == "hit" and e.fighter == 1)
			row += "  %4d: %3d en %2d" % [gap, o.data.hp - o.hp, hits]
		print(row)


## Para diseñar retos: probe <quién> <pasos,separados,por,comas:gap:tinta:esquina:muñeco:carta> ...
func probe(who: String, tries: PackedStringArray) -> void:
	for text: String in tries:
		var q := text.split(":")
		var l := _lesson(who, 0)
		var tr: Trial = l[1]
		tr.spec = {"name": text, "gap": float(q[1]) if q.size() > 1 else 130.0, "meter": float(q[2]) if q.size() > 2 else 0.0, "corner": q.size() > 3 and q[3] == "1"}
		if q.size() > 4 and q[4] != "": tr.spec.doll = float(q[4])
		if q.size() > 5: tr.spec.card = int(q[5])
		tr.steps = Array(q[0].split(","))
		tr.setup(l[0])
		_tape = []
		_budget = 30000
		_deep = 0
		var good := _search(l[0], tr, l[2])
		print("PROBE %s %s -> %s  paso %d, daño %d" % [who, text, "SÍ" if good else "no", _deep, l[0].fighters[1].combo_damage])


func solve(who: String) -> void:
	for i in Trials.LIST[who].size():
		var l := _lesson(who, i)
		_tape = []
		_budget = 45000
		var good := _search(l[0], l[1], l[2])
		ok(good, "%s %d «%s» sin solución (quedan %d)" % [who, i + 1, l[1].spec.name, _budget])
		var out: Array = []
		if good:
			for b_: int in _tape:
				if not out.is_empty() and out[-1][0] == b_: out[-1][1] += 1
				else: out.append([b_, 1])
		print("DEMO ", JSON.stringify([who, i, out, l[0].fighters[1].combo_hits, l[0].fighters[1].combo_damage]))


## Cada reto se completa con su demostración, y no se completa por error.
func trials() -> void:
	for who: String in ALL + ["proyec"]:
		ok(Trials.LIST.has(who) and Trials.LIST[who].size() == 6, who + ": seis retos")
		var cd := CharacterData.load_by_key(who)
		for i in Trials.LIST[who].size():
			var l := _lesson(who, i)
			var tr: Trial = l[1]
			var title := "%s %d «%s»" % [who, i + 1, tr.spec.name]
			for st: String in tr.steps:
				var id: String = st.trim_prefix("~").trim_suffix("*")
				ok(st in ["~salto", "~dash", "~aire"] or (cd.doll and id.begins_with("@") and cd.doll.moves.has(id.substr(1))) or cd.moves.has(id), "%s: paso %s desconocido" % [title, st])
				ok(not TrialHud.tokens(st).is_empty(), "%s: %s sin dibujo" % [title, st])
			ok(tr.has_demo(), title + " tiene demostración")
			if not tr.has_demo(): continue
			tr.demo_on = true
			var won := false
			for t in tr.demo_length() + 5:
				if _run_step(l[0], tr, l[2], 0) == "done": won = true
			ok(won, title + " se completa con su demostración")
			# Quedarse quieto o aporrear el ligero no lo resuelve
			if tr.steps.size() > 1:
				l = _lesson(who, i)
				for t in 240: _run_step(l[0], l[1], l[2], Controls.L if t % 9 < 2 else 0)
				ok(not l[1].done, title + " no sale aporreando")
	# Cortar el combo o colar otro golpe obliga a repetir
	var c := _lesson("aurelio", 0)
	var said := ""
	for t in 120: said += _run_step(c[0], c[1], c[2], Controls.L if t < 2 else (Controls.M if t in [70, 71] else 0))
	ok("fail" in said and not c[1].done, "si se corta, se repite")
	c = _lesson("aurelio", 0)
	for t in 60: _run_step(c[0], c[1], c[2], {0: Controls.L, 1: Controls.L, 12: Controls.H, 13: Controls.H}.get(t, 0))
	ok(c[1].at == 0 and not c[1].done, "un golpe fuera de orden no cuenta")
	# Paletas: completas y distintas
	for who: String in ALL + ["proyec"]:
		var cd := CharacterData.load_by_key(who)
		for d: CharacterData in ([cd, cd.doll] if cd.doll else ([cd, cd.second] if cd.second else [cd])):
			ok(d.rig.palettes.size() == Paletas.COUNT, "%s: %d colores" % [d.key, d.rig.palettes.size()])
			for p: Dictionary in d.rig.palettes:
				ok(p.keys().size() == d.rig.palettes[0].keys().size() and d.rig.palettes[0].keys().all(func(k: String) -> bool: return p.has(k)), d.key + ": paleta completa")
		var seen := {}
		for i in Paletas.COUNT: seen[str(Paletas.swatch(cd, i))] = Paletas.name_of(who, i)
		ok(seen.size() == Paletas.COUNT, who + ": colores distintos")
	# Dos iguales nunca salen con el mismo color
	var mn := Menu.new()
	for k: String in ALL:
		for p in 2: mn.tints[p][k] = 0
	mn.picks = [3, 3]
	ok(mn.tint(0) != mn.tint(1), "mismo personaje, distinto color")
	for i in 8:
		mn.turn_tint(i % 2)
		ok(mn.tint(0) != mn.tint(1), "tras cambiar siguen distintos")
	mn.free()
	# Cada escenario tiene su canción y su tempo
	for id: String in Stage.NAMES:
		var song: String = {"sala": "fight", "cine": "lumen"}.get(id, id)
		ok(ResourceLoader.exists("res://assets/audio/music_%s.wav" % song) and Sfx.BPM.has(song), id + ": tiene música")


# --- Dashes de Kaze, jefe y Arcade ---------------------------------------------

func arcade() -> void:
	var D := Controls.DASH
	# Dash adelante: más metros en menos tiempo que nadie de su peso, y frena en seco
	var dist := {}
	for who: String in ["kaze", "aurelio"]:
		var m := new_match(who, "aurelio", 900)
		var x := m.fighters[0].pos.x
		play(m, [[D | F, 0, 2], [F, 0, 8]])
		dist[who] = m.fighters[0].pos.x - x
	ok(dist.kaze > dist.aurelio * 1.35, "el dash de Kaze recorre %d y el de Aurelio %d" % [dist.kaze, dist.aurelio])
	var ms := new_match("kaze", "aurelio", 900)
	play(ms, [[D | F, 0, 2], [0, 0, 9]])
	ok(ms.fighters[0].state == Fighter.St.IDLE, "un toque es un paso corto: acaba en %d" % ms.fighters[0].state)
	# Bloquear al salir del dash
	ms = new_match("kaze", "aurelio", 420)
	play(ms, [[D | F, 0, 2], [F, 0, 6]])
	ms.fighters[1].start_move("5M")
	play(ms, [[B, 0, 40]])
	ok(ms.fighters[0].hp == ms.fighters[0].data.hp, "del dash se puede pasar a cubrirse")
	# Los golpes en carrera se deslizan
	var slide := {}
	for run_ in [false, true]:
		var m := new_match("kaze", "aurelio", 900)
		if run_: play(m, [[D | F, 0, 2], [F, 0, 8]])
		var x := m.fighters[0].pos.x
		m.fighters[0].start_move("5H")
		play(m, [[0, 0, 20]])
		slide[run_] = m.fighters[0].pos.x - x
	ok(slide[true] > slide[false] + 45.0, "el 5H en carrera se desliza %d" % slide[true])
	# Paso atrás: esquiva, contesta y vuelve
	ms = new_match("kaze", "aurelio", 150)
	ms.fighters[1].start_move("5M")
	play(ms, [[0, 0, 3], [D | B, 0, 2], [0, 0, 8], [Controls.H, 0, 2], [0, 0, 1]])
	ok(ms.fighters[0].state == Fighter.St.ATTACK and ms.fighters[0].hp == ms.fighters[0].data.hp, "contesta desde el paso atrás")
	ms = new_match("kaze", "aurelio", 300)
	play(ms, [[D | B, 0, 2], [0, 0, 8], [D | F, 0, 2], [F, 0, 1]])
	ok(ms.fighters[0].state == Fighter.St.RUN, "del paso atrás al dash adelante")
	ms = new_match("aurelio", "kaze", 300)
	play(ms, [[D | B, 0, 2], [0, 0, 8], [D | F, 0, 2], [F, 0, 1]])
	ok(ms.fighters[0].state == Fighter.St.BACKDASH, "los demás siguen igual")

	# --- El Proyeccionista
	for key: String in ["lumen", "umbra"]:
		var cd := CharacterData.load_by_key(key)
		for id: String in cd.moves:
			ok(cd.anims.has(cd.moves[id].anim), "%s sin animación %s" % [key, id])
			var m := new_match(key, "aurelio", 700)
			var f := m.fighters[0]
			f.meter = 100
			if id.begins_with("j"):
				f.pos.y = -260
				f.set_state(Fighter.St.AIR)
			f.start_move(id)
			play(m, [[0, 0, 175]])
			ok(f.state == Fighter.St.IDLE and absf(f.pos.x) <= Match.WALL, "%s %s acaba en estado %d" % [key, id, f.state])
		for id: String in ["5L", "2L", "5M", "2M", "5H", "3H", "2H", "6H", "super"]:
			var m := new_match(key, "aurelio", 130)
			m.fighters[0].start_move(id)
			play(m, [[0, 0, 150]])
			ok(m.fighters[1].hp < 1000, "%s: %s acierta de cerca" % [key, id])
	for t: Array in [["214L", -1.0, 300.0], ["214M", -1.0, 90.0], ["214H", 1.0, 90.0]]:
		var m := new_match("lumen", "aurelio", 500)
		m.fighters[0].start_move(t[0])
		play(m, [[0, 0, 12]])
		var gap := m.fighters[0].pos.x - m.fighters[1].pos.x
		ok(signf(gap) == t[1] and absf(gap) >= t[2], "%s lo deja a %d" % [t[0], gap])
	# Dos actos en un solo asalto
	var mb := Match.new()
	mb.boss = true
	mb.need = 1
	mb.setup(CharacterData.load_by_key("aurelio"), CharacterData.load_by_key("lumen"))
	mb._begin_fight()
	mb.fighters[0].pos.x = -60
	mb.fighters[1].pos.x = 60
	mb.fighters[0].hp = 300
	mb.fighters[1].hp = 10
	mb.fighters[0].start_move("5M")
	var kinds := {}
	for i in 60:
		mb.tick(0, 0)
		for e in mb.take_events(): kinds[e.type] = true
	ok(kinds.has("boss_down") and not kinds.has("round_end") and mb.locked, "Lumen cae y el combate no termina")
	for i in 100: mb.tick(0, 0)
	ok(mb.fighters[1].data.key == "umbra" and mb.fighters[1].hp == 880 and mb.fighters[0].hp == 750, "se levanta Umbra y el jugador respira: %d" % mb.fighters[0].hp)
	for i in 80: mb.tick(0, 0)
	ok(not mb.locked and mb.phase == Match.Phase.FIGHT and mb.fighters[1].actionable(), "sigue la pelea")
	mb.fighters[1].hp = 5
	mb.fighters[1].pos.x = mb.fighters[0].pos.x + 120
	mb.fighters[0].start_move("5M")
	kinds.clear()
	for i in 400:
		mb.tick(0, 0)
		for e in mb.take_events(): kinds[e.type] = true
	ok(kinds.has("match_end") and mb.match_winner == 0, "al caer Umbra se acaba")
	# Diálogos, finales y dificultad creciente
	for who: String in ALL:
		ok(Voces.talk(who, "lumen").size() == 2 and Voces.talk(who, "lumen")[0][0] == 1, who + ": habla con el jefe")
		ok(Finales.TEXT.has(who) and Finales.TEXT[who].size() == 3, who + ": tiene final")
		for k: String in ["lumen", "umbra"]: ok(Voces.win(who, k) != "" and Voces.win(k, who) != "", who + ": frases contra " + k)
		for base in 3:
			var a := Arcade.new(who, base)
			var seen := {}
			var last := 0
			while not a.over():
				seen[a.foe()] = true
				ok(a.foe() != who and (a.level() >= last or a.at_boss()) and a.level() <= 2, "%s: dificultad %d en el combate %d" % [who, a.level(), a.step])
				last = a.level() if not a.at_boss() else last
				ok(ResourceLoader.exists("res://scripts/view/stages/%s.gd" % a.stage()), "escenario " + a.stage())
				if a.at_boss(): break
				a.step += 1
			ok(seen.size() == 9, who + ": pasa por todos")
	var st := Stage.make("cine")
	st.game = new_match()
	for i in 4: st.step(Vector2(200, -300))
	st.set("dark", true)
	ok(st.layers.size() >= 6 and st.get("dark"), "el cine se oscurece")
	st.free()
	for id: String in ["lumen", "umbra", "final"]: ok(ResourceLoader.exists("res://assets/audio/music_%s.wav" % id) and Sfx.BPM.has(id), "música " + id)


## Los nueve contra el jefe: mide su dificultad y busca atascos.
func boss(seed_: int) -> void:
	var won := {}
	var acts := [0, 0]
	var secs := 0.0
	var top := 0
	var n := 0
	for who: String in ALL:
		for lv in [1, 2]:
			n += 1
			var m := Match.new()
			m.boss = true
			m.need = 1
			m.setup(CharacterData.load_by_key(who), CharacterData.load_by_key("lumen"))
			var c1 := CpuPlayer.new(m.fighters[0], lv, seed_ * 100 + n)
			var c2 := CpuPlayer.new(m.fighters[1], lv, seed_ * 777 + n)
			var guard := 0
			var second := false
			while m.phase != Match.Phase.MATCH_END and guard < 60 * 300:
				guard += 1
				m.tick(c1.read(), c2.read())
				second = second or m.fighters[1].data.key == "umbra"
				for f in m.fighters:
					top = maxi(top, f.combo_damage)
					if not (is_finite(f.pos.x) and absf(f.pos.x) <= Match.WALL and f.pos.y <= 0.01): return ok(false, "posición imposible de " + f.data.key)
					if f.frame > 400 and f.state not in [Fighter.St.IDLE, Fighter.St.CROUCH, Fighter.St.WALK, Fighter.St.KO, Fighter.St.WIN]: return ok(false, "%s atascado en %d" % [f.data.key, f.state])
				m.take_events()
			ok(m.phase == Match.Phase.MATCH_END, who + " contra el jefe no termina")
			secs += guard / 60.0
			acts[0] += int(second)
			if m.match_winner == 0:
				acts[1] += 1
				won[who] = won.get(who, 0) + 1
	ok(top < 620, "combo de %d" % top)
	print("  ganan %d de %d · llegan a Umbra %d · %.0f s de media · combo máx %d · %s" % [acts[1], n, acts[0], secs / n, top, won])


# --- Escenarios vivos ------------------------------------------------------------

## Reaccionan, no se cuelgan y, sobre todo, no tocan el combate.
func alive() -> void:
	var writes := RegEx.create_from_string("(game|fighters\\[[^\\]]*\\]|\\bf)\\.[a-z_.]+ *[-+*]?= ")
	for id: String in Stage.NAMES:
		var code := FileAccess.get_file_as_string("res://scripts/view/stages/%s.gd" % id)
		ok(writes.search(code) == null, id + ": un decorado no escribe en el combate")
	ok(writes.search(FileAccess.get_file_as_string("res://scripts/view/stage.gd").replace("s.game = game", "")) == null, "ni la base")
	var hit := {"type": "hit", "pos": Vector2(60, -120), "level": 5, "combo": 6, "ko": false, "element": "steel", "fighter": 1}
	for id: String in Stage.NAMES:
		var m := new_match("aurelio", "voltia", 300)
		play(m, [[0, 0, 5]])
		m.take_events()
		var before := str(StateIO.save(m))
		var s := Stage.make(id)
		s.game = m
		s.react(hit)
		ok(s.thrill > 0.5 and s.jolt > 0.5, id + ": un combo emociona")
		s.react({"type": "super_flash", "fighter": 0, "pos": Vector2.ZERO})
		for t in 200: s.step(Vector2(sin(t * 0.1) * 200.0, -200))
		ok(s.thrill < 0.01 and s.jolt < 0.01, id + ": y se pasa")
		# Nadie hace nada durante quince segundos
		for t in 900: s.step(Vector2.ZERO)
		ok(s.dull >= 900 and s.idle[0] >= 900, id + ": se nota el aburrimiento")
		s.react({"type": "move", "id": "5L", "fighter": 0, "pos": Vector2.ZERO, "sound": "light"})
		ok(s.idle[0] == 0 and s.idle[1] > 900 and s.dull == 0, id + ": pegar cuenta solo para quien pega")
		s.react({"type": "round_end", "winner": 1, "how": "ko", "perfect": false})
		for t in 400: s.step(Vector2.ZERO)
		ok(s.victor == 1 and s.party == 401 and s.bits.size() <= 150, id + ": fiesta, con mesura (%d)" % s.bits.size())
		s.react({"type": "round_start", "round": 2})
		for t in 260: s.step(Vector2.ZERO)
		ok(s.party == 0 and s.victor == -1 and s.bits.is_empty(), id + ": y se recoge todo (%d)" % s.bits.size())
		ok(str(StateIO.save(m)) == before, id + ": el combate sigue exactamente igual")
		s.free()
		# Suelto, como en el selector de escenarios: sin combate detrás
		s = Stage.make(id)
		for t in 30: s.step(Vector2.ZERO)
		s.react(hit)
		s.react({"type": "round_end", "winner": 0, "how": "ko", "perfect": false})
		for t in 60: s.step(Vector2.ZERO)
		ok(s.party == 61, id + ": también sin combate")
		s.free()
	_encounters()
	# Los tomates, solo para quien no pelea y nunca practicando
	for how: String in ["pasivo", "practica", "quieto"]:
		var m := new_match("aurelio", "voltia", 300)
		m.training = how == "practica"
		if how == "quieto": Acceso.put("movimiento", 1)
		var s := Stage.make("circo")
		s.game = m
		var red := {}
		for t in 900:
			if t % 60 == 0: s.react({"type": "move", "id": "5L", "fighter": 1, "pos": Vector2.ZERO, "sound": "light"})
			s.step(Vector2.ZERO)
			for b: Dictionary in s.bits:
				if b.kind in ["tomato", "splat"]: red[b.who] = true
		ok(red == ({0: true} if how == "pasivo" else {}), "tomates (%s): %s" % [how, red])
		s.free()
		Acceso.put("movimiento", 0)


func _finish_wheel(mn: Menu) -> void:
	for t in 400:
		if mn.wheel == null: return
		mn.wheel.step()


## Encuentros especiales: puro teatro. El combate que viene detrás es exactamente el mismo.
func _encounters() -> void:
	ok(Encuentros.find("fortuna", "salitre") == "salitre+fortuna" and Encuentros.find("salitre", "fortuna") == "salitre+fortuna" and Encuentros.find("toki", "toki") == "" and Encuentros.find("aurelio", "lumen") == "", "se encuentra a la pareja en cualquier orden")
	ok(Encuentros.LIST.keys().all(func(k: String) -> bool: return Atrezo.PIECES.has(k)) and Atrezo.PIECES.size() == Encuentros.LIST.size(), "todas tienen decorado")
	for id: String in Encuentros.LIST:
		var d: Dictionary = Encuentros.LIST[id]
		var two: Array = [id.get_slice("+", 0), id.get_slice("+", 1)]
		ok(two.all(func(k: String) -> bool: return k in Menu.ROSTER), id + ": existen")
		ok(d.talk.size() == 2 and d.talk[0][0] != d.talk[1][0] and d.talk.all(func(l: Array) -> bool: return l[0] in two and l[1].length() < 100 and (" — " in l[1]) == (l[0] == "filomena")), id + ": hablan los dos")
		for k: String in two: ok(d.win.has(k) and d.win[k].length() < 80 and (" — " in d.win[k]) == (k == "filomena"), "%s: %s tiene qué decir al ganar" % [id, k])
		ok(d.news[0][0].length() < 60 and d.news[1][0].length() < 150, id + ": cabe en la portada")
		var homes: Array = Atrezo.PIECES[id].keys()
		homes.sort()
		var theirs: Array = two.map(func(k: String) -> String: return Stage.NAMES.keys()[Menu.ROSTER.find(k)])
		theirs.sort()
		ok(homes == theirs, "%s: en casa de los dos: %s" % [id, homes])
		for turn in 2:
			var a: String = two[turn]
			var b: String = two[1 - turn]
			var bt := Battle.new()
			add_child(bt)
			bt.set_physics_process(false)
			bt.start(a, b, "versus", 1, homes[turn], true)
			bt.forced = [0, 0]
			var plain := Match.new()
			plain.grand = true
			plain.setup(CharacterData.load_by_key(a), CharacterData.load_by_key(b))
			ok(bt.duel == id and bt.entrance is Encuentro, "%s contra %s: encuentro" % [a, b])
			var seen := [false, false]
			for t in Match.SHOW + Match.INTRO_FRAMES + 20:
				bt.advance()
				plain.tick(0, 0)
				plain.take_events()
				for i in 2: seen[i] = seen[i] or not bt.views[i].away
				if bt.game.phase_frame == 195 and bt.game.phase == Match.Phase.INTRO:
					ok(not bt.views[0].staged and not bt.views[1].staged and bt.views.all(func(v: FighterView) -> bool: return v.shift == Vector2.ZERO and not v.away), "%s contra %s: cada cual en su sitio antes de hablar" % [a, b])
				if bt.game.phase_frame == Match.SHOW_TALK + 20 and bt.game.phase == Match.Phase.INTRO: ok(bt.hud.speech.get("text", "") == d.talk[0][1] and bt.hud.speech.side == (0 if d.talk[0][0] == a else 1), id + ": habla quien toca")
			ok(seen == [true, true] and bt.game.phase == Match.Phase.FIGHT, id + ": salen los dos y empieza el combate")
			ok(StateIO.checksum(StateIO.save(bt.game)) == StateIO.checksum(StateIO.save(plain)), "%s contra %s: el combate es el de siempre" % [a, b])
			bt.free()
	# Ni practicando, ni en la Torre, ni entre quienes no tienen nada pendiente
	for cfg: Array in [["aurelio", "morvane", "training", {}], ["aurelio", "toki", "versus", {}]]:
		var bt := Battle.new()
		add_child(bt)
		bt.set_physics_process(false)
		bt.start(cfg[0], cfg[1], cfg[2], 1, "castillo", true)
		ok(bt.duel == "" and not bt.entrance is Encuentro, "sin encuentro: %s" % [cfg])
		bt.free()


# --- Señorita Misiva ------------------------------------------------------------

func _find(m: Match, kind: String) -> Projectile:
	for p in m.projectiles:
		if p.kind == kind and p.dying == 0: return p
	return null


func _named(m: Match, type: String, frames_: int, a := 0, b := 0) -> int:
	# Frame en que ocurre el suceso, o -1
	for t in frames_:
		m.tick(a, b)
		for e in m.take_events():
			if e.type == type: return t
	return -1


func post() -> void:
	# Certificada: si se esquiva da la vuelta y acaba en la bolsa
	var m := new_match("misiva", "aurelio", 700)
	var f := m.fighters[0]
	var o := m.fighters[1]
	m.spawn_projectile(f, f.data.moves["236M"].projectile)
	var p := _find(m, "letter")
	ok(p != null and p.vel.x > 0.0, "la carta sale hacia delante")
	o.pos.y = -600.0
	var far := 0.0
	var home := false
	for t in 160:
		o.pos.y = -600.0
		o.vel.y = 0.0
		m.tick(0, 0)
		far = maxf(far, p.pos.x)
		for e in m.take_events():
			if e.type == "caught": home = true
	ok(p.back and home and far > f.pos.x + 450.0, "vuelve a casa: llegó a %.0f" % far)
	ok(f.meter >= 4.0, "y al recogerla gana tinta")
	# A la vuelta da por la espalda, y cubrirse mirando a Misiva la para
	for guard in [false, true]:
		m = new_match("misiva", "aurelio", 320)
		f = m.fighters[0]
		o = m.fighters[1]
		m.spawn_projectile(f, f.data.moves["236M"].projectile)
		p = _find(m, "letter")
		for t in 26:
			o.pos.y = -500.0
			o.vel.y = 0.0
			m.tick(0, 0)
		o.pos.y = 0.0
		o.set_state(Fighter.St.IDLE)
		m.take_events()
		var hp := o.hp
		for t in 60: m.tick(0, bits(o, B) if guard else 0)
		ok((hp - o.hp >= 40) if not guard else (hp - o.hp < 15 and o.hp < hp), "la vuelta también cuenta (cubierto: %s): %d" % [guard, hp - o.hp])
	# Si la golpean a ella, la carta sigue; el perro y el paquete cerrado, no
	m = new_match("misiva", "aurelio", 900)
	f = m.fighters[0]
	for id: String in ["214H", "U"]: m.spawn_projectile(f, f.data.moves[id].projectile)
	ok(_find(m, "parcel") != null and _find(m, "dog") != null, "paquete y perro a la vez")
	f.set_state(Fighter.St.HIT)
	f.stun = 30
	for t in 3: m.tick(0, 0)
	ok(_find(m, "parcel") == null and _find(m, "dog") == null, "un golpe a Misiva los espanta")
	# Paquete: cerrado no hace nada; se abre si se acercan, y avisa antes
	m = new_match("misiva", "aurelio", 1100)
	f = m.fighters[0]
	o = m.fighters[1]
	m.spawn_projectile(f, f.data.moves["214M"].projectile)
	ok(_named(m, "parcel_down", 80) > 0, "el paquete cae al suelo")
	p = _find(m, "parcel")
	ok(p.shut and not p.active() and p.pos.y == 0.0, "y espera cerrado")
	for t in 90: m.tick(0, 0)
	ok(p.shut and p.dying == 0, "sigue esperando")
	m.take_events()
	o.pos.x = p.pos.x + 60.0
	var shook := _named(m, "parcel_shake", 5)
	var opened := _named(m, "parcel_open", 40)
	ok(shook >= 0 and opened >= 12, "tiembla %d frames antes de abrirse" % opened)
	ok(o.hp < o.data.hp, "y golpea")
	# Pasado su tiempo, se va solo
	m = new_match("misiva", "aurelio", 1400)
	m.timer = 5000
	m.spawn_projectile(m.fighters[0], m.fighters[0].data.moves["214L"].projectile)
	for t in 570: m.tick(0, 0)
	ok(m.projectiles.is_empty(), "un paquete olvidado desaparece")
	# Lo que sale: los tres premios, con su reparto y su efecto
	var got := {}
	var took := {}
	for i in 90:
		m = new_match("misiva", "aurelio", 300)
		f = m.fighters[0]
		o = m.fighters[1]
		f.luck = i * 977 + 13
		o.meter = 50.0
		m.spawn_projectile(f, f.data.moves["214M"].projectile)
		p = _find(m, "parcel")
		got[p.roll] = got.get(p.roll, 0) + 1
		if took.has(p.roll): continue
		var hp2 := o.hp
		for t in 90: m.tick(0, 0)
		took[p.roll] = [hp2 - o.hp, o.meter, f.meter, o.burn]
	ok(got.size() == 3 and got.values().min() >= 6, "salen los tres contenidos: %s" % [got])
	ok(took[1][0] >= 60 and took[2][0] >= 50 and took[3][0] >= 25, "los tres hacen daño: %s" % [took])
	ok(took[3][1] < 40.0 and took[3][2] >= 30.0, "la factura pasa tinta de uno a otra: %s" % [took[3]])
	# El perro: entra por detrás del rival y se le puede parar cubriéndose como siempre
	for guard in [false, true]:
		m = new_match("misiva", "aurelio", 500)
		f = m.fighters[0]
		o = m.fighters[1]
		m.spawn_projectile(f, f.data.moves["U"].projectile)
		p = _find(m, "dog")
		ok(p.pos.x > o.pos.x + 200.0 and p.vel.x < 0.0, "Remite sale por detrás del rival y corre hacia ella")
		var hp3 := o.hp
		for t in 80: m.tick(0, bits(o, B) if guard else 0)
		ok(hp3 - o.hp >= 45 if not guard else hp3 - o.hp < 12, "muerde (cubierto: %s): %d" % [guard, hp3 - o.hp])
	# Si llega hasta ella le come tinta; si lo salta, pasa de largo
	for leap in [false, true]:
		m = new_match("misiva", "aurelio", 500)
		f = m.fighters[0]
		o = m.fighters[1]
		f.meter = 40.0
		m.spawn_projectile(f, f.data.moves["U"].projectile)
		p = _find(m, "dog")
		p.pos.x = f.pos.x + 330.0
		o.pos.x = f.pos.x + 700.0
		var bit := false
		for t in 80:
			m.tick(Controls.UP if leap and t in range(8, 12) else 0, 0)
			for e in m.take_events():
				if e.type == "dog_bite": bit = true
		ok(bit != leap and (f.meter < 30.0) != leap, "el perro %s: tinta %.0f" % ["pasa por debajo" if leap else "se come el correo", f.meter])
	# Silbar gasta la huella, y se recupera sola
	m = new_match("misiva", "aurelio", 900)
	f = m.fighters[0]
	m.fighters[1].hp = 900
	ok(f.charge == Fighter.CHARGE, "empieza con el perro listo")
	play(m, [[Controls.U, 0, 2], [0, 0, 40]])
	ok(_find(m, "dog") != null and f.charge < Fighter.CHARGE, "silba y lo gasta")
	var dogs := 0
	play(m, [[Controls.U, 0, 2], [0, 0, 30]])
	for e in m.take_events():
		if e.type == "projectile" and e.kind == "dog": dogs += 1
	ok(dogs <= 1, "no hay dos perros seguidos: %d" % dogs)
	for t in 600: m.tick(0, 0)
	ok(f.charge == Fighter.CHARGE, "la huella se rellena")
	# Correo Urgente: conecta de cerca y de lejos, y bloqueado casi no hace nada
	for gap: float in [150.0, 480.0, 800.0]:
		for guard in [false, true]:
			m = new_match("misiva", "aurelio", gap)
			f = m.fighters[0]
			o = m.fighters[1]
			f.meter = 50.0
			var hp4 := o.hp
			f.start_move("super")
			for t in 170: m.tick(0, bits(o, B) if guard else 0)
			ok((hp4 - o.hp in range(200, 380)) if not guard else hp4 - o.hp < 95, "super a %d (cubierto: %s): %d" % [gap, guard, hp4 - o.hp])


# --- Doña Fortuna y El Proyeccionista jugable -----------------------------------

func gamble() -> void:
	# Robar: siempre sale carta, salen todas, y el Comodín es el más raro
	var seen := {}
	var m := new_match("fortuna", "aurelio", 900)
	var f := m.fighters[0]
	for i in 260:
		f.card = 0
		m.timer = 5000
		play(m, [[Controls.U, 0, 2], [0, 0, 27 + i % 5]])
		seen[f.card] = seen.get(f.card, 0) + 1
	ok(seen.size() == 5 and not seen.has(0), "salen las cinco cartas: %s" % [seen])
	ok(seen.get(5, 0) >= 10 and range(1, 5).all(func(k: int) -> bool: return seen[k] > seen[5] and seen[k] > 30), "reparto razonable: %s" % [seen])
	# Cada palo hace lo suyo, una sola vez
	var base := 0
	for card in 6:
		var g := new_match("fortuna", "aurelio", 120)
		var a := g.fighters[0]
		var o := g.fighters[1]
		a.hp = 500
		a.card = card
		a.start_move("5M")
		var low := [0.0]
		play(g, [[0, 0, 50]], func() -> void: low[0] = minf(low[0], g.fighters[1].pos.y))
		var hurt := 1000 - o.hp
		if card == 0: base = hurt
		ok(a.card == 0, "la carta %d se gasta" % card)
		ok((hurt > base) == (card in [1, 5]), "carta %d: daño %d (sin carta %d)" % [card, hurt, base])
		ok((low[0] < -120.0) == (card in [2, 5]), "carta %d: lo levanta %d" % [card, -low[0]])
		ok((a.hp > 500) == (card in [3, 5]), "carta %d: vida %d" % [card, a.hp])
		ok((a.meter > 24.0) == (card in [4, 5]), "carta %d: tinta %d" % [card, a.meter])
	# Bloqueado no se cobra; el super tampoco la gasta
	var g := new_match("fortuna", "aurelio", 120)
	g.fighters[0].card = 1
	g.fighters[0].start_move("5M")
	play(g, [[0, B, 40]])
	ok(g.fighters[0].card == 1, "si se cubre, la carta sigue ahí")
	g.fighters[0].meter = 100
	g.fighters[0].start_move("super")
	play(g, [[0, 0, 130]])
	ok(g.fighters[0].card == 1 and g.fighters[1].hp < 1000, "la tragaperras no gasta la carta")
	# Dado y tragaperras: todas las caras, daño creciente, y el gordo es raro
	for what: Array in [["214M", 6], ["super", 3]]:
		var by := {}
		var count := {}
		for i in 240:
			var h := new_match("fortuna", "aurelio", 210)
			h.fighters[0].luck = 1000 + i * 37
			h.fighters[0].meter = 100
			h.fighters[0].start_move(what[0])
			var roll := [0]
			for t in 90:
				h.tick(0, 0)
				if not h.projectiles.is_empty(): roll[0] = h.projectiles[0].roll
			by[roll[0]] = 1000 - h.fighters[1].hp
			count[roll[0]] = count.get(roll[0], 0) + 1
		ok(by.size() == what[1], "%s: resultados %s" % [what[0], count])
		var up := true
		for k in range(2, int(what[1]) + 1): up = up and by.get(k, 0) > by.get(k - 1, 0)
		ok(up and by.get(1, 0) > 0, "%s: a más suerte, más daño %s" % [what[0], by])
		if what[0] == "super": ok(count[3] < 48 and count[3] > 6, "premio gordo: %d de 240" % count[3])
	# La misma partida con las mismas teclas da la misma suerte
	var ends: Array = []
	for k in 2:
		var h := new_match("fortuna", "fortuna", 500)
		play(h, [[Controls.U, 0, 2], [0, Controls.U, 2], [0, 0, 40], [Controls.U, 0, 2], [0, 0, 41]])
		ends.append([h.fighters[0].card, h.fighters[1].card, h.fighters[0].luck, h.fighters[1].luck])
	ok(ends[0] == ends[1], "la suerte se repite igual en los dos PCs")

	# --- El Proyeccionista jugable: dos actos por asalto, con la vida repartida
	for side in 2:
		var h := new_match("proyec", "aurelio", 120) if side == 0 else new_match("aurelio", "proyec", 120)
		var p := h.fighters[side]
		var o := h.fighters[1 - side]
		ok(p.data.key == "lumen" and p.hp == 560, "empieza como Lumen")
		o.hp = 400
		p.hp = 5
		o.start_move("5M")
		var kinds := {}
		var shot: Array = []
		for i in 170:
			if h.turning == 20: shot = StateIO.save(h)
			h.tick(0, 0)
			for e in h.take_events(): kinds[e.type] = true
		ok(kinds.has("transform") and not kinds.has("round_end") and not h.locked, "J%d: cae Lumen y sigue" % [side + 1])
		ok(p.data.key == "umbra" and p.hp == 440 and o.hp == 400, "J%d: Umbra con %d, el rival no se cura (%d)" % [side + 1, p.hp, o.hp])
		# Rebobinar por encima del cambio devuelve también la ficha
		StateIO.restore(h, shot)
		ok(p.data.key == "lumen", "rebobinar vuelve a Lumen")
		for i in 100: h.tick(0, 0)
		ok(p.data.key == "umbra", "y al avanzar, Umbra otra vez")
		h.take_events()
		p.hp = 4
		p.pos.x = o.pos.x + (120 if side == 1 else -120)
		play(h, [[0, 0, 60]])
		o.start_move("5M")
		for i in 60: h.tick(0, 0)
		ok(h.wins[1 - side] == 1, "J%d: al caer Umbra pierde el asalto" % [side + 1])
		for i in 400:
			h.tick(0, 0)
			if h.round_no == 2: break
		ok(p.data.key == "lumen" and p.hp == 560, "asalto nuevo, primer acto")
	# Cambio voluntario: abajo + U, y lo que quedaba se aprovecha
	var h := new_match("proyec", "aurelio", 600)
	h.fighters[0].hp = 300
	play(h, [[Controls.DOWN, 0, 4], [Controls.DOWN | Controls.U, 0, 2], [0, 0, 150]])
	ok(h.fighters[0].data.key == "umbra" and h.fighters[0].hp == 540, "cambia cuando quiere, con %d" % h.fighters[0].hp)
	h = new_match("proyec", "aurelio", 600)
	play(h, [[Controls.U, 0, 2], [0, 0, 6]])
	ok(h.fighters[0].move != null and h.fighters[0].move.id == "U", "U a secas sigue siendo la Proyección")
	# Si se acaba el tiempo, el acto que no ha salido cuenta
	h = new_match("proyec", "aurelio", 600)
	h.fighters[0].hp = 200
	h.fighters[1].hp = 550
	h.timer = 2
	for i in 5: h.tick(0, 0)
	ok(h.round_winner == 0, "a tiempo: 640 de 1000 gana a 550 de 1000")
	# Dos Proyeccionistas a la vez
	h = new_match("proyec", "proyec", 300)
	h.fighters[1].hp = 0
	for i in 130: h.tick(0, 0)
	ok(h.fighters[1].data.key == "umbra" and h.fighters[0].data.key == "lumen", "espejo: cambia solo el que cae")

	# --- Desbloqueo. En la versión desbloqueada está todo abierto; en la normal, se gana
	ok(not Arcade.all_open and not Arcade.unlocked() and Paletas.open("toki") == Paletas.COUNT - 1, "la versión normal empieza cerrada")
	Arcade.all_open = true
	ok(Arcade.unlocked() and Menu.ROSTER.all(func(k: String) -> bool: return Paletas.open(k) == Paletas.COUNT), "todo abierto desde el principio")
	Arcade.all_open = false
	var mn := Menu.new()
	for k: String in Menu.ROSTER:
		mn.chars.append(CharacterData.load_by_key(k))
		for p in 2: mn.tints[p][k] = 0
	var got: Array = []
	mn.chosen.connect(func(what: String, value: Variant) -> void: got.append([what, value]))
	var last := Menu.ROSTER.size() - 1
	# Al azar: nunca sale el bloqueado, salen todos los demás, y no repite al que ya está cogido
	mn.two_players = true
	var drawn := {}
	for i in 260:
		mn.open("select")
		mn.picks = [3, last - 1]
		mn.input(0, Controls.DOWN, false, false)
		if i == 0: ok(mn.dice[1] and not mn.dice[0], "bajo la última fila está el dado")
		mn.input(0, Controls.L, false, false)
		if i == 0: ok(not mn.locked[1] and mn.wheel != null and mn.wheel.pool.size() == last, "sale la ruleta con los desbloqueados")
		if mn.wheel.pool[mn.wheel.under()] != mn.wheel.result() and mn.wheel.stopped(): ok(false, "la aguja miente")
		_finish_wheel(mn)
		drawn[mn.picks[1]] = drawn.get(mn.picks[1], 0) + 1
		mn.input(Controls.DASH, 0, false, false)
		if i == 0: ok(mn.wheel.pool.size() == last - 1 and not mn.picks[1] in mn.wheel.pool, "el que ya está cogido no entra")
		_finish_wheel(mn)
		if mn.picks[0] == mn.picks[1] or mn.shut(mn.picks[0]) or mn.screen != "stage": ok(false, "ruleta del segundo: %s en %s" % [mn.picks, mn.screen])
	ok(drawn.size() == last and not drawn.has(last) and drawn.values().min() >= 8, "salen todos los desbloqueados y ninguno más: %s" % [drawn])
	mn.open("select")
	mn.picks = [2, 1]
	mn.input(Controls.UP, 0, false, false)
	ok(mn.dice[0], "también subiendo desde arriba")
	mn.input(Controls.UP, 0, false, false)
	ok(not mn.dice[0] and mn.picks[0] == 8, "y se sale por el otro lado, en la misma columna")
	mn.input(Controls.DASH, 0, false, false)
	mn.input(0, 0, false, true)
	ok(mn.wheel == null and not mn.locked[0] and mn.screen == "select", "Esc deja la ruleta")
	Acceso.put("movimiento", 1)
	mn.input(Controls.DASH, 0, false, false)
	ok(mn.wheel.stopped(), "con el movimiento reducido no gira: enseña el resultado")
	_finish_wheel(mn)
	ok(mn.locked[0] and mn.wheel == null, "y sigue")
	Acceso.put("movimiento", 0)
	Prefs.write("arcade", "x", true)
	Arcade.all_open = true
	mn.open("select")
	ok(last in mn.dice_pool(0) and mn.dice_pool(0).size() == Menu.ROSTER.size(), "desbloqueado, también entra en el sorteo")
	Arcade.all_open = false
	mn.two_players = false
	got.clear()
	mn.for_arcade = true
	mn.open("select")
	mn.picks = [last, 1]
	mn.input(Controls.L, 0, false, false)
	mn.input(0, 0, true, false)
	ok(mn.shut(last) and got.is_empty() and not mn.locked[0], "bloqueado no se puede elegir")
	ok(mn._next(last - 1, 1) == 0 and mn._next(0, -1) == last - 1, "las listas se lo saltan")
	for i in 9:
		var a := Arcade.new(ALL[i], 1)
		ok(a.order.size() == 9 and not "proyec" in a.order and a.order.slice(0, 8).all(func(k: String) -> bool: return a.order.count(k) == 1), ALL[i] + ": ocho rivales distintos y el jefe")
		a.step = 8
		a.win()
		ok(a.news == (i == 8) and Arcade.unlocked() == (i == 8), "%d Arcades terminados" % [i + 1])
	var again := Arcade.new("fortuna", 1)
	again.step = 8
	again.win()
	ok(not again.news and Arcade.unlocked(), "la noticia sale una sola vez")
	mn.input(Controls.L, 0, false, false)
	ok(not mn.shut(last) and got == [["arcade_new", "proyec"]], "abierto se puede elegir: %s" % [got])
	ok(mn._next(last - 1, 1) == last, "y aparece en las listas")
	var mine := Arcade.new("proyec", 1)
	ok(mine.order.size() == 9 and mine.order[7] == "aurelio" and mine.order[8] == "lumen", "su Arcade acaba contra sí mismo")
	ok(Finales.TEXT.proyec.size() == 3 and Voces.talk("lumen", "lumen").size() == 2, "tiene final y diálogo")
	Prefs._file = ConfigFile.new()
	mn.free()
	# Jefe contra El Proyeccionista jugable: cada uno con su cambio
	h = Match.new()
	h.boss = true
	h.need = 1
	h.setup(CharacterData.load_by_key("proyec"), CharacterData.load_by_key("lumen"))
	h._begin_fight()
	h.fighters[1].hp = 300
	h.fighters[0].hp = 0
	for i in 130: h.tick(0, 0)
	ok(h.fighters[0].data.key == "umbra" and h.fighters[1].hp == 300 and not h.locked, "al cambiar el jugador, el jefe no se cura")
	h.fighters[1].hp = 0
	for i in 230: h.tick(0, 0)
	ok(h.fighters[1].data.key == "umbra" and h.fighters[1].hp == 880, "y el jefe vuelve entero")


# --- Modo Caos ------------------------------------------------------------------

## Combate con las reglas dadas ya en marcha.
func chaos_match(list: Array, a := "aurelio", b := "kaze", gap := 150.0) -> Match:
	var m := Match.new()
	m.chaos = true
	m.setup(CharacterData.load_by_key(a), CharacterData.load_by_key(b))
	m.dealt = list.duplicate()
	m._spin(10000)
	m._begin_fight()
	m.take_events()
	m.fighters[0].pos.x = -gap / 2
	m.fighters[1].pos.x = gap / 2
	return m


func chaos(seed_: int) -> void:
	if seed_ > 0: return _chaos_soak(seed_)
	# La ruleta: no repite, cubre todas, y en el asalto decisivo saca dos
	for s in range(1, 40):
		var m := Match.new()
		m.chaos = true
		m.chaos_seed = s * 7919
		m.setup(CharacterData.load_by_key("aurelio"), CharacterData.load_by_key("kaze"))
		var seen: Array = m.dealt.duplicate()
		for w: Array in [[1, 0], [1, 1], [2, 1], [2, 2]]:
			m.wins = w.duplicate()
			m.start_round()
			seen.append_array(m.dealt)
		ok(m.dealt.size() == 2 and seen.size() == 6, "el decisivo lleva dos reglas")
		var twice := false
		for r: String in seen: twice = twice or seen.count(r) > 1
		ok(not twice, "sin repetir: %s" % [seen])
	var same := Match.new()
	same.chaos = true
	same.setup(CharacterData.load_by_key("toki"), CharacterData.load_by_key("toki"))
	for i in 12:
		same.start_round()
		ok(not "cambio" in same.dealt, "entre iguales no hay cambio de papeles")
	# Tiempos: gira, se para, manda la regla y se puede saltar
	for skip in [false, true]:
		var m := Match.new()
		m.chaos = true
		m.grand = true
		m.setup(CharacterData.load_by_key("aurelio"), CharacterData.load_by_key("kaze"))
		m.dealt = ["luna"]
		var n := 0
		var said := {}
		while m.phase == Match.Phase.INTRO and n < 2000:
			m.tick(Controls.L if skip and n in [40, 90] else 0, 0)
			n += 1
			for e in m.take_events(): said[e.type] = said.get(e.type, 0) + 1
			if not skip and n == Match.SHOW + 60: ok(m.rules.is_empty(), "mientras gira no hay regla")
		ok(said.get("spin", 0) == 1 and said.get("rule", 0) == 1 and said.get("round_card", 0) == 1 and m.on("luna"), "avisos de la ruleta: %s" % [said])
		ok(n < 300 if skip else n == Match.SHOW + Caos.SPIN + Match.INTRO_FRAMES, "la presentación dura %d" % n)
	# Luna: salto más alto y más largo
	var top := {}
	for on_ in [false, true]:
		var m := chaos_match(["luna"] if on_ else [])
		var best := [0.0, 0]
		play(m, [[Controls.UP, 0, 2], [0, 0, 110]], func() -> void:
			best[0] = minf(best[0], m.fighters[0].pos.y)
			best[1] += int(m.fighters[0].airborne()))
		top[on_] = best
	ok(top[true][0] < top[false][0] * 1.7 and top[true][1] > top[false][1] * 1.7, "luna: %s contra %s" % [top[true], top[false]])
	# Fuego: quema a los dos y no remata
	var mf := chaos_match(["fuego"], "aurelio", "kaze", 900)
	play(mf, [[0, 0, 600]])
	ok(mf.fighters[0].hp < 940 and mf.fighters[1].hp < mf.fighters[1].data.hp - 60 and mf.fighters[0].burn > 0, "arden: %d y %d" % [mf.fighters[0].hp, mf.fighters[1].hp])
	mf.fighters[0].hp = 3
	play(mf, [[0, 0, 200]])
	ok(mf.fighters[0].hp == 1 and mf.phase == Match.Phase.FIGHT, "el fuego deja un punto")
	# Tinta
	var mt := chaos_match(["tinta"])
	mt.fighters[0].start_move("super")
	play(mt, [[0, 0, 60]])
	ok(mt.fighters[0].meter == 100.0, "tinta infinita")
	# Tallas: uno crece, el otro encoge, y los dos se alcanzan de cerca
	for who: String in ALL + ["proyec"]:
		for big in 2:
			for id: String in ["5M", "2M", "5H"]:
				var m := chaos_match(["tallas"], who, "aurelio", 105)
				m.fighters[0].size = Caos.BIG if big == 0 else Caos.SMALL
				m.fighters[1].size = Caos.SMALL if big == 0 else Caos.BIG
				m.fighters[0].start_move(id)
				play(m, [[0, 0, 45]])
				ok(m.fighters[1].hp < 1000, "%s %s: %s acierta" % [who, "gigante" if big == 0 else "diminuto", id])
	var ms := chaos_match(["tallas"])
	ok(ms.fighters[0].size + ms.fighters[1].size == Caos.BIG + Caos.SMALL, "uno de cada talla")
	# Hielo: frenar cuesta
	var skid := {}
	for on_ in [false, true]:
		var m := chaos_match(["hielo"] if on_ else [], "aurelio", "kaze", 1000)
		play(m, [[F, 0, 60]])
		var x := m.fighters[0].pos.x
		play(m, [[0, 0, 60]])
		skid[on_] = m.fighters[0].pos.x - x
	ok(skid[true] > skid[false] + 50.0, "hielo: desliza %d en vez de %d" % [skid[true], skid[false]])
	# Por los aires
	var ma := chaos_match(["aires"], "aurelio", "kaze", 105)
	ma.fighters[0].start_move("5L")
	play(ma, [[0, 0, 24]])
	ok(ma.fighters[1].state == Fighter.St.AIR_HIT and ma.fighters[1].pos.y < -30, "hasta el ligero levanta")
	# Cristal: el doble
	var hurt := {}
	for on_ in [false, true]:
		var m := chaos_match(["cristal"] if on_ else [])
		m.fighters[0].start_move("5M")
		play(m, [[0, 0, 40]])
		hurt[on_] = m.fighters[1].data.hp - m.fighters[1].hp
	ok(absi(hurt[true] - 2 * hurt[false]) <= 1, "cristal: %d por %d" % [hurt[true], hurt[false]])
	# Cambio: ficha, vida y muñeco cambian de manos, y al asalto siguiente vuelven
	for pair: Array in [["filomena", "aurelio"], ["proyec", "filomena"], ["fortuna", "voltia"]]:
		var m := chaos_match(["cambio"], pair[0], pair[1])
		var keys := [CharacterData.load_by_key(pair[0]).key, CharacterData.load_by_key(pair[1]).key]
		ok(m.fighters[0].data.key == keys[1] and m.fighters[1].data.key == keys[0] and m.fighters[0].hp == m.fighters[0].data.hp, "%s y %s cambian" % pair)
		ok((m.fighters[0].doll != null) == (keys[1] == "filomena") and (m.fighters[1].doll != null) == (keys[0] == "filomena"), "el muñeco va con su dueña")
		play(m, [[Controls.M, Controls.M, 3], [0, 0, 60]])
		m.bag = ["luna"]
		m.start_round()
		ok(m.fighters[0].data.key == keys[0] and m.fighters[1].data.key == keys[1] and not m.swapped, "y luego cada uno al suyo")
	# Fuera del caos no cambia nada
	var plain := new_match()
	ok(not plain.chaos and plain.need == 2 and plain.rules.is_empty() and plain.spin_frames() == 0, "los demás modos siguen igual")


## Cada regla, con todos los personajes: que nada se atasque ni sea infinito.
func _chaos_soak(seed_: int) -> void:
	var cast: Array = ALL + ["proyec"]
	var ids: Array = Caos.RULES.keys()
	var worst := {}
	var length := {}
	var tall := [0, 0]
	for n in 44 if seed_ < 10 else 40:
		var a: String = cast[n % 11]
		var b: String = cast[(n * 3 + seed_ * 2 + 1) % 11]
		if a == b: b = cast[(n + 5) % 11]
		var m := Match.new()
		m.chaos = true
		m.chaos_seed = seed_ * 5000 + n
		m.setup(CharacterData.load_by_key(a), CharacterData.load_by_key(b))
		# Un asalto por partida: una regla, y cada tercera vez dos juntas
		m.need = 1
		m.dealt = [ids[n % 8]] if n % 3 else [ids[n % 8], ids[(n / 3 + n + 1 + seed_) % 8]]
		if seed_ >= 10: m.dealt = ["tallas"]
		if m.dealt.size() == 2 and m.dealt[0] == m.dealt[1]: m.dealt.pop_back()
		var tag: String = m.dealt[0]
		var c1 := CpuPlayer.new(m.fighters[0], 1 + n % 2, seed_ * 100 + n)
		var c2 := CpuPlayer.new(m.fighters[1], 1 + n % 2, seed_ * 777 + n)
		var guard := 0
		while m.phase != Match.Phase.MATCH_END and guard < 60 * 260:
			guard += 1
			m.tick(c1.read(), c2.read())
			for f in m.fighters:
				var w: Array = worst.get(tag, [0, 0])
				worst[tag] = [maxi(w[0], f.combo_hits), maxi(w[1], f.combo_damage)]
				if not (is_finite(f.pos.x) and absf(f.pos.x) <= Match.WALL and f.pos.y <= 0.01 and f.pos.y > -1800):
					return ok(false, "%s: posición imposible %s %s" % [m.dealt, f.data.key, f.pos])
				if f.frame > 500 and f.state not in [Fighter.St.IDLE, Fighter.St.CROUCH, Fighter.St.WALK, Fighter.St.KO, Fighter.St.WIN]:
					return ok(false, "%s: %s atascado en %d" % [m.dealt, f.data.key, f.state])
			m.take_events()
		ok(m.phase == Match.Phase.MATCH_END or m.round_no > 1, "%s: %s contra %s no termina" % [m.dealt, a, b])
		if "tallas" in m.dealt and m.match_winner >= 0: tall[int(m.match_winner != m.giant)] += 1
		length[tag] = length.get(tag, []) + [guard / 60]
	for r: String in worst: ok(worst[r][0] < 45, "%s: combo de %d golpes" % [r, worst[r][0]])
	print("  combos ", worst, "\n  segundos ", length, "\n  gigante %d, diminuto %d" % tall)


# --- Tutorial, trofeos, repeticiones y periódico ---------------------------------

func extras() -> void:
	# Repeticiones: el combate vuelve a salir idéntico, con ruleta, jefe o presentación
	for cfg: Array in [["kaze", "filomena", false, false], ["fortuna", "osario", true, false], ["filomena", "proyec", true, true], ["voltia", "lumen", false, true]]:
		var games: Array = []
		var tape := Grabacion.new()
		tape.info = {"a": cfg[0], "b": cfg[1], "fav": false, "print": Grabacion.rules_print()}
		for turn in 2:
			var m := Match.new()
			m.chaos = cfg[2]
			m.chaos_seed = 4242
			m.grand = cfg[3]
			m.boss = cfg[1] == "lumen"
			if m.boss: m.need = 1
			m.setup(CharacterData.load_by_key(cfg[0]), CharacterData.load_by_key(cfg[1]))
			var c1 := CpuPlayer.new(m.fighters[0], 2, 11)
			var c2 := CpuPlayer.new(m.fighters[1], 2, 12)
			for t in 60 * 300:
				if m.phase == Match.Phase.MATCH_END: break
				if turn == 0:
					var a := c1.read()
					var b := c2.read()
					tape.push(a, b)
					m.tick(a, b)
				else:
					var q := tape.next()
					if q.is_empty(): break
					m.tick(q[0], q[1])
				m.take_events()
			games.append(m)
			if turn == 0:
				tape.save()
				tape = Grabacion.read(tape.id)
				ok(tape != null and tape.playable() and tape.ticks > 600, "%s contra %s: se guarda y se lee" % [cfg[0], cfg[1]])
				if tape == null: return
		ok(games[0].tick_no == games[1].tick_no and StateIO.checksum(StateIO.save(games[0])) == StateIO.checksum(StateIO.save(games[1])), "%s contra %s: idéntico tras %d frames" % [cfg[0], cfg[1], games[0].tick_no])
	# Solo se quedan las últimas, más las favoritas
	Grabacion.list()[-1].toggle_fav()
	var keep: String = Grabacion.list().filter(func(g: Grabacion) -> bool: return g.info.fav)[0].id
	for i in 15:
		var g := Grabacion.new()
		g.id = "%d_%03d" % [9000000000 + i, 0]
		g.info = {"a": "toki", "b": "kaze", "fav": false, "print": 1}
		g.push(0, 0)
		g.save()
	var all := Grabacion.list()
	ok(all.size() == Grabacion.KEEP + 1 and all.any(func(g: Grabacion) -> bool: return g.id == keep) and all[0].id.begins_with("9000000014"), "quedan %d" % all.size())
	ok(not all[0].playable(), "las de otra versión no se pueden ver")
	ok(not Grabacion.folder().begins_with("user://"), "las pruebas no tocan las del jugador")
	for f in DirAccess.get_files_at(Grabacion.folder()): DirAccess.remove_absolute(Grabacion.folder().path_join(f))
	DirAccess.remove_absolute(Grabacion.folder())

	# Periódico: todos los motivos, con todas las parejas, sin huecos y a la medida
	var topics := {}
	var font := Ink.display()
	var who: Array = ALL + ["lumen", "umbra"]
	for g: String in who:
		for p: String in who:
			for topic: String in Prensa.STORY:
				var f := {"winner": 0, "g": g, "p": p, "combo": 12, "secs": 9}
				for kind in 2:
					for text: String in Prensa.STORY[topic][kind]:
						var s := Prensa._fill(text, f)
						if "{" in s or s.length() > (72 if kind == 0 else 150): ok(false, "%s: «%s»" % [topic, s])
						if kind == 0 and font.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_CENTER, 800, 26).y > 118.0: ok(false, "no cabe: " + s)
		ok(Prensa.WIN[g].size() >= 2 and Prensa.LOSE[g].size() >= 2 and Prensa.NICK.has(g), g + ": tiene comentarios")
	var plain := {"winner": 0, "g": "toki", "p": "flambe", "how": "ko", "by": "5H", "left": 0.5, "secs": 40, "total": 90, "roll": 0, "rules": [], "taunted": false, "score": [2, 0], "perfect": false, "comeback": false, "combo": 5, "damage": 200, "jumps": 3, "boss": false}
	for t: Array in [[{}, "normal"], [{"winner": -1}, "empate"], [{"boss": true}, "boss"], [{"by": "super", "roll": 3}, "gordo"], [{"by": "super", "roll": 1}, "super"], [{"perfect": true}, "perfecto"], [{"left": 0.03}, "pelos"],
			[{"how": "time"}, "tiempo"], [{"comeback": true}, "remontada"], [{"taunted": true}, "burla"], [{"rules": ["hielo"]}, "hielo"], [{"p": "toki"}, "espejo"], [{"by": "throw"}, "agarre"], [{"by": "2L"}, "toquecito"],
			[{"combo": 11}, "combo"], [{"secs": 8}, "rapido"], [{"secs": 90}, "largo"]]:
		var f := plain.duplicate()
		f.merge(t[0], true)
		ok(Prensa.reasons(f)[0] == t[1], "%s da portada de %s" % [t[0], Prensa.reasons(f)])
		var n := Prensa.write(f)
		topics[n.topic] = true
		ok(n.headline != "" and n.lead != "" and n.ads.size() == 2, "portada completa")
	ok(Caos.RULES.keys().all(func(r: String) -> bool: return Prensa.STORY.has(r)), "cada regla del caos tiene su noticia")

	# Trofeos: un combate de verdad y casos sueltos
	var m := new_match("kaze", "aurelio", 120)
	var c := Cronica.new()
	m.fighters[1].hp = 4
	m.fighters[0].start_move("5M")
	c.feed(m, [{"type": "fight"}])
	for i in 700:
		m.tick(0, 0)
		var ev := m.take_events()
		c.feed(m, ev)
		for e in ev: Trofeos.watch(c, m, e, [true, false])
		if m.round_no == 2 and m.phase == Match.Phase.FIGHT:
			m.fighters[1].hp = 4
			if m.fighters[0].actionable() and m.fighters[1].pos.x - m.fighters[0].pos.x > 130: m.fighters[1].pos.x = m.fighters[0].pos.x + 120
			if m.fighters[0].actionable(): m.fighters[0].start_move("5M")
	ok(m.match_winner == 0 and c.rounds.size() == 2 and c.score(0) == 2, "la crónica cuenta %d asaltos" % c.rounds.size())
	Trofeos.finish(c, 0, [true, false], ["kaze", "aurelio"])
	for id: String in ["estreno", "impecable", "rayo", "suelo"]: ok(Trofeos.has(id), "trofeo " + id)
	for id: String in ["pelos", "super", "burla", "remontada", "combo", "elenco", "arcade"]: ok(not Trofeos.has(id), "todavía no: " + id)
	ok(Trofeos.fresh.size() == Trofeos.count() and Trofeos.number("combates") == 1 and Trofeos.number("gana_kaze") == 1, "avisos y cifras")
	Trofeos.finish(c, 0, [false, true], ["kaze", "aurelio"])
	ok(Trofeos.number("gana_kaze") == 1 and Trofeos.number("victorias") == 1, "si gana la CPU no se apunta")
	for k: String in Menu.ROSTER: Prefs.write("cifras", "gana_" + k, 1)
	Trofeos.finish(c, 0, [true, false], ["toki", "aurelio"])
	ok(Trofeos.has("elenco"), "todo el reparto")
	for r: String in Caos.RULES: Trofeos.watch(c, m, {"type": "rule", "rule": r}, [true, false])
	ok(Trofeos.has("ruleta"), "las ocho reglas")
	for k: String in Trials.LIST:
		for i in 6: Trial.mark(k, i)
	Trofeos.trials()
	ok(Trofeos.has("retos"), "todos los retos")
	var ids := {}
	for t: Array in Trofeos.LIST: ids[t[0]] = true
	ok(ids.size() == 24, "veinticuatro trofeos distintos")
	Prefs._file = ConfigFile.new()
	Trofeos.fresh.clear()

	# El Ensayo: las diez lecciones se superan con las teclas que piden, y no antes
	var D := Controls.DOWN
	var U := Controls.UP
	var way := {0: [[F, 40], [B, 40]], 1: [[U, 3], [0, 14], [U, 3], [0, 80], [U, 3], [0, 60]], 2: [[F | Controls.DASH, 2], [F, 14], [0, 20], [B | Controls.DASH, 2], [0, 40], [U, 4], [0, 12], [F | Controls.DASH, 2], [0, 60]],
		3: [[Controls.L, 2], [0, 45], [Controls.M, 2], [0, 60], [Controls.H, 2], [0, 60]], 4: [[B, 1000]], 5: [[-1, 1600]],
		6: [[F, 12], [Controls.THROW, 2], [0, 150], [F, 40], [Controls.THROW, 2], [0, 150], [F, 40], [Controls.THROW, 2], [0, 120]],
		7: [[Controls.L, 3], [0, 3], [Controls.M, 3], [0, 14], [Controls.H, 3], [0, 90], [F, 26], [Controls.L, 3], [0, 3], [Controls.M, 3], [0, 14], [Controls.H, 3], [0, 90]],
		8: [[D, 2], [D | F, 2], [F, 2], [F | Controls.M, 3], [0, 130], [D, 2], [D | F, 2], [F, 2], [F | Controls.M, 3], [0, 130]],
		9: [[D, 2], [D | F, 2], [F, 2], [D, 2], [D | F, 2], [F, 1], [F | Controls.H, 3], [0, 230], [F | Controls.DASH, 2], [F, 22], [Controls.M, 2], [0, 9], [Controls.CANCEL, 3], [0, 60]]}
	for i in Ensayo.LESSONS.size():
		for good in [false, true]:
			var g := Match.new()
			g.setup(CharacterData.load_by_key("aurelio"), CharacterData.load_by_key("filomena"), true)
			var room := Training.school()
			room.ensayo = Ensayo.new()
			room.ensayo.index = i
			room.place(g)
			g.take_events()
			var passed := false
			for step: Array in (way[i] if good else [[0, 500]]):
				for t in int(step[1]):
					var rel: int = step[0]
					if rel == -1:
						# Agachado a lo bajo y de pie a lo alto, como dice el aviso
						rel = B | (D if (room.ensayo._swing == "low" or room.ensayo._swing == "") else 0)
					var pair := room.inputs(g, bits(g.fighters[0], rel), func() -> int: return 0)
					g.tick(pair[0], pair[1])
					if room.ensayo.feed(g, g.take_events()): passed = true
			ok(passed == good, "lección %d «%s» %s: %s" % [i + 1, Ensayo.LESSONS[i].name, "bien hecha" if good else "sin hacer nada", room.ensayo.done])
		var le: Dictionary = Ensayo.LESSONS[i]
		ok(not "{" in Ensayo.keys(le.goal) and le.tasks.all(func(t: Array) -> bool: return not "{" in Ensayo.keys(t[1])), "lección %d: teclas escritas" % [i + 1])
		ok(" — " in le.say and " — " in le.win and le.say.length() < 125, "lección %d: hablan los dos" % [i + 1])

	_cuttings()
	await _calmness()


## Hemeroteca e historias cruzadas.
func _cuttings() -> void:
	var f := {"winner": 0, "g": "toki", "p": "flambe", "how": "ko", "by": "5H", "left": 0.5, "secs": 40, "total": 90, "roll": 0, "rules": [], "taunted": false, "score": [2, 0], "perfect": false, "comeback": false, "combo": 5, "damage": 200, "jumps": 3, "boss": false}
	var first := Hemeroteca.archive(Prensa.write(f), "Espero.", 1)
	first.toggle_fav()
	for i in Hemeroteca.KEEP + 6:
		var h := Hemeroteca.new()
		h.news = Prensa.write(f)
		h.number = i + 2
		h.id = "%d_000" % (9000000000 + i)
		h.save()
	Hemeroteca.archive(Prensa.write(f), "", 99)
	var all := Hemeroteca.list()
	ok(all.size() == Hemeroteca.KEEP + 1 and all.any(func(h: Hemeroteca) -> bool: return h.id == first.id and h.fav and h.quote == "Espero."), "se guardan las últimas y las recortadas: %d" % all.size())
	var a := Hemeroteca.image_path(7)
	FileAccess.open(a, FileAccess.WRITE).store_string("x")
	ok(Hemeroteca.image_path(7) != a and not a.begins_with("user://"), "una imagen nunca pisa a otra")
	_dossiers()
	# Las 36 escenas
	var pairs := {}
	for who: String in Menu.ROSTER:
		ok(Historias.TALES.has(who), who + ": tiene historia")
		var t: Dictionary = Historias.TALES[who]
		ok(t.who != who and t.who != Arcade.RIVAL[who] and t.who != Arcade.PRIZE and t.who in Menu.ROSTER, who + ": se cruza con " + t.who)
		pairs[who] = Arcade.RIVAL[who]
		for part: String in Historias.PARTS:
			var lines: Array = t[part]
			ok(lines.size() >= 3 and lines.any(func(l: Array) -> bool: return l[0] == 0) and lines.any(func(l: Array) -> bool: return l[0] == 1), "%s %s: hablan los dos" % [who, part])
			for l: Array in lines:
				var speaker: String = [who, Historias.other(who, part)][l[0]]
				ok(l.size() == 3 and l[2] in ["calm", "smug", "happy", "angry", "hurt", "shout"] and l[1].length() > 1 and l[1].length() < 125, "%s %s: «%s»" % [who, part, l[1]])
				ok((" — " in l[1]) == (speaker == "filomena"), "%s %s: la raya es de Filomena: «%s»" % [who, part, l[1]])
			ok(Stage.NAMES.has(Historias.place(who, part)), "%s %s: tiene escenario" % [who, part])
		for i in 8:
			var ar := Arcade.new(who, 1)
			ok(ar.order.size() == 9 and ar.order[3] == t.who and ar.order[7] == Arcade.RIVAL[who] and ar.order.slice(0, 8).all(func(k: String) -> bool: return ar.order.count(k) == 1 and k != who), who + ": recorrido con su encuentro y su rival")
			var seen: Array = []
			while ar.step <= 8:
				seen.append(ar.chapter())
				ar.told[ar.chapter()] = true
				ar.step += 1
			ok(seen == ["", "", "", "meet", "", "", "", "before", "after"], who + ": capítulos en su sitio")
	for who: String in pairs:
		if not who in ["proyec", "misiva"]: ok(pairs[pairs[who]] == who, "%s y %s son rivales mutuos" % [who, pairs[who]])


## El Reparto: están todos, cabe todo y no se destripa la película.
func _dossiers() -> void:
	var f := Ink.body()
	var tall := func(t: String, room: float, size_: int) -> float: return f.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, room, size_).y
	ok(Fichas.CAST.keys().size() == Menu.ROSTER.size() and Menu.ROSTER.all(func(k: String) -> bool: return Fichas.CAST.has(k)), "una ficha por luchador")
	for k: String in Fichas.CAST:
		var d: Dictionary = Fichas.CAST[k]
		for q: String in ["from", "job", "likes", "hates"]: ok(f.get_string_size(d[q], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x < 420.0, "%s %s cabe: %.0f" % [k, q, f.get_string_size(d[q], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x])
		var y := 236.0
		for t: String in d.bio: y += tall.call(t, FichasUi.ROOM, FichasUi.BIO) + 13.0
		ok(y - 13.0 <= FichasUi.PAGE.end.y - 24.0, "%s: su vida cabe en la página (%.0f)" % [k, y])
		ok(484.0 + tall.call(d.secret, FichasUi.ROOM, FichasUi.TEXT) <= FichasUi.PAGE.end.y - 24.0, "%s: su secreto también (%.0f)" % [k, 484.0 + tall.call(d.secret, FichasUi.ROOM, FichasUi.TEXT)])
		ok(d.ties.size() == 3, k + ": tres relaciones")
		for t: Array in d.ties:
			ok(t[0] in Menu.ROSTER and t[0] != k and f.get_string_size(t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x <= FichasUi.ROOM - 54.0, "%s y %s: en una línea (%.0f)" % [k, t[0], f.get_string_size(t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x])
		# Lo gordo, solo en el secreto o en su propia ficha
		if k != "proyec":
			var free: String = " ".join(d.bio) + " ".join(d.ties.map(func(t: Array) -> String: return t[0] + " " + t[1])) + d.from + d.job
			for word: String in ["Proyeccionista", "proyec", "película", "guion", "Lumen", "Umbra"]: ok(not word in free, "%s: «%s» destripa la historia" % [k, word])
	Prefs.write("arcade", "toki", false)
	ok(not Fichas.open("toki"), "el secreto se gana")
	Prefs.write("arcade", "toki", true)
	ok(Fichas.open("toki"), "terminando el Arcade")
	Prefs.write("arcade", "toki", false)


## Accesibilidad: las opciones hacen lo que dicen y nada parpadea por su cuenta.
func _calmness() -> void:
	for o: Array in Acceso.OPTIONS: Acceso.put(o[0], 0)
	ok(Acceso.shake() == 1.0 and not Acceso.soft() and Acceso.blink(1, 4, 2) and not Acceso.blink(3, 4, 2) and Acceso.tick(12, 2) == 6, "de serie, todo normal")
	Acceso.calm()
	ok(Acceso.shake() == 0.0 and Acceso.soft() and Acceso.still() and range(40).all(func(t: int) -> bool: return Acceso.blink(t, 4, 2) and not Acceso.blink(t, 4, 2, false)), "en suave nada parpadea")
	ok(int(Prefs.read("acceso", "destellos", 0)) == 1, "se guarda")
	for o: Array in Acceso.OPTIONS: Acceso.put(o[0], 0)
	# Ningún parpadeo de menos de 20 frames fuera de Acceso (las bocas al hablar no cuentan)
	var rx := RegEx.create_from_string("clock_? % (\\d+) < \\d+")
	var bad: Array = []
	var dirs: Array = ["res://scripts"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(d): dirs.append(d.path_join(sub))
		for file in DirAccess.get_files_at(d):
			if not file.ends_with(".gd"): continue
			for row: String in FileAccess.get_file_as_string(d.path_join(file)).split("\n"):
				var m := rx.search(row)
				if m and int(m.get_string(1)) < 20 and not "jaw" in row and not "mood" in row and file != "acceso.gd" and not "shake" in row and not "talk" in row: bad.append(file + ": " + row.strip_edges())
	ok(bad.is_empty(), "parpadeos rápidos sin opción: %s" % [bad])
	# El aviso sale una sola vez, y elegir lo suave deja todo en calma
	Prefs.write("acceso", "avisado", false)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(5)
	ok(main.menu.screen == "warning", "la primera vez, el aviso")
	main.menu.input(0, 0, false, true)
	ok(main.menu.screen == "warning", "no se puede saltar sin leer")
	main.menu.input(0, 0, true, false)
	ok(main.menu.screen == "title" and Acceso.soft() and Acceso.warned() and main.film_mat.get_shader_parameter("flicker") == 0.0, "suavizar desde el aviso")
	main.queue_free()
	await _wait(3)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(5)
	ok(main.menu.screen == "title", "la segunda vez, directo a la portada")
	main.menu.open("settings")
	main.menu.index = 5
	main.menu.input(Controls.L, 0, false, false)
	ok(main.menu.screen == "access", "Accesibilidad en Ajustes")
	main.menu.index = 0
	main.menu.input(Controls.RIGHT, 0, false, false)
	ok(Acceso.level("temblor") == 0 and Acceso.shake() == 1.0, "se cambia de lado a lado")
	main.menu.input(0, 0, false, true)
	ok(main.menu.screen == "settings" and main.menu.index == 5, "y se vuelve a su sitio")
	main.queue_free()
	for o: Array in Acceso.OPTIONS: Acceso.put(o[0], 0)
	await _wait(3)


## Combate de la Torre con las mejoras que se pidan, ya empezado.
func tower_match(mine: Dictionary, theirs := {}, a := "aurelio", b := "morvane", gap := 150.0, left := 1.0) -> Match:
	var m := Match.new()
	m.tower = {"floor": 3, "kind": "", "rules": [], "sides": [{"perks": mine, "hp": 1.0, "might": 1.0, "size": 1.0, "left": left, "meter": 0.0}, {"perks": theirs, "hp": 1.0, "might": 1.0, "size": 1.0, "left": 1.0, "meter": 0.0}]}
	m.setup(CharacterData.load_by_key(a), CharacterData.load_by_key(b))
	m._begin_fight()
	m.fighters[0].pos.x = -gap / 2
	m.fighters[1].pos.x = gap / 2
	return m


## Daño de un golpe concreto con esas mejoras.
func _bite(mine: Dictionary, theirs := {}, prep := Callable(), id := "5M", who := "aurelio") -> int:
	var m := tower_match(mine, theirs, who)
	if prep.is_valid(): prep.call(m)
	var was := m.fighters[1].hp
	m.fighters[0].start_move(id)
	var low := was
	for t in 130:
		m.tick(0, 0)
		low = mini(low, m.fighters[1].hp)
	return was - low


func tower() -> void:
	# --- Lo que hace cada mejora
	var base := _bite({})
	ok(base > 10, "golpe de referencia: %d" % base)
	var near := func(v: int, k: float, what: String) -> void: ok(absf(v - base * k) <= 1.5, "%s: %d, y se esperaba %.0f" % [what, v, base * k])
	near.call(_bite({"fuerza": 1}), 1.12, "fuerza")
	near.call(_bite({"fuerza": 4}), 1.48, "fuerza al máximo")
	near.call(_bite({}, {"piel": 3}), 0.73, "piel")
	near.call(_bite({"cristal": 1}), 2.0, "cristal")
	near.call(_bite({"saludo": 1}), 3.0, "saludo")
	near.call(_bite({"saludo": 1}, {}, func(m: Match) -> void: m.fighters[0].opened = true), 1.0, "el saludo es una vez")
	near.call(_bite({"remate": 1}, {}, func(m: Match) -> void: m.fighters[1].hp = 200), 1.35, "remate")
	near.call(_bite({"remate": 1}), 1.0, "remate con vida de sobra")
	near.call(_bite({"furia": 2}, {}, func(m: Match) -> void: m.fighters[0].hp = 200), 1.6, "furia")
	near.call(_bite({"encoger": 1}), 1.35, "encoger")
	near.call(_bite({"contrapie": 2}, {}, func(m: Match) -> void: m.fighters[1].start_move("5H")), 1.1 * 1.6, "contrapié")
	var luck := [0, 0]
	for i in 200:
		var v := _bite({"as": 3}, {}, func(m: Match) -> void: m.fighters[0].luck = 1000 + i * 7919)
		luck[int(v > base * 1.5)] += 1
	ok(luck[1] > 40 and luck[1] < 90, "el as sale %d de 200" % luck[1])
	ok(_bite({"fuego": 1}) > base + 20 and _bite({"fuego": 2}) > _bite({"fuego": 1}) + 10, "fuego: %d y %d" % [_bite({"fuego": 1}), _bite({"fuego": 2})])
	ok(_bite({"eco": 2}, {}, Callable(), "236M") > _bite({}, {}, Callable(), "236M") * 1.4, "puntería")
	var m := tower_match({"pajita": 3}, {}, "aurelio", "morvane", 150.0, 0.5)
	ok(m.fighters[0].hp == m.fighters[0].data.hp / 2, "empieza con la vida que traía")
	var was := m.fighters[0].hp
	m.fighters[0].start_move("5H")
	play(m, [[0, 0, 60]])
	ok(m.fighters[0].hp > was + 5, "la pajita cura %d" % (m.fighters[0].hp - was))
	m = tower_match({}, {"erizo": 2})
	m.fighters[0].start_move("5H")
	play(m, [[0, 0, 60]])
	ok(m.fighters[0].hp < m.fighters[0].data.hp - 10, "el erizo pincha")
	m = tower_match({"caldo": 3}, {}, "aurelio", "morvane", 600.0, 0.5)
	was = m.fighters[0].hp
	play(m, [[0, 0, 300]])
	ok(absi(m.fighters[0].hp - was - 30) <= 1, "el caldo da %d en cinco segundos" % (m.fighters[0].hp - was))
	m = tower_match({"corazon": 2, "muelles": 2, "patines": 2, "tintero": 1, "armadura": 2})
	var f := m.fighters[0]
	ok(f.data.hp == 1300 and f.hp == 1300 and f.data.air_jumps == 3 and f.plates == 2 and absf(f.data.walk_f - 4.8 * 1.24) < 0.01, "corazón, muelles, patines y cacerola")
	ok(CharacterData.load_by_key("aurelio").hp == 1000, "la ficha de verdad no se toca")
	m = tower_match({"cristal": 1})
	ok(m.fighters[0].data.hp == 670, "el pacto quita un tercio de vida")
	m = tower_match({"rebajas": 1})
	m.fighters[0].meter = 36.0
	ok(m.fighters[0]._can_afford("super"), "super de rebajas")
	m.fighters[0].start_move("super")
	ok(absf(m.fighters[0].meter - 1.0) < 0.01, "y cobra lo rebajado")
	m = tower_match({"ovacion": 1}, {}, "aurelio", "morvane", 700.0, 0.5)
	was = m.fighters[0].hp
	m.fighters[0].start_move("taunt")
	play(m, [[0, 0, 100]])
	ok(m.fighters[0].hp == was + 70, "la ovación cura %d" % (m.fighters[0].hp - was))
	m = tower_match({"red": 1})
	m.fighters[0].hp = 5
	m.fighters[1].start_move("5H")
	play(m, [[0, 0, 30]])
	ok(m.fighters[0].hp == 150 and m.fighters[0].saved and m.phase == Match.Phase.FIGHT, "la red salva con %d" % m.fighters[0].hp)
	play(m, [[0, 0, 200]])
	m.fighters[0].hp = 5
	m.fighters[0].pos.x = m.fighters[1].pos.x - 120
	m.fighters[1].start_move("5H")
	play(m, [[0, 0, 40]])
	ok(m.phase == Match.Phase.ROUND_END and m.match_winner == 1, "pero solo una vez, y a un asalto")
	m = tower_match({"topo": 2}, {}, "aurelio", "morvane", 800.0)
	play(m, [[0, 0, 360]])
	ok(m.fighters[1].hp < m.fighters[1].data.hp, "el topo sale bajo el rival")
	for guard in [false, true]:
		m = tower_match({"paraguas": 1} if guard else {}, {}, "aurelio", "morvane", 260.0)
		m.fighters[1].start_move("236M")
		play(m, [[B, 0, 90]])
		ok((m.fighters[0].hp == m.fighters[0].data.hp) == guard, "daño al cubrirse, con paraguas %s: %d" % [guard, m.fighters[0].data.hp - m.fighters[0].hp])
	# Dos actos: la vida se reparte entre los dos
	m = tower_match({}, {}, "proyec", "aurelio", 300.0, 0.5)
	ok(absf(m._left(m.fighters[0]) - 0.5) < 0.01 and m.fighters[0].origin.second_hp == 220, "El Proyeccionista a media vida: %.2f" % m._left(m.fighters[0]))
	# Textos: ninguna cifra a medias
	for id: String in Torre.PERKS:
		for lvl in range(1, Torre.PERKS[id].v.size() + 1): ok(not "{" in Torre.text(id, lvl) and Torre.text(id, lvl).length() < 75, id + ": " + Torre.text(id, lvl))

	var knot := Ink._remember(-77, PackedVector2Array([Vector2(0, 0), Vector2(40, 40), Vector2(40, 0), Vector2(0, 60)]), true)
	ok(not knot[1].is_empty() and knot[2].size() == 5, "una figura que se cruza también se rellena")

	# --- La subida
	seed(5)
	var t := Torre.start("salitre", 2)
	ok(t.floor_ == 1 and t.foe.key != "salitre" and t.foe.level == 0 and t.foe.perks.is_empty() and t.offers.is_empty(), "primer piso")
	var seen := {}
	var kinds := {}
	for n in range(1, 41):
		ok(t.floor_ == n, "piso %d" % n)
		if t.foe.kind != "": kinds[n] = t.foe.kind
		if t.foe.kind == "mirror":
			var same: Dictionary = t.perks.duplicate()
			same.erase("trebol")
			same.erase("fiambrera")
			ok(t.foe.perks == same and t.foe.key == "salitre", "el reflejo copia las mejoras")
		var w := Match.new()
		w.tower = t.setup()
		w.setup(CharacterData.load_by_key("salitre"), CharacterData.load_by_key(t.foe.key))
		w.fighters[0].hp = maxi(1, w.fighters[0].hp / 2)
		t.win(w)
		ok(t.left <= 1.0 and t.left > 0.2, "vida al subir %.2f" % t.left)
		if t.offers.is_empty(): t.snack()
		else:
			for id: String in t.offers: seen[id] = true
			ok(t.offers.size() == t.offers.reduce(func(acc: Dictionary, id: String) -> Dictionary: acc[id] = 1; return acc, {}).size(), "cartas distintas")
			t.take(n % t.offers.size())
		for id: String in t.perks: ok(t.perks[id] <= Torre.PERKS[id].v.size(), "nivel de " + id)
		ok(not (t.perks.has("estiron") and t.perks.has("encoger")), "o alto o bajo")
	ok(kinds == {5: "giant", 10: "boss", 15: "mirror", 20: "boss", 25: "giant", 30: "boss", 35: "mirror", 40: "boss"}, "guardianes: %s" % [kinds])
	ok(seen.size() > 22, "se ven casi todas: %d" % seen.size())
	ok(Torre.mark("salitre") == 41 and Torre.top() == 41, "marca")
	# Se guarda y se retoma igual, también al leerla del disco
	t.save()
	var disk := ConfigFile.new()
	disk.parse(Prefs._file.encode_to_text())
	Prefs._file = disk
	var u := Torre.resume()
	ok(u != null and u.setup() == t.setup() and u.floor_ == t.floor_ and u.bag == t.bag and u.beaten == t.beaten and u.deals == t.deals, "se retoma tal cual")
	Torre.forget()
	ok(Torre.resume() == null, "al caer se borra")
	# Un reparto de más por guardián, y nada gratis
	t = Torre.start("kaze", 0)
	t.deal()
	for i in 40:
		t.deal()
		ok(not "eco" in t.offers, "Kaze no lanza nada: sin puntería")
	ok(t.reroll() and not t.reroll(), "un solo reparto de partida")
	_landings()
	# Necrológicas de todos los tipos
	for k: Array in [[1, "", false], [4, "", false], [5, "giant", false], [15, "mirror", false], [20, "boss", false], [7, "", true]]:
		t.floor_ = k[0]
		t.foe.kind = k[1]
		t.record = false
		for i in 6:
			var n := Prensa.obituary(t, "kaze" if k[1] == "mirror" else "toki", k[2])
			ok(not "{" in n.headline + n.lead and n.facts.tower.floor == k[0], "necrológica: " + n.headline)
	Prefs._file = ConfigFile.new()
	Prefs.write("acceso", "avisado", true)
	await _tower_flow()
	await _show_flow()


## Los rellanos: uno cada cinco pisos, nadie se encuentra consigo mismo y las cuentas cuadran.
func _landings() -> void:
	var met := {}
	for run in 24:
		seed(100 + run)
		var who: String = Menu.ROSTER[run % Menu.ROSTER.size()]
		var t := Torre.start(who, 0)
		var stops: Array = []
		for n in 30:
			var w := Match.new()
			w.tower = t.setup()
			w.setup(CharacterData.load_by_key(who), CharacterData.load_by_key(t.foe.key))
			t.win(w)
			if t.offers.is_empty(): t.snack()
			else: t.take(randi() % t.offers.size())
			if t.visit.is_empty(): continue
			stops.append(t.floor_)
			var v: Dictionary = t.visit
			met[v.id] = met.get(v.id, 0) + 1
			ok(v.id != who, who + " no se encuentra consigo mismo")
			var list := Rellano.options(t)
			ok(list.size() >= 2 and list[-1][2], "%s: siempre se puede uno ir" % v.id)
			for q: Array in list: ok(not "{" in q[0] + q[1] and Ink.body().get_multiline_string_size(q[1], HORIZONTAL_ALIGNMENT_CENTER, 466, 17).y <= Ink.body().get_height(17) * 2 + 6, "%s: %s · %s" % [v.id, q[0], q[1]])
			ok(not "{" in Rellano.line(t) and Rellano.line(t).length() < 125, v.id + ": " + Rellano.line(t))
			# Salir y volver no cambia nada
			t.save()
			ok(Torre.resume().visit == v and Torre.resume().landing == t.landing, "la visita se guarda")
			# Cada opción, por separado, con la vida justa y con la vida entera
			for left: float in [0.1, 0.3, 1.0]:
				for i in list.size():
					var u := Torre.resume()
					u.left = left
					u.meter = 50.0
					var open_: bool = Rellano.options(u)[i][2]
					ok(Rellano.choose(u, i) == open_, "%s %d con %.1f" % [v.id, i, left])
					ok(u.left >= Rellano.FLOOR - 0.001 and u.left <= 1.0 and u.meter >= 0.0 and u.meter <= 100.0, "%s %d: vida %.2f, tinta %.0f" % [v.id, i, u.left, u.meter])
					for id: String in u.perks: ok(u.perks[id] > 0 and u.perks[id] <= Torre.PERKS[id].v.size(), "%s %d: nivel de %s" % [v.id, i, id])
					ok(not (u.perks.has("estiron") and u.perks.has("encoger")), v.id + ": o alto o bajo")
					if u.foe.kind == "mirror":
						var same: Dictionary = u.perks.duplicate()
						for id: String in ["trebol", "fiambrera"]: same.erase(id)
						ok(u.foe.perks == same, v.id + ": el reflejo copia también los tratos")
					if open_:
						ok(u.visit.said != "" and Rellano.options(u).size() == 1 and not "{" in Rellano.line(u), v.id + ": contesta")
						ok(Rellano.choose(u, 0) and u.visit.is_empty(), "y se sigue subiendo")
			t.visit = {}
		ok(stops.size() == 6 and range(6).all(func(k: int) -> bool: return stops[k] in [k * 5 + 3, k * 5 + 5]), "%s: paradas en %s" % [who, stops])
	ok(met.size() == Rellano.HOSTS.size(), "se conoce a todos: %s" % [met])
	# Una subida guardada antes de que hubiera rellanos sigue valiendo
	var old := Torre.start("kaze", 0)
	old.save()
	var d: Dictionary = Prefs.read("torre", "partida", {})
	for k: String in ["visit", "landing", "last_host"]: d.erase(k)
	Prefs.write("torre", "partida", d)
	ok(Torre.resume() != null and Torre.resume().visit.is_empty(), "una subida antigua se retoma")
	Torre.forget()


## La Torre desde el menú, con el teclado.
func _tower_flow() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(30)
	main.menu.index = 4
	await _tap(KEY_J)
	ok(main.menu.screen == "tower" and main.menu.items()[0] == "NUEVA SUBIDA", "pantalla de la Torre")
	await _tap(KEY_J)
	await _wait(80)
	ok(main.menu.screen == "select" and main.menu.for_tower, "elegir quién sube")
	main.menu.picks[0] = 3
	await _tap(KEY_J)
	await _wait(90)
	ok(main.menu.screen == "tower_map" and main.tower.who == "voltia", "al pie de la Torre")
	await _tap(KEY_J)
	await _wait(80)
	ok(main.battle != null and main.battle.game.tower.floor == 1 and main.battle.game.need == 1 and not main.menu.visible, "primer combate")
	if main.battle == null: return
	await _tap(KEY_ESCAPE)
	ok(main.menu.screen == "tower_pause" and main.battle.paused, "pausa")
	main.menu.index = 3
	await _tap(KEY_J)
	ok(main.menu.screen == "tower_pause" and main.menu.sure, "rendirse pide confirmación")
	await _tap(KEY_ESCAPE)
	ok(not main.battle.paused, "sigue")
	# Gana el piso
	var g: Match = main.battle.game
	g._begin_fight()
	g.fighters[0].hp = 440
	g.fighters[1].hp = 0
	await _wait(330)
	ok(main.menu.screen == "tower_pick" and main.tower.floor_ == 2 and main.tower.offers.size() == 3 and main.battle == null, "a elegir carta")
	ok(absf(main.tower.left - 0.7) < 0.02, "media vida más el descanso: %.2f" % main.tower.left)
	ok(Grabacion.list().is_empty() and Hemeroteca.list().is_empty(), "ganar un piso no llena los archivos")
	await _wait(25)
	var old: Array = main.tower.offers.duplicate()
	await _tap(KEY_I if Controls.binds[0][Controls.DASH].has(KEY_I) else Controls.binds[0][Controls.DASH][0])
	ok(main.tower.deals == 0 and main.tower.offers != old, "reparte otras")
	await _wait(25)
	await _tap(KEY_D)
	var want: String = main.tower.offers[1]
	await _tap(KEY_J)
	ok(main.tower.perks == {want: 1} and main.menu.screen == "tower_map", "se la queda")
	# Se va y vuelve
	await _wait(20)
	await _tap(KEY_ESCAPE)
	await _wait(80)
	ok(main.menu.screen == "title", "a la portada")
	main.menu.open("tower")
	await _wait(3)
	ok(main.menu.items()[0] == "SEGUIR: PISO 2", "la subida espera")
	await _tap(KEY_J)
	await _wait(90)
	ok(main.menu.screen == "tower_map" and main.tower.perks == {want: 1} and main.tower.floor_ == 2, "y sigue donde estaba")
	# Un rellano: se elige, contesta y el ascensor sigue
	main.tower.visit = {"id": "misiva", "luck": 0, "a": "topo", "b": "", "said": "", "face": "", "good": true}
	main.tower.save()
	main.menu.open("tower_visit")
	await _wait(30)
	await _tap(KEY_S)
	ok(main.menu.index == 1, "se baja por las opciones")
	var had: int = main.tower.deals
	await _tap(KEY_J)
	ok(main.menu.screen == "tower_visit" and main.tower.visit.said != "" and main.tower.deals == had + 1, "trato hecho")
	await _wait(30)
	await _tap(KEY_J)
	ok(main.menu.screen == "tower_map" and main.tower.visit.is_empty() and main.menu.climbing, "y sigue subiendo")
	await _wait(100)
	await _tap(KEY_J)
	await _wait(80)
	if main.battle == null: return ok(false, "el segundo piso no empieza")
	g = main.battle.game
	ok(g.fighters[0].perks == {want: 1} and g.fighters[0].hp < g.fighters[0].data.hp, "con su mejora y su vida")
	g._begin_fight()
	g.fighters[0].hp = 0
	await _wait(330)
	ok(main.menu.screen == "tower_end" and main.menu.paper.news.topic == "torre" and Torre.resume() == null and Torre.mark("voltia") == 2, "necrológica y fin de la subida")
	ok(Hemeroteca.list().size() == 1 and Grabacion.list().size() == 1 and "VER LA CAÍDA" in main.menu.items(), "la caída sí se guarda")
	await _wait(20)
	# La repetición lleva puestas las mejoras y acaba igual
	main.menu.index = main.menu.items().find("VER LA CAÍDA")
	await _tap(KEY_J)
	await _wait(80)
	ok(main.battle != null and main.battle.play != null and main.battle.game.tower.floor == 2 and main.battle.game.fighters[0].perks == {want: 1}, "repetición de la Torre")
	await _tap(KEY_ESCAPE)
	await _wait(80)
	ok(main.menu.screen == "tower_end" and main.menu.paper.visible, "y vuelta a la necrológica")
	main.menu.index = 0
	await _tap(KEY_J)
	await _wait(90)
	ok(main.menu.screen == "tower_map" and main.tower.floor_ == 1 and main.tower.perks.is_empty() and main.tower.who == "voltia", "otra subida")
	await _tap(KEY_J)
	await _wait(80)
	await _tap(KEY_ESCAPE)
	main.menu.index = 3
	await _tap(KEY_J)
	await _tap(KEY_J)
	ok(main.menu.screen == "tower_end" and main.menu.last_tape == null, "rendirse también sale en la prensa")
	main.queue_free()
	await _wait(3)


## Subidas de la máquina, para medir la dificultad. Uso: climb <semilla> <subidas> [quién]
func climb(seed_: int, runs: int, only := "") -> void:
	var ends: Array = []
	var why := {}
	var taken := {}
	var worst := 0
	var hurt := [0.0, 0.0]          # el peor combo recibido, en parte de la vida entera
	var t0 := Time.get_ticks_msec()
	for r in runs:
		seed(seed_ * 1000 + r)
		var who: String = only if only != "" else Menu.ROSTER[(seed_ * 3 + r) % Menu.ROSTER.size()]
		var t := Torre.start(who, 0)
		while t.floor_ < 60:
			var m := Match.new()
			m.tower = t.setup()
			m.setup(CharacterData.load_by_key(who), CharacterData.load_by_key(t.foe.key))
			if t.foe.kind == "boss": m.boss = true
			var a := CpuPlayer.new(m.fighters[0], 2, seed_ * 100 + r * 60 + t.floor_)
			var b := CpuPlayer.new(m.fighters[1], t.foe.level, seed_ * 777 + r * 60 + t.floor_)
			var n := 0
			while m.phase != Match.Phase.MATCH_END and n < 60 * 330:
				n += 1
				m.tick(a.read(), b.read())
				var mine := m.fighters[0]
				if t.floor_ <= 10: hurt[0] = maxf(hurt[0], float(mine.combo_damage) / mine.full_hp)
				else: hurt[1] = maxf(hurt[1], float(mine.combo_damage) / mine.full_hp)
				for f in m.fighters:
					worst = maxi(worst, f.combo_damage)
					if not is_finite(f.pos.x) or absf(f.pos.x) > Match.WALL or f.hp > f.data.hp: return ok(false, "estado imposible: %s %s %d/%d" % [f.data.key, f.pos, f.hp, f.data.hp])
				m.events.clear()
			if m.phase != Match.Phase.MATCH_END: return ok(false, "piso sin final: %s contra %s, %s" % [who, t.foe.key, m.tower])
			if m.match_winner != 0: break
			t.win(m)
			if t.left < 0.45 or t.offers.is_empty(): t.snack()
			else:
				var i := randi() % t.offers.size()
				taken[t.offers[i]] = taken.get(t.offers[i], 0) + 1
				t.take(i)
			if not t.visit.is_empty():
				var can := range(Rellano.options(t).size()).filter(func(q: int) -> bool: return Rellano.options(t)[q][2])
				Rellano.choose(t, can[randi() % can.size()])
				t.visit = {}
		ends.append([t.floor_, who.left(3), t.perks, t.foe.kind])
		why[t.foe.kind if t.foe.kind != "" else "normal"] = why.get(t.foe.kind if t.foe.kind != "" else "normal", 0) + 1
	var floors := ends.map(func(e: Array) -> int: return e[0])
	floors.sort()
	ok(floors[-1] < 60, "alguien sube sin fin")
	if "-v" in OS.get_cmdline_user_args():
		for e: Array in ends: print("RUN %s %d %s" % [e[1], e[0], ",".join(e[2].keys())])
	print("CLIMB mediana %d · %s · caen ante %s · peor combo %d · recibido %.0f%% hasta el 10, %.0f%% después · %.0f s" % [floors[floors.size() / 2], ends.map(func(e: Array) -> String: return "%s %d" % [e[1], e[0]]), why, worst, hurt[0] * 100, hurt[1] * 100, (Time.get_ticks_msec() - t0) / 1000.0])


## Modo exhibición: arranca solo, se va al tocar algo y no deja rastro.
func _show_flow() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(30)
	var before := [Trofeos.number("combates"), Grabacion.list().size(), Hemeroteca.list().size()]
	main.idle = main.BORED - 20
	await _tap(KEY_S)
	ok(main.idle < 10 and main.battle == null, "tocar algo pone el reloj a cero")
	main.menu.open("learn")
	main.idle = main.BORED
	await _wait(10)
	ok(main.battle == null and main.idle == 0, "solo cuenta en la portada")
	main.menu.open("title")
	Acceso.put("movimiento", 1)
	main.idle = main.BORED
	await _wait(60)
	ok(main.battle == null, "con el movimiento reducido no arranca")
	Acceso.put("movimiento", 0)
	main.idle = main.BORED
	await _wait(80)
	ok(main.battle != null and main.battle.mode == "demo" and not main.menu.visible and main.battle.cpus[0] != null and main.battle.cpus[1] != null and main.battle.game.need == 1, "empieza la exhibición")
	if main.battle == null: return
	ok(not Arcade.PRIZE in main.last_pair and main.last_pair[0] != main.last_pair[1], "sin destripar a El Proyeccionista")
	await _tap(KEY_G)
	await _wait(80)
	ok(main.battle == null and main.menu.screen == "title" and main.menu.visible, "cualquier tecla la quita")
	main.idle = main.BORED
	await _wait(80)
	main.battle.game._begin_fight()
	main.battle.game.fighters[1].hp = 0
	await _wait(330)
	ok(main.battle == null and main.menu.screen == "title" and Sfx.song == "title", "al acabar vuelve sola a la portada")
	ok(before == [Trofeos.number("combates"), Grabacion.list().size(), Hemeroteca.list().size()], "ni cuenta, ni se graba, ni sale en la prensa")
	await _tap(KEY_S)
	await _wait(3)
	main.menu.index = 1
	await _tap(KEY_J)
	await _wait(80)
	ok(main.menu.screen == "select" and main.mode == "cpu", "y luego se juega como siempre")
	main.queue_free()
	await _wait(3)
