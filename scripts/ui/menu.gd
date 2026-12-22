class_name Menu
extends Control
## Portada, selección de personaje, pausa y ayuda. Main decide qué pantalla toca.

signal chosen(what: String, value: Variant)

const ROSTER := ["aurelio", "morvane"]
const LEVELS := ["FÁCIL", "NORMAL", "DIFÍCIL"]

var screen := "title"
var back_screen := "title"
var index := 0
var level := 1
var clock := 0
var picks := [0, 1]
var locked := [false, false]
var two_players := false
var list_who := 0
var chars: Array[CharacterData] = []
var winner_name := ""
var online := false              # selección compartida con el otro PC
var side := 0                    # qué jugador soy en online
var net_text := ""
var net_good := true
var net_address := ""
var net_locals: Array[String] = []
var typed := ""
var waiting := false             # ya he votado revancha
var rival_waiting := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k: String in ROSTER:
		chars.append(CharacterData.load_by_key(k))


func open(s: String) -> void:
	if s in ["moves", "controls"]:
		back_screen = screen
	screen = s
	index = 0
	if s == "select":
		locked = [false, false]
	visible = true
	queue_redraw()


func items() -> Array:
	match screen:
		"title": return ["1 JUGADOR", "2 JUGADORES", "ENTRENAMIENTO", "JUGAR ONLINE", "DIFICULTAD: " + LEVELS[level], "CONTROLES", "SALIR"]
		"online": return ["CREAR PARTIDA POR INTERNET", "CREAR PARTIDA EN RED LOCAL O VPN", "UNIRSE A UNA PARTIDA", "VOLVER"]
		"net_pause": return ["CONTINUAR", "MOVIMIENTOS", "CONTROLES", "ABANDONAR"]
		"notice": return ["VOLVER"]
		"pause": return ["CONTINUAR", "MOVIMIENTOS", "CONTROLES", "REINICIAR", "MENÚ PRINCIPAL"]
		"result": return ["REVANCHA", "CAMBIAR PERSONAJE", "MENÚ PRINCIPAL"]
	return []


## edges: botones recién pulsados de cada jugador.
func input(e1: int, e2: int, enter: bool, esc: bool) -> void:
	var any := e1 | e2
	var yes := enter or bool(any & (Controls.L | Controls.S))
	var no := esc or bool(any & Controls.H)
	if screen == "select":
		_select_input(e1, e2, enter, no)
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
			list_who = 1 - list_who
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
	if screen == "title" and index == 4 and (turn != 0 or yes):
		level = posmod(level + (turn if turn != 0 else 1), 3)
		Sfx.play("ui_move")
		return
	if no and screen == "online":
		open("title")
		return
	if no and screen == "net_pause":
		chosen.emit("resume", null)
		return
	if no and screen == "pause":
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
				3: open("online")
				5: open("controls")
				6: chosen.emit("quit", null)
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
				2: open("controls")
				3: chosen.emit("net_leave", null)
		"notice": chosen.emit("title", null)
		"pause":
			match index:
				0: chosen.emit("resume", null)
				1: open("moves")
				2: open("controls")
				3: chosen.emit("restart", null)
				4: chosen.emit("title", null)
		"result":
			if online:
				if index == 0:
					waiting = true
				chosen.emit(["net_rematch", "net_select", "net_leave"][index], null)
			else:
				chosen.emit(["restart", "select", "title"][index], null)


## Escritura de la dirección: números, punto, dos puntos y pegar.
func _input(e: InputEvent) -> void:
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
		if e & (Controls.LEFT | Controls.RIGHT):
			picks[side] = 1 - picks[side]
			Sfx.play("ui_move")
			chosen.emit("net_pick", null)
		if enter or e & (Controls.L | Controls.S):
			locked[side] = true
			Sfx.play("ui_ok")
			chosen.emit("net_pick", null)


func _select_input(e1: int, e2: int, enter: bool, no: bool) -> void:
	if online:
		_net_select_input(e1, enter, no)
		return
	# Con un solo jugador, P1 elige primero el suyo y luego el rival.
	var turns := [[0, e1], [1, e2]] if two_players else [[1 if locked[0] else 0, e1 | e2]]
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
		if t[1] & (Controls.LEFT | Controls.RIGHT):
			picks[p] = 1 - picks[p]
			Sfx.play("ui_move")
		if t[1] & (Controls.L | Controls.S) or (enter and p == (1 if locked[0] else 0)):
			locked[p] = true
			Sfx.play("ui_ok")
			break
	if locked[0] and locked[1]:
		chosen.emit("fight", [ROSTER[picks[0]], ROSTER[picks[1]]])


