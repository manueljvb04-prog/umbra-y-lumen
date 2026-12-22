extends Node
## Flujo del juego: portada -> selección -> combate, con transición en iris.

var menu := Menu.new()
var battle: Battle
var film_mat := ShaderMaterial.new()
var iris := Iris.new()
var mode := "cpu"
var last_pair := ["aurelio", "morvane"]
var last_tints := [0, 0]
var arcade: Arcade
var school := Training.school()   # la práctica de los retos, con sus propias condiciones
var fresh := false               # combate recién elegido: toca presentación
var place := "sala"              # escenario del combate en marcha
var net := Online.new()
var training := Training.new()   # opciones y grabación sobreviven al cambio de personaje
var queued: Array = []           # inicio online a la espera de que acabe la transición
var prev := [0, 0]
var prev_keys := {}


class Iris extends Control:
	## Cierre circular de los cortos animados clásicos.
	var r := 0.0
	var target := 800.0
	var center := Vector2(640, 380)
	var action := Callable()

	func go(at: Vector2, a: Callable) -> void:
		if action.is_valid():
			return
		center = at
		action = a
		target = 0.0

	## Remata al instante una transición a medias.
	func finish() -> void:
		if action.is_valid():
			var a := action
			action = Callable()
			target = 850.0
			a.call()

	func busy() -> bool:
		return action.is_valid()

	func _process(d: float) -> void:
		r = move_toward(r, target, d * 1900.0)
		if r <= 0.0 and action.is_valid():
			var a := action
			action = Callable()
			target = 850.0
			a.call()
		queue_redraw()

	func _draw() -> void:
		if r < 840.0:
			draw_arc(center, r + 800.0, 0, TAU, 72, Color("120c0f"), 1600.0)


func _ready() -> void:
	var ui := CanvasLayer.new()
	ui.layer = 20
	add_child(ui)
	ui.add_child(menu)
	ui.add_child(iris)
	menu.chosen.connect(_on_menu)
	var top := CanvasLayer.new()
	top.layer = 50
	add_child(top)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	film_mat.shader = load("res://shaders/retro_film.gdshader")
	rect.material = film_mat
	top.add_child(rect)
	Sfx.music("title")
	add_child(net)
	net.status.connect(func(t: String, good: bool) -> void:
		menu.net_text = t
		menu.net_good = good
		menu.net_address = net.address)
	net.joined.connect(_net_joined)
	net.picked.connect(_net_picked)
	net.start_match.connect(func(_s: int, a: int, b: int) -> void: queued = [a, b])
	net.to_select.connect(_net_select)
	net.voted.connect(func() -> void: menu.rival_waiting = true)
	net.left.connect(_net_left)


func _edge(k: Key) -> bool:
	var on := Input.is_physical_key_pressed(k)
	var e: bool = on and not prev_keys.get(k, false)
	prev_keys[k] = on
	return e


func _physics_process(_d: float) -> void:
	# Las flechas mueven los menús, salvo cuando son del segundo jugador al elegir.
	var arrows := not (menu.screen == "select" and menu.two_players and not menu.online)
	var now := [Controls.read_menu(0, arrows), Controls.read_menu(1, false)]
	var e := [now[0] & ~prev[0], now[1] & ~prev[1]]
	prev = now
	var enter := _edge(KEY_ENTER)
	var esc := _edge(KEY_ESCAPE)
	for p in Input.get_connected_joypads():
		var st := Input.is_joy_button_pressed(p, JOY_BUTTON_START)
		esc = esc or (st and not prev_keys.get("start%d" % p, false))
		prev_keys["start%d" % p] = st
	var f1 := _edge(KEY_F1)
	var f2 := _edge(KEY_F2)
	var f3 := _edge(KEY_F3)
	var lab := [_edge(KEY_F4), _edge(KEY_F5), _edge(KEY_F6), _edge(KEY_F7)]
	if _edge(KEY_F11):
		_toggle_fullscreen()
	if iris.busy():
		return
	if not queued.is_empty():
		last_pair = [Menu.ROSTER[queued[0]], Menu.ROSTER[queued[1]]]
		last_tints = [0, 1 if queued[0] == queued[1] else 0]
		fresh = true
		# Sin mensajes extra: los dos PCs deducen el mismo escenario de los personajes elegidos.
		place = Stage.NAMES.keys()[queued[(queued[0] + queued[1]) % 2]]
		queued = []
		iris.go(Vector2(640, 380), start_battle)
		return
	if menu.visible:
		menu.input(e[0], e[1], enter, esc)
	elif battle:
		if esc and not battle.over:
			# En online el combate sigue: solo se dejan de leer mis botones.
			battle.paused = mode != "online"
			battle.deaf = true
			menu.here = place
			menu.list_who = Menu.ROSTER.find(last_pair[net.side() if mode == "online" else 0])
			if mode == "training":
				menu.training = training
				menu.picks = [Menu.ROSTER.find(last_pair[0]), Menu.ROSTER.find(last_pair[1])]
			menu.training = school if mode == "trials" else training
			menu.open({"online": "net_pause", "training": "train", "trials": "trial_pause", "arcade": "arcade_pause"}.get(mode, "pause"))
		elif mode == "trials":
			_trial_keys(f1, f3, lab)
		elif battle.mode == "training":
			_training_keys(f1, f2, f3, lab)
		elif f1:
			battle.fx.show_boxes = not battle.fx.show_boxes


