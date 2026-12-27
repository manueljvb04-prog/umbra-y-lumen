extends Node
## Capturas para revisar el arte sin jugar. Uso:
##   godot --path . res://tests/capture.tscn -- <qué> <carpeta de salida>
## qué: sheet:aurelio | sheet:morvane | menus | fight | supers | demo | perf

const F := 1 << 16
const B := 1 << 17
var out := ""
var place := "sala"


func _ready() -> void:
	# Sin robar el foco ni taparle la pantalla a nadie
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_position(Vector2i(-4000, 200))
	Prefs.enabled = false
	var a := OS.get_cmdline_user_args()
	out = a[1]
	Prefs.write("acceso", "avisado", true)
	await get_tree().process_frame
	var what: String = a[0]
	if what.begins_with("sheet:"):
		await sheet(what.get_slice(":", 1))
	else:
		await call(what)
	# Fuera las portadas y repeticiones de mentira
	for dir: String in [Grabacion.folder(), Hemeroteca.folder()]:
		if dir.begins_with("user://") or not DirAccess.dir_exists_absolute(dir): continue
		for f in DirAccess.get_files_at(dir): DirAccess.remove_absolute(dir.path_join(f))
		DirAccess.remove_absolute(dir)
	get_tree().quit()


func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out.path_join(n + ".jpg"), 0.9)


class Sheet extends Node2D:
	var who := ""
	var names: Array = []
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1280, 720), Color("e6e1d3"))
		var cd := CharacterData.load_by_key(who)
		var p := Puppet.new(self, cd, 0)
		for i in names.size():
			var cell := Vector2(110 + (i % 6) * 208, 225 + (i / 6) * 238)
			var n: Array = names[i]
			var v := FighterView.new()
			v.from_pose = cd.anims.idle.keys[0][1]
			var pose := v.sample(cd.anims[n[0]], n[1])
			v.free()
			draw_line(cell + Vector2(-100, 0), cell + Vector2(100, 0), Color(0, 0, 0, 0.4), 1.0)
			p.draw(pose, p.body_xform(pose, cell, 1, 0.62), 0)
			for id: String in cd.moves:
				var m: Move = cd.moves[id]
				if m.anim == n[0] and m.startup == int(n[1]) and not m.hits.is_empty():
					for r: Rect2 in m.hits[0].boxes:
						draw_rect(Rect2(cell + r.position * 0.62, r.size * 0.62), Color(1, 0, 0, 0.7), false, 1.5)
			Ink.text(self, cell + Vector2(-96, 14), "%s @%d" % n, 13, Color.BLACK, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())


func sheet(who: String) -> void:
	var cd := CharacterData.load_by_key(who)
	var list: Array = [["idle", 10], ["walk_f", 8], ["run", 6], ["crouch", 10], ["prejump", 3], ["jump_up", 14], ["jump_fall", 20], ["airdash_f", 6], ["backdash", 5], ["land", 1],
		["block_stand", 2], ["block_crouch", 2], ["hurt", 2], ["hurt_low", 2], ["air_hurt", 3], ["down", 8], ["win", 14], ["intro", 5]]
	for id: String in ["5L", "2L", "5M", "2M", "5H", "2H", "6H", "jL", "jM", "jH"]:
		list.append([id, int(cd.moves[id].startup * 0.5)])
		list.append([id, cd.moves[id].startup])
	for id: String in ["236", "j236", "623", "214L", "214M", "214H", "throw", "super"]:
		var m: Move = cd.moves.get(id, cd.moves.get(id + "M"))
		list.append([id, m.startup])
	list.append(["super", 40])
	var s := Sheet.new()
	s.who = who
	add_child(s)
	var page := 0
	while page * 18 < list.size():
		s.names = list.slice(page * 18, page * 18 + 18)
		s.queue_redraw()
		await get_tree().process_frame
		await snap("sheet_%s_%d" % [who, page])
		page += 1


func menus() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	for i in 60: await get_tree().process_frame
	await snap("menu_title")
	m.menu.net_locals = ["192.168.1.34  (Ethernet)", "100.101.7.20  (Tailscale)"] as Array[String]
	for s: String in ["online", "hosting", "joining", "notice"]:
		m.menu.net_text = {"hosting": "Esperando al rival", "notice": "Se ha perdido la conexión con el rival"}.get(s, "")
		m.menu.net_good = s != "notice"
		m.menu.net_address = "203.0.113.25"
		m.menu.typed = "203.0.113.25"
		m.menu.open(s)
		for i in 4: await get_tree().process_frame
		await snap("menu_" + s)
	for k in 3:
		m.menu.picks = [8, 7]
		m.menu.open("stage")
		m.menu.index = [9, 0, 10][k]
		for i in 40: await get_tree().process_frame
		await snap("menu_stage_%d" % k)
	for s: String in ["select", "moves", "controls", "settings", "remap"]:
		m.menu.open(s)
		if s == "moves": m.menu.list_who = 8
		for i in 4: await get_tree().process_frame
		await snap("menu_" + s)


func _battle(a: String, b: String, mode := "versus", gap := 300.0) -> Battle:
	var m: Node = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	m.last_pair = [a, b]
	m.mode = mode
	m.iris.r = 850.0
	m.place = place
	m.start_battle()
	var bt: Battle = m.battle
	bt.set_physics_process(false)
	bt.forced = [0, 0] if mode != "demo" else [-1, -1]
	bt.game._begin_fight()
	bt.game.take_events()
	bt.hud.card = {}
	bt.game.fighters[0].pos.x = -gap / 2
	bt.game.fighters[1].pos.x = gap / 2
	bt._camera(true)
	return bt


func _run(b: Battle, p1: int, p2: int, n: int) -> void:
	for k in 2:
		var f := b.game.fighters[k]
		var rel := p1 if k == 0 else p2
		var bits := rel & 0xFFFF
		if rel & F: bits |= Controls.RIGHT if f.facing > 0 else Controls.LEFT
		if rel & B: bits |= Controls.LEFT if f.facing > 0 else Controls.RIGHT
		b.forced[k] = bits
	for i in n: b.advance()


func _shot(b: Battle, n: String) -> void:
	await get_tree().process_frame
	await snap(n)


func fight() -> void:
	var b := _battle("aurelio", "morvane", "versus", 340)
	_run(b, 0, 0, 30)
	await _shot(b, "fight_0_idle")
	b.game.fighters[0].start_move("236M")
	_run(b, 0, 0, 16)
	await _shot(b, "fight_1_sun")
	_run(b, 0, 0, 60)
	b.game.fighters[0].pos.x = b.game.fighters[1].pos.x - 160
	_run(b, Controls.H, 0, 2)
	_run(b, 0, 0, 11)
	await _shot(b, "fight_2_5H")
	_run(b, 0, 0, 60)
	b.game.fighters[0].pos.x = b.game.fighters[1].pos.x - 230
	_run(b, 0, Controls.H, 2)
	_run(b, 0, 0, 15)
	await _shot(b, "fight_3_m5H")
	_run(b, 0, 0, 60)
	b.game.fighters[0].pos.x = b.game.fighters[1].pos.x - 420
	b.game.fighters[1].start_move("236M")
	_run(b, 0, 0, 24)
	await _shot(b, "fight_4_wave")
	_run(b, 0, 0, 70)
	b.game.fighters[0].pos.x = b.game.fighters[1].pos.x - 130
	_run(b, Controls.DOWN | Controls.H, 0, 2)
	_run(b, 0, 0, 14)
	_run(b, Controls.UP | F, 0, 10)
	await _shot(b, "fight_5_launch")
	_run(b, F, 0, 10)
	_run(b, Controls.M, 0, 2)
	_run(b, 0, 0, 9)
	await _shot(b, "fight_6_air")
	b.fx.show_boxes = true
	b.hud.show_card("RONDA 1", "Sir Aurelio  contra  Lord Morvane", 92)
	_run(b, 0, 0, 20)
	await _shot(b, "fight_7_card")


func supers() -> void:
	var b := _battle("aurelio", "morvane", "versus", 300)
	for f in b.game.fighters: f.meter = 100
	b.game.fighters[0].start_move("super")
	_run(b, 0, 0, 24)
	await _shot(b, "super_0_flash")
	_run(b, 0, 0, 40)
	await _shot(b, "super_1_beam")
	_run(b, 0, 0, 150)
	b.game.fighters[0].pos.x = b.game.fighters[1].pos.x - 300
	b.game.fighters[1].start_move("super")
	_run(b, 0, 0, 72)
	await _shot(b, "super_2_rush")
	_run(b, 0, 0, 26)
	await _shot(b, "super_3_maw")
	_run(b, 0, 0, 12)
	await _shot(b, "super_4_maw")


func demo() -> void:
	# Partida CPU contra CPU a cámara rápida: busca errores de dibujo en vivo.
	var b := _battle("osario", "toki", "demo", 420)
	var n := 0
	var t0 := Time.get_ticks_usec()
	for i in 2400:
		b.advance()
		if i % 6 == 0:
			await get_tree().process_frame
		if i % 300 == 299:
			await snap("demo_%d" % n)
			n += 1
		if b.over:
			break
	print("demo: %.2f ms por frame dibujado (con 6 ticks de lógica)" % ((Time.get_ticks_usec() - t0) / 1000.0 / 400.0))


