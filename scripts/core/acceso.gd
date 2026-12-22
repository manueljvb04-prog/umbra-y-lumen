class_name Acceso
extends RefCounted
## Opciones de accesibilidad: temblor, destellos, filtro de película y movimiento en menús.
## Todo lo que tiembla o parpadea en el juego pregunta aquí. Si añades un parpadeo nuevo,
## usa blink() o tick() en vez de "clock % 4 < 2".

const OPTIONS := [
	["temblor", "TEMBLOR DE PANTALLA", ["NORMAL", "SUAVE", "NO"], "La cámara y las barras se sacuden con los golpes"],
	["destellos", "DESTELLOS", ["NORMALES", "SUAVES"], "Suaves: sin parpadeos rápidos ni fogonazos blancos"],
	["pelicula", "FILTRO DE PELÍCULA", ["NORMAL", "SIN PARPADEO", "NO"], "El grano, las rayas y el temblor de la cinta"],
	["movimiento", "MOVIMIENTO EN MENÚS", ["NORMAL", "REDUCIDO"], "Los rayos que giran y el periódico que entra dando vueltas"],
]

static var _v := {}


static func level(k: String) -> int:
	if not _v.has(k): _v[k] = int(Prefs.read("acceso", k, 0))
	return _v[k]


static func change(i: int, step: int) -> void:
	var o: Array = OPTIONS[i]
	put(o[0], posmod(level(o[0]) + step, o[2].size()))


static func put(k: String, v: int) -> void:
	_v[k] = v
	Prefs.write("acceso", k, v)


## Todo en su versión más tranquila.
static func calm() -> void:
	put("temblor", 2)
	put("destellos", 1)
	put("pelicula", 1)
	put("movimiento", 1)


static func warned() -> bool:
	return bool(Prefs.read("acceso", "avisado", false))


static func shake() -> float:
	return [1.0, 0.35, 0.0][level("temblor")]


static func soft() -> bool:
	return level("destellos") == 1


static func still() -> bool:
	return level("movimiento") == 1


## Parpadeo: "on" frames encendido de cada "period". En suave se queda fijo.
static func blink(clock: int, period: int, on: int, fixed := true) -> bool:
	return fixed if soft() else clock % period < on


## Para dibujos que cambian cada pocos frames (rayos, chispas): en suave, seis veces más lento.
static func tick(clock: int, n: int) -> int:
	return clock / (n * 6) if soft() else clock / n


static func film(m: ShaderMaterial) -> void:
	var v := level("pelicula")
	m.set_shader_parameter("strength", 0.0 if v == 2 else 1.0)
	m.set_shader_parameter("flicker", 1.0 if v == 0 else 0.0)
