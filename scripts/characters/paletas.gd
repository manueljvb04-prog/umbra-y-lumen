class_name Paletas
extends RefCounted
## Colores extra de cada personaje. Las dos primeras paletas viven en su ficha; aquí van
## tres más y "Cine Mudo", que se calcula sola. Basta con dar los tonos principales: los
## brillos y las sombras salen de ellos.

const COUNT := 7
const GOLD := COUNT - 1          # premio por terminar el Arcade
const SILENT := COUNT - 2
const NAMES := {
	"aurelio": ["Alba", "Bosque", "Caballero Negro", "Escarcha", "Amapola"],
	"morvane": ["Penumbra", "Brasa", "Veneno", "Espectro", "Rey Dorado"],
	"salitre": ["Marejada", "Ribera", "Capitán Rojo", "Abisal", "Domingo"],
	"voltia": ["Cromo", "Fucsia", "Neón", "Magma", "Lavanda"],
	"toki": ["Basalto", "Musgo", "Obsidiana", "Arenisca", "Jade"],
	"osario": ["Sepulcro", "Sangre", "Obispo", "Nevada", "Carroña"],
	"flambe": ["Pista Central", "Fuego Azul", "Bufón", "Rosa Eléctrico", "Blanco y Oro"],
	"kaze": ["Blanco", "Sombra", "Medianoche", "Tigre", "Cerezo"],
	"fortuna": ["Medianoche", "Tapete", "As de Picas", "Diamante", "Neón Rosa"],
	"misiva": ["Correo Azul", "Buzón Rojo", "Certificada", "Vía Aérea", "Recuerdo Rosa"],
	"proyec": ["Estreno", "Reestreno", "Terciopelo", "Aurora", "Fósforo"],
	"filomena": ["Gala", "Entreacto", "Viuda", "Primavera", "Zarina"],
}
const EXTRA := {
	"aurelio": [
		{"skin": "e0c2a0", "hair": "2a2630", "cloth": "3a2030", "plate": "4a4652", "trim": "c23a4a", "cape": "1f1b26", "glow": "ff8a6a", "gem": "e03a3a", "steel": "b8bcc8", "glove": "8a8694", "boot": "1f1a20"},
		{"skin": "efd9cc", "hair": "cfe2ee", "cloth": "3f6a94", "plate": "e6f0f5", "trim": "7fb2d0", "cape": "2f5f8f", "glow": "bfe8ff", "gem": "4fb3e0", "steel": "e2eef4", "glove": "ffffff", "boot": "33475e"},
		{"skin": "c9966e", "hair": "7a2f22", "cloth": "8a3a2c", "plate": "e8a83a", "trim": "f6dc90", "cape": "d9502f", "glow": "ffc07a", "gem": "3a7a5a", "steel": "dcd8cc", "glove": "f3ead6", "boot": "5e2c20"}],
	"morvane": [
		{"skin": "10180f", "hair": "a8b884", "cloth": "2c4a2a", "plate": "3f4a3c", "trim": "8aa030", "cape": "2f5a2c", "glow": "9be04a", "gem": "e8e03a", "steel": "566052", "glove": "4a5744", "boot": "26301f"},
		{"skin": "1a2230", "hair": "dfe8f0", "cloth": "5a7a94", "plate": "9fb0c0", "trim": "5fd0e0", "cape": "3f6078", "glow": "8af0ff", "gem": "ffffff", "steel": "b0c0cc", "glove": "a9bac8", "boot": "5a6c7c"},
		{"skin": "1c1410", "hair": "f0e0b0", "cloth": "6a2a3a", "plate": "b08a3a", "trim": "e8c860", "cape": "8a2438", "glow": "ffb84a", "gem": "e8503a", "steel": "d0b060", "glove": "c09a48", "boot": "5a4020"}],
	"salitre": [
		{"skin": "e0ac86", "hair": "3a2c2c", "cloth": "8a2f2c", "plate": "efe6d2", "plate_lo": "8a2f2c", "trim": "e0b04a", "cape": "2a2a33", "glow": "ffb27a", "gem": "3f7fa8", "steel": "8a8f98", "glove": "e0ac86", "boot": "2c2426"},
		{"skin": "7fae9a", "hair": "4fc0b0", "cloth": "24324f", "plate": "a9c8c0", "plate_lo": "24324f", "trim": "8a5fc0", "cape": "3f2f66", "glow": "a07aff", "gem": "ffe45c", "steel": "5f7088", "glove": "7fae9a", "boot": "1d2434"},
		{"skin": "d9a47c", "hair": "b8702e", "cloth": "e0a83a", "plate": "fbf6ea", "plate_lo": "e0704a", "trim": "4fa0b0", "cape": "e8dcc0", "glow": "ffd86a", "gem": "e0503a", "steel": "90a0a8", "glove": "d9a47c", "boot": "6a5238"}],
	"voltia": [
		{"skin": "8a5a40", "hair": "2c3242", "cloth": "16181f", "plate": "4a5264", "trim": "4affc0", "cape": "1fb890", "glow": "5affd0", "gem": "f6ff6a", "steel": "566074", "glove": "5a6478", "boot": "343b4c"},
		{"skin": "e0aa84", "hair": "ffb040", "cloth": "4a1f1f", "plate": "d8c4b0", "trim": "ff6a3a", "cape": "e04a2a", "glow": "ff8a4a", "gem": "ffe45c", "steel": "a89080", "glove": "e0cfc0", "boot": "a08878"},
		{"skin": "f0cdb4", "hair": "b89ae0", "cloth": "5a4a80", "plate": "ece6f6", "trim": "f0a0d0", "cape": "9a6ae0", "glow": "c8a0ff", "gem": "ffd0f0", "steel": "b4aac8", "glove": "f4effa", "boot": "b0a4cc"}],
	"toki": [
		{"skin": "4a4756", "hair": "7a2f44", "cloth": "403d4a", "plate": "565262", "trim": "c23a5a", "cape": "7a2f44", "glow": "ff5a7a", "gem": "ffe0e0", "steel": "4a4756", "glove": "4a4756", "boot": "35323e"},
		{"skin": "d0a878", "hair": "4a7a8a", "cloth": "c09868", "plate": "d8b484", "trim": "3f8a94", "cape": "4a7a8a", "glow": "5ad0d8", "gem": "fff8e0", "steel": "c09868", "glove": "d0a878", "boot": "a88458"},
		{"skin": "6fa88a", "hair": "d8b04c", "cloth": "5a9074", "plate": "7cb898", "trim": "e0b84a", "cape": "d8b04c", "glow": "ffd86a", "gem": "fffbe0", "steel": "5a9074", "glove": "6fa88a", "boot": "4c7c64"}],
	"osario": [
		{"skin": "e8e0cc", "hair": "5a1f3a", "cloth": "7a2a50", "plate": "8c3560", "trim": "e0b04a", "cape": "5a1f3a", "glow": "ffd35e", "gem": "fff0a8", "steel": "e0c070", "glove": "e8e0cc", "boot": "c0b498"},
		{"skin": "f4f0e6", "hair": "8fa4b4", "cloth": "b8c8d4", "plate": "ccdae4", "trim": "5a7a94", "cape": "8fa4b4", "glow": "5ab0ff", "gem": "c8ecff", "steel": "7a8a98", "glove": "f4f0e6", "boot": "d8d4cc"},
		{"skin": "c8c08a", "hair": "4a3a20", "cloth": "6a5530", "plate": "7c6438", "trim": "9a3a2a", "cape": "4a3a20", "glow": "ff6a3a", "gem": "ffc07a", "steel": "8a7a5a", "glove": "c8c08a", "boot": "a89c68"}],
	"flambe": [
		{"skin": "e8c8a8", "hair": "6fc83a", "hair_hi": "e8ff8a", "cloth": "5a2a80", "plate": "6a349a", "trim": "e0c04a", "cape": "e0c04a", "glow": "a0f05a", "gem": "f0ffc0", "steel": "c9a26a", "glove": "f4f0ff", "boot": "3a1c58"},
		{"skin": "f0c8ac", "hair": "ff5aa8", "hair_hi": "ffc0e0", "cloth": "30304a", "plate": "3a3a58", "trim": "ff8ac8", "cape": "ff8ac8", "glow": "ff7ac0", "gem": "ffe0f0", "steel": "b0a0b8", "glove": "ffffff", "boot": "1c1c28"},
		{"skin": "c08a64", "hair": "f0b030", "hair_hi": "fff4b0", "cloth": "e0d6c2", "plate": "f4ecdc", "trim": "c89030", "cape": "c89030", "glow": "ffd860", "gem": "fffbe0", "steel": "d0b070", "glove": "fff8ea", "boot": "8a6a30"}],
	"kaze": [
		{"skin": "e0b090", "hair": "c8d0e0", "cloth": "26304a", "plate": "26304a", "trim": "e0c04a", "cape": "c8d0e0", "glow": "8ab0ff", "gem": "e0ecff", "steel": "d8d8e0", "glove": "e0b090", "boot": "e0b090"},
		{"skin": "c08a5e", "hair": "1f1a1a", "cloth": "e8963a", "plate": "e8963a", "trim": "4a2a1c", "cape": "1f1a1a", "glow": "ffb84a", "gem": "fff0c0", "steel": "2a2428", "glove": "c08a5e", "boot": "c08a5e"},
		{"skin": "f0ccb0", "hair": "6a3a2a", "cloth": "f6c8d2", "plate": "f6c8d2", "trim": "8a4a9a", "cape": "6a3a2a", "glow": "ffb0d0", "gem": "fff0f6", "steel": "8a4a9a", "glove": "f0ccb0", "boot": "f0ccb0"}],
	"fortuna": [
		{"skin": "c89878", "hair": "17151b", "cloth": "26242c", "plate": "34323c", "trim": "c8c8d4", "cape": "f0f0f4", "glow": "c8d8ff", "gem": "ffffff", "steel": "4a6ad0", "glove": "c89878", "boot": "17151b"},
		{"skin": "f2d2b8", "hair": "d8b060", "cloth": "3a4a6a", "plate": "c8344a", "trim": "f4f0e4", "cape": "f8f4ea", "glow": "ff8a8a", "gem": "fff0f0", "steel": "5ac0e0", "glove": "f2d2b8", "boot": "2a3450"},
		{"skin": "7a4a38", "hair": "ff5aa8", "cloth": "1c1a28", "plate": "2a2840", "trim": "4affe0", "cape": "e8f8ff", "glow": "4affe0", "gem": "e0ffff", "steel": "ff5aa8", "glove": "7a4a38", "boot": "14121e"}],
	"misiva": [
		{"skin": "e2b088", "hair": "3a2a22", "cloth": "4a3c1c", "plate": "f0be2c", "trim": "2a3a6a", "cape": "2f4a86", "glow": "ffe68a", "gem": "fffaf0", "steel": "2a3a6a", "glove": "fffaf0", "boot": "3a2c28"},
		{"skin": "f6d8c0", "hair": "e8c860", "cloth": "5a6a7a", "plate": "dfe9f0", "trim": "d0464a", "cape": "3f6fb8", "glow": "a8d8ff", "gem": "ffffff", "steel": "d0464a", "glove": "ffffff", "boot": "2f4a6a"},
		{"skin": "c88a62", "hair": "4a2440", "cloth": "6a3a5a", "plate": "f09ab4", "trim": "fff0c8", "cape": "8a4a6a", "glow": "ffc0d8", "gem": "fff6f0", "steel": "8a2a5a", "glove": "fff6f0", "boot": "5a2a48"}],
	"lumen": [
		{"skin": "c8a060", "hair": "8a5a30", "cloth": "8a2a3c", "plate": "8a2a3c", "trim": "e8c060", "cape": "4a2430", "glow": "ffd890", "gem": "fff0c0", "steel": "b0a080", "glove": "f6ecd8", "boot": "2c1a20"},
		{"skin": "d8a8b8", "hair": "a86a80", "cloth": "f4dce0", "plate": "f4dce0", "trim": "8a6ac0", "cape": "6a4a78", "glow": "ffc8e8", "gem": "a0e0ff", "steel": "b8a8b8", "glove": "ffffff", "boot": "4a3458"},
		{"skin": "6a7a6a", "hair": "4a5a4a", "cloth": "c8d8b8", "plate": "c8d8b8", "trim": "4a8a4a", "cape": "2e3c30", "glow": "b0ff8a", "gem": "f0ff90", "steel": "8a988a", "glove": "eef6e4", "boot": "243026"}],
	"umbra": [
		{"skin": "3a1c24", "hair": "5a2a38", "cloth": "2c1018", "plate": "3a1620", "trim": "d8a040", "cape": "4a1c28", "glow": "ff5a6a", "gem": "ffd060", "steel": "6a4a50", "glove": "54303a", "boot": "18080c"},
		{"skin": "2a2448", "hair": "4a3c78", "cloth": "201a3a", "plate": "2c2450", "trim": "e070c0", "cape": "382e60", "glow": "7ad0ff", "gem": "ff9ae0", "steel": "5a5480", "glove": "443c6a", "boot": "121020"},
		{"skin": "1e2c20", "hair": "3a5a3c", "cloth": "18241a", "plate": "223426", "trim": "a8c030", "cape": "2a4030", "glow": "8aff5a", "gem": "f0ff60", "steel": "4a5c4c", "glove": "344a38", "boot": "0e160f"}],
	"filomena": [
		{"skin": "f4eae0", "hair": "17151b", "cloth": "2b2932", "plate": "2b2932", "trim": "8a8694", "cape": "8a8694", "glow": "d8d0f0", "gem": "ffffff", "steel": "6a5a50", "glove": "55515f", "boot": "17151b"},
		{"skin": "f6dcc4", "hair": "b86a34", "cloth": "7aa86a", "plate": "7aa86a", "trim": "e890b0", "cape": "e890b0", "glow": "ffb8d0", "gem": "fff4c0", "steel": "c8a070", "glove": "fffaf0", "boot": "6a4a34"},
		{"skin": "f0d4bc", "hair": "e0c070", "cloth": "dcd6e6", "plate": "dcd6e6", "trim": "3a6ac0", "cape": "3a6ac0", "glow": "7ab0ff", "gem": "c8e8ff", "steel": "b98d5a", "glove": "ffffff", "boot": "34486a"}],
}


