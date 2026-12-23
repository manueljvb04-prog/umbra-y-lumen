class_name Prensa
extends RefCounted
## La redacción de La Gaceta del Celuloide. Todo lo que se lee en el periódico está aquí y
## se puede retocar sin miedo. {g} gana y {p} pierde; {gn} y {pn} son sus apodos.
## Los apodos ya llevan artículo, y conviene no usar adjetivos que tengan que concordar.

const NAME := {"aurelio": "Sir Aurelio", "morvane": "Lord Morvane", "salitre": "Tío Salitre", "voltia": "Miss Voltia", "toki": "Gran Toki", "osario": "Fray Osario",
	"flambe": "Monsieur Flambé", "kaze": "Sensei Kaze", "filomena": "Madame Filomena", "fortuna": "Doña Fortuna", "misiva": "Señorita Misiva", "lumen": "El Proyeccionista", "umbra": "El Proyeccionista"}
const NICK := {"aurelio": "un caballero con tupé", "morvane": "un villano con cuernos", "salitre": "un pescador", "voltia": "una señorita con enchufe", "toki": "un moái", "osario": "un fraile enterrador",
	"flambe": "un trapecista", "kaze": "una karateka", "filomena": "una ventrílocua", "fortuna": "una tahúr", "misiva": "una cartera", "lumen": "un proyector de cine", "umbra": "un proyector averiado"}

