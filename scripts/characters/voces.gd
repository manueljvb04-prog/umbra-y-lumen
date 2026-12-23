class_name Voces
extends RefCounted
## Lo que dicen los personajes. Todo el texto está aquí: se puede retocar sin miedo.

## Tono del parloteo de cada uno (1 = normal, menos = más grave).
const PITCH := {"aurelio": 1.0, "morvane": 0.6, "salitre": 0.76, "voltia": 1.55, "toki": 0.42, "osario": 0.88, "flambe": 1.22, "kaze": 1.32, "filomena": 1.12, "astilla": 1.8, "fortuna": 1.05, "misiva": 1.38, "lumen": 0.92, "umbra": 0.48}

## Filomena habla por dos: lo que va antes de la raya lo dice Don Astilla.
## Antes del combate. "a>b": empieza hablando a y responde b.
const TALK := {
	"aurelio>aurelio": ["Buena postura. Demasiado buena.", "Uno de los dos es un reflejo. Espero no ser yo."],
	"aurelio>morvane": ["Tu noche termina con el alba, Morvane.", "Llevas diciéndolo cien amaneceres. Bosteza conmigo, héroe."],
	"aurelio>salitre": ["Noble marinero, no deseo haceros daño.", "Pues yo sí deseo que me dejes pescar. ¡En guardia, rubiales!"],
	"voltia>aurelio": ["¡Bonita espada! ¿Funciona con pilas?", "Funciona con honor, señorita. Y no se agota."],
	"aurelio>toki": ["Guardián, ¿cuánto tiempo lleváis esperando?", "Desde antes. De tu castillo. De tu lengua. Habla menos."],
	"osario>aurelio": ["Sir Aurelio, le traigo un formulario de defunción. Firme abajo.", "Me temo que hoy no llevo pluma. Solo espada."],
	"morvane>morvane": ["¿Un impostor? Qué halago tan insolente.", "El impostor eres tú. Mi maldad es de origen."],
	"morvane>salitre": ["Apártate, viejo, o te hundiré con tu barca.", "He sacado botas del mar con más encanto que tú."],
	"morvane>voltia": ["Tanta luz... qué mal gusto.", "¿Y tú? ¿Te vistes a oscuras o es a propósito?"],
	"toki>morvane": ["Sombra pequeña. Piedra grande.", "Haré gravilla contigo para el camino de mi castillo."],
	"osario>morvane": ["Me manda usted mucha clientela, Lord Morvane. Muy agradecido.", "Entonces te gustará saber que hoy traigo uno más: tú."],
	"salitre>salitre": ["¡Eh! Ese gorro es mío.", "Y ese pez que llevas en el bolsillo, también. ¡Ladrón!"],
	"voltia>salitre": ["Agua y electricidad, abuelo. ¿Seguro que quieres seguir?", "He toreado anguilas más grandes que tú, chispita."],
	"salitre>toki": ["¡Menudo peñasco! Me valdrías de ancla.", "Me hundieron una vez. El mar se apartó."],
	"salitre>osario": ["Oye, capucha, ¿tus muertos pican el anzuelo?", "Solo los que no saben que lo están. ¿Se encuentra usted bien?"],
	"voltia>voltia": ["¡Yo llegué primero!", "¡Yo ya había llegado cuando tú llegabas!"],
	"voltia>toki": ["¡Vamos, vamos, vamos! ¿Es que nunca te mueves?", "Me moví en mil doscientos. Fue suficiente."],
	"voltia>osario": ["¿Siempre arrastras eso? ¡Con ruedas irías el doble de rápido!", "Señorita, a mi destino todo el mundo llega puntual."],
	"toki>toki": ["...", "... Bien dicho."],
	"osario>toki": ["Disculpe, ¿está usted vivo, muerto o es decorativo?", "Sí."],
	"kaze>kaze": ["Tu guardia es idéntica a la mía.", "Entonces ganará quien dé medio paso menos."],
	"kaze>aurelio": ["Mucha espada. Poco equilibrio.", "Y vos, descalza. Admiro el valor, maestra."],
	"morvane>kaze": ["¿Sin armas? Esto será un insulto breve.", "Dos manos y dos pies. Contra ti me sobran tres."],
	"salitre>kaze": ["¿No tendrás frío en los pies, hija?", "El suelo me dice dónde estás. Y el viento, que hueles a sardina."],
	"voltia>kaze": ["¡Te doy veinte vueltas antes de que levantes el pie!", "Perfecto. Te espero en la veintiuna."],
	"kaze>toki": ["Maestro Toki, ¿un consejo?", "No te muevas. Funciona."],
	"osario>kaze": ["Tiene el pulso bajísimo. ¿Seguro que no es clienta mía?", "Se llama respirar. Pruébelo."],
	"flambe>kaze": ["¡Una patada alta! ¡El público adora las patadas altas!", "La primera es gratis. La segunda la cobro."],
	"lumen>aurelio": ["Mi galán. Te di un amanecer en cada escena.", "Entonces ya sabéis cómo acaba esta, señor. Con el sol saliendo."],
	"lumen>morvane": ["Mi villano favorito. Naciste para perder en el último rollo.", "He leído ese guion. Me he comido al guionista."],
	"lumen>salitre": ["Tú eras relleno, viejo. Un plano de barcas entre dos batallas.", "Pues el relleno viene con ancla, amigo."],
	"lumen>voltia": ["Demasiado rápida. Me gastas la película, niña.", "¡Pues ponla a sesenta por segundo, abuelo!"],
	"lumen>toki": ["Un decorado que habla. Qué error de montaje.", "Estaba aquí. Antes de la luz."],
	"lumen>osario": ["Fraile, prepare nueve fosas. Hoy se acaba el reparto.", "Diez. Siempre cavo una de más."],
	"lumen>flambe": ["¿Fuego en mi sala? El celuloide arde, insensato.", "Mon ami... ¿y por qué cree que he venido?"],
	"lumen>kaze": ["Veinticuatro golpes por segundo. ¿Podrás seguirme?", "Me basta con ver uno."],
	"lumen>filomena": ["Señora, aquí los hilos los muevo yo.", "¡Este tiene la cabeza llena de humo! — Por una vez, estamos de acuerdo."],
	"fortuna>fortuna": ["Esa baraja está marcada.", "Claro. La marqué yo. ¿Y la tuya?"],
	"fortuna>aurelio": ["Tienes cara de no haberte tirado un farol en la vida.", "La verdad gana siempre, señora. Aunque pague menos."],
	"fortuna>morvane": ["¿Tu alma contra mi baraja?", "La mía la perdí hace siglos. Subo con la tuya."],
	"fortuna>salitre": ["Me debes tres barcos y una pata de palo, Salitre.", "¡La pata era de mi primo! ¡Doble o nada, bruja!"],
	"fortuna>voltia": ["¿Qué probabilidad hay de que te estés quieta?", "¡Cero coma cero! ¡Y ya la he calculado dos veces!"],
	"fortuna>toki": ["No hay manera. Es la mejor cara de póquer que he visto.", "Es mi cara."],
	"osario>fortuna": ["Al final, señora, la casa gana siempre. La mía.", "Entonces reparte, fraile. Pago yo la última ronda."],
	"flambe>fortuna": ["Madame, apuesto el bigote a que gano.", "Acepto. Me hacía falta un cepillo."],
	"kaze>fortuna": ["No creo en la suerte. Creo en la práctica.", "Yo practico la suerte ocho horas al día, cielo."],
	"filomena>fortuna": ["¡Hace trampas! ¡Lo he visto! — Don Astilla, usted lleva un as en la manga.", "Cuatro, querida. Los he contado."],
	"lumen>fortuna": ["En mi película no hay azar. Todo está escrito.", "Entonces ya sabrás qué carta llevo. ¿No? Qué lástima."],
	"misiva>misiva": ["Perdone, esta ruta es la mía.", "Y ese perro es el mío. ¿O son dos?"],
	"misiva>aurelio": ["Sir Aurelio, cuarenta cartas de admiradores. Y una factura del peluquero.", "Las cartas, sobre la mesa. La factura, a nombre de Morvane."],
	"misiva>morvane": ["¿Lord Morvane? Le devuelven todas las amenazas. Mal franqueadas.", "Imposible. Puse sello en cada maldición."],
	"salitre>misiva": ["¡Mensajes en botella, hija! Más baratos y sin perro.", "Llevo entregados sesenta y dos. Todos decían «huele a pescado»."],
	"misiva>voltia": ["Traigo un telegrama para usted, señorita.", "¡Ya lo he leído! ¡Y contestado! ¡Y me han contestado!"],
	"misiva>toki": ["¿Vive usted aquí o es usted el buzón?", "Prueba. A meter la carta."],
	"osario>misiva": ["¿Tiene algo para mis inquilinos? Reciben muy poco.", "Publicidad, sobre todo. Se la dejo junto a la cruz."],
	"flambe>misiva": ["¡Mademoiselle, deme mi correo, que ardo en deseos!", "Por eso mismo. Las tres últimas llegaron a su mano y salieron por la chimenea."],
	"misiva>kaze": ["Un paquete para usted. Pesa poquísimo.", "Es silencio. Déjelo donde no haga ruido."],
	"misiva>filomena": ["Una carta para Don Astilla. De su madre.", "¡Mi madre es un armario! — Démela, joven. Ya se la leo yo."],
	"fortuna>misiva": ["¿Qué hay en el paquete, cielo? Te doy tres contra uno.", "Ni yo lo sé, señora. Por eso me aparto."],
	"lumen>misiva": ["No espero correspondencia. Aquí nadie sabe mi nombre.", "Por eso he tardado tanto. Firme donde pone «a quien esté mirando»."],
	"lumen>lumen": ["Dos proyectores y una sola pantalla.", "Uno de los dos es la copia. Y yo tengo el negativo."],
	"filomena>filomena": ["¡Ese de ahí me ha copiado la cara! — Y esa señora, el sombrero.", "¡El original soy yo! — Qué situación tan incómoda."],
	"filomena>aurelio": ["¡Eh, rubio! ¿Eso es pelo o un flan? — Discúlpele, caballero.", "No hay ofensa, señora. Y es pelo. Todo pelo."],
	"morvane>filomena": ["Una dama y su juguete. ¿Cuál de los dos gritará primero?", "¡Tu sastre, cuando te vea! — Don Astilla, por favor."],
	"salitre>filomena": ["Ese muñeco tiene que flotar de maravilla.", "¡Y tú también, barril! — Le ruego que no se lo tenga en cuenta."],
	"voltia>filomena": ["¿Hilos? ¿En serio? ¡Si ya existe la radio!", "¡A esta se le ha cruzado un cable! — Qué bochorno, señorita."],
	"filomena>toki": ["¡Mira, un pisapapeles! — Perdónele. Ha viajado poco.", "Madera. Se pudre. Espero."],
	"osario>filomena": ["Buenas tardes. ¿El pequeño es de pino? Trabajo mucho el pino.", "¡Que no me mida! ¡Socorro! — Calma. Es deformación profesional."],
	"filomena>flambe": ["¡Tú, antorcha, ni te acerques! — Compréndalo. Es de madera.", "¡Madame, le prometo que hoy no estornudo!"],
	"kaze>filomena": ["Dos cuerpos y una sola intención. Interesante.", "¡Esta rompe tablas! ¡TABLAS! — Respire, Don Astilla. Como ella."],
	"flambe>flambe": ["¡Imposteur! ¡Ese bigote es mío!", "Mon cher, el mío es natural. El tuyo lleva pegamento."],
	"flambe>aurelio": ["¡Mesdames et messieurs, con ustedes: un señor en leotardos!", "Es una armadura. Y vos, caballero, estáis ardiendo."],
	"flambe>morvane": ["¡Qué tenebroso! ¿Has pensado en hacer de villano, a sueldo?", "Ya lo hago gratis. Por vocación."],
	"salitre>flambe": ["¡Hombre al fuego! ¿Te echo un cubo?", "¡Non, non! ¡El agua no, que me riza el bigote!"],
	"voltia>flambe": ["¡Un trapecio! ¿Y no tienes nada con motor?", "Mademoiselle, el arte no lleva enchufe."],
	"flambe>toki": ["¡Y ahora, el forzudo! ¿Un saludo al público?", "No."],
	"osario>flambe": ["Sin red y ardiendo. Le voy tomando las medidas, ¿de acuerdo?", "¡Que el ataúd tenga lentejuelas, s'il vous plaît!"],
	"osario>osario": ["Compañero, este difunto es de mi parroquia.", "Traiga los papeles. Yo traigo la pala."],
}

