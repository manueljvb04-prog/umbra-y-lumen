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
var tower: Torre
var tutor := Training.school()   # la clase de El Ensayo
var last_tape: Grabacion         # la del último combate
var after_scene := func() -> void: pass   # qué viene detrás de la escena en marcha
var tape_from := "replays"       # a qué pantalla se vuelve al dejar de verla
var school := Training.school()   # la práctica de los retos, con sus propias condiciones
var fresh := false               # combate recién elegido: toca presentación
var place := "sala"              # escenario del combate en marcha
var net := Online.new()
var training := Training.new()   # las opciones sobreviven al cambio de personaje
const BORED := 1500              # 25 segundos sin tocar nada en la portada
var stirred := false             # alguien acaba de pulsar algo
var idle := 0                    # frames que lleva la portada sola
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
	ui.add_child(Aviso.new())
	Trofeos.catch_up()
	menu.chosen.connect(_on_menu)
	var top := CanvasLayer.new()
	top.layer = 50
	add_child(top)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	film_mat.shader = load("res://shaders/retro_film.gdshader")
	rect.material = film_mat
	Acceso.film(film_mat)
	if not Acceso.warned(): menu.open("warning")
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


## Solo pulsaciones nuevas: un stick con holgura o un gatillo a medias no cuentan.
func _input(e: InputEvent) -> void:
	if (e is InputEventKey or e is InputEventJoypadButton or e is InputEventMouseButton) and e.is_pressed() and not e.is_echo(): stirred = true


var prev_lab := 0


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
	# Lo mismo que F3, F4 y F5, desde el mando y solo practicando
	var held_lab := Controls.read_lab()
	var pad_lab: int = held_lab & ~prev_lab
	prev_lab = held_lab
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
	var touched: bool = stirred or e[0] | e[1] != 0 or enter or esc
	stirred = false
	if mode == "demo" and battle:
		if touched: _end_show()
		return
	idle = idle + 1 if menu.visible and menu.screen == "title" and not touched else 0
	# Parpadeos y temblores que nadie ha pedido: con el movimiento reducido, no
	if idle > BORED and not Acceso.still():
		_show_off()
		return
	if menu.visible:
		menu.input(e[0], e[1], enter, esc)
	elif battle:
		if battle.play:
			_replay_keys(e[0] | e[1], enter, esc)
		elif esc and not battle.over:
			# En online el combate sigue: solo se dejan de leer mis botones.
			battle.paused = mode != "online"
			battle.deaf = true
			menu.here = place
			menu.list_who = Menu.ROSTER.find(last_pair[net.side() if mode == "online" else 0])
			if mode == "training":
				menu.training = training
				menu.picks = [Menu.ROSTER.find(last_pair[0]), Menu.ROSTER.find(last_pair[1])]
			menu.training = {"trials": school, "tutorial": tutor}.get(mode, training)
			menu.open({"online": "net_pause", "training": "train", "trials": "trial_pause", "arcade": "arcade_pause", "tower": "tower_pause", "tutorial": "lesson_pause"}.get(mode, "pause"))
		elif mode == "trials":
			_trial_keys(f1, f3, lab)
		elif mode == "tutorial":
			var now_ := tutor.ensayo.index
			if f3: battle.set_lesson(now_)
			if lab[0]: battle.set_lesson(now_ - 1)
			if lab[2]: battle.set_lesson(now_ + 1)
		elif battle.mode == "training":
			lab[0] = lab[0] or bool(pad_lab & Controls.TAPE)
			lab[1] = lab[1] or (bool(pad_lab & Controls.LOOP) and not lab[0])
			_training_keys(f1, f2, f3 or bool(pad_lab & Controls.RESET), lab)
		elif f1:
			battle.fx.show_boxes = not battle.fx.show_boxes


