class_name Gestos
extends RefCounted
## Animaciones de carácter: victoria, burla, espera y cansancio de cada personaje.


static func add(c: CharacterData) -> void:
	var b: Dictionary = c.anims.idle.keys[0][1]
	var p := func(d: Dictionary) -> Dictionary: return Anims.full(b, d)
	var hip: Vector2 = b.hip
	# Con poca vida se encorva y resuella
	var worn := {"lean": b.lean + 9.0, "head": b.head + 8.0, "hip": hip + Vector2(0, 7), "face": "angry"}
	c.anims.tired = {"loop": 30, "keys": [[0, p.call(worn), "s"], [15, p.call(Anims.full(worn, {"lean": b.lean + 14.0, "hip": hip + Vector2(0, 13), "sq": Vector2(1.05, 0.95)})), "s"], [30, p.call(worn), "s"]]}
	c.add("taunt", {"kind": "taunt", "startup": 40, "active": 1, "recovery": 18, "effect": {"frame": 40, "type": "taunt"}, "sound": "none"})
	var win: Array = []              # poses del bucle de victoria, a partes iguales
	var beat := 14                   # frames entre poses
	var tease: Array = []            # [frame, pose]
	var idle: Array = []
	match c.key:
		"aurelio":
			var up := {"hf": Vector2(22, -82), "sw": -90.0, "hb": Vector2(-38, 38), "lean": -5.0, "head": -7.0, "face": "happy"}
			win = [up, Anims.full(up, {"hf": Vector2(20, -92), "sw": -84.0, "hip": hip + Vector2(0, -5), "sq": Vector2(0.97, 1.04)})]
			beat = 24
			# Reverencia
			var bow := {"lean": 44.0, "head": 14.0, "hf": Vector2(-34, 34), "sw": 160.0, "hb": Vector2(46, 18), "hip": hip + Vector2(-10, 10), "ff": Vector2(44, 0), "face": "happy"}
			tease = [[14, bow], [44, bow]]
			# Repasa el filo
			var hold := {"hf": Vector2(20, 14), "sw": -18.0, "head": 10.0}
			idle = [[14, Anims.full(hold, {"hb": Vector2(34, 6)})], [32, Anims.full(hold, {"hb": Vector2(96, -16)})], [46, Anims.full(hold, {"hb": Vector2(34, 6)})], [62, Anims.full(hold, {"hb": Vector2(96, -16), "face": "happy"})], [76, hold]]
		"morvane":
			var laugh := {"hf": Vector2(-34, 6), "sw": 236.0, "hb": Vector2(46, 40), "lean": -14.0, "head": -16.0, "face": "shout"}
			win = [laugh, Anims.full(laugh, {"lean": -9.0, "head": -8.0, "hip": hip + Vector2(0, 7), "sq": Vector2(1.05, 0.95)})]
			beat = 7
			var come := {"hf": Vector2(-34, 6), "sw": 236.0, "lean": -4.0, "face": "smug"}
			tease = [[10, Anims.full(come, {"hb": Vector2(84, -20)})], [20, Anims.full(come, {"hb": Vector2(58, -44)})], [30, Anims.full(come, {"hb": Vector2(86, -20)})], [40, Anims.full(come, {"hb": Vector2(58, -44)})], [46, come]]
			# Se echa el espadón al hombro y bosteza
			idle = [[16, come], [30, Anims.full(come, {"head": -18.0, "hb": Vector2(36, -34), "face": "shout"})], [60, Anims.full(come, {"head": -22.0, "hb": Vector2(34, -40), "face": "shout"})], [74, come]]
		"salitre":
			var jig := {"hf": Vector2(30, -62), "sw": -70.0, "hb": Vector2(-44, -30), "face": "happy"}
			win = [Anims.full(jig, {"ff": Vector2(66, -34), "ffa": -30.0, "fb": Vector2(-8, 0), "lean": -12.0, "hip": hip + Vector2(0, -8)}), Anims.full(jig, {"ff": Vector2(20, 0), "fb": Vector2(-24, 0), "lean": 4.0, "hip": hip + Vector2(0, 8), "sq": Vector2(1.08, 0.92)}),
				Anims.full(jig, {"ff": Vector2(12, 0), "fb": Vector2(-62, -30), "fba": 40.0, "lean": 12.0, "hip": hip + Vector2(0, -8)}), Anims.full(jig, {"ff": Vector2(20, 0), "fb": Vector2(-24, 0), "lean": 4.0, "hip": hip + Vector2(0, 8), "sq": Vector2(1.08, 0.92)})]
			beat = 9
			# Palmadas en la barriga
			var pat := {"lean": -12.0, "head": -4.0, "face": "happy"}
			tease = [[10, Anims.full(pat, {"hb": Vector2(52, 34)})], [16, Anims.full(pat, {"hb": Vector2(26, 46), "sq": Vector2(1.05, 0.97)})], [23, Anims.full(pat, {"hb": Vector2(54, 32)})], [30, Anims.full(pat, {"hb": Vector2(26, 46), "sq": Vector2(1.05, 0.97)})], [44, Anims.full(pat, {"hb": Vector2(40, 40)})]]
			# Lanza el sedal a ver si pica algo
			var cast := {"hf": Vector2(44, 10), "sw": -20.0, "lean": 4.0, "grip": 1.0}
			idle = [[12, Anims.full(cast, {"hf": Vector2(-20, -30), "sw": -150.0})], [20, Anims.full(cast, {"ln": 60.0})], [54, Anims.full(cast, {"ln": 60.0, "head": 8.0})], [60, Anims.full(cast, {"ln": 50.0, "sw": -44.0, "lean": -10.0, "face": "shout"})], [76, cast]]
		"voltia":
			var cheer := {"hb": Vector2(42, -62), "hf": Vector2(-4, -58), "lean": -6.0, "face": "happy", "ff": Vector2(20, 0), "fb": Vector2(-20, 0)}
			win = [Anims.full(cheer, {"sw": 200.0}), Anims.full(cheer, {"sw": 320.0, "hip": hip + Vector2(0, -26), "ff": Vector2(18, -26), "fb": Vector2(-16, -22), "sq": Vector2(0.94, 1.06)}), Anims.full(cheer, {"sw": 440.0, "hip": hip + Vector2(0, 8), "sq": Vector2(1.08, 0.93)}), Anims.full(cheer, {"sw": 560.0})]
			beat = 8
			# Se mira la muñeca y golpea el suelo con el pie
			var late := {"hb": Vector2(40, -8), "head": 12.0, "lean": 2.0, "face": "smug"}
			tease = [[8, late], [14, Anims.full(late, {"ff": Vector2(34, -4), "ffa": -26.0})], [20, late], [26, Anims.full(late, {"ff": Vector2(34, -4), "ffa": -26.0})], [32, late], [44, Anims.full(late, {"hb": Vector2(70, -40), "face": "happy"})]]
			for k in 9:
				idle.append([8 + k * 8, {"hip": hip + Vector2(0, -8 if k % 2 else 4), "lean": 8.0, "ff": Vector2(16, -30 if k % 2 else 0), "fb": Vector2(-16, 0 if k % 2 else -30), "hf": Vector2(-20 if k % 2 else 10, 30), "hb": Vector2(30 if k % 2 else 0, 24)}])
		"toki":
			var proud := {"lean": -3.0, "face": "calm"}
			win = [proud, Anims.full(proud, {"head": 13.0, "face": "happy"}), Anims.full(proud, {"head": 13.0, "face": "happy"})]
			beat = 22
			# Se queda dormido de pie
			var nap := {"lean": 7.0, "head": 16.0, "face": "happy", "hip": hip + Vector2(0, 6)}
			tease = [[18, nap], [30, Anims.full(nap, {"rot": 4.0})], [42, nap], [47, {"head": -8.0, "face": "angry", "hip": hip + Vector2(0, -4)}]]
			idle = [[20, {"rot": 5.0, "head": -4.0}], [44, {"rot": -5.0, "head": 4.0}], [64, {"head": 10.0, "face": "happy"}], [78, {"head": 10.0, "face": "happy"}]]
		"flambe":
			# Saluda al respetable a un lado y a otro
			var ta := {"hf": Vector2(56, -58), "sw": -60.0, "hb": Vector2(-56, -56), "lean": -8.0, "head": -10.0, "face": "happy"}
			win = [ta, Anims.full(ta, {"hf": Vector2(30, 40), "sw": 20.0, "hb": Vector2(-50, 10), "lean": 42.0, "head": 16.0, "hip": hip + Vector2(-8, 8)}), ta, Anims.full(ta, {"sq": Vector2(0.95, 1.06), "hip": hip + Vector2(0, -8)})]
			beat = 15
			# Se retuerce el bigote
			var curl := {"head": -10.0, "lean": -4.0, "face": "smug"}
			tease = [[10, Anims.full(curl, {"hb": Vector2(34, -30)})], [18, Anims.full(curl, {"hb": Vector2(42, -38)})], [26, Anims.full(curl, {"hb": Vector2(34, -28)})], [34, Anims.full(curl, {"hb": Vector2(42, -38)})], [46, Anims.full(curl, {"hb": Vector2(70, -50), "face": "happy"})]]
			# Malabares con la maza
			for k in 5:
				idle.append([10 + k * 14, {"hf": Vector2(40, -30 if k % 2 else 14), "sw": -62.0 + 360.0 * ceilf(k / 2.0), "hb": Vector2(30, 10 if k % 2 else -26), "head": -12.0 if k % 2 else 0.0, "face": "happy"}])
			idle.append([82, {"sw": 658.0}])
		"fortuna":
			# Lanza una moneda, la caza al vuelo y enseña la jugada
			var toss := {"hb": Vector2(44, -36), "head": -14.0, "lean": -6.0, "face": "happy"}
			var show := {"hf": Vector2(56, -34), "sw": -70.0, "fan": 1.9, "lean": -8.0, "head": -4.0, "face": "happy"}
			win = [toss, Anims.full(toss, {"hb": Vector2(46, -6), "head": -6.0}), show, Anims.full(show, {"lean": -4.0, "sq": Vector2(1.03, 0.97)})]
			beat = 20
			# Se tapa media cara con las cartas
			var bluff := {"hf": Vector2(38, -36), "sw": -92.0, "fan": 1.5, "head": 6.0, "face": "smug"}
			tease = [[12, bluff], [30, Anims.full(bluff, {"head": 12.0, "face": "happy"})], [46, bluff]]
			# Baraja sin mirar
			var mix_ := {"hf": Vector2(36, 12), "hb": Vector2(40, 34), "sw": -40.0, "fan": 0.3}
			idle = [[12, mix_], [20, Anims.full(mix_, {"hb": Vector2(40, 6)})], [28, mix_], [36, Anims.full(mix_, {"hb": Vector2(40, 6)})], [44, mix_], [52, Anims.full(mix_, {"hb": Vector2(40, 6)})], [74, {}]]
		"misiva":
			# Se cuadra, saluda a la visera y reparte cartas al público
			var salute := {"hb": Vector2(34, -46), "head": -6.0, "lean": -6.0, "hip": hip + Vector2(0, -6), "ff": Vector2(14, 0), "fb": Vector2(-14, 0), "face": "happy"}
			var throw_ := {"hb": Vector2(60, -62), "hf": Vector2(-34, -30), "sw": -120.0, "lean": -12.0, "head": -12.0, "face": "shout"}
			win = [salute, Anims.full(salute, {"sq": Vector2(1.02, 0.98)}), throw_, Anims.full(throw_, {"hb": Vector2(40, -78), "hip": hip + Vector2(0, -8), "sq": Vector2(0.96, 1.05)})]
			beat = 18
			# «Firme aquí»: enseña el papel y da golpecitos con el dedo
			var sign_ := {"hf": Vector2(56, 2), "sw": 82.0, "hb": Vector2(66, -10), "lean": 8.0, "head": 4.0}
			tease = [[10, sign_], [18, Anims.full(sign_, {"hb": Vector2(72, 4)})], [26, sign_], [34, Anims.full(sign_, {"hb": Vector2(72, 4), "face": "shout"})], [46, sign_]]
			# Mira la hora y rebusca en la bolsa
			var look := {"hb": Vector2(34, -20), "head": 14.0, "lean": 6.0, "face": "calm"}
			var dig := {"hf": Vector2(40, 10), "hb": Vector2(44, 34), "sw": 84.0, "head": 20.0, "lean": 14.0, "face": "calm"}
			idle = [[12, look], [26, look], [38, dig], [46, Anims.full(dig, {"hb": Vector2(48, 24)})], [54, dig], [62, Anims.full(dig, {"hb": Vector2(48, 24)})], [76, {"hb": Vector2(46, -40), "head": -6.0, "face": "happy"}]]
		"lumen", "umbra":
			var bow := {"lean": 40.0, "head": 12.0, "hf": Vector2(-44, 20), "hb": Vector2(60, 16), "hip": hip + Vector2(-6, 8), "face": "happy"}
			var arms := {"hf": Vector2(-60, -50), "hb": Vector2(70, -56), "lean": -10.0, "head": -10.0, "face": "shout"}
			win = [arms, Anims.full(arms, {"lean": -5.0, "hip": hip + Vector2(0, 6), "sq": Vector2(1.04, 0.96)})] if c.key == "umbra" else [bow, bow, arms]
			beat = 12 if c.key == "umbra" else 26
			# Mira la hora: la función tenía que haber acabado
			var clock_ := {"hb": Vector2(40, -20), "head": 14.0, "lean": 6.0}
			tease = [[12, clock_], [26, Anims.full(clock_, {"head": 20.0})], [46, clock_]]
			idle = [[14, clock_], [30, Anims.full(clock_, {"head": 20.0})], [44, clock_], [58, {"hf": Vector2(-30, 10), "head": -10.0}], [76, {}]]
		"filomena":
			# Saluda al público con el abanico mientras él hace lo propio
			var bow := {"lean": 32.0, "head": 12.0, "hf": Vector2(-40, 30), "sw": 170.0, "fan": 1.0, "hb": Vector2(56, 10), "hip": hip + Vector2(-6, 8), "ff": Vector2(36, 0), "face": "happy"}
			var wave := {"hf": Vector2(24, -40), "sw": -70.0, "fan": 1.1, "lean": -4.0, "face": "happy"}
			win = [wave, Anims.full(wave, {"sw": -40.0}), wave, bow, bow]
			beat = 20
			# Se tapa la boca: no ha sido ella
			var hide := {"hf": Vector2(34, -30), "sw": -88.0, "fan": 1.0, "head": 6.0, "face": "smug"}
			tease = [[10, hide], [30, Anims.full(hide, {"sw": -78.0})], [46, hide]]
			var air_ := {"hf": Vector2(30, -8), "sw": -60.0, "fan": 1.0}
			idle = [[12, air_], [22, Anims.full(air_, {"sw": -84.0})], [32, air_], [42, Anims.full(air_, {"sw": -84.0})], [52, air_], [62, Anims.full(air_, {"sw": -84.0, "face": "happy"})], [74, air_]]
		"kaze":
			# Junta los pies y saluda
			var stand := {"hip": hip + Vector2(2, -13), "ff": Vector2(14, 0), "fb": Vector2(-14, 0), "hf": Vector2(4, 58), "hb": Vector2(14, 58), "lean": 0.0, "face": "calm"}
			win = [stand, stand, Anims.full(stand, {"lean": 38.0, "head": 18.0, "hf": Vector2(20, 50), "hb": Vector2(28, 50), "face": "happy"}), Anims.full(stand, {"lean": 38.0, "head": 18.0, "hf": Vector2(20, 50), "hb": Vector2(28, 50), "face": "happy"})]
			beat = 26
			# «Ven»: palma hacia arriba y dos dedos
			var come := {"hb": Vector2(84, -8), "hf": Vector2(-6, 40), "lean": -2.0}
			tease = [[10, come], [18, Anims.full(come, {"hb": Vector2(68, -18)})], [26, come], [34, Anims.full(come, {"hb": Vector2(68, -18)})], [46, Anims.full(come, {"face": "happy"})]]
			# Se ajusta el cinturón de un tirón
			var tie := {"hf": Vector2(18, 54), "hb": Vector2(28, 54), "head": 16.0, "lean": 6.0, "hip": hip + Vector2(0, -8), "ff": Vector2(28, 0), "fb": Vector2(-28, 0)}
			idle = [[14, tie], [30, tie], [35, Anims.full(tie, {"hf": Vector2(-22, 48), "hb": Vector2(62, 46), "head": -4.0, "sq": Vector2(1.03, 0.98)})], [56, Anims.full(tie, {"hf": Vector2(-20, 48), "hb": Vector2(60, 46), "head": -4.0})], [72, {}]]
		"osario":
			var lift := {"hf": Vector2(44, -62), "hb": Vector2(-50, -56), "lean": -10.0, "head": -10.0, "face": "happy"}
			win = [lift, Anims.full(lift, {"hf": Vector2(56, -44), "hb": Vector2(-60, -38), "lean": -4.0, "hip": hip + Vector2(0, 7), "sq": Vector2(1.05, 0.95)})]
			beat = 10
			# Llama al siguiente con un dedo huesudo
			var next := {"lean": 16.0, "head": 8.0}
			tease = [[10, Anims.full(next, {"hf": Vector2(84, -4)})], [19, Anims.full(next, {"hf": Vector2(58, -24)})], [28, Anims.full(next, {"hf": Vector2(86, -4)})], [37, Anims.full(next, {"hf": Vector2(58, -24)})], [46, Anims.full(next, {"face": "happy"})]]
			# Repasa la lista de la cadena, eslabón a eslabón
			var count := {"head": 20.0, "lean": 18.0, "hf": Vector2(40, 10), "hb": Vector2(44, 22)}
			idle = [[14, count], [28, Anims.full(count, {"hb": Vector2(52, 36)})], [40, count], [54, Anims.full(count, {"hb": Vector2(52, 36)})], [70, Anims.full(count, {"head": -4.0, "face": "happy"})]]
	var loop: Array = []
	for i in win.size() + 1:
		loop.append([i * beat, p.call(win[i % win.size()]), "s"])
	if c.key == "voltia":
		loop[-1][1] = p.call(Anims.full(win[0], {"sw": 560.0}))
	c.anims.win = {"loop": win.size() * beat, "keys": loop}
	for t: Array in [["taunt", tease, 58], ["fidget", idle, 90]]:
		var keys: Array = []
		for k: Array in t[1]: keys.append([k[0], p.call(k[1]), "s"])
		var rest := b.duplicate()
		rest.sw = Anims.near(b.sw, keys[-1][1].sw)
		keys.append([t[2], rest, "s"])
		c.anims[t[0]] = {"keys": keys}
