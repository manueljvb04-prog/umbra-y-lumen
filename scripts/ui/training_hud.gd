class_name TrainingHud
extends Node2D
## Información del entrenamiento: barra de frames, datos del golpe y entradas.

const COLORS := {
	Training.Cell.FREE: Color("3a2f33"), Training.Cell.STARTUP: Color("5f9e5a"), Training.Cell.ACTIVE: Color("c93a34"),
	Training.Cell.RECOVERY: Color("4a74b8"), Training.Cell.HIT: Color("d8b04c"), Training.Cell.BLOCK: Color("8a8fa0"),
	Training.Cell.DOWN: Color("8a4fc4"), Training.Cell.MOVE: Color("7b6a5c"),
}
const BUTTONS := [[Controls.L, "L", "5f9e5a"], [Controls.M, "M", "d8a23a"], [Controls.H, "H", "c93a34"], [Controls.U, "U", "4a74b8"],
	[Controls.DASH, "D", "7b6a5c"], [Controls.THROW, "A", "8a4fc4"], [Controls.CANCEL, "C", "2f7f8a"]]
const CELL_W := 12.0

var b: Battle
var clock := 0


func step(t: int) -> void:
	clock = t
	if b.training: b.training.note = maxi(0, b.training.note - 1)
	queue_redraw()


func _draw() -> void:
	var tr := b.training
	if tr == null:
		return
	if tr.opts.meter == 1:
		_meter(tr)
	if tr.opts.inputs == 1:
		_history(tr)
	if tr.trial == null and tr.ensayo == null:
		_status(tr)


