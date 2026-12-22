extends Node
## Pruebas sin gráficos. Uso:
##   godot --headless --path . res://tests/tests.tscn -- rules|frames|flow|net [semilla]|lobby host/join|soak [semilla] [-v]

const F := 1 << 16
const B := 1 << 17
var fails := 0
var checks := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var what: String = args[0] if args.size() > 0 else "rules"
	match what:
		"rules": rules()
		"soak": soak(int(args[1]) if args.size() > 1 else 1)
		"frames": frames()
		"flow": await flow()
		"net": net(int(args[1]) if args.size() > 1 else 1)
		"lobby": await lobby(args[1])
	print("%s: %d comprobaciones, %d fallos" % [what, checks, fails])
	get_tree().quit(1 if fails else 0)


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
	for who: String in ["aurelio", "morvane"]:
		# Cada normal y especial sale con su entrada.
		for t: Array in [
			[[[Controls.L, 0, 1]], "5L"], [[[D | Controls.L, 0, 1]], "2L"], [[[Controls.M, 0, 1]], "5M"],
			[[[D | Controls.H, 0, 1]], "2H"], [[[F | Controls.H, 0, 1]], "6H"], [[[Controls.H, 0, 1]], "5H"],
			[[[D, 0, 3], [D | F, 0, 3], [F, 0, 2], [F | Controls.L, 0, 1]], "236L"],
			[[[F, 0, 3], [D, 0, 3], [D | F, 0, 2], [D | F | Controls.H, 0, 1]], "623H"],
			[[[D, 0, 3], [D | B, 0, 3], [B, 0, 2], [B | Controls.M, 0, 1]], "214M"],
			[[[F, 0, 12], [D, 0, 3], [D | F, 0, 3], [F, 0, 2], [F | Controls.M, 0, 1]], "236M"],
			[[[Controls.S, 0, 1]], "236M"], [[[F | Controls.S, 0, 1]], "623M"], [[[B | Controls.S, 0, 1]], "214M"],
			[[[Controls.THROW, 0, 1]], "throw"], [[[Controls.L | Controls.M, 0, 1]], "throw"],
			[[[Controls.L, 0, 1], [Controls.L | Controls.M, 0, 2]], "throw"]]:
			var m := new_match(who, "morvane", 700)
			play(m, t[0])
			play(m, [[0, 0, 1]])
			var mv := m.fighters[0].move
			ok(mv != null and mv.id == t[1], "%s: entrada de %s dio %s" % [who, t[1], mv.id if mv else "nada"])
		# Super con y sin medidor
		var ms := new_match(who, "aurelio", 200)
		play(ms, [[D | Controls.S, 0, 2]])
		ok(ms.fighters[0].move.id != "super", who + ": super sin medidor")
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
		ok(fa.air_jumps == 0, who + ": doble salto")
		play(ma, [[0, 0, 4], [F, 0, 2], [0, 0, 2], [F, 0, 2]])
		ok(fa.state == Fighter.St.AIRDASH, who + ": airdash con 66")
		play(ma, [[0, 0, 24], [F, 0, 2], [0, 0, 2], [F, 0, 2]])
		ok(fa.state != Fighter.St.AIRDASH, who + ": solo un airdash por salto")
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
	for who: String in ["aurelio", "morvane"]:
		var mc := new_match(who, "aurelio", 110)
		top[0] = 0
		var see := func() -> void: top[0] = maxi(top[0], mc.fighters[1].combo_hits)
		play(mc, [[Controls.L, 0, 2], [0, 0, 8], [Controls.M, 0, 2], [0, 0, 14], [Controls.H, 0, 2], [0, 0, 20], [Controls.S, 0, 2], [0, 0, 60]], see)
		ok(top[0] >= 4, "%s: gatling de 4 golpes, salieron %d" % [who, top[0]])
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


func frames() -> void:
	# Ventaja real medida jugando, al bloquear y al golpear en suelo.
	for who: String in ["aurelio", "morvane"]:
		print("\n", who, "  mov   inicio activo recup | bloqueo  golpe  daño")
		for id: String in CharacterData.load_by_key(who).moves:
			var mv: Move = CharacterData.load_by_key(who).moves[id]
			if id.begins_with("j") or mv.kind == "throw" or mv.kind == "super":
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
			ok(dmg > 0, who + " " + id + " no conecta de cerca")


