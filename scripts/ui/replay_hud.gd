class_name ReplayHud
extends Control
## Los mandos de una repetición: barra de tiempo, velocidad y ayuda. Se pueden esconder.

const SPEEDS := [0.25, 0.5, 1.0, 2.0, 4.0]

var b: Battle
var tape: Grabacion
var playing := true
var speed := 2
var clean := false               # sin nada encima, para verla o capturarla a gusto
var ended := false
var _acc := 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Cuántos frames de combate tocan en este frame de pantalla.
func due() -> int:
	queue_redraw()
	if not playing or ended: return 0
	_acc += SPEEDS[speed]
	var n := int(_acc)
	_acc -= n
	return n


func turn_speed(d: int) -> void:
	speed = clampi(speed + d, 0, SPEEDS.size() - 1)
	_acc = 0.0


func _draw() -> void:
	if b == null or clean: return
	var at := b.game.tick_no
	draw_rect(Rect2(0, 626, 1280, 94), Color(Ink.INK, 0.88))
	draw_line(Vector2(0, 626), Vector2(1280, 626), Ink.GOLD, 2.0)
	var x0 := 210.0
	var w := 860.0
	draw_rect(Rect2(x0, 650, w, 10), Color("4a3b3f"))
	draw_rect(Rect2(x0, 650, w * clampf(float(at) / maxi(1, tape.ticks), 0.0, 1.0), 10), Color("d8b04c"))
	for m: int in tape.marks: draw_rect(Rect2(x0 + w * m / maxi(1, tape.ticks) - 1.5, 645, 3, 20), Ink.PAPER)
	Ink.dot(self, Vector2(x0 + w * clampf(float(at) / maxi(1, tape.ticks), 0.0, 1.0), 655), 9.0, Ink.PAPER)
	# Estado
	var c := Vector2(60, 655)
	if ended: draw_rect(Rect2(c - Vector2(10, 10), Vector2(20, 20)), Ink.PAPER)
	elif playing: draw_colored_polygon(PackedVector2Array([c + Vector2(-9, -13), c + Vector2(14, 0), c + Vector2(-9, 13)]), Ink.PAPER)
	else:
		for k: float in [-6.0, 6.0]: draw_rect(Rect2(c + Vector2(k - 3.5, -12), Vector2(7, 24)), Ink.PAPER)
	Ink.text(self, Vector2(88, 662), "x" + str(SPEEDS[speed]).trim_suffix(".0"), 21, Color("ecc05a"), HORIZONTAL_ALIGNMENT_LEFT, -1, 0)
	Ink.text(self, Vector2(1090, 662), "%s / %s" % [Arcade.clock(at), Arcade.clock(tape.ticks)], 19, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
	Ink.text_center(self, Vector2(640, 700), "Ligero: pausa  ·  Izquierda y derecha: 5 segundos  ·  Arriba y abajo: velocidad  ·  Dash: frame a frame  ·  Medio: esconder esto  ·  Esc: salir", 16, Ink.PAPER, 0, Ink.body())