## Modo exhibición: si nadie toca nada, la máquina echa un combate a un asalto.
func _show_off() -> void:
	idle = 0
	var pool := range(Menu.ROSTER.size()).filter(func(k: int) -> bool: return not menu.shut(k)).map(func(k: int) -> String: return Menu.ROSTER[k])
	pool.shuffle()
	mode = "demo"
	last_pair = [pool[0], pool[1]]
	last_tints = [0, 0]
	place = Stage.NAMES.keys()[Menu.ROSTER.find(pool[randi() % 2])]
	fresh = true
	iris.go(Vector2(640, 380), start_battle)


func _end_show() -> void:
	iris.go(Vector2(640, 380), func() -> void:
		_drop_battle()
		mode = "cpu"
		Sfx.music("title")
		menu.open("title"))


func _replay_keys(e: int, enter: bool, esc: bool) -> void:
	var p := battle.play
	var at := battle.game.tick_no
	if esc or e & Controls.H:
		var back := tape_from
		iris.go(Vector2(640, 380), func() -> void:
			_drop_battle()
			Sfx.music("title")
			menu.open(back))
		return
	if enter or e & Controls.L:
		if p.ended: _start_replay(p.tape)
		else: p.playing = not p.playing
	elif e & Controls.M: p.clean = not p.clean
	elif e & Controls.DASH:
		p.playing = false
		battle._beat()
	elif e & Controls.UP: p.turn_speed(1)
	elif e & Controls.DOWN: p.turn_speed(-1)
	elif e & Controls.RIGHT: battle.seek(at + 300)
	elif e & Controls.LEFT: _start_replay(p.tape, maxi(0, at - 300), p)


## Pone una repetición. Para ir hacia atrás se vuelve a montar y se juega deprisa hasta ahí.
func _start_replay(t: Grabacion, at := 0, old: ReplayHud = null) -> void:
	var p := ReplayHud.new()
	if old:
		p.playing = old.playing
		p.speed = old.speed
		p.clean = old.clean
	_drop_battle()
	menu.visible = false
	t.rewind()
	p.tape = t
	battle = Battle.new()
	battle.film = film_mat
	battle.play = p
	battle.game.chaos = t.info.chaos
	battle.game.chaos_seed = t.info.seed
	battle.tower = t.info.get("tower", {}).duplicate(true)
	add_child(battle)
	battle.start(t.info.a, t.info.b, "replay", 1, t.info.place, t.info.grand, t.info.tints)
	if at > 0: battle.seek(at)
	Sfx.stage_music(t.info.place)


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
		# Con izquierda o derecha pulsada, cambia de hueco en vez de grabar
		var way := Controls.read(0) & (Controls.LEFT | Controls.RIGHT)
		if way and training.tape_mode != Training.Tape.RECORD: training.step_slot(1 if way & Controls.RIGHT else -1)
		else: training.toggle_record()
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
			menu.for_tower = mode == "tower"
			menu.picks = [0, 1]
			iris.go(Vector2(640, 380), func() -> void: menu.open("select"))
		"chaos":
			# value: dos jugadores
			_on_menu("mode", "chaos")
			menu.two_players = value
		"tutorial":
			mode = "tutorial"
			menu.online = false
			last_pair = ["aurelio", "filomena"]
			last_tints = [0, 0]
			place = "teatro"
			fresh = false
			tutor.opts.inputs = 0
			tutor.ensayo = Ensayo.new()
			iris.go(Vector2(640, 380), func() -> void:
				start_battle()
				battle.set_lesson(0))
		"lesson":
			menu.visible = false
			battle.paused = false
			battle.deaf = false
			battle.set_lesson(value)
		"replay":
			tape_from = menu.screen
			iris.go(Vector2(640, 380), func() -> void: _start_replay(value))
		"press_next":
			iris.go(Vector2(640, 380), func() -> void:
				_drop_battle()
				if arcade.chapter() == "after":
					_tell(_arcade_map, true)
					return
				_arcade_map())
		"scene_done": iris.go(Vector2(640, 380), after_scene)
		"story":
			var who_: String = Menu.ROSTER[value / 3]
			var part_: String = Historias.PARTS[value % 3]
			after_scene = func() -> void:
				Sfx.music("title")
				menu.open("stories")
				menu.index = value
			iris.go(Vector2(640, 380), func() -> void:
				Sfx.stage_music(Historias.place(who_, part_))
				menu.play_scene(who_, part_))
		"fight":
			last_pair = value
			last_tints = [menu.tint(0), menu.tint(1)]
			place = menu.pick_place()
			fresh = true
			iris.go(Vector2(640, 380), start_battle)
		"arcade_new":
			arcade = Arcade.new(value, menu.level)
			menu.arcade = arcade
			iris.go(Vector2(640, 380), func() -> void: menu.open("arcade"))
		"arcade_go":
			# value: es una continuación
			if value: arcade.continues += 1
			elif arcade.chapter() != "":
				_tell(func() -> void: _on_menu("arcade_go", false))
				return
			last_pair = [arcade.who, arcade.foe()]
			last_tints = [menu.tint(0), 1 if arcade.who == Arcade.PRIZE and arcade.at_boss() and menu.tint(0) == 0 else 0]
			place = arcade.stage()
			fresh = not value
			iris.go(Vector2(640, 380), start_battle)
		"tower_new", "tower_resume":
			mode = "tower"
			tower = Torre.start(value, menu.tint(0)) if what == "tower_new" else Torre.resume()
			if tower == null: return
			menu.tower = tower
			menu.picks[0] = Menu.ROSTER.find(tower.who)
			tower.save()
			iris.go(Vector2(640, 380), func() -> void:
				_drop_battle()
				Sfx.music("title")
				menu.open("tower_pick" if not tower.offers.is_empty() else ("tower_visit" if not tower.visit.is_empty() else "tower_map")))
		"tower_go":
			last_pair = [tower.who, tower.foe.key]
			last_tints = [tower.tint, tower.foe.tint]
			place = tower.place()
			fresh = tower.foe.kind == "boss"
			iris.go(Vector2(640, 380), start_battle)
		"tower_quit": _tower_fall(1, true)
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
		"film": Acceso.film(film_mat)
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


