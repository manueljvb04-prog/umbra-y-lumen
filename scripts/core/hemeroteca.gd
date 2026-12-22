class_name Hemeroteca
extends RefCounted
## El archivo de portadas de La Gaceta. Se guardan solas las KEEP últimas; las recortadas
## (favoritas) no se borran nunca.

const KEEP := 30
const EXT := ".gac"

var id := ""
var news := {}
var quote := ""
var number := 1
var date := ""
var fav := false


static func folder() -> String:
	return "user://portadas" if Prefs.enabled else OS.get_temp_dir().path_join("umbra_lumen_portadas_%d" % OS.get_process_id())


## Carpeta de las imágenes exportadas: la de Imágenes del ordenador.
static func album() -> String:
	return OS.get_system_dir(OS.SYSTEM_DIR_PICTURES).path_join("Umbra y Lumen") if Prefs.enabled else folder()


static func today() -> String:
	var d := Time.get_date_dict_from_system()
	return "%d-%d-%d" % [d.day, d.month, d.year]


static func archive(news_: Dictionary, quote_: String, number_: int) -> Hemeroteca:
	var h := Hemeroteca.new()
	h.news = news_
	h.quote = quote_
	h.number = number_
	h.date = today()
	h.id = "%d_%03d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_msec() % 1000]
	h.save()
	var loose := list().filter(func(q: Hemeroteca) -> bool: return not q.fav)
	for q: Hemeroteca in loose.slice(KEEP): DirAccess.remove_absolute(folder().path_join(q.id + EXT))
	return h


func save() -> void:
	DirAccess.make_dir_recursive_absolute(folder())
	var f := FileAccess.open(folder().path_join(id + EXT), FileAccess.WRITE)
	if f: f.store_var({"news": news, "quote": quote, "number": number, "date": date, "fav": fav})


static func list() -> Array:
	var out: Array = []
	var names := Array(DirAccess.get_files_at(folder())) if DirAccess.dir_exists_absolute(folder()) else []
	names.sort()
	names.reverse()
	for n: String in names:
		if not n.ends_with(EXT): continue
		var f := FileAccess.open(folder().path_join(n), FileAccess.READ)
		var d: Variant = f.get_var() if f else null
		if not d is Dictionary or not d.get("news", {}).has("facts"): continue
		var h := Hemeroteca.new()
		h.id = n.trim_suffix(EXT)
		h.news = d.news
		h.quote = d.quote
		h.number = d.number
		h.date = d.date
		h.fav = d.fav
		out.append(h)
	return out


func toggle_fav() -> void:
	fav = not fav
	save()


## Nombre libre para la imagen, sin pisar ninguna anterior.
static func image_path(number_: int) -> String:
	DirAccess.make_dir_recursive_absolute(album())
	var base := album().path_join("Gaceta %d" % number_)
	var path := base + ".png"
	var n := 2
	while FileAccess.file_exists(path):
		path = "%s (%d).png" % [base, n]
		n += 1
	return path
