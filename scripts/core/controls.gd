extends Node
## Traduce teclado y mandos a una máscara de bits por jugador y por frame.
## Toda la lógica de combate trabaja solo con esa máscara, así que un humano,
## la CPU, el rival online o una repetición son intercambiables.

const L := 1
const M := 2
const H := 4
const U := 8                     # Único: mecánica propia de cada personaje
const DASH := 16
const THROW := 32
const CANCEL := 64
const UP := 256
const DOWN := 512
const LEFT := 1024
const RIGHT := 2048

const ACTIONS := [UP, DOWN, LEFT, RIGHT, L, M, H, U, DASH, THROW, CANCEL]
const ACTION_NAMES := {
	UP: "Saltar", DOWN: "Agacharse", LEFT: "Izquierda", RIGHT: "Derecha",
	L: "Ligero (L)", M: "Medio (M)", H: "Fuerte (H)", U: "Único (U)",
	DASH: "Dash", THROW: "Agarre", CANCEL: "Corte de Tinta",
}

## Botones de la práctica, solo en los mandos (el teclado tiene F4, F5 y F3). Van fuera de la
## máscara de 16 bits: el combate no los ve nunca.
const TAPE := 1 << 20
const LOOP := 1 << 21
const RESET := 1 << 22
const LAB := [TAPE, LOOP, RESET]
const LAB_NAMES := {TAPE: "Práctica: grabar al rival", LOOP: "Práctica: reproducir", RESET: "Práctica: reiniciar"}
const LAB_SPARE := [JOY_BUTTON_BACK, JOY_BUTTON_RIGHT_STICK, 100 + JOY_AXIS_TRIGGER_LEFT, JOY_BUTTON_LEFT_STICK]

const DEFAULT_KEYS := [
	{
		UP: [KEY_W, KEY_SPACE], DOWN: [KEY_S], LEFT: [KEY_A], RIGHT: [KEY_D],
		L: [KEY_J], M: [KEY_K], H: [KEY_L], U: [KEY_I],
		DASH: [KEY_O], THROW: [KEY_U], CANCEL: [KEY_P],
	},
	{
		UP: [KEY_UP], DOWN: [KEY_DOWN], LEFT: [KEY_LEFT], RIGHT: [KEY_RIGHT],
		L: [KEY_KP_1], M: [KEY_KP_2], H: [KEY_KP_3], U: [KEY_KP_5],
		DASH: [KEY_KP_6], THROW: [KEY_KP_4], CANCEL: [KEY_KP_0],
	},
]

## Los gatillos son ejes: se guardan como AXIS + número de eje.
const AXIS := 100
const DEFAULT_PAD := {
	UP: [JOY_BUTTON_DPAD_UP], DOWN: [JOY_BUTTON_DPAD_DOWN],
	LEFT: [JOY_BUTTON_DPAD_LEFT], RIGHT: [JOY_BUTTON_DPAD_RIGHT],
	L: [JOY_BUTTON_X], M: [JOY_BUTTON_Y], H: [JOY_BUTTON_B], U: [JOY_BUTTON_A],
	DASH: [JOY_BUTTON_RIGHT_SHOULDER], THROW: [JOY_BUTTON_LEFT_SHOULDER],
	CANCEL: [AXIS + JOY_AXIS_TRIGGER_RIGHT],
}
const PAD_NAMES := {
	JOY_BUTTON_A: "Cruz / A", JOY_BUTTON_B: "Círculo / B", JOY_BUTTON_X: "Cuadrado / X", JOY_BUTTON_Y: "Triángulo / Y",
	JOY_BUTTON_LEFT_SHOULDER: "L1 / LB", JOY_BUTTON_RIGHT_SHOULDER: "R1 / RB",
	AXIS + JOY_AXIS_TRIGGER_LEFT: "L2 / LT", AXIS + JOY_AXIS_TRIGGER_RIGHT: "R2 / RT",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_BACK: "Select",
	JOY_BUTTON_DPAD_UP: "Cruceta arriba", JOY_BUTTON_DPAD_DOWN: "Cruceta abajo",
	JOY_BUTTON_DPAD_LEFT: "Cruceta izq.", JOY_BUTTON_DPAD_RIGHT: "Cruceta der.",
}
## Teclas que el juego usa para menús: no se pueden asignar.
const RESERVED := [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_F5, KEY_F6, KEY_F7, KEY_F11, KEY_BACKSPACE]
const STICK := 0.45

