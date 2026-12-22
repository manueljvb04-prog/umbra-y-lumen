class_name Caos
extends RefCounted
## Las reglas de la Ruleta de Fortuna: nombre, explicación y color de su casilla.
## Lo que hace cada una está donde toca (Fighter y Match) preguntando game.on("luna").

const RULES := {
	"luna": ["Gravedad de luna", "Los saltos no se acaban nunca", Color("7f9ad8")],
	"fuego": ["Pista en llamas", "Los dos ardéis de principio a fin", Color("e0683a")],
	"tinta": ["Tinta infinita", "Supers gratis para todo el mundo", Color("8a5ac8")],
	"tallas": ["Gigante y diminuto", "Uno crece y el otro encoge", Color("5f9a58")],
	"hielo": ["Suelo helado", "Frenar es cosa de otros", Color("6fc3d8")],
	"aires": ["Por los aires", "Todos los golpes levantan del suelo", Color("d8b04c")],
	"cambio": ["Cambio de papeles", "Cada uno pelea con el personaje del otro", Color("d0609a")],
	"cristal": ["De cristal", "Todo pega el doble", Color("c8464a")],
}
const SPIN := 165                # frames de cada tirada
const STOP := 105                # cuándo se para la ruleta dentro de la tirada
const TO_WIN := 3
const BIG := 1.35
const SMALL := 0.7


static func title(rules: Array) -> String:
	return "  +  ".join(rules.map(func(r: String) -> String: return RULES[r][0]))