func perf() -> void:
	# Coste real por frame: un tick y un dibujado, sin sincronización vertical.
	if OS.get_cmdline_user_args().size() > 2: place = OS.get_cmdline_user_args()[2]
	var b := _battle("osario", "toki", "demo", 420)
	var logic := 0
	var worst := 0
	var slow: Array = []
	var t0 := Time.get_ticks_usec()
	for i in 900:
		var f0 := Time.get_ticks_usec()
		b.advance()
		logic += Time.get_ticks_usec() - f0
		await get_tree().process_frame
		if i > 60: worst = maxi(worst, Time.get_ticks_usec() - f0)
		var dt := Time.get_ticks_usec() - f0
		if i > 60 and dt > 10000: slow.append("%d:%.1fms%s" % [i, dt / 1000.0, " (" + b.game.fighters[0].move.id + ")" if b.game.fighters[0].move else ""])
	print("frames de más de 10 ms: %d de 840  %s" % [slow.size(), slow])
	print("perf: %.2f ms por frame (lógica %.2f), peor %.2f ms; el límite a 60 fps son 16.67" % [(Time.get_ticks_usec() - t0) / 900000.0, logic / 900000.0, worst / 1000.0])


func fisher() -> void:
	# Salitre y las novedades, en combate.
	var b := _battle("salitre", "aurelio", "versus", 360)
	var me := b.game.fighters[0]
	var o := b.game.fighters[1]
	me.start_move("236M")
	_run(b, 0, 0, 24)
	await _shot(b, "fish_0_net")
	_run(b, 0, 0, 34)
	await _shot(b, "fish_1_trap")
	_run(b, 0, 0, 120)
	o.pos.x = me.pos.x + 560
	me.start_move("214M")
	_run(b, 0, 0, 30)
	await _shot(b, "fish_2_hook")
	_run(b, 0, 0, 90)
	o.pos.x = me.pos.x + 110
	me.start_move("63214M")
	_run(b, 0, 0, 40)
	await _shot(b, "fish_3_spin")
	_run(b, 0, 0, 150)
	o.pos.x = me.pos.x + 130
	me.meter = 100
	me.start_move("super")
	_run(b, 0, 0, 90)
	await _shot(b, "fish_4_super")
	_run(b, 0, 0, 11)
	await _shot(b, "fish_5_super")
	_run(b, 0, 0, 150)
	o.pos.x = me.pos.x + 300
	me.start_move("5M")
	_run(b, 0, 0, 12)
	await _shot(b, "fish_6_whip")
	_run(b, 0, 0, 60)
	o.pos.x = me.pos.x + 180
	o.start_move("U")
	_run(b, 0, 0, 1)
	me.start_move("5L")
	_run(b, 0, 0, 9)
	await _shot(b, "fish_7_parry")
	b.queue_free()
	var m := _battle("morvane", "salitre", "versus", 260)
	m.game.fighters[0].start_move("U")
	_run(m, 0, 0, 50)
	m.game.fighters[0].start_move("3H")
	_run(m, 0, 0, 17)
	await _shot(m, "fish_8_3H")
	_run(m, 0, 0, 100)
	_run(m, Controls.DOWN, 0, 2)
	_run(m, Controls.UP, 0, 6)
	_run(m, 0, 0, 14)
	await _shot(m, "fish_9_sj")


func training() -> void:
	var b := _battle("aurelio", "morvane", "training", 130)
	b.forced = [0, -1]
	var main: Node = b.get_parent()
	for q: Array in [[Controls.L, 3], [0, 7], [Controls.M, 3], [0, 12], [Controls.H, 3], [0, 34]]:
		b.forced[0] = q[0]
		for i in q[1]: b.advance()
	await _shot(b, "train_0_hit")
	b.training.opts.boxes = 1
	b.training.opts.guard = 1
	b.training.tape_mode = Training.Tape.RECORD
	b.forced = [Controls.H, 0]
	for i in 17: b.advance()
	await _shot(b, "train_1_boxes")
	b.training.tape_mode = Training.Tape.OFF
	main.menu.training = b.training
	main.menu.open("train")
	for i in 4: await get_tree().process_frame
	await snap("train_2_menu")


func volt() -> void:
	var b := _battle("voltia", "aurelio", "versus", 420)
	var me := b.game.fighters[0]
	var o := b.game.fighters[1]
	_run(b, 0, 0, 30)
	await _shot(b, "volt_0_idle")
	_run(b, F, 0, 2)
	_run(b, 0, 0, 2)
	_run(b, F, 0, 11)
	await _shot(b, "volt_1_run")
	_run(b, 0, 0, 40)
	me.pos.x = -100
	o.pos.x = 70
	_run(b, Controls.H, 0, 2)
	_run(b, 0, 0, 10)
	await _shot(b, "volt_2_5H")
	_run(b, 0, 0, 60)
	me.pos.x = o.pos.x - 330
	me.start_move("236M")
	_run(b, 0, 0, 17)
	await _shot(b, "volt_3_236")
	_run(b, 0, 0, 3)
	await _shot(b, "volt_4_zap")
	_run(b, 0, 0, 80)
	me.pos.x = o.pos.x - 150
	me.meter = 100
	me.start_move("super")
	_run(b, 0, 0, 84)
	await _shot(b, "volt_5_storm")
	for i in 130:
		_run(b, 0, 0, 1)
		if b.game.projectiles.size() and b.game.projectiles[0].hits_left <= 1: break
	_run(b, 0, 0, 4)
	await _shot(b, "volt_6_bolt")
	_run(b, 0, 0, 150)
	me.pos = Vector2(o.pos.x - 220, -190)
	me.set_state(Fighter.St.AIR)
	me.start_move("j236")
	_run(b, 0, 0, 15)
	await _shot(b, "volt_7_dive")


func bones() -> void:
	# El retrato y el cuerpo muestran los huesos en los mismos frames, para los cuatro.
	for who: String in Menu.ROSTER:
		var b := _battle("voltia", who, "versus", 130)
		b.game.fighters[0].start_move("5H")
		var wrong := 0
		var seen := 0
		var shot := false
		for i in 50:
			_run(b, 0, 0, 1)
			seen += int(b.hud.portraits[1].xray)
			wrong += int(b.hud.portraits[1].xray != b.views[1].xray() or b.hud.portraits[0].xray)
			if b.hud.portraits[1].xray and i > 14 and not shot:
				shot = true
				await _shot(b, "bones_" + who)
		print("huesos %s: %d frames en el retrato, %d descuadrados" % [who, seen, wrong])
		b.get_parent().queue_free()
		await get_tree().process_frame


func puddle() -> void:
	var b := _battle("salitre", "voltia", "versus", 380)
	var me := b.game.fighters[0]
	_run(b, Controls.U, 0, 2)
	_run(b, 0, 0, 19)
	await _shot(b, "pud_0_throw")
	_run(b, 0, 0, 40)
	b.game.fighters[1].pos.x = me.puddle_x + 25
	_run(b, 0, F, 8)
	await _shot(b, "pud_1_wet")
	_run(b, Controls.U, 0, 2)
	_run(b, 0, 0, 3)
	await _shot(b, "pud_2_dive")
	_run(b, 0, 0, 20)
	await _shot(b, "pud_3_geyser")
	_run(b, 0, 0, 14)
	await _shot(b, "pud_4_after")


func stone() -> void:
	var b := _battle("toki", "aurelio", "versus", 420)
	var me := b.game.fighters[0]
	var o := b.game.fighters[1]
	me.plates = 3
	_run(b, 0, 0, 30)
	await _shot(b, "toki_0_plates")
	o.pos.x = me.pos.x + 270
	_run(b, Controls.H, 0, 51)
	await _shot(b, "toki_1_charge")
	_run(b, 0, 0, 9)
	await _shot(b, "toki_2_5H")
	_run(b, 0, 0, 120)
	me.pos.x = -300
	o.pos.x = 220
	me.start_move("2M++")
	_run(b, 0, 0, 32)
	await _shot(b, "toki_3_quake")
	_run(b, 0, 0, 120)
	o.pos.x = me.pos.x + 520
	me.start_move("236L++")
	_run(b, 0, 0, 44)
	await _shot(b, "toki_4_boulder")
	_run(b, 0, 0, 160)
	o.pos.x = me.pos.x + 420
	me.start_move("623H+")
	_run(b, 0, 0, 27)
	await _shot(b, "toki_5_pillar")
	_run(b, 0, 0, 160)
	o.pos.x = me.pos.x + 240
	me.meter = 100
	me.start_move("super")
	_run(b, 0, 0, 98)
	await _shot(b, "toki_6_fall")
	_run(b, 0, 0, 12)
	await _shot(b, "toki_7_crush")
	b.queue_free()
	b = _battle("voltia", "toki", "versus", 130)
	b.game.fighters[1].plates = 0
	b.game.fighters[0].start_move("5H")
	_run(b, 0, 0, 13)
	await _shot(b, "toki_8_zap")


func dead() -> void:
	var b := _battle("osario", "aurelio", "versus", 460)
	var me := b.game.fighters[0]
	var o := b.game.fighters[1]
	_run(b, F, 0, 34)
	await _shot(b, "osa_0_walk")
	me.pos.x = -230
	o.pos.x = 230
	me.start_move("236M")
	_run(b, 0, 0, 60)
	await _shot(b, "osa_1_soul")
	_run(b, Controls.U, 0, 2)
	_run(b, 0, 0, 13)
	await _shot(b, "osa_2_order")
	_run(b, 0, 0, 130)
	me.pos.x = -100
	o.pos.x = 60
	me.start_move("3H")
	_run(b, 0, 0, 17)
	await _shot(b, "osa_3_sweep")
	while o.state != Fighter.St.DOWN: _run(b, 0, 0, 1)
	me.start_move("214H")
	_run(b, 0, B, 40)
	await _shot(b, "osa_4_rise")
	while o.state != Fighter.St.BLOCK: _run(b, 0, B, 1)
	_run(b, 0, B, 8)
	me.start_move("6H")
	_run(b, 0, B, 20)
	await _shot(b, "osa_5_hold")
	_run(b, 0, 0, 120)
	o.pos.x = me.pos.x + 210
	me.start_move("214L")
	_run(b, 0, 0, 36)
	_run(b, Controls.U, 0, 2)
	_run(b, 0, 0, 16)
	await _shot(b, "osa_6_leap")
	_run(b, 0, 0, 120)
	me.pos.x = -300
	o.pos.x = 260
	me.meter = 100
	me.start_move("super")
	_run(b, 0, 0, 105)
	await _shot(b, "osa_7_parade")
	b.queue_free()
	b = _battle("voltia", "osario", "versus", 900)
	_run(b, F, 0, 2)
	_run(b, 0, 0, 2)
	_run(b, F, 0, 14)
	await _shot(b, "osa_8_run")


