class_name InputBuffer
extends RefCounted
## Historial de entradas de un jugador: detecta pulsaciones con buffer,
## movimientos (236, 623, 214...) y dobles toques.

const HISTORY := 60
const BUTTON_BUFFER := 6
const DASH_TAP_WINDOW := 13
const SUPER_JUMP_WINDOW := 6

const BUTTONS := [Controls.L, Controls.M, Controls.H, Controls.U,
	Controls.DASH, Controls.THROW, Controls.CANCEL]

var hist: Array[int] = []
var age := {}              # botón -> frames desde la última pulsación sin consumir
var press_bits := {}       # botón -> direcciones que había al pulsarlo
var press_motion := {}     # botón -> [movimiento mirando a izq., a der.]
var up_age := 99
var down_age := 99
var super_up := false        # el último "arriba" vino de tocar abajo: supersalto
var tap_age := [99, 99]    # último toque a la izquierda / derecha
var dash_age := [99, 99]   # doble toque detectado a la izquierda / derecha


func _init() -> void:
	reset()


func reset() -> void:
	hist.clear()
	for b in BUTTONS:
		age[b] = 99
		press_bits[b] = 0
		press_motion[b] = ["", ""]
	up_age = 99
	down_age = 99
	super_up = false
	tap_age = [99, 99]
	dash_age = [99, 99]


## frozen: durante el hitstop las pulsaciones se guardan pero no envejecen.
func push(bits: int, frozen := false) -> void:
	var prev: int = hist[-1] if not hist.is_empty() else 0
	hist.push_back(bits)
	if hist.size() > HISTORY:
		hist.pop_front()
	if not frozen:
		for b in BUTTONS:
			age[b] += 1
		up_age += 1
		for i in 2:
			dash_age[i] += 1
	for i in 2:
		tap_age[i] += 1
	for b in BUTTONS:
		if bits & b and not prev & b:
			# La orden se fija al pulsar: soltar la dirección durante el hitstop no la cambia.
			age[b] = 0
			press_bits[b] = bits
			press_motion[b] = [read_motion(-1), read_motion(1)]
	var up_edge := bool(bits & Controls.UP) and not prev & Controls.UP
	if up_edge:
		up_age = 0
		super_up = down_age <= SUPER_JUMP_WINDOW
	down_age = 0 if bits & Controls.DOWN else down_age + 1
	for i in 2:
		var d: int = Controls.LEFT if i == 0 else Controls.RIGHT
		if not bits & d:
			continue
		var edge := not prev & d
		if edge and tap_age[i] <= DASH_TAP_WINDOW and not bits & Controls.DOWN:
			dash_age[i] = 0
			tap_age[i] = 99
		elif edge or up_edge:
			# Un salto diagonal cuenta como primer toque: permite el 9-5-6 (IAD).
			tap_age[i] = 0


func now() -> int:
	return hist[-1] if not hist.is_empty() else 0


func held(b: int) -> bool:
	return bool(now() & b)


func pressed(b: int, buffer := BUTTON_BUFFER) -> bool:
	return age[b] <= buffer


func consume(b: int) -> void:
	age[b] = 99


func consume_attacks() -> void:
	for b in BUTTONS:
		age[b] = 99


## -1 atrás, 0 neutro, 1 adelante, respecto a hacia dónde mira el personaje.
func rel_x(facing: int) -> int:
	var x := int(held(Controls.RIGHT)) - int(held(Controls.LEFT))
	return x * facing


## Dirección horizontal relativa y agachado en el instante de pulsar el botón.
func pressed_x(b: int, facing: int) -> int:
	var d: int = press_bits[b]
	return (int(bool(d & Controls.RIGHT)) - int(bool(d & Controls.LEFT))) * facing


func pressed_down(b: int) -> bool:
	return bool(press_bits[b] & Controls.DOWN)


func pressed_motion(b: int, facing: int) -> String:
	var m: String = press_motion[b][1 if facing > 0 else 0]
	return m if m != "" else read_motion(facing)


## 1 doble toque adelante, -1 atrás, 0 nada.
func dash_dir(facing: int) -> int:
	if pressed(Controls.DASH):
		return -1 if rel_x(facing) < 0 else 1
	var fwd := 1 if facing > 0 else 0
	if dash_age[fwd] <= 4:
		return 1
	if dash_age[1 - fwd] <= 4:
		return -1
	return 0


func consume_dash() -> void:
	dash_age = [99, 99]
	age[Controls.DASH] = 99


## Notación numérica: 5 neutro, 6 adelante, 2 abajo, 8 arriba...
static func numpad(bits: int, facing: int) -> int:
	var x := int(bool(bits & Controls.RIGHT)) - int(bool(bits & Controls.LEFT))
	var y := int(bool(bits & Controls.UP)) - int(bool(bits & Controls.DOWN))
	return 5 + x * facing + y * 3


func motion(seq: Array, window: int, facing: int) -> bool:
	var i := hist.size() - 1
	var oldest := maxi(0, hist.size() - window)
	var last_ok := hist.size() - 10
	var k := seq.size() - 1
	while i >= oldest and k >= 0:
		if numpad(hist[i], facing) == seq[k]:
			k -= 1
		elif k == seq.size() - 1 and i < last_ok:
			return false
		i -= 1
	return k < 0


## Devuelve "super", "623", "63214", "236", "214" o "".
func read_motion(facing: int) -> String:
	if motion([2, 3, 6, 2, 3, 6], 40, facing):
		return "super"
	var cur := numpad(now(), facing)
	var dp := motion([6, 2, 3], 18, facing)
	if dp and cur in [2, 3]:
		return "623"
	if motion([6, 3, 2, 1, 4], 24, facing):
		return "63214"
	if motion([2, 3, 6], 18, facing):
		return "236"
	if motion([2, 1, 4], 18, facing):
		return "214"
	return "623" if dp else ""