func _process(_d: float) -> void:
	if visible:
		clock += 1
		queue_redraw()


func _draw() -> void:
	match screen:
		"title": _title()
		"select": _select()
		"pause": _panel_list("PAUSA", 430)
		"result":
			_panel_list(winner_name, 760)
			if online and (waiting or rival_waiting):
				Ink.text_center(self, Vector2(640, 560), "Esperando a tu rival…" if waiting else "Tu rival quiere la revancha", 24, Ink.GOLD, 8, Ink.body())
		"moves": _moves()
		"controls": _controls()
		"online": _online()
		"hosting": _hosting()
		"joining": _joining()
		"net_pause": _panel_list("PARTIDA ONLINE", 520)
		"notice": _notice()


func _fighter(k: int, at: Vector2, facing: int, size_: float, anim: String, palette := 0, t := -1) -> void:
	var cd := chars[k]
	var p := Puppet.new(self, cd, palette)
	var keys: Array = cd.anims[anim].keys
	var pose: Dictionary = keys[0][1]
	if anim == "idle":
		var tt := fposmod(float(clock) / 1.0, 44.0)
		tt = floorf(tt / 3.0) * 3.0
		pose = FighterView.mix(keys[0][1], keys[1][1], 0.5 - 0.5 * cos(tt / 44.0 * TAU))
	var x := p.body_xform(pose, at, facing, size_)
	# Capa sencilla para las poses de menú
	draw_set_transform_matrix(x)
	var sh := p.shoulder(pose)
	var w := sin(clock * 0.05) * 7.0
	var dark := cd.key == "morvane"
	var hem: Array = [Vector2(-62 + w, 104), Vector2(-46 + w, 116), Vector2(-28 + w, 106), Vector2(-10 + w, 116), Vector2(8, 104)]
	if dark:
		hem = [Vector2(-84 + w, 96), Vector2(-70 + w, 128), Vector2(-54 + w, 104), Vector2(-38 + w, 136), Vector2(-20 + w, 106), Vector2(-4 + w, 128), Vector2(12, 100)]
	var pts := PackedVector2Array([sh + Vector2(-20, 0), sh + Vector2(-46 + w * 0.5, 54)])
	for h: Vector2 in hem: pts.append(sh + h)
	pts.append(sh + Vector2(18, 0))
	Ink.shape(self, pts, p.pal.cape, 5.0)
	p.draw(pose, x, clock)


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
	_list(Vector2(640, 354), 42, 28)
	Ink.text_center(self, Vector2(640, 690), "WASD para moverse  ·  J o Intro para aceptar  ·  Esc para volver", 18, Ink.PAPER.darkened(0.2), 0, Ink.body())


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


func _select() -> void:
	_backdrop()
	Ink.text_center(self, Vector2(640, 76), "ELIGE TU ESPADA", 54, Ink.PAPER, 16)
	for k in 2:
		var r := Rect2(150 + k * 510, 116, 470, 490)
		var picked := [picks[0] == k, picks[1] == k and (two_players or locked[0])]
		draw_rect(r.grow(9), Ink.INK)
		draw_rect(r, Color("4a3522") if k == 0 else Color("33203f"))
		draw_rect(r.grow(-7), Ink.GOLD, false, 3.0)
		_fighter(k, Vector2(r.get_center().x + (-14 if k == 0 else 22), 512), 1 if k == 0 else -1, 1.45, "idle")
		draw_rect(Rect2(r.position.x + 7, 518, r.size.x - 14, 81), Color(Ink.INK, 0.88))
		Ink.text_center(self, Vector2(r.get_center().x, 556), chars[k].display_name, 34, Ink.PAPER, 0)
		Ink.text_center(self, Vector2(r.get_center().x, 586), chars[k].epithet, 20, Ink.GOLD, 0, Ink.body())
		for p in 2:
			if not picked[p]:
				continue
			var col := Color("d8b04c") if p == 0 else Color("b0503f")
			if not locked[p] and clock % 40 < 8:
				col = col.lightened(0.4)
			draw_rect(r.grow(4 + p * 9), col, false, 7.0)
			var tag: String = "J1" if p == 0 else ("J2" if two_players else "RIVAL")
			if online: tag = "TÚ" if p == side else "RIVAL"
			var at := Vector2(r.position.x + 54 if p == 0 else r.end.x - 60, 150)
			Ink.shape(self, Ink.star(at, 38, 47, 12, clock * 0.01), col, 5.0)
			Ink.text_center(self, at + Vector2(0, 8 if tag != "RIVAL" else 6), tag, 26 if tag != "RIVAL" else 17, Ink.PAPER, 7)
			if locked[p]:
				Ink.text_center(self, at + Vector2(0, 62), "¡LISTO!", 20, Ink.PAPER, 8)
	var hint := "Cada jugador elige con sus direcciones y su botón ligero" if two_players else ("Elige a tu rival" if locked[0] else "Elige a tu luchador")
	if online:
		hint = "Esperando a que elija tu rival" if locked[side] else "Elige a tu luchador  ·  Esc para salir"
	Ink.text_center(self, Vector2(640, 690), hint, 22, Ink.PAPER, 0, Ink.body())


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
	Ink.text_center(self, Vector2(640, r.position.y + 74), title, 48, Ink.PAPER, 0)
	_list(Vector2(640, r.position.y + 138), 52, 29)


