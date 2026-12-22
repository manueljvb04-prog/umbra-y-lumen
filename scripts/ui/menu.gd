class_name Menu
extends Control
## Portada, selección de personaje, pausa y ayuda. Main decide qué pantalla toca.

signal chosen(what: String, value: Variant)

const ROSTER := ["aurelio", "morvane", "salitre", "voltia", "toki", "osario", "flambe", "kaze", "filomena"]
const PER_ROW := 5
const DIRS := Controls.LEFT | Controls.RIGHT | Controls.UP | Controls.DOWN
const VOLUMES := [["VOLUMEN GENERAL", "general"], ["MÚSICA", "musica"], ["EFECTOS", "efectos"]]
const COLUMNS := ["TECLADO · JUGADOR 1", "TECLADO · JUGADOR 2", "MANDO · JUGADOR 1", "MANDO · JUGADOR 2"]
const LEVELS := ["FÁCIL", "NORMAL", "DIFÍCIL"]

var screen := "title"
var back_screen := "title"
var index := 0
var level := 1
var clock := 0
var picks := [0, 1]
var locked := [false, false]
var two_players := false
var for_training := false
var for_trials := false          # se elige solo un personaje y luego su reto
var tints := [{}, {}]            # color preferido de cada jugador para cada personaje
var heard := 0                   # frames con el mismo escenario señalado
var list_who := 0
var chars: Array[CharacterData] = []
var winner_name := ""
var winner_key := ""
var winner_palette := 0
var quote := ""                  # frase de victoria
var online := false              # selección compartida con el otro PC
var side := 0                    # qué jugador soy en online
var net_text := ""
var net_good := true
var net_address := ""
var net_locals: Array[String] = []
var typed := ""
var column := 0                  # tabla de controles que se está editando
var listening := false           # esperando la tecla o el botón nuevo
var cool := 0                    # frames sin leer nada tras asignar
var training: Training
var home := "title"              # a dónde vuelven los ajustes
var waiting := false             # ya he votado revancha
var rival_waiting := false
# Escenario preferido: 0 = al azar; después, los de Stage.NAMES. La práctica recuerda el suyo.
var place := 0
var lab_place := Stage.NAMES.size()
var here := "sala"               # el del combate en marcha
var preview := Preview.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k: String in ROSTER:
		chars.append(CharacterData.load_by_key(k))
	place = _recall("combate", "")
	lab_place = _recall("entrenamiento", "sala")
	for p in 2:
		for k: String in ROSTER:
			tints[p][k] = clampi(int(Prefs.read("colores%d" % p, k, 0)), 0, Paletas.COUNT - 1)
	preview.cast.paint = _preview_cast
	add_child(preview)


## Paleta que lleva cada jugador. Si los dos coinciden en todo, el segundo coge la siguiente.
func tint(p: int) -> int:
	var same: bool = picks[0] == picks[1]
	if online:
		return 1 if p == 1 and same else 0
	var t: int = tints[p][ROSTER[picks[p]]]
	return (t + 1) % Paletas.COUNT if p == 1 and same and t == tint(0) else t


func turn_tint(p: int) -> void:
	var k: String = ROSTER[picks[p]]
	tints[p][k] = (tint(p) + 1) % Paletas.COUNT
	if p == 1 and picks[0] == picks[1] and tints[1][k] == tint(0):
		tints[p][k] = (tints[p][k] + 1) % Paletas.COUNT
	Prefs.write("colores%d" % p, k, tints[p][k])
	Sfx.play("ui_move", 1.3)


## Los ajustes guardan el nombre del escenario, no su número: así añadir uno no los mueve.
func _recall(section: String, default: String) -> int:
	var v: Variant = Prefs.read(section, "escenario", default)
	if v is int:      # la 0.5.1 guardaba el número, con la sala blanca en el 8
		v = "sala" if v == 8 else ("" if v <= 0 else Stage.NAMES.keys()[mini(v, 7) - 1])
	return Stage.NAMES.keys().find(v) + 1


func _remember(section: String, slot: int) -> void:
	Prefs.write(section, "escenario", "" if slot == 0 else Stage.NAMES.keys()[slot - 1])


func open(s: String) -> void:
	if s in ["moves", "controls"]:
		back_screen = screen
	screen = s
	index = 0
	if s == "select":
		locked = [false, false]
	elif s == "stage":
		index = _slot()
	elif s == "trials":
		# El primero que falte por hacer
		var who: String = ROSTER[picks[0]]
		while index < Trials.LIST[who].size() - 1 and Trial.solved(who, index): index += 1
	visible = true
	queue_redraw()


func items() -> Array:
	match screen:
		"title": return ["1 JUGADOR", "2 JUGADORES", "ENTRENAMIENTO", "RETOS DE COMBOS", "JUGAR ONLINE", "DIFICULTAD: " + LEVELS[level], "AJUSTES", "SALIR"]
		"settings": return ["VOLUMEN GENERAL", "MÚSICA", "EFECTOS", "CAMBIAR CONTROLES", "CÓMO SE JUEGA",
			"PANTALLA COMPLETA: " + ("SÍ" if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else "NO"), "VOLVER"]
		"train":
			var list: Array = ["MI PERSONAJE", "RIVAL"]
			for o: Array in Training.OPTIONS: list.append(o[1])
			return list + ["ESCENARIO", "CONTINUAR", "MOVIMIENTOS", "AJUSTES", "MENÚ PRINCIPAL"]
		"remap":
			var rows: Array = [COLUMNS[column]]
			for a: int in Controls.ACTIONS: rows.append(Controls.ACTION_NAMES[a])
			return rows + ["RESTAURAR ESTA TABLA", "VOLVER"]
		"online": return ["CREAR PARTIDA POR INTERNET", "CREAR PARTIDA EN RED LOCAL O VPN", "UNIRSE A UNA PARTIDA", "VOLVER"]
		"trials": return Trials.LIST[ROSTER[picks[0]]].map(func(t: Dictionary) -> String: return t.name)
		"trial_pause": return ["CONTINUAR", "VER DEMOSTRACIÓN", "RETO:  ‹  %d DE %d  ›" % [training.trial.index + 1, Trials.LIST[training.trial.key].size()], "MOVIMIENTOS", "AJUSTES", "ELEGIR OTRO RETO", "MENÚ PRINCIPAL"]
		"net_pause": return ["CONTINUAR", "MOVIMIENTOS", "AJUSTES", "ABANDONAR"]
		"notice": return ["VOLVER"]
		"pause": return ["CONTINUAR", "MOVIMIENTOS", "AJUSTES", "ESCENARIO:  ‹  " + Stage.NAMES[here].to_upper() + "  ›", "REINICIAR", "MENÚ PRINCIPAL"]
		"result": return ["REVANCHA", "CAMBIAR PERSONAJE", "MENÚ PRINCIPAL"]
	return []