static func add(c: CharacterData) -> void:
	var all: Array = c.rig.palettes
	if not EXTRA.has(c.key):
		return
	for d: Dictionary in EXTRA[c.key]:
		all.append(_full(d))
	all.append(_silent(all[0]))
	all.append(_gold(all[0]))
	if c.doll:
		var his: Array = c.doll.rig.palettes
		for i in range(2, SILENT):
			# El muñeco va a juego con su dueña: su chaqueta es del color de los lazos de ella
			var p: Dictionary = all[i]
			var q: Dictionary = his[0].duplicate()
			q.plate = (p.trim as Color).lightened(0.12)
			q.plate_lo = (p.trim as Color).darkened(0.25)
			q.cloth_hi = q.plate
			q.cloth = (p.cloth as Color).darkened(0.35)
			q.trim = (p.cloth as Color).lightened(0.1) if (p.cloth as Color).v > 0.5 else p.glow
			q.cape_in = (q.trim as Color).darkened(0.35)
			q.hair = p.hair
			q.hair_hi = p.hair_hi
			q.glow = p.glow
			his.append(q)
		his.append(_silent(his[0]))
		his.append(_gold(his[0]))


static func _full(d: Dictionary) -> Dictionary:
	var p := {}
	for k: String in d:
		p[k] = Color(str(d[k]))
	var hair: Color = p.hair
	var cloth: Color = p.cloth
	var plate: Color = p.plate
	var cape: Color = p.cape
	p.merge({"hair_hi": hair.lightened(0.28), "cloth_hi": cloth.lightened(0.2), "plate_lo": plate.darkened(0.3), "cape_in": cape.darkened(0.4)})
	return p


