class_name Menu
extends Control
## Portada, selección de personaje, pausa y ayuda. Main decide qué pantalla toca.

signal chosen(what: String, value: Variant)

const FILLS := [Color("4a3522"), Color("33203f"), Color("1f3d42"), Color("243358"), Color("4a3226"), Color("2c4030"), Color("56281f"), Color("54323f"), Color("43263a"), Color("4a1f38"), Color("5a4a26"), Color("241c2c")]   # fondo de cada ficha
const ROSTER := ["aurelio", "morvane", "salitre", "voltia", "toki", "osario", "flambe", "kaze", "filomena", "fortuna", "misiva", "proyec"]
const PER_ROW := 6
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
var dice := [false, false]       # el cursor está en «Al azar»
var wheel: Sorteo                # la ruleta, mientras está en pantalla
var drawn := ""                  # escenario que ha salido en ella
var two_players := false
var for_training := false
var for_trials := false          # se elige solo un personaje y luego su reto
var for_arcade := false          # igual, pero para empezar una partida Arcade
var arcade: Arcade
var page := 0                    # cartel del final
var page_age := 0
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
var paper := Periodico.new()     # la portada de fin de partida
var last_tape: Grabacion         # la repetición de ese combate
var tapes: Array = []            # las guardadas
var covers: Array = []           # portadas archivadas
var note := ""                   # aviso breve: «Guardada en Imágenes»
var note_age := 0
var theater := Preview.new()     # el escenario de las historias, a toda pantalla
var hero := ""                   # historia en marcha
var part := ""
var line := -1                   # -1: el rótulo del capítulo
var hero_tint := 0
var mood := ""                   # cara impuesta al dibujar a quien habla
var doll_talks := false
var tower: Torre                 # la subida en marcha
var tower_kept: Torre            # la que quedó a medias
var for_tower := false
var climbing := false            # el ascensor viene del piso de abajo
var sure := false                # ya ha dicho una vez que se rinde


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k: String in ROSTER:
		chars.append(CharacterData.load_by_key(k))
	place = _recall("combate", "")
	lab_place = _recall("entrenamiento", "sala")
	for p in 2:
		for k: String in ROSTER:
			tints[p][k] = clampi(int(Prefs.read("colores%d" % p, k, 0)), 0, Paletas.open(k) - 1)
	preview.cast.paint = _preview_cast
	add_child(preview)
	paper.menu = self
	add_child(paper)
	theater.widescreen()
	theater.cast.paint = _scene_cast
	add_child(theater)


## El Proyeccionista no se puede elegir hasta ganárselo.
func shut(k: int) -> bool:
	return ROSTER[k] == Arcade.PRIZE and not Arcade.unlocked()


## El siguiente que sí se puede elegir, para las listas que van de uno en uno.
func _next(k: int, turn: int) -> int:
	k = posmod(k + turn, ROSTER.size())
	return posmod(k + turn, ROSTER.size()) if shut(k) else k


## Paleta que lleva cada jugador. Si los dos coinciden en todo, el segundo coge la siguiente.
func tint(p: int) -> int:
	var same: bool = picks[0] == picks[1]
	if online:
		return 1 if p == 1 and same else 0
	var key: String = ROSTER[picks[p]]
	var t: int = tints[p][key]
	return (t + 1) % Paletas.open(key) if p == 1 and same and t == tint(0) else t


func turn_tint(p: int) -> void:
	var k: String = ROSTER[picks[p]]
	var n := Paletas.open(k)
	tints[p][k] = (tint(p) + 1) % n
	if p == 1 and picks[0] == picks[1] and tints[1][k] == tint(0):
		tints[p][k] = (tints[p][k] + 1) % n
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
	page = 0
	page_age = 0
	wheel = null
	sure = false
	climbing = false
	if s == "tower": tower_kept = Torre.resume()
	if s == "cast": heard = 0
	if s == "select":
		locked = [false, false]
		dice = [false, false]
	elif s == "stage":
		index = _slot()
	elif s == "replays":
		tapes = Grabacion.list()
	elif s == "covers":
		covers = Hemeroteca.list()
		if not covers.is_empty(): paper.open_old(covers[0])
	elif s == "trials":
		# El primero que falte por hacer
		var who: String = ROSTER[picks[0]]
		while index < Trials.LIST[who].size() - 1 and Trial.solved(who, index): index += 1
	visible = true
	queue_redraw()


func items() -> Array:
	if screen.begins_with("tower"): return TorreUi.items(self)
	match screen:
		"title": return ["ARCADE", "1 JUGADOR", "2 JUGADORES", "MODO CAOS", "TORRE INFINITA", "JUGAR ONLINE", "APRENDER", "EXTRAS", "DIFICULTAD: " + LEVELS[level], "AJUSTES", "SALIR"]
		"settings": return ["VOLUMEN GENERAL", "MÚSICA", "EFECTOS", "CAMBIAR CONTROLES", "CÓMO SE JUEGA", "ACCESIBILIDAD",
			"PANTALLA COMPLETA: " + ("SÍ" if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else "NO"), "VOLVER"]
		"train":
			var list: Array = ["MI PERSONAJE", "RIVAL"]
			for o: Array in Training.OPTIONS: list.append(o[1])
			return list + ["ESCENARIO", "GRABACIONES DEL RIVAL", "CONTINUAR", "MOVIMIENTOS", "AJUSTES", "MENÚ PRINCIPAL"]
		"slots":
			var list: Array = []
			for i in Training.SLOTS: list.append("HUECO %d" % (i + 1))
			for o: Array in Training.TAPE_OPTIONS: list.append(o[1])
			return list + ["VOLVER"]
		"access": return Acceso.OPTIONS.map(func(o: Array) -> String: return o[1]) + ["TODO EN SUAVE", "VOLVER"]
		"warning": return ["SUAVIZAR DESTELLOS Y TEMBLOR", "JUGAR ASÍ"]
		"remap":
			var rows: Array = [COLUMNS[column]]
			for a: int in Controls.actions_of(column): rows.append(Controls.name_of(a))
			return rows + ["RESTAURAR ESTA TABLA", "VOLVER"]
		"learn": return ["EL ENSAYO: TUTORIAL", "ENTRENAMIENTO", "RETOS DE COMBOS", "VOLVER"]
		"extras": return ["SALA DE TROFEOS", "HEMEROTECA", "HISTORIAS", "EL REPARTO", "REPETICIONES", "VOLVER"]
		"covers": return covers
		"replays": return tapes
		"lesson_pause": return ["CONTINUAR", "REPETIR LECCIÓN", "LECCIÓN:  ‹  %d DE %d  ›" % [training.ensayo.index + 1, Ensayo.LESSONS.size()], "AJUSTES", "MENÚ PRINCIPAL"]
		"chaos": return ["CONTRA LA CPU", "DOS JUGADORES", "VOLVER"]
		"online": return ["CREAR PARTIDA POR INTERNET", "CREAR PARTIDA EN RED LOCAL O VPN", "UNIRSE A UNA PARTIDA", "VOLVER"]
		"trials": return Trials.LIST[ROSTER[picks[0]]].map(func(t: Dictionary) -> String: return t.name)
		"trial_pause": return ["CONTINUAR", "VER DEMOSTRACIÓN", "RETO:  ‹  %d DE %d  ›" % [training.trial.index + 1, Trials.LIST[training.trial.key].size()], "MOVIMIENTOS", "AJUSTES", "ELEGIR OTRO RETO", "MENÚ PRINCIPAL"]
		"arcade_pause": return ["CONTINUAR", "MOVIMIENTOS", "AJUSTES", "ABANDONAR LA PARTIDA"]
		"net_pause": return ["CONTINUAR", "MOVIMIENTOS", "AJUSTES", "ABANDONAR"]
		"notice": return ["VOLVER"]
		"pause": return ["CONTINUAR", "MOVIMIENTOS", "AJUSTES", "ESCENARIO:  ‹  " + Stage.NAMES[here].to_upper() + "  ›", "REINICIAR", "MENÚ PRINCIPAL"]
		"result": return ["REVANCHA", "CAMBIAR PERSONAJE"] + (["VER REPETICIÓN"] if last_tape and not online else []) + ["GUARDAR PORTADA", "MENÚ PRINCIPAL"]
	return []


