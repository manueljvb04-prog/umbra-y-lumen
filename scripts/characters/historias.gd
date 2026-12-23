class_name Historias
extends RefCounted
## Historias cruzadas: la trama de cada protagonista en el Arcade, en tres capítulos.
##   meet    un encuentro a mitad de camino, con "who", antes de pelear
##   before  el cara a cara con su rival de siempre (Arcade.RIVAL)
##   after   lo que pasa cuando lo vence, camino de El Proyeccionista
## Cada línea: [quién habla (0 protagonista, 1 el otro), texto, cara]. Caras: calm, smug,
## happy, angry, hurt, shout. Se pueden retocar sin miedo; en Filomena, lo que va antes de
## la raya lo dice Don Astilla.

const PARTS := ["meet", "before", "after"]
const NUMERAL := {"meet": "CAPÍTULO I", "before": "CAPÍTULO II", "after": "CAPÍTULO III"}

const TALES := {
	"aurelio": {"title": "El amanecer que no llega", "who": "kaze",
		"meet": [[0, "Maestra, ¿no os parece que hoy el sol tarda demasiado?", "calm"], [1, "Lleva tres días en el mismo sitio. Alguien lo ha dejado pintado.", "calm"], [0, "Entonces no es un amanecer. ¡Es un decorado!", "shout"],
			[1, "Tu enemigo no es quien crees. Demuéstrame que estás a la altura y te cuento lo que sé.", "angry"]],
		"before": [[0, "¡Morvane! ¡Devolved el sol!", "shout"], [1, "¿Yo? Llevo tres noches sin pegar ojo. ¿Sabes lo que es una noche que no termina nunca de empezar?", "angry"], [0, "¿No habéis sido vos?", "calm"],
			[1, "Me habría encantado. Pero ya que has venido con la espada tan limpia...", "smug"], [0, "... Sería una descortesía no usarla.", "happy"]],
		"after": [[1, "Basta. Arriba, héroe. Detrás de la luna hay una ventanita, y dentro, una luz.", "hurt"], [0, "¿Por qué me lo contáis?", "calm"], [1, "Porque las noches las estropeo yo. Nadie más. Ve y rómpele la lámpara.", "angry"],
			[0, "Cuando vuelva, seguiremos siendo enemigos, ¿verdad?", "calm"], [1, "No me ofendas.", "smug"]]},
	"morvane": {"title": "Siempre pierde el malo", "who": "osario",
		"meet": [[0, "Enterrador. ¿Cuántas veces me has enterrado?", "calm"], [1, "A usted, señor, veintitrés. Siempre al final. Siempre tan puntual.", "calm"], [0, "¿Y nunca te ha extrañado?", "angry"],
			[1, "Una vez miré dentro de la caja. No estaba usted. Había un papel: «Morvane: pierde».", "calm"], [0, "... Dame ese papel.", "angry"], [1, "Lo llevo en el bolsillo. Venga usted a por él.", "calm"]],
		"before": [[0, "Traigo el guion, tupé. Aquí pone que hoy pierdo yo.", "smug"], [1, "Qué absurdo. Yo gano porque entreno.", "calm"], [0, "Página doce: «Aurelio se toca el pelo y sonríe».", "smug"], [1, "... Ha sido casualidad.", "hurt"], [0, "Pues hoy improvisamos.", "shout"]],
		"after": [[1, "He perdido. Eso no estaba escrito.", "hurt"], [0, "No. Y mira arriba: se ha encendido una luz. Alguien se ha puesto nervioso.", "smug"], [1, "¿Vais a ir solo?", "calm"], [0, "Los villanos siempre vamos solos. Queda mejor.", "calm"], [0, "... Vigílame la capa.", "calm"]]},
	"salitre": {"title": "Tres barcos y una pata de palo", "who": "voltia",
		"meet": [[0, "Niña, tú que corres tanto, ¿has visto pasar tres barcos?", "calm"], [1, "¿Por una ciudad? ¡Abuelo, si aquí no hay ni río!", "happy"], [0, "Se los llevó una señora con visera. Y desde entonces no sube la marea.", "angry"],
			[1, "¡La del casino! ¡Te digo dónde está si me ganas! ¡Venga, venga, venga!", "shout"]],
		"before": [[0, "Fortuna. Mis barcos.", "angry"], [1, "¿Esos tres? Los uso de mesa de póquer. Flotan de maravilla.", "smug"], [0, "Eran de mi padre.", "hurt"], [1, "... Eso no me lo dijiste al apostar, Salitre.", "calm"], [0, "Tampoco preguntaste. Reparte.", "angry"],
			[1, "A un solo combate. Si ganas, son tuyos. Si pierdes, me quedo también el gorro.", "smug"]],
		"after": [[1, "Llévatelos, anda. De todos modos, con la marea parada no valen nada.", "hurt"], [0, "¿Y quién ha parado la marea?", "angry"], [1, "El mismo que marca mis cartas antes que yo. Vive detrás de la luz.", "calm"], [0, "Pues ese va a la cazuela.", "shout"],
			[1, "Salitre... La pata de palo me la quedo. De recuerdo.", "smug"]]},
	"fortuna": {"title": "La carta que nadie repartió", "who": "aurelio",
		"meet": [[0, "Corta, caballero. Una carta cualquiera.", "smug"], [1, "El as de oros.", "calm"], [0, "Llevo cien noches repartiendo, y en esta escena siempre sale el as de oros.", "calm"], [1, "Será que tengo buena estrella, señora.", "happy"],
			[0, "No, cielo. Es que esta baraja la marca otro. Y a mí nadie me marca una baraja.", "angry"]],
		"before": [[0, "Vengo a devolverte los barcos, Salitre.", "calm"], [1, "¿Tú? ¿Devolver? ¿Dónde está el truco?", "angry"], [0, "En que no quiero deberle nada a nadie antes de jugarme la última mano.", "calm"], [1, "Eso suena a despedida, y a mí las despedidas me ponen de mal humor.", "angry"],
			[0, "Entonces, doble o nada. Como en los viejos tiempos.", "happy"]],
		"after": [[1, "¡Ja! Quédate uno. El que hace agua.", "happy"], [0, "Qué detalle. ¿Y cómo se llama?", "smug"], [1, "«Fortuna». Se lo puse antes de que me arruinaras.", "calm"], [0, "...", "calm"], [0, "Tramposo. Ahora voy a tener que volver.", "happy"]]},
	"voltia": {"title": "Un segundo de más", "who": "flambe",
		"meet": [[0, "¡Oye, bigotes! ¿Cuánto dura tu triple salto?", "happy"], [1, "Tres segundos, mademoiselle. Una eternidad.", "smug"], [0, "¡Pues lo he medido y dura cuatro! ¡Alguien está metiendo un segundo de más!", "shout"], [1, "¿Me hacen caer más despacio? ¡Esto es un ultraje!", "shout"],
			[0, "¡Échame una carrera y lo comprobamos!", "happy"]],
		"before": [[0, "¡Tú, piedra! ¡Tú llevas aquí desde siempre! ¿El tiempo va más lento?", "shout"], [1, "Sí.", "calm"], [0, "¿Y por qué no has dicho nada?", "angry"], [1, "Iba a hacerlo. El martes.", "calm"], [0, "¡Dime quién lo frena!", "shout"], [1, "Primero. Quédate quieta. Un momento.", "calm"], [0, "¡ANTES ME PEGO CONTIGO!", "shout"]],
		"after": [[1, "Arriba. Hay una rueda. Gira. Nosotros vamos dentro.", "calm"], [0, "¿Una rueda? ¿Y si la giro yo más deprisa?", "smug"], [1, "Se rompería.", "calm"], [0, "¡Perfecto!", "shout"], [1, "... Corre.", "calm"], [0, "¿Me has dicho que corra? ¡Es lo más bonito que me has dicho nunca!", "happy"]]},
	"toki": {"title": "Antes de la luz", "who": "salitre",
		"meet": [[1, "¡Anda! ¡Una piedra nueva en mi muelle!", "happy"], [0, "No. El muelle es nuevo.", "calm"], [1, "Lo construyó mi abuelo.", "calm"], [0, "Lo trajeron. Un martes. En una caja.", "calm"], [1, "... ¿Y a mi abuelo también?", "hurt"], [0, "No. Tu abuelo. Vino en otra.", "calm"]],
		"before": [[1, "¿Has venido andando desde la ladera? ¿Cuánto has tardado?", "shout"], [0, "Cuarenta años.", "calm"], [1, "¡Te habría traído yo en tres minutos!", "happy"], [0, "No. Había que mirar. Falta un trozo de mundo.", "calm"], [1, "¿Qué trozo?", "calm"], [0, "El de detrás.", "calm"],
			[1, "¡Pues vamos! ¡Ah, no, que tú no corres! ¡Espera, que te espabilo!", "shout"]],
		"after": [[1, "Vale. Tú ganas. ¿Qué hay detrás?", "hurt"], [0, "Oscuridad. Y uno que mira.", "calm"], [1, "¿Te da miedo?", "calm"], [0, "No. Le doy la espalda. Desde siempre.", "calm"], [1, "¿Y ahora?", "calm"], [0, "Me giro.", "angry"]]},
	"osario": {"title": "La fosa de más", "who": "fortuna",
		"meet": [[0, "Señora, me sobra una fosa.", "calm"], [1, "¿Y por qué me miras a mí?", "smug"], [0, "Por la luz del local. Tengo once nombres y doce fosas. ¿Quién falta?", "calm"], [1, "Te apuesto lo que quieras a que no es de por aquí.", "smug"], [0, "Acepto. Si pierdo, le hago precio.", "happy"]],
		"before": [[0, "Maestra, ¿la fosa número doce es suya?", "calm"], [1, "No pienso usarla.", "calm"], [0, "Eso dicen todos. Luego quedan encantados.", "happy"], [1, "Una fosa sin nombre es una pregunta. Haces bien en traerla aquí.", "calm"], [0, "¿Tiene usted la respuesta?", "calm"], [1, "Tengo una patada. A veces es lo mismo.", "angry"]],
		"after": [[1, "Mira tus pies, fraile. Tienes sombra, y aquí no hay ni una vela.", "calm"], [0, "Vaya. La luz viene de atrás.", "calm"], [1, "Siempre ha venido de atrás. De alguien que la sujeta.", "calm"], [0, "Ah. Entonces ya sé qué nombre va en la lápida.", "happy"], [1, "¿Te ayudo a cavar?", "calm"], [0, "Qué gentil. No, gracias: el gremio es muy suyo.", "happy"]]},
	"kaze": {"title": "El hueco entre dos golpes", "who": "toki",
		"meet": [[0, "Maestro Toki. He dado mil patadas. En la mil una oí un clic.", "calm"], [1, "Yo lo oigo. Siempre.", "calm"], [0, "¿Qué es?", "calm"], [1, "El mundo. Pasando de una imagen a otra.", "calm"], [0, "Entonces, entre dos imágenes hay un hueco.", "calm"], [1, "Sí. Pequeño.", "calm"], [0, "Enséñame a golpear ahí.", "angry"]],
		"before": [[0, "Fraile. Vengo a ver a mi maestro.", "calm"], [1, "Fila tres, a la derecha. ¿Le digo la verdad o prefiere flores?", "calm"], [0, "La verdad.", "calm"], [1, "La tumba está vacía. Siempre lo ha estado. A su maestro se lo pusieron a usted en la memoria.", "calm"], [0, "...", "hurt"],
			[1, "Lo siento mucho. ¿Quiere hablar de ello o prefiere pegarme?", "calm"], [0, "Lo segundo. Con respeto.", "angry"]],
		"after": [[1, "Qué barbaridad. ¿Se encuentra mejor?", "hurt"], [0, "Las patadas son mías. Eso no me lo puso nadie.", "calm"], [1, "Eso es, maestra. Y la luz viene de ahí arriba, por si quiere dar las gracias.", "calm"], [0, "Gracias. A ti.", "happy"]]},
	"flambe": {"title": "Sin red", "who": "morvane",
		"meet": [[0, "¡Monsieur Morvane! ¡Su catedral tiene un techo magnifique para un trapecio!", "happy"], [1, "Baja de mi lámpara.", "angry"], [0, "He subido hasta arriba del todo. ¿Y sabe qué hay? ¡Nada! ¡Un agujero y una luz!", "shout"], [1, "... ¿Una luz? ¿En MI oscuridad?", "angry"],
			[0, "¡Un foco, mon ami! ¡Y no me apuntaba a mí! ¡Imperdonable!", "angry"]],
		"before": [[0, "¡Madame! ¡Necesito su hilo más largo!", "shout"], [1, "¡FUEGO! ¡EL SEÑOR DEL FUEGO! — Buenas noches, monsieur. ¿Para qué lo quiere?", "calm"], [0, "Para subir adonde no llega ningún trapecio.", "smug"], [1, "¡Que se ate una sábana! — Mi hilo no se presta, monsieur. Sujeta a alguien.", "calm"],
			[0, "Entonces tendré que ganármelo. ¡Prometo no estornudar!", "happy"]],
		"after": [[1, "¡Dáselo ya! ¡Que se vaya! ¡Huelo a barbacoa! — Tenga. Es hilo rojo: no arde.", "calm"], [0, "¿Y si me caigo, madame?", "calm"], [1, "¡PUES TE AGUANTAS! — Don Astilla quiere decir que sujetaremos el otro extremo.", "happy"], [0, "... Nadie me había sujetado nunca.", "hurt"], [0, "Merci.", "happy"]]},
	"filomena": {"title": "¿Quién mueve los hilos?", "who": "voltia",
		"meet": [[0, "¡Tú, chispas! ¡Alumbra aquí! — Disculpe. Don Astilla ha encontrado un hilo.", "calm"], [1, "¡Pues claro, si va lleno!", "happy"], [0, "¡QUE NO! ¡ESTE NO ES NUESTRO! — Sale de mi espalda, señorita. Y sube.", "hurt"], [1, "¡Hala! ¡Yo también tengo uno! ¡Y da calambre!", "shout"],
			[0, "¡TODOS TENEMOS UNO! ¡TODOS! — Respire, Don Astilla. No respira, pero inténtelo.", "calm"]],
		"before": [[1, "¡Madame! ¡Viene usted con tijeras!", "shout"], [0, "¡VAMOS A CORTARLO TODO! — Necesitamos fuego, monsieur. Estos hilos no se cortan.", "calm"], [1, "¿Fuego? ¿USTEDES me piden fuego A MÍ?", "happy"], [0, "¡A mí no me mires! ¡Ha sido idea de ella! — Con mucho cuidado, se lo ruego.", "calm"],
			[1, "¡Será el número más peligroso de mi vida! ¡En guardia!", "shout"]],
		"after": [[1, "Voilà. Cortado. ¿Cómo se siente, madame?", "calm"], [0, "¡YO SIGO AQUÍ! ¿POR QUÉ SIGO AQUÍ? — Porque a usted, querido, nunca lo movió nadie más que yo.", "happy"], [0, "¿Y a ti? ¿Quién te movía a ti? — Eso vamos a preguntarlo ahora mismo.", "angry"]]},
	"misiva": {"title": "Sin remite", "who": "toki",
		"meet": [[0, "¿Señor Toki? Carta certificada. Lleva ochocientos años en reparto.", "happy"], [1, "Tarde.", "calm"], [0, "Hubo huelga. Y un perro. Firme aquí, por favor.", "calm"], [1, "No sé escribir. Sé golpear.", "calm"],
			[0, "También vale. La siguiente de la bolsa no trae nombre, solo dice «A quien esté mirando». ¿Es usted?", "calm"], [1, "Yo no miro. Me miran.", "calm"]],
		"before": [[0, "Señorita Voltia, un telegrama para usted.", "smug"], [1, "¿En PAPEL? ¡Si eso lo mando yo en un segundo!", "shout"], [0, "Ya. Por eso nadie los guarda en una caja de galletas.", "angry"], [1, "¡El correo está anticuado! ¡Tu perro está anticuado!", "angry"],
			[0, "Con Remite no se meta.", "angry"]],
		"after": [[1, "Vale, vale. ¿Y esa carta que te queda? No tiene remite.", "hurt"], [0, "Remite sí tiene. Es este, el que me muerde la bota.", "happy"], [1, "Je. Oye, el sello es una entrada de cine. Fila siete.", "calm"], [0, "Entonces ya sé quién está mirando.", "calm"],
			[1, "¡Te llevo! ¡Llegamos en un segundo!", "happy"], [0, "Gracias, pero el correo va a pie.", "smug"]]},
	"proyec": {"title": "El que mira", "who": "filomena",
		"meet": [[0, "Señora. Usted habla por otro. ¿Nunca se cansa?", "calm"], [1, "¡YO HABLO POR MÍ! — Ya ve usted que no.", "calm"], [0, "Yo los hago hablar a todos. Y nadie me ha contestado nunca.", "hurt"], [1, "¡Porque eres un pesado! — Quizá no ha preguntado, caballero.", "calm"]],
		"before": [[0, "Aurelio. Te escribí para ganar siempre.", "calm"], [1, "Entonces nunca he ganado nada, señor.", "hurt"], [0, "... No lo había visto así.", "calm"], [1, "Luchad conmigo. Sin guion. Y que gane quien gane.", "angry"], [0, "¿Y si gano yo?", "calm"], [1, "Os daré la mano. Eso tampoco estará escrito.", "happy"]],
		"after": [[1, "Buena pelea. Aquí está mi mano.", "happy"], [0, "Está caliente. Creía que erais de celuloide.", "calm"], [1, "¿Y vos? ¿De qué estáis hecho?", "calm"], [0, "No lo sé. Nunca me he proyectado.", "hurt"], [1, "Pues id a mirar. Nosotros esperamos.", "happy"]]},
}


## Con quién se habla en ese capítulo.
static func other(hero: String, part: String) -> String:
	return TALES[hero].who if part == "meet" else Arcade.RIVAL[hero]


## Dónde pasa: siempre en casa del otro.
static func place(hero: String, part: String) -> String:
	return Stage.NAMES.keys()[Menu.ROSTER.find(other(hero, part))]


static func seen(hero: String, part: String) -> bool:
	return bool(Prefs.read("historias", hero + "_" + part, false))


static func mark(hero: String, part: String) -> void:
	Prefs.write("historias", hero + "_" + part, true)


static func count() -> int:
	var n := 0
	for h: String in TALES:
		for p: String in PARTS: n += int(seen(h, p))
	return n