## Cada motivo: [titulares, comentarios].
const STORY := {
	"boss": [["{GN} APAGA EL PROYECTOR", "¡SE ACABÓ LA FUNCIÓN!"],
		["El público exige que le devuelvan la entrada: la película ha terminado antes de tiempo y, encima, bien.", "El cine cierra por reformas. Concretamente, hay que reformar a su dueño."]],
	"gordo": [["¡LE CAE EL GORDO ENCIMA!", "TOCA EL PREMIO Y APLASTA A {PN}"],
		["Tres sietes y media tonelada de tragaperras. {p} pregunta si al menos le corresponde un pellizco.", "Es la primera vez que un premio gordo se cobra en puntos de sutura."]],
	"perfecto": [["{GN} NO SE DESPEINA", "PALIZA SIN UNA SOLA ARRUGA"],
		["{g} ha terminado con la vida entera. {p} ha terminado, a secas.", "Fuentes cercanas aseguran que {p} sí estuvo en el combate. No hay pruebas."]],
	"pelos": [["¡GANA POR UN PELO!", "{GN} VENCE Y PIDE UNA SILLA"],
		["A {g} le quedaba tan poca vida que el médico ha pedido verla con lupa.", "Un estornudo a destiempo y esta portada sería otra. La teníamos ya impresa."]],
	"remontada": [["¡GIRO DE GUION!", "{GN} RESUCITA CONTRA {PN}"],
		["Tras el primer asalto, {p} ya estaba firmando autógrafos. Se ruega a quien tenga uno que lo devuelva.", "Lo daban por perdido hasta en su casa. Su casa ha pedido disculpas."]],
	"burla": [["GANA Y ADEMÁS SE RÍE", "INDIGNACIÓN POR LOS MODALES DE {GN}"],
		["Entre burla y burla, {g} encontró un hueco para ganar. {p} dice que lo que duele es lo otro.", "La liga estudia multar a {g} por recochineo. {g} ya se está burlando de la multa."]],
	"super": [["¡APOTEOSIS FINAL!", "{GN} TIRA LA CASA POR LA VENTANA", "ESCÁNDALO: {GN} FULMINA A {PN}"],
		["Se podía ganar con un golpecito, pero {g} prefirió que se enterase todo el barrio.", "Hubo tantos fuegos artificiales que un vecino creyó que ya era Año Nuevo."]],
	"agarre": [["ABRAZO MORTAL", "{GN} INVITA A BAILAR A {PN}"],
		["{p} esperaba un puñetazo y recibió un achuchón. Se recupera del achuchón.", "Los expertos no se ponen de acuerdo en si fue una llave o una muestra de cariño muy intensa."]],
	"toquecito": [["CAE DE UN TOQUECITO", "¡BASTÓ CON SOPLAR!"],
		["El golpe definitivo apenas merece ese nombre. {p} sostiene que resbaló.", "Después de semejante paliza, a {p} lo tumbó algo parecido a una palmadita."]],
	"tiempo": [["GANA EL RELOJ", "NOCHE LARGA, GOLPES CORTOS"],
		["Se acabó el tiempo y ganó {g} a los puntos. El público lo celebró en cuanto lo despertaron.", "Noventa y nueve segundos de tensión. O de siesta, según a quién se pregunte."]],
	"combo": [["¡SE PERDIÓ LA CUENTA!", "{PN} NO TOCÓ EL SUELO"],
		["{n} golpes seguidos. {p} pidió la vez, pero no le tocaba.", "{n} golpes sin respirar. Nuestro cronista contó hasta diez y se fue a merendar."]],
	"rapido": [["VISTO Y NO VISTO", "NI TIEMPO DE SENTARSE"],
		["El último asalto duró {s} segundos. Quien fue a por palomitas exige una explicación.", "{s} segundos. Se tarda más en escribir el nombre de {p}."]],
	"largo": [["UNA PELEA CON INTERMEDIO", "¡POR FIN TERMINA!"],
		["Se alargó tanto que hubo que cambiar las velas. Y las butacas.", "Los dos llegaron al final con la lengua fuera. La nuestra también."]],
	"espejo": [["¿QUIÉN ES QUIÉN?", "SE PEGA UNA PALIZA A SÍ MISMO"],
		["Dos {g}, una sola victoria. Esta redacción confiesa que ha elegido la foto a cara o cruz.", "Testigos aseguran que ganó {g}. Otros testigos, que perdió. Todos llevan razón."]],
	"empate": [["¡NADIE GANA, NADIE COBRA!", "DOBLE FRACASO"],
		["Los dos cayeron a la vez, con una coordinación que ya quisieran en el ballet.", "Empate. El trofeo se lo ha quedado el portero."]],
	"luna": [["GANA {GN} Y TARDA EN BAJAR"], ["{p} todavía no ha tocado el suelo. Se le espera para el jueves."]],
	"fuego": [["NOCHE CALENTITA"], ["Los dos ardieron de principio a fin. {g} ganó; el seguro no quiere saber nada."]],
	"tinta": [["LLUEVEN LOS SUPERS"], ["Con tinta para todos, aquello pareció menos un combate que una feria."]],
	"tallas": [["EL TAMAÑO SÍ IMPORTABA", "¿QUIÉN HA ENCOGIDO A QUIÉN?"], ["El sastre de la liga ha presentado su dimisión con efecto inmediato."]],
	"hielo": [["RESBALÓN HACIA LA GLORIA"], ["{g} ganó sin saber frenar. {p} perdió por lo mismo, pero hacia el otro lado."]],
	"aires": [["{PN} PASA LA NOCHE EN EL AIRE"], ["Aviación Civil ha pedido a {p} su plan de vuelo."]],
	"cambio": [["¡LÍO DE CAMERINOS!"], ["Cada uno salió vestido del otro. {g} se llevó la victoria; la ropa sigue sin aparecer."]],
	"cristal": [["MANÉJESE CON CUIDADO"], ["Todo pegaba el doble. {p} ha pedido que lo devuelvan envuelto en papel de burbujas."]],
	"normal": [["ESCÁNDALO: {GN} NOQUEA A {PN}", "¡{GN} SE LLEVA LA NOCHE!", "{PN}, POR LOS SUELOS", "{GN} PONE EN SU SITIO A {PN}"],
		["{g} ha ganado y {p} ha perdido. Es lo habitual en estos casos, pero esta vez con más ruido.", "{p} afirma que estaba dejándose ganar. {g} afirma que se notó mucho.", "Un combate limpio, si no contamos el suelo, que hubo que fregarlo dos veces."]],
}
## Un apunte sobre quien gana y otro sobre quien pierde.
const WIN := {
	"aurelio": ["El tupé de Sir Aurelio, intacto, saludó por su cuenta.", "Sir Aurelio dedicó la victoria al amanecer. El amanecer no ha hecho declaraciones."],
	"morvane": ["Lord Morvane se rio durante once minutos. Los tres últimos, sin ganas.", "Lord Morvane exige que esta foto salga más tenebrosa. No damos para más."],
	"salitre": ["Tío Salitre invitó a cenar a todo el público. Era pescado.", "En primera fila piden que Tío Salitre deje la red en casa. Y el olor."],
	"voltia": ["Miss Voltia concedió la entrevista antes de terminar el combate.", "Con Miss Voltia en la sala, nadie ha vuelto a pagar la luz."],
	"toki": ["Preguntado por la victoria, Gran Toki guardó silencio. Seguimos esperando.", "Gran Toki celebró el triunfo sin moverse. Fue muy emotivo."],
	"osario": ["Fray Osario ofreció al público un descuento por grupos. Hubo interés.", "Fray Osario se despidió de los presentes con un «hasta pronto» que no gustó nada."],
	"flambe": ["Monsieur Flambé hizo ocho reverencias. En la quinta prendió el telón.", "Los bomberos felicitan a Monsieur Flambé y le ruegan que se esté quieto."],
	"kaze": ["Sensei Kaze barrió el tatami antes de irse. Y las gradas.", "Sensei Kaze resumió el combate en una palabra. La palabra era «no»."],
	"filomena": ["Don Astilla asegura que ganó él solo. Madame Filomena pide que se le perdone.", "A Don Astilla hubo que sacarlo del escenario. Él quería dar un discurso."],
	"fortuna": ["Doña Fortuna sostiene que fue cuestión de suerte. Llevaba cuatro ases y un quinto.", "Al salir, a tres espectadores les faltaba el reloj. Doña Fortuna daba la hora encantada."],
	"misiva": ["Señorita Misiva repartió golpes, y luego el correo. En ese orden y sin mezclar.", "Esta crónica llegó tarde a la redacción: la traía el perro de Señorita Misiva."],
	"lumen": ["El Proyeccionista ha pedido repetir la toma. Dice que salía de perfil.", "El Proyeccionista ya anuncia la segunda parte. Y la tercera. Y una precuela."],
	"umbra": ["El Proyeccionista celebró el triunfo a oscuras. Nadie se atrevió a encender la luz.", "Se ruega al público que no vuelva a pedir «otra, otra»."],
}
const LOSE := {
	"aurelio": ["A Sir Aurelio le preocupa más el peinado.", "Sir Aurelio reconoce la derrota y pide un espejo."],
	"morvane": ["Lord Morvane jura vengarse. Le dieron hora para el martes.", "Uno de los cuernos de Lord Morvane sigue clavado en el decorado."],
	"salitre": ["Tío Salitre culpa a la marea.", "Tío Salitre volverá con una red más grande, según amenaza."],
	"voltia": ["Miss Voltia está cargando. Vuelvan en veinte minutos.", "Miss Voltia ha perdido más rápido que nadie. Lo considera un récord."],
	"toki": ["Hicieron falta dos grúas para levantar a Gran Toki.", "Gran Toki dice que se levantará. No ha precisado el siglo."],
	"osario": ["Fray Osario se tumbó en una de sus cajas a probarla. Le ha gustado.", "Fray Osario se ha tomado las medidas a sí mismo, por si acaso."],
	"flambe": ["A Monsieur Flambé lo apagaron con un sifón.", "Del bigote de Monsieur Flambé queda la mitad, y sale humo."],
	"kaze": ["Sensei Kaze ha empezado a entrenar otra vez. Antes de caer al suelo.", "Sensei Kaze da las gracias por la lección. Da un poco de miedo cómo lo dice."],
	"filomena": ["Don Astilla echa la culpa a Madame Filomena. Ella también.", "Don Astilla exige la revancha a gritos desde dentro de la maleta."],
	"fortuna": ["Doña Fortuna había apostado contra sí misma. Ha ganado una fortuna.", "Doña Fortuna pide revancha a doble o nada. Con su baraja."],
	"misiva": ["Señorita Misiva fue devuelta al remitente. Faltaba franqueo.", "Señorita Misiva perdió el combate, la gorra y media bota. La bota, por culpa del perro."],
	"lumen": ["El Proyeccionista alega problemas técnicos.", "A El Proyeccionista se le fundió la bombilla en el peor momento."],
	"umbra": ["El Proyeccionista se ha quedado sin cinta.", "El técnico viene mañana, de nueve a dos."],
}
const WEATHER := ["Chubascos de dientes al anochecer.", "Niebla en el muelle. Olor, en todas partes.", "Sol y moái. Más moái que sol.", "Viento flojo. Kaze ya lo sabía.", "Riesgo de trapecistas en zonas altas.", "Despejado, salvo en la catedral.", "Tormenta eléctrica si pasa Miss Voltia."]
const ADS := [["SE VENDE", "Ancla. Un solo uso. Razón: Tío Salitre."], ["SE BUSCA", "Red de seguridad para circo. Urge."], ["PERDIDO", "Un cuerno. Se gratificará con no ir a buscarlo."], ["OFERTA", "Dos ataúdes por uno. Traiga a un amigo."],
	["CLASES", "De karate. La primera duele. Las demás también."], ["AVISO", "Don Astilla no se hace responsable de lo que dice Don Astilla."], ["PELUQUERÍA", "Tupés a prueba de golpes. Pregunte por Aurelio."], ["CASINO", "Entre con un reloj. Salga sin él."],
	["ALQUILO", "Moái como perchero. No se queja."], ["CINE", "Hoy: la misma de siempre. Final distinto."], ["SE OFRECE", "Villano para bodas y bautizos. Risa incluida."], ["LUZ", "Electricista muy rápida. No parpadee."], ["ENCONTRADO", "Perro con media bota. Responde por Remite."]]