## edges: botones recién pulsados de cada jugador.
func input(e1: int, e2: int, enter: bool, esc: bool) -> void:
	if listening or cool > 0:
		return
	var any := e1 | e2
	var yes := enter or bool(any & Controls.L)
	var no := esc or bool(any & Controls.H)
	if wheel:
		_wheel_input(yes, no)
		return
	if screen == "select":
		_select_input(e1, e2, enter, no)
		return
	if screen == "stage":
		_stage_input(any, yes, no)
		return
	if screen.begins_with("tower") and TorreUi.input(self, any, yes, no): return
	if screen in ["result", "press"] and page_age < 16:
		return                       # el último botonazo del combate no elige nada
	if screen == "press":
		if any & Controls.M: save_cover()
		elif yes or no:
			Sfx.play("ui_ok")
			chosen.emit("press_next", null)
		return
	if screen == "scene":
		_scene_input(yes, no)
		return
	if screen == "stories":
		_stories_input(any, yes, no)
		return
	if screen == "cast":
		FichasUi.input(self, any, yes, no)
		return
	if screen == "covers":
		if no or covers.is_empty():
			if yes or no:
				Sfx.play("ui_move")
				open("extras")
			return
		var hop := int(bool(any & (Controls.RIGHT | Controls.DOWN))) - int(bool(any & (Controls.LEFT | Controls.UP)))
		if hop != 0:
			index = posmod(index + hop, covers.size())
			paper.open_old(covers[index])
			Sfx.play("card", 0.7)
		elif any & Controls.M:
			covers[index].toggle_fav()
			Sfx.play("cut")
		elif any & Controls.DASH: OS.shell_open(ProjectSettings.globalize_path(Hemeroteca.album()))
		elif yes: save_cover()
		return
	if screen == "trophies":
		if any & (Controls.LEFT | Controls.RIGHT):
			page = 1 - page
			Sfx.play("ui_move")
		elif yes or no: open("extras")
		return
	if screen == "replays" and (no or tapes.is_empty()):
		if yes or no:
			Sfx.play("ui_move")
			open("extras")
		return
	if screen == "replays" and any & Controls.M:
		tapes[index].toggle_fav()
		Sfx.play("ui_ok", 1.3)
		return
	if screen in ["arcade", "continue", "ending"]:
		_arcade_input(yes, no)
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
			list_who = _next(list_who, 1 if any & Controls.RIGHT else -1)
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
	if screen == "title" and index == 8 and (turn != 0 or yes):
		level = posmod(level + (turn if turn != 0 else 1), 3)
		Sfx.play("ui_move")
		return
	if screen == "pause" and index == 3 and (turn != 0 or yes):
		_change_here(turn if turn != 0 else 1)
		return
	if screen == "settings" and _settings_input(turn, yes, no):
		return
	if screen == "access":
		_access_input(turn, yes, no)
		return
	if screen == "warning":
		if yes:
			Sfx.play("ui_ok")
			if index == 0: Acceso.calm()
			Prefs.write("acceso", "avisado", true)
			chosen.emit("film", null)
			open("title")
		return
	if screen == "remap" and _remap_input(turn, yes, no):
		return
	if screen == "train":
		_train_input(turn, yes, no)
		return
	if screen == "slots":
		_slots_input(any, turn, yes, no)
		return
	if screen == "lesson_pause" and index == 2 and (turn != 0 or yes):
		chosen.emit("lesson", training.ensayo.index + (turn if turn != 0 else 1))
		return
	if screen == "tower_pause" and any & DIRS: sure = false
	if no and screen in ["online", "chaos", "learn", "extras", "tower"]:
		open("title")
		return
	if no and screen == "net_pause":
		chosen.emit("resume", null)
		return
	if no and screen in ["pause", "trial_pause", "arcade_pause", "lesson_pause", "tower_pause"]:
		chosen.emit("resume", null)
		return
	if not yes:
		return
	Sfx.play("ui_ok")
	match screen:
		"title":
			match index:
				0: chosen.emit("mode", "arcade")
				1: chosen.emit("mode", "cpu")
				2: chosen.emit("mode", "versus")
				3: open("chaos")
				4: open("tower")
				5: open("online")
				6: open("learn")
				7: open("extras")
				9: _open_settings()
				10: chosen.emit("quit", null)
		"learn":
			match index:
				0: chosen.emit("tutorial", null)
				1: chosen.emit("mode", "training")
				2: chosen.emit("mode", "trials")
				3: open("title")
		"tower", "tower_end", "tower_pause": TorreUi.choose(self)
		"extras": open(["trophies", "covers", "stories", "cast", "replays", "title"][index])
		"replays":
			if tapes[index].playable(): chosen.emit("replay", tapes[index])
		"lesson_pause":
			match index:
				0: chosen.emit("resume", null)
				1: chosen.emit("lesson", training.ensayo.index)
				3: _open_settings()
				4: chosen.emit("title", null)
		"chaos":
			if index == 2: open("title")
			else: chosen.emit("chaos", index == 1)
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
		"arcade_pause":
			match index:
				0: chosen.emit("resume", null)
				1: open("moves")
				2: _open_settings()
				3: chosen.emit("title", null)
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
				if index == 2: save_cover()
				else: chosen.emit(["net_rematch", "net_select", "", "net_leave"][index], null)
			else:
				match items()[index]:
					"REVANCHA": chosen.emit("restart", null)
					"CAMBIAR PERSONAJE": chosen.emit("select", null)
					"VER REPETICIÓN": chosen.emit("replay", last_tape)
					"GUARDAR PORTADA": save_cover()
					_: chosen.emit("title", null)


func _open_settings() -> void:
	home = screen
	open("settings")


func _settings_input(turn: int, yes: bool, no: bool) -> bool:
	if index < 3 and turn != 0:
		var k: String = VOLUMES[index][1]
		Sfx.set_level(k, Sfx.levels[k] + turn)
		Sfx.play("hit2" if k == "efectos" else "ui_ok")
		return true
	if no or (yes and index == 7):
		Sfx.play("ui_ok")
		open(home)
		return true
	if yes:
		match index:
			3: open("remap")
			4: open("controls")
			5: open("access")
			6: chosen.emit("fullscreen", null)
		Sfx.play("ui_ok")
	return true


func _access_input(turn: int, yes: bool, no: bool) -> void:
	var n := Acceso.OPTIONS.size()
	if no or (yes and index == n + 1):
		Sfx.play("ui_ok")
		open("settings")
		index = 5
		return
	if index < n and (turn != 0 or yes):
		Acceso.change(index, turn if turn != 0 else 1)
	elif index == n and yes: Acceso.calm()
	else: return
	Sfx.play("ui_move")
	chosen.emit("film", null)


func _train_input(turn: int, yes: bool, no: bool) -> void:
	var first := 2 + Training.OPTIONS.size()
	if no:
		chosen.emit("resume", null)
	elif index < 2:
		if turn != 0 or yes:
			picks[index] = _next(picks[index], turn if turn != 0 else 1)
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
			0: open("slots")
			1: chosen.emit("resume", null)
			2:
				list_who = picks[0]
				open("moves")
			3: _open_settings()
			4: chosen.emit("title", null)


## Los cuatro huecos del rival: cuáles salen, en cuál se graba y cuándo responde.
func _slots_input(any: int, turn: int, yes: bool, no: bool) -> void:
	if any & (Controls.UP | Controls.DOWN): sure = false
	if no or (yes and index == items().size() - 1):
		Sfx.play("ui_ok")
		open("train")
		index = 3 + Training.OPTIONS.size()
	elif index < Training.SLOTS:
		var empty: bool = training.slots[index].is_empty()
		if any & Controls.M and not empty:
			# Borrar se pide dos veces
			if sure: training.erase_slot(index)
			sure = not sure
			Sfx.play("ink" if not sure else "ui_move")
		elif yes:
			sure = false
			training.slot = index
			Sfx.play("ui_ok")
		elif turn != 0:
			sure = false
			training.toggle_slot(index)
			Sfx.play("ui_move", 0.6 if empty else 1.0)
	elif turn != 0 or yes:
		training.change(Training.TAPE_OPTIONS[index - Training.SLOTS][0], turn if turn != 0 else 1)
		training._rewind()
		Sfx.play("ui_move")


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
	Controls.rebind(column, Controls.actions_of(column)[index - 1], code)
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
			_move(side, e)
			Sfx.play("ui_move")
			chosen.emit("net_pick", null)
		if e & Controls.DASH or (dice[side] and (enter or e & Controls.L)): roll_dice(side)
		elif dice[side]: pass
		elif (enter or e & Controls.L) and shut(picks[side]):
			Sfx.play("ui_move", 0.6)
		elif enter or e & Controls.L:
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
		if index == 0:
			roll_stage()
			return
		Sfx.play("ui_ok")
		_go_fight()
	elif any & Controls.DASH: roll_stage()
	elif turn != 0:
		index = posmod(index + turn, Stage.NAMES.size() + 1)
		Sfx.play("ui_move")


## Escenario elegido, o el que haya salido en la ruleta.
func pick_place() -> String:
	return Stage.NAMES.keys()[_slot() - 1] if _slot() > 0 else drawn


func _select_input(e1: int, e2: int, enter: bool, no: bool) -> void:
	if online:
		_net_select_input(e1, enter, no)
		return
	# Con un solo jugador, P1 elige primero el suyo y luego el rival.
	var turns := [[0, e1], [1, e2]] if two_players else [[1 if locked[0] and not (for_trials or for_arcade or for_tower) else 0, e1 | e2]]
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
			_move(p, t[1])
			Sfx.play("ui_move")
		if t[1] & Controls.DASH or (dice[p] and (t[1] & Controls.L or (enter and p == (1 if locked[0] else 0)))):
			roll_dice(p)
			break
		if dice[p]: continue
		if shut(picks[p]):
			if enter or t[1] & Controls.L: Sfx.play("ui_move", 0.6)
			continue
		if t[1] & Controls.M:
			turn_tint(p)
		if t[1] & Controls.L or (enter and p == (1 if locked[0] else 0)):
			locked[p] = true
			Sfx.play("ui_ok")
			break
	_all_picked()


## Mueve el cursor de un jugador. Bajo la última fila está «Al azar».
func _move(p: int, e: int) -> void:
	var last := (ROSTER.size() - 1) / PER_ROW
	if dice[p]:
		if e & (Controls.UP | Controls.DOWN):
			dice[p] = false
			picks[p] = mini((last if e & Controls.UP else 0) * PER_ROW + picks[p] % PER_ROW, ROSTER.size() - 1)
	elif (e & Controls.DOWN and picks[p] / PER_ROW == last) or (e & Controls.UP and picks[p] < PER_ROW): dice[p] = true
	else: picks[p] = _roam(picks[p], e)


## A quién puede sacar el sorteo: solo a los desbloqueados, y sin repetir al que ya ha elegido el otro.
func dice_pool(p: int) -> Array:
	return range(ROSTER.size()).filter(func(k: int) -> bool: return not shut(k) and not (locked[1 - p] and picks[1 - p] == k))


## La ruleta para un jugador: se queda con el que salga.
func roll_dice(p: int) -> void:
	dice[p] = true
	wheel = Sorteo.new(self, "fighter", dice_pool(p), p, func(k: int) -> void:
		wheel = null
		dice[p] = false
		picks[p] = k
		locked[p] = true
		if online: chosen.emit("net_pick", null)
		else: _all_picked())


## La ruleta de escenarios: entran todos, también la sala blanca.
func roll_stage() -> void:
	index = 0
	wheel = Sorteo.new(self, "stage", Stage.NAMES.keys(), 0, func(id: String) -> void:
		drawn = id
		_go_fight())


func _go_fight() -> void:
	if for_training: lab_place = index
	else: place = index
	_remember("entrenamiento" if for_training else "combate", index)
	chosen.emit("fight", [ROSTER[picks[0]], ROSTER[picks[1]]])


## Con la ruleta en pantalla solo se puede parar, seguir o dejarla.
func _wheel_input(yes: bool, no: bool) -> void:
	if wheel.over: return
	if no:
		Sfx.play("ui_move")
		wheel = null
	elif yes: wheel.hurry()


## Si ya está todo elegido, a lo siguiente.
func _all_picked() -> void:
	if for_trials and locked[0]:
		open("trials")
	elif for_tower and locked[0]:
		if screen == "select": chosen.emit("tower_new", ROSTER[picks[0]])
	elif for_arcade and locked[0]:
		if screen == "select": chosen.emit("arcade_new", ROSTER[picks[0]])
	elif locked[0] and locked[1]:
		open("stage")


