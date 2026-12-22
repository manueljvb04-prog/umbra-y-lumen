extends Node
## Capturas para revisar el arte sin jugar. Uso:
##   godot --path . res://tests/capture.tscn -- <qué> <carpeta de salida>
## qué: sheet:aurelio | sheet:morvane | menus | fight | supers | demo | perf

const F := 1 << 16
const B := 1 << 17
var out := ""


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[1]
	await get_tree().process_frame
	var what: String = a[0]
	if what.begins_with("sheet:"):
		await sheet(what.get_slice(":", 1))
	else:
		await call(what)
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
	for s: String in ["select", "moves", "controls"]:
		m.menu.open(s)
		if s == "moves": m.menu.list_who = 1
		for i in 4: await get_tree().process_frame
		await snap("menu_" + s)


func _battle(a: String, b: String, mode := "versus", gap := 300.0) -> Battle:
	var m: Node = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	m.last_pair = [a, b]
	m.mode = mode
	m.iris.r = 850.0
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
	_run(b, Controls.S, 0, 2)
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
	_run(b, 0, Controls.S, 2)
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
	_run(b, Controls.DOWN | Controls.S, 0, 2)
	_run(b, 0, 0, 24)
	await _shot(b, "super_0_flash")
	_run(b, 0, 0, 40)
	await _shot(b, "super_1_beam")
	_run(b, 0, 0, 150)
	b.game.fighters[0].pos.x = b.game.fighters[1].pos.x - 300
	_run(b, 0, Controls.DOWN | Controls.S, 2)
	_run(b, 0, 0, 72)
	await _shot(b, "super_2_rush")
	_run(b, 0, 0, 26)
	await _shot(b, "super_3_maw")
	_run(b, 0, 0, 12)
	await _shot(b, "super_4_maw")


func demo() -> void:
	# Partida CPU contra CPU a cámara rápida: busca errores de dibujo en vivo.
	var b := _battle("morvane", "aurelio", "demo", 420)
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
	var b := _battle("morvane", "aurelio", "demo", 420)
	var logic := 0
	var worst := 0
	var t0 := Time.get_ticks_usec()
	for i in 900:
		var f0 := Time.get_ticks_usec()
		b.advance()
		logic += Time.get_ticks_usec() - f0
		await get_tree().process_frame
		if i > 60: worst = maxi(worst, Time.get_ticks_usec() - f0)
	print("perf: %.2f ms por frame (lógica %.2f), peor %.2f ms; el límite a 60 fps son 16.67" % [(Time.get_ticks_usec() - t0) / 900000.0, logic / 900000.0, worst / 1000.0])