func _moves() -> void:
	_panel(Rect2(110, 56, 1060, 610))
	var cd := chars[list_who]
	Ink.text_center(self, Vector2(640, 122), "‹  " + cd.display_name + "  ›", 44, Ink.PAPER, 0)
	Ink.text_center(self, Vector2(640, 152), cd.epithet, 20, Ink.GOLD, 0, Ink.body())
	var y := 200.0
	for m: Array in cd.command_list:
		Ink.text(self, Vector2(160, y), m[0], 21, Color("ecc05a") if list_who == 0 else Color("b48be0"), HORIZONTAL_ALIGNMENT_LEFT, -1, 0)
		Ink.text(self, Vector2(480, y), m[1], 19, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
		Ink.text(self, Vector2(480, y + 22), m[2], 16, Ink.PAPER.darkened(0.28), HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
		y += 53.0
	Ink.text_center(self, Vector2(640, 644), "236 = abajo, abajo-delante, delante  ·  Izquierda/derecha cambia de personaje", 17, Ink.PAPER.darkened(0.2), 0, Ink.body())


func _controls() -> void:
	_panel(Rect2(110, 46, 1060, 630))
	Ink.text_center(self, Vector2(640, 108), "CONTROLES", 46, Ink.PAPER, 0)
	var rows := [
		["", "JUGADOR 1", "JUGADOR 2", "MANDO"],
		["Moverse / saltar", "W A S D (o espacio)", "Flechas", "Cruceta / stick"],
		["Ligero · Medio · Fuerte", "J · K · L", "Num 1 · 2 · 3", "X · Y · B"],
		["Especial directo", "I", "Num 5", "A"],
		["Dash / dash aéreo", "O  (o doble toque)", "Num 6", "RB"],
		["Agarre", "U  (o J+K)", "Num 4", "LB"],
		["Corte de Tinta (50)", "P  (o K+L)", "Num 0", "RT"],
	]
	var y := 158.0
	for r: Array in rows:
		var head: bool = r[0] == ""
		for k in 4:
			Ink.text(self, Vector2([150, 440, 720, 940][k], y), r[k], 20, Ink.GOLD if head or k == 0 else Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.display() if head else Ink.body())
		y += 38.0
	y += 6
	for s: String in [
		"Especial directo: solo = proyectil · delante = antiaéreo · atrás = avance · abajo = super (pega un 20 % menos).",
		"Bloquea manteniendo atrás; agachado contra golpes bajos, de pie contra golpes altos y aéreos.",
		"Encadena Ligero > Medio > Fuerte > Especial > Super. En el aire: un doble salto y un dash.",
		"El Corte de Tinta cancela cualquier ataque que haya conectado y te deja libre para seguir.",
		"Tras ser lanzado, pulsa cualquier botón para recuperarte en el aire."]:
		Ink.text(self, Vector2(150, y), s, 18, Ink.PAPER.darkened(0.1), HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
		y += 34.0
	Ink.text_center(self, Vector2(640, 652), "J, Intro o Esc para volver", 17, Ink.GOLD, 0, Ink.body())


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
