class_name Stage
extends Node2D
## Sala de entrenamiento: fondo blanco con cuadrícula y suelo en perspectiva.
## Es estática; se dibuja una sola vez.

const HALF := 1500.0
const WALL_C := Color("f3efe4")
const FLOOR_C := Color("dfd9cb")
const LINE := Color("a59f92")
const BOLD := Color("6e675e")


func _draw() -> void:
	draw_rect(Rect2(-HALF, -1400, HALF * 2, 1400), WALL_C)
	var i := 0
	var x := -HALF
	while x <= HALF:
		var major := roundi(x) % 500 == 0
		draw_line(Vector2(x, -1400), Vector2(x, 0), BOLD if major else LINE, 4.0 if major else 1.6)
		x += 100.0
	for k in 15:
		var y := -100.0 * k
		draw_line(Vector2(-HALF, y), Vector2(HALF, y), BOLD if k % 5 == 0 else LINE, 4.0 if k % 5 == 0 else 1.6)
	# Suelo: líneas que fugan hacia el horizonte
	draw_rect(Rect2(-HALF * 1.4, 0, HALF * 2.8, 400), FLOOR_C)
	x = -HALF
	while x <= HALF:
		var major := roundi(x) % 500 == 0
		draw_line(Vector2(x, 0), Vector2(x * 1.75, 330), BOLD if major else LINE, 4.0 if major else 1.8)
		x += 100.0
	for y: float in [18.0, 42.0, 76.0, 124.0, 190.0, 280.0]:
		draw_line(Vector2(-HALF * 1.4, y), Vector2(HALF * 1.4, y), LINE, 1.6 + y * 0.008)
	draw_line(Vector2(-HALF * 1.4, 0), Vector2(HALF * 1.4, 0), Ink.INK, 6.0)
	# Marca central y límites
	Ink.shape(self, PackedVector2Array([Vector2(-16, 4), Vector2(16, 4), Vector2(0, 24)]), Ink.BLOOD, 4.0)
	draw_line(Vector2(0, -1400), Vector2(0, -3), Color(Ink.BLOOD, 0.55), 4.0)
	for s: float in [-1.0, 1.0]:
		var w := s * Match.WALL
		draw_rect(Rect2(w if s > 0 else w - 700, -1400, 700, 1400), Color(0.13, 0.09, 0.1, 0.22))
		draw_line(Vector2(w, -1400), Vector2(w, 0), Ink.INK, 7.0)
		for k in 14:
			var y := -100.0 * k
			draw_line(Vector2(w, y), Vector2(w + s * 60, y - 60), Color(Ink.INK, 0.55), 5.0)
	# Reglas numeradas, como en las salas de pruebas clásicas
	for k in range(-9, 10):
		Ink.text_center(self, Vector2(k * 100 + 14, -8), str(absi(k)), 13, Color(BOLD, 0.8), 0, Ink.body())