## Tras ganar: contra alguien en concreto, o una de las generales.
const WIN := {
	"aurelio": {"*": ["Levantaos con orgullo. Habéis luchado bien.", "La luz no vence: simplemente vuelve cada mañana.", "¿Se me ha movido el tupé? No. Todo en orden."],
		"morvane": "Ni toda tu sombra llega a tapar un amanecer.", "voltia": "Rápida como el rayo. Pero al rayo también se le ve venir."},
	"morvane": {"*": ["¡Ja, ja, ja! Barred esto.", "Tu miedo tiene un bouquet excelente.", "No te mato por pereza, no por piedad."],
		"aurelio": "Apágate ya, velita.", "osario": "Uno más para tu cementerio, fraile. Cávalo tú mismo."},
	"salitre": {"*": ["¡A la cazuela!", "La mar no perdona, y yo tampoco. ¿Quién tiene hambre?", "Demasiado pequeño. Lo devuelvo al agua."],
		"flambe": "Marchando una de trapecista a la brasa.", "voltia": "Chispita, con agua no se juega.", "toki": "¡Ya tengo ancla nueva!"},
	"voltia": {"*": ["¿Ya está? Me ha sobrado tiempo para un café.", "¡Récord! Que alguien lo apunte.", "El futuro ha llegado. Tú te lo has perdido."],
		"toki": "¡Venga, que ya te levantas el siglo que viene!", "salitre": "Abuelo, te dije que te secaras primero."},
	"toki": {"*": ["Esperaré. Al siguiente.", "Caíste. Yo también caí. Tardé siglos en levantarme.", "..."],
		"voltia": "Correr. Cansa.", "osario": "Mis muertos. Descansan. Aprende."},
	"flambe": {"*": ["¡Merci, merci! ¡Flores no, que se queman!", "Mil veces me he caído. Mil una me he levantado. Hoy te toca a ti.", "¿Un bis? ¿No? ¿Nadie?"],
		"toki": "¡Vuelve cuando aprendas a volar, mon rocher!", "aurelio": "Bonito tupé. El mío alumbra."},
	"kaze": {"*": ["Medio paso. Esa era toda la diferencia.", "Tú golpeaste nueve veces. Yo, una.", "Otra vez, desde el principio. Y respira."],
		"voltia": "Correr no es llegar.", "morvane": "Espada grande, ángulo pequeño.", "flambe": "Mucho vuelo. Poco aterrizaje."},
	"fortuna": {"*": ["La banca gana. La banca soy yo.", "No es suerte, cielo. Bueno, un poco sí.", "¿Otra mano? Tú pones la cara."],
		"kaze": "Tanto practicar para que salga un seis.", "salitre": "Con esto son cuatro barcos, Salitre.", "toki": "Hasta las piedras parpadean si esperas lo bastante."},
	"misiva": {"*": ["Entregado. Que tenga usted un buen día.", "Ni lluvia, ni nieve, ni puñetazos. El correo llega.", "¡Remite, suelta! Eso no es un hueso. Bueno, sí."],
		"voltia": "Lento, pero con acuse de recibo.", "toki": "Lo dejo aquí, que ya veo que está en casa.", "morvane": "Su derrota, Lord Morvane. Contra reembolso."},
	"lumen": {"*": ["Corten. Otra toma, por favor.", "Una actuación correcta. Olvidable, pero correcta.", "No llores: en la siguiente sesión vuelves a estar vivo."]},
	"umbra": {"*": ["Fundido a negro.", "No habrá otra sesión.", "Tu escena ha quedado en el suelo de la sala de montaje."]},
	"filomena": {"*": ["¡Y sin despeinarme! — Si no tienes pelo, querido.", "¡Que pase el siguiente! — Gracias por asistir a nuestra función.", "¿He estado bien? — Has estado insoportable. Como siempre."],
		"osario": "¡De pino, dice! ¡Soy de haya! — Enhorabuena, Don Astilla.", "flambe": "¡Que alguien apague a ese señor! — Con educación, por favor.", "toki": "¡He ganado a una pared! — Y qué orgulloso está."},
	"osario": {"*": ["Descanse en paz. Pero no aquí, que está recién fregado.", "Su plaza está lista. Tiene vistas a un ciprés.", "Mis muchachos le han cogido cariño."],
		"flambe": "Le avisé: sin red.", "voltia": "Preciosa radiografía la suya, por cierto.", "toki": "Lo apunto como «lápida, usada»."},
}