func _process(_d: float) -> void:
	if visible:
		clock += 1
		cool = maxi(0, cool - 1)
		page_age += 1
		note_age += 1
		paper.step(screen in ["result", "press", "tower_end"] or (screen == "covers" and not covers.is_empty()), Vector2(640, 344) if screen == "press" else Vector2(456, 346 if screen == "covers" else 358))
		if screen == "scene": _scene_step()
		if wheel: wheel.step()
		if screen == "continue" and page_age >= 660:
			page_age = 0
			chosen.emit("title", null)
		if screen == "cast" and not shut(index):
			var home_: String = Stage.NAMES.keys()[index]
			heard = heard + 1 if preview.id == home_ else 0
			preview.show_place(home_)
			preview.still = true
			if heard == 24: Sfx.stage_music(home_)
			preview.step()
		if screen == "stage" and wheel == null:
			preview.still = false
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
	if screen.begins_with("tower"):
		TorreUi.draw(self)
		return
	match screen:
		"title": _title()
		"select": _select()
		"stage": _stage()
		"trials": _trials()
		"arcade": _arcade()
		"continue": _continue()
		"ending": _ending()
		"arcade_pause": _panel_list("PAUSA", 760)
		"trial_pause": _panel_list("RETO", 760)
		"pause": _panel_list("PAUSA", 820)
		"result":
			_result()
			if online and (waiting or rival_waiting):
				Ink.text_center(self, Vector2(1086, 560), "Esperando a tu rival…" if waiting else "Tu rival quiere la revancha", 20, Ink.GOLD, 8, Ink.body())
		"moves": _moves()
		"controls": _controls()
		"online": _online()
		"chaos": _chaos()
		"press":
			draw_rect(Rect2(0, 0, 1280, 720), Color(0.06, 0.04, 0.05, 0.82))
			Ink.text_center(self, Vector2(640, 708), note if note_age < 240 and note != "" else "Golpe ligero para seguir  ·  Golpe medio: guardar la portada como imagen", 19, Ink.PAPER, 0, Ink.body())
		"learn": _learn()
		"extras": _extras()
		"trophies": _trophies()
		"replays": _replays()
		"covers": _covers()
		"stories": _stories()
		"cast": FichasUi.draw(self)
		"scene": _scene()
		"lesson_pause": _panel_list("EL ENSAYO", 760)
		"settings": _settings()
		"access": _access()
		"warning": _warning()
		"remap": _remap()
		"train": _train()
		"slots": _slots()
		"hosting": _hosting()
		"joining": _joining()
		"net_pause": _panel_list("PARTIDA ONLINE", 520)
		"notice": _notice()
	if wheel: wheel.draw()


func _fighter(k: int, at: Vector2, facing: int, size_: float, anim: String, palette := 0, c: CanvasItem = null) -> void:
	_figure(chars[k], at, facing, size_, anim, palette, c)


## Igual, por su nombre; vale también para las dos formas de El Proyeccionista.
func actor(key: String, at: Vector2, facing: int, size_: float, anim: String, palette: int, c: CanvasItem, when: float) -> void:
	var k := ROSTER.find(Arcade.PRIZE if key in ["lumen", "umbra"] else key)
	_figure(chars[k].second if key == "umbra" else chars[k], at, facing, size_, anim, palette, c, when)


func _figure(cd: CharacterData, at: Vector2, facing: int, size_: float, anim: String, palette: int, c: CanvasItem, when := -1.0) -> void:
	if c == null:
		c = self
	var p := Puppet.new(c, cd, palette)
	var keys: Array = cd.anims[anim].keys
	var pose: Dictionary = keys[0][1]
	if anim == "idle":
		var tt := fposmod(float(clock) / 1.0, 44.0)
		tt = floorf(tt / 3.0) * 3.0
		pose = FighterView.mix(keys[0][1], keys[1][1], 0.5 - 0.5 * cos(tt / 44.0 * TAU))
	elif anim != "idle":
		pose = FighterView.at_time(cd.anims[anim], when if when >= 0.0 else float(page_age), pose)
	if mood != "":
		pose = pose.duplicate()
		pose.face = mood
	var x := p.body_xform(pose, at, facing, size_)
	if not cd.key in ["salitre", "voltia", "toki", "osario", "flambe", "kaze", "filomena", "fortuna", "misiva", "lumen", "umbra"] and anim != "down":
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
	q.jaw = 1.0 if doll_talks and clock % 8 < 4 else 0.0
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
	if screen == "cast":
		# En El Reparto, solo el dueño de la casa. Al pasar la página, El Proyeccionista enseña su otra cara
		Ink.disc(c, Vector2(0, 8), Vector2(96, 14), Color(0.1, 0.07, 0.08, 0.42))
		actor("umbra" if ROSTER[index] == Arcade.PRIZE and page == 1 else ROSTER[index], Vector2(0, 0), 1, 1.35 if not ROSTER[index] in ["toki", "proyec"] else 1.1, "idle", 0, c, -1.0)
		return
	for i in 2:
		Ink.disc(c, Vector2(-200 + i * 400, 6), Vector2(66, 11), Color(0.1, 0.07, 0.08, 0.42))
		_fighter(picks[i], Vector2(-200 + i * 400, 0), 1 - i * 2, 1.0, "idle", tint(i), c)


func _stage() -> void:
	_backdrop()
	Ink.text_center(self, Vector2(640, 72), "ELIGE EL ESCENARIO", 48, Ink.PAPER, 16)
	var names: Array = ["Al azar"] + Stage.NAMES.values()
	for i in names.size():
		var y := 118.0 + i * 38.0
		var on := i == index
		var j := sin(clock * 0.12) * 3.0 if on else 0.0
		Ink.shape(self, PackedVector2Array([Vector2(44, y - 20), Vector2(426 + j, y - 22), Vector2(420 + j, y + 16), Vector2(38, y + 14)]), Ink.BLOOD if on else (Color("5a4320") if i == 0 else Color("2b2024")), 5.0)
		if i == 0: _die(Vector2(394, y - 3), 11.0, on)
		Ink.text(self, Vector2(62, y + 5), names[i], 20, Ink.PAPER if on else (Color("ffd97a") if i == 0 else Ink.PAPER.darkened(0.25)), HORIZONTAL_ALIGNMENT_LEFT, -1, 5)
	# Miniatura enmarcada como una pantalla de cine
	var r := Rect2(478, 122, 760, 427.5)
	draw_rect(r.grow(16), Ink.INK)
	draw_rect(r.grow(11), Ink.GOLD, false, 4.0)
	draw_texture_rect(preview.get_texture(), r, false)
	var text: String = names[index]
	var sub := "Lo decide la ruleta" if index == 0 else ("Para practicar sin distracciones" if index > ROSTER.size() else "La casa de " + chars[index - 1].display_name.capitalize())
	if index == 0:
		Ink.text_center(self, r.get_center() + Vector2(0, 10), "?", 170, Ink.PAPER, 34)
	Ink.text_center(self, Vector2(858, 600), text, 32, Ink.PAPER, 9)
	Ink.text_center(self, Vector2(858, 628), sub, 18, Ink.GOLD, 6, Ink.body())
	Ink.text_center(self, Vector2(640, 690), "Arriba y abajo para verlos  ·  Dash: ruleta  ·  Golpe ligero para empezar  ·  Esc para volver", 20, Ink.PAPER, 0, Ink.body())


func _backdrop() -> void:
	# Rayos giratorios: mitad alba, mitad penumbra
	draw_rect(Rect2(0, 0, 1280, 720), Color("241a1e"))
	var c := Vector2(640, 420)
	for i in 28:
		var a := TAU * i / 28.0 + (clock * 0.0016 if not Acceso.still() else 0.0)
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
	_list(Vector2(640, 322), 30.6, 22)
	var hello := not Ensayo.finished() and Trofeos.number("combates") == 0
	Ink.text_center(self, Vector2(640, 690), "¿Primera vez? Entra en APRENDER: Don Astilla te espera, y no tiene paciencia" if hello else "Direcciones para moverse  ·  Intro o golpe ligero para aceptar  ·  Esc para volver", 19 if hello else 18, Color("ffd97a") if hello else Ink.PAPER.darkened(0.2), 0, Ink.body())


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
	var gap := maxi(0, (row + 1) * PER_ROW - ROSTER.size()) * 103.0
	return Rect2(27 + (k % PER_ROW) * 206 + gap, 100 + row * 255, 196, 235)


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
	for k in ROSTER.size():
		var r := _tile(k)
		var secret := shut(k)
		var picked := [picks[0] == k and not dice[0], picks[1] == k and not dice[1] and (two_players or locked[0]) and not (for_trials or for_arcade or for_tower)]
		draw_rect(r.grow(8), Ink.INK)
		draw_rect(r, FILLS[k])
		draw_rect(r.grow(-6), Ink.GOLD, false, 2.5)
		var zoom_: float = {"toki": 0.6, "morvane": 0.6, "salitre": 0.64, "osario": 0.7, "flambe": 0.64, "kaze": 0.72, "voltia": 0.74, "filomena": 0.6, "proyec": 0.56}.get(ROSTER[k], 0.68) * 0.94
		var foot := Vector2(r.get_center().x + [-20, 24, 2, 4, 0, 0, 0, 0, 26, -8, -8, 0][k], r.end.y - 53)
		if secret: _silhouette(k, foot, zoom_)
		else: _fighter(k, foot, -1 if k in [1, 3] else 1, zoom_, "idle", tint(0) if picked[0] else (tint(1) if picked[1] else 0))
		draw_rect(Rect2(r.position.x + 6, r.end.y - 50, r.size.x - 12, 44), Color(Ink.INK, 0.9))
		_fit(Vector2(r.get_center().x, r.end.y - 30), "? ? ?" if secret else chars[k].display_name, 18, r.size.x - 18, Ink.PAPER, Ink.display())
		_fit(Vector2(r.get_center().x, r.end.y - 12), "Arcade: %d de %d" % [Arcade.crowned(), Arcade.NEED] if secret else chars[k].epithet, 13, r.size.x - 18, Ink.GOLD, Ink.body())
		if Paletas.gold_open(ROSTER[k]):
			Ink.shape(self, Ink.star(Vector2(r.get_center().x, r.position.y + 20), 6.0, 13.0, 5, -PI / 2), Ink.GOLD, 4.0)
		for p in 2:
			if picked[p] and not online and not secret: _swatches(k, p, r)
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
				Ink.text_center(self, at + Vector2(6 - 12 * p, 58), "¡LISTO!", 16, Ink.PAPER, 7)
	_dice_bar()
	var hint := "Cada jugador elige con sus direcciones y su golpe ligero" if two_players else ("Elige a tu rival" if locked[0] else "Elige a tu luchador")
	if online:
		hint = "Esperando a que elija tu rival" if locked[side] else "Elige a tu luchador  ·  Esc para salir"
	if for_trials: hint = "Elige con quién quieres practicar"
	if for_arcade: hint = "Elige al protagonista"
	if for_tower: hint = "Elige quién sube"
	if not online: hint += "  ·  Golpe medio: cambiar de color"
	if not (online and locked[side]): hint += "  ·  Dash: ruleta"
	var eye: int = 1 if locked[0] and not two_players else 0
	if dice[side if online else eye]: hint = "La ruleta elige entre los que tienes desbloqueados"
	elif shut(picks[side if online else eye]) or (two_players and not online and shut(picks[1])):
		var left := Arcade.NEED - Arcade.crowned()
		hint = "Termina el Arcade con %s más para desbloquearlo" % ("un luchador" if left == 1 else "%d luchadores" % left)
	Ink.text_center(self, Vector2(640, 690), hint, 22, Ink.PAPER, 0, Ink.body())


