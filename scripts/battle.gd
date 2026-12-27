class_name Battle
extends Node2D
## Une la simulación (Match) con cámara, vistas, HUD, CPU y sonido.

signal finished(winner: int)


var game := Match.new()
var views: Array[FighterView] = []
var dolls: Array = [null, null]  # DollView de quien lleve muñeco
var fx := Fx.new()
var puddles: PuddleView
var stage: Stage
var entrance: Entrance
var cam := Camera2D.new()
var hud := Hud.new()
var cpus: Array = [null, null]
var mode := "cpu"                # cpu | versus | training | demo | online
var roll: Rollback              # solo en online
var deaf := false               # hay un menú encima: no leer mis botones
var training: Training           # solo en entrenamiento; Main conserva la misma entre combates
var step_once := false
var film: ShaderMaterial
var shake := 0.0
var zoom := 1.15
var drama := 0.0
var paused := false
var over := false
var tints := [0, 0]              # paleta de cada uno
var ruleta: Ruleta               # solo en el Modo Caos
var cast := ["", ""]             # personajes elegidos
var cron: Cronica                # toma nota para el periódico y los trofeos
var tape: Grabacion              # lo que se está grabando
var play: ReplayHud              # solo al ver una repetición
var finale := 0                  # frames del cierre de película; 0 = no hay
var killer := ""                 # con qué se ha dado el último K.O.
var trial_wait := 0              # frames hasta recolocar en los retos
var duel := ""                   # pareja con historia (ver Encuentros), o ""
var tower := {}                  # piso de la Torre, si toca
var forced: Array = [-1, -1]     # entradas inyectadas (pruebas)


func start(p1: String, p2: String, mode_: String, level := 1, place := "sala", grand := false, colors: Array = []) -> void:
	tints = colors if not colors.is_empty() else [0, 1 if p1 == p2 else 0]
	mode = mode_
	var a := CharacterData.load_by_key(p1)
	var b := CharacterData.load_by_key(p2)
	game.grand = grand and mode != "training"
	if p2 == Arcade.BOSS:
		game.boss = true
		game.need = 1
	cast = [p1, p2]
	game.tower = tower
	if mode in ["cpu", "versus", "online"]: cron = Cronica.new()
	if mode in ["cpu", "versus"]:
		tape = Grabacion.new()
		tape.info = {"a": p1, "b": p2, "tints": tints.duplicate(), "place": place, "grand": game.grand, "chaos": game.chaos, "seed": game.chaos_seed, "people": 2 if mode == "versus" else 1,
			"when": Time.get_datetime_string_from_system(false, true).left(16), "print": Grabacion.rules_print(), "fav": false}
		if not tower.is_empty(): tape.info.tower = tower.duplicate(true)
	game.setup(a, b, mode == "training")
	duel = Encuentros.find(p1, p2) if mode != "training" and tower.is_empty() else ""
	entrance = Encuentro.new(self, duel) if duel != "" else Entrance.new(self)
	set_place(place)
	puddles = PuddleView.new()
	puddles.game = game
	add_child(puddles)
	for i in 2:
		var v := FighterView.new()
		v.setup(game.fighters[i], tints[i])
		add_child(v)
		views.append(v)
		fx.glows[i] = v.puppet.pal.glow
		if game.fighters[i].doll:
			dolls[i] = DollView.new()
			dolls[i].setup(game.fighters[i].doll, v, tints[i])
			add_child(dolls[i])
	fx.game = game
	fx.views = views
	fx.z_index = 5
	add_child(fx)
	cam.anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
	add_child(cam)
	cam.make_current()
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	if mode == "training":
		if training == null:
			training = Training.new()
		if training.trial == null and training.ensayo == null: training.load_slots(p2)
		training.clear()
		training.place(game)
	hud.setup(self)
	layer.add_child(hud)
	if game.chaos:
		ruleta = Ruleta.new()
		ruleta.setup(self)
		layer.add_child(ruleta)
	if play:
		play.b = self
		layer.add_child(play)
	if mode in ["cpu", "demo", "training"]:
		cpus[1] = CpuPlayer.new(game.fighters[1], level)
	if mode == "demo":
		cpus[0] = CpuPlayer.new(game.fighters[0], level)
	_camera(true)
	stage.step(cam.position)