## edges: botones recién pulsados de cada jugador.
func input(e1: int, e2: int, enter: bool, esc: bool) -> void:
	if listening or cool > 0:
		return
	var any := e1 | e2
	var yes := enter or bool(any & Controls.L)
	var no := esc or bool(any & Controls.H)
	if screen == "select":
		_select_input(e1, e2, enter, no)
		return
	if screen == "stage":
		_stage_input(any, yes, no)
		return
	if screen in ["hosting", "joining"]:
		# Aquí se escribe: las letras no cuentan como botones.
		if esc:
			Sfx.play("ui_move")
			chosen.emit("net_cancel", null)
		elif enter and screen == "joining" and typed != "":
			Sfx.play("ui_ok")
			chosen.emit("net_join", typed)
		return
	if screen in ["moves", "controls"]:
		if any & (Controls.LEFT | Controls.RIGHT) and screen == "moves":
			list_who = posmod(list_who + (1 if any & Controls.RIGHT else -1), ROSTER.size())
			Sfx.play("ui_move")
		if yes or no:
			Sfx.play("ui_ok")
			var to := back_screen
			open(to)
		return
	var n := items().size()
	if any & Controls.DOWN:
		index = (index + 1) % n
		Sfx.play("ui_move")
	if any & Controls.UP:
		index = (index - 1 + n) % n
		Sfx.play("ui_move")
	var turn := int(bool(any & Controls.RIGHT)) - int(bool(any & Controls.LEFT))
	if screen == "train" and index < 2 and any & Controls.M:
		turn_tint(index)
		chosen.emit("train_chars", [ROSTER[picks[0]], ROSTER[picks[1]]])
		return
	if screen == "trial_pause" and index == 2 and (turn != 0 or yes):
		chosen.emit("trial_go", [training.trial.index + (turn if turn != 0 else 1), false])
		return
	if no and screen == "trials":
		Sfx.play("ui_move")
		open("select")
		return
	if screen == "title" and index == 5 and (turn != 0 or yes):
		level = posmod(level + (turn if turn != 0 else 1), 3)
		Sfx.play("ui_move")
		return
	if screen == "pause" and index == 3 and (turn != 0 or yes):
		_change_here(turn if turn != 0 else 1)
		return
	if screen == "settings" and _settings_input(turn, yes, no):
		return
	if screen == "remap" and _remap_input(turn, yes, no):
		return
	if screen == "train":
		_train_input(turn, yes, no)
		return
	if no and screen == "online":
		open("title")
		return
	if no and screen == "net_pause":
		chosen.emit("resume", null)
		return
	if no and screen in ["pause", "trial_pause"]:
		chosen.emit("resume", null)
		return
	if not yes:
		return
	Sfx.play("ui_ok")
	match screen:
		"title":
			match index:
				0: chosen.emit("mode", "cpu")
				1: chosen.emit("mode", "versus")
				2: chosen.emit("mode", "training")
				3: chosen.emit("mode", "trials")
				4: open("online")
				6: _open_settings()
				7: chosen.emit("quit", null)
		"online":
			match index:
				0: chosen.emit("net_host", true)
				1: chosen.emit("net_host", false)
				2:
					net_text = ""
					open("joining")
				3: open("title")
		"net_pause":
			match index:
				0: chosen.emit("resume", null)
				1: open("moves")
				2: _open_settings()
				3: chosen.emit("net_leave", null)
		"notice": chosen.emit("title", null)
		"trials": chosen.emit("trial", index)
		"trial_pause":
			match index:
				0: chosen.emit("resume", null)
				1: chosen.emit("trial_go", [training.trial.index, true])
				3:
					list_who = ROSTER.find(training.trial.key)
					open("moves")
				4: _open_settings()
				5: chosen.emit("trial_list", null)
				6: chosen.emit("title", null)
		"pause":
			match index:
				0: chosen.emit("resume", null)
				1: open("moves")
				2: _open_settings()
				4: chosen.emit("restart", null)
				5: chosen.emit("title", null)
		"result":
			if online:
				if index == 0:
					waiting = true
				chosen.emit(["net_rematch", "net_select", "net_leave"][index], null)
			else:
				chosen.emit(["restart", "select", "title"][index], null)


func _open_settings() -> void:
	home = screen
	open("settings")


func _settings_input(turn: int, yes: bool, no: bool) -> bool:
	if index < 3 and turn != 0:
		var k: String = VOLUMES[index][1]
		Sfx.set_level(k, Sfx.levels[k] + turn)
		Sfx.play("hit2" if k == "efectos" else "ui_ok")
		return true
	if no or (yes and index == 6):
		Sfx.play("ui_ok")
		open(home)
		return true
	if yes:
		match index:
			3: open("remap")
			4: open("controls")
			5: chosen.emit("fullscreen", null)
		Sfx.play("ui_ok")
	return true


func _train_input(turn: int, yes: bool, no: bool) -> void:
	var first := 2 + Training.OPTIONS.size()
	if no:
		chosen.emit("resume", null)
	elif index < 2:
		if turn != 0 or yes:
			picks[index] = posmod(picks[index] + (turn if turn != 0 else 1), ROSTER.size())
			Sfx.play("ui_move")
			chosen.emit("train_chars", [ROSTER[picks[0]], ROSTER[picks[1]]])
	elif index < first:
		if turn != 0 or yes:
			training.change(Training.OPTIONS[index - 2][0], turn if turn != 0 else 1)
			Sfx.play("ui_move")
	elif index == first:
		if turn != 0 or yes:
			_change_here(turn if turn != 0 else 1)
			lab_place = Stage.NAMES.keys().find(here) + 1
			_remember("entrenamiento", lab_place)
	elif yes:
		Sfx.play("ui_ok")
		match index - first - 1:
			0: chosen.emit("resume", null)
			1:
				list_who = picks[0]
				open("moves")
			2: _open_settings()
			3: chosen.emit("title", null)


func _remap_input(turn: int, yes: bool, no: bool) -> bool:
	var n := items().size()
	if index == 0 and (turn != 0 or yes):
		column = posmod(column + (turn if turn != 0 else 1), COLUMNS.size())
		Sfx.play("ui_move")
	elif no or (yes and index == n - 1):
		Sfx.play("ui_ok")
		open("settings")
		index = 3
	elif yes and index == n - 2:
		Controls.reset_binds(column)
		Sfx.play("ink")
	elif yes:
		listening = true
		Sfx.play("ui_ok")
	return true


