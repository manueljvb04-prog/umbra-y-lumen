class_name TrialHud
extends Node2D
## Los pasos de un reto dibujados como una tira de fichas: flechas, botones y gestos.

const COLS := {"L": Color("5f9e5a"), "M": Color("d8a23a"), "H": Color("c93a34"), "U": Color("4a74b8"), "A": Color("8a4fc4")}
const DIRS := {"1": Vector2(-1, 1), "2": Vector2(0, 1), "3": Vector2(1, 1), "4": Vector2(-1, 0), "6": Vector2(1, 0), "8": Vector2(0, -1)}

var b: Battle
var clock := 0


func step(t: int) -> void:
	clock = t
	queue_redraw()


func _draw() -> void:
	var t := b.training.trial
	if t == null:
		return
	draw_rect(Rect2(150, 126, 980, 92), Color(Ink.INK, 0.86))
	draw_rect(Rect2(153, 129, 974, 86), Ink.GOLD, false, 1.5)
	var title := "%d/%d   %s" % [t.index + 1, Trials.LIST[t.key].size(), t.spec.name]
	if t.demo_on: title += "   ·   DEMOSTRACIÓN"
	Ink.text(self, Vector2(166, 148), title, 17, Color("ecc05a"), HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
	if Trial.solved(t.key, t.index):
		Ink.shape(self, Ink.star(Vector2(1106, 145), 5.0, 11.0, 5, -PI / 2), Ink.GOLD, 3.5)
	row(self, Vector2(640, 174), t.steps, t.at, clock, 950.0)
	Ink.text_center(self, Vector2(640, 209), t.spec.tip, 16, Ink.PAPER, 0, Ink.body())
	draw_rect(Rect2(392, 672, 496, 38), Color(Ink.INK, 0.8))
	Ink.text_center(self, Vector2(640, 688), "F5 demostración  ·  F3 volver a empezar", 14, Ink.PAPER, 0, Ink.body())
	Ink.text_center(self, Vector2(640, 705), "F4 y F6 reto anterior y siguiente  ·  Esc opciones", 14, Ink.PAPER, 0, Ink.body())


## Convierte un paso en piezas: "236" en flechas, "L" en un botón y el resto en texto.
static func tokens(id: String) -> Array:
	var out: Array = []
	if id.begins_with("~"):
		match id:
			"~salto": return ["SALTO"]
			"~dash": return ["DASH"]
			"~aire": return ["DASH AÉREO"]
		id = id.substr(1)
	if id == "super":
		return ["d2", "d3", "d6", "d2", "d3", "d6", "bH"]
	if id == "throw":
		return ["bA"]
	if id in ["U", "UO", "UD"]:
		return ["bU"]
	if id.begins_with("@"):
		# Golpes del muñeco: con el Único, o lanzado con su especial
		var sent: String = {"@roll": "214L", "@leap": "214M", "@spin": "214H"}.get(id, "")
		if sent == "":
			return ["bU", "+", "b" + id.substr(1)]
		id = sent
	var tail := ""
	if id.ends_with("*"):
		id = id.trim_suffix("*")
		tail = "★"
	var held := id.count("+")
	id = id.trim_suffix("+").trim_suffix("+")
	if id.begins_with("j"):
		out.append("AIRE")
		id = id.substr(1)
	for ch in id:
		if ch in DIRS: out.append("d" + ch)
		elif ch in COLS: out.append("b" + ch)
	if out.size() > 0 and out[-1] in ["d6", "d4", "d3"] and id == "236":
		out.append("bM")
	if held > 0: out.append("CARGA" if held == 1 else "CARGA MÁX.")
	if tail != "": out.append(tail)
	return out


static func _width(tok: String, s: float) -> float:
	if tok.length() == 2 and tok[0] in ["d", "b"]:
		return (18.0 if tok[0] == "d" else 25.0) * s
	if tok == "★": return 18.0 * s
	return Ink.body().get_string_size(tok, HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * s)).x + 6.0 * s


## Dibuja la fila centrada en "at". "now" es el paso pendiente (-1: ninguno en marcha).
static func row(c: CanvasItem, at: Vector2, steps: Array, now: int, clock: int, room: float) -> void:
	var s := 1.0
	var widths: Array = []
	var total := 0.0
	for attempt in 2:
		widths.clear()
		total = 0.0
		for id: String in steps:
			var w := 16.0 * s
			for tok: String in tokens(id): w += _width(tok, s)
			widths.append(w)
			total += w + 20.0 * s
		total -= 20.0 * s
		if total <= room: break
		s = room / total
	var x := at.x - total / 2.0
	for i in steps.size():
		var w: float = widths[i]
		var hit := now > i
		var cur := now == i
		var box := Rect2(x, at.y - 16 * s, w, 32 * s)
		c.draw_rect(box.grow(2.5), Ink.INK)
		var bg := Color("4a3b3f")
		if hit: bg = Color("a87a24")
		elif cur: bg = Color("6b3038").lerp(Color("a8404a"), 0.5 + 0.5 * sin(clock * 0.15))
		elif (steps[i] as String).begins_with("~"): bg = Color("33292d")
		c.draw_rect(box, bg)
		if cur: c.draw_rect(box, Ink.GOLD, false, 2.0)
		var tx := x + 8.0 * s
		for tok: String in tokens(steps[i]):
			var tw := _width(tok, s)
			var mid := Vector2(tx + tw / 2.0, at.y)
			if tok.length() == 2 and tok[0] == "d":
				var n: Vector2 = (DIRS[tok[1]] as Vector2).normalized() * s
				var side := n.orthogonal()
				c.draw_line(mid - n * 7, mid + n * 3, Color("f6e2ae"), 3.2 * s)
				c.draw_colored_polygon(PackedVector2Array([mid + n * 9, mid + n + side * 5.5, mid + n - side * 5.5]), Color("f6e2ae"))
			elif tok.length() == 2 and tok[0] == "b":
				Ink.dot(c, mid, 11.5 * s, Ink.INK)
				Ink.dot(c, mid, 9.8 * s, COLS[tok[1]])
				Ink.text_center(c, mid + Vector2(0, 5 * s), tok[1], int(14 * s), Color.WHITE, 0, Ink.body())
			elif tok == "★":
				Ink.shape(c, Ink.star(mid, 3.6 * s, 8.5 * s, 5, -PI / 2), Color("f3a0b8"), 2.5)
			else:
				Ink.text_center(c, mid + Vector2(0, 5.5 * s), tok, int(15 * s), Ink.PAPER, 0, Ink.body())
			tx += tw
		x += w + 20.0 * s
		if i < steps.size() - 1:
			c.draw_colored_polygon(PackedVector2Array([Vector2(x - 14 * s, at.y - 5 * s), Vector2(x - 6 * s, at.y), Vector2(x - 14 * s, at.y + 5 * s)]), Color(Ink.PAPER, 0.7))