## Los escenarios: centro, esquina y supersalto.
func stages() -> void:
	var who := Menu.ROSTER
	for i in Stage.NAMES.size() - 1:
		place = Stage.NAMES.keys()[i]
		var b := _battle(who[i], who[(i + 2) % who.size()], "versus", 420)
		_run(b, 0, 0, 80)
		await _shot(b, "st_%d_a" % i)
		b.game.fighters[0].pos.x = 640
		b.game.fighters[1].pos.x = 900
		b._camera(true)
		_run(b, 0, 0, 40)
		await _shot(b, "st_%d_b" % i)
		b.game.fighters[0].pos = Vector2(-300, 0)
		b.game.fighters[1].pos = Vector2(100, 0)
		b._camera(true)
		_run(b, Controls.DOWN, 0, 3)
		_run(b, Controls.UP, 0, 3)
		_run(b, 0, 0, 24)
		await _shot(b, "st_%d_c" % i)
		b.get_parent().queue_free()
		await get_tree().process_frame


## Coste de dibujar cada escenario con un combate de la CPU delante.
func stageperf() -> void:
	for id: String in Stage.NAMES:
		place = id
		var b := _battle("osario", "voltia", "demo", 420)
		for i in 30:
			b.advance()
			await get_tree().process_frame
		var slow := 0
		var worst := 0
		var t0 := Time.get_ticks_usec()
		for i in 360:
			var f0 := Time.get_ticks_usec()
			b.advance()
			await get_tree().process_frame
			var dt := Time.get_ticks_usec() - f0
			worst = maxi(worst, dt)
			slow += int(dt > 16667)
		print("%-11s %.2f ms por frame, peor %.1f, frames perdidos %d de 360" % [id, (Time.get_ticks_usec() - t0) / 360000.0, worst / 1000.0, slow])
		b.get_parent().queue_free()
		await get_tree().process_frame


## Presentaciones completas, frase de victoria y gestos.
func shows() -> void:
	var who := Menu.ROSTER
	for i in 5:
		var pair := [who[i * 2], who[(i * 2 + 1) % who.size()]]
		var m: Node = load("res://scenes/main.tscn").instantiate()
		add_child(m)
		m.last_pair = pair
		m.mode = "versus"
		m.place = Stage.NAMES.keys()[i * 2]
		m.fresh = true
		m.iris.r = 850.0
		m.start_battle()
		var b: Battle = m.battle
		b.set_physics_process(false)
		b.forced = [0, 0]
		for at: int in [24, 40, 72, 118, 136, 168, 262, 392]:
			while b.game.phase_frame < at: b.advance()
			await _shot(b, "show_%d_%03d" % [i, at])
		b.forced = [Controls.L, 0]
		b.advance()
		b.forced = [0, 0]
		for k in 30: b.advance()
		await _shot(b, "show_%d_skip" % i)
		while b.game.phase != Match.Phase.FIGHT: b.advance()
		b.game.fighters[1].hp = 1
		b.game.wins = [1, 1]
		b.game.fighters[1].pos.x = b.game.fighters[0].pos.x + 110
		b.game.fighters[0].start_move("5L")
		for k in 120: b.advance()
		await _shot(b, "show_%d_win" % i)
		for k in 120: b.advance()
		for k in 6: await get_tree().process_frame
		await _shot(b, "show_%d_quote" % i)
		m.queue_free()
		await get_tree().process_frame


## Burla, espera, victoria y poca vida de los seis.
func gestures() -> void:
	for id: String in ["taunt", "fidget", "win", "tired"]:
		for i in 5:
			var b := _battle(Menu.ROSTER[i * 2], Menu.ROSTER[(i * 2 + 1) % Menu.ROSTER.size()], "versus", 400)
			for f in b.game.fighters:
				match id:
					"taunt": f.start_move("taunt")
					"fidget": f.frame = 368
					"win": f.set_state(Fighter.St.WIN)
					"tired": f.hp = 100
			_run(b, 0, 0, {"taunt": 24, "fidget": 34, "win": 40, "tired": 18}[id])
			await _shot(b, "ges_%s_%d" % [id, i])
			b.get_parent().queue_free()
			await get_tree().process_frame


func fire() -> void:
	place = "circo"
	var b := _battle("flambe", "aurelio", "versus", 420)
	var me := b.game.fighters[0]
	var o := b.game.fighters[1]
	_run(b, 0, 0, 30)
	await _shot(b, "fla_0_idle")
	_run(b, Controls.U, 0, 2)
	_run(b, 0, 0, 22)
	await _shot(b, "fla_1_swing")
	_run(b, Controls.H, 0, 2)
	_run(b, 0, 0, 11)
	await _shot(b, "fla_2_jH")
	_run(b, 0, 0, 90)
	me.pos.x = -160
	o.pos.x = 60
	me.start_move("236M")
	_run(b, 0, 0, 27)
	await _shot(b, "fla_3_flame")
	_run(b, 0, 0, 40)
	await _shot(b, "fla_4_burn")
	_run(b, 0, 0, 60)
	me.pos.x = -330
	o.pos.x = 260
	me.start_move("214M")
	_run(b, 0, 0, 44)
	await _shot(b, "fla_5_hoop")
	_run(b, Controls.UP | F, 0, 5)
	_run(b, F, 0, 5)
	_run(b, Controls.DASH | F, 0, 2)
	for k in 30:
		_run(b, F, 0, 1)
		if me.move and me.move.id == "jT": break
	_run(b, 0, 0, 5)
	await _shot(b, "fla_6_torpedo")
	_run(b, 0, 0, 130)
	me.pos.x = -300
	o.pos.x = -60
	me.meter = 100
	me.start_move("super")
	_run(b, 0, 0, 60)
	await _shot(b, "fla_7_super")
	while b.game.projectiles.is_empty(): _run(b, 0, 0, 1)
	_run(b, 0, 0, 14)
	await _shot(b, "fla_8_boom")


## Menú de pausa con el cambio de escenario al vuelo.
func pause() -> void:
	place = "ladera"
	var b := _battle("toki", "flambe", "versus", 420)
	_run(b, 0, 0, 20)
	var m: Node = b.get_parent()
	m.menu.here = "ladera"
	m.menu.open("pause")
	m.menu.index = 3
	for i in 4: await get_tree().process_frame
	await snap("pause_0")
	m.menu.input(Controls.RIGHT, 0, false, false)
	for i in 4: await get_tree().process_frame
	await snap("pause_1")


func dojo() -> void:
	place = "dojo"
	var b := _battle("kaze", "aurelio", "versus", 420)
	var me := b.game.fighters[0]
	var o := b.game.fighters[1]
	_run(b, 0, 0, 40)
	await _shot(b, "kaz_0_idle")
	o.pos.x = me.pos.x + 200
	me.start_move("5H")
	_run(b, 0, 0, 16)
	await _shot(b, "kaz_1_kime")
	_run(b, 0, 0, 110)
	o.pos.x = me.pos.x + 176
	me.start_move("5M")
	_run(b, 0, 0, 11)
	await _shot(b, "kaz_2_5M")
	_run(b, 0, 0, 80)
	o.pos.x = me.pos.x + 150
	o.start_move("5H")
	_run(b, 0, 0, o.move.startup - 5)
	_run(b, Controls.U, 0, 2)
	_run(b, 0, 0, 7)
	await _shot(b, "kaz_3_dodge")
	_run(b, 0, 0, 90)
	o.pos.x = me.pos.x + 330
	me.start_move("236M")
	_run(b, 0, 0, 20)
	await _shot(b, "kaz_4_zuki")
	_run(b, 0, 0, 110)
	o.pos.x = me.pos.x + 300
	me.meter = 100
	me.start_move("super")
	_run(b, 0, 0, 54)
	await _shot(b, "kaz_5_super")


func phoenix() -> void:
	place = "circo"
	var b := _battle("flambe", "aurelio", "versus", 620)
	var me := b.game.fighters[0]
	me.start_move("214L")
	_run(b, 0, 0, 40)
	me.start_move("236M")
	_run(b, 0, 0, 21)
	await _shot(b, "fen_0_cross")
	_run(b, 0, 0, 9)
	await _shot(b, "fen_1_bird")
	while b.game.fighters[1].combo_hits == 0: _run(b, 0, 0, 1)
	_run(b, 0, 0, 4)
	await _shot(b, "fen_2_hit")
	_run(b, 0, 0, 160)
	b.game.fighters[1].pos.x = me.pos.x + 430
	me.start_move("214L")
	_run(b, 0, 0, 40)
	me.pos = Vector2(b.game.projectiles[0].pos.x - 110, -260)
	me.set_state(Fighter.St.AIR)
	me.start_move("j236")
	while me.state == Fighter.St.ATTACK: _run(b, 0, 0, 1)
	_run(b, 0, 0, 7)
	await _shot(b, "fen_3_blast")


