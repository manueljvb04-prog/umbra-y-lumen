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
		_: return Aurelio.build()