## Cambia el decorado, también a mitad de combate.
func set_place(id: String) -> void:
	if stage:
		stage.queue_free()
	stage = Stage.make(id)
	stage.game = game
	if duel != "": Atrezo.dress(stage, duel, id)
	add_child(stage)
	move_child(stage, 0)
	stage.step(cam.position)


## Se llama después de start(): a partir de aquí manda el rollback.
func go_online(side: int) -> Rollback:
	roll = Rollback.new(game, side)
	return roll


func _physics_process(_dt: float) -> void:
	if paused or (training and training.frozen and not step_once):
		return
	step_once = false
	if play:
		for i in play.due(): _beat()
		return
	_beat()


func _beat() -> void:
	if finale > 0:
		finale += 1
		hud.queue_redraw()
		# Cámara lenta: durante el primer segundo solo avanza uno de cada tres frames
		if finale < 66 and finale % 3 != 0:
			return
	advance()


func _advance_online() -> void:
	var bits: int = 0 if deaf else (forced[roll.side] if forced[roll.side] >= 0 else Controls.read(0))
	var moved := roll.tick(bits, Time.get_ticks_msec())
	var out := roll.take_out()
	if moved or not out.is_empty(): cron.feed(game, out)
	for e in out:
		_event(e)
	hud.net_info = "%d ms" % roundi(roll.ping)
	hud.net_wait = roll.stalled > 20
	if moved:
		_show()
	else:
		hud.queue_redraw()


func _inputs(i: int) -> int:
	if forced[i] >= 0:
		return forced[i]
	if cpus[i]:
		return cpus[i].read()
	return Controls.read(i)


func advance() -> void:
	if roll:
		_advance_online()
		return
	if training:
		var pair := training.inputs(game, _inputs(0), _inputs.bind(1))
		if forced[1] >= 0: pair[1] = forced[1]
		game.tick(pair[0], pair[1])
		training.after_tick(game)
		fx.show_boxes = training.opts.boxes == 1
	elif play:
		var keys := play.tape.next()
		if keys.is_empty():
			play.ended = true
			return
		game.tick(keys[0], keys[1])
	else:
		var now := [_inputs(0), _inputs(1)]
		if tape: tape.push(now[0], now[1])
		game.tick(now[0], now[1])
	var events := game.take_events()
	if cron: _note(events)
	for e in events:
		_event(e)
	if training and training.trial:
		_follow_trial(events)
	elif training and training.ensayo:
		_follow_lesson(events)
	_show()


## Actualiza vistas, cámara y marcadores con el estado actual.
func _show() -> void:
	var frozen := game.freeze > 0
	for i in 2:
		if views[i].puppet.key != game.fighters[i].data.key: _reform(i)
	if game.grand and game.phase == Match.Phase.INTRO and game.round_no == 1:
		if entrance is Encuentro: (entrance as Encuentro).duet(game.phase_frame)
		else:
			for i in 2: entrance.step(i, game.phase_frame - i * Match.SHOW_ENTER)
	else:
		for v in views: v.release()
		for d: DollView in dolls:
			if d and d.staged:
				d.staged = false
				d.shift = Vector2.ZERO
				d.from_pose = d.pose
				d.anim_id = ""
	for i in 2:
		views[i].step(frozen and i != game.freeze_owner)
		if dolls[i]: dolls[i].step(frozen)
		views[i].z_index = 1 if game.fighters[i].state in [Fighter.St.ATTACK, Fighter.St.GRAB] else 0
	fx.step(frozen)
	for f in game.fighters:
		# Las cadenas de Osario suenan al arrastrarse
		if f.data.key == "osario" and not frozen and f.state in [Fighter.St.WALK, Fighter.St.RUN] and f.frame % (13 if f.state == Fighter.St.RUN else 26) == 4:
			Sfx.play("chain", randf_range(0.7, 0.85), -13.0)
	puddles.step()
	_camera(false)
	stage.step(cam.position)
	hud.step()
	if ruleta: ruleta.step()
	drama = move_toward(drama, 1.0 if frozen and game.freeze > 1 and _in_super() else 0.0, 0.12 if not Acceso.soft() else 0.05)
	if film:
		film.set_shader_parameter("drama", drama)