## Sin color, como en las películas de la época, con un punto cálido.
static func _silent(d: Dictionary) -> Dictionary:
	var p := {}
	for k: String in d:
		var v := clampf((d[k] as Color).get_luminance() * 1.12 + 0.02, 0.0, 1.0)
		p[k] = Color(v, v * 0.975, v * 0.92)
	return p


## De oro macizo: cada tono pasa a su brillo en un degradado dorado.
static func _gold(d: Dictionary) -> Dictionary:
	var ramp := [Color("3a2006"), Color("8a5a14"), Color("d29a2a"), Color("f7d560"), Color("fff6c8")]
	var p := {}
	for k: String in d:
		var v := clampf(sqrt((d[k] as Color).get_luminance()) * 1.05, 0.0, 0.999) * 4.0
		p[k] = (ramp[int(v)] as Color).lerp(ramp[int(v) + 1], v - int(v))
	return p


static func gold_open(key: String) -> bool:
	return bool(Prefs.read("arcade", key, false))


## Cuántas paletas puede elegir ya.
static func open(key: String) -> int:
	return COUNT if Arcade.all_open or gold_open(key) else COUNT - 1


static func name_of(key: String, i: int) -> String:
	return "Oro" if i == GOLD else ("Cine Mudo" if i == SILENT else NAMES[key][i])


## Los dos tonos con los que se reconoce una paleta en el menú.
static func swatch(c: CharacterData, i: int) -> Array:
	var p: Dictionary = c.rig.palettes[i]
	return [p[{"toki": "skin", "flambe": "hair", "kaze": "plate", "morvane": "cape", "aurelio": "cape", "voltia": "cape", "fortuna": "plate", "misiva": "plate"}.get(c.key, "cloth")], p[{"kaze": "trim", "filomena": "trim", "aurelio": "plate", "morvane": "plate", "voltia": "hair", "salitre": "plate", "lumen": "trim"}.get(c.key, "glow")]]