## «Al azar», bajo la cuadrícula.
func _dice_bar() -> void:
	var r := Rect2(470, 603, 340, 36)
	draw_rect(r.grow(6), Ink.INK)
	draw_rect(r, Color("5a4320"))
	var any := false
	for p in 2:
		if not dice[p] or locked[p]: continue
		any = true
		draw_rect(r.grow(3 + p * 8), Color("d8b04c") if p == 0 else Color("b0503f"), false, 6.0)
	for s: float in [-1.0, 1.0]: _die(Vector2(640 + s * 112, r.get_center().y), 12.0, any)
	Ink.text_center(self, Vector2(640, r.get_center().y + 9), "AL AZAR", 25, Ink.PAPER if any else Color("ffd97a"), 6)


func _die(at: Vector2, half: float, hot: bool) -> void:
	var x := Transform2D(0.2 * sin(clock * 0.06) if hot and not Acceso.still() else 0.12, at)
	Ink.shape(self, x * PackedVector2Array([Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)]), Color("fbf5e6"), 4.0)
	for q: Vector2 in [Vector2(-0.45, -0.45), Vector2(0.45, -0.45), Vector2.ZERO, Vector2(-0.45, 0.45), Vector2(0.45, 0.45)]: Ink.dot(self, x * (q * half), half * 0.17, Color("c0304a"))


## Texto centrado que se encoge si no cabe.
func _fit(at: Vector2, text: String, size_: int, room: float, col: Color, font: Font) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x
	Ink.text_center(self, at, text, size_ if w <= room else int(size_ * room / w), col, 0, font)


## El que aún no se puede elegir: su sombra, con la lente encendida de vez en cuando.
func _silhouette(k: int, at: Vector2, size_: float) -> void:
	var p := Puppet.new(self, chars[k], 0)
	var ink := {}
	for n: String in p.pal: ink[n] = Color("0f0b12")
	ink.glow = Color("f7e3a0") if clock % 170 < 26 else Color("2c2434")
	p.pal = ink
	var keys: Array = chars[k].anims.idle.keys
	var pose := FighterView.mix(keys[0][1], keys[1][1], 0.5 - 0.5 * cos(clock * 0.14))
	p.draw(pose, p.body_xform(pose, at, 1, size_), clock)


## Muestrario de colores del personaje señalado; el elegido va más grande y con su nombre.
func _swatches(k: int, p: int, r: Rect2) -> void:
	var now := tint(p)
	var x := r.position.x + 24 if p == 0 else r.end.x - 24
	# Si los dos señalan al mismo, cada uno tiene su columna a su lado
	for i in Paletas.COUNT:
		var at := Vector2(x, r.position.y + 86 + i * 15.5)
		var s := Paletas.swatch(chars[k], i)
		var on := i == now
		if on: Ink.dot(self, at, 11.5, Ink.GOLD)
		Ink.dot(self, at, 8.5 if on else 6.5, Ink.INK)
		Ink.dot(self, at, 6.5 if on else 4.5, s[0])
		draw_circle_arc_half(at, 6.5 if on else 4.5, s[1])
		if i >= Paletas.open(ROSTER[k]):
			# El oro se gana en el Arcade
			Ink.dot(self, at, 5.0, Color(0.09, 0.06, 0.08, 0.8))
			draw_line(at + Vector2(-3, -3), at + Vector2(3, 3), Color("8a7a70"), 1.8)
			draw_line(at + Vector2(-3, 3), at + Vector2(3, -3), Color("8a7a70"), 1.8)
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
	_fighter(picks[0], Vector2(985, 492), -1, 1.5 if not who in ["toki", "proyec"] else 1.2, "idle", tint(0))
	Ink.shape(self, PackedVector2Array([Vector2(40, 520), Vector2(1240, 520), Vector2(1240, 648), Vector2(40, 648)]), Color("2b2024"), 7.0)
	draw_rect(Rect2(48, 528, 1184, 112), Ink.GOLD, false, 2.0)
	TrialHud.row(self, Vector2(640, 566), list[index].steps, -1, clock, 1120.0)
	Ink.text_center(self, Vector2(640, 626), list[index].tip, 20, Ink.PAPER, 0, Ink.body())
	Ink.text_center(self, Vector2(640, 690), "Golpe ligero o Intro para empezar  ·  Esc para elegir a otro", 20, Ink.PAPER, 0, Ink.body())


# --- Arcade -------------------------------------------------------------------

func _arcade_input(yes: bool, no: bool) -> void:
	if page_age < 14:
		return                       # que el botón del combate no se cuele aquí
	match screen:
		"arcade":
			if yes:
				Sfx.play("ui_ok")
				chosen.emit("arcade_go", false)
			elif no:
				chosen.emit("title", null)
		"continue":
			if yes:
				Sfx.play("bell")
				chosen.emit("arcade_go", true)
			elif no:
				chosen.emit("title", null)
		"ending":
			if not yes: return
			var text: Array = Finales.TEXT[arcade.who]
			# Primero termina de escribirse; luego pasa de cartel
			if page < text.size() and page_age * 0.9 < text[page].length():
				page_age = 1000
			elif page < text.size():
				page += 1
				page_age = 0
				Sfx.play("cut")
			else:
				chosen.emit("title", null)


func _boss_head(at: Vector2, z: float, facing: int) -> void:
	var cd := _boss()
	draw_set_transform_matrix(Transform2D(0.0, Vector2(z * facing, z), 0.0, at))
	Puppet.new(self, cd, 0).head("smug", clock)
	draw_set_transform_matrix(Transform2D.IDENTITY)


var _boss_cd: CharacterData
func _boss() -> CharacterData:
	if _boss_cd == null:
		_boss_cd = CharacterData.load_by_key(Arcade.BOSS)
	return _boss_cd


## El recorrido, dibujado como una tira de película: un fotograma por rival.
func _arcade() -> void:
	_backdrop()
	Ink.text_center(self, Vector2(640, 66), "ARCADE", 48, Ink.PAPER, 16)
	var n := arcade.order.size()
	draw_rect(Rect2(0, 96, 1280, 168), Color("171014"))
	for i in range(-1, 34):
		for y: float in [103.0, 246.0]: draw_rect(Rect2(i * 40.0 + 10.0, y, 20, 11), Color("d8c8a4"))
	for i in n:
		var c := Vector2(640 + (i - (n - 1) / 2.0) * 137.0, 180)
		var now := i == arcade.step
		var r := Rect2(c - Vector2(60, 57), Vector2(120, 114))
		draw_rect(r, Color("8c2636") if now else (Color("4a3b3f") if i > arcade.step else Color("2b2024")))
		draw_rect(r, Ink.GOLD if now and clock % 30 < 20 else Color("7a6440"), false, 4.0 if now else 2.0)
		if i == n - 1:
			if now: _boss_head(c + Vector2(-4, 26), 0.72, -1)
			else: Ink.text_center(self, c + Vector2(0, 24), "?", 64, Color("d8b04c"), 8)
		else:
			var k := ROSTER.find(arcade.order[i])
			var z: float = 0.98 * chars[k].rig.get("face", 0.82)
			draw_set_transform_matrix(Transform2D(0.0, Vector2(-z, z), 0.0, c + Vector2(0, 6 + 1.1 * chars[k].rig.get("face_y", 5.0))))
			Puppet.new(self, chars[k], 0).head("ko" if i < arcade.step else "calm", clock)
			draw_set_transform_matrix(Transform2D.IDENTITY)
		if i < arcade.step:
			draw_rect(r, Color(0.09, 0.06, 0.08, 0.6))
			draw_line(c + Vector2(-34, -32), c + Vector2(34, 32), Color("b5432f"), 9.0)
			draw_line(c + Vector2(-34, 32), c + Vector2(34, -32), Color("b5432f"), 9.0)
	# Quién contra quién
	var foe := arcade.foe()
	var cd: CharacterData = _boss() if arcade.at_boss() else chars[ROSTER.find(foe)]
	for x: float in [250.0, 1030.0]: Ink.disc(self, Vector2(x, 626), Vector2(110, 15), Color(0, 0, 0, 0.45))
	_fighter(picks[0], Vector2(250, 622), 1, 1.25 if not arcade.who in ["toki", "proyec"] else 1.0, "idle", tint(0))
	if arcade.at_boss():
		var p := Puppet.new(self, cd, 0)
		var pose := FighterView.mix(cd.anims.idle.keys[0][1], cd.anims.idle.keys[1][1], 0.5 - 0.5 * cos(clock * 0.14))
		p.draw(pose, p.body_xform(pose, Vector2(1030, 622), -1, 0.98), clock)
	else:
		_fighter(ROSTER.find(foe), Vector2(1030, 622), -1, 1.25 if foe != "toki" else 1.05, "idle", 0 if foe != arcade.who else 1)
	Ink.text_center(self, Vector2(640, 350), "COMBATE FINAL" if arcade.at_boss() else "COMBATE %d DE %d" % [arcade.step + 1, n], 28, Ink.GOLD, 10)
	Ink.text_center(self, Vector2(640, 404), chars[picks[0]].display_name, 31, Ink.PAPER, 11)
	Ink.text_center(self, Vector2(640, 448), "contra", 22, Ink.PAPER.darkened(0.1), 7, Ink.body())
	Ink.text_center(self, Vector2(640, 492), cd.display_name, 31, Color("e88a78"), 11)
	Ink.text_center(self, Vector2(640, 520), cd.epithet, 19, Ink.GOLD, 7, Ink.body())
	Ink.text_center(self, Vector2(640, 574), "La Última Sesión" if arcade.at_boss() else Stage.NAMES[arcade.stage()], 22, Ink.PAPER, 8, Ink.body())
	Ink.text_center(self, Vector2(640, 604), "Dificultad: " + LEVELS[arcade.level()].to_lower(), 17, Ink.PAPER.darkened(0.15), 6, Ink.body())
	Ink.text_center(self, Vector2(640, 690), "Golpe ligero o Intro para pelear  ·  Esc abandona la partida", 20, Ink.PAPER, 0, Ink.body())