func _in_super() -> bool:
	var f := game.fighters[maxi(0, game.freeze_owner)]
	return f.state == Fighter.St.ATTACK and f.move.kind == "super"


func _camera(snap: bool) -> void:
	var a := game.fighters[0]
	var b := game.fighters[1]
	var gap := absf(a.pos.x - b.pos.x)
	# En El Ensayo se ve de más lejos: arriba van la pizarra y los gritos de Don Astilla
	var target := clampf(1280.0 / (gap + 520.0), 1.0, 1.32) if hud.board == null else 1.0
	zoom = target if snap else lerpf(zoom, target, 0.06)
	var half := 640.0 / zoom
	var x := clampf((a.pos.x + b.pos.x) / 2.0, -Match.WALL - 90 + half, Match.WALL + 90 - half)
	var top := minf(a.pos.y, b.pos.y)
	var y := -238.0 / zoom + minf(0.0, top + 150.0) * (0.96 if game.on("luna") else 0.72)
	var goal := Vector2(x, y)
	cam.position = goal if snap else cam.position.lerp(goal, 0.16 if not Acceso.soft() else 0.4)      # en suave, sin que la pelea dé tirones
	cam.zoom = Vector2.ONE * zoom
	shake *= 0.86
	cam.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake * Acceso.shake()