func _arcade_map() -> void:
	Sfx.music("final" if arcade.over() else "title")
	menu.open("ending" if arcade.over() else "arcade")


## Cuenta el capítulo que toca y, al acabar, sigue con lo que hubiera pendiente.
func _tell(then: Callable, now := false) -> void:
	var part := arcade.chapter()
	arcade.told[part] = true
	after_scene = then
	var go := func() -> void:
		Sfx.stage_music(Historias.place(arcade.who, part))
		menu.play_scene(arcade.who, part, menu.tint(0))
	if now: go.call()
	else: iris.go(Vector2(640, 380), go)


## Tras un combate del Arcade: siguiente rival, final o cuenta atrás para continuar.
func _arcade_result(w: int) -> void:
	arcade.ticks += battle.game.tick_no
	if w == 0:
		arcade.win()
	else:
		menu.quote = "" if w < 0 else Voces.win(battle.game.fighters[1].data.key, arcade.who)
	if w == 0:
		if arcade.over(): Trofeos.arcade(arcade)
		_press(w)
		menu.open("press")
		return
	iris.go(Vector2(640, 380), func() -> void:
		_drop_battle()
		Sfx.music("title")
		menu.open("continue"))


## Piso superado: a elegir mejora.
func _tower_up() -> void:
	tower.ticks += battle.game.tick_no
	tower.combo = maxi(tower.combo, battle.cron.best_combo[0])
	tower.win(battle.game)
	tower.save()
	Trofeos.tower(tower)
	iris.go(Vector2(640, 380), func() -> void:
		_drop_battle()
		Sfx.music("title")
		menu.open("tower_pick"))