func _continue() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("120c0f"))
	# Un solo foco sobre el luchador caído
	draw_colored_polygon(PackedVector2Array([Vector2(560, 0), Vector2(720, 0), Vector2(930, 600), Vector2(350, 600)]), Color(1.0, 0.9, 0.65, 0.13))
	Ink.disc(self, Vector2(640, 600), Vector2(300, 40), Color(1.0, 0.9, 0.65, 0.2))
	_fighter(picks[0], Vector2(690, 600), 1, 1.35, "down", tint(0))
	Ink.text_center(self, Vector2(640, 150), "¿CONTINUAR?", 74, Ink.PAPER, 14)
	var left := maxi(0, 10 - page_age / 60)
	var pop := 1.0 + 0.4 * maxf(0.0, 1.0 - (page_age % 60) / 12.0)
	draw_set_transform(Vector2(640, 330), 0.0, Vector2(pop, pop))
	Ink.text_center(self, Vector2(0, 40), str(left), 130, Color("e0683a") if left < 4 else Ink.GOLD, 16)
	draw_set_transform(Vector2.ZERO)
	if quote != "":
		Ink.text_center(self, Vector2(640, 196), "«%s»" % quote, 23, Ink.PAPER.darkened(0.2), 0, Ink.body())
	Ink.text_center(self, Vector2(640, 690), "Golpe ligero para volver a intentarlo  ·  Esc para rendirte", 20, Ink.PAPER, 0, Ink.body())


