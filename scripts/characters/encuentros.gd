class_name Encuentros
extends RefCounted
## Parejas con historia: cuando se cruzan, llegan juntas con una escena propia (ver
## view/encuentro.gd), su casa tiene un detalle suyo (view/atrezo.gd) y se dicen otras cosas.
## Solo es teatro: el combate es el de siempre. Los textos se pueden retocar sin miedo.
##   talk  quién habla y qué dice, en orden (dos frases)
##   win   lo que dice cada cual si gana
##   news  [titular, comentario] para la Gaceta

const LIST := {
	"aurelio+morvane": {"title": "Viejos enemigos",
		"talk": [["morvane", "¿Se te ha pasado el resfriado? Llevo tres noches aplazando esto."], ["aurelio", "Casi del todo. Os agradezco la espera, villano."]],
		"win": {"aurelio": "Mañana a la misma hora, Morvane. Traed bufanda.", "morvane": "Te he ganado con fiebre. No cuenta. Te espero el jueves."},
		"news": [["LA PELEA DE SIEMPRE, POR FIN HOY"], ["Sir Aurelio y Lord Morvane volvieron a jurarse odio eterno. Luego se preguntaron por la familia."]]},
	"salitre+fortuna": {"title": "Los tres barcos",
		"talk": [["salitre", "He contado los barcos, Fortuna. Les falta un ancla y les sobra un tapete."], ["fortuna", "Están guapísimos. Si ganas, te los llevas. Con tapete y todo."]],
		"win": {"salitre": "¡Los tres! ¡Y que alguien quite las fichas de la bodega!", "fortuna": "Otra vez será, Salitre. Los barcos te mandan recuerdos."},
		"news": [["¡SE JUEGAN TRES BARCOS A PUÑETAZOS!"], ["Nadie sabe ya cuántas veces han cambiado de dueño esos barcos. Los barcos, tampoco."]]},
	"voltia+toki": {"title": "La carrera más larga del mundo",
		"talk": [["voltia", "¡Tres vueltas! ¡Te he dado TRES vueltas! ¿Has salido ya?"], ["toki", "Estoy. Calentando."]],
		"win": {"voltia": "¡Gané! ¡La próxima te dejo un siglo de ventaja!", "toki": "Corriste mucho. Llegaste aquí."},
		"news": [["LA LIEBRE, LA PIEDRA Y UN CRONÓMETRO ROTO"], ["El cronometrador oficial ha dimitido. Uno de los dos no se había movido todavía."]]},
	"osario+kaze": {"title": "La fila tres",
		"talk": [["osario", "Le he barrido la fila tres, maestra. Y le he traído una flor."], ["kaze", "Gracias, fraile. Empecemos antes de que se marchite."]],
		"win": {"osario": "Le guardo la flor, maestra. Vuelva cuando quiera.", "kaze": "Buen combate. La flor, a la izquierda. A él le gustaba."},
		"news": [["DUELO CON FLORES"], ["Se saludaron tan despacio y con tanto respeto que el árbitro se echó a llorar."]]},
	"flambe+filomena": {"title": "Material inflamable",
		"talk": [["filomena", "¡AGUA! ¡MÁS AGUA! — Disculpe el recibimiento, monsieur. Es por prevención."], ["flambe", "Madame, llevo mojado hasta el bigote. ¡Y aun así, voy a brillar!"]],
		"win": {"flambe": "¡Ni una astilla chamuscada, madame! ¡Palabra de bombero!", "filomena": "¡APAGADO! ¡ESTÁ APAGADO! — Le presto una toalla, monsieur."},
		"news": [["¡AGUA VA!"], ["Trece cubos, dos mangueras y un muñeco histérico. El combate fue lo de menos."]]},
	"misiva+voltia": {"title": "Papel contra chispa",
		"talk": [["misiva", "¡Que las traía ordenadas por calles! ¡Tres horas, señorita!"], ["voltia", "¡Ya las he repartido yo todas mientras te quejabas!"]],
		"win": {"misiva": "Y ahora, a mano y una por una. Como debe ser.", "voltia": "¡Reparto terminado! Oye... ¿me guardas la postal?"},
		"news": [["EL CORREO DE AYER CONTRA EL DE MAÑANA"], ["Vuelan las cartas y saltan los plomos. Si espera usted carta, siga esperando."]]},
	"misiva+toki": {"title": "Acuse de recibo",
		"talk": [["misiva", "Ochocientos años en reparto y ahora no encuentro el bolígrafo."], ["toki", "Sin prisa. Puedo. Esperar."]],
		"win": {"misiva": "Firmado y entregado. ¡La más antigua de la bolsa!", "toki": "La leeré. Cuando salga. El próximo cometa."},
		"news": [["LLEGA UNA CARTA CON OCHO SIGLOS DE RETRASO"], ["Correos lo considera un éxito. Gran Toki todavía va por el sobre."]]},
	"morvane+osario": {"title": "Cliente habitual",
		"talk": [["osario", "Lord Morvane, qué puntual. Le tengo preparada la de siempre."], ["morvane", "Hoy no vengo a quedarme, enterrador. Vengo a protestar por el colchón."]],
		"win": {"morvane": "Quédate tú el hoyo. Tiene corriente.", "osario": "Con este van veinticuatro. El siguiente es gratis."},
		"news": [["VUELVE A LA TUMBA. OTRA VEZ."], ["Fray Osario ya no echa la tierra: pone una tapa con bisagras. Por comodidad del cliente."]]},
	"kaze+toki": {"title": "Maestra y maestro",
		"talk": [["kaze", "Maestro. He practicado lo que me dijo."], ["toki", "No dije nada."]],
		"win": {"kaze": "Gracias por la lección, maestro. No moverse era la respuesta.", "toki": "Bien. Otra vez. Mañana."},
		"news": [["CLASE MAGISTRAL"], ["La lección duró un combate. La reverencia, algo más."]]},
}


## Nombre de la pareja, vengan en el orden que vengan; "" si no hay nada entre ellos.
static func find(a: String, b: String) -> String:
	if LIST.has(a + "+" + b): return a + "+" + b
	if LIST.has(b + "+" + a): return b + "+" + a
	return ""


## [[lado que habla, texto], [lado, texto]], como Voces.talk.
static func talk(id: String, left: String) -> Array:
	return LIST[id].talk.map(func(l: Array) -> Array: return [0 if l[0] == left else 1, l[1]])


static func win(who: String, loser: String) -> String:
	var id := find(who, loser)
	return LIST[id].win[who] if id != "" else ""
