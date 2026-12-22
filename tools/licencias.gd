extends SceneTree
## Escribe las licencias de Godot junto al juego empaquetado (obligatorio al repartirlo).

func _init() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string("Este juego usa Godot Engine.\n\n" + Engine.get_license_text())
	for c in Engine.get_copyright_info():
		f.store_string("\n\n- " + c.name)
		for p in c.parts:
			f.store_string("\n  (c) %s\n  Licencia: %s" % ["; ".join(p.copyright), p.license])
	var all := Engine.get_license_info()
	for k: String in all:
		f.store_string("\n\n===== %s =====\n%s" % [k, all[k]])
	quit()
