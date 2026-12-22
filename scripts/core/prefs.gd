class_name Prefs
extends RefCounted
## Preferencias del jugador (volumen y controles), guardadas entre partidas.

const PATH := "user://ajustes.cfg"
static var enabled := true       # las pruebas lo apagan para no tocar los ajustes reales
static var _file: ConfigFile


static func _open() -> ConfigFile:
	if _file == null:
		_file = ConfigFile.new()
		if enabled:
			_file.load(PATH)
	return _file


static func read(section: String, key: String, default: Variant) -> Variant:
	return _open().get_value(section, key, default)


static func write(section: String, key: String, value: Variant) -> void:
	_open().set_value(section, key, value)
	if enabled:
		_file.save(PATH)
