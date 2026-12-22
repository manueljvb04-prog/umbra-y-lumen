class_name Projectile
extends RefCounted
## Proyectil o zona de daño persistente (soles, olas de sombra, rayo del super).

var kind := "sun"                # sun | wave | beam | maw | net | hook | storm | rock | boulder | quake | pillar | colossus | soul | corpse | parade | flame | hoop | firework | phoenix | blast | strings | reel | spot | cone | card | dice | slots
var owner: Fighter
var roll := 0                    # lo que ha salido: cara del dado o premio de la tragaperras
var src := ""                    # movimiento que lo lanzó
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
var undead := false              # muerto de Osario: obedece su orden y se desvanece si lo golpean
var missed := false              # el rival lo ha esquivado con Tai Sabaki: ya no le da
var loosed := false              # ya ha recibido la orden de atacar
var chase := 0.0                 # mientras espera, sigue al rival a esta velocidad
var scale := 1.0
var dead := false
var dying := 0                   # frames de animación de disolución


func rect() -> Rect2:
	var x := pos.x + (box.position.x if facing > 0 else -box.position.x - box.size.x)
	return Rect2(x, pos.y + box.position.y, box.size.x, box.size.y)


func active() -> bool:
	return not dead and not missed and dying == 0 and hits_left > 0 and cooldown == 0 and age >= delay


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
	if chase > 0.0 and age < delay and not loosed:
		pos.x = move_toward(pos.x, owner.opp.pos.x, chase)
	if undead and owner.in_hitstun():
		kill()
	if tether and owner.state != Fighter.St.ATTACK:
		kill()
	if attached:
		pos.x = owner.pos.x
		if owner.state != Fighter.St.ATTACK:
			kill()
	if age >= life or absf(pos.x) > Match.WALL + 160 or pos.y > 10.0:
		kill()


## Orden de Osario: el ánima se lanza contra el rival y el cadáver salta de su fosa.
func obey(d: Dictionary) -> void:
	loosed = true
	src = "UO"
	hits_left = 1
	cooldown = 0
	hit = HitData.make(d[kind])
	if kind == "soul":
		var to := owner.opp.pos + Vector2(0, -105) - pos
		if to.length_squared() < 1.0:
			to = Vector2(facing, 0)
		vel = to.normalized() * 17.0
		facing = 1 if vel.x >= 0.0 else -1
		clashes = false
		delay = 0
		life = age + 60
	else:
		vel = Vector2.ZERO
		box = Rect2(-62, -250, 124, 250)
		delay = age + 7            # el suelo tiembla antes: se puede ver venir
		life = delay + 12


func kill() -> void:
	if dying == 0:
		dying = 1


func spend_hit() -> void:
	hits_left -= 1
	cooldown = hit_gap
	if hits_left <= 0 and not attached and not kind in ["maw", "storm", "slots"]:
		kill()