func theatre() -> void:
	place = "teatro"
	var b := _battle("filomena", "aurelio", "versus", 420)
	var me := b.game.fighters[0]
	var o := b.game.fighters[1]
	_run(b, 0, 0, 40)
	await _shot(b, "fil_0_idle")
	me.start_move("214M")
	_run(b, 0, 0, 24)
	await _shot(b, "fil_1_leap")
	_run(b, 0, 0, 70)
	me.doll.pos.x = o.pos.x + 190
	me.start_move("236M")
	_run(b, 0, 0, 16)
	await _shot(b, "fil_2_wire")
	_run(b, 0, 0, 90)
	me.doll.pos.x = o.pos.x + 90
	_run(b, 0, 0, 5)
	me.doll.start("L")
	me.start_move("5M")
	_run(b, 0, 0, 12)
	await _shot(b, "fil_3_both")
	_run(b, 0, 0, 90)
	o.pos.x = me.pos.x + 330
	me.doll.pos.x = o.pos.x + 170
	me.start_move("236H")
	_run(b, 0, 0, 44)
	await _shot(b, "fil_4_tangle")
	_run(b, 0, 0, 120)
	me.doll.hp = 10
	o.pos.x = me.pos.x + 420
	me.doll.pos.x = o.pos.x - 110
	o.start_move("5H")
	_run(b, 0, 0, 60)
	await _shot(b, "fil_5_broken")
	_run(b, 0, 0, 40)
	me.meter = 100
	o.pos.x = me.pos.x + 380
	me.start_move("super")
	_run(b, 0, 0, 84)
	await _shot(b, "fil_6_super")


class Swatches extends Node2D:
	var menu: Menu
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1280, 720), Color("d8cfba"))
		for k in Menu.ROSTER.size():
			for i in Paletas.COUNT:
				var at := Vector2(40 + (k % 6) * 212 + (i % 4) * 52, 168 + (k / 6) * 358 + (i / 4) * 172)
				menu._fighter(k, at, 1, 0.58 if not Menu.ROSTER[k] in ["toki", "proyec"] else 0.48, "idle", i, self)
				draw_set_transform_matrix(Transform2D.IDENTITY)
				Ink.text_center(self, at + Vector2(0, 16), Paletas.name_of(Menu.ROSTER[k], i), 10, Color.BLACK, 0, Ink.body())


func colors() -> void:
	var m := Menu.new()
	add_child(m)
	m.visible = false
	var sh := Swatches.new()
	sh.menu = m
	add_child(sh)
	for i in 5: await get_tree().process_frame
	await snap("colores")
	sh.queue_free()
	m.queue_free()


func lessons() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	m.iris.r = 850.0
	m.menu.for_trials = true
	m.menu.picks = [6, 1]
	m.menu.tints[0]["flambe"] = 2
	Trial.mark("flambe", 0)
	Trial.mark("flambe", 1)
	m.menu.open("trials")
	m.menu.index = 3
	for i in 4: await get_tree().process_frame
	await snap("ret_0_lista")
	m.menu.for_trials = false
	m.menu.two_players = true
	m.menu.picks = [7, 7]
	m.menu.tints[0]["kaze"] = 3
	m.menu.tints[1]["kaze"] = 2
	m.menu.open("select")
	for i in 4: await get_tree().process_frame
	await snap("ret_1_colores")
	m.mode = "trials"
	m.last_pair = ["voltia", "aurelio"]
	m.last_tints = [4, 0]
	m.place = "sala"
	m.school.trial = Trial.new("voltia", 4)
	m.start_battle()
	var b: Battle = m.battle
	b.set_physics_process(false)
	b.set_trial(4, true)
	for i in 400:
		b.advance()
		if b.training.trial.at == 4: break
	for i in 5: b.advance()
	await _shot(b, "ret_2_marcha")
	for i in 200:
		b.advance()
		if b.training.trial.done: break
	for i in 14: b.advance()
	await _shot(b, "ret_3_demo")
	m.menu.training = m.school
	m.menu.open("trial_pause")
	for i in 4: await get_tree().process_frame
	await snap("ret_4_pausa")
	m.menu.open("title")
	m._drop_battle()
	for i in 4: await get_tree().process_frame
	await snap("ret_5_titulo")


func cinema() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	m.iris.r = 850.0
	var a := Arcade.new("kaze", 1)
	a.step = 3
	m.arcade = a
	m.menu.arcade = a
	m.menu.picks = [7, 1]
	m.menu.open("arcade")
	for i in 4: await get_tree().process_frame
	await snap("arc_0_mapa")
	a.step = 8
	for i in 3: await get_tree().process_frame
	await snap("arc_1_jefe")
	m.menu.quote = "Corten. Otra toma, por favor."
	m.menu.open("continue")
	m.menu.page_age = 190
	for i in 3: await get_tree().process_frame
	await snap("arc_2_continuar")
	m.menu.open("ending")
	m.menu.page_age = 400
	for i in 3: await get_tree().process_frame
	await snap("arc_3_final")
	a.ticks = 31000
	m.menu.page = 3
	for i in 30: await get_tree().process_frame
	await snap("arc_4_fin")
	m.mode = "arcade"
	m.last_pair = ["kaze", "lumen"]
	m.last_tints = [0, 0]
	m.place = "cine"
	m.fresh = true
	m.start_battle()
	var b: Battle = m.battle
	b.set_physics_process(false)
	b.forced = [0, 0]
	while b.game.phase_frame < 262: b.advance()
	await _shot(b, "jef_0_habla")
	while b.game.phase != Match.Phase.FIGHT: b.advance()
	var me := b.game.fighters[0]
	var o := b.game.fighters[1]
	o.start_move("5M")
	o.pos.x = me.pos.x + 270
	_run(b, 0, 0, 12)
	await _shot(b, "jef_1_cinta")
	_run(b, 0, 0, 60)
	me.hp = 900
	o.start_move("236M")
	_run(b, 0, 0, 24)
	await _shot(b, "jef_2_bobina")
	_run(b, 0, 0, 80)
	o.pos.x = me.pos.x + 420
	o.start_move("623H")
	_run(b, 0, 0, 47)
	await _shot(b, "jef_3_foco")
	_run(b, 0, 0, 90)
	o.pos.x = me.pos.x + 290
	o.start_move("U")
	_run(b, 0, 0, 28)
	await _shot(b, "jef_4_cono")
	_run(b, 0, 0, 90)
	o.hp = 3
	me.hp = 700
	o.pos.x = me.pos.x + 150
	me.start_move("5H")
	_run(b, 0, 0, 40)
	while b.game.turning < 162: b.advance()
	await _shot(b, "jef_5_umbra")
	while b.game.turning > 0: b.advance()
	_run(b, 0, 0, 40)
	o.pos.x = me.pos.x + 300
	o.start_move("5H")
	_run(b, 0, 0, 20)
	await _shot(b, "jef_6_golpe")
	_run(b, 0, 0, 200)
	o.hp = 3
	o.pos.x = me.pos.x + 150
	me.pos.y = 0.0
	me.set_state(Fighter.St.IDLE)
	me.start_move("5H")
	for i in 60:
		_run(b, 0, 0, 1)
		if b.finale > 0: break
	for t: int in [80, 185]:
		while b.finale < t: b._physics_process(0.0)
		await _shot(b, "jef_7_cierre_%d" % t)
	place = "dojo"
	m.queue_free()
	await get_tree().process_frame
	var k := _battle("kaze", "aurelio", "versus", 700)
	_run(k, Controls.DASH | F, 0, 2)
	_run(k, F, 0, 5)
	await _shot(k, "kaz_dash")
	_run(k, 0, 0, 30)
	_run(k, Controls.DASH | B, 0, 2)
	_run(k, 0, 0, 5)
	await _shot(k, "kaz_back")


## Doña Fortuna, su casino y El Proyeccionista como premio.
func fortune() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	m.iris.r = 850.0
	for k: String in Menu.ROSTER.slice(0, 6): Prefs.write("arcade", k, true)
	m.menu.picks = [10, 1]
	m.menu.for_arcade = false
	m.menu.open("select")
	for i in 4: await get_tree().process_frame
	await snap("for_0_cerrado")
	for k: String in Menu.ROSTER.slice(0, 10): Prefs.write("arcade", k, true)
	m.menu.locked = [true, false]
	m.menu.picks = [9, 10]
	for i in 4: await get_tree().process_frame
	await snap("for_1_abierto")
	m.menu.open("stage")
	m.menu.index = 10
	for i in 20: await get_tree().process_frame
	await snap("for_2_escenarios")
	var a := Arcade.new("fortuna", 1)
	a.step = 9
	a.news = true
	m.menu.arcade = a
	m.menu.picks = [9, 1]
	m.menu.open("ending")
	m.menu.page = 3
	for i in 30: await get_tree().process_frame
	await snap("for_3_premio")
	m.menu.list_who = 10
	m.menu.open("moves")
	for i in 3: await get_tree().process_frame
	await snap("for_4_golpes")
	m.menu.training = Training.new()
	m.menu.picks = [9, 10]
	m.menu.open("train")
	for i in 3: await get_tree().process_frame
	await snap("for_5_practica")
	m.menu.open("arcade")
	m.menu.arcade = Arcade.new("proyec", 1)
	m.menu.picks = [10, 1]
	for i in 3: await get_tree().process_frame
	await snap("for_6_mapa")
	m.queue_free()
	await get_tree().process_frame
	place = "casino"
	var b := _battle("fortuna", "kaze", "versus", 420)
	var f := b.game.fighters[0]
	_run(b, Controls.U, 0, 2)
	_run(b, 0, 0, 10)
	f.card = 5
	_run(b, 0, 0, 14)
	await _shot(b, "for_a_carta")
	f.start_move("236H")
	_run(b, 0, 0, 23)
	await _shot(b, "for_b_naipes")
	_run(b, 0, 0, 90)
	f.pos.x = b.game.fighters[1].pos.x - 360
	f.luck = 1
	f.start_move("214M")
	_run(b, 0, 0, 27)
	await _shot(b, "for_c_dado")
	_run(b, 0, 0, 90)
	f.pos.x = b.game.fighters[1].pos.x - 130
	f.card = 1
	f.start_move("5M")
	_run(b, 0, 0, 17)
	await _shot(b, "for_d_cobra")
	for want in [2, 3]:
		_run(b, 0, 0, 150)
		b.game.fighters[1].hp = 1000
		f.meter = 100
		f.pos.x = b.game.fighters[1].pos.x - 260
		f.start_move("super")
		for i in 90:
			for p in b.game.projectiles: p.roll = want
			_run(b, 0, 0, 1)
			if not b.game.projectiles.is_empty() and b.game.projectiles[0].age > 34: break
		await _shot(b, "for_e_super%d" % want)
	b.get_parent().queue_free()
	await get_tree().process_frame
	place = "cine"
	var c := _battle("proyec", "fortuna", "versus", 420)
	_run(c, Controls.DOWN, 0, 4)
	_run(c, Controls.DOWN | Controls.U, 0, 2)
	_run(c, 0, 0, 104)
	await _shot(c, "for_f_cambio")
	_run(c, 0, 0, 80)
	await _shot(c, "for_g_umbra")


