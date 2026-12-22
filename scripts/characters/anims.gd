class_name Anims
extends RefCounted
## Construye las animaciones por poses clave.
##
## Una pose es un diccionario; lo que falte se toma de la pose idle:
##   hip  cadera respecto a los pies      lean  inclinación del torso (grados)
##   head giro de la cabeza               hoff  desplazamiento de la cabeza
##   ff/fb pie delantero / trasero        ffa/fba  ángulo de cada pie
##   hf/hb mano de la espada / la otra, respecto al hombro
##   sw   ángulo de la espada (0 delante, 90 abajo, -90 arriba)
##   sl   longitud aparente de la espada (escorzo)
##   grip 1 = la otra mano también agarra la espada
##   rot  giro de todo el cuerpo          sq    aplastar / estirar
##   face expresión: calm smug angry shout hurt ko happy
##
## Una animación es {"keys": [[frame, pose, ease], ...], "loop": n}
## eases: s suave · o frena al llegar · i acelera (latigazo) · h salto seco

static func full(base: Dictionary, d: Dictionary) -> Dictionary:
	var p := base.duplicate()
	p.merge(d, true)
	return p


## Ángulo equivalente a "a" más cercano a "ref", para no girar de más.
static func near(a: float, ref: float) -> float:
	return a + roundf((ref - a) / 360.0) * 360.0


## Ataque estándar: anticipación -> golpe -> seguimiento -> guardia.
static func attack(m: Move, base: Dictionary, rest: Dictionary,
		wind: Dictionary, strike: Dictionary, follow: Dictionary, mid := {}) -> Dictionary:
	var w := full(base, wind)
	var s := full(base, strike)
	var f := full(s, follow)
	var r := full(base, rest)
	r.sw = near(r.sw, f.sw)
	var keys: Array = [[maxi(1, int(m.startup * 0.5)), w, "o"]]
	if m.startup >= 8:
		keys.append([m.startup - 3, w, "s"])
	if not mid.is_empty():
		keys.append([m.startup - 1, full(w, mid), "i"])
	keys.append([m.startup, s, "i"])
	keys.append([m.startup + m.active + 2, f, "o"])
	keys.append([m.startup + m.active + int(m.recovery * 0.45), f, "s"])
	keys.append([m.total(), r, "s"])
	return {"keys": keys}