func _event(e: Dictionary) -> void:
	if e.type == "hit" and e.ko:
		killer = e.by
	if e.type == "round_end" and e.how == "ko" and mode in ["cpu", "versus", "replay"] and game.match_winner >= 0 and (killer.begins_with("super") or (game.boss and e.winner == 0)) and (tower.is_empty() or tower.kind != ""):
		finale = 1
	if training:
		training.on_hit(e)
	fx.handle(e)
	hud.handle(e)
	stage.react(e)
	match e.type:
		"hit":
			shake = maxf(shake, 2.0 + e.level * 1.9)
			views[e.fighter].flash(Color("fff4d0") if e.element != "dark" else Color("6b2fa0"))
			Sfx.play("hit%d" % clampi(1 + e.level / 2, 1, 3), randf_range(0.94, 1.06))
			if e.element != "steel":
				Sfx.play({"light": "zap_light", "water": "zap_water", "volt": "zap_volt", "earth": "zap_earth", "soul": "zap_soul", "fire": "zap_fire", "petal": "zap_petal", "thread": "zap_thread", "wood": "zap_wood", "luck": "zap_luck", "paper": "zap_paper"}.get(e.element, "zap_dark"), randf_range(0.95, 1.05), -7.0)
			if e.element == "volt":
				views[e.fighter].zap = 14 + e.level * 3
			if e.ko:
				shake = 16.0
				Sfx.play("ko")
		"block": Sfx.play("block", randf_range(0.93, 1.07), -3.0)
		"armor": Sfx.play("block", 0.6)
		"clash", "throw_tech":
			shake = maxf(shake, 5.0)
			Sfx.play("block", 1.3)
		"charged": Sfx.play("charge", 1.0 if e.id == "1" else 1.45, -2.0)
		"stone": Sfx.play("zap_earth", 0.8)
		"plate":
			shake = maxf(shake, 5.0)
			Sfx.play("zap_earth", 1.3)
		"projectile":
			if e.kind in ["quake", "pillar"]:
				shake = maxf(shake, 6.0)
				Sfx.play("quake", 1.15, -4.0)
			elif e.kind == "colossus":
				Sfx.play("quake", 0.6, 2.0, 0.34)
			elif e.kind == "blast":
				shake = 12.0
				Sfx.play("cannon", 1.1)
				Sfx.play("zap_fire", 0.7)
			elif e.kind == "firework":
				shake = 13.0
				Sfx.play("cannon", 1.3)
				for i in 3: Sfx.play("zap_fire", 0.8 + i * 0.25, 0.0, 0.08 + i * 0.12)
			elif e.kind == "dog":
				for i in 2: Sfx.play("bark", 1.0 + i * 0.08, -1.0, i * 0.2)
			elif e.kind == "mail":
				for i in 6: Sfx.play("shuffle", 0.8 + 0.1 * (i % 3), -2.0, i * 0.24)
				Sfx.play("bark", 1.1, -3.0, 0.5)
			elif e.kind == "corpse":
				Sfx.play("bones", 0.85, -3.0, 0.15)
			elif e.kind == "parade":
				for i in 5:
					Sfx.play("bones", 0.9 + 0.12 * (i % 3), -3.0, 0.1 + i * 0.42)
		"perk":
			Sfx.play({"as": "zap_luck", "saludo": "huge", "red": "boing"}[e.id])
			if e.id == "red": Sfx.play("bell", 1.2)
			shake = maxf(shake, 9.0)
		"returned": Sfx.play("card", 1.35, -6.0)
		"caught": Sfx.play("card", 0.8, -4.0)
		"parcel_down": Sfx.play("land", 0.8)
		"parcel_shake": Sfx.play("zap_wood", 1.5, -4.0)
		"parcel_open": Sfx.play(["boing", "cannon", "shuffle"][e.roll - 1], [1.0, 1.4, 0.8][e.roll - 1])
		"dog_bite":
			Sfx.play("bark", 0.9)
			shake = maxf(shake, 5.0)
		"cut": Sfx.play("cut", randf_range(0.95, 1.05), -2.0)
		"boss_down":
			shake = 18.0
			if e.boss: Sfx.music("")
			Sfx.play("ko")
			for i in 3: Sfx.play("projector", 1.0 - i * 0.22, -2.0, 0.5 + i * 0.4)
		"transform":
			shake = 22.0
			_reform(e.fighter)
			stage.set("dark", true)
			hud.say(e.fighter, "La función NO ha terminado.", 100 if e.boss else 60)
			Sfx.play("maw", 0.8)
			Sfx.play("quake", 0.7, 2.0)
			if e.boss or Sfx.song == "lumen": Sfx.music("umbra")
		"spin":
			ruleta.spin(e.rule)
			Sfx.play("slots", 0.8, -4.0)
		"rule":
			Sfx.play("jackpot")
			Sfx.play({"fuego": "zap_fire", "hielo": "zap_water", "cristal": "bell", "tallas": "quake"}.get(e.rule, "cut"), 1.0, -2.0, 0.12)
			stage.modulate = _air()
			if e.rule == "cambio":
				for i in 2: _reform(i)
		"round_start":
			stage.modulate = Color.WHITE if tower.is_empty() else _air()
			# Asalto nuevo: el Proyeccionista vuelve a su primer acto
			for i in views.size():
				if views[i].puppet.key != game.fighters[i].data.key:
					_reform(i)
					stage.set("dark", false)
					if Sfx.song == "umbra": Sfx.music("lumen")
		"draw": Sfx.play("zap_luck" if e.card != 5 else "jackpot", 1.2, -5.0)
		"card":
			shake = maxf(shake, 7.0)
			Sfx.play("zap_luck", 0.9)
		"roll":
			if e.what == "slots":
				Sfx.play("land", 0.5, 4.0, 0.18)
				Sfx.play("jackpot" if e.roll == 3 else "zap_luck", 1.0, 0.0, 0.5)
				if e.roll == 3: Sfx.play("jackpot", 1.25, 0.0, 0.8)
			elif e.roll == 6: Sfx.play("jackpot", 1.5, -7.0, 0.1)
		"wire":
			shake = maxf(shake, 5.0)
			Sfx.play("pluck", 1.3)
		"doll":
			match e.what:
				"move": Sfx.play("light" if e.id == "L" else ("whip" if e.id in ["roll", "spin"] else "slash"), 1.2, -7.0)
				"hurt":
					dolls[e.fighter].tint = 1.0
					Sfx.play("zap_wood", 0.9)
				"break":
					shake = maxf(shake, 8.0)
					Sfx.play("doll_break")
				"mend": Sfx.play("boing", 1.2, -3.0)
				"stay", "come": Sfx.play("zap_wood", 1.5 if e.what == "come" else 1.15, -7.0)
		"kime":
			shake = maxf(shake, 9.0)
			Sfx.play("kiai", 1.15, -3.0)
		"dodge": Sfx.play("zap_petal", 1.4)
		"hoop":
			shake = maxf(shake, 5.0)
			Sfx.play("cast_fire", 1.35)
			if e.get("big", false):
				shake = 11.0
				Sfx.play("cannon", 1.45, -2.0)
		"obey": Sfx.play("bones" if e.kind == "corpse" else "cast_soul", 1.25)
		"clutch": Sfx.play("bones", 1.3, -6.0)
		"puddle": Sfx.play("splash", 0.85)
		"slip": Sfx.play("splash", 1.5, -9.0)
		"swing":
			if game.fighters[e.fighter].move and game.fighters[e.fighter].move.id == "UD":
				fx.handle({"type": "geyser", "pos": Vector2(e.pos.x, 0)})
				shake = 7.0
				Sfx.play("splash", 0.7, 2.0)
				Sfx.play("wave", 1.5, -6.0)
			if e.sound in ["light", "slash", "heavy", "huge", "whip", "chain"]:
				Sfx.play(e.sound, randf_range(0.94, 1.06), -6.0)
		"move":
			if e.sound in ["cast_light", "cast_dark", "cast_water", "net", "cast_volt", "blink", "cast_earth", "quake", "cast_soul", "order", "cast_fire", "trapeze", "cannon", "sway", "kiai", "pluck", "order_doll", "gala", "cut", "card", "dice", "shuffle", "slots", "whistle", "posthorn"] or (e.sound == "whip" and _move_of(e.fighter, e.id) and _move_of(e.fighter, e.id).hits.is_empty()):
				Sfx.play(e.sound, randf_range(0.97, 1.03), -4.0)
			if e.sound == "blink":
				fx.handle({"type": "blink", "pos": e.pos + Vector2(0, -95), "dir": game.fighters[e.fighter].facing * game.fighters[e.fighter].move_dir})
		"super_flash":
			Sfx.play("super")
			var mv: Move = game.fighters[e.fighter].move
			var snd: String = mv.sound if mv else ""      # le han podido cortar en este mismo frame
			Sfx.play(snd, 1.0, 0.0, 0.62)
			views[e.fighter].flash(Color.WHITE)
		"ink_cancel":
			shake = 6.0
			Sfx.play("ink")
		"superjump": Sfx.play("jump", 0.75, -4.0)
		"parry":
			shake = 6.0
			Sfx.play("block", 1.5)
			Sfx.play("cast_light", 1.2, -4.0)
		"hunger": Sfx.play("maw", 1.3, -5.0)
		"trap": Sfx.play("net", 0.8)
		"splash": Sfx.play("splash", randf_range(0.9, 1.1), -3.0)
		"chomp":
			shake = 13.0
			Sfx.play("hit3", 0.75)
		"leviathan":
			shake = 14.0
			Sfx.play("splash", 0.6, 2.0)
			Sfx.play("wave", 0.8)
		"jump", "airjump": Sfx.play("jump", 1.0 if e.type == "jump" else 1.25, -9.0)
		"dash", "airdash", "tech": Sfx.play("dash", 1.0, -7.0)
		"land": Sfx.play("land", 1.0, -10.0)
		"slam":
			shake = maxf(shake, 7.0)
			Sfx.play("land", 0.7, 0.0)
		"grab": Sfx.play("hit1", 0.8)
		"fight": Sfx.play("bell")
		"match_end":
			over = true
			finished.emit(e.winner)


