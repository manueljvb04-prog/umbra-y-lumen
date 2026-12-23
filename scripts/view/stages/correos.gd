extends Stage
## Central de Correos: la casa de Misiva. Un muro de casilleros, tubos neumáticos por los que
## vuelan las cápsulas, una cinta de paquetes y empleados que sellan al compás de la música.

const WOOD := Color("b8946a")
const BRASS := Color("d9bd7c")
const TEAL := Color("8fb0a8")
var roll := 0.0                  # lo que ha corrido la cinta


func build() -> void:
	haze = Color("e6d9bd")
	layer(0.92, _wall)
	layer(0.86, _window)
	layer(0.8, _clock, 6)
	layer(0.7, _holes)
	layer(0.7, _tubes, 2)
	layer(0.55, _belt, 2)
	layer(0.4, _clerks, 3)
	layer(0.0, _floor)
	layer(0.0, _papers, 2)


func _wall(c: Layer) -> void:
	grad(c, -1900, -200, Color("8f9c8c"), Color("d9cfae"))
	grad(c, -200, 700, Color("d9cfae"), Color("d9cfae"))
	for i in range(-14, 15): c.draw_line(Vector2(i * 110, -1900), Vector2(i * 110, 0), Color(1, 1, 0.9, 0.10), 26.0)
	glow(c, Vector2(0, -430), Vector2(820, 420), Color(1.0, 0.96, 0.8, 0.5))


## Un ventanal con el biplano del correo aéreo cruzando a lo lejos.
func _window(c: Layer) -> void:
	for x: float in [-560.0, 560.0]:
		c.draw_colored_polygon(Ink.ellipse_points(Vector2(x, -470), Vector2(172, 172), 30), Color("8a7a5e"))
		c.draw_rect(Rect2(x - 172, -470, 344, 220), Color("8a7a5e"))
		c.draw_colored_polygon(Ink.ellipse_points(Vector2(x, -470), Vector2(158, 158), 30), Color("bfd9dc"))
		c.draw_rect(Rect2(x - 158, -470, 316, 206), Color("cfe2dc"))
		cloud(c, Vector2(x - 50, -420), 0.62, Color("f2f5ea"))
		cloud(c, Vector2(x + 80, -520), 0.5, Color("e6efe6"))
		for k in 3: c.draw_line(Vector2(x - 80 + k * 80, -610), Vector2(x - 80 + k * 80, -264), Color("8a7a5e"), 7.0)
		for y: float in [-470.0, -366.0]: c.draw_line(Vector2(x - 158, y), Vector2(x + 158, y), Color("8a7a5e"), 7.0)


func _clock(c: Layer) -> void:
	var o := Vector2(0, -520)
	Ink.disc(c, o, Vector2(128, 128), Color("8a7450"))
	Ink.disc(c, o, Vector2(119, 119), BRASS)
	Ink.disc(c, o, Vector2(103, 103), Color("f7f0da"))
	for i in 12:
		var d := Vector2.from_angle(TAU * i / 12.0)
		c.draw_line(o + d * (80.0 if i % 3 else 72.0), o + d * 92.0, Color("6a5a48"), 7.0 if i % 3 == 0 else 4.0)
	# Siempre van cinco minutos tarde
	c.draw_line(o, o + Vector2.from_angle(-PI / 2 + clock * 0.0006) * 52.0, Color("5a4a40"), 10.0)
	c.draw_line(o, o + Vector2.from_angle(-PI / 2 - 0.5 + clock * 0.007) * 78.0, Color("5a4a40"), 7.0)
	c.draw_line(o, o + Vector2.from_angle(-PI / 2 + floorf(clock / 60.0) * TAU / 60.0) * 84.0, Color("c0564a"), 3.0)
	Ink.disc(c, o, Vector2(9, 9), Color("5a4a40"))
	Ink.text_center(c, o + Vector2(0, 176), "CORREOS", 46, Color("8a7450"), 0)


func _holes(c: Layer) -> void:
	# Casilleros: cada hueco con sus cartas
	c.draw_rect(Rect2(-1700, -322, 3400, 300), WOOD.darkened(0.22))
	for i in range(-22, 22):
		for r in 4:
			var x := i * 74.0
			var y := -312.0 + r * 70.0
			c.draw_rect(Rect2(x + 4, y, 66, 62), Color("7d6146"))
			c.draw_rect(Rect2(x + 4, y, 66, 11), Color("6a5038"))
			var n := int(4.9 * Ink.noise(i * 13 + r * 5))
			for k in n:
				var h := 28.0 + 18.0 * Ink.noise(i * 3 + r * 7 + k)
				c.draw_rect(Rect2(x + 10 + k * 12, y + 62 - h, 10, h), [Color("f3ead2"), Color("dfe6e2"), Color("ecd6b0"), Color("d9b4a4")][(i + r + k) & 3])
			c.draw_rect(Rect2(x + 24, y + 55, 26, 9), BRASS)
	c.draw_line(Vector2(-1700, -326), Vector2(1700, -326), WOOD.lightened(0.12), 12.0)


