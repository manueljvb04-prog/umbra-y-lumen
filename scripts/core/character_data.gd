class_name CharacterData
extends RefCounted
## Ficha de un personaje: física, movimientos, poses y textos.

var key := ""
var display_name := ""
var epithet := ""
var hp := 1000
var walk_f := 4.8
var walk_b := 3.8
var run_speed := 10.5
var run_start := 6.0             # velocidad con la que arranca la carrera
var run_min := 8                 # frames mínimos de carrera
var skid := 6                    # frames de frenada
var slide := 0.55                # inercia que conserva un golpe que sale de la carrera
var back_speed := 13.0           # paso atrás: impulso, duración y desde cuándo puede atacar o volver
var back_time := 20
var back_free := 99
var run_accel := 0.9             # lo que gana de velocidad por frame al echar a correr
var jump_vy := 21.0
var jump_vx := 6.0
var gravity := 1.05
var airdash_speed := 15.0
var air_dashes := 1
var air_jumps := 1
var meter_gain := 1.0
var throw_damage := 110
var plates_max := 0              # placas de roca que puede llevar
var charge_max := 0              # reserva de velocidad; 0 = no la usa
var second: CharacterData        # segundo acto del Proyeccionista
var second_hp := 0               # vida con la que se levanta; 0 = entera
var doll: CharacterData          # segundo cuerpo (el muñeco de Filomena)
var moves := {}
var anims := {}
var rig := {}                    # proporciones y paletas para FighterRig
var command_list: Array = []     # [nombre, entrada, descripción]


func add(id: String, d: Dictionary) -> Move:
	var m := Move.make(id, d)
	moves[id] = m
	return m


static func load_by_key(k: String) -> CharacterData:
	var c := _build(k)
	Gestos.add(c)
	Paletas.add(c)
	if c.second:
		Gestos.add(c.second)
		Paletas.add(c.second)
	return c


static func _build(k: String) -> CharacterData:
	match k:
		"morvane": return Morvane.build()
		"salitre": return Salitre.build()
		"voltia": return Voltia.build()
		"toki": return Toki.build()
		"osario": return Osario.build()
		"flambe": return Flambe.build()
		"kaze": return Kaze.build()
		"filomena": return Filomena.build()
		"fortuna": return Fortuna.build()
		"misiva": return Misiva.build()
		"proyec": return Proyeccionista.playable()
		"lumen": return Proyeccionista.build(false)
		"umbra": return Proyeccionista.build(true)
		_: return Aurelio.build()
