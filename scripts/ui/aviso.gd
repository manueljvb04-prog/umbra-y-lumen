class_name Aviso
extends Control
## El cartelito que sube cuando se gana un trofeo, esté donde esté el jugador.

const LIFE := 230

var id := ""
var age := 0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _physics_process(_d: float) -> void:
	if id == "":
		if Trofeos.fresh.is_empty(): return
		id = Trofeos.fresh.pop_front()
		age = 0
		Sfx.play("jackpot", 1.1, -3.0)
	age += 1
	if age > LIFE: id = ""
	queue_redraw()


func _draw() -> void:
	if id == "": return
	var t := Trofeos.info(id)
	var k := minf(1.0, age / 14.0) * minf(1.0, (LIFE - age) / 14.0)
	var w := maxf(Ink.display().get_string_size("¡TROFEO!  " + t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x, Ink.body().get_string_size(t[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x) / 2.0 + 56.0
	# Abajo a la derecha: ahí no tapa ni el periódico ni los marcadores de vida
	var o := Vector2(1258.0 - w, lerpf(790.0, 640.0, 1.0 - pow(1.0 - k, 3.0)))
	Ink.shape(self, PackedVector2Array([o + Vector2(-w, -36), o + Vector2(w + 6, -39), o + Vector2(w, 37), o + Vector2(-w - 6, 35)]), Color("6b1f2c"), 7.0)
	Ink.shape(self, Ink.star(o + Vector2(-w + 40, 0), 12.0, 27.0, 5, -PI / 2 + sin(age * 0.08) * 0.15), Ink.GOLD, 5.0)
	Ink.text(self, o + Vector2(-w + 80, -4), "¡TROFEO!  " + t[1], 21, Ink.PAPER, HORIZONTAL_ALIGNMENT_LEFT, -1, 7)
	Ink.text(self, o + Vector2(-w + 80, 21), t[2], 18, Color("f0cf9a"), HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