## Carteles del final y, para terminar, los créditos.
func _ending() -> void:
	var text: Array = Finales.TEXT[arcade.who]
	draw_rect(Rect2(0, 0, 1280, 720), Color("120c0f"))
	var r := Rect2(70, 60, 1140, 560)
	draw_rect(r, Color("1d1418"))
	draw_rect(r, Ink.GOLD, false, 5.0)
	draw_rect(r.grow(-14), Ink.GOLD, false, 1.5)
	for q: Array in [[r.position, 1, 1], [Vector2(r.end.x, r.position.y), -1, 1], [Vector2(r.position.x, r.end.y), 1, -1], [r.end, -1, -1]]:
		var o: Vector2 = q[0] + Vector2(q[1] * 38, q[2] * 38)
		Ink.arc(self, o, 17.0, 0, TAU, 14, Ink.GOLD, 2.5)
		Ink.dot(self, o, 5.0, Ink.GOLD)
	if page < text.size():
		var line: String = text[page]
		var f := Ink.display()
		var h := f.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_CENTER, 940, 40).y
		draw_multiline_string(f, Vector2(170, 340 - h / 2.0 + f.get_ascent(40)), line.left(int(page_age * 0.9) + 1), HORIZONTAL_ALIGNMENT_CENTER, 940, 40, -1, Ink.PAPER)
		Ink.text_center(self, Vector2(640, 592), "%d" % (page + 1), 20, Ink.GOLD, 0, Ink.body())
	else:
		Ink.disc(self, Vector2(330, 560), Vector2(150, 19), Color(1.0, 0.85, 0.5, 0.16))
		_fighter(picks[0], Vector2(330, 556), 1, 1.6 if not arcade.who in ["toki", "proyec"] else 1.28, "win", Paletas.GOLD)
		Ink.text_center(self, Vector2(800, 210), "FIN", 120, Ink.PAPER, 0)
		var rows := [["Protagonista", chars[picks[0]].display_name.capitalize()], ["Tiempo de combate", Arcade.clock(arcade.ticks)], ["Continuaciones", str(arcade.continues)], ["Dificultad", LEVELS[arcade.base].to_lower()]]
		for i in rows.size():
			Ink.text(self, Vector2(590, 290 + i * 40), rows[i][0], 22, Ink.GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
			Ink.text(self, Vector2(830, 290 + i * 40), rows[i][1], 22, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
		var glow := 0.75 + 0.25 * sin(clock * 0.1)
		Ink.text_center(self, Vector2(830, 500), "¡ARCADE COMPLETADO!" if Arcade.all_open else "Has conseguido el color ORO", 30, Color(Color("ffd75e"), glow), 0)
		Ink.text_center(self, Vector2(830, 534), "Su casilla luce ahora una estrella" if Arcade.all_open else "Elígelo con el golpe medio en la selección", 18, Ink.PAPER.darkened(0.1), 0, Ink.body())
		if arcade.news:
			Ink.text_center(self, Vector2(830, 580), "¡Y EL PROYECCIONISTA SE UNE AL REPARTO!", 24, Color(Color("d8a8ff"), glow), 0)
		elif not Arcade.unlocked():
			Ink.text_center(self, Vector2(830, 578), "Arcade terminado con %d de %d luchadores" % [Arcade.crowned(), Arcade.NEED], 18, Color("c9a8e8"), 0, Ink.body())
	Ink.text_center(self, Vector2(640, 676), "Golpe ligero para seguir", 19, Ink.PAPER.darkened(0.2), 0, Ink.body())


func _settings() -> void:
	_backdrop()
	_panel(Rect2(250, 70, 780, 540))
	Ink.text_center(self, Vector2(640, 142), "AJUSTES", 50, Ink.PAPER, 0)
	var it := items()
	for i in it.size():
		var y := 202.0 + i * 51.0
		var on := i == index
		if on:
			Ink.shape(self, PackedVector2Array([Vector2(292, y - 31), Vector2(990, y - 34), Vector2(986, y + 14), Vector2(288, y + 11)]), Ink.BLOOD, 5.0)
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


func _access() -> void:
	_backdrop()
	_panel(Rect2(200, 60, 880, 560))
	Ink.text_center(self, Vector2(640, 128), "ACCESIBILIDAD", 46, Ink.PAPER, 0)
	var it := items()
	var n := Acceso.OPTIONS.size()
	for i in it.size():
		var y := 196.0 + i * 62.0 + (14.0 if i >= n else 0.0)
		var on := i == index
		if on: Ink.shape(self, PackedVector2Array([Vector2(238, y - 31), Vector2(1044, y - 34), Vector2(1040, y + 16), Vector2(234, y + 13)]), Ink.BLOOD, 5.0)
		var col := Ink.PAPER if on else Ink.PAPER.darkened(0.2)
		if i >= n:
			Ink.text_center(self, Vector2(640, y), it[i], 25, col, 8)
			continue
		var o: Array = Acceso.OPTIONS[i]
		Ink.text(self, Vector2(268, y), it[i], 24, col, HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
		Ink.text_center(self, Vector2(880, y), "‹  %s  ›" % o[2][Acceso.level(o[0])], 22, Color("ecc05a"), 7)
	var tip: String = Acceso.OPTIONS[index][3] if index < n else ("Pone todas las opciones en su versión más tranquila" if index == n else "")
	Ink.text_center(self, Vector2(640, 590), tip, 19, Ink.GOLD, 0, Ink.body())
	Ink.text_center(self, Vector2(640, 690), "Izquierda y derecha para cambiar  ·  Se guarda solo", 18, Ink.PAPER.darkened(0.2), 0, Ink.body())


## Solo la primera vez: avisar antes de enseñar nada que parpadee.
func _warning() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("120c0f"))
	draw_rect(Rect2(170, 90, 940, 540), Color("1d1418"))
	draw_rect(Rect2(170, 90, 940, 540), Ink.GOLD, false, 4.0)
	Ink.text_center(self, Vector2(640, 170), "ANTES DE EMPEZAR", 44, Ink.PAPER, 0)
	var f := Ink.body()
	draw_multiline_string(f, Vector2(250, 240), "Este juego tiene destellos, parpadeos y temblores de pantalla. A un pequeño porcentaje de personas, sobre todo con epilepsia fotosensible, pueden sentarles mal.", HORIZONTAL_ALIGNMENT_CENTER, 780, 25, -1, Ink.PAPER)
	draw_multiline_string(f, Vector2(250, 380), "Puedes suavizarlos ahora, o más tarde en Ajustes > Accesibilidad. Si notas mareo o molestias al jugar, para y descansa.", HORIZONTAL_ALIGNMENT_CENTER, 780, 22, -1, Color("f0cf9a"))
	_list(Vector2(640, 510), 56, 27)
	Ink.text_center(self, Vector2(640, 680), "Arriba y abajo para elegir  ·  Intro o golpe ligero para aceptar", 18, Ink.PAPER.darkened(0.2), 0, Ink.body())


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
			Ink.text(self, Vector2(288, mid), it[i], 18, col, HORIZONTAL_ALIGNMENT_LEFT, -1, 7)
			for k in ROSTER.size():
				_face(k, Vector2(484 + k * 34.5, mid - 7), picks[i] == k, tint(i) if picks[i] == k else 0, 1 if i == 0 else -1)
			var who: String = "LUMEN" if ROSTER[picks[i]] == Arcade.PRIZE else chars[picks[i]].display_name.get_slice(" ", 1)
			Ink.text(self, Vector2(888, mid), who, 20, Color("ecc05a"), HORIZONTAL_ALIGNMENT_LEFT, -1, 6)
			y += 66.0
		elif i < 2 + Training.OPTIONS.size():
			var o: Array = Training.OPTIONS[i - 2]
			Ink.text(self, Vector2(300, y), it[i], 20, col, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Ink.body())
			Ink.text_center(self, Vector2(820, y), "‹  " + o[2][training.opts[o[0]]] + "  ›", 20, Color("ecc05a") if on else Ink.PAPER, 6, Ink.body())
			y += 28.5
		elif i == 2 + Training.OPTIONS.size():
			Ink.text(self, Vector2(300, y), it[i], 20, col, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Ink.body())
			Ink.text_center(self, Vector2(820, y), "‹  " + Stage.NAMES[here].to_upper() + "  ›", 20, Color("ecc05a") if on else Ink.PAPER, 6, Ink.body())
			y += 38.0
		else:
			Ink.text_center(self, Vector2(640, y), it[i], 22, col, 7)
			y += 32.5


func _slots() -> void:
	_panel(Rect2(150, 24, 980, 606))
	Ink.text_center(self, Vector2(640, 78), "GRABACIONES", 38, Ink.PAPER, 0)
	var who: String = "LUMEN" if training.rival == Arcade.PRIZE else CharacterData.load_by_key(training.rival).display_name if training.rival != "" else ""
	Ink.text_center(self, Vector2(640, 108), "Del rival: " + who + ". Se guardan solas, y cada luchador tiene las suyas.", 18, Ink.GOLD, 0, Ink.body())
	var it := items()
	for i in it.size():
		var on := i == index
		var col := Ink.PAPER if on else Ink.PAPER.darkened(0.18)
		if i < Training.SLOTS:
			_slot_row(i, 136.0 + i * 82.0, on)
		elif i < it.size() - 1:
			var y := 500.0 + (i - Training.SLOTS) * 40.0
			if on: Ink.shape(self, PackedVector2Array([Vector2(184, y - 25), Vector2(1098, y - 27), Vector2(1095, y + 11), Vector2(181, y + 9)]), Ink.BLOOD, 4.0)
			var o: Array = Training.TAPE_OPTIONS[i - Training.SLOTS]
			Ink.text(self, Vector2(212, y), it[i], 20, col, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Ink.body())
			Ink.text_center(self, Vector2(820, y), "‹  " + o[2][training.opts[o[0]]] + "  ›", 20, Color("ecc05a") if on else Ink.PAPER, 6, Ink.body())
		else:
			if on: Ink.shape(self, PackedVector2Array([Vector2(520, 571), Vector2(762, 569), Vector2(759, 607), Vector2(517, 605)]), Ink.BLOOD, 4.0)
			Ink.text_center(self, Vector2(640, 597), it[i], 23, col, 7)
	var foot := "Izquierda y derecha para cambiar"
	if index < Training.SLOTS:
		foot = "Golpe medio otra vez para borrarlo del todo" if sure else ("Golpe ligero: grabar en este hueco" if training.slots[index].is_empty() else "Izquierda y derecha: que salga o no  ·  Golpe ligero: grabar en este  ·  Golpe medio: borrar")
	elif index == it.size() - 1: foot = "Los huecos activados se turnan al azar"
	draw_rect(Rect2(0, 660, 1280, 60), Color(0.07, 0.045, 0.06, 0.94))
	Ink.text_center(self, Vector2(640, 696), foot, 18, Color("ff9a80") if sure else Ink.PAPER.darkened(0.1), 0, Ink.body())


## Un hueco: si sale, cuánto dura y qué golpes lleva dentro.
func _slot_row(i: int, y: float, on: bool) -> void:
	var t: Array = training.slots[i]
	var r := Rect2(186, y, 908, 72)
	Ink.shape(self, PackedVector2Array([r.position, r.position + Vector2(r.size.x + 3, -2), r.end, r.position + Vector2(-3, r.size.y - 1)]), Ink.BLOOD if on else Color("33262b"), 4.0)
	Ink.text(self, r.position + Vector2(24, 32), "HUECO %d" % (i + 1), 24, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 6)
	if training.slot == i:
		Ink.dot(self, r.position + Vector2(33, 53), 7.0, Ink.INK)
		Ink.dot(self, r.position + Vector2(33, 53), 5.0, Color("ff5a48"))
		Ink.text(self, r.position + Vector2(46, 59), "se graba aquí", 15, Color("ffc9b8"), HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
	if t.is_empty():
		Ink.text(self, r.position + Vector2(220, 43), "Vacío", 20, Ink.PAPER.darkened(0.35), HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
		return
	var live: bool = training.on[i]
	Ink.text_center(self, r.position + Vector2(812, 43), "‹  SALE  ›" if live else "‹  NO SALE  ›", 20, Color("a8e08a") if live else Ink.PAPER.darkened(0.3), 5, Ink.body())
	# La tira: direcciones como raya y golpes como botones, en su momento
	var x0 := r.position.x + 220.0
	var w := 410.0
	var mid := y + 38.0
	draw_rect(Rect2(x0 - 8, y + 10, w + 16, 52), Color(Ink.INK, 0.75))
	draw_line(Vector2(x0, mid), Vector2(x0 + w, mid), Color(1, 1, 1, 0.18), 2.0)
	var z := w / maxf(60.0, t.size())
	var prev := 0
	var last_x := -99.0
	for k in t.size():
		var bits: int = t[k]
		var x := x0 + k * z
		var lift := (-13.0 if bits & Controls.UP else (13.0 if bits & Controls.DOWN else 0.0))
		if bits & Training.FWD: draw_rect(Rect2(x, mid + lift - 2, z + 0.5, 4), Color("ffd97a"))
		elif bits & Training.BACK: draw_rect(Rect2(x, mid + lift - 2, z + 0.5, 4), Color("8fb8e8"))
		elif lift != 0.0: draw_rect(Rect2(x, mid + lift - 2, z + 0.5, 4), Color("d8cdb8"))
		prev = bits
	prev = 0
	for k in t.size():
		var hit: int = t[k] & ~prev & Training.BUTTONS
		prev = t[k]
		if hit == 0: continue
		var x := maxf(x0 + k * z + 5, last_x + 20.0)
		for q: Array in TrainingHud.BUTTONS:
			if not hit & q[0] or x > x0 + w: continue
			Ink.dot(self, Vector2(x, mid), 11.5, Ink.INK)
			Ink.dot(self, Vector2(x, mid), 9.5, Color(q[2]))
			Ink.text_center(self, Vector2(x, mid + 5), q[1], 13, Color.WHITE, 0, Ink.body())
			last_x = x
			x += 20.0
	Ink.text(self, Vector2(x0 + w + 18, y + 43), "%.1f s" % (t.size() / 60.0), 18, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())


## Cara de un personaje dentro de un medallón, para elegir rápido.
func _face(k: int, at: Vector2, on: bool, palette: int, facing: int) -> void:
	if shut(k):
		Ink.ellipse(self, at, Vector2(17, 17), Color("3a2c30"), 5.0)
		Ink.text_center(self, at + Vector2(0, 7), "?", 20, Color("8a7a70"), 0)
		return
	Ink.ellipse(self, at, Vector2(19.5, 19.5), Ink.GOLD if on else Color("3a2c30"), 5.0)
	Ink.disc(self, at, Vector2(16, 16), [Color("6b4c2c"), Color("6b5a78"), Color("2f5a62"), Color("3a5080"), Color("7a4a34"), Color("4a6b4c"), Color("8a4030"), Color("8c5468"), Color("7a3f58"), Color("7a2f58"), Color("8a6c2e"), Color("6a5a40")][k] if on else (Color("56634f") if chars[k].key == "osario" else Color("241a1e")))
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
		var y := 124.0 + i * (36.0 if column < 2 else 29.6)
		var on := i == index
		var k_ := 0.0 if column < 2 else 3.5
		if on:
			Ink.shape(self, PackedVector2Array([Vector2(238, y - 25 + k_), Vector2(1044, y - 27 + k_), Vector2(1041, y + 10 - k_), Vector2(235, y + 8 - k_)]), Ink.BLOOD, 4.0)
		var col := Ink.PAPER if on else Ink.PAPER.darkened(0.18)
		if i == 0:
			Ink.text_center(self, Vector2(640, y), "‹   " + it[i] + "   ›", 23, Color("ecc05a"), 7)
		elif i >= it.size() - 2:
			Ink.text_center(self, Vector2(640, y), it[i], 21, col, 7)
		else:
			Ink.text(self, Vector2(290, y), it[i], 21, col, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Ink.body())
			var what := Controls.label(column, Controls.actions_of(column)[i - 1])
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
		Ink.text(self, Vector2(160, y), m[0], 21, [Color("ecc05a"), Color("b48be0"), Color("7fd0d0"), Color("8fc0ff"), Color("e0a070"), Color("a4dc92"), Color("ffa860"), Color("f3a8bb"), Color("f58a9c"), Color("f07ac8"), Color("ffd95c"), Color("f0d890")][list_who], HORIZONTAL_ALIGNMENT_LEFT, -1, 0)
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


func _result() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.06, 0.04, 0.05, 0.8))
	var y := 220.0
	_fit(Vector2(1086, y), winner_name, 34, 336.0, Ink.GOLD, Ink.display())
	_list(Vector2(1086, y + 76), 50, 23)
	if note != "" and note_age < 240: Ink.text_center(self, Vector2(1086, 560), note, 17, Color("ffd97a"), 7, Ink.body())


func _learn() -> void:
	_backdrop()
	Ink.text_center(self, Vector2(640, 110), "APRENDER", 60, Ink.PAPER, 18)
	_fighter(0, Vector2(210, 634), 1, 1.35, "idle")
	_fighter(8, Vector2(1080, 634), -1, 1.35, "idle")
	_list(Vector2(640, 270), 60, 29)
	var tips := ["Diez lecciones cortas con Don Astilla y Madame Filomena" + ("  ·  Completado" if Ensayo.finished() else ""), "Practica con el rival a tu gusto, grabaciones y datos", "Seis retos por luchador, con demostración", ""]
	Ink.text_center(self, Vector2(640, 560), tips[index], 20, Ink.GOLD, 8, Ink.body())


func _extras() -> void:
	_backdrop()
	Ink.text_center(self, Vector2(640, 110), "EXTRAS", 60, Ink.PAPER, 18)
	_list(Vector2(640, 220), 56, 30)
	var tips := ["%d de %d trofeos" % [Trofeos.count(), Trofeos.LIST.size()], "Las portadas de tus últimos combates, para releerlas o mandarlas", "%d de %d capítulos vistos en el Arcade" % [Historias.count(), Historias.TALES.size() * 3], "Quién es cada luchador, de dónde viene y qué esconde", "Tus últimos %d combates y tus favoritos" % Grabacion.KEEP, ""]
	Ink.text_center(self, Vector2(640, 570), tips[index], 22, Ink.GOLD, 8, Ink.body())


# --- Hemeroteca ---------------------------------------------------------------

func _covers() -> void:
	_backdrop()
	if covers.is_empty():
		Ink.text_center(self, Vector2(640, 72), "HEMEROTECA", 48, Ink.PAPER, 16)
		Ink.text_center(self, Vector2(640, 340), "El archivo está vacío", 34, Ink.PAPER, 10)
		Ink.text_center(self, Vector2(640, 380), "Cada combate que termines saldrá en portada y se guardará aquí", 22, Ink.GOLD, 7, Ink.body())
		return
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.06, 0.04, 0.05, 0.5))
	Ink.text_center(self, Vector2(1086, 58), "HEMEROTECA", 32, Ink.PAPER, 12)
	var first := clampi(index - 5, 0, maxi(0, covers.size() - 11))
	for n in mini(11, covers.size()):
		var i := first + n
		var h: Hemeroteca = covers[i]
		var y := 100.0 + n * 46.0
		var on := i == index
		Ink.shape(self, PackedVector2Array([Vector2(906, y - 18), Vector2(1266, y - 20), Vector2(1262, y + 20), Vector2(902, y + 19)]), Ink.BLOOD if on else Color("2f2429"), 4.0)
		if h.fav: Ink.shape(self, Ink.star(Vector2(1246, y), 4.0, 10.0, 5, -PI / 2), Ink.GOLD, 3.5)
		Ink.text(self, Vector2(916, y - 3), "N.º %d  ·  %s" % [h.number, h.date], 13, Color("f0cf9a"), HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
		var head: String = h.news.headline
		while Ink.body().get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x > 316.0: head = head.left(head.length() - 2).strip_edges() + "…"
		Ink.text(self, Vector2(916, y + 14), head, 15, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
	if note != "" and note_age < 240: Ink.text_center(self, Vector2(1086, 628), note, 17, Color("ffd97a"), 7, Ink.body())
	Ink.text_center(self, Vector2(640, 711), "Ligero: guardar como imagen  ·  Medio: recortarla, para que no se borre  ·  Dash: abrir la carpeta  ·  Esc: volver", 17, Ink.PAPER, 0, Ink.body())


## Dibuja la portada aparte, al doble de tamaño y sin el filtro de película, y la guarda.
func save_cover() -> void:
	if paper.news.is_empty(): return
	Sfx.play("ui_ok")
	var vp := SubViewport.new()
	vp.size = Vector2i(int(Periodico.W * 2.0) + 120, int(Periodico.H * 2.0) + 120)
	vp.disable_3d = true
	vp.msaa_2d = Viewport.MSAA_4X
	vp.oversampling_override = 2.0       # letras nítidas al doble de tamaño
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var back := ColorRect.new()
	back.color = Color("2b2024")
	back.size = vp.size
	vp.add_child(back)
	var copy := Periodico.new()
	copy.menu = self
	copy.news = paper.news
	copy.quote = paper.quote
	copy.number = paper.number
	copy.date = paper.date
	copy.pivot_offset = Vector2.ZERO
	copy.scale = Vector2(2, 2)
	copy.position = Vector2(60, 60)
	copy.visible = true
	vp.add_child(copy)
	add_child(vp)
	for i in 3: await get_tree().process_frame
	var img := vp.get_texture().get_image()
	vp.queue_free()
	var path := Hemeroteca.image_path(paper.number)
	var ok := img != null and img.save_png(path) == OK
	note = "Guardada en Imágenes > Umbra y Lumen" if ok else "No se ha podido guardar la imagen"
	note_age = 0


# --- Historias cruzadas -------------------------------------------------------

func play_scene(hero_: String, part_: String, tint_ := 0) -> void:
	hero = hero_
	part = part_
	line = -1
	hero_tint = tint_
	open("scene")
	theater.show_place(Historias.place(hero, part))
	theater.step()
	Historias.mark(hero, part)
	Sfx.play("projector", 1.0, -4.0)


func _lines() -> Array:
	return Historias.TALES[hero][part]


func _scene_input(yes: bool, no: bool) -> void:
	if page_age < 12: return
	if no:
		chosen.emit("scene_done", null)
	elif yes:
		# Primero se termina de escribir; luego se pasa a la línea siguiente
		if line >= 0 and page_age * 0.8 < (_lines()[line][1] as String).length():
			page_age = 2000
			return
		line += 1
		page_age = 0
		if line >= _lines().size():
			line = _lines().size() - 1
			page_age = 2000
			chosen.emit("scene_done", null)
		else: Sfx.play("ui_move", 0.9, -6.0)


func _scene_step() -> void:
	theater.step()
	if line < 0:
		if page_age > 150:
			line = 0
			page_age = 0
		return
	var text: String = _lines()[line][1]
	var n := int(page_age * 0.8)
	if page_age % 4 == 0 and n < text.length() and not text[n] in [" ", ".", ","]:
		Sfx.play("voz", Voces.PITCH[_voice(n)] * (0.9 + 0.025 * (text.unicode_at(n) % 9)), -5.0)


## Quién pone la voz en esa letra: Filomena habla por dos.
func _voice(n: int) -> String:
	var who: String = [hero, Historias.other(hero, part)][_lines()[line][0]]
	if who == "filomena" and n < (_lines()[line][1] as String).find(" — "): return "astilla"
	return "lumen" if who == Arcade.PRIZE else who


func _scene_cast(c: CanvasItem) -> void:
	if hero == "": return
	var pair := [hero, Historias.other(hero, part)]
	for i in 2:
		var at := Vector2(-205 + i * 410, 0)
		Ink.disc(c, at + Vector2(0, 6), Vector2(66, 11), Color(0.1, 0.07, 0.08, 0.42))
		var talking := line >= 0 and int(_lines()[line][0]) == i
		var n := int(page_age * 0.8)
		var typing: bool = talking and n < (_lines()[line][1] as String).length()
		mood = ""
		if talking:
			mood = _lines()[line][2]
			doll_talks = typing and _voice(n) == "astilla"
			if typing and not doll_talks and clock % 12 < 6 and mood in ["calm", "smug", "happy", "angry"]: mood = "shout"
		var anim := "tired" if i == 1 and part == "after" else "idle"
		_figure(chars[ROSTER.find(pair[i])], at, 1 - i * 2, 1.0, anim, hero_tint if i == 0 else 0, c, float(clock % 4000) if anim != "idle" else -1.0)
		mood = ""
		doll_talks = false


func _scene() -> void:
	draw_texture_rect(theater.get_texture(), Rect2(0, 0, 1280, 720), false)
	draw_rect(Rect2(0, 0, 1280, 54), Color("120c0f"))
	draw_rect(Rect2(0, 666, 1280, 54), Color("120c0f"))
	if line < 0:
		# Rótulo de cine mudo
		var k := minf(1.0, page_age / 10.0) * clampf((150.0 - page_age) / 12.0, 0.0, 1.0)
		draw_rect(Rect2(0, 0, 1280, 720), Color(0.07, 0.05, 0.06, maxf(k, 0.0)))
		draw_rect(Rect2(290, 220, 700, 270), Color(Ink.GOLD, k), false, 4.0)
		draw_rect(Rect2(302, 232, 676, 246), Color(Ink.GOLD, k), false, 1.5)
		Ink.text_center(self, Vector2(640, 306), Historias.NUMERAL[part], 26, Color(Ink.GOLD, k), 0)
		var title: String = Historias.TALES[hero].title
		_fit(Vector2(640, 372), title, 44, 620.0, Color(Ink.PAPER, k), Ink.display())
		Ink.text_center(self, Vector2(640, 430), Prensa.NAME.get(hero, "El Proyeccionista"), 22, Color(Ink.PAPER, k * 0.8), 0, Ink.body())
		return
	var l: Array = _lines()[line]
	var left: bool = l[0] == 0
	var who: String = [hero, Historias.other(hero, part)][l[0]]
	var f := Ink.body()
	var box := f.get_multiline_string_size(l[1], HORIZONTAL_ALIGNMENT_LEFT, 640, 27)
	var w := box.x + 60.0
	var h := box.y + 40.0
	var x := 90.0 if left else 1190.0 - w
	var y := 196.0 - h
	var pop := minf(1.0, page_age / 6.0)
	var tip := Vector2(410 if left else 870, y + h + 46.0)
	x = clampf(x, tip.x - w + 46.0, tip.x - 56.0)      # el pico siempre sale del bocadillo
	draw_set_transform(tip, 0.0, Vector2(pop, pop))
	var o := Vector2(x, y) - tip
	Ink.shape(self, PackedVector2Array([Vector2(-26, -52), Vector2(12, -52), Vector2(4, 0)]), Color("f6efda"), 6.0)
	var r := 22.0
	var pts: Array = []
	for q: Array in [[o + Vector2(r, r), PI], [o + Vector2(w - r, r), PI * 1.5], [o + Vector2(w - r, h - r), 0.0], [o + Vector2(r, h - r), PI * 0.5]]:
		for k in 5: pts.append((q[0] as Vector2) + Vector2.from_angle(q[1] + k * PI / 8.0) * r)
	Ink.shape(self, PackedVector2Array(pts), Color("f6efda"), 6.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-22, -54), Vector2(9, -54), Vector2(7, -44), Vector2(-16, -44)]), Color("f6efda"))
	draw_multiline_string(f, o + Vector2(30, 20 + f.get_ascent(27)), (l[1] as String).left(int(page_age * 0.8) + 1), HORIZONTAL_ALIGNMENT_LEFT, 640, 27, -1, Ink.INK)
	draw_set_transform(Vector2.ZERO)
	var tag: String = Prensa.NAME.get(who, "El Proyeccionista")
	if left: Ink.text(self, Vector2(60, 700), tag, 24, Color("ecc05a"), HORIZONTAL_ALIGNMENT_LEFT, -1, 0)
	else: Ink.text_right(self, Vector2(1220, 700), tag, 24, Color("ecc05a"), 0)
	Ink.text_center(self, Vector2(640, 699), "Golpe ligero: seguir  ·  Esc: saltar la escena", 16, Ink.PAPER.darkened(0.25), 0, Ink.body())


