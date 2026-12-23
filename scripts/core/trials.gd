class_name Trials
extends RefCounted
## Retos de combos. Cada paso es el golpe que debe conectar, en orden y sin que se corte.
##   "5M"      ese golpe             "236M*"  su versión especial (Kime, fénix, hilos)
##   "@L"      golpe de Don Astilla  "5H+"    cargado un nivel; "5H++", dos
##   "~salto"  gesto que no golpea: ~salto, ~dash, ~aire (dash aéreo) o un movimiento (~214L)
## Opciones: gap (distancia), corner (contra la pared), meter (tinta), doll (muñeco tras el rival), card (carta ya robada).
## Todos tienen solución: la busca tests.gd (solve) y la guarda en demos.gd para la demostración.

const LIST := {
	"aurelio": [
		{"name": "Primeros pasos", "tip": "Pulsa cada golpe cuando conecte el anterior", "steps": ["5L", "5M", "5H"]},
		{"name": "Hacia el sol", "tip": "Haz el movimiento del Paso Solar mientras cae el 5H", "steps": ["5L", "5M", "5H", "214L"]},
		{"name": "Por las nubes", "tip": "Mantén arriba en cuanto conecte el 2H", "steps": ["2H", "~salto", "jM", "jH"]},
		{"name": "Por lo bajo", "tip": "Los dos primeros hay que bloquearlos agachado", "steps": ["2L", "2M", "5H", "214L"]},
		{"name": "Doble vuelo", "tip": "El segundo salto cancela el jM", "steps": ["2H", "~salto", "jM", "~salto", "jM", "jH"]},
		{"name": "Sentencia", "tip": "Los dos medios giros, durante el Paso Solar", "meter": 50, "steps": ["5L", "5M", "5H", "214L", "super"]},
	],
	"morvane": [
		{"name": "Peso muerto", "tip": "Es lento: no te adelantes", "steps": ["5L", "5M", "5H"]},
		{"name": "Siega", "tip": "Abajo y adelante a la vez con el fuerte", "steps": ["5L", "2M", "3H"]},
		{"name": "Segador", "tip": "El 214H lo lleva hasta la pared", "steps": ["5L", "5M", "5H", "214H"]},
		{"name": "Vuelo del cuervo", "tip": "Salta en cuanto conecte el 2H", "steps": ["2H", "~salto", "jM", "jH"]},
		{"name": "Cadalso", "tip": "Abajo y fuerte en el aire", "steps": ["2M", "2H", "~salto", "jM", "j2H"]},
		{"name": "Eclipse", "tip": "La ola lo sujeta mientras llega el super", "meter": 50, "steps": ["5M", "5H", "236M", "super"]},
	],
	"salitre": [
		{"name": "Buenos modales", "tip": "Tres golpes, sin prisas", "steps": ["5L", "5M", "5H"]},
		{"name": "Picó", "tip": "El Anzuelo trae al rival a tus pies", "steps": ["5L", "5M", "5H", "214L"]},
		{"name": "Red y caña", "tip": "Enredado, tienes tiempo de sobra", "gap": 170, "steps": ["236L", "5M", "5H"]},
		{"name": "Pez volador", "tip": "Salta en cuanto conecte el 2H", "steps": ["2H", "~salto", "jM", "jH"]},
		{"name": "Remolino", "tip": "A un enredado sí se le puede agarrar en pleno combo", "gap": 110, "steps": ["236L", "63214L"]},
		{"name": "La Gran Captura", "tip": "Red, y el super pegado a él", "gap": 110, "meter": 50, "steps": ["236L", "super"]},
	],
	"voltia": [
		{"name": "Calentando", "tip": "Es la más rápida: pulsa seguido", "steps": ["5L", "5M", "5H"]},
		{"name": "Descarga", "tip": "El 2M también encadena con el 5H", "steps": ["5L", "5M", "2M", "5H", "236L"]},
		{"name": "Cortocircuito", "tip": "El Relámpago fuerte rebota en la pared", "steps": ["5L", "5M", "5H", "236H"]},
		{"name": "Alta tensión", "tip": "Salto, M, otro salto y vuelta a empezar", "steps": ["2H", "~salto", "jM", "~salto", "jM", "jH"]},
		{"name": "Destello", "tip": "El Único corta el 5H y te deja seguir", "steps": ["5M", "5H", "~U", "5L", "5M", "5H"]},
		{"name": "Apagón", "tip": "Relámpago y super", "meter": 50, "steps": ["5M", "5H", "236L", "super"]},
	],
	"toki": [
		{"name": "Tres piedras", "tip": "Despacio. Pero seguido", "steps": ["5L", "5M", "5H"]},
		{"name": "Avalancha", "tip": "El Coloso no se detiene", "steps": ["5L", "5M", "5H", "214L"]},
		{"name": "Montaña arriba", "tip": "Mantén arriba al conectar el 2H", "steps": ["2H", "~salto", "jM", "jH"]},
		{"name": "Paciencia", "tip": "Mantén el botón hasta el primer destello y suelta", "steps": ["5M+", "2H"]},
		{"name": "Contra la pared", "tip": "Puño cargado: rebota y el Pilar lo recibe", "corner": true, "steps": ["5H+", "623L"]},
		{"name": "El Despertar", "tip": "El super, tras el puño", "meter": 50, "steps": ["5L", "5M", "5H", "super"]},
	],
	"osario": [
		{"name": "Tañido", "tip": "Tres cadenazos", "steps": ["5L", "5M", "5H"]},
		{"name": "Siega", "tip": "El barrido encadena tras el 5H", "steps": ["5L", "5M", "5H", "3H"]},
		{"name": "Al cielo", "tip": "Salta en cuanto conecte el 2H", "steps": ["2H", "~salto", "jM", "jH"]},
		{"name": "Arrastre", "tip": "La cadena te lo trae: remata", "steps": ["5M", "5H", "U"]},
		{"name": "Obediencia", "tip": "Deja el ánima fuera antes de empezar", "steps": ["~236M", "5M", "5H", "UO"]},
		{"name": "Danza Macabra", "tip": "La cadena lo trae y la procesión se lo lleva", "meter": 50, "steps": ["5M", "5H", "U", "super"]},
	],
	"flambe": [
		{"name": "Calistenia", "tip": "Uno, dos, tres. ¡Voilà!", "steps": ["5L", "5M", "5H"]},
		{"name": "Tragafuegos", "tip": "La llamarada, durante el 5H", "steps": ["5L", "5M", "2M", "5H", "236L"]},
		{"name": "Número aéreo", "tip": "Salta en cuanto conecte el 2H", "steps": ["2H", "~salto", "jM", "jH"]},
		{"name": "Pisotón", "tip": "Abajo y fuerte: rebotas en su cabeza y sigues", "steps": ["2H", "~salto", "jM", "j2H", "jM"]},
		{"name": "Fénix", "tip": "Coloca el aro y sopla a través de él", "gap": 380, "steps": ["~214L", "236L*"]},
		{"name": "Gran Final", "tip": "El hombre bala sale del 5H", "meter": 50, "steps": ["5L", "5M", "5H", "super"]},
	],
	"kaze": [
		{"name": "Kihon", "tip": "Lo básico, bien hecho", "steps": ["5L", "5M", "5H"]},
		{"name": "La distancia perfecta", "tip": "Golpea con la punta: tiene que salir ¡KIME!", "gap": 196, "steps": ["5M*"]},
		{"name": "Medio paso", "tip": "Kime y puñetazo en avance", "gap": 196, "steps": ["5M*", "236M"]},
		{"name": "Tobi", "tip": "Salta en cuanto conecte el 2H", "steps": ["2H", "~salto", "jM", "jH"]},
		{"name": "Kata", "tip": "Empieza bajo y termina avanzando", "steps": ["2L", "5M", "5H", "236M"]},
		{"name": "Ippon", "tip": "Un solo golpe, el definitivo", "meter": 50, "steps": ["5M", "5H", "236L", "super"]},
	],
	"filomena": [
		{"name": "Presentación", "tip": "Primero, ella sola", "steps": ["5L", "5M", "5H"]},
		{"name": "Dúo", "tip": "Mantén el Único y pulsa el ligero: muerde él. Luego sigue ella", "gap": 120, "steps": ["@L", "5M", "5H"]},
		{"name": "Peonza", "tip": "Lánzalo y pega tú mientras él gira", "gap": 150, "steps": ["@spin", "5M", "5H"]},
		{"name": "Tirón", "tip": "Con el muñeco detrás, los hilos te lo traen", "gap": 300, "doll": 150, "steps": ["236M*", "5L", "5M", "5H"]},
		{"name": "Enredo", "tip": "Enredado no puede defenderse: acércate y pega", "gap": 300, "doll": 150, "steps": ["236H*", "~dash", "5M", "5H"]},
		{"name": "Función de Gala", "tip": "Sube el telón tras el 5H", "meter": 50, "steps": ["5L", "5M", "5H", "super"]},
	],
	"fortuna": [
		{"name": "Pareja", "tip": "Tres golpes para romper el hielo", "steps": ["5L", "5M", "5H"]},
		{"name": "Mano ganadora", "tip": "El naipe, durante el 5H", "steps": ["5L", "2M", "5H", "236L"]},
		{"name": "Escalera al cielo", "tip": "Salta en cuanto conecte el 2H", "steps": ["2H", "~salto", "jM", "jH"]},
		{"name": "As en la manga", "tip": "Llevas Bastos: el primer golpe lo lanza. Salta tras él", "card": 2, "steps": ["2H", "~salto", "jM", "~salto", "jM", "jH"]},
		{"name": "Tira los dados", "tip": "Salga lo que salga, el dado cierra el combo", "steps": ["5M", "5H", "214L"]},
		{"name": "Todo o Nada", "tip": "La tragaperras cae sola sobre el rival", "meter": 50, "steps": ["5L", "5M", "5H", "super"]},
	],
	"misiva": [
		{"name": "Primer reparto", "tip": "Sello, bolsa y bolsazo", "steps": ["5L", "5M", "5H"]},
		{"name": "Con acuse de recibo", "tip": "La carta, durante el 5H", "steps": ["5L", "2M", "5H", "236M"]},
		{"name": "Correo aéreo", "tip": "Salta en cuanto conecte el 2H", "steps": ["2H", "~salto", "jM", "jH"]},
		{"name": "Doble franqueo", "tip": "El segundo salto cancela el jM", "steps": ["2H", "~salto", "jM", "~salto", "jM", "jH"]},
		{"name": "¡Remite, trae!", "tip": "Silba, y corre hacia el rival mientras el perro se lo piensa", "gap": 330, "steps": ["U", "~dash", "5M", "5H"]},
		{"name": "Correo Urgente", "tip": "La avalancha sale durante el 5H", "meter": 50, "steps": ["5L", "5M", "5H", "super"]},
	],
	"proyec": [
		{"name": "Prueba de cámara", "tip": "Los latigazos llegan más lejos de lo que parece", "steps": ["5L", "5M", "5H"]},
		{"name": "Primer plano", "tip": "El cono de luz corta el 5H", "steps": ["5M", "5H", "U"]},
		{"name": "Plano aéreo", "tip": "Salta en cuanto conecte el 2H", "steps": ["2H", "~salto", "jM", "jH"]},
		{"name": "Rodando", "tip": "La bobina, durante el 5H", "steps": ["5L", "2M", "5H", "236L"]},
		{"name": "Luz cenital", "tip": "El 2H lo sube, el foco ligero lo caza al caer y el látigo remata", "steps": ["2H", "623L", "5M"]},
		{"name": "Última Sesión", "tip": "El rayo entra tras el 5H", "meter": 50, "steps": ["5L", "5M", "5H", "super"]},
	],
}
