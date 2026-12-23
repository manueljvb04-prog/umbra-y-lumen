class_name Online
extends Node
## Conexión directa entre dos PCs (UDP) y sala previa al combate.
## Quien crea la partida es J1. No hay servidor intermedio.

signal status(text: String, good: bool)
signal joined                    # el rival está y las versiones coinciden
signal picked                    # ha cambiado la selección del rival
signal start_match(session: int, a: int, b: int)
signal to_select
signal voted
signal left(reason: String)

enum Msg { HELLO = 1, PICK, START, VOTE, SELECT, BYE, INPUT = 16 }

const PORT := 45123
const PROTOCOL := 4
const TIMEOUT_MS := 7000

var peer: ENetMultiplayerPeer
var hosting := false
var rival := 0                   # id del otro PC (0 = nadie)
var rival_pick := 1
var rival_locked := false
var my_locked := false
var my_pick := 0
var my_vote := false
var rival_vote := false
var session := 0
var roll: Rollback
var bind_ip := "*"
var address := ""                # dirección que hay que pasarle al rival
var began := 0
var gone := false
var heard := 0
var upnp: UPNP
var worker: Thread
var mapped := false
var fake_lag := 0                # pruebas: ms de retraso y pérdida añadidos
var fake_loss := 0.0
var _late: Array = []


func side() -> int:
	return 0 if hosting else 1


func active() -> bool:
	return peer != null


# --- Abrir y cerrar ----------------------------------------------------------

func host(open_router: bool) -> void:
	close("")
	hosting = true
	peer = ENetMultiplayerPeer.new()
	peer.set_bind_ip(bind_ip)
	var err := peer.create_server(PORT, 2)
	if err != OK:
		peer = null
		status.emit("No se pudo abrir el puerto %d. ¿Hay otra partida abierta?" % PORT, false)
		return
	_listen()
	if open_router:
		status.emit("Preparando el router…", true)
		_join_worker()
		worker = Thread.new()
		worker.start(_open_router)
	else:
		address = ""
		status.emit("Esperando al rival", true)


func join(text: String) -> void:
	close("")
	hosting = false
	var ip := text.strip_edges()
	var port := PORT
	if ":" in ip:
		port = ip.get_slice(":", 1).to_int()
		ip = ip.get_slice(":", 0)
	if not ip.is_valid_ip_address() or port < 1 or port > 65535:
		status.emit("Esa dirección no es válida. Ejemplo: 83.45.12.200", false)
		return
	peer = ENetMultiplayerPeer.new()
	if peer.create_client(ip, port) != OK:
		peer = null
		status.emit("No se pudo iniciar la conexión", false)
		return
	_listen()
	status.emit("Conectando con " + ip + "…", true)


func _listen() -> void:
	began = Time.get_ticks_msec()
	peer.peer_connected.connect(_on_peer)
	peer.peer_disconnected.connect(_on_gone)


func close(reason := "") -> void:
	if peer:
		if rival:
			_send(PackedByteArray([Msg.BYE]))
			peer.get_host().flush()
		peer.close()
		peer = null
	rival = 0
	gone = false
	roll = null
	_late.clear()
	reset_votes()
	_close_router()
	if reason != "":
		left.emit(reason)


func reset_votes() -> void:
	my_vote = false
	rival_vote = false
	my_locked = false
	rival_locked = false


func _exit_tree() -> void:
	close("")
	_join_worker()


# --- Router ------------------------------------------------------------------

func _open_router() -> void:
	# En un hilo: buscar el router tarda un par de segundos.
	var u := UPNP.new()
	var text := ""
	var ext := ""
	if u.discover(2000, 2, "InternetGatewayDevice") == UPNP.UPNP_RESULT_SUCCESS \
			and u.get_gateway() and u.get_gateway().is_valid_gateway():
		ext = u.query_external_address()
		var r := u.add_port_mapping(PORT, PORT, "Umbra & Lumen", "UDP", 7200)
		if r != UPNP.UPNP_RESULT_SUCCESS:
			r = u.add_port_mapping(PORT, PORT, "Umbra & Lumen", "UDP", 0)
		if r != UPNP.UPNP_RESULT_SUCCESS:
			text = "El router no deja abrir el puerto solo. Abre el UDP %d a mano o usa una VPN." % PORT
		elif is_private(ext):
			text = "Tu operador comparte tu IP con otros clientes (CG-NAT). Usa una VPN o que cree la partida tu rival."
	else:
		text = "No encuentro un router con UPnP. Abre el UDP %d a mano o usa una VPN." % PORT
	_router_done.call_deferred(u, ext, text)