func _stories_input(any: int, yes: bool, no: bool) -> void:
	var n := ROSTER.size() * 3
	var d := 0
	if any & Controls.RIGHT: d = 1
	elif any & Controls.LEFT: d = -1
	elif any & Controls.DOWN: d = 3
	elif any & Controls.UP: d = -3
	if d != 0:
		index = posmod(index + d, n)
		Sfx.play("ui_move")
	elif no:
		Sfx.play("ui_move")
		open("extras")
	elif yes:
		if _told(index): chosen.emit("story", index)
		else: Sfx.play("ui_move", 0.6)


func _told(i: int) -> bool:
	return Arcade.all_open or Historias.seen(ROSTER[i / 3], Historias.PARTS[i % 3])


## Todas las tramas: una fila por protagonista y tres capítulos por fila.
func _stories() -> void:
	_backdrop()
	Ink.text_center(self, Vector2(640, 60), "HISTORIAS", 46, Ink.PAPER, 16)
	Ink.text_center(self, Vector2(640, 90), "Se descubren jugando el Arcade con cada protagonista", 18, Ink.GOLD, 7, Ink.body())
	for k in ROSTER.size():
		var y := 124.0 + k * 45.5
		draw_rect(Rect2(60, y - 20, 1160, 39), Color("33262b", 0.94) if k % 2 else Color("271c21", 0.94))
		_face(k, Vector2(96, y), true, 0, 1)
		var known := _told(k * 3) or _told(k * 3 + 1) or _told(k * 3 + 2)
		Ink.text(self, Vector2(134, y + 7), "? ? ?" if shut(k) else Prensa.NAME.get(ROSTER[k], "El Proyeccionista"), 20, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
		Ink.text(self, Vector2(400, y + 7), Historias.TALES[ROSTER[k]].title if known else "· · ·", 20, Color("f0cf9a"), HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
		for i in 3:
			var on := index == k * 3 + i
			var open_ := _told(k * 3 + i)
			var r := Rect2(842 + i * 124, y - 16, 114, 31)
			draw_rect(r.grow(3), Ink.GOLD if on and clock % 30 < 22 else Ink.INK)
			draw_rect(r, Ink.BLOOD if on else (Color("6b4a2c") if open_ else Color("3a2c30")))
			Ink.text_center(self, r.get_center() + Vector2(0, 7), ["I", "II", "III"][i] if open_ else "?", 19, Ink.PAPER if open_ else Color("8a7a7e"), 0)
	Ink.text_center(self, Vector2(640, 690), "Direcciones para elegir capítulo  ·  Golpe ligero para verlo  ·  Esc para volver", 20, Ink.PAPER, 0, Ink.body())


## Página 0: las medallas. Página 1: las cifras y los récords de cada luchador.
func _trophies() -> void:
	_backdrop()
	Ink.text_center(self, Vector2(640, 64), "SALA DE TROFEOS" if page == 0 else "CIFRAS Y RÉCORDS", 44, Ink.PAPER, 16)
	if page == 0:
		Ink.text_center(self, Vector2(640, 94), "%d de %d" % [Trofeos.count(), Trofeos.LIST.size()], 20, Ink.GOLD, 7, Ink.body())
		for i in Trofeos.LIST.size():
			var t: Array = Trofeos.LIST[i]
			var won := Trofeos.has(t[0])
			var r := Rect2(26 + (i % 6) * 206, 108 + (i / 6) * 139, 198, 130)
			draw_rect(r.grow(4), Ink.INK)
			draw_rect(r, Color("5a2a34") if won else Color("2b2226"))
			draw_rect(r.grow(-5), Ink.GOLD if won else Color("4a3b3f"), false, 2.0)
			var o := r.position + Vector2(99, 34)
			if won:
				# Copa con su estrella
				Ink.shape(self, PackedVector2Array([o + Vector2(-19, -20), o + Vector2(19, -20), o + Vector2(14, 5), o + Vector2(4, 11), o + Vector2(4, 17), o + Vector2(13, 22), o + Vector2(-13, 22), o + Vector2(-4, 17), o + Vector2(-4, 11), o + Vector2(-14, 5)]), Color("f0c24a"), 4.5)
				for s: float in [-1.0, 1.0]: draw_arc(o + Vector2(20 * s, -9), 7.0, 0, TAU, 14, Color("f0c24a"), 3.5)
				draw_colored_polygon(Ink.star(o + Vector2(0, -7), 3.5, 8.5, 5, -PI / 2), Color("a8641c"))
			else: Ink.text_center(self, o + Vector2(0, 14), "?", 38, Color("6a585c"), 0)
			_fit(r.position + Vector2(99, 78), t[1], 18, 184.0, Ink.PAPER if won else Color("a8969a"), Ink.display())
			var f := Ink.body()
			draw_multiline_string(f, r.position + Vector2(8, 94), t[2], HORIZONTAL_ALIGNMENT_CENTER, 182, 13, 3, Color("f0cf9a") if won else Color("8a7a7e"))
	else:
		var hours := Trofeos.number("segundos") / 60
		Ink.text_center(self, Vector2(640, 98), "%d combates  ·  %d victorias contra la CPU  ·  %d min peleando  ·  %d premios gordos" % [Trofeos.number("combates"), Trofeos.number("victorias"), hours, Trofeos.number("gordos")], 20, Ink.GOLD, 7, Ink.body())
		var heads := [["LUCHADOR", 150.0], ["VICTORIAS", 450.0], ["MEJOR ARCADE", 602.0], ["CONTINUACIONES", 780.0], ["TORRE", 990.0], ["RETOS", 1130.0]]
		for h: Array in heads: Ink.text(self, Vector2(h[1], 136), h[0], 17, Color("ecc05a"), HORIZONTAL_ALIGNMENT_LEFT, -1, 5)
		for k in ROSTER.size():
			var y := 168.0 + k * 41.0
			draw_rect(Rect2(70, y - 24, 1140, 36), Color("33262b", 0.92) if k % 2 else Color("271c21", 0.92))
			_face(k, Vector2(110, y - 6), true, 0, 1)
			var best: Array = Prefs.read("arcade_mejor", ROSTER[k], [])
			Ink.text(self, Vector2(150, y), "? ? ?" if shut(k) else Prensa.NAME.get(ROSTER[k], "El Proyeccionista"), 21, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
			Ink.text(self, Vector2(990, y), "Piso %d" % Torre.mark(ROSTER[k]) if Torre.mark(ROSTER[k]) > 0 else "—", 21, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
			Ink.text(self, Vector2(450, y), str(Trofeos.number("gana_" + ROSTER[k])), 21, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
			Ink.text(self, Vector2(602, y), "—" if best.is_empty() else Arcade.clock(int(best[1])), 21, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
			Ink.text(self, Vector2(780, y), "—" if best.is_empty() else str(int(best[0])), 21, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
			var done := Trial.count(ROSTER[k])
			for i in 6: draw_colored_polygon(Ink.star(Vector2(1138 + i * 13, y - 7), 2.6, 6.2, 5, -PI / 2), Ink.GOLD if i < done else Color("56464a"))
	Ink.text_center(self, Vector2(640, 690), "Izquierda y derecha: " + ("cifras y récords" if page == 0 else "trofeos") + "  ·  Esc para volver", 20, Ink.PAPER, 0, Ink.body())


func _replays() -> void:
	_backdrop()
	Ink.text_center(self, Vector2(640, 72), "REPETICIONES", 48, Ink.PAPER, 16)
	if tapes.is_empty():
		Ink.text_center(self, Vector2(640, 340), "Aún no hay ninguna", 34, Ink.PAPER, 10)
		Ink.text_center(self, Vector2(640, 380), "Cada combate que termines se guardará aquí solo", 22, Ink.GOLD, 7, Ink.body())
	var first := clampi(index - 4, 0, maxi(0, tapes.size() - 9))
	for n in mini(9, tapes.size()):
		var i := first + n
		var g: Grabacion = tapes[i]
		var y := 138.0 + n * 56.0
		var on := i == index
		var j := sin(clock * 0.12) * 3.0 if on else 0.0
		Ink.shape(self, PackedVector2Array([Vector2(60, y - 25), Vector2(1216 + j, y - 27), Vector2(1210 + j, y + 21), Vector2(54, y + 19)]), Ink.BLOOD if on else Color("2f2429"), 5.0)
		if g.info.get("fav", false): Ink.shape(self, Ink.star(Vector2(88, y - 3), 6.0, 14.0, 5, -PI / 2), Ink.GOLD, 4.0)
		for p in 2:
			var key: String = g.info[["a", "b"][p]]
			var k := ROSTER.find(Arcade.PRIZE if key == Arcade.BOSS else key)
			var o := Vector2(130 + p * 384, y - 3)
			if not shut(k): _face(k, o, true, g.info.tints[p], 1)
			var won: bool = g.info.get("winner", -1) == p
			Ink.text(self, o + Vector2(28, 7), Prensa.NAME.get(key, "El Proyeccionista"), 19, Color("ffd97a") if won else Ink.PAPER.darkened(0.12), HORIZONTAL_ALIGNMENT_LEFT, -1, 5)
		Ink.text(self, Vector2(428, y + 4), "contra", 17, Ink.PAPER.darkened(0.2), HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
		var kind: String = "Torre, piso %d" % g.info.tower.floor if g.info.has("tower") else "Caos" if g.info.chaos else ("Dos jugadores" if g.info.people == 2 else "Contra la CPU")
		Ink.text(self, Vector2(812, y + 4), "%s  ·  %s" % [kind, Arcade.clock(g.ticks)], 17, Color("f0cf9a"), HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
		Ink.text_right(self, Vector2(1194, y + 4), g.info.when if g.playable() else "De otra versión", 17, Ink.PAPER.darkened(0.15), 0, Ink.body())
	Ink.text_center(self, Vector2(640, 690), "Golpe ligero: verla  ·  Golpe medio: marcar como favorita, para que no se borre  ·  Esc: volver", 20, Ink.PAPER, 0, Ink.body())


func _chaos() -> void:
	_backdrop()
	Ink.text_center(self, Vector2(640, 76), "LA RULETA DE FORTUNA", 48, Ink.PAPER, 16)
	Ruleta.wheel(self, Vector2(250, 306), 132.0, clock * 0.006, clock)
	_list(Vector2(250, 548), 36, 23)
	# Todas las reglas, para saber a qué te expones
	var i := 0
	for r: String in Caos.RULES:
		var info: Array = Caos.RULES[r]
		var y := 142.0 + i * 56.0
		Ink.shape(self, PackedVector2Array([Vector2(506, y - 23), Vector2(1238, y - 25), Vector2(1234, y + 22), Vector2(502, y + 24)]), (info[2] as Color).darkened(0.55), 5.0)
		Ruleta.icon(self, Vector2(538, y), r, 0.62)
		Ink.text(self, Vector2(576, y + 7), info[0], 21, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 6)
		Ink.text(self, Vector2(852, y + 6), info[1], 18, Color("f0dfba"), HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
		i += 1
	Ink.text_center(self, Vector2(870, 614), "Una regla por asalto, gana quien llegue a tres. En el decisivo salen dos.", 20, Ink.GOLD, 7, Ink.body())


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