## Recoge la tecla, el botón o el gatillo que se va a asignar.
func _capture(e: InputEvent) -> void:
	var code := -1
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE:
			listening = false
			cool = 12
			return
		if column >= 2 or e.physical_keycode in Controls.RESERVED:
			return
		code = e.physical_keycode
	elif column >= 2 and e is InputEventJoypadButton and e.pressed and e.button_index != JOY_BUTTON_START:
		code = e.button_index
	elif column >= 2 and e is InputEventJoypadMotion and e.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT] and e.axis_value > 0.6:
		code = Controls.AXIS + e.axis
	if code < 0:
		return
	Controls.rebind(column, Controls.ACTIONS[index - 1], code)
	listening = false
	cool = 12
	Sfx.play("bell", 1.4, -6.0)


## Escritura de la dirección: números, punto, dos puntos y pegar.
func _input(e: InputEvent) -> void:
	if visible and listening:
		_capture(e)
		get_viewport().set_input_as_handled()
		return
	if not (visible and e is InputEventKey and e.pressed):
		return
	if screen == "hosting" and e.keycode == KEY_C and net_address != "":
		DisplayServer.clipboard_set(net_address)
		net_text = "Dirección copiada: envíasela a tu rival"
		return
	if screen != "joining":
		return
	if e.keycode == KEY_BACKSPACE:
		typed = typed.left(-1)
	elif e.keycode == KEY_V and e.ctrl_pressed:
		typed = ""
		for ch in DisplayServer.clipboard_get().strip_edges():
			if ch in "0123456789.:": typed += ch
		typed = typed.left(21)
	elif e.unicode > 0 and char(e.unicode) in "0123456789.:" and typed.length() < 21:
		typed += char(e.unicode)


## Online: solo muevo mi cursor; el del rival llega por la red.
func _net_select_input(e: int, enter: bool, no: bool) -> void:
	if no:
		Sfx.play("ui_move")
		if locked[side]:
			locked[side] = false
			chosen.emit("net_pick", null)
		else:
			chosen.emit("net_leave", null)
	elif not locked[side]:
		if e & DIRS:
			picks[side] = _roam(picks[side], e)
			Sfx.play("ui_move")
			chosen.emit("net_pick", null)
		if enter or e & Controls.L:
			locked[side] = true
			Sfx.play("ui_ok")
			chosen.emit("net_pick", null)


func _slot() -> int:
	return lab_place if for_training else place


## Pasa al escenario siguiente o al anterior sin parar el combate.
func _change_here(turn: int) -> void:
	var all: Array = Stage.NAMES.keys()
	here = all[posmod(all.find(here) + turn, all.size())]
	Sfx.play("ui_move")
	chosen.emit("place", here)


func _stage_input(any: int, yes: bool, no: bool) -> void:
	var turn := int(bool(any & (Controls.DOWN | Controls.RIGHT))) - int(bool(any & (Controls.UP | Controls.LEFT)))
	if no:
		Sfx.play("ui_move")
		Sfx.music("title")
		open("select")
	elif yes:
		Sfx.play("ui_ok")
		if for_training: lab_place = index
		else: place = index
		_remember("entrenamiento" if for_training else "combate", index)
		chosen.emit("fight", [ROSTER[picks[0]], ROSTER[picks[1]]])
	elif turn != 0:
		index = posmod(index + turn, Stage.NAMES.size() + 1)
		Sfx.play("ui_move")


## Escenario elegido. Al azar nunca repite el anterior ni sale la sala de pruebas.
func pick_place(last: String) -> String:
	var all: Array = Stage.NAMES.keys()
	if _slot() > 0:
		return all[_slot() - 1]
	var pool := all.filter(func(k: String) -> bool: return k != last and k != "sala")
	return pool[randi() % pool.size()]


func _select_input(e1: int, e2: int, enter: bool, no: bool) -> void:
	if online:
		_net_select_input(e1, enter, no)
		return
	# Con un solo jugador, P1 elige primero el suyo y luego el rival.
	var turns := [[0, e1], [1, e2]] if two_players else [[1 if locked[0] and not for_trials else 0, e1 | e2]]
	if no:
		Sfx.play("ui_move")
		if locked[1]: locked[1] = false
		elif locked[0]: locked[0] = false
		else: chosen.emit("title", null)
		return
	for t: Array in turns:
		var p: int = t[0]
		if locked[p]:
			continue
		if t[1] & DIRS:
			picks[p] = _roam(picks[p], t[1])
			Sfx.play("ui_move")
		if t[1] & Controls.M:
			turn_tint(p)
		if t[1] & Controls.L or (enter and p == (1 if locked[0] else 0)):
			locked[p] = true
			Sfx.play("ui_ok")
			break
	if for_trials and locked[0]:
		open("trials")
	elif locked[0] and locked[1]:
		open("stage")


func _process(_d: float) -> void:
	if visible:
		clock += 1
		cool = maxi(0, cool - 1)
		if screen == "stage":
			# Al azar: la vista previa va saltando de uno a otro
			var k := index - 1 if index > 0 else (clock / 45) % ROSTER.size()
			var id: String = Stage.NAMES.keys()[k]
			heard = heard + 1 if preview.id == id else 0
			preview.show_place(id)
			# Si te paras en uno, suena su música
			if index > 0 and heard == 24: Sfx.stage_music(id)
			preview.step()
		queue_redraw()


func _draw() -> void:
	match screen:
		"title": _title()
		"select": _select()
		"stage": _stage()
		"trials": _trials()
		"trial_pause": _panel_list("RETO", 760)
		"pause": _panel_list("PAUSA", 820)
		"result":
			_panel_list(winner_name, 760)
			if quote != "":
				_quote()
			if online and (waiting or rival_waiting):
				Ink.text_center(self, Vector2(640, 560), "Esperando a tu rival…" if waiting else "Tu rival quiere la revancha", 24, Ink.GOLD, 8, Ink.body())
		"moves": _moves()
		"controls": _controls()
		"online": _online()
		"settings": _settings()
		"remap": _remap()
		"train": _train()
		"hosting": _hosting()
		"joining": _joining()
		"net_pause": _panel_list("PARTIDA ONLINE", 520)
		"notice": _notice()