func _key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)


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
	await _tap(KEY_S)
	await _tap(KEY_S)
	ok(main.menu.index == 2, "el menú baja con S")
	await _tap(KEY_J)
	await _wait(70)
	ok(main.menu.screen == "select", "entrenamiento lleva a la selección")
	await _tap(KEY_J)
	ok(main.menu.locked[0] and not main.menu.locked[1], "J1 confirma primero")
	await _tap(KEY_ENTER)
	await _wait(80)
	ok(main.battle != null and not main.menu.visible, "empieza el combate")
	if main.battle == null:
		return
	var me: Fighter = main.battle.game.fighters[0]
	var x := me.pos.x
	_key(KEY_D, true)
	await _wait(12)
	ok(me.pos.x > x + 20, "camina con D")
	_key(KEY_D, false)
	await _wait(12)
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
	ok(main.battle.dummy == 1, "F2 cambia el rival")
	await _tap(KEY_ESCAPE)
	ok(main.battle.paused and main.menu.screen == "pause", "Esc pausa")
	var t: int = main.battle.game.tick_no
	await _wait(10)
	ok(main.battle.game.tick_no == t, "la pausa detiene la partida")
	await _tap(KEY_ESCAPE)
	ok(not main.battle.paused, "Esc reanuda")
	# Fin de partida y revancha
	main.battle.game.phase = Match.Phase.MATCH_END
	main._on_finished(0)
	ok(main.menu.screen == "result", "pantalla de resultado")
	var old: Battle = main.battle
	await _tap(KEY_J)
	await _wait(80)
	ok(main.battle != null and main.battle != old and not main.menu.visible, "revancha")
	await _tap(KEY_ESCAPE)
	await _tap(KEY_W)
	await _tap(KEY_J)
	await _wait(80)
	ok(main.menu.screen == "title" and main.battle == null, "vuelta al menú")
	main.queue_free()
	await _wait(3)


func soak(seed_: int) -> void:
	# CPU contra CPU: busca bloqueos, valores imposibles y combos infinitos.
	var max_combo := 0
	var max_dmg := 0
	var won := {"aurelio": 0, "morvane": 0}
	var used := {}
	var secs := 0.0
	var rounds := 0
	var dealt := {}
	var route := [[], []]
	var best: Array = []
	for n in 14:
		var pair: Array = [["aurelio", "morvane"], ["morvane", "aurelio"]][n % 2]
		var m := Match.new()
		m.setup(CharacterData.load_by_key(pair[0]), CharacterData.load_by_key(pair[1]))
		var c1 := CpuPlayer.new(m.fighters[0], 1 + n % 2, seed_ * 100 + n)
		var c2 := CpuPlayer.new(m.fighters[1], 1 + n % 2, seed_ * 777 + n)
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
					var k: String = by.data.key.left(1) + ":" + (by.move.id if by.move else "otros")
					dealt[k] = dealt.get(k, 0) + e.damage
					if m.fighters[e.fighter].combo_hits <= 1: route[e.fighter] = []
					route[e.fighter].append(k)
					if route[e.fighter].size() > best.size(): best = route[e.fighter].duplicate()
		ok(m.phase == Match.Phase.MATCH_END, "la partida %d no termina" % n)
		secs += guard / 60.0
		rounds += m.round_no
		if m.match_winner >= 0:
			won[pair[m.match_winner]] += 1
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
		var games: Array = []
		var rolls: Array = []
		var cpus: Array = []
		for i in 2:
			var m := Match.new()
			m.setup(CharacterData.load_by_key("aurelio"), CharacterData.load_by_key("morvane"))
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
		clean.setup(CharacterData.load_by_key("aurelio"), CharacterData.load_by_key("morvane"))
		var want: Array = []
		var same := true
		var checked := 0
		for f in n:
			for r: Rollback in rolls:
				if r.bad < 0 and r.states.has(f) and f <= r.theirs.size():
					checked += 1
					same = same and StateIO.checksum(r.states[f]) == StateIO.checksum(StateIO.save(clean))
			clean.tick(a.mine[f], b.mine[f])
			for e in clean.take_events():
				if e.type in Rollback.CRITICAL: want.append(e.type)
		ok(same and checked > 10, "lag %d: difiere de la partida limpia (%d estados)" % [lag, checked])
		ok(a.mine.slice(0, n) == b.theirs.slice(0, n) and b.mine.slice(0, n) == a.theirs.slice(0, n), "lag %d: entradas distintas" % lag)
		for i in 2:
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