## Cuatro columnas de asignaciones: teclado J1, teclado J2, mando J1, mando J2.
var binds: Array = []
var fake_pads: Array = []        # solo para las pruebas: mandos que hacer como que están


func _ready() -> void:
	load_binds()


## Lo que se puede asignar en una columna.
static func actions_of(col: int) -> Array:
	return ACTIONS if col < 2 else ACTIONS + LAB


static func name_of(action: int) -> String:
	return ACTION_NAMES.get(action, LAB_NAMES.get(action, ""))


func pads() -> Array:
	return fake_pads if not fake_pads.is_empty() else Array(Input.get_connected_joypads())


## Botones de la práctica que falten: el primero libre, sin pisar lo que el jugador ya usa.
func _fill_lab(col: int, d: Dictionary) -> void:
	for a: int in LAB:
		var saved: Variant = Prefs.read("controles%d" % col, str(a), [])
		if saved is Array and not saved.is_empty(): d[a] = saved.duplicate()
	for a: int in LAB:
		if d.has(a): continue
		for code: int in LAB_SPARE:
			if not d.values().any(func(l: Array) -> bool: return code in l):
				d[a] = [code]
				break
		if not d.has(a): d[a] = [LAB_SPARE[0]]


func load_binds() -> void:
	binds.clear()
	for col in 4:
		var base: Dictionary = DEFAULT_KEYS[col] if col < 2 else DEFAULT_PAD
		var d := {}
		for a: int in ACTIONS:
			var saved: Variant = Prefs.read("controles%d" % col, str(a), base[a])
			d[a] = saved.duplicate() if saved is Array and not saved.is_empty() else base[a].duplicate()
		if col >= 2: _fill_lab(col, d)
		binds.append(d)


func reset_binds(col: int) -> void:
	var base: Dictionary = DEFAULT_KEYS[col] if col < 2 else DEFAULT_PAD
	for a: int in ACTIONS:
		binds[col][a] = base[a].duplicate()
	if col >= 2:
		for i in LAB.size(): binds[col][LAB[i]] = [LAB_SPARE[i]]
	_save(col)


func _save(col: int) -> void:
	for a: int in actions_of(col):
		Prefs.write("controles%d" % col, str(a), binds[col][a])


## Asigna un código. Si ya lo usaba otra acción, se intercambian y ninguna queda vacía.
func rebind(col: int, action: int, code: int) -> void:
	var old: int = binds[col][action][0]
	var others := [0, 1] if col < 2 else [col]
	for c: int in others:
		for a: int in actions_of(c):
			if (c == col and a == action) or not code in binds[c][a]:
				continue
			binds[c][a] = binds[c][a].filter(func(k: int) -> bool: return k != code)
			if binds[c][a].is_empty():
				binds[c][a] = [old]
			if c != col:
				_save(c)
	binds[col][action] = [code]
	_save(col)


func label(col: int, action: int) -> String:
	var out: Array[String] = []
	for code: int in binds[col][action]:
		if col >= 2:
			out.append(PAD_NAMES.get(code, "Botón %d" % code))
		else:
			# Muestra la letra según la distribución de teclado del usuario.
			var k := KEY_NONE if DisplayServer.get_name() == "headless" or (code >= KEY_KP_MULTIPLY and code <= KEY_KP_9) else DisplayServer.keyboard_get_keycode_from_physical(code as Key)
			var n := OS.get_keycode_string(k if k != KEY_NONE else code as Key)
			n = {"Up": "Arriba", "Down": "Abajo", "Left": "Izquierda", "Right": "Derecha", "Space": "Espacio"}.get(n, n)
			out.append(n.replace("Kp ", "Num "))
	return " o ".join(out)