const TAUNT := {
	"fortuna": ["¿Subes o te plantas?", "Te lo leo en la cara."],
	"misiva": ["Firme aquí. Y aquí.", "¿Está usted en casa?"],
	"lumen": ["Se está haciendo tarde.", "Otra toma."], "umbra": ["Se acaba la cinta.", "Oscuridad."],
	"filomena": ["¡Buuu! ¡Fuera! — Don Astilla...", "¡Más torpe y no naces! — Discúlpele."],
	"aurelio": ["Después de vos.", "Tomaos vuestro tiempo."], "morvane": ["Acércate. Si puedes.", "Qué aburrimiento."],
	"salitre": ["¡Huele a cena!", "¿Eso es todo, sardina?"], "voltia": ["¡Taaarde!", "¿Te mando un telegrama?"],
	"kaze": ["Ven. Medio paso más.", "Corrige esa guardia."], "flambe": ["¿Hace frío o soy yo?", "¡Et voilà!"], "toki": ["Zzz...", "Espero."], "osario": ["Siguiente, por favor.", "Vaya eligiendo caja."],
}


## [[lado que habla, texto], [lado, texto]]
static func talk(a: String, b: String) -> Array:
	if TALK.has(a + ">" + b):
		var t: Array = TALK[a + ">" + b]
		return [[0, t[0]], [1, t[1]]]
	var r: Array = TALK[b + ">" + a]
	return [[1, r[0]], [0, r[1]]]


static func win(who: String, loser: String) -> String:
	# Entre viejos conocidos se dicen otras cosas
	var ours := Encuentros.win(who, loser)
	if ours != "" and randf() < 0.6: return ours
	var w: Dictionary = WIN[who]
	if w.has(loser) and randf() < 0.6:
		return w[loser]
	return w["*"][randi() % w["*"].size()]


static func taunt(who: String) -> String:
	return TAUNT[who][randi() % TAUNT[who].size()]