## Tubos neumáticos: las cápsulas pasan silbando.
func _tubes(c: Layer) -> void:
	for q: Array in [[-640.0, 0.9], [-668.0, -1.3]]:
		c.draw_line(Vector2(-1700, q[0]), Vector2(1700, q[0]), Color("9a8658"), 24.0)
		c.draw_line(Vector2(-1700, q[0] - 1), Vector2(1700, q[0] - 1), Color(0.86, 0.93, 0.9, 0.85), 16.0)
		for k in 3:
			var x := fposmod(clock * 11.0 * float(q[1]) + k * 1150.0, 3400.0) - 1700.0
			c.draw_rect(Rect2(x - 26, q[0] - 8, 52, 14), Color("c0665a"))
			c.draw_rect(Rect2(x - 26, q[0] - 8, 8, 14), BRASS)
			c.draw_rect(Rect2(x + 18, q[0] - 8, 8, 14), BRASS)
	for i in range(-7, 8):
		var x := i * 240.0
		c.draw_rect(Rect2(x - 7, -690, 14, 66), BRASS)
	for s: float in [-1.0, 1.0]:
		c.draw_line(Vector2(s * 330, -652), Vector2(s * 330, -330), Color("9a8658"), 24.0)
		c.draw_line(Vector2(s * 330, -652), Vector2(s * 330, -330), Color(0.86, 0.93, 0.9, 0.85), 16.0)
		var y := -640.0 + fposmod(clock * 9.0 + s * 200.0, 1100.0)
		if y < -346.0: c.draw_rect(Rect2(s * 330 - 7, y - 22, 14, 44), Color("c0665a"))


## Cinta transportadora con paquetes de todos los tamaños.
func _belt(c: Layer) -> void:
	c.draw_rect(Rect2(-1700, -78, 3400, 16), Color("6f7a78"))
	c.draw_rect(Rect2(-1700, -64, 3400, 22), Color("8a9692"))
	for i in range(-24, 25):
		var o := Vector2(i * 70.0, -53)
		Ink.disc(c, o, Vector2(9, 9), Color("5f6a68"))
		c.draw_line(o, o + Vector2.from_angle(roll * 0.06) * 8.0, Color("aeb8b2"), 3.0)
	for i in 14:
		var x := fposmod(i * 250.0 + roll, 3500.0) - 1750.0
		var w := 46.0 + 40.0 * Ink.noise(i * 3)
		var h := 34.0 + 42.0 * Ink.noise(i * 5)
		var col: Color = [Color("c8a070"), Color("b98f62"), Color("d6b88a")][i % 3]
		var bump := 2.0 * absf(sin(clock * 0.12 + i)) + 13.0 * jolt * Ink.noise(i * 7)
		box(c, x - w / 2, -78 - h - bump, w, h, col, 3.0, 0.28)
		var rib: Color = [Color("b8605a"), Color("6f93b0"), Color("7fa070")][(i * 2) % 3]
		c.draw_line(Vector2(x, -78 - h - bump), Vector2(x, -78 - bump), rib, 6.0)
		c.draw_line(Vector2(x - w / 2, -78 - h / 2 - bump), Vector2(x + w / 2, -78 - h / 2 - bump), rib, 6.0)