func _fighter(k: int, at: Vector2, facing: int, size_: float, anim: String, palette := 0, c: CanvasItem = null) -> void:
	if c == null:
		c = self
	var cd := chars[k]
	var p := Puppet.new(c, cd, palette)
	var keys: Array = cd.anims[anim].keys
	var pose: Dictionary = keys[0][1]
	if anim == "idle":
		var tt := fposmod(float(clock) / 1.0, 44.0)
		tt = floorf(tt / 3.0) * 3.0
		pose = FighterView.mix(keys[0][1], keys[1][1], 0.5 - 0.5 * cos(tt / 44.0 * TAU))
	var x := p.body_xform(pose, at, facing, size_)
	if not cd.key in ["salitre", "voltia", "toki", "osario", "flambe", "kaze", "filomena"]:
		# Capa sencilla para las poses de menú
		c.draw_set_transform_matrix(x)
		var sh := p.shoulder(pose)
		var w := sin(clock * 0.05) * 7.0
		var dark := cd.key == "morvane"
		var hem: Array = [Vector2(-62 + w, 104), Vector2(-46 + w, 116), Vector2(-28 + w, 106), Vector2(-10 + w, 116), Vector2(8, 104)]
		if dark:
			hem = [Vector2(-84 + w, 96), Vector2(-70 + w, 128), Vector2(-54 + w, 104), Vector2(-38 + w, 136), Vector2(-20 + w, 106), Vector2(-4 + w, 128), Vector2(12, 100)]
		var pts := PackedVector2Array([sh + Vector2(-20, 0), sh + Vector2(-46 + w * 0.5, 54)])
		for h: Vector2 in hem: pts.append(sh + h)
		pts.append(sh + Vector2(18, 0))
		Ink.shape(c, pts, p.pal.cape, 5.0)
	if cd.key == "kaze":
		c.draw_set_transform_matrix(x)
		var o := p.ponytail(pose)
		var w := sin(clock * 0.05) * 5.0
		var tail := PackedVector2Array([o, o + Vector2(-20, 4), o + Vector2(-34 + w * 0.4, 24), o + Vector2(-36 + w, 52), o + Vector2(-46 + w * 1.5, 74)])
		for q: Array in [[Ink.INK, 9.0], [p.pal.hair, 0.0]]:
			for i in range(1, 5):
				c.draw_line(tail[i - 1], tail[i], q[0], 20.0 - i * 3.0 + q[1])
				Ink.dot(c, tail[i], (20.0 - i * 3.0 + q[1]) * 0.5, q[0])
	p.draw(pose, x, clock)
	if cd.doll:
		_companion(cd, p, pose, x, at - Vector2(facing * 74.0 * size_, 0), facing, size_, palette, c)


## Don Astilla, al lado de su dueña también en los menús.
func _companion(cd: CharacterData, lady: Puppet, lady_pose: Dictionary, lx: Transform2D, at: Vector2, facing: int, size_: float, palette: int, c: CanvasItem) -> void:
	var q := Puppet.new(c, cd.doll, palette)
	var keys: Array = cd.doll.anims.idle.keys
	var pose := FighterView.mix(keys[0][1], keys[1][1], 0.5 - 0.5 * cos(floorf(clock / 3.0) * 3.0 / 40.0 * TAU))
	var x := q.body_xform(pose, at, facing, size_)
	var from: Vector2 = lx * (lady.shoulder(lady_pose) + lady_pose.hb)
	var sh := q.shoulder(pose)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	for e: Vector2 in [sh + Vector2(0, -78), sh + pose.hf, sh + pose.hb]:
		var to := x * e
		c.draw_polyline(PackedVector2Array([from, from.lerp(to, 0.5) + Vector2(0, 16 * size_), to]), q.pal.trim, 1.8)
	q.draw(pose, x, clock)


## Los dos elegidos, plantados en la miniatura.
func _preview_cast(c: CanvasItem) -> void:
	for i in 2:
		Ink.disc(c, Vector2(-200 + i * 400, 6), Vector2(66, 11), Color(0.1, 0.07, 0.08, 0.42))
		_fighter(picks[i], Vector2(-200 + i * 400, 0), 1 - i * 2, 1.0, "idle", tint(i), c)


func _stage() -> void:
	_backdrop()
	Ink.text_center(self, Vector2(640, 72), "ELIGE EL ESCENARIO", 48, Ink.PAPER, 16)
	var names: Array = ["Al azar"] + Stage.NAMES.values()
	for i in names.size():
		var y := 132.0 + i * 46.0
		var on := i == index
		var j := sin(clock * 0.12) * 3.0 if on else 0.0
		Ink.shape(self, PackedVector2Array([Vector2(44, y - 22), Vector2(426 + j, y - 25), Vector2(420 + j, y + 19), Vector2(38, y + 17)]), Ink.BLOOD if on else Color("2b2024"), 5.0)
		Ink.text(self, Vector2(62, y + 5), names[i], 21, Ink.PAPER if on else Ink.PAPER.darkened(0.25), HORIZONTAL_ALIGNMENT_LEFT, -1, 5)
	# Miniatura enmarcada como una pantalla de cine
	var r := Rect2(478, 122, 760, 427.5)
	draw_rect(r.grow(16), Ink.INK)
	draw_rect(r.grow(11), Ink.GOLD, false, 4.0)
	draw_texture_rect(preview.get_texture(), r, false)
	var text: String = names[index]
	var sub := "Uno distinto cada vez" if index == 0 else ("Para practicar sin distracciones" if index > ROSTER.size() else "La casa de " + chars[index - 1].display_name.capitalize())
	if index == 0:
		Ink.text_center(self, r.get_center() + Vector2(0, 10), "?", 170, Ink.PAPER, 34)
	Ink.text_center(self, Vector2(858, 600), text, 32, Ink.PAPER, 9)
	Ink.text_center(self, Vector2(858, 628), sub, 18, Ink.GOLD, 6, Ink.body())
	Ink.text_center(self, Vector2(640, 690), "Arriba y abajo para verlos  ·  Golpe ligero para empezar  ·  Esc para volver", 20, Ink.PAPER, 0, Ink.body())


func _backdrop() -> void:
	# Rayos giratorios: mitad alba, mitad penumbra
	draw_rect(Rect2(0, 0, 1280, 720), Color("241a1e"))
	var c := Vector2(640, 420)
	for i in 28:
		var a := TAU * i / 28.0 + clock * 0.0016
		if i % 2:
			continue
		var mid := Vector2.from_angle(a + TAU / 56.0)
		var col := Color("7a5524") if mid.x < 0 else Color("3c2249")
		draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a) * 1100, c + Vector2.from_angle(a + TAU / 28.0) * 1100]), Color(col, 0.75))
	draw_rect(Rect2(0, 640, 1280, 80), Color("171014"))
	draw_line(Vector2(0, 640), Vector2(1280, 640), Ink.GOLD, 4.0)


