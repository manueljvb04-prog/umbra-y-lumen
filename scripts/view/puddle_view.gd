class_name PuddleView
extends Node2D
## Charcos de Salitre. Van en su propia capa, entre el suelo y los luchadores.

var game: Match
var clock := 0
var grown := [0.0, 0.0]


## Lo llama Battle una vez por frame de combate: en pausa, el agua también se para.
func step() -> void:
	clock += 1
	var any := false
	for i in 2:
		var on := game.fighters[i].puddle_time > 0
		grown[i] = move_toward(grown[i], 1.0 if on else 0.0, 0.12)
		any = any or grown[i] > 0.0
	if any or clock % 30 == 0:
		queue_redraw()


func _draw() -> void:
	for i in 2:
		var f := game.fighters[i]
		if grown[i] <= 0.02:
			continue
		# Parpadea cuando está a punto de secarse
		if f.puddle_time > 0 and f.puddle_time < 90 and Acceso.blink(clock, 10, 4, false):
			continue
		var at := Vector2(f.puddle_x, 7)
		var w: float = (Fighter.PUDDLE_HALF + 8.0) * grown[i]
		var pts: Array = []
		for k in 12:
			var a := TAU * k / 12.0
			var r := 1.0 + 0.07 * sin(clock * 0.08 + k * 2.1)
			pts.append(at + Vector2(cos(a) * w * r, sin(a) * 17.0 * grown[i] * r))
		var water := Color("4fb3b8") if i == 0 or game.fighters[0].data.key != f.data.key else Color("7bbf72")
		Ink.shape(self, Ink.smooth(pts, 4), water, 5.0)
		Ink.disc(self, at + Vector2(0, -2), Vector2(w * 0.72, 10.0 * grown[i]), water.lightened(0.25))
		for k in 2:
			var u := fposmod(clock * 0.012 + k * 0.5, 1.0)
			draw_set_transform(at, 0.0, Vector2(1, 0.16))
			draw_arc(Vector2.ZERO, w * (0.15 + 0.7 * u), 0, TAU, 26, Color(1, 1, 1, 0.75 * (1.0 - u)), 5.0)
			draw_set_transform(Vector2.ZERO)
		draw_line(at + Vector2(-w * 0.55, -5), at + Vector2(-w * 0.25, -8), Color("f2fbf8"), 4.0)
		# Una aleta que da vueltas: algo vive ahí dentro
		if grown[i] >= 1.0:
			var swim := cos(clock * 0.035)
			var dir := -signf(sin(clock * 0.035))
			var fin := at + Vector2(swim * w * 0.6, -3 + 4.0 * sin(clock * 0.035))
			Ink.shape(self, PackedVector2Array([fin + Vector2(-13 * dir, 0), fin + Vector2(-9 * dir, -21), fin + Vector2(12 * dir, 0)]), Color("2f7f8a"), 4.0)
			draw_line(fin + Vector2(-20 * dir, 2), fin + Vector2(16 * dir, 2), Color("f2fbf8"), 3.0)
