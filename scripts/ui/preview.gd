class_name Preview
extends SubViewport
## Escenario en miniatura, vivo y con los dos luchadores elegidos delante.
## Solo trabaja mientras la pantalla de escenarios está abierta.

var stage: Stage
var cam := Camera2D.new()
var cast := Cast.new()
var id := ""
var clock := 0
var still := false               # escenas: a pantalla completa y con la cámara quieta


class Cast extends Node2D:
	var paint := Callable()

	func _draw() -> void:
		if paint.is_valid():
			paint.call(self)


func _init() -> void:
	size = Vector2i(960, 540)
	disable_3d = true
	msaa_2d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(cast)
	add_child(cam)
	cam.zoom = Vector2.ONE * 0.86


## Tamaño completo, para las escenas del Arcade.
func widescreen() -> void:
	size = Vector2i(1280, 720)
	still = true
	cam.zoom = Vector2.ONE * 1.12


func show_place(name_: String) -> void:
	if name_ == id:
		return
	id = name_
	if stage:
		stage.queue_free()
	stage = Stage.make(name_)
	add_child(stage)
	move_child(stage, 0)


func step() -> void:
	clock += 1
	# La cámara pasea para que se aprecie la profundidad
	cam.position = Vector2(sin(clock * 0.009) * 240.0, -205.0) if not still else Vector2(sin(clock * 0.004) * 26.0, -196.0)
	stage.step(cam.position)
	cast.queue_redraw()
	render_target_update_mode = SubViewport.UPDATE_ONCE
