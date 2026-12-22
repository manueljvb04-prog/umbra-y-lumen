class_name Cronica
extends RefCounted
## Toma nota de lo que pasa en un combate, sin tocar las reglas. De aquí beben el periódico
## y los trofeos.

var jumps := [0, 0]
var taunts := [0, 0]
var best_combo := [0, 0]         # el que ha hecho cada uno
var best_damage := [0, 0]
var jackpots := [0, 0]
var rounds: Array = []           # {winner, how, perfect, left, secs, taunted, by, rules}
var last_by := ["", ""]          # último golpe acertado por cada uno
var ticks := 0

var _serial := [-1, -1]
var _round_at := 0
var _taunted := [false, false]
var _roll := [0, 0]


func feed(game: Match, events: Array) -> void:
	ticks += 1
	for i in 2:
		var f := game.fighters[i]
		if f.state == Fighter.St.PREJUMP and f.state_serial != _serial[i]: jumps[i] += 1
		_serial[i] = f.state_serial
		best_combo[1 - i] = maxi(best_combo[1 - i], f.combo_hits)
		best_damage[1 - i] = maxi(best_damage[1 - i], f.combo_damage)
	for e: Dictionary in events:
		match e.type:
			"fight":
				_round_at = ticks
				_taunted = [false, false]
				_roll = [0, 0]
			"hit": last_by[1 - e.fighter] = e.by
			"move":
				if e.id == "taunt":
					taunts[e.fighter] += 1
					_taunted[e.fighter] = true
			"roll":
				if e.what == "slots":
					_roll[e.fighter] = e.roll
					if e.roll == 3: jackpots[e.fighter] += 1
			"round_end":
				var w: int = e.winner
				var left := 0.0 if w < 0 else float(game.fighters[w].hp) / game.fighters[w].data.hp
				rounds.append({"winner": w, "how": e.how, "perfect": e.perfect, "left": left, "secs": (ticks - _round_at) / 60,
					"taunted": w >= 0 and _taunted[w], "by": last_by[w] if w >= 0 else "", "roll": _roll[w] if w >= 0 else 0, "rules": game.rules.duplicate()})


func score(i: int) -> int:
	return rounds.filter(func(r: Dictionary) -> bool: return r.winner == i).size()


## Perdió el primer asalto y acabó ganando.
func comeback(w: int) -> bool:
	return not rounds.is_empty() and rounds[0].winner == 1 - w


## Resumen para el periódico. "w" es quien gana, o -1.
func facts(game: Match, w: int) -> Dictionary:
	var i := maxi(w, 0)
	var last: Dictionary = rounds[-1] if not rounds.is_empty() else {"how": "ko", "by": "", "left": 1.0, "secs": 30, "perfect": false, "taunted": false, "roll": 0, "rules": []}
	return {"winner": w, "g": game.fighters[i].data.key, "p": game.fighters[1 - i].data.key, "how": last.how, "by": last.by, "left": last.left,
		"secs": last.secs, "total": ticks / 60, "roll": last.roll, "rules": last.rules, "taunted": last.taunted, "score": [score(i), score(1 - i)],
		"perfect": not rounds.is_empty() and rounds.all(func(r: Dictionary) -> bool: return r.winner == i and r.perfect),
		"comeback": w >= 0 and comeback(w), "combo": best_combo[i], "damage": best_damage[i], "jumps": jumps[i], "boss": game.boss and w == 0, "swapped": game.swapped}
