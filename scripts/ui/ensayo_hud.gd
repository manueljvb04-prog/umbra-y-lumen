class_name EnsayoHud
extends Node2D
## La pizarra del tutorial: lección, qué tecla pulsar y casillas que se van tachando.

var b: Battle
var clock := 0


func step(t: int) -> void:
	clock = t
	queue_redraw()


func _draw() -> void:
	var e := b.training.ensayo
	var s := e.spec()
	draw_rect(Rect2(150, 124, 980, 102), Color(Ink.INK, 0.9))
	draw_rect(Rect2(154, 128, 972, 94), Ink.GOLD, false, 2.0)
	Ink.text(self, Vector2(172, 149), "EL ENSAYO  ·  LECCIÓN %d DE %d" % [e.index + 1, Ensayo.LESSONS.size()], 17, Color("ecc05a"), HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
	Ink.text_right(self, Vector2(1110, 149), s.name, 18, Ink.PAPER, 0)
	var goal := Ensayo.keys(s.goal)
	var size_ := 25
	while size_ > 15 and Ink.body().get_string_size(goal, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x > 930.0: size_ -= 1
	Ink.text_center(self, Vector2(640, 179), goal, size_, Color("fff3d0"), 0, Ink.body())
	# Tareas
	var tasks: Array = s.tasks
	var texts: Array = tasks.map(func(t: Array) -> String: return Ensayo.keys(t[1]) + ("" if t[2] == 1 or t[2] >= 30 else "  %d/%d" % [int(t[2]) - e.left(t), t[2]]))
	var total := 0.0
	for t: String in texts: total += Ink.body().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 62.0
	var x := (640.0 if not s.has("show") else 545.0) - total / 2.0 + 12.0
	for i in tasks.size():
		var ok_ := e.left(tasks[i]) == 0
		draw_rect(Rect2(x, 194, 19, 19), Ink.INK)
		draw_rect(Rect2(x + 2, 196, 15, 15), Color("6fae5c") if ok_ else Color("4a3b3f"))
		if ok_: draw_polyline(PackedVector2Array([Vector2(x + 4, 204), Vector2(x + 9, 209), Vector2(x + 18, 192)]), Ink.PAPER, 3.5)
		Ink.text(self, Vector2(x + 27, 210), texts[i], 18, Color("a8d898") if ok_ else Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
		x += Ink.body().get_string_size(texts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 62.0
	if s.has("show"):
		TrialHud.row(self, Vector2(1034, 203), [s.show], -1, clock, 164.0)
	if e.warn > 0 and Acceso.blink(clock, 10, 7):
		var up: bool = s.get("foe", "") == "bajo_alto"
		var text := "¡AHORA!" if not up else ("¡ABAJO!" if e.low_next else "¡ARRIBA!")
		var at := (b.game.fighters[1].pos + Vector2(0, -262) - b.cam.position) * b.zoom + Vector2(640, 360)
		Ink.text_center(self, at, text, 38, Color("e0683a") if text != "¡ABAJO!" else Color("6fc3e8"), 13)
	draw_rect(Rect2(402, 678, 476, 30), Color(Ink.INK, 0.8))
	Ink.text_center(self, Vector2(640, 699), "F3 repetir  ·  F4 y F6 lección anterior y siguiente  ·  Esc opciones", 15, Ink.PAPER, 0, Ink.body())