## Necrológicas de la Torre: {f} es el piso y {t} los que se dejaron atrás.
const FALL := {
	"portal": [["NO PASA DEL PORTAL", "SE CAE SUBIENDO EL ESCALÓN"],
		["{p} se propuso conquistar la Torre infinita y conquistó el felpudo.", "La subida duró un piso. El ascensorista ni se había puesto la gorra."]],
	"record": [["¡QUÉ ALTO! ¡Y QUÉ CAÍDA!", "NADIE HABÍA CAÍDO DESDE TAN ARRIBA"],
		["{p} llegó al piso {f}, más lejos que nadie. La bajada también fue de récord.", "Piso {f}: marca histórica. {p} no pudo comentarla porque aún estaba cayendo."]],
	"giant": [["LE QUEDABA GRANDE", "UN GUARDIÁN LE CIERRA LA PUERTA"],
		["En el piso {f} esperaba {g}, talla extragrande. {p} subió por la escalera y bajó por la ventana."]],
	"mirror": [["PIERDE CONTRA SÍ MISMO", "SU REFLEJO PEGABA MÁS FUERTE"],
		["En el piso {f}, {p} se encontró con {p}. Ganó {p}. {p} no se lo explica."]],
	"boss": [["SE LE ACABÓ LA PELÍCULA", "CORTAN LA LUZ EN EL PISO {f}"],
		["El Proyeccionista esperaba en el piso {f} con el final ya escrito. Era triste."]],
	"quit": [["SE BAJA EN MARCHA", "DESCUBRE QUE HABÍA SALIDA"],
		["{p} miró hacia arriba, miró hacia abajo y se acordó de que tenía algo al fuego.", "Piso {f}. {p} se rindió con mucha elegancia y bastante prisa."]],
	"normal": [["{PN} YA NO SUBE MÁS", "DESCENSO SIN ASCENSOR", "BAJA {f} PISOS DE GOLPE"],
		["Tras superar {t}, {p} se topó con {g} y comprobó que bajar es mucho más rápido.", "{p} deja un vacío enorme, sobre todo en la ventana del piso {f}.", "Los vecinos del piso {f} oyeron un golpe. Los del {t2}, otro. Y así hasta el portal."]],
}


