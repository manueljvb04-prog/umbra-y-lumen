extends Node
## Traduce teclado y mandos a una máscara de bits por jugador y por frame.
## Toda la lógica de combate trabaja solo con esa máscara, así que un humano,
## la CPU o una repetición son intercambiables.

const L := 1
const M := 2
const H := 4
const S := 8
const DASH := 16
const THROW := 32
const CANCEL := 64
const UP := 256
const DOWN := 512
const LEFT := 1024
const RIGHT := 2048

## Edita estas tablas para cambiar los controles (teclas físicas, posición QWERTY).
const KEYS := [
	{
		UP: [KEY_W, KEY_SPACE], DOWN: [KEY_S], LEFT: [KEY_A], RIGHT: [KEY_D],
		L: [KEY_J], M: [KEY_K], H: [KEY_L], S: [KEY_I],
		DASH: [KEY_O], THROW: [KEY_U], CANCEL: [KEY_P],
	},
	{
		UP: [KEY_UP], DOWN: [KEY_DOWN], LEFT: [KEY_LEFT], RIGHT: [KEY_RIGHT],
		L: [KEY_KP_1], M: [KEY_KP_2], H: [KEY_KP_3], S: [KEY_KP_5],
		DASH: [KEY_KP_6], THROW: [KEY_KP_4], CANCEL: [KEY_KP_0],
	},
]

const PAD := {
	UP: [JOY_BUTTON_DPAD_UP], DOWN: [JOY_BUTTON_DPAD_DOWN],
	LEFT: [JOY_BUTTON_DPAD_LEFT], RIGHT: [JOY_BUTTON_DPAD_RIGHT],
	L: [JOY_BUTTON_X], M: [JOY_BUTTON_Y], H: [JOY_BUTTON_B], S: [JOY_BUTTON_A],
	DASH: [JOY_BUTTON_RIGHT_SHOULDER], THROW: [JOY_BUTTON_LEFT_SHOULDER],
}
const STICK := 0.45


func read(player: int) -> int:
	var bits := 0
	var keys: Dictionary = KEYS[player]
	for b: int in keys:
		for k: Key in keys[b]:
			if Input.is_physical_key_pressed(k):
				bits |= b
	var pads := Input.get_connected_joypads()
	if player < pads.size():
		var dev: int = pads[player]
		for b: int in PAD:
			for j: JoyButton in PAD[b]:
				if Input.is_joy_button_pressed(dev, j):
					bits |= b
		if Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_RIGHT) > 0.5:
			bits |= CANCEL
		var ax := Input.get_joy_axis(dev, JOY_AXIS_LEFT_X)
		var ay := Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y)
		if ax > STICK: bits |= RIGHT
		if ax < -STICK: bits |= LEFT
		if ay > STICK: bits |= DOWN
		if ay < -STICK: bits |= UP
	return clean(bits)


## Direcciones opuestas a la vez se anulan (SOCD neutro).
static func clean(bits: int) -> int:
	if bits & LEFT and bits & RIGHT:
		bits &= ~(LEFT | RIGHT)
	if bits & UP and bits & DOWN:
		bits &= ~DOWN
	return bits
