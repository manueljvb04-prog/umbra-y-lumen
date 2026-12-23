class_name Periodico
extends Control
## La Gaceta del Celuloide: portada con titular, foto y crónica. Entra girando, como en las
## películas antiguas. Los textos los escribe Prensa.

const W := 860.0
const H := 650.0
const BLACK := Color("241c1e")
const GREY := Color("6d6058")

var menu: Menu
var news := {}
var quote := ""
var number := 1
var date := ""
var age := 0
var photo := Photo.new()


## La foto va en su propia hoja: así se recorta a su marco y se imprime en grises.
class Photo extends Control:
	func _draw() -> void:
		get_parent()._photo(Rect2(Vector2.ZERO, size))


func _init() -> void:
	size = Vector2(W, H)
	pivot_offset = size / 2.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	photo.position = Vector2(30, 244)
	photo.size = Vector2(452, 262)
	photo.clip_contents = true
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gray := ShaderMaterial.new()
	gray.shader = load("res://shaders/gris.gdshader")
	photo.material = gray
	add_child(photo)


func show_news(n: Dictionary, line: String) -> void:
	news = n
	quote = line
	number = maxi(1, Trofeos.number("combates"))
	date = Hemeroteca.today()
	age = 0
	Sfx.play("whip", 0.8, -4.0)


## Una portada del archivo, ya abierta sobre la mesa.
func open_old(h: Hemeroteca) -> void:
	news = h.news
	quote = h.quote
	number = h.number
	date = h.date
	age = 14
	queue_redraw()


func step(on: bool, center: Vector2) -> void:
	visible = on and not news.is_empty()
	if not visible: return
	age += 1
	var u := clampf(age / 26.0, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - u, 3.0)
	scale = Vector2.ONE * (maxf(0.02, e) if not Acceso.still() else lerpf(0.94, 1.0, e))
	rotation = lerpf(-TAU * 2.0, -0.022, e) if not Acceso.still() else -0.022
	position = center - size / 2.0
	if age == 24: Sfx.play("land", 0.9)
	if age % 8 == 1 or age < 3: queue_redraw()


func _para(at: Vector2, s: String, w: float, size_: int, col := BLACK, lines := -1) -> float:
	var f := Ink.body()
	draw_multiline_string(f, at + Vector2(0, f.get_ascent(size_)), s, HORIZONTAL_ALIGNMENT_LEFT, w, size_, lines, col)
	return f.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, w, size_, lines).y


func _rule(y: float, w := 2.0) -> void:
	draw_line(Vector2(26, y), Vector2(W - 26, y), BLACK, w)