func _router_done(u: UPNP, ext: String, problem: String) -> void:
	_join_worker()
	upnp = u
	mapped = true
	if peer == null or not hosting:
		_close_router()
		return
	if problem != "":
		status.emit(problem, false)
		return
	address = ext
	status.emit("Esperando al rival", true)


func _join_worker() -> void:
	if worker and worker.is_started():
		worker.wait_to_finish()
	worker = null


func _close_router() -> void:
	if mapped and upnp and upnp.get_gateway():
		upnp.delete_port_mapping(PORT, "UDP")
	mapped = false
	upnp = null


static func is_private(ip: String) -> bool:
	if not ip.is_valid_ip_address() or ":" in ip:
		return true
	var p := ip.split(".")
	var a := p[0].to_int()
	var b := p[1].to_int()
	return a in [0, 10, 127] or (a == 192 and b == 168) or (a == 172 and b >= 16 and b <= 31) \
		or (a == 100 and b >= 64 and b <= 127) or (a == 169 and b == 254)


## Direcciones de este PC: sirven en la misma red o a través de una VPN.
static func local_addresses() -> Array[String]:
	var out: Array[String] = []
	for i in IP.get_local_interfaces():
		for ip: String in i.addresses:
			if ":" in ip or ip.begins_with("127.") or ip.begins_with("169.254."):
				continue
			out.append("%s  (%s)" % [ip, i.friendly])
	return out


# --- Mensajes ----------------------------------------------------------------

## Cambia si cambian los datos o las reglas: dos versiones distintas no pueden jugar.
static func fingerprint() -> int:
	var parts: Array = [PROTOCOL]
	for k: String in Menu.ROSTER:
		var cd := CharacterData.load_by_key(k)
		parts.append_array([cd.hp, cd.walk_f, cd.walk_b, cd.run_speed, cd.jump_vy, cd.jump_vx, cd.gravity, cd.airdash_speed, cd.run_start, cd.back_speed, cd.back_free, cd.slide, cd.meter_gain, cd.throw_damage])
		for id: String in cd.moves:
			var m: Move = cd.moves[id]
			parts.append_array([id, m.startup, m.active, m.recovery, m.cost, m.friction, str(m.motion), str(m.invuln), str(m.armor), str(m.gatling), str(m.projectile), m.landing])
			for h: HitData in m.hits:
				parts.append_array([h.from, h.to, h.damage, h.level, h.guard, h.push, h.launch, h.air_launch, h.untech_bonus, str(h.boxes)])
	for path: String in ["core/fighter", "core/match", "core/projectile", "core/input_buffer", "core/hit_data", "core/move", "core/torre",
			"characters/aurelio", "characters/morvane", "characters/salitre", "characters/voltia", "characters/toki", "characters/osario", "characters/flambe", "characters/kaze", "characters/filomena", "core/doll", "characters/fortuna", "characters/misiva", "characters/proyeccionista", "core/character_data"]:
		path = "res://scripts/%s.gd" % path
		if FileAccess.file_exists(path):
			parts.append(FileAccess.get_file_as_string(path).replace("\r", "").hash())
	return hash(parts) & 0x7FFFFFFF


func _send(data: PackedByteArray, reliable := true) -> void:
	if peer == null or rival == 0:
		return
	peer.set_target_peer(rival)
	peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE if reliable else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE
	peer.put_packet(data)


func _on_peer(id: int) -> void:
	if rival != 0:
		peer.disconnect_peer(id)
		return
	peer.get_peer(id).set_timeout(32, 4000, TIMEOUT_MS)
	var b := StreamPeerBuffer.new()
	b.put_u8(Msg.HELLO)
	b.put_u32(fingerprint())
	peer.set_target_peer(id)
	peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE
	peer.put_packet(b.data_array)