## Animaciones que comparten los dos personajes; "o" las retoca una a una.
static func common(b: Dictionary, o: Dictionary) -> Dictionary:
	var hip: Vector2 = b.hip
	var hy := hip.y
	var mk := func(id: String, d: Dictionary) -> Dictionary:
		var p := full(b, d)
		p.merge(o.get(id, {}), true)
		return p
	var hf: Vector2 = b.hf
	var hb: Vector2 = b.hb
	var a := {}
	a.idle = {"loop": 44, "keys": [
		[0, mk.call("idle", {}), "s"],
		[22, mk.call("idle", {"hip": hip + Vector2(1, 7), "sq": Vector2(1.03, 0.97),
			"hf": hf + Vector2(1, 4), "hb": hb + Vector2(0, 3), "hoff": Vector2(1, 3),
			"head": b.head + 2.0, "sw": b.sw + 3.0}), "s"],
		[44, mk.call("idle", {}), "s"]]}
	var walk := func(sgn: float) -> Dictionary:
		return {"loop": 28, "keys": [
			[0, mk.call("walk", {"ff": Vector2(38 * sgn, 0), "fb": Vector2(-34 * sgn, 0), "hip": Vector2(hip.x, hy + 5)}), "s"],
			[7, mk.call("walk", {"ff": Vector2(4, 0), "fb": Vector2(-6 * sgn, -24), "fba": 20.0, "hip": Vector2(hip.x, hy - 5)}), "s"],
			[14, mk.call("walk", {"ff": Vector2(-34 * sgn, 0), "fb": Vector2(38 * sgn, 0), "hip": Vector2(hip.x, hy + 5)}), "s"],
			[21, mk.call("walk", {"ff": Vector2(-2 * sgn, -24), "fb": Vector2(2, 0), "ffa": 20.0, "hip": Vector2(hip.x, hy - 5)}), "s"],
			[28, mk.call("walk", {"ff": Vector2(38 * sgn, 0), "fb": Vector2(-34 * sgn, 0), "hip": Vector2(hip.x, hy + 5)}), "s"]]}
	a.walk_f = walk.call(1.0)
	a.walk_b = walk.call(-1.0)
	a.run = {"loop": 18, "keys": [
		[0, mk.call("run", {"lean": 30.0, "ff": Vector2(58, -14), "ffa": -20.0, "fb": Vector2(-60, -26), "fba": 60.0, "hip": Vector2(6, hy - 2), "face": "angry"}), "s"],
		[5, mk.call("run", {"lean": 32.0, "ff": Vector2(6, 0), "fb": Vector2(-14, -48), "fba": 70.0, "hip": Vector2(6, hy + 8), "face": "angry"}), "s"],
		[9, mk.call("run", {"lean": 30.0, "ff": Vector2(-60, -26), "ffa": 60.0, "fb": Vector2(58, -14), "fba": -20.0, "hip": Vector2(6, hy - 2), "face": "angry"}), "s"],
		[14, mk.call("run", {"lean": 32.0, "ff": Vector2(-14, -48), "ffa": 70.0, "fb": Vector2(6, 0), "hip": Vector2(6, hy + 8), "face": "angry"}), "s"],
		[18, mk.call("run", {"lean": 30.0, "ff": Vector2(58, -14), "ffa": -20.0, "fb": Vector2(-60, -26), "fba": 60.0, "hip": Vector2(6, hy - 2), "face": "angry"}), "s"]]}
	a.skid = {"keys": [[2, mk.call("skid", {"lean": -14.0, "hip": Vector2(-14, hy + 14), "ff": Vector2(44, 0), "ffa": -18.0, "fb": Vector2(-34, 0)}), "o"], [14, mk.call("idle", {}), "s"]]}
	a.crouch = {"loop": 44, "keys": [
		[0, mk.call("crouch", {"hip": Vector2(-4, -42), "lean": 14.0, "ff": Vector2(40, 0), "fb": Vector2(-38, 0), "sq": Vector2(1.05, 0.95)}), "s"],
		[22, mk.call("crouch", {"hip": Vector2(-4, -39), "lean": 15.0, "ff": Vector2(40, 0), "fb": Vector2(-38, 0), "sq": Vector2(1.07, 0.93)}), "s"],
		[44, mk.call("crouch", {"hip": Vector2(-4, -42), "lean": 14.0, "ff": Vector2(40, 0), "fb": Vector2(-38, 0), "sq": Vector2(1.05, 0.95)}), "s"]]}
	a.prejump = {"keys": [[2, mk.call("prejump", {"hip": Vector2(0, -44), "lean": 18.0, "sq": Vector2(1.18, 0.82), "hb": Vector2(-44, 34)}), "o"]]}
	a.jump_up = {"keys": [
		[2, mk.call("jump_up", {"sq": Vector2(0.86, 1.16), "ff": Vector2(14, 12), "ffa": 50.0, "fb": Vector2(-14, 16), "fba": 60.0, "hb": Vector2(-30, 40)}), "o"],
		[14, mk.call("jump_up", {"ff": Vector2(30, -34), "ffa": 10.0, "fb": Vector2(-22, -8), "fba": 40.0, "hb": Vector2(-46, 0)}), "s"]]}
	a.jump_fall = {"keys": [
		[10, mk.call("jump_fall", {"ff": Vector2(26, -14), "ffa": 16.0, "fb": Vector2(-28, -26), "fba": 30.0, "hb": Vector2(-50, -34), "lean": 4.0}), "s"],
		[22, mk.call("jump_fall", {"sq": Vector2(0.94, 1.07), "ff": Vector2(20, 6), "ffa": 22.0, "fb": Vector2(-24, -6), "fba": 30.0, "hb": Vector2(-46, -50), "lean": 0.0}), "s"]]}
	a.airdash_f = {"keys": [[3, mk.call("airdash_f", {"rot": 34.0, "lean": 14.0, "head": -26.0, "sq": Vector2(0.92, 1.1), "ff": Vector2(-6, -6), "ffa": 60.0, "fb": Vector2(-34, 6), "fba": 70.0, "hb": Vector2(-52, 24), "face": "angry"}), "o"]]}
	a.airdash_b = {"keys": [[3, mk.call("airdash_b", {"rot": -22.0, "lean": -6.0, "head": 14.0, "ff": Vector2(34, -20), "ffa": -20.0, "fb": Vector2(4, -26), "hb": Vector2(40, -10)}), "o"]]}
	a.backdash = {"keys": [
		[2, mk.call("backdash", {"rot": -12.0, "lean": -8.0, "hip": Vector2(-6, hy + 2), "ff": Vector2(46, -16), "ffa": -24.0, "fb": Vector2(-8, -18)}), "o"],
		[14, mk.call("backdash", {"rot": -6.0, "lean": 4.0, "hip": Vector2(-4, hy + 14), "ff": Vector2(40, 0), "fb": Vector2(-36, 0)}), "s"],
		[20, mk.call("idle", {}), "s"]]}
	a.land = {"keys": [[1, mk.call("land", {"hip": Vector2(0, -52), "sq": Vector2(1.2, 0.8), "lean": 14.0, "ff": Vector2(38, 0), "fb": Vector2(-36, 0)}), "h"], [9, mk.call("idle", {}), "s"]]}
	a.block_stand = {"keys": [[1, mk.call("block", {"lean": -12.0, "hip": Vector2(-10, hy + 6), "ff": Vector2(34, 0), "fb": Vector2(-44, 0), "face": "angry"}), "h"]]}
	a.block_crouch = {"keys": [[1, mk.call("block", {"lean": -4.0, "hip": Vector2(-10, -40), "ff": Vector2(38, 0), "fb": Vector2(-44, 0), "face": "angry"}), "h"]]}
	a.block_air = {"keys": [[1, mk.call("block", {"lean": -8.0, "ff": Vector2(34, -34), "fb": Vector2(6, -22), "face": "angry"}), "h"]]}
	a.hurt = {"keys": [
		[1, mk.call("hurt", {"lean": -26.0, "head": -22.0, "hoff": Vector2(-12, 4), "hip": Vector2(4, hy + 4), "ff": Vector2(34, 0), "ffa": -10.0, "fb": Vector2(-36, 0), "hb": Vector2(36, 24), "face": "hurt", "sq": Vector2(1.08, 0.93)}), "h"],
		[8, mk.call("hurt", {"lean": -16.0, "head": -10.0, "hoff": Vector2(-5, 2), "hip": Vector2(0, hy + 8), "ff": Vector2(34, 0), "fb": Vector2(-36, 0), "hb": Vector2(30, 34), "face": "hurt"}), "o"],
		[20, mk.call("idle", {"face": "hurt"}), "s"]]}
	a.hurt_low = {"keys": [
		[1, mk.call("hurt", {"lean": 34.0, "head": 24.0, "hoff": Vector2(8, 6), "hip": Vector2(-12, -44), "ff": Vector2(34, 0), "fb": Vector2(-36, 0), "hb": Vector2(4, 46), "face": "hurt"}), "h"],
		[16, mk.call("hurt", {"lean": 18.0, "head": 8.0, "hip": Vector2(-6, -44), "ff": Vector2(38, 0), "fb": Vector2(-38, 0), "hb": Vector2(10, 40), "face": "hurt"}), "o"]]}
	a.air_hurt = {"keys": [
		[1, mk.call("air_hurt", {"rot": -38.0, "lean": -18.0, "head": -20.0, "ff": Vector2(44, -30), "ffa": -40.0, "fb": Vector2(24, -10), "fba": -30.0, "hb": Vector2(40, -30), "face": "hurt"}), "h"],
		[18, mk.call("air_hurt", {"rot": -78.0, "lean": -10.0, "head": -10.0, "ff": Vector2(34, -20), "ffa": -30.0, "fb": Vector2(6, -4), "hb": Vector2(44, -44), "face": "hurt"}), "s"]]}
	a.down = {"keys": [
		[1, mk.call("down", {"rot": -90.0, "hip": Vector2(-10, -34), "lean": 0.0, "ff": Vector2(-14, 48), "ffa": 0.0, "fb": Vector2(8, 44), "sq": Vector2(0.8, 1.12), "hb": Vector2(-30, -34), "face": "ko"}), "h"],
		[6, mk.call("down", {"rot": -90.0, "hip": Vector2(-10, -36), "lean": 0.0, "ff": Vector2(-14, 46), "ffa": 0.0, "fb": Vector2(8, 40), "hb": Vector2(-26, -30), "face": "ko"}), "o"]]}
	a.wakeup = {"keys": [
		[6, mk.call("wakeup", {"rot": -20.0, "hip": Vector2(-14, -34), "lean": 30.0, "ff": Vector2(34, 0), "fb": Vector2(-34, 0), "face": "angry"}), "s"],
		[16, mk.call("idle", {"face": "angry"}), "s"]]}
	a.tech = {"keys": [
		[5, mk.call("tech", {"rot": -180.0, "hip": Vector2(0, -80), "ff": Vector2(24, -44), "fb": Vector2(-6, -46), "lean": 26.0}), "s"],
		[13, mk.call("tech", {"rot": -360.0, "hip": Vector2(0, -80), "ff": Vector2(24, -26), "fb": Vector2(-18, -20), "lean": 10.0}), "s"]]}
	a.thrown = {"keys": [
		[2, mk.call("air_hurt", {"lean": -10.0, "head": 14.0, "hip": Vector2(0, hy - 14), "ff": Vector2(16, -12), "ffa": 40.0, "fb": Vector2(-14, -6), "fba": 40.0, "hb": Vector2(26, -20), "face": "hurt"}), "o"],
		[24, mk.call("air_hurt", {"rot": -60.0, "lean": -10.0, "ff": Vector2(26, -22), "fb": Vector2(4, -10), "hb": Vector2(40, -40), "face": "hurt"}), "s"]]}
	a.grab = {"keys": [
		[2, mk.call("grab", {"lean": 14.0, "hb": Vector2(84, -14), "face": "angry"}), "o"],
		[10, mk.call("grab", {"lean": 6.0, "hb": Vector2(70, -26), "hip": Vector2(-6, hy + 6), "face": "angry"}), "s"],
		[16, mk.call("grab", {"lean": -16.0, "hb": Vector2(20, -84), "hip": Vector2(-6, hy - 6), "face": "shout"}), "s"],
		[24, mk.call("grab", {"lean": 32.0, "hb": Vector2(78, 26), "hip": Vector2(14, hy + 12), "ff": Vector2(48, 0), "face": "shout"}), "i"],
		[42, mk.call("idle", {}), "s"]]}
	a.win = {"keys": [[14, mk.call("win", {"face": "happy"}), "s"], [30, mk.call("win", {"face": "happy", "sq": Vector2(1.03, 0.97)}), "s"], [46, mk.call("win", {"face": "happy"}), "s"]]}
	a.intro = {"keys": [[1, mk.call("intro", {}), "h"], [60, mk.call("intro", {}), "s"], [84, mk.call("idle", {}), "s"], [130, mk.call("idle", {}), "s"]]}
	return a
