class_name Projectile
extends RefCounted
## Proyectil o zona de daño persistente (soles, olas de sombra, rayo del super).

var kind := "sun"                # sun | wave | beam | maw | net | hook | storm
var owner: Fighter
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var facing := 1
var box := Rect2(-30, -30, 60, 60)
var hit: HitData
var final_hit: HitData         # último golpe de un multi-hit (opcional)
var hits_left := 1
var hit_gap := 6                 # frames entre golpes de un multi-hit
var cooldown := 0
var life := 120
var age := 0
var hitstop := 0
var delay := 0                   # frames antes de poder golpear
var attached := false            # sigue al dueño (rayo)
var clashes := true
var grav := 0.0                  # caída por frame (la red vuela en arco)
var tether := false              # unido a la caña: desaparece si golpean al dueño
var scale := 1.0
var dead := false
var dying := 0                   # frames de animación de disolución


func rect() -> Rect2:
	var x := pos.x + (box.position.x if facing > 0 else -box.position.x - box.size.x)
	return Rect2(x, pos.y + box.position.y, box.size.x, box.size.y)


func active() -> bool:
	return not dead and dying == 0 and hits_left > 0 and cooldown == 0 and age >= delay


func tick() -> void:
	if hitstop > 0:
		hitstop -= 1
		return
	age += 1
	if dying > 0:
		dying += 1
		dead = dying > 14
		return
	if cooldown > 0:
		cooldown -= 1
	vel.y += grav
	pos += vel
	if tether and owner.state != Fighter.St.ATTACK:
		kill()
	if attached:
		pos.x = owner.pos.x
		if owner.state != Fighter.St.ATTACK:
			kill()
	if age >= life or absf(pos.x) > Match.WALL + 160 or pos.y > 10.0:
		kill()


func kill() -> void:
	if dying == 0:
		dying = 1


func spend_hit() -> void:
	hits_left -= 1
	cooldown = hit_gap
	if hits_left <= 0 and not attached and not kind in ["maw", "storm"]:
		kill()