func _meter(tr: Training) -> void:
	var w := Training.CELLS * CELL_W
	var x0 := 640.0 - w / 2
	draw_rect(Rect2(x0 - 8, 124, w + 16, 80), Color(Ink.INK, 0.86))
	draw_rect(Rect2(x0 - 5, 127, w + 10, 74), Ink.GOLD, false, 1.5)
	for row in 2:
		var y := 132.0 + row * 20.0
		var run := 0
		for i in Training.CELLS:
			var c: int = tr.cells[i][row] if i < tr.cells.size() else Training.Cell.FREE
			var col: Color = COLORS[c]
			if i >= tr.cells.size():
				col = col.darkened(0.35)
			draw_rect(Rect2(x0 + i * CELL_W, y, CELL_W - 1.5, 17), col)
			# La duración de cada tramo se escribe en su última casilla
			run += 1
			var end: bool = i < tr.cells.size() and (i + 1 >= tr.cells.size() or tr.cells[i + 1][row] != c)
			if end:
				if c != Training.Cell.FREE and run >= 2:
					Ink.text(self, Vector2(x0 + (i + 1) * CELL_W - (9 if run < 10 else 17), y + 14), str(run), 14, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1, 4, Ink.body())
				run = 0
	var g := b.game
	var parts: Array[String] = []
	if tr.last_move != "":
		var m: Move = g.fighters[0].data.moves[tr.last_move]
		parts.append("%s   inicio %d · activo %d · recup. %d" % [tr.last_move, m.startup, m.active, m.recovery])
		parts.append("daño %d" % tr.last_damage)
	if tr.best_hits > 1:
		parts.append("mejor combo %d (%d golpes)" % [tr.best_damage, tr.best_hits])
	var line := "    ".join(parts) if not parts.is_empty() else "Haz un ataque para ver sus datos"
	Ink.text(self, Vector2(x0 + 4, 193), line, 16, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
	var adv := g.advantage
	var col := Color("8fc08a") if adv > 0 else (Color("e0683a") if adv < 0 else Ink.PAPER)
	Ink.text(self, Vector2(x0 + w - 122, 194), "ventaja %+d" % adv, 18, col, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())


func _history(tr: Training) -> void:
	for i in tr.history.size():
		var bits: int = tr.history[i][0]
		var y := 226.0 + i * 29.0
		var fade := 1.0 - i * 0.045
		draw_rect(Rect2(10, y - 13, 116, 26), Color(Ink.INK, 0.72 * fade))
		Ink.text(self, Vector2(15, y + 6), str(tr.history[i][1]), 15, Color(Ink.PAPER, fade), HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
		var d := Vector2(int(bool(bits & Controls.RIGHT)) - int(bool(bits & Controls.LEFT)), int(bool(bits & Controls.DOWN)) - int(bool(bits & Controls.UP)))
		var at := Vector2(49, y)
		if d == Vector2.ZERO:
			Ink.dot(self, at, 3.5, Color(Ink.PAPER, 0.5 * fade))
		else:
			var n := d.normalized()
			var col := Color(Color("ecc05a"), fade)
			draw_line(at - n * 9, at + n * 5, col, 4.0)
			draw_colored_polygon(PackedVector2Array([at + n * 11, at + n * 2 + n.orthogonal() * 7, at + n * 2 - n.orthogonal() * 7]), col)
		var x := 74.0
		for q: Array in BUTTONS:
			if bits & q[0]:
				Ink.dot(self, Vector2(x, y), 11.0, Color(Color(q[2]), fade))
				Ink.text_center(self, Vector2(x, y + 5), q[1], 14, Color(1, 1, 1, fade), 0, Ink.body())
				x += 23.0


func _status(tr: Training) -> void:
	var rec_ := Controls.lab_label(Controls.TAPE)
	var play_ := Controls.lab_label(Controls.LOOP)
	var hint := "Esc opciones · F2 postura · %s reiniciar · %s grabar rival (dirección: otro hueco) · %s reproducir · F6 pausa" % [Controls.lab_label(Controls.RESET), rec_, play_]
	if tr.frozen:
		hint = "EN PAUSA · F7 avanza un frame · F6 continúa"
	draw_rect(Rect2(392, 672, 496, 38), Color(Ink.INK, 0.8))
	var split := hint.find(" · " + rec_ + " grabar") if not tr.frozen else -1
	if split < 0:
		Ink.text_center(self, Vector2(640, 696), hint, 15, Ink.PAPER, 0, Ink.body())
	else:
		Ink.text_center(self, Vector2(640, 688), hint.left(split) + "  (con una dirección: esquina)", 14, Ink.PAPER, 0, Ink.body())
		Ink.text_center(self, Vector2(640, 705), hint.substr(split + 3), 14, Ink.PAPER, 0, Ink.body())
	if tr.note > 0:
		var w := Ink.body().get_string_size(tr.note_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 36.0
		draw_rect(Rect2(640 - w / 2, 626, w, 36), Color(Ink.INK, 0.9))
		Ink.text_center(self, Vector2(640, 650), tr.note_text, 18, Color("ffd97a"), 0, Ink.body())
	_chips(tr)
	if tr.tape_mode == Training.Tape.OFF: return
	var rec := tr.tape_mode == Training.Tape.RECORD
	var top := "RIVAL GRABADO"
	var how := ""
	if rec:
		top = "LISTO PARA GRABAR" if tr.waiting else "GRABANDO %.1f" % (tr.tape.size() / 60.0)
		how = "Empieza con tu primer botón" if tr.waiting else "Manejas al rival · %s: parar" % rec_
	else:
		var n := tr.pool().size()
		how = ["En bucle", "Responde al levantarse", "Responde tras bloquear", "Al levantarse y al bloquear"][tr.opts.when] + (" · %d al azar" % n if n > 1 else "")
	var wide := maxf(200.0, Ink.body().get_string_size(how, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 28.0)
	var at := Vector2(1290 - wide, 274)
	draw_rect(Rect2(at.x - 26, at.y - 22, wide, 64), Color(Ink.INK, 0.86))
	if rec:
		if tr.waiting or Acceso.blink(clock, 40, 26): Ink.dot(self, at, 9.0, Color("e0402f") if not tr.waiting else Color("8a5048"))
	else:
		draw_colored_polygon(PackedVector2Array([at + Vector2(-7, -9), at + Vector2(10, 0), at + Vector2(-7, 9)]), Color("8fc08a"))
	Ink.text(self, at + Vector2(18, 7), top, 16, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
	Ink.text(self, at + Vector2(-12, 32), how, 14, Color("ffd97a"), HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())


## Los cuatro huecos, siempre a la vista: llenos, activados y en cuál se graba.
func _chips(tr: Training) -> void:
	var x := 1264.0 - Training.SLOTS * 30.0
	draw_rect(Rect2(x - 84, 212, Training.SLOTS * 30.0 + 92, 34), Color(Ink.INK, 0.8))
	Ink.text(self, Vector2(x - 76, 234), "Huecos", 15, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
	for i in Training.SLOTS:
		var r := Rect2(x + i * 30, 217, 24, 24)
		var full: bool = not tr.slots[i].is_empty()
		draw_rect(r, Color("5f9e5a") if full and tr.on[i] else (Color("6a5a5e") if full else Color("2e2327")))
		if i == tr.slot: draw_rect(r.grow(1), Color("ff6a55"), false, 3.0)
		Ink.text_center(self, r.get_center() + Vector2(0, 6), str(i + 1), 15, Ink.PAPER if full else Ink.PAPER.darkened(0.45), 0, Ink.body())