func _trial_keys(f1: bool, f3: bool, lab: Array) -> void:
	var t := school.trial
	if f1:
		school.opts.boxes = 1 - int(school.opts.boxes)
	if f3:
		battle.set_trial(t.index)
	if lab[0]: battle.set_trial(t.index - 1)
	if lab[1]: battle.set_trial(t.index, not t.demo_on)
	if lab[2]: battle.set_trial(t.index + 1)


func _training_keys(f1: bool, f2: bool, f3: bool, lab: Array) -> void:
	if f1:
		training.change("boxes", 1)
		battle.fx.show_boxes = training.opts.boxes == 1
	if f2:
		training.change("stance", 1)
	if f3:
		# Con una dirección pulsada, reinicia en esa esquina; con abajo, en el centro.
		var held := Controls.read(0)
		if held & Controls.LEFT: training.spot = -1
		elif held & Controls.RIGHT: training.spot = 1
		elif held & Controls.DOWN: training.spot = 0
		battle.reset_positions()
	if lab[0]:
		training.toggle_record()
		Sfx.play("ui_ok")
	if lab[1]:
		training.toggle_play()
		Sfx.play("ui_ok")
	if lab[2]: training.frozen = not training.frozen
	if lab[3] and training.frozen: battle.step_once = true
	if f1 or f2 or lab.has(true):
		battle.hud.step()


func _toggle_fullscreen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _on_menu(what: String, value: Variant) -> void:
	match what:
		"mode":
			mode = value
			menu.online = false
			menu.two_players = mode == "versus"
			menu.for_training = mode == "training"
			menu.for_trials = mode == "trials"
			menu.for_arcade = mode == "arcade"
			menu.picks = [0, 1]
			iris.go(Vector2(640, 380), func() -> void: menu.open("select"))
		"chaos":
			# value: dos jugadores
			_on_menu("mode", "chaos")
			menu.two_players = value
		"fight":
			last_pair = value
			last_tints = [menu.tint(0), menu.tint(1)]
			place = menu.pick_place(place)
			fresh = true
			iris.go(Vector2(640, 380), start_battle)
		"arcade_new":
			arcade = Arcade.new(value, menu.level)
			menu.arcade = arcade
			iris.go(Vector2(640, 380), func() -> void: menu.open("arcade"))
		"arcade_go":
			# value: es una continuación
			if value: arcade.continues += 1
			last_pair = [arcade.who, arcade.foe()]
			last_tints = [menu.tint(0), 1 if arcade.who == Arcade.PRIZE and arcade.at_boss() and menu.tint(0) == 0 else 0]
			place = arcade.stage()
			fresh = not value
			iris.go(Vector2(640, 380), start_battle)
		"trial":
			# El rival es siempre el mismo: así un reto mide igual para todos
			var who: String = Menu.ROSTER[menu.picks[0]]
			last_pair = [who, "aurelio"]
			last_tints = [menu.tint(0), 1 if who == "aurelio" and menu.tint(0) == 0 else 0]
			place = "sala"
			school.trial = Trial.new(who, value)
			fresh = false
			iris.go(Vector2(640, 380), start_battle)
		"trial_go":
			menu.visible = false
			battle.paused = false
			battle.deaf = false
			battle.set_trial(value[0], value[1])
		"trial_list":
			iris.go(Vector2(640, 380), func() -> void:
				_drop_battle()
				Sfx.music("title")
				menu.open("trials"))
		"resume":
			menu.visible = false
			battle.paused = false
			battle.deaf = false
		"restart": iris.go(Vector2(640, 420), start_battle)
		"train_chars":
			# Cambio de personaje al vuelo, sin salir del menú.
			last_pair = value
			last_tints = [menu.tint(0), menu.tint(1)]
			start_battle()
			battle.paused = true
			battle.deaf = true
			menu.visible = true
			battle._show()
		"place":
			place = value
			battle.set_place(place)
			Sfx.stage_music(place)
		"train_reset": battle.reset_positions()
		"select":
			iris.go(Vector2(640, 380), func() -> void:
				_drop_battle()
				Sfx.music("title")
				menu.open("select"))
		"title":
			iris.go(Vector2(640, 380), func() -> void:
				_drop_battle()
				Sfx.music("title")
				menu.open("title"))
		"quit": get_tree().quit()
		"fullscreen": _toggle_fullscreen()
		"net_host":
			menu.net_address = ""
			menu.net_text = ""
			menu.net_locals = Online.local_addresses()
			menu.open("hosting")
			net.host(value)
		"net_join": net.join(value)
		"net_cancel":
			net.close()
			menu.open("online")
		"net_pick": net.set_pick(menu.picks[net.side()], menu.locked[net.side()])
		"net_rematch": net.vote_rematch()
		"net_select": net.ask_select()
		"net_leave":
			net.close()
			_on_menu("title", null)