## Se acabó la subida, por K.O. o por rendirse. La Gaceta publica la necrológica.
func _tower_fall(w: int, quit := false) -> void:
	tower.ticks += battle.game.tick_no
	tower.combo = maxi(tower.combo, battle.cron.best_combo[0])
	tower.best(tower.who, tower.floor_)
	Torre.forget()
	var foe_: Fighter = battle.game.fighters[1]
	menu.note = ""
	menu.paper.show_news(Prensa.obituary(tower, foe_.data.key, quit), "" if quit else Voces.win(foe_.data.key, tower.who if tower.who != Arcade.PRIZE else "lumen"))
	Hemeroteca.archive(menu.paper.news, menu.paper.quote, menu.paper.number)
	var all := Grabacion.list() if not quit else []
	last_tape = all[0] if not all.is_empty() and all[0].info.has("tower") else null
	menu.last_tape = last_tape
	battle.paused = true
	film_mat.set_shader_parameter("drama", 0.0)
	menu.visible = true
	menu.open("tower_end")


## Cierra la edición: el periódico cuenta el combate que acaba de terminar.
func _press(w: int) -> void:
	var c := battle.cron if battle.cron else Cronica.new()
	var f := c.facts(battle.game, w)
	menu.note = ""
	menu.paper.show_news(Prensa.write(f), "" if w < 0 else Voces.win(f.g, f.p))
	Hemeroteca.archive(menu.paper.news, menu.paper.quote, menu.paper.number)
	var all := Grabacion.list() if battle.cron and mode != "online" else []
	last_tape = all[0] if not all.is_empty() else null
	menu.last_tape = last_tape


func start_battle() -> void:
	_drop_battle()
	menu.visible = false
	battle = Battle.new()
	battle.film = film_mat
	if mode in ["training", "trials", "tutorial"]:
		training.frozen = false
		battle.training = {"trials": school, "tutorial": tutor}.get(mode, training)
	if mode == "tower": battle.tower = tower.setup()
	if mode == "demo": battle.game.need = 1
	add_child(battle)
	if mode == "chaos":
		battle.game.chaos = true
		battle.game.chaos_seed = randi() & 0x7FFFFFFF
	battle.start(last_pair[0], last_pair[1], {"trials": "training", "tutorial": "training", "arcade": "cpu", "tower": "cpu", "chaos": "versus" if menu.two_players else "cpu"}.get(mode, mode), arcade.level() if mode == "arcade" else (int(tower.foe.level) if mode == "tower" else (2 if mode == "demo" else menu.level)), place, fresh, last_tints)
	fresh = false
	battle.finished.connect(_on_finished)
	if mode == "online":
		net.roll = battle.go_online(net.side())
		battle.hud.my_side = net.side()
		menu.waiting = false
		menu.rival_waiting = false
	Sfx.stage_music(place)


func _on_finished(w: int) -> void:
	if mode == "demo":
		_end_show()
		return
	if mode == "tutorial":
		iris.go(Vector2(640, 380), func() -> void:
			_drop_battle()
			Sfx.music("title")
			menu.open("learn"))
		return
	if mode == "arcade":
		_arcade_result(w)
		return
	if mode == "tower":
		if w == 0: _tower_up()
		else: _tower_fall(w)
		return
	menu.winner_name = "EMPATE" if w < 0 else "GANA " + battle.game.fighters[w].data.display_name
	menu.winner_key = "" if w < 0 else battle.game.fighters[w].data.key
	menu.winner_palette = battle.paint(maxi(w, 0))
	if mode == "chaos" and w >= 0:
		# Con los papeles cambiados, el nombre del personaje no diría quién ha ganado
		menu.winner_name = "GANA EL JUGADOR %d" % (w + 1) if menu.two_players else ("¡HAS GANADO!" if w == 0 else "GANA LA CPU")
	_press(w)
	menu.open("result")