## Modo Caos: pantalla, ruleta y cada regla en marcha.
func ruleta() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	m.iris.r = 850.0
	m.menu.open("title")
	m.menu.index = 3
	for i in 4: await get_tree().process_frame
	await snap("cao_0_titulo")
	m.menu.open("chaos")
	for i in 3: await get_tree().process_frame
	await snap("cao_1_menu")
	m.queue_free()
	await get_tree().process_frame
	var spots := {"luna": "ladera", "fuego": "circo", "tinta": "catedral", "tallas": "castillo", "hielo": "muelle", "aires": "dojo", "cambio": "teatro", "cristal": "casino"}
	var pairs := {"luna": ["aurelio", "voltia"], "fuego": ["osario", "kaze"], "tinta": ["morvane", "aurelio"], "tallas": ["toki", "fortuna"], "hielo": ["salitre", "flambe"], "aires": ["kaze", "morvane"], "cambio": ["filomena", "salitre"], "cristal": ["fortuna", "toki"]}
	for r: String in Caos.RULES:
		var g: Node = load("res://scenes/main.tscn").instantiate()
		add_child(g)
		g.last_pair = pairs[r]
		g.mode = "chaos"
		g.iris.r = 850.0
		g.place = spots[r]
		g.start_battle()
		var b: Battle = g.battle
		b.set_physics_process(false)
		b.forced = [0, 0]
		b.game.dealt = [r] if r != "cristal" else [r, "luna"]
		if r in ["tallas", "cristal"]:
			_run(b, 0, 0, 60)
			await _shot(b, "cao_giro_" + r)
			_run(b, 0, 0, 70)
			await _shot(b, "cao_sale_" + r)
		while b.game.phase != Match.Phase.FIGHT: b.advance()
		_run(b, 0, 0, 50)
		b.game.fighters[1].pos.x = b.game.fighters[0].pos.x + 170
		if r == "luna": _run(b, Controls.UP | F, Controls.UP, 46)
		elif r == "hielo": _run(b, F, 0, 30)
		else:
			b.game.fighters[0].start_move("5M")
			_run(b, 0, 0, 24)
		await _shot(b, "cao_" + r)
		g.queue_free()
		await get_tree().process_frame


## Tutorial, periódico, trofeos y repeticiones.
func gaceta() -> void:
	Prefs.enabled = false
	Prefs._file = ConfigFile.new()
	Prefs.write("acceso", "avisado", true)
	var m: Node = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	m.iris.r = 850.0
	for i in 4: await get_tree().process_frame
	await snap("gac_0_portada")
	m.menu.open("learn")
	for i in 3: await get_tree().process_frame
	await snap("gac_1_aprender")
	m._on_menu("tutorial", null)
	m.iris.finish()
	var b: Battle = m.battle
	b.set_physics_process(false)
	b.forced = [0, 0]
	_run(b, 0, 0, 120)
	await _shot(b, "ens_0")
	b.set_lesson(3)
	b.forced = [-1, -1]
	b.training.ensayo.done = {"L": 1}
	b.game.fighters[0].start_move("5M")
	_run(b, 0, 0, 22)
	await _shot(b, "ens_1")
	b.set_lesson(5)
	_run(b, 0, 0, 60)
	await _shot(b, "ens_2")
	b.set_lesson(8)
	b.game.fighters[0].start_move("236M")
	_run(b, 0, 0, 40)
	await _shot(b, "ens_3")
	m._drop_battle()
	await get_tree().process_frame
	# Dos combates reales, con su periódico
	var k := 0
	for pair: Array in [["toki", "flambe", "circo"], ["filomena", "morvane", "teatro"], ["kaze", "proyec", "cine"]]:
		m.mode = "cpu"
		m.last_pair = [pair[0], pair[1]]
		m.last_tints = [0, 0]
		m.place = pair[2]
		m.start_battle()
		b = m.battle
		b.set_physics_process(false)
		var pilot := CpuPlayer.new(b.game.fighters[0], 2, 5 + k)
		for i in 20000:
			if b.over: break
			b.forced[0] = pilot.read()
			b.advance()
		if k == 0:
			for i in 9: await get_tree().process_frame
			await snap("gac_2_girando")
		for i in 50: await get_tree().process_frame
		await snap("gac_3_periodico%d" % k)
		k += 1
	m.menu.page_age = 50
	m.menu.open("press")
	for i in 50: await get_tree().process_frame
	await snap("gac_4_arcade")
	var t: Grabacion = m.last_tape
	m._start_replay(t)
	b = m.battle
	b.set_physics_process(false)
	b.seek(1100)
	for i in 20: b.advance()
	for i in 3: await get_tree().process_frame
	await snap("gac_5_repeticion")
	m._drop_battle()
	for id: String in ["estreno", "super", "rayo", "combo", "arcade", "ensayo", "pelos"]: Trofeos.award(id, true)
	Trofeos.fresh.clear()
	Trofeos.fresh.append("rayo")
	for w: String in ["kaze", "toki", "aurelio"]:
		Prefs.write("arcade_mejor", w, [w.length() - 4, 31000 + w.length() * 700])
		Trial.mark(w, 0)
		Trial.mark(w, 1)
	m.menu.open("trophies")
	for i in 40: await get_tree().process_frame
	await snap("gac_6_trofeos")
	m.menu.page = 1
	for i in 3: await get_tree().process_frame
	await snap("gac_7_cifras")
	m.menu.open("replays")
	m.menu.tapes[0].info.fav = true
	for i in 3: await get_tree().process_frame
	await snap("gac_8_lista")
	for f in DirAccess.get_files_at(Grabacion.folder()): DirAccess.remove_absolute(Grabacion.folder().path_join(f))
	DirAccess.remove_absolute(Grabacion.folder())
	m.queue_free()


## Hemeroteca, imagen exportada e historias.
func tramas() -> void:
	Prefs.enabled = false
	Prefs._file = ConfigFile.new()
	Prefs.write("acceso", "avisado", true)
	var m: Node = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	m.iris.r = 850.0
	var base := {"winner": 0, "g": "toki", "p": "flambe", "how": "ko", "by": "5H", "left": 0.5, "secs": 40, "total": 90, "roll": 0, "rules": [], "taunted": false, "score": [2, 0], "perfect": false, "comeback": false, "combo": 5, "damage": 200, "jumps": 3, "boss": false}
	var n := 0
	for t: Array in [["toki", "flambe", {"left": 0.03}], ["fortuna", "salitre", {"by": "super", "roll": 3}], ["kaze", "osario", {"perfect": true}], ["filomena", "voltia", {"taunted": true}], ["aurelio", "morvane", {"by": "2L"}]]:
		var f := base.duplicate()
		f.g = t[0]
		f.p = t[1]
		f.merge(t[2], true)
		var h := Hemeroteca.archive(Prensa.write(f), Voces.win(t[0], t[1]), n + 41)
		if n == 1: h.toggle_fav()
		n += 1
		OS.delay_msec(3)
	for p: String in ["aurelio", "salitre", "voltia", "toki", "osario", "kaze", "morvane", "fortuna", "umbra"]:
		var f := base.duplicate()
		f.g = {"aurelio": "morvane", "morvane": "salitre", "umbra": "lumen"}.get(p, "fortuna")
		f.p = p
		m.menu.screen = "press"
		m.menu.paper.show_news(Prensa.write(f), "")
		m.menu.paper.age = 40
		for i in 12: await get_tree().process_frame
		await snap("tra_foto_" + p)
	m.menu.open("extras")
	for i in 3: await get_tree().process_frame
	await snap("tra_0_extras")
	m.menu.open("covers")
	m.menu.index = 3
	m.menu.paper.open_old(m.menu.covers[3])
	for i in 20: await get_tree().process_frame
	await snap("tra_1_hemeroteca")
	await m.menu.save_cover()
	DirAccess.copy_absolute(Hemeroteca.album().path_join("Gaceta %d.png" % m.menu.paper.number), ProjectSettings.globalize_path(out.path_join("tra_portada.png")))
	for i in 3: await get_tree().process_frame
	await snap("tra_2_guardada")
	for h: String in Menu.ROSTER.slice(0, 4):
		for p: String in Historias.PARTS: Historias.mark(h, p)
	m.menu.open("stories")
	m.menu.index = 7
	for i in 3: await get_tree().process_frame
	await snap("tra_3_historias")
	for t: Array in [["salitre", "before", -1, 60], ["salitre", "before", 1, 300], ["filomena", "before", 1, 300], ["voltia", "after", 0, 300], ["morvane", "meet", 3, 300], ["flambe", "after", 2, 40], ["proyec", "before", 0, 300], ["toki", "after", 5, 300], ["fortuna", "after", 2, 300]]:
		m.menu.play_scene(t[0], t[1])
		m.menu.line = t[2]
		m.menu.page_age = t[3]
		for i in 4: await get_tree().process_frame
		m.menu.page_age = t[3]
		await get_tree().process_frame
		await snap("tra_%s_%s_%d" % [t[0], t[1], t[2]])
	for f in DirAccess.get_files_at(Hemeroteca.folder()): DirAccess.remove_absolute(Hemeroteca.folder().path_join(f))
	DirAccess.remove_absolute(Hemeroteca.folder())
	m.queue_free()


