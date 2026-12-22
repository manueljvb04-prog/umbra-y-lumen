class_name Rollback
extends RefCounted
## Netcode con rollback. Cada PC simula el combate completo y solo se envían botones.
## Si aún no ha llegado la entrada del rival se predice (repite la última); cuando
## llega y era distinta, se vuelve a ese frame y se simula otra vez hasta el presente.
## No sabe nada de sockets: recibe y entrega paquetes de bytes.

const DELAY := 2                 # frames de retraso local: evita la mayoría de rebobinados
const MAX_AHEAD := 9             # como mucho 9 frames (150 ms) por delante de lo confirmado
const KEEP := 24                 # frames de historia que se conservan
const CHECK_EVERY := 60
const MAX_SEND := 48
const HEADER := 30              # bytes fijos de cada paquete
## Estos avisos esperan a ser definitivos: un "K.O." falso no se puede desmentir.
const CRITICAL := ["round_start", "round_card", "fight", "round_end", "match_end"]

var game: Match
var side := 0                    # qué luchador es el mío
var frame := 0                   # próximo frame a simular
var mine := PackedInt32Array()
var theirs := PackedInt32Array() # entradas confirmadas del rival, sin huecos
var guessed := PackedInt32Array()
var acked := 0                   # cuántas entradas mías tiene ya el rival
var bad := -1                    # primer frame mal predicho
var states := {}
var fired := {}                  # frame -> {clave: veces}
var held := {}                   # frame -> avisos críticos
var out: Array[Dictionary] = []

var remote_frame := 0
var remote_adv := 0
var remote_stamp := 0            # marca de tiempo del rival, para devolvérsela
var ping := 0.0
var drift := 0.0
var last_skip := 0
var last_rollback := 0
var stalled := 0

var next_check := CHECK_EVERY
var my_check := [0, 0]           # [frame, huella]
var my_checks := {}
var their_checks := {}
var desynced := false


func _init(m: Match, my_side: int) -> void:
	game = m
	side = my_side
	for i in DELAY:
		mine.append(0)
		theirs.append(0)
	out.append_array(game.take_events())


## Frames cuyas dos entradas son definitivas.
func confirmed() -> int:
	return mini(theirs.size(), frame)


## Avanza un frame si puede. "bits" es lo que pulsa el jugador local ahora mismo.
func tick(bits: int, now_ms: int) -> bool:
	last_rollback = 0
	if bad >= 0:
		_rewind()
	_verify()
	_flush()
	var local_adv := _advantage()
	drift = lerpf(drift, (local_adv - remote_adv) / 2.0, 0.1)
	if frame - theirs.size() >= MAX_AHEAD:
		stalled += 1
		return false
	stalled = 0
	# Si voy por delante del rival cedo un frame de vez en cuando, para que ninguno
	# de los dos cargue con todos los rebobinados.
	if drift > 0.8 and frame - last_skip > 12:
		last_skip = frame
		return false
	if mine.size() <= frame + DELAY:
		mine.append(bits)
	_simulate(frame)
	frame += 1
	_flush()
	return true


func _advantage() -> float:
	return frame - (remote_frame + ping * 0.5 * 0.06)


func _input_of(f: int) -> int:
	return theirs[f] if f < theirs.size() else theirs[-1]


func _simulate(f: int) -> void:
	states[f] = StateIO.save(game)
	states.erase(f - KEEP)
	fired.erase(f - KEEP)
	var other := _input_of(f)
	if guessed.size() <= f:
		guessed.append(other)
	else:
		guessed[f] = other
	if side == 0:
		game.tick(mine[f], other)
	else:
		game.tick(other, mine[f])
	_collect(f)


func _rewind() -> void:
	var from := bad
	bad = -1
	last_rollback = frame - from
	StateIO.restore(game, states[from])
	for f in range(from, frame):
		_simulate(f)


## Entrega cada aviso una sola vez aunque su frame se simule varias veces.
func _collect(f: int) -> void:
	var seen := {}
	var before: Dictionary = fired.get(f, {})
	var crit: Array = []
	for e in game.take_events():
		if e.type in CRITICAL:
			crit.append(e)
			continue
		var k := "%s%s%s" % [e.type, e.get("fighter", ""), e.get("id", "")]
		seen[k] = seen.get(k, 0) + 1
		if seen[k] > before.get(k, 0):
			out.append(e)
	for k: String in seen:
		before[k] = maxi(before.get(k, 0), seen[k])
	fired[f] = before
	if crit.is_empty():
		held.erase(f)
	else:
		held[f] = crit


func _flush() -> void:
	if held.is_empty() or bad >= 0:
		return
	var keys := held.keys()
	keys.sort()
	for f: int in keys:
		if f < confirmed():
			out.append_array(held[f])
			held.erase(f)


func take_out() -> Array[Dictionary]:
	var o := out
	out = []
	return o


# --- Comprobación de sincronía ----------------------------------------------

func _verify() -> void:
	while next_check < frame and next_check <= theirs.size():
		if states.has(next_check):
			my_check = [next_check, StateIO.checksum(states[next_check])]
			my_checks[next_check] = my_check[1]
			_compare(next_check)
		next_check += CHECK_EVERY


func _compare(f: int) -> void:
	if my_checks.has(f) and their_checks.has(f):
		if my_checks[f] != their_checks[f]:
			desynced = true
		my_checks.erase(f)
		their_checks.erase(f)


# --- Paquetes ----------------------------------------------------------------

func packet(now_ms: int) -> PackedByteArray:
	var b := StreamPeerBuffer.new()
	b.put_u32(frame)
	b.put_u32(theirs.size())
	b.put_8(clampi(roundi(_advantage()), -100, 100))
	b.put_u32(now_ms & 0xFFFFFFFF)
	b.put_u32(remote_stamp)
	b.put_u32(my_check[0])
	b.put_u32(my_check[1])
	# Se repite todo lo no confirmado: un paquete perdido no importa.
	var n := clampi(mine.size() - acked, 0, MAX_SEND)
	b.put_u32(acked)
	b.put_u8(n)
	for i in n:
		b.put_u16(mine[acked + i])
	return b.data_array


func receive(data: PackedByteArray, now_ms: int) -> void:
	if data.size() < HEADER:
		return
	var b := StreamPeerBuffer.new()
	b.data_array = data
	var rf := b.get_u32()
	var ack := b.get_u32()
	var adv := b.get_8()
	var stamp := b.get_u32()
	var echo := b.get_u32()
	var cf := b.get_u32()
	var ch := b.get_u32()
	var start := b.get_u32()
	var n := b.get_u8()
	if data.size() != HEADER + n * 2 or ack > mine.size() or start > theirs.size():
		return
	acked = maxi(acked, ack)
	if rf >= remote_frame:
		remote_frame = rf
		remote_adv = adv
		remote_stamp = stamp
		if echo > 0:
			var rtt := float((now_ms & 0xFFFFFFFF) - echo)
			if rtt >= 0.0 and rtt < 5000.0:
				ping = rtt if ping == 0.0 else lerpf(ping, rtt, 0.1)
	for i in n:
		var f := start + i
		var v := b.get_u16()
		if f != theirs.size():
			continue
		theirs.append(v)
		if f < frame and guessed[f] != v and bad < 0:
			bad = f
	if cf > 0 and cf % CHECK_EVERY == 0 and cf + 600 > frame and not their_checks.has(cf):
		their_checks[cf] = ch
		_compare(cf)
		for k: int in their_checks.keys():
			if k + 1200 < frame:
				their_checks.erase(k)
