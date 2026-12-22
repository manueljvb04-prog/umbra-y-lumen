extends Node
## Sonido: reparte voces entre reproductores y mantiene la música en bucle.
## Los .wav salen de tools/make_audio.py; sustitúyelos por los tuyos con el mismo nombre.

const VOICES := 14
var players: Array[AudioStreamPlayer] = []
var bgm := AudioStreamPlayer.new()
var cache := {}
var next := 0
var song := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	add_child(bgm)
	bgm.volume_db = -13.0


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


func music(n: String) -> void:
	if song == n:
		return
	song = n
	var s := _get_stream("music_" + n) as AudioStreamWAV
	if s == null:
		return
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(s.get_length() * s.mix_rate)
	bgm.stream = s
	bgm.play()