## Luz del escenario según las reglas que mandan.
## La ficha de un golpe por su nombre. Cuando llega el aviso, quien lo daba puede haber
## recibido otro y ya no estar en él.
func _move_of(i: int, id: String) -> Move:
	return game.fighters[i].data.moves.get(id)


func _air() -> Color:
	var c := Color.WHITE
	for r: String in game.rules:
		c *= {"luna": Color(0.74, 0.8, 1.0), "fuego": Color(1.0, 0.8, 0.68), "hielo": Color(0.86, 0.97, 1.0), "tinta": Color(0.9, 0.82, 1.0), "cristal": Color(1.0, 0.86, 0.86)}.get(r, Color.WHITE)
	return c


## Color que lleva ahora: si han cambiado de papeles, va con el personaje.
func paint(i: int) -> int:
	return tints[1 - i] if game.swapped else tints[i]


## Rehace el dibujo y el retrato de quien ha cambiado de acto o de personaje.
func _reform(i: int) -> void:
	views[i].reform(paint(i))
	hud.portraits[i].puppet = Puppet.new(hud.portraits[i], game.fighters[i].data, paint(i))
	fx.glows[i] = views[i].puppet.pal.glow
	if dolls[i]:
		dolls[i].queue_free()
		dolls[i] = null
	if game.fighters[i].doll:
		dolls[i] = DollView.new()
		dolls[i].setup(game.fighters[i].doll, views[i], paint(i))
		add_child(dolls[i])