## Cuenta destellos como la norma WCAG 2.3.1: cambios de luminancia de un 10 % o más, de ida
## y vuelta, y qué superficie los sufre más de tres veces en un segundo. Uso: flashes <salida>
func flashes(only := -1) -> void:
	# [personaje, golpe, tinta, rival]
	var shows := [["voltia", "super"], ["voltia", "236H"], ["aurelio", "super"], ["morvane", "super"], ["fortuna", "super"], ["flambe", "super"], ["lumen", "super"], ["salitre", "super"], ["toki", "super"], ["osario", "super"], ["kaze", "super"], ["filomena", "super"], ["lumen", "U"], ["lumen", "623H"], ["aurelio", ""], ["demo", ""]]
	if OS.get_cmdline_user_args().size() > 2: shows = shows.filter(func(q: Array) -> bool: return q[0] in OS.get_cmdline_user_args())
	place = "sala"
	for soft in ([0, 1] if only < 0 else [only]):
		if soft: Acceso.calm()
		else:
			for o: Array in Acceso.OPTIONS: Acceso.put(o[0], 0)
		var worst := [0.0, ""]
		var lines: Array = []
		for s: Array in shows:
			seed(7)
			var b := _battle(s[0], "aurelio" if s[0] != "aurelio" else "kaze", "versus", 220) if s[0] != "demo" else _battle("voltia", "flambe", "demo", 220)
			Acceso.film(b.film)
			var f := b.game.fighters[0]
			f.meter = 100
			if s[1] != "": f.start_move(s[1])
			if s[0] == "fortuna": f.luck = 5
			var frames: Array = []
			for t in 150:
				b.advance()
				if cut: b.fx.visible = false
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var img := get_viewport().get_texture().get_image()
				# Reducir a mitades promedia de verdad: cada celda es la media de 16 x 16 puntos
				img.convert(Image.FORMAT_RGBF)
				for k in 4: img.shrink_x2()
				var lum := PackedFloat32Array()
				for y in 45:
					for x in 80: lum.append(img.get_pixel(x, y).srgb_to_linear().get_luminance())
				frames.append(lum)
			var got := _count(frames)
			lines.append("%s %s: %.1f (%s)" % [s[0], s[1], got, peak])
			if got > worst[0]: worst = [got, "%s %s" % s]
			b.get_parent().queue_free()
			await get_tree().process_frame
		print("FLASH ", ["normal", "suave"][soft], " peor %.1f por segundo (%s)  ·  " % worst, "  ".join(lines))


## Destellos por segundo, en el peor campo de visión y el peor segundo. Cuenta uno cuando una
## cuarta parte de ese campo se aclara a la vez y luego se oscurece (o al revés); algo que
## solo pasa por delante no enciende y apaga una zona entera. La norma permite tres.
var peak := ""


func _count(frames: Array) -> float:
	var total := frames.size()
	# Cambios de sentido de cada celda, con su frame: +1 aclara, -1 oscurece
	var up: Array = []
	var down: Array = []
	for t in total:
		var a := PackedInt32Array()
		a.resize(81 * 46)
		up.append(a)
		down.append(a.duplicate())
	for y in 45:
		for x in 80:
			var c := y * 80 + x
			var ext: float = frames[0][c]
			var dir := 0
			for t in range(1, total):
				var v: float = frames[t][c]
				if (dir > 0 and v > ext) or (dir < 0 and v < ext): ext = v
				elif absf(v - ext) >= 0.1 and minf(v, ext) < 0.8:
					dir = 1 if v > ext else -1
					(up if dir > 0 else down)[t][(y + 1) * 81 + x + 1] = 1
					ext = v
	for list: Array in [up, down]:
		for t in total:
			for y in range(1, 46):
				var row := 0
				for x in range(1, 81):
					row += list[t][y * 81 + x]
					list[t][y * 81 + x] = row + list[t][(y - 1) * 81 + x]
	var best := 0.0
	peak = ""
	for y in range(0, 31, 3):
		for x in range(0, 54, 3):
			var hits: Array = []           # [frame, sentido] de todo el campo
			var last := 0
			var sums := [[], []]
			for k in 2:
				for t in total:
					var q: PackedInt32Array = [up, down][k][t]
					sums[k].append(q[(y + 15) * 81 + x + 27] - q[y * 81 + x + 27] - q[(y + 15) * 81 + x] + q[y * 81 + x])
			var since := 0                 # lo ya contado no vuelve a contar
			for t in range(1, total):
				for k in 2:
					var near := 0
					for d in range(maxi(since, t - 4), t + 1): near += sums[k][d]
					var way := 1 if k == 0 else -1
					if near >= 101 and way != last:
						hits.append(t)
						last = way
						since = t + 1
			for h in hits.size():
				var n := 0
				for g in range(h, hits.size()): n += int(hits[g] < hits[h] + 60)
				if n / 2.0 > best:
					best = n / 2.0
					peak = "f%d en %d,%d" % [hits[h], x * 16, y * 16]
	return best


func calma() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	m.iris.r = 850.0
	m.menu.open("warning")
	for i in 4: await get_tree().process_frame
	await snap("acc_0_aviso")
	m.menu.open("settings")
	m.menu.index = 5
	for i in 3: await get_tree().process_frame
	await snap("acc_1_ajustes")
	m.menu.open("access")
	m.menu.index = 1
	Acceso.put("temblor", 1)
	for i in 3: await get_tree().process_frame
	await snap("acc_2_opciones")
	m.queue_free()
	await get_tree().process_frame
	place = "ciudad"
	for soft in 2:
		if soft: Acceso.calm()
		else:
			for o: Array in Acceso.OPTIONS: Acceso.put(o[0], 0)
		seed(3)
		var b := _battle("voltia", "aurelio", "versus", 200)
		Acceso.film(b.film)
		b.game.fighters[0].meter = 100
		b.game.fighters[0].start_move("super")
		_run(b, 0, 0, 80)
		await _shot(b, "acc_3_%d" % soft)
		b.get_parent().queue_free()
		await get_tree().process_frame



var cut := false                 # sin efectos: solo lo que se mueven los luchadores


## Referencia: lo que marca el medidor por puro movimiento. Lo que pase de aquí son destellos.
func flashes_base() -> void:
	cut = true
	await flashes(1)


func flashes0() -> void: await flashes(0)
func flashes1() -> void: await flashes(1)



## Busca para el vídeo un primer piso movido y de unos seis segundos. Sin gráficos.
func reparto() -> void:
	var found: Array = []
	for who: String in ["aurelio", "voltia", "flambe", "kaze", "fortuna", "salitre"]:
		for s in 60:
			seed(s)
			var t := Torre.start(who, 0)
			var m := Match.new()
			m.tower = t.setup()
			m.setup(CharacterData.load_by_key(who), CharacterData.load_by_key(t.foe.key))
			var a := CpuPlayer.new(m.fighters[0], 2, s + 1)
			var b := CpuPlayer.new(m.fighters[1], t.foe.level, s + 501)
			var used := {}
			var hits := 0
			var combo := 0
			var from := 0
			while m.phase != Match.Phase.ROUND_END and m.tick_no < 700:
				m.tick(a.read(), b.read())
				if m.phase == Match.Phase.FIGHT and from == 0: from = m.tick_no
				for e in m.take_events():
					if e.type == "move": used[str(e.fighter) + e.id] = 1
					if e.type == "hit": hits += 1
				combo = maxi(combo, m.fighters[1].combo_hits)
			var secs := (m.tick_no - from) / 60.0
			if m.phase == Match.Phase.ROUND_END and m.match_winner == 0 and secs > 5.0 and secs < 7.6: found.append([used.size() * 2 + combo * 2 + hits, who, s, t.foe.key, snappedf(secs, 0.1), combo, used.size()])
	found.sort()
	found.reverse()
	for f: Array in found.slice(0, 8): print("REPARTO ", f)


## El vídeo: de la portada a la pelea. Uso: --write-movie <archivo.avi> … -- trailer <carpeta> <quién> <semilla>
func trailer() -> void:
	var who: String = OS.get_cmdline_user_args()[2]
	var s := int(OS.get_cmdline_user_args()[3])
	for k: String in ["general", "efectos"]: Sfx.set_level(k, 10, false)
	Sfx.set_level("musica", 7, false)
	var m: Node = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	var hold := func(n: int) -> void:
		for i in n: await get_tree().physics_frame
	var idle := func() -> void:
		while m.iris.busy(): await get_tree().physics_frame
	var press := func(b: int) -> void: m.menu.input(b, 0, false, false)
	await hold.call(62)
	for i in 4:
		press.call(Controls.DOWN)
		await hold.call(11)
	await hold.call(10)
	press.call(Controls.L)
	await hold.call(70)
	press.call(Controls.L)
	await idle.call()
	await hold.call(34)
	while m.menu.picks[0] != Menu.ROSTER.find(who):
		press.call(Controls.RIGHT if Menu.ROSTER.find(who) < 6 else (Controls.DOWN if m.menu.picks[0] < 6 else Controls.RIGHT))
		await hold.call(10)
	await hold.call(18)
	seed(s)
	press.call(Controls.L)
	await idle.call()
	await hold.call(88)
	press.call(Controls.L)
	await idle.call()
	var b: Battle = m.battle
	b.cpus[0] = CpuPlayer.new(b.game.fighters[0], 2, s + 1)
	b.cpus[1].rng.seed = s + 501
	while b.game.phase != Match.Phase.ROUND_END: await get_tree().physics_frame
	print("TRAILER ko en ", b.game.tick_no, " gana ", b.game.match_winner)
	await hold.call(112)
	b.game.phase_frame = 214
	while m.menu.screen != "tower_pick": await get_tree().physics_frame
	await hold.call(62)
	press.call(Controls.RIGHT)
	await hold.call(60)


