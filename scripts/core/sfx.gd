extends Node
## Sonido: reparte voces entre reproductores y mantiene la música en bucle.
## Los .wav salen de tools/make_audio.py; sustitúyelos por los tuyos con el mismo nombre.

const VOICES := 14
## Tempo de cada canción: los decorados que bailan lo siguen. Va a la par de tools/make_music.py.
const BPM := {"fight": 196.0, "title": 112.0, "castillo": 152.0, "catedral": 138.0, "muelle": 126.0, "ciudad": 208.0,
	"ladera": 116.0, "cementerio": 188.0, "circo": 168.0, "dojo": 126.0, "teatro": 132.0,
	"lumen": 184.0, "umbra": 168.0, "final": 104.0, "casino": 140.0, "correos": 152.0}
var players: Array[AudioStreamPlayer] = []
var bgm := AudioStreamPlayer.new()
var cache := {}
var next := 0
var song := ""
var levels := {"general": 8, "musica": 8, "efectos": 8}   # de 0 a 10


func _ready() -> void:
	for n: String in ["musica", "efectos"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	for k: String in levels.keys():
		set_level(k, clampi(int(Prefs.read("volumen", k, levels[k])), 0, 10), false)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "efectos"
		add_child(p)
		players.append(p)
	bgm.bus = "musica"
	add_child(bgm)
	bgm.volume_db = -13.0


## 10 es el volumen original; cada paso baja en proporción a lo que oye el oído.
func set_level(k: String, v: int, save := true) -> void:
	levels[k] = clampi(v, 0, 10)
	var bus := 0 if k == "general" else AudioServer.get_bus_index(k)
	AudioServer.set_bus_mute(bus, levels[k] == 0)
	AudioServer.set_bus_volume_db(bus, linear_to_db(pow(maxf(levels[k], 0.5) / 10.0, 1.6)))
	if save:
		Prefs.write("volumen", k, levels[k])


func _get_stream(n: String) -> AudioStream:
	if not cache.has(n):
		var path := "res://assets/audio/%s.wav" % n
		cache[n] = load(path) if ResourceLoader.exists(path) else null
	return cache[n]


func play(n: String, pitch := 1.0, db := 0.0, delay := 0.0) -> void:
	if delay > 0.0:
		get_tree().create_timer(delay).timeout.connect(play.bind(n, pitch, db))
		return
	var s := _get_stream(n)
	if s == null:
		return
	var p := players[next]
	next = (next + 1) % VOICES
	p.stream = s
	p.pitch_scale = pitch
	p.volume_db = db - 4.0
	p.play()


## La canción de cada escenario lleva su nombre; la sala blanca usa la de siempre.
func stage_music(id: String) -> void:
	music({"sala": "fight", "cine": "lumen"}.get(id, id))


func music(n: String) -> void:
	if song == n:
		return
	song = n
	if n == "":
		bgm.stop()
		return
	var s := _get_stream("music_" + n) as AudioStreamWAV
	if s == null:
		return
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(s.get_length() * s.mix_rate)
	bgm.stream = s
	bgm.play()