func _net_joined() -> void:
	mode = "online"
	menu.online = true
	menu.side = net.side()
	menu.two_players = true
	menu.picks = [0, 1]
	_net_select()


func _net_select() -> void:
	queued = []
	iris.finish()
	iris.go(Vector2(640, 380), func() -> void:
		_drop_battle()
		Sfx.music("title")
		net.roll = null
		menu.open("select")
		_net_picked()
		net.set_pick(menu.picks[net.side()], false))


func _net_picked() -> void:
	var r := 1 - net.side()
	menu.picks[r] = net.rival_pick
	menu.locked[r] = net.rival_locked


func _net_left(reason: String) -> void:
	queued = []
	menu.net_text = reason
	menu.net_good = false
	if menu.visible and menu.screen in ["joining", "hosting"]:
		return
	iris.finish()
	_drop_battle()
	Sfx.music("title")
	menu.open("notice")


func _drop_battle() -> void:
	if battle:
		battle.queue_free()
		battle = null
	film_mat.set_shader_parameter("drama", 0.0)


## Tras un combate del Arcade: siguiente rival, final o cuenta atrás para continuar.
func _arcade_result(w: int) -> void:
	arcade.ticks += battle.game.tick_no
	if w == 0:
		arcade.win()
	else:
		menu.quote = "" if w < 0 else Voces.win(battle.game.fighters[1].data.key, arcade.who)
	iris.go(Vector2(640, 380), func() -> void:
		_drop_battle()
		if w != 0:
			Sfx.music("title")
			menu.open("continue")
		elif arcade.over():
			Sfx.music("final")
			menu.open("ending")
		else:
			Sfx.music("title")
			menu.open("arcade"))


func start_battle() -> void:
	_drop_battle()
	menu.visible = false
	battle = Battle.new()
	battle.film = film_mat
	if mode in ["training", "trials"]:
		training.frozen = false
		battle.training = school if mode == "trials" else training
	add_child(battle)
	if mode == "chaos":
		battle.game.chaos = true
		battle.game.chaos_seed = randi() & 0x7FFFFFFF
	battle.start(last_pair[0], last_pair[1], {"trials": "training", "arcade": "cpu", "chaos": "versus" if menu.two_players else "cpu"}.get(mode, mode), arcade.level() if mode == "arcade" else menu.level, place, fresh, last_tints)
	fresh = false
	battle.finished.connect(_on_finished)
	if mode == "online":
		net.roll = battle.go_online(net.side())
		battle.hud.my_side = net.side()
		menu.waiting = false
		menu.rival_waiting = false
	Sfx.stage_music(place)


func _on_finished(w: int) -> void:
	if mode == "arcade":
		_arcade_result(w)
		return
	menu.winner_name = "EMPATE" if w < 0 else "GANA " + battle.game.fighters[w].data.display_name
	menu.winner_key = "" if w < 0 else battle.game.fighters[w].data.key
	menu.winner_palette = battle.paint(maxi(w, 0))
	if mode == "chaos" and w >= 0:
		# Con los papeles cambiados, el nombre del personaje no diría quién ha ganado
		menu.winner_name = "GANA EL JUGADOR %d" % (w + 1) if menu.two_players else ("¡HAS GANADO!" if w == 0 else "GANA LA CPU")
	menu.quote = "" if w < 0 else Voces.win(menu.winner_key, battle.game.fighters[1 - w].data.key)
	menu.open("result")