func _draw() -> void:
	if news.is_empty(): return
	draw_rect(Rect2(10, 14, W, H), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(0, 0, W, H), Color("ece2c6"))
	var grief: bool = news.facts.has("tower")
	if grief: draw_rect(Rect2(9, 9, W - 18, H - 18), BLACK, false, 7.0)      # edición de luto
	# Papel viejo
	for i in 60: Ink.dot(self, Vector2(W * Ink.noise(i * 3), H * Ink.noise(i * 7 + 1)), 1.0 + 2.5 * Ink.noise(i), Color(0.5, 0.4, 0.25, 0.1))
	draw_line(Vector2(0, H / 2.0), Vector2(W, H / 2.0), Color(0.4, 0.32, 0.2, 0.18), 3.0)
	Ink.text_center(self, Vector2(W / 2.0, 56), "LA GACETA DEL CELULOIDE", 43, BLACK, 0)
	_rule(68, 4.0)
	Ink.text(self, Vector2(30, 87), "N.º %d  ·  %s" % [number, date], 15, BLACK, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
	Ink.text_center(self, Vector2(W / 2.0, 87), "Edición de luto" if grief else "Diario de golpes y sucesos", 15, BLACK, 0, Ink.body())
	Ink.text_right(self, Vector2(W - 30, 87), "Precio: dos dientes", 15, BLACK, 0, Ink.body())
	_rule(95)
	# Titular, en una o dos líneas
	var f := Ink.display()
	var size_ := 54
	# Mejor en una línea si no queda pequeño
	while size_ > 40 and f.get_string_size(news.headline, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x > W - 64: size_ -= 1
	if f.get_string_size(news.headline, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x > W - 64: size_ = 54
	while size_ > 26 and f.get_multiline_string_size(news.headline, HORIZONTAL_ALIGNMENT_CENTER, W - 60, size_).y > 118.0: size_ -= 2
	var hh := f.get_multiline_string_size(news.headline, HORIZONTAL_ALIGNMENT_CENTER, W - 60, size_).y
	draw_multiline_string(f, Vector2(30, 163 - hh / 2.0 + f.get_ascent(size_)), news.headline, HORIZONTAL_ALIGNMENT_CENTER, W - 60, size_, -1, BLACK)
	_rule(230)
	photo.queue_redraw()
	var facts: Dictionary = news.facts
	draw_rect(Rect2(28, 242, 456, 266), BLACK, false, 4.0)
	var cap := "Foto: el momento exacto en que dejó de tener gracia." if facts.winner < 0 else "%s posa ante lo que queda de %s." % [Prensa.NAME[facts.g], Prensa.NAME[facts.p]]
	if grief: cap = "%s, en el momento de bajarse." % Prensa.NAME[facts.p] if facts.tower.quit else "D. E. P. %s, tal y como llegó a la acera." % Prensa.NAME[facts.p]
	Ink.text(self, Vector2(30, 522), cap, 13, GREY, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
	# Crónica
	var x := 504.0
	var w := W - x - 30.0
	var y := 242.0
	y += _para(Vector2(x, y), news.lead, w, 21) + 9.0
	if news.color != "": y += _para(Vector2(x, y), news.color, w, 18) + 7.0
	y += _para(Vector2(x, y), news.coda, w, 18, Color("463a36")) + 6.0
	_rule(530)
	# Pie: declaraciones, cifras y anuncios
	var cols := [30.0, 326.0, 590.0]
	for cx: float in [cols[1] - 14.0, cols[2] - 14.0]: draw_line(Vector2(cx, 540), Vector2(cx, H - 18), BLACK, 1.5)
	_label(Vector2(cols[0], 556), "DECLARACIONES" if quote != "" else "EL TIEMPO")
	_para(Vector2(cols[0], 562), "«%s»" % quote if quote != "" else news.weather, 266.0, 16, BLACK, 4)
	_label(Vector2(cols[1], 556), "LAS CIFRAS")
	var rows := ["Marcador: %d a %d" % [facts.score[0], facts.score[1]], "Duración: %s" % Arcade.clock(int(facts.total) * 60), "Mejor combo: %d golpes" % facts.combo, "Mayor paliza: %d de daño" % facts.damage]
	if grief: rows = ["Piso: %d" % facts.tower.floor, "Rivales vencidos: %d" % facts.score[0], "Tiempo peleando: %s" % Arcade.clock(int(facts.total) * 60), "Mejor combo: %d golpe%s" % [facts.combo, "" if facts.combo == 1 else "s"]]
	for i in rows.size(): Ink.text(self, Vector2(cols[1], 579 + i * 18), rows[i], 15, BLACK, HORIZONTAL_ALIGNMENT_LEFT, -1, 0, Ink.body())
	if grief:
		# Lo que llevaba en los bolsillos
		_label(Vector2(cols[2], 556), "LLEVABA ENCIMA")
		var bag: Dictionary = facts.tower.perks
		if bag.is_empty(): _para(Vector2(cols[2], 562), "Nada. Ni las llaves.", 240.0, 15)
		var n := 0
		for id: String in bag:
			if Torre.PERKS.has(id) and n < 16:
				Iconos.badge(self, id, bag[id], Vector2(cols[2] + 13 + (n % 8) * 30, 580 + (n / 8) * 32), 0.36)
				n += 1
		return
	var ad: Array = news.ads[0]
	_label(Vector2(cols[2], 556), "ANUNCIOS")
	var ay := 562.0 + _para(Vector2(cols[2], 562), "%s: %s" % ad, 240.0, 15, BLACK, 3)
	if ay < 602.0: _para(Vector2(cols[2], ay + 3), "%s: %s" % news.ads[1], 240.0, 15, GREY, 2)


func _label(at: Vector2, s: String) -> void:
	Ink.text(self, at, s, 15, Color("8c2636"), HORIZONTAL_ALIGNMENT_LEFT, -1, 0)


## La foto: quien gana celebrando y quien pierde en el suelo, en blanco y negro.
func _photo(r: Rect2) -> void:
	var c_ := photo
	c_.draw_rect(r, Color("b9ae98"))
	var c := r.position + Vector2(r.size.x * 0.36, r.size.y * 0.62)
	for i in 18:
		# Rayos, recortados al marco
		var ray := PackedVector2Array([c, c + Vector2.from_angle(TAU * i / 18.0) * 700.0, c + Vector2.from_angle(TAU * (i + 0.5) / 18.0) * 700.0])
		for p: PackedVector2Array in Geometry2D.intersect_polygons(ray, PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)])):
			c_.draw_colored_polygon(p, Color("cfc5af"))
	c_.draw_rect(Rect2(r.position + Vector2(0, r.size.y - 44), Vector2(r.size.x, 44)), Color("847a6c"))
	var facts: Dictionary = news.facts
	var foot := r.end.y - 26.0
	var draw_: bool = facts.winner < 0
	if draw_:
		menu.actor(facts.g, Vector2(r.position.x + 210, foot + 4), 1, 0.72, "down", Paletas.SILENT, c_, 20.0)
		menu.actor(facts.p, Vector2(r.position.x + 250, foot - 8), -1, 0.72, "down", Paletas.SILENT, c_, 20.0)
	else:
		menu.actor(facts.p, Vector2(r.position.x + 296, foot + 6), -1, {"umbra": 0.55, "lumen": 0.6}.get(facts.p, 0.74), "down", Paletas.SILENT, c_, 20.0)
		menu.actor(facts.g, Vector2(r.position.x + 130, foot), 1, 0.95 if not facts.g in ["lumen", "umbra", "toki", "morvane"] else 0.78, "win", Paletas.SILENT, c_, 46.0)