## Pantallas de la Torre con una subida ya avanzada.
func torre() -> void:
	seed(12)
	Sfx.music("")
	for k: Array in [["salitre", 14], ["kaze", 11], ["aurelio", 9], ["osario", 6]]: Prefs.write("torre", k[0], k[1])
	var m: Node = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	m.iris.r = 850.0
	m.mode = "tower"
	var t := Torre.start("salitre", 0)
	t.perks = {"fuerza": 3, "corazon": 2, "fuego": 1, "caldo": 2, "red": 1, "as": 2, "armadura": 2, "patines": 1, "topo": 1, "erizo": 1}
	t.beaten = ["kaze", "toki", "aurelio", "voltia", "osario", "flambe", "fortuna", "morvane", "filomena"]
	t.left = 0.62
	t.meter = 45.0
	var show := func(n: int, name_: String) -> void:
		t.floor_ = n
		t._meet()
		m.tower = t
		m.menu.tower = t
		m.menu.picks[0] = 2
		m.menu.open("tower_map")
		m.menu.climbing = name_ == "tor_1_sube"
		m.menu.page_age = 38
		m.menu.visible = true
		for i in 3: await get_tree().process_frame
		await snap(name_)
	await show.call(8, "tor_1_sube")
	await show.call(10, "tor_2_jefe")
	await show.call(15, "tor_3_reflejo")
	t.save()
	m.menu.open("tower")
	for i in 3: await get_tree().process_frame
	await snap("tor_4_portada")
	t.offers = ["red", "fuerza", "corazon"]
	t.offers = ["topo", "corazon", "pajita"]
	m.menu.open("tower_pick")
	m.menu.page_age = 60
	m.menu.index = 1
	for i in 3: await get_tree().process_frame
	await snap("tor_5_cartas")
	for id: String in Torre.PERKS: Prefs.write("torre_vistas", id, id not in ["cristal", "rebajas"])
	m.menu.open("tower_book")
	for i in 3: await get_tree().process_frame
	await snap("tor_6_libro")
	for id: String in ["piso5", "maleta", "combo", "rayo"]: Trofeos.award(id, true)
	m.menu.open("trophies")
	for i in 3: await get_tree().process_frame
	await snap("tor_7_trofeos")
	m.menu.page = 1
	for i in 3: await get_tree().process_frame
	await snap("tor_8_cifras")
	# Peleas: el gigante del 5 y el reflejo del 15
	for n: int in [5, 15]:
		t.floor_ = n
		t._meet()
		m._on_menu("tower_go", null)
		m.iris.finish()
		m.iris.r = 850.0
		var b: Battle = m.battle
		b.set_physics_process(false)
		b.cpus[0] = CpuPlayer.new(b.game.fighters[0], 2, 9)
		for i in 100: b.advance()
		await _shot(b, "tor_9_%d_rotulo" % n)
		for i in 420: b.advance()
		await _shot(b, "tor_9_%d" % n)
	t.record = true
	m._tower_fall(1)
	m.menu.page_age = 60
	for i in 40: await get_tree().process_frame
	await snap("tor_a_necro")


## Busca un combate completo que luzca, sin gráficos. Uso: duelos x <quién> <rival> <semillas>
func duelos() -> void:
	var a_ := OS.get_cmdline_user_args()
	var found: Array = []
	var t0 := Time.get_ticks_msec()
	for s in int(a_[4]):
		if Time.get_ticks_msec() - t0 > 80000: break
		var m := Match.new()
		m.grand = true
		m.setup(CharacterData.load_by_key(a_[2]), CharacterData.load_by_key(a_[3]))
		var c := [CpuPlayer.new(m.fighters[0], 2, s + 1), CpuPlayer.new(m.fighters[1], 2, s + 9001)]
		var landed := [{}, {}]
		var combo := [0, 0]
		var supers := [0, 0]
		var killer := ""
		while m.phase != Match.Phase.MATCH_END and m.tick_no < 4600:
			m.tick(c[0].read(), c[1].read())
			for e in m.take_events():
				if e.type == "hit":
					landed[1 - e.fighter][e.by] = 1
					combo[1 - e.fighter] = maxi(combo[1 - e.fighter], e.combo)
					if e.ko: killer = e.by
				if e.type == "super_flash": supers[e.fighter] += 1
		if m.phase != Match.Phase.MATCH_END or m.match_winner < 0: continue
		var score: int = mini(landed[0].size(), landed[1].size()) * 3 + landed[0].size() * 2 + mini(supers[0], 2) * 4 + mini(supers[1], 2) * 3 + mini(combo[0] + combo[1], 20) + (10 if killer.begins_with("super") else 0) + (6 if m.match_winner == 0 else 0) + (6 if m.round_no == 3 else 0)
		found.append([score, a_[3], s, "gana %d" % m.match_winner, "asaltos %d" % m.round_no, "%.0fs" % (m.tick_no / 60.0), "combos %s" % [combo], "supers %s" % [supers], "acierta %d y %d" % [landed[0].size(), landed[1].size()], killer])
	found.sort()
	found.reverse()
	for f: Array in found.slice(0, 3): print("DUELO ", f)


## Vídeo de un 2 jugadores entero, desde la portada. Los dos los lleva la máquina.
## Uso: --write-movie <archivo.avi> … -- duelo <carpeta> <quién> <rival> <semilla> <escenario>
func duelo() -> void:
	var a_ := OS.get_cmdline_user_args()
	var s := int(a_[4])
	for k: String in ["general", "efectos"]: Sfx.set_level(k, 10, false)
	Sfx.set_level("musica", 7, false)
	var m: Node = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	var hold := func(n: int) -> void:
		for i in n: await get_tree().physics_frame
	var idle := func() -> void:
		while m.iris.busy(): await get_tree().physics_frame
	await hold.call(70)
	for i in 2:
		m.menu.input(Controls.DOWN, 0, false, false)
		await hold.call(16)
	await hold.call(12)
	m.menu.input(Controls.L, 0, false, false)
	await idle.call()
	await hold.call(40)
	for p in 2:
		var want := Menu.ROSTER.find(a_[2 + p])
		while m.menu.picks[p] != want:
			var now: int = m.menu.picks[p]
			var b := Controls.DOWN if now / Menu.PER_ROW != want / Menu.PER_ROW else (Controls.RIGHT if want > now else Controls.LEFT)
			m.menu.input(b if p == 0 else 0, b if p == 1 else 0, false, false)
			await hold.call(14)
		await hold.call(26)
		m.menu.input(Controls.L if p == 0 else 0, Controls.L if p == 1 else 0, false, false)
		await hold.call(22)
	while m.menu.index != Stage.NAMES.keys().find(a_[5]) + 1:
		m.menu.input(Controls.DOWN, 0, false, false)
		await hold.call(13)
	await hold.call(46)
	m.menu.input(Controls.L, 0, false, false)
	await idle.call()
	var bt: Battle = m.battle
	bt.cpus = [CpuPlayer.new(bt.game.fighters[0], 2, s + 1), CpuPlayer.new(bt.game.fighters[1], 2, s + 9001)]
	while not bt.over: await get_tree().physics_frame
	print("DUELO gana ", bt.game.match_winner, " en ", bt.game.tick_no, " con ", bt.killer)
	await hold.call(210)


func exhibicion() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	m.iris.r = 850.0
	seed(4)
	m.idle = m.BORED
	while m.battle == null: await get_tree().physics_frame
	for i in 170: await get_tree().physics_frame
	await snap("exh_0")
	for i in 760:
		await get_tree().physics_frame
		m.stirred = false
		if m.battle == null: return print("EXH se acabó en ", i)
	await snap("exh_1")
	print("EXH sigue: ", m.battle.game.tick_no, " vida ", m.battle.game.fighters[0].hp, " y ", m.battle.game.fighters[1].hp)


## Señorita Misiva: el combate.
func mail_fight() -> void:
	place = "correos"
	var b := _battle("misiva", "aurelio", "versus", 560)
	var f := b.game.fighters[0]
	var o := b.game.fighters[1]
	_run(b, 0, 0, 20)
	f.start_move("236M")
	_run(b, 0, 0, 24)
	await _shot(b, "mis_a_carta")
	b.game.projectiles[0].pos.x = o.pos.x + 60
	b.game.projectiles[0].age = b.game.projectiles[0].turn - 1
	o.pos.x -= 90
	_run(b, 0, 0, 5)
	await _shot(b, "mis_b_vuelve")
	_run(b, 0, 0, 90)
	for want in [1, 2, 3]:
		o.hp = 1000
		o.pos.x = 330
		f.pos.x = -170
		_run(b, 0, 0, 60)
		f.start_move("214M")
		_run(b, 0, 0, 16)
		b.game.projectiles[-1].roll = want
		if want == 1:
			_run(b, 0, 0, 6)
			await _shot(b, "mis_c_vuela")
		_run(b, 0, 0, 34)
		if want == 2: await _shot(b, "mis_c_espera")
		o.pos.x = b.game.projectiles[-1].pos.x + 70
		_run(b, 0, 0, 23)
		await _shot(b, "mis_d_abre%d" % want)
		_run(b, 0, 0, 120)
	o.pos.x = 260
	f.pos.x = -300
	_run(b, 0, 0, 200)
	f.start_move("U")
	_run(b, 0, 0, 38)
	await _shot(b, "mis_e_perro")
	_run(b, 0, 0, 160)
	f.meter = 100
	f.start_move("super")
	_run(b, 0, 0, 20)
	await _shot(b, "mis_f_corneta")
	_run(b, 0, 0, 52)
	await _shot(b, "mis_g_super")
	_run(b, 0, 0, 22)
	await _shot(b, "mis_g_super2")
	_run(b, 0, 0, 160)
	f.pos.x = o.pos.x - 200
	for id: String in ["623H", "5H", "j236", "j214"]:
		if id[0] == "j":
			f.pos.y = -230
			f.set_state(Fighter.St.AIR)
			f.pos.x = o.pos.x - 330
		else: f.pos.x = o.pos.x - 190
		f.start_move(id)
		_run(b, 0, 0, f.move.startup + 5)
		await _shot(b, "mis_h_" + id)
		_run(b, 0, 0, 120)
	# Y su entrada
	var e := Entrance.new(b)
	for t in 104:
		e.step(0, t)
		b.fx.step(false)
		b.views[0].queue_redraw()
		b.fx.queue_redraw()
		if t in [22, 36, 50, 58, 78]: await _shot(b, "mis_i_entrada%02d" % t)