func _title() -> void:
	_backdrop()
	_fighter(0, Vector2(222, 648), 1, 1.75, "idle")
	_fighter(1, Vector2(1030, 648), -1, 1.62, "idle")
	draw_set_transform(Vector2(640, 158), -0.03)
	var f := Ink.display()
	var a := "UMBRA"
	var w1 := f.get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, 104).x
	Ink.text(self, Vector2(-w1 / 2 - 70, -20), a, 104, Color("a779d8"), HORIZONTAL_ALIGNMENT_LEFT, -1, 26)
	var w2 := f.get_string_size("LUMEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 104).x
	Ink.text(self, Vector2(-w2 / 2 + 84, 96), "LUMEN", 104, Color("ecc05a"), HORIZONTAL_ALIGNMENT_LEFT, -1, 26)
	Ink.text(self, Vector2(-w2 / 2 - 8, 88), "&", 70, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
	draw_set_transform(Vector2.ZERO)
	_list(Vector2(640, 342), 39, 27)
	Ink.text_center(self, Vector2(640, 690), "Direcciones para moverse  ·  Intro o golpe ligero para aceptar  ·  Esc para volver", 18, Ink.PAPER.darkened(0.2), 0, Ink.body())


func _list(at: Vector2, step: float, sz: int) -> void:
	var it := items()
	for i in it.size():
		var on := i == index
		var y := at.y + i * step
		if on:
			var w := Ink.display().get_string_size(it[i], HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x / 2 + 34
			var j := sin(clock * 0.12) * 3.0
			Ink.shape(self, PackedVector2Array([Vector2(at.x - w - j, y - sz - 1), Vector2(at.x + w + 8, y - sz - 5), Vector2(at.x + w + j, y + 13), Vector2(at.x - w - 8, y + 10)]), Ink.BLOOD, 5.0)
		Ink.text_center(self, Vector2(at.x, y), it[i], sz, Ink.PAPER if on else Ink.PAPER.darkened(0.22), 9)


func _tile(k: int) -> Rect2:
	# La última fila, si no se llena, va centrada
	var row := k / PER_ROW
	var gap := maxi(0, (row + 1) * PER_ROW - ROSTER.size()) * 125.0
	return Rect2(24 + (k % PER_ROW) * 249 + gap, 104 + row * 268, 236, 246)


## Mueve el cursor por la cuadrícula; da la vuelta en los bordes.
func _roam(k: int, e: int) -> int:
	var row := k / PER_ROW
	var col := k % PER_ROW
	if e & Controls.RIGHT: return (k + 1) % ROSTER.size()
	if e & Controls.LEFT: return posmod(k - 1, ROSTER.size())
	var rows := ceili(ROSTER.size() / float(PER_ROW))
	return mini(posmod(row + (1 if e & Controls.DOWN else -1), rows) * PER_ROW + col, ROSTER.size() - 1)


func _select() -> void:
	_backdrop()
	Ink.text_center(self, Vector2(640, 66), "ELIGE TU LUCHADOR", 46, Ink.PAPER, 16)
	var fills := [Color("4a3522"), Color("33203f"), Color("1f3d42"), Color("243358"), Color("4a3226"), Color("2c4030"), Color("56281f"), Color("54323f"), Color("43263a")]
	for k in ROSTER.size():
		var r := _tile(k)
		var picked := [picks[0] == k, picks[1] == k and (two_players or locked[0]) and not for_trials]
		draw_rect(r.grow(8), Ink.INK)
		draw_rect(r, fills[k])
		draw_rect(r.grow(-6), Ink.GOLD, false, 2.5)
		var zoom_: float = {"toki": 0.6, "morvane": 0.6, "salitre": 0.64, "osario": 0.7, "flambe": 0.64, "kaze": 0.72, "voltia": 0.74, "filomena": 0.62}.get(ROSTER[k], 0.68)
		_fighter(k, Vector2(r.get_center().x + [-20, 24, 2, 4, 0, 0, 0, 0, 26][k], r.end.y - 53), -1 if k in [1, 3] else 1, zoom_, "idle", tint(0) if picked[0] else (tint(1) if picked[1] else 0))
		draw_rect(Rect2(r.position.x + 6, r.end.y - 50, r.size.x - 12, 44), Color(Ink.INK, 0.9))
		Ink.text_center(self, Vector2(r.get_center().x, r.end.y - 30), chars[k].display_name, 18, Ink.PAPER, 0)
		Ink.text_center(self, Vector2(r.get_center().x, r.end.y - 12), chars[k].epithet, 13, Ink.GOLD, 0, Ink.body())
		for p in 2:
			if picked[p] and not online: _swatches(k, p, r)
		for p in 2:
			if not picked[p]:
				continue
			var col := Color("d8b04c") if p == 0 else Color("b0503f")
			if not locked[p] and clock % 40 < 8:
				col = col.lightened(0.4)
			draw_rect(r.grow(4 + p * 9), col, false, 7.0)
			var tag: String = "J1" if p == 0 else ("J2" if two_players else "RIVAL")
			if online: tag = "TÚ" if p == side else "RIVAL"
			var at := Vector2(r.position.x + 36 if p == 0 else r.end.x - 36, r.position.y + 34)
			Ink.shape(self, Ink.star(at, 36, 45, 12, snappedf(clock * 0.01, 0.05)), col, 5.0)
			Ink.text_center(self, at + Vector2(0, 8 if tag != "RIVAL" else 6), tag, 25 if tag != "RIVAL" else 16, Ink.PAPER, 7)
			if locked[p]:
				Ink.text_center(self, at + Vector2(0, 60), "¡LISTO!", 20, Ink.PAPER, 8)
	var hint := "Cada jugador elige con sus direcciones y su golpe ligero" if two_players else ("Elige a tu rival" if locked[0] else "Elige a tu luchador")
	if online:
		hint = "Esperando a que elija tu rival" if locked[side] else "Elige a tu luchador  ·  Esc para salir"
	if for_trials: hint = "Elige con quién quieres practicar"
	if not online: hint += "  ·  Golpe medio: cambiar de color"
	Ink.text_center(self, Vector2(640, 690), hint, 22, Ink.PAPER, 0, Ink.body())


## Muestrario de colores del personaje señalado; el elegido va más grande y con su nombre.
func _swatches(k: int, p: int, r: Rect2) -> void:
	var now := tint(p)
	var x := r.position.x + 24 if p == 0 else r.end.x - 24
	# Si los dos señalan al mismo, cada uno tiene su columna a su lado
	for i in Paletas.COUNT:
		var at := Vector2(x, r.position.y + 90 + i * 17.0)
		var s := Paletas.swatch(chars[k], i)
		var on := i == now
		if on: Ink.dot(self, at, 11.5, Ink.GOLD)
		Ink.dot(self, at, 8.5 if on else 6.5, Ink.INK)
		Ink.dot(self, at, 6.5 if on else 4.5, s[0])
		draw_circle_arc_half(at, 6.5 if on else 4.5, s[1])
	Ink.text_center(self, Vector2(r.get_center().x, r.end.y - 58 - (17 if p == 1 and picks[0] == picks[1] else 0)), Paletas.name_of(ROSTER[k], now), 15, Color("ecc05a") if p == 0 else Color("f0a08a"), 6, Ink.body())


func draw_circle_arc_half(at: Vector2, rad: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 9: pts.append(at + Vector2.from_angle(-PI * 0.25 + PI * i / 8.0) * rad)
	draw_colored_polygon(pts, col)


## Retos de un personaje: lista con su sello y, abajo, los pasos del señalado.
func _trials() -> void:
	_backdrop()
	var who: String = ROSTER[picks[0]]
	var list: Array = Trials.LIST[who]
	Ink.text_center(self, Vector2(640, 72), "RETOS DE " + chars[picks[0]].display_name, 44, Ink.PAPER, 16)
	Ink.text_center(self, Vector2(640, 106), "%d de %d conseguidos" % [Trial.count(who), list.size()], 20, Ink.GOLD, 7, Ink.body())
	for i in list.size():
		var y := 164.0 + i * 58.0
		var on := i == index
		var j := sin(clock * 0.12) * 3.0 if on else 0.0
		Ink.shape(self, PackedVector2Array([Vector2(60, y - 27), Vector2(690 + j, y - 30), Vector2(684 + j, y + 21), Vector2(54, y + 19)]), Ink.BLOOD if on else Color("33262b"), 5.0)
		var ok_ := Trial.solved(who, i)
		Ink.shape(self, Ink.star(Vector2(94, y - 4), 8.0, 18.0, 5, -PI / 2), Ink.GOLD if ok_ else Color("56464a"), 4.5)
		Ink.text(self, Vector2(128, y + 5), "%d.  %s" % [i + 1, list[i].name], 25, Ink.PAPER if on or ok_ else Ink.PAPER.darkened(0.25), HORIZONTAL_ALIGNMENT_LEFT, -1, 7)
	Ink.disc(self, Vector2(985, 496), Vector2(130, 18), Color(0, 0, 0, 0.45))
	_fighter(picks[0], Vector2(985, 492), -1, 1.5 if who != "toki" else 1.25, "idle", tint(0))
	Ink.shape(self, PackedVector2Array([Vector2(40, 520), Vector2(1240, 520), Vector2(1240, 648), Vector2(40, 648)]), Color("2b2024"), 7.0)
	draw_rect(Rect2(48, 528, 1184, 112), Ink.GOLD, false, 2.0)
	TrialHud.row(self, Vector2(640, 566), list[index].steps, -1, clock, 1120.0)
	Ink.text_center(self, Vector2(640, 626), list[index].tip, 20, Ink.PAPER, 0, Ink.body())
	Ink.text_center(self, Vector2(640, 690), "Golpe ligero o Intro para empezar  ·  Esc para elegir a otro", 20, Ink.PAPER, 0, Ink.body())


func _settings() -> void:
	_backdrop()
	_panel(Rect2(250, 70, 780, 540))
	Ink.text_center(self, Vector2(640, 142), "AJUSTES", 50, Ink.PAPER, 0)
	var it := items()
	for i in it.size():
		var y := 206.0 + i * 57.0
		var on := i == index
		if on:
			Ink.shape(self, PackedVector2Array([Vector2(292, y - 34), Vector2(990, y - 37), Vector2(986, y + 15), Vector2(288, y + 12)]), Ink.BLOOD, 5.0)
		var col := Ink.PAPER if on else Ink.PAPER.darkened(0.2)
		if i >= 3:
			Ink.text_center(self, Vector2(640, y), it[i], 26, col, 8)
			continue
		Ink.text(self, Vector2(320, y), it[i], 24, col, HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
		var v: int = Sfx.levels[VOLUMES[i][1]]
		for k in 10:
			var x := 640.0 + k * 27.0
			var h := 12.0 + k * 1.6
			draw_rect(Rect2(x - 2, y + 3 - h - 4, 22, h + 8), Ink.INK)
			draw_rect(Rect2(x + 1, y + 2 - h, 16, h + 2), Ink.GOLD if k < v else Color("4a3b3f"))
		Ink.text(self, Vector2(922, y), str(v * 10), 22, col, HORIZONTAL_ALIGNMENT_LEFT, -1, 7)
	Ink.text_center(self, Vector2(640, 690), "Izquierda y derecha cambian el volumen", 18, Ink.PAPER.darkened(0.2), 0, Ink.body())


func _train() -> void:
	_panel(Rect2(230, 14, 820, 692))
	Ink.text_center(self, Vector2(640, 66), "ENTRENAMIENTO", 38, Ink.PAPER, 0)
	var it := items()
	var y := 112.0
	for i in it.size():
		var on := i == index
		var tall := i < 2
		var mid := y + (14.0 if tall else 0.0)
		if on:
			var h := 32.0 if tall else 17.0
			var cy := mid - (6.0 if tall else 7.0)
			Ink.shape(self, PackedVector2Array([Vector2(264, cy - h), Vector2(1018, cy - h - 2), Vector2(1015, cy + h), Vector2(261, cy + h - 1)]), Ink.BLOOD, 4.0)
		var col := Ink.PAPER if on else Ink.PAPER.darkened(0.18)
		if tall:
			Ink.text(self, Vector2(292, mid), it[i], 22, col, HORIZONTAL_ALIGNMENT_LEFT, -1, 7)
			for k in ROSTER.size():
				_face(k, Vector2(514 + k * 42, mid - 7), picks[i] == k, tint(i) if picks[i] == k else 0, 1 if i == 0 else -1)
			var who := chars[picks[i]].display_name.get_slice(" ", 1)
			Ink.text(self, Vector2(880, mid), who, 20, Color("ecc05a"), HORIZONTAL_ALIGNMENT_LEFT, -1, 6)
			y += 70.0
		elif i < 2 + Training.OPTIONS.size():
			var o: Array = Training.OPTIONS[i - 2]
			Ink.text(self, Vector2(300, y), it[i], 20, col, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Ink.body())
			Ink.text_center(self, Vector2(820, y), "‹  " + o[2][training.opts[o[0]]] + "  ›", 20, Color("ecc05a") if on else Ink.PAPER, 6, Ink.body())
			y += 31.0
		elif i == 2 + Training.OPTIONS.size():
			Ink.text(self, Vector2(300, y), it[i], 20, col, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Ink.body())
			Ink.text_center(self, Vector2(820, y), "‹  " + Stage.NAMES[here].to_upper() + "  ›", 20, Color("ecc05a") if on else Ink.PAPER, 6, Ink.body())
			y += 40.0
		else:
			Ink.text_center(self, Vector2(640, y), it[i], 23, col, 7)
			y += 35.0


## Cara de un personaje dentro de un medallón, para elegir rápido.
func _face(k: int, at: Vector2, on: bool, palette: int, facing: int) -> void:
	Ink.ellipse(self, at, Vector2(19.5, 19.5), Ink.GOLD if on else Color("3a2c30"), 5.0)
	Ink.disc(self, at, Vector2(16, 16), [Color("6b4c2c"), Color("6b5a78"), Color("2f5a62"), Color("3a5080"), Color("7a4a34"), Color("4a6b4c"), Color("8a4030"), Color("8c5468"), Color("7a3f58")][k] if on else (Color("56634f") if chars[k].key == "osario" else Color("241a1e")))
	var p := Puppet.new(self, chars[k], palette)
	# Algunas cabezas (la de un moái) necesitan encogerse para caber
	var z: float = 0.37 * chars[k].rig.get("face", 0.82)
	draw_set_transform_matrix(Transform2D(0.0, Vector2(z * facing, z), 0.0, at + Vector2(0, 0.39 * chars[k].rig.get("face_y", 6.0))))
	p.head("smug" if k in [1, 3, 6] else "calm", clock)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if not on:
		Ink.disc(self, at, Vector2(21.5, 21.5), Color(0.09, 0.06, 0.08, 0.5))


func _remap() -> void:
	_backdrop()
	_panel(Rect2(200, 24, 880, 606))
	Ink.text_center(self, Vector2(640, 80), "CAMBIAR CONTROLES", 38, Ink.PAPER, 0)
	var it := items()
	for i in it.size():
		var y := 124.0 + i * 36.0
		var on := i == index
		if on:
			Ink.shape(self, PackedVector2Array([Vector2(238, y - 25), Vector2(1044, y - 27), Vector2(1041, y + 10), Vector2(235, y + 8)]), Ink.BLOOD, 4.0)
		var col := Ink.PAPER if on else Ink.PAPER.darkened(0.18)
		if i == 0:
			Ink.text_center(self, Vector2(640, y), "‹   " + it[i] + "   ›", 23, Color("ecc05a"), 7)
		elif i >= it.size() - 2:
			Ink.text_center(self, Vector2(640, y), it[i], 21, col, 7)
		else:
			Ink.text(self, Vector2(290, y), it[i], 21, col, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Ink.body())
			var what := Controls.label(column, Controls.ACTIONS[i - 1])
			if on and listening:
				what = ("Pulsa una tecla…" if column < 2 else "Pulsa un botón…") if clock % 40 < 28 else ""
			Ink.text(self, Vector2(660, y), what, 21, Color("ecc05a") if on else Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Ink.body())
	var foot := "Esc cancela" if listening else "Intro cambia el control. Si ya estaba en uso, los dos se intercambian. El stick siempre mueve."
	Ink.text_center(self, Vector2(640, 690), foot, 18, Ink.PAPER.darkened(0.15), 0, Ink.body())


func _panel(r: Rect2) -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.05, 0.03, 0.04, 0.62))
	draw_rect(r.grow(8), Ink.INK)
	draw_rect(r, Color("2b2024"))
	draw_rect(r.grow(-8), Ink.GOLD, false, 3.0)
	draw_rect(r.grow(-14), Ink.GOLD, false, 1.0)


## Retrato del ganador con su frase, encima del resultado.
func _quote() -> void:
	var r := Rect2(200, 44, 880, 154)
	draw_rect(r.grow(7), Ink.INK)
	draw_rect(r, Color("f1e8d0"))
	draw_rect(r.grow(-7), Ink.GOLD, false, 3.0)
	var at := Vector2(292, 121)
	Ink.ellipse(self, at, Vector2(66, 66), Ink.GOLD, 6.0)
	Ink.ellipse(self, at, Vector2(56, 56), Color("6d5c58"), 4.0)
	var k := ROSTER.find(winner_key)
	var z: float = 1.06 * chars[k].rig.get("face", 0.82)
	var talk := clock % 16 < 8 and clock % 200 < 90
	draw_set_transform_matrix(Transform2D(0.0, Vector2(z, z), 0.0, at + Vector2(0, chars[k].rig.get("face_y", 5.0) * 1.2)))
	Puppet.new(self, chars[k], winner_palette).head("shout" if talk else "happy", clock)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var f := Ink.body()
	var h := f.get_multiline_string_size(quote, HORIZONTAL_ALIGNMENT_LEFT, 650, 29).y
	draw_multiline_string(f, Vector2(394, 121 - h / 2.0 + f.get_ascent(29)), quote, HORIZONTAL_ALIGNMENT_LEFT, 650, 29, -1, Ink.INK)


func _panel_list(title: String, w: float) -> void:
	var h := 130.0 + items().size() * 52.0
	var r := Rect2(640 - w / 2, 372 - h / 2, w, h)
	_panel(r)
	Ink.text_center(self, Vector2(640, r.position.y + 74), title, 48 if title.length() < 20 else 40, Ink.PAPER, 0)
	_list(Vector2(640, r.position.y + 138), 52, 29)


func _moves() -> void:
	_panel(Rect2(110, 56, 1060, 610))
	var cd := chars[list_who]
	Ink.text_center(self, Vector2(640, 122), "‹  " + cd.display_name + "  ›", 44, Ink.PAPER, 0)
	Ink.text_center(self, Vector2(640, 152), cd.epithet, 20, Ink.GOLD, 0, Ink.body())
	var y := 200.0
	for m: Array in cd.command_list:
		Ink.text(self, Vector2(160, y), m[0], 21, [Color("ecc05a"), Color("b48be0"), Color("7fd0d0"), Color("8fc0ff"), Color("e0a070"), Color("a4dc92"), Color("ffa860"), Color("f3a8bb"), Color("f58a9c")][list_who], HORIZONTAL_ALIGNMENT_LEFT, -1, 0)
		Ink.text(self, Vector2(480, y), m[1], 19, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
		Ink.text(self, Vector2(480, y + 22), m[2], 16, Ink.PAPER.darkened(0.28), HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
		y += minf(53.0, 428.0 / cd.command_list.size())
	Ink.text_center(self, Vector2(640, 644), "236 = abajo, abajo-delante, delante  ·  63214 = media luna hacia atrás  ·  ‹ › otro personaje", 17, Ink.PAPER.darkened(0.2), 0, Ink.body())


func _controls() -> void:
	_panel(Rect2(110, 46, 1060, 630))
	Ink.text_center(self, Vector2(640, 108), "CONTROLES", 46, Ink.PAPER, 0)
	var rows: Array = [["", "JUGADOR 1", "JUGADOR 2", "MANDO"]]
	var one := func(col: int, list: Array) -> String:
		return " · ".join(list.map(func(q: int) -> String: return Controls.label(col, q).get_slice(" o ", 0)))
	for d: Array in [["Ligero · Medio · Fuerte", [Controls.L, Controls.M, Controls.H]], ["Único", [Controls.U]], ["Dash / dash aéreo", [Controls.DASH]],
			["Agarre  (o L+M)", [Controls.THROW]], ["Corte de Tinta  (o M+H)", [Controls.CANCEL]]]:
		rows.append([d[0], one.call(0, d[1]), one.call(1, d[1]).replace(" · Num ", " · "), one.call(2, d[1]).replace("Cuadrado / X · Triángulo / Y · Círculo / B", "Cuad. · Triáng. · Círc.")])
	var y := 158.0
	for r: Array in rows:
		var head: bool = r[0] == ""
		for k in 4:
			Ink.text(self, Vector2([150, 440, 720, 940][k], y), r[k], 20, Ink.GOLD if head or k == 0 else Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.display() if head else Ink.body())
		y += 38.0
	y += 6
	for s: String in [
		"Único: la habilidad propia de cada luchador. Ninguna se parece a otra.",
		"Supersalto: toca abajo y luego arriba. Mucho más alto, pero sin doble salto.",
		"Bloquea manteniendo atrás; agachado contra golpes bajos, de pie contra golpes altos y aéreos.",
		"Encadena Ligero > Medio > Fuerte > Especial > Super. En el aire: un doble salto y un dash.",
		"Los especiales salen con su movimiento más un golpe. Están en Pausa > Movimientos.",
		"El Corte de Tinta (50) cancela cualquier ataque que haya conectado y te deja libre para seguir.",
		"Burla: Único y agarre a la vez. Te deja vendido un momento, pero da tinta.",
		"Tras ser lanzado, pulsa cualquier botón para recuperarte en el aire."]:
		Ink.text(self, Vector2(150, y), s, 18, Ink.PAPER.darkened(0.1), HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
		y += 31.5
	Ink.text_center(self, Vector2(640, 652), "Intro o Esc para volver", 17, Ink.GOLD, 0, Ink.body())


func _online() -> void:
	_backdrop()
	Ink.text_center(self, Vector2(640, 130), "JUGAR ONLINE", 64, Ink.PAPER, 18)
	_list(Vector2(640, 280), 60, 30)
	var tips := ["Abre el puerto de tu router mientras juegas y te da una dirección para tu rival",
		"Para la misma red, o con Radmin VPN, Tailscale, ZeroTier…",
		"Escribe la dirección que te pase quien ha creado la partida", ""]
	Ink.text_center(self, Vector2(640, 560), tips[index], 22, Ink.GOLD, 8, Ink.body())
	Ink.text_center(self, Vector2(640, 690), "En los dos PCs se juega con los controles del Jugador 1 o con mando", 18, Ink.PAPER.darkened(0.2), 0, Ink.body())


func _hosting() -> void:
	_backdrop()
	_panel(Rect2(190, 90, 900, 540))
	Ink.text_center(self, Vector2(640, 166), "PARTIDA CREADA", 48, Ink.PAPER, 0)
	_status(214)
	var y := 280.0
	if net_address != "":
		Ink.text_center(self, Vector2(640, y), "Pásale esta dirección a tu rival:", 22, Ink.PAPER, 0, Ink.body())
		Ink.text_center(self, Vector2(640, y + 62), net_address, 52, Color("ecc05a"), 0)
		Ink.text_center(self, Vector2(640, y + 98), "Pulsa C para copiarla. Es la IP de tu casa: dásela solo a quien conozcas.", 18, Ink.PAPER.darkened(0.2), 0, Ink.body())
		y += 150
	Ink.text_center(self, Vector2(640, y), "En la misma red o por VPN:", 20, Ink.GOLD, 0, Ink.body())
	for i in mini(net_locals.size(), 5):
		Ink.text_center(self, Vector2(640, y + 32 + i * 28), net_locals[i], 20, Ink.PAPER, 0, Ink.body())
	Ink.text_center(self, Vector2(640, 606), "Esc para cancelar", 18, Ink.GOLD, 0, Ink.body())


func _joining() -> void:
	_backdrop()
	_panel(Rect2(240, 170, 800, 370))
	Ink.text_center(self, Vector2(640, 244), "UNIRSE", 48, Ink.PAPER, 0)
	Ink.text_center(self, Vector2(640, 292), "Escribe la dirección de tu rival, o pégala con Ctrl+V", 21, Ink.PAPER, 0, Ink.body())
	draw_rect(Rect2(340, 322, 600, 72), Ink.INK)
	draw_rect(Rect2(340, 322, 600, 72), Ink.GOLD, false, 3.0)
	Ink.text_center(self, Vector2(640, 374), typed + ("|" if clock % 50 < 28 else " "), 40, Color("ecc05a"), 0)
	_status(440)
	Ink.text_center(self, Vector2(640, 512), "Intro para conectar  ·  Esc para volver", 18, Ink.GOLD, 0, Ink.body())


func _status(y: float) -> void:
	var dots := ".".repeat(clock / 25 % 4) if net_good and net_text == "Esperando al rival" else ""
	draw_multiline_string(Ink.body(), Vector2(260, y), net_text + dots, HORIZONTAL_ALIGNMENT_CENTER, 760, 21, 2, Ink.PAPER if net_good else Color("e0683a"))


func _notice() -> void:
	_backdrop()
	_panel(Rect2(290, 230, 700, 260))
	Ink.text_center(self, Vector2(640, 296), "PARTIDA TERMINADA", 38, Ink.PAPER, 0)
	draw_multiline_string(Ink.body(), Vector2(330, 346), net_text, HORIZONTAL_ALIGNMENT_CENTER, 620, 22, 2, Color("e0683a"))
	_list(Vector2(640, 446), 44, 28)