func _pad_down(dev: int, code: int) -> bool:
	if code >= AXIS:
		return Input.get_joy_axis(dev, (code - AXIS) as JoyAxis) > 0.5
	return Input.is_joy_button_pressed(dev, code as JoyButton)


func _stick(dev: int) -> int:
	var bits := 0
	var ax := Input.get_joy_axis(dev, JOY_AXIS_LEFT_X)
	var ay := Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y)
	if ax > STICK: bits |= RIGHT
	if ax < -STICK: bits |= LEFT
	if ay > STICK: bits |= DOWN
	if ay < -STICK: bits |= UP
	return bits


func read(player: int) -> int:
	var bits := 0
	for a: int in ACTIONS:
		for k: int in binds[player][a]:
			if Input.is_physical_key_pressed(k as Key):
				bits |= a
	var pads_ := pads()
	if player < pads_.size():
		var dev: int = pads_[player]
		for a: int in ACTIONS:
			for code: int in binds[2 + player][a]:
				if _pad_down(dev, code):
					bits |= a
		bits |= _stick(dev)
	return clean(bits)


## Botones de la práctica pulsados ahora, en cualquiera de los dos mandos.
func read_lab() -> int:
	var bits := 0
	var pads_ := pads()
	for i in mini(2, pads_.size()):
		for a: int in LAB:
			for code: int in binds[2 + i][a]:
				if _pad_down(pads_[i], code): bits |= a
	return bits


## Cómo se llama el botón de grabar o reproducir para quien está jugando: mando o teclado.
func lab_label(action: int) -> String:
	return label(2, action).get_slice(" /", 0) if not pads().is_empty() else {TAPE: "F4", LOOP: "F5", RESET: "F3"}[action]


## Lectura fija para los menús: funciona aunque se hayan cambiado los controles.
## Cruz/A acepta (L), círculo/B vuelve (H) y cuadrado/X cambia el color (M).
func read_menu(player: int, arrows: bool) -> int:
	var bits := 0
	if arrows:
		for p: Array in [[KEY_UP, UP], [KEY_DOWN, DOWN], [KEY_LEFT, LEFT], [KEY_RIGHT, RIGHT]]:
			if Input.is_physical_key_pressed(p[0]):
				bits |= p[1]
	var pads_ := pads()
	if player < pads_.size():
		var dev: int = pads_[player]
		for p: Array in [[JOY_BUTTON_DPAD_UP, UP], [JOY_BUTTON_DPAD_DOWN, DOWN], [JOY_BUTTON_DPAD_LEFT, LEFT],
				[JOY_BUTTON_DPAD_RIGHT, RIGHT], [JOY_BUTTON_A, L], [JOY_BUTTON_B, H], [JOY_BUTTON_X, M], [JOY_BUTTON_RIGHT_SHOULDER, DASH]]:
			if Input.is_joy_button_pressed(dev, p[0]):
				bits |= p[1]
		bits |= _stick(dev)
	# Del teclado propio valen las direcciones, los tres golpes y el dash (repeticiones).
	for a: int in [UP, DOWN, LEFT, RIGHT, L, M, H, DASH]:
		for k: int in binds[player][a]:
			if Input.is_physical_key_pressed(k as Key):
				bits |= a
	return clean(bits)


## Direcciones opuestas a la vez se anulan (SOCD neutro).
static func clean(bits: int) -> int:
	if bits & LEFT and bits & RIGHT:
		bits &= ~(LEFT | RIGHT)
	if bits & UP and bits & DOWN:
		bits &= ~DOWN
	return bits