## Y los menús donde sale.
func mail_menus() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	m.iris.r = 850.0
	for k: String in Menu.ROSTER: Prefs.write("arcade", k, true)
	m.menu.picks = [10, 9]
	m.menu.locked = [true, false]
	m.menu.open("select")
	for i in 4: await get_tree().process_frame
	await snap("mm_0_seleccion")
	m.menu.open("stage")
	m.menu.index = 11
	for i in 20: await get_tree().process_frame
	await snap("mm_1_escenarios")
	m.menu.list_who = 10
	m.menu.open("moves")
	for i in 3: await get_tree().process_frame
	await snap("mm_2_golpes")
	m.menu.training = Training.new()
	m.menu.open("train")
	for i in 3: await get_tree().process_frame
	await snap("mm_3_practica")
	for h: String in Menu.ROSTER:
		for p: String in Historias.PARTS: Historias.mark(h, p)
	m.menu.open("stories")
	for i in 3: await get_tree().process_frame
	await snap("mm_4_historias")
	m.menu.open("trophies")
	m.menu.page = 1
	for i in 3: await get_tree().process_frame
	await snap("mm_5_cifras")
	m.menu.for_trials = true
	m.menu.open("trials")
	for i in 3: await get_tree().process_frame
	await snap("mm_6_retos")


## Los escenarios vivos: cada uno emocionado, aburrido y al final del asalto. Uso: vivos <carpeta> <escenarios…>
func vivos() -> void:
	for id: String in OS.get_cmdline_user_args().slice(2):
		place = id
		seed(7)
		var b := _battle("aurelio", "voltia", "versus", 330)
		_run(b, 0, 0, 30)
		var s := b.stage
		for k in 3:
			s.react({"type": "hit", "pos": Vector2(40, -120), "level": 5, "combo": 7 + k, "ko": false, "element": "steel", "fighter": 1})
			_run(b, 0, 0, 7)
		if id == "ciudad":
			s.react({"type": "super_flash", "fighter": 0, "pos": Vector2.ZERO})
			_run(b, 0, 0, 90)
		await _shot(b, "vivo_%s_1" % id)
		_run(b, 0, 0, 260)
		s.idle = [Stage.BORED - 1, 0]
		s.dull = 900
		_run(b, 0, 0, 40)
		await _shot(b, "vivo_%s_2" % id)
		s.react({"type": "round_end", "winner": 1, "how": "ko", "perfect": false})
		_run(b, 0, 0, 95)
		await _shot(b, "vivo_%s_3" % id)
		b.get_parent().queue_free()
		await get_tree().process_frame


## Los rellanos de la Torre, uno por uno.
func rellanos() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	m.iris.r = 850.0
	seed(3)
	for id: String in Rellano.HOSTS:
		var t := Torre.start("aurelio" if id != "toki" else "morvane", 0)
		t.perks = {"fuerza": 1, "pajita": 1, "fuego": 1}
		t.floor_ = 8
		t.left = 0.62
		t.meter = 40.0
		var v := {}
		while v.get("id", "") != id: v = Rellano.make(t)
		t.visit = v
		m.tower = t
		m.menu.tower = t
		m.menu.visible = true
		m.menu.open("tower_visit")
		m.menu.page_age = 400
		for i in 3: await get_tree().process_frame
		await snap("rel_%s_1" % id)
		if id == "fortuna":
			Rellano.choose(t, 0)
			m.menu.page_age = 400
			for i in 3: await get_tree().process_frame
			await snap("rel_%s_2" % id)


## El Reparto, ficha a ficha. Uso: reparto_fichas <carpeta> <desde> <hasta>
func fichas() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	m.iris.r = 850.0
	var a := OS.get_cmdline_user_args()
	m.menu.open("extras")
	m.menu.index = 3
	for i in 3: await get_tree().process_frame
	await snap("fic_extras")
	for k in range(int(a[2]), int(a[3])):
		m.menu.open("cast")
		m.menu.index = k
		if k == Menu.ROSTER.size() - 1:
			for i in 4: await get_tree().process_frame
			await snap("fic_%02d_0" % k)
			for h: String in Menu.ROSTER: Prefs.write("arcade", h, true)
		for p in 2:
			m.menu.page = p
			if k % 2 == 0: Prefs.write("arcade", Menu.ROSTER[k], true)
			for i in 6: await get_tree().physics_frame
			for i in 3: await get_tree().process_frame
			await snap("fic_%02d_%d" % [k, p + 1])


## Los encuentros especiales. Uso: encuentros <carpeta> <parejas…>
func encuentros() -> void:
	for id: String in OS.get_cmdline_user_args().slice(2):
		var a := id.get_slice("+", 0)
		var b := id.get_slice("+", 1)
		var homes: Array = Atrezo.PIECES[id].keys()
		for h in 2:
			place = homes[h]
			seed(4)
			var m: Node = load("res://scenes/main.tscn").instantiate()
			add_child(m)
			m.last_pair = [a, b] if h == 0 else [b, a]
			m.mode = "versus"
			m.iris.r = 850.0
			m.place = place
			m.fresh = true
			m.start_battle()
			var bt: Battle = m.battle
			bt.set_physics_process(false)
			bt.forced = [0, 0]
			bt._camera(true)
			var shots := [50, 108, 138, 166] if h == 0 else [325]
			while bt.game.phase_frame < shots[-1]:
				bt.advance()
				if bt.game.phase_frame in shots: await _shot(bt, "enc_%s_%d_%03d" % [id.replace("+", "_"), h, bt.game.phase_frame])
			m.queue_free()
			await get_tree().process_frame


## Elegir al azar: el dado de la selección, el sorteo y el de escenarios.
func azar() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	m.iris.r = 850.0
	m.menu.two_players = true
	m.menu.open("select")
	m.menu.picks = [4, 7]
	m.menu.dice = [true, false]
	for i in 3: await get_tree().process_frame
	await snap("aza_0")
	m.menu.two_players = false
	m.menu.dice = [false, false]
	for i in 3: await get_tree().process_frame
	await snap("aza_1")
	seed(3)
	m.menu.roll_dice(0)
	for t: int in [40, 150, Sorteo.STOP + 24]:
		while m.menu.wheel.t < t: await get_tree().process_frame
		await snap("rul_f%03d" % t)
	m.menu.open("stage")
	for i in 10: await get_tree().process_frame
	m.menu.roll_stage()
	for t: int in [40, 150, Sorteo.STOP + 24]:
		while m.menu.wheel.t < t: await get_tree().process_frame
		await snap("rul_s%03d" % t)


## Grabar y reproducir desde el mando: la tabla de controles y lo que se ve practicando.
func mando() -> void:
	Controls.fake_pads = [0]
	var m: Node = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	m.iris.r = 850.0
	m.menu.open("remap")
	m.menu.column = 2
	m.menu.index = 12
	for i in 3: await get_tree().process_frame
	await snap("man_0")
	m.last_pair = ["aurelio", "morvane"]
	m.mode = "training"
	m.place = "sala"
	m.fresh = false
	m.start_battle()
	var bt: Battle = m.battle
	bt.set_physics_process(false)
	bt.forced = [0, 0]
	for i in 60: bt.advance()
	var tr := bt.training
	tr.toggle_play()
	await _shot(bt, "man_1")
	tr.toggle_record()
	bt.advance()
	await _shot(bt, "man_2")
	var D := Controls.DOWN
	var A := Controls.LEFT
	for part: Array in [[[A, 22], [D, 6], [D | Controls.L, 3], [D, 12], [D | Controls.M, 3], [0, 30]], [[A, 3], [D, 3], [D | A, 3], [A | Controls.M, 3], [0, 50]], [[Controls.THROW, 3], [0, 20]]]:
		if tr.tape_mode != Training.Tape.RECORD: tr.toggle_record()
		for q: Array in part:
			bt.forced[0] = q[0]
			for i in q[1]: bt.advance()
		if tr.slot == 0: await _shot(bt, "man_3")
		tr.toggle_record()
		tr.slot += 1
	bt.forced[0] = 0
	tr.toggle_slot(1)
	tr.change("when", 1)
	tr.toggle_play()
	for i in 10: bt.advance()
	await _shot(bt, "man_4")
	m.menu.visible = true
	m.menu.training = tr
	m.menu.here = "sala"
	m.menu.open("slots")
	m.menu.index = 0
	for i in 3: await get_tree().process_frame
	await snap("man_5")
	m.menu.open("train")
	m.menu.index = 12
	for i in 3: await get_tree().process_frame
	await snap("man_6")
	Controls.fake_pads = []