## Empleados tras el mostrador: el sello baja en cada golpe de la canción.
func _clerks(c: Layer) -> void:
	c.draw_rect(Rect2(-1700, -44, 3400, 50), WOOD.darkened(0.1))
	c.draw_line(Vector2(-1700, -46), Vector2(1700, -46), WOOD.lightened(0.15), 9.0)
	for i in range(-6, 7):
		var x := i * 205.0 + 60.0
		if i == 0: continue
		var b := fposmod(beat() + 0.5 * (i & 1), 1.0)
		var up := 26.0 * (1.0 - pow(1.0 - b, 2.0)) if b < 0.72 else 26.0 * (1.0 - (b - 0.72) / 0.28)
		var col := TEAL.darkened(0.18 + 0.12 * Ink.noise(i * 7))
		round_form(c, [Vector2(x - 32, -46), Vector2(x - 28, -106), Vector2(x - 12, -120), Vector2(x + 12, -120), Vector2(x + 28, -106), Vector2(x + 32, -46)], col, 0.0)
		Ink.disc(c, Vector2(x, -140), Vector2(19, 21), Color("d8b594").darkened(0.12))
		c.draw_colored_polygon(PackedVector2Array([Vector2(x - 22, -148), Vector2(x + 30, -148), Vector2(x + 18, -154), Vector2(x + 16, -166), Vector2(x - 20, -166)]), col.darkened(0.25))
		var h := Vector2(x + 38, -66 - up)
		c.draw_line(Vector2(x + 24, -102), h, col.lightened(0.08), 13.0)
		c.draw_rect(Rect2(h - Vector2(5, 0), Vector2(10, 14)), Color("8a5a38"))
		c.draw_rect(Rect2(h + Vector2(-13, 12), Vector2(26, 8)), Color("b8605a"))
		for k in 3: c.draw_rect(Rect2(x - 62 + k * 3, -54 - k * 5, 34, 5), Color("f3ead2") if k % 2 else Color("e2d4b4"))
	# Rótulos de ventanilla
	for q: Array in [[-690.0, "SELLOS"], [-285.0, "GIROS"], [285.0, "RECLAMACIONES"], [720.0, "CERRADO" if dull < BORED else "VUELVA MAÑANA"]]:
		var w := 34.0 + 17.0 * String(q[1]).length()
		box(c, q[0] - w / 2, -236, w, 36, Color("f1e6c8"), 3.0, 0.4)
		Ink.text_center(c, Vector2(q[0], -210), q[1], 22, Color("6a5648"), 0)
		for s: float in [-1.0, 1.0]: c.draw_line(Vector2(q[0] + s * w * 0.35, -236), Vector2(q[0] + s * w * 0.35, -330), Color("9a8658"), 3.0)


func _floor(c: Layer) -> void:
	ground(c, Color("b9ab8c"), Color("80785f"))
	tiles(c, 150, Color(0.36, 0.33, 0.26, 0.28), Color(0.25, 0.36, 0.35, 0.22), func(i: int, r: int) -> bool: return posmod(i + r, 2) == 0)
	c.draw_line(Vector2(-2200, -33), Vector2(2200, -33), BRASS, 5.0)
	# Buzones de latón a los lados
	for s: float in [-1.0, 1.0]:
		var x := s * 1120.0
		box(c, x - 110, -1700, 220, 1706, Color("9c5a4c"), 4, 0.3)
		for k in 4:
			var y := -190.0 - k * 330.0
			box(c, x - 76, y - 40, 152, 34, Color("4a302c"), 5, 0.4)
			c.draw_rect(Rect2(x - 86, y - 56, 172, 15), BRASS)
			Ink.text_center(c, Vector2(x, y + 60), ["CIUDAD", "MUNDO", "URGENTE", "AMOR"][k], 30, BRASS, 0)


## Papeles que se escapan de vez en cuando.
func _papers(c: Layer) -> void:
	for i in 7:
		var life := fposmod(clock * 0.0035 + Ink.noise(i * 5), 1.0)
		var seed_ := i * 7 + int(clock * 0.0035 + Ink.noise(i * 5))
		var at := Vector2(-900 + 1800 * Ink.noise(seed_) + 60.0 * sin(life * 9.0 + i), -620 + 600 * life)
		var x := Transform2D(sin(life * 11.0 + i) * 0.8, Vector2(1, 0.35 + 0.65 * absf(cos(life * 8.0 + i))), 0.0, at)
		c.draw_colored_polygon(x * PackedVector2Array([Vector2(-13, -9), Vector2(13, -9), Vector2(13, 9), Vector2(-13, 9)]), Color(0.99, 0.96, 0.88, 0.75 * minf(1.0, 6.0 * minf(life, 1.0 - life))))


func _on(e: Dictionary) -> void:
	if (e.type == "hit" and (e.level >= 4 or e.combo >= 5) and bits.size() < 50) or e.type == "super_flash":
		# Se les vuelan los papeles del mostrador
		for i in 9: toss({"kind": "paper", "pos": Vector2(e.pos.x + randf_range(-380, 380), randf_range(-130, -70)), "vel": Vector2(randf_range(-4, 4), randf_range(-10, -4)), "grav": 0.12, "life": randi_range(70, 130), "size": randf_range(9, 14), "col": [Color("f8f1dc"), Color("e6dcc2"), Color("d9e2de")][i % 3], "floor": randf_range(-24, 20), "bounce": 0.0})


func _alive() -> void:
	roll += 1.5 + 7.0 * thrill
	# Al acabar, los tubos se atascan y llueve correspondencia
	if party > 0 and party < 190 and party % 3 == 0: toss({"kind": "paper", "pos": Vector2((330.0 if party % 2 else -330.0) + randf_range(-20, 20), -620), "vel": Vector2(randf_range(-9, 9), randf_range(-3, 3)), "grav": 0.13, "life": 170, "size": 13.0, "col": Color("f8f1dc"), "floor": randf_range(-20, 40), "bounce": 0.0})