static func obituary(t: Torre, killer: String, quit: bool) -> Dictionary:
	var kind: String = "quit" if quit else ("portal" if t.floor_ == 1 else ("record" if t.record and t.floor_ > 5 else (t.foe.kind if t.foe.kind != "" else "normal")))
	var p := t.who if t.who != Arcade.PRIZE else "lumen"
	var f := {"winner": 1, "g": killer, "p": p, "how": "ko", "by": "", "left": 1.0, "secs": 0, "total": t.ticks / 60, "roll": 0, "rules": [], "taunted": false, "score": [t.floor_ - 1, 0], "perfect": false,
		"comeback": false, "combo": t.combo, "damage": 0, "jumps": 0, "boss": false, "swapped": false, "tower": {"floor": t.floor_, "perks": t.perks.duplicate(), "quit": quit}}
	var past := "un piso" if t.floor_ == 2 else "%d pisos" % (t.floor_ - 1)
	var fill := func(s: String) -> String: return _fill(s.replace("{f}", str(t.floor_)).replace("{t2}", str(t.floor_ - 1)).replace("{t}", past), f)
	return {"topic": "torre", "headline": fill.call(_pick(FALL[kind][0])), "lead": fill.call(_pick(FALL[kind][1])), "color": _pick(WIN[killer]) if not quit else "", "coda": _pick(LOSE[p]), "weather": _pick(WEATHER), "ads": [], "facts": f}