## Retos: anota lo conseguido, recoloca tras un fallo y pasa al siguiente tras un acierto.
func _follow_trial(events: Array) -> void:
	var t := training.trial
	match t.feed(game, events):
		"done":
			trial_wait = 120
			Sfx.play("bell")
			if t.demo_on:
				hud.show_card("ASÍ SE HACE", "Ahora tú", 90)
			else:
				Trial.mark(t.key, t.index)
				Trofeos.trials()
				hud.show_card("¡CONSEGUIDO!", t.spec.name if Trial.count(t.key) < Trials.LIST[t.key].size() else "Has completado todos sus retos", 100)
		"fail":
			trial_wait = 36
	if t.demo_on and trial_wait == 0 and t.demo_frame > t.demo_length() + 90:
		trial_wait = 1
	if trial_wait > 0:
		trial_wait -= 1
		if trial_wait == 0:
			if t.done and not t.demo_on and t.index + 1 < Trials.LIST[t.key].size():
				set_trial(t.index + 1)
			else:
				t.demo_on = false
				reset_positions()


## Tutorial: felicita a su manera y pasa a la lección siguiente.
func _follow_lesson(events: Array) -> void:
	var e := training.ensayo
	if e.feed(game, events):
		trial_wait = 190
		Sfx.play("bell")
		hud.say(1, e.spec().win, 185)
		if e.index == Ensayo.LESSONS.size() - 1: hud.show_card("¡LISTO PARA EL ESTRENO!", "Ya sabes todo lo que hace falta", 185)
	if trial_wait > 0:
		trial_wait -= 1
		if trial_wait == 0:
			if e.index + 1 < Ensayo.LESSONS.size(): set_lesson(e.index + 1)
			else:
				Prefs.write("ensayo", "hecho", true)
				Trofeos.award("ensayo")
				finished.emit(0)


func set_lesson(i: int) -> void:
	training.ensayo.index = posmod(i, Ensayo.LESSONS.size())
	trial_wait = 0
	hud.card = {}
	reset_positions()
	hud.say(1, training.ensayo.spec().say, 330)


## Anota lo ocurrido, reparte trofeos y, al acabar, guarda la repetición.
func _note(events: Array) -> void:
	cron.feed(game, events)
	var people := [cpus[0] == null, cpus[1] == null]
	for e: Dictionary in events:
		if tape and e.type == "round_start": tape.marks.append(maxi(0, tape.ticks - 1))
		if mode in ["cpu", "versus"] and tower.is_empty(): Trofeos.watch(cron, game, e, people)
		if e.type == "match_end" and tape:
			# En la Torre las mejoras harían trampa, y solo se graba la caída
			if tower.is_empty(): Trofeos.finish(cron, e.winner, people, cast)
			else: Trofeos.climb(cron)
			tape.info.winner = e.winner
			if tower.is_empty() or e.winner != 0: tape.save()
			tape = null


## Repetición: juega a toda prisa, sin dibujar, hasta el frame pedido.
func seek(target: int) -> void:
	while game.tick_no < target:
		var keys := play.tape.next()
		if keys.is_empty():
			play.ended = true
			break
		game.tick(keys[0], keys[1])
		for e in game.take_events():
			if e.type == "spin": ruleta.spin(e.rule)
			if e.type == "match_end": over = true
	stage.set("dark", game.fighters.any(func(f: Fighter) -> bool: return f.act == 1))
	stage.modulate = _air()
	hud.card = {}
	hud.speech = {}
	_camera(true)
	_show()


func set_trial(i: int, demo := false) -> void:
	var n: int = Trials.LIST[training.trial.key].size()
	training.trial = Trial.new(training.trial.key, posmod(i, n))
	training.trial.demo_on = demo and training.trial.has_demo()
	trial_wait = 0
	hud.card = {}
	reset_positions()


func reset_positions() -> void:
	game.start_round()
	training.clear()
	training.place(game)
	_camera(true)
	_show()
