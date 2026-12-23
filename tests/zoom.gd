extends Node2D
## Poses en grande. Uso: tests/zoom.tscn -- <personaje> <archivo> <anim@frame> ...
var a: PackedStringArray
func _ready() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_position(Vector2i(-4000, 200))
	a = OS.get_cmdline_user_args()
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(a[1], 0.92)
	get_tree().quit()
func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color("e6e1d3"))
	var cd := Filomena.astilla() if a[0] == "astilla" else CharacterData.load_by_key(a[0])
	var p := Puppet.new(self, cd, 0)
	var n := a.size() - 2
	var cols := mini(n, 4)
	var rows := ceili(n / 4.0)
	for i in n:
		var id := a[i + 2].get_slice("@", 0)
		var v := FighterView.new()
		v.from_pose = cd.anims.idle.keys[0][1]
		var pose := v.sample(cd.anims[id], float(a[i + 2].get_slice("@", 1)))
		v.free()
		var at := Vector2(1280.0 / cols * (i % cols + 0.45), 720.0 / rows * (i / cols + 1) - 40)
		draw_line(at + Vector2(-150, 0), at + Vector2(150, 0), Color(0, 0, 0, 0.5), 2.0)
		p.draw(pose, p.body_xform(pose, at, 1, 1.9 if rows == 1 else 1.1), 0)
		Ink.text(self, at + Vector2(-100, 26), a[i + 2], 18, Color.BLACK, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