func _on_gone(id: int) -> void:
	# Se cierra después de poll(): hacerlo dentro de su propio aviso no es seguro.
	gone = gone or id == rival


func set_pick(k: int, locked: bool) -> void:
	my_pick = k
	my_locked = locked
	_send(PackedByteArray([Msg.PICK, k, int(locked)]))
	_try_start()


func vote_rematch() -> void:
	my_vote = true
	_send(PackedByteArray([Msg.VOTE]))
	_try_start()


func ask_select() -> void:
	reset_votes()
	_send(PackedByteArray([Msg.SELECT]))
	to_select.emit()


## Solo decide quien creó la partida, así los dos empiezan siempre con lo mismo.
func _try_start() -> void:
	if not hosting or rival == 0:
		return
	if (my_locked and rival_locked) or (my_vote and rival_vote):
		session = (session + 1) % 250
		_send(PackedByteArray([Msg.START, session, my_pick, rival_pick]))
		_begin(session, my_pick, rival_pick)


func _begin(s: int, a: int, b: int) -> void:
	session = s
	roll = null
	reset_votes()
	heard = Time.get_ticks_msec()
	start_match.emit(s, a, b)


func _physics_process(_d: float) -> void:
	poll()


func poll() -> void:
	if peer == null:
		return
	var now := Time.get_ticks_msec()
	peer.poll()
	if gone and peer.get_available_packet_count() == 0:
		rival = 0
		close("Se ha perdido la conexión con el rival")
		return
	while peer and peer.get_available_packet_count() > 0:
		var from := peer.get_packet_peer()
		var data := peer.get_packet()
		if data.is_empty():
			continue
		if data[0] == Msg.INPUT and (fake_lag > 0 or fake_loss > 0.0):
			if randf() >= fake_loss:
				_late.append([now + fake_lag + randi_range(0, fake_lag / 4), from, data])
		else:
			_handle(from, data, now)
	for e: Array in _late.duplicate():
		if e[0] <= now:
			_late.erase(e)
			_handle(e[1], e[2], now)
	if peer == null:
		return
	if not hosting and rival == 0:
		var st := peer.get_connection_status()
		if st == MultiplayerPeer.CONNECTION_DISCONNECTED or now - began > 10000:
			close("No hay respuesta. Comprueba la dirección y que tu rival tenga la partida abierta.")
			return
	if roll:
		_send(PackedByteArray([Msg.INPUT, session]) + roll.packet(now), false)
		if roll.desynced:
			close("Los dos juegos se han desincronizado")
		elif now - heard > TIMEOUT_MS:
			close("El rival ha dejado de responder")


func _handle(from: int, d: PackedByteArray, now: int) -> void:
	if d[0] == Msg.HELLO:
		if rival != 0 or d.size() != 5:
			return
		if d.decode_u32(1) != fingerprint():
			# El rival recibe también nuestro saludo y verá el mismo aviso.
			if hosting:
				status.emit("Ha entrado alguien con otra versión del juego", false)
			else:
				close("Tu rival tiene otra versión del juego. Usad los dos la misma copia.")
			return
		rival = from
		heard = now
		if hosting:
			peer.refuse_new_connections = true
		joined.emit()
		return
	if from != rival:
		return
	heard = now
	match d[0]:
		Msg.PICK:
			if d.size() == 3 and d[1] < Menu.ROSTER.size():
				rival_pick = d[1]
				rival_locked = d[2] == 1
				picked.emit()
				_try_start()
		Msg.START:
			if not hosting and d.size() == 4 and d[2] < Menu.ROSTER.size() and d[3] < Menu.ROSTER.size():
				_begin(d[1], d[2], d[3])
		Msg.VOTE:
			rival_vote = true
			voted.emit()
			_try_start()
		Msg.SELECT:
			reset_votes()
			to_select.emit()
		Msg.BYE:
			rival = 0
			close("Tu rival ha salido de la partida")
		Msg.INPUT:
			if roll and d.size() > 2 and d[1] == session:
				roll.receive(d.slice(2), now)