## Los motivos que se cumplen, del más llamativo al más corriente.
static func reasons(f: Dictionary) -> Array:
	if f.winner < 0: return ["empate"]
	var by: String = f.by
	var out: Array = []
	if f.boss: out.append("boss")
	if by.begins_with("super") and f.roll == 3: out.append("gordo")
	if f.perfect: out.append("perfecto")
	if f.how == "ko" and f.left < 0.08: out.append("pelos")
	if f.how == "time": out.append("tiempo")
	if f.comeback: out.append("remontada")
	if f.taunted: out.append("burla")
	for r: String in f.rules: out.append(r)
	if f.g == f.p: out.append("espejo")
	if f.how == "ko":
		if by.begins_with("super"): out.append("super")
		elif by == "throw" or by.begins_with("63214"): out.append("agarre")
		elif by.ends_with("L") and by.length() == 2: out.append("toquecito")
	if f.combo >= 9: out.append("combo")
	if f.secs < 15: out.append("rapido")
	elif f.secs > 75 and f.how == "ko": out.append("largo")
	return out if not out.is_empty() else ["normal"]


static func _pick(a: Array) -> String:
	return a[randi() % a.size()]


static func _fill(s: String, f: Dictionary) -> String:
	var gn: String = NICK[f.g]
	var pn: String = NICK[f.p]
	s = s.replace("{GN}", gn.to_upper()).replace("{PN}", pn.to_upper()).replace("{gn}", gn).replace("{pn}", pn)
	return s.replace("{g}", NAME[f.g]).replace("{p}", NAME[f.p]).replace("{n}", str(f.combo)).replace("{s}", str(f.secs)).replace("..", ".")


static func write(f: Dictionary) -> Dictionary:
	var why := reasons(f)
	# Uno de los dos motivos más llamativos: así no sale siempre la misma portada
	var topic: String = why[randi() % mini(2, why.size())]
	var ads := ADS.duplicate()
	ads.shuffle()
	# Si la pareja tiene historia, a menudo la noticia es esa
	var pair := Encuentros.find(f.g, f.p) if f.winner >= 0 and not f.boss else ""
	var news: Array = Encuentros.LIST[pair].news if pair != "" and randf() < 0.5 else STORY[topic]
	return {"topic": topic, "headline": _fill(_pick(news[0]), f), "lead": _fill(_pick(news[1]), f),
		"color": _pick(WIN[f.g]) if f.winner >= 0 else "", "coda": _pick(LOSE[f.p]), "weather": _pick(WEATHER), "ads": ads.slice(0, 2), "facts": f}
