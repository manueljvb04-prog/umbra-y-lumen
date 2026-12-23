class_name Rellano
extends RefCounted
## Los rellanos de la Torre: a veces el ascensor se para entre dos pisos y hay alguien
## esperando. No se pelea: se hace un trato, o no. Uno por cada cinco pisos.
## Lo que va a pasar se decide al llegar y se guarda con la subida: salir y volver a entrar
## no cambia la suerte. Los textos se pueden retocar sin miedo.

## say: lo que dice al llegar ({a} y {b} son mejoras). face: con qué cara.
const HOSTS := {
	"fortuna": {"title": "UNA PARTIDITA", "say": "Cincuenta por ciento, cielo. Ni una carta marcada. Bueno, una.", "face": "smug"},
	"osario": {"title": "OFERTA DE TEMPORADA", "say": "Tengo género de primera mano. De segunda, si contamos al anterior dueño. Se paga en vida.", "face": "calm"},
	"filomena": {"title": "INSULTOS GRATIS", "say": "¡MIRA QUIÉN SUBE! ¡SI ES EL FELPUDO CON PATAS! — Buenas tardes. Lo siento muchísimo.", "face": "calm"},
	"salitre": {"title": "EL PUCHERO", "say": "¡Pasa, pasa! Hay guiso. No preguntes de qué, que tampoco me acuerdo.", "face": "happy"},
	"misiva": {"title": "PAQUETE SIN REMITE", "say": "Traigo esto para el piso de arriba. Hace un ruidito. ¿Lo recoge usted?", "face": "happy"},
	"toki": {"title": "EL TRUEQUE", "say": "Tú. Das «{a}». Yo. Doy «{b}». Justo.", "face": "calm"},
	"kaze": {"title": "CLASE PARTICULAR", "say": "Tu «{a}» tiene un fallo. Puedo corregirlo. Va a doler.", "face": "angry"},
}
const BET := 0.25                # vida que se juega con Fortuna: gana el doble o la pierde
const PRICES := [0.15, 0.25, 0.40]      # lo que cobra Osario según la rareza
const STEW := 0.35
const LESSON := 0.20
const BOMB := 0.15
const FLOOR := 0.08              # ningún trato deja a nadie con menos que esto


## ¿Toca parada antes del piso n? Una por cada cinco: en el tercero o justo antes del guardián.
static func due(t: Torre) -> bool:
	if t.floor_ - t.landing < 4: return false
	return t.floor_ % 5 == 0 or (t.floor_ % 5 == 3 and randf() < 0.5)


static func make(t: Torre) -> Dictionary:
	var pool := HOSTS.keys().filter(func(k: String) -> bool: return k != t.who and k != t.last_host and _fits(t, k))
	var id: String = pool[randi() % pool.size()]
	var v := {"id": id, "luck": randi() % 100, "a": "", "b": "", "said": "", "face": "", "good": true}
	match id:
		"osario":
			var goods := _goods(t, 1, ["fiambrera"])
			v.a = goods.pop_at(randi() % goods.size())
			var rich := goods.filter(func(p: String) -> bool: return Torre.PERKS[p].r == (2 if Torre.PERKS[v.a].r == 1 else 1))
			v.b = (rich if not rich.is_empty() else goods)[randi() % (rich if not rich.is_empty() else goods).size()]
		"misiva":
			var list := _goods(t, 0)
			v.a = list[randi() % list.size()]
		"toki":
			v.a = _swappable(t)[randi() % _swappable(t).size()]
			var up := _goods(t, Torre.PERKS[v.a].r + 1, [v.a])
			v.b = up[randi() % up.size()]
		"kaze":
			var mine := _teachable(t)
			v.a = mine[randi() % mine.size()]
	return v


static func _fits(t: Torre, id: String) -> bool:
	match id:
		"toki": return not _swappable(t).is_empty() and not _goods(t, 2).is_empty()
		"kaze": return not _teachable(t).is_empty()
		"osario": return _goods(t, 1).size() > 2
		"misiva": return not _goods(t, 0).is_empty()
	return true


## Mejoras que aún le sirven, de cierta rareza para arriba.
static func _goods(t: Torre, rare: int, but: Array = []) -> Array:
	return Torre.PERKS.keys().filter(func(p: String) -> bool: return Torre.PERKS[p].r >= rare and t.fits(p) and p not in but and p != "cristal")


## Lo que Toki acepta: algo que se lleve y que no sea ya de lo mejor.
static func _swappable(t: Torre) -> Array:
	return t.perks.keys().filter(func(p: String) -> bool: return Torre.PERKS[p].r < 2 and not _goods(t, Torre.PERKS[p].r + 1, [p]).is_empty())


static func _teachable(t: Torre) -> Array:
	return t.perks.keys().filter(func(p: String) -> bool: return t.perks[p] < Torre.PERKS[p].v.size())


static func price(id: String) -> float:
	return PRICES[Torre.PERKS[id].r]


static func title(t: Torre) -> String:
	return HOSTS[t.visit.id].title


## Lo que se lee en el bocadillo: el saludo o, hecho el trato, el resultado.
static func line(t: Torre) -> String:
	if t.visit.said != "": return t.visit.said
	return (HOSTS[t.visit.id].say as String).replace("{a}", _name(t.visit.a)).replace("{b}", _name(t.visit.b))


static func face(t: Torre) -> String:
	return t.visit.face if t.visit.said != "" else HOSTS[t.visit.id].face


static func _name(id: String) -> String:
	return Torre.PERKS[id].n if id != "" else ""


static func _pay(t: Torre, k: float) -> bool:
	return t.left - k >= FLOOR


## Lo que se puede hacer: [rótulo, letra pequeña, si está al alcance]. La última es siempre irse.
static func options(t: Torre) -> Array:
	var v := t.visit
	if v.said != "": return [["Seguir subiendo", "", true]]
	var pc := func(k: float) -> String: return "%d\u00a0%%" % roundi(k * 100)
	match v.id:
		"fortuna": return [["Apostar vida", "Cara: ganas un %s. Cruz: pierdes un %s" % [pc.call(BET * 2), pc.call(BET)], _pay(t, BET)], ["Apostar la tinta", "Cara: la tinta a tope. Cruz: te quedas sin ella", t.meter >= 10.0], ["No jugar", "La banca lo lamenta mucho", true]]
		"osario": return [["Comprar «%s»" % _name(v.a), "%s. Cuesta un %s de vida" % [_what(t, v.a), pc.call(price(v.a))], _pay(t, price(v.a))], ["Comprar «%s»" % _name(v.b), "%s. Cuesta un %s de vida" % [_what(t, v.b), pc.call(price(v.b))], _pay(t, price(v.b))], ["Solo estaba mirando", "Eso dicen todos", true]]
		"filomena": return [["Aguantar el chaparrón", "Filomena te compensará con algo de comer", true], ["Contestarle", "Dos repartos extra, pero irá a chivarse: el rival pegará un 20\u00a0% más", true], ["Pasar de largo", "Los insultos te siguen por la escalera", true]]
		"salitre": return [["Repetir plato", "Casi siempre cura un %s. Casi siempre" % pc.call(STEW), true], ["Pedir solo la tinta del calamar", "Llena la tinta", t.meter < 100.0], ["No tener hambre", "Se lo toma fatal", true]]
		"misiva": return [["Abrirlo", "Puede ser una mejora. O puede ser el ruidito", _pay(t, BOMB)], ["Devolverlo", "Por las molestias, un reparto extra", true], ["No estar en casa", "Dejará un aviso", true]]
		"toki": return [["Aceptar", "«%s»: %s" % [_name(v.b), _what(t, v.b).to_lower()], true], ["Quedarte como estás", "Le da igual. Es una piedra", true]]
		"kaze": return [["Entrenar", "%s. Cuesta un %s de vida" % [_what(t, v.a), pc.call(LESSON)], _pay(t, LESSON)], ["Otro día", "«Otro día» es como empieza todo el mundo", true]]
	return []


static func _what(t: Torre, id: String) -> String:
	return Torre.text(id, t.perks.get(id, 0) + 1)


## Cierra el trato. Devuelve false si no se podía.
static func choose(t: Torre, i: int) -> bool:
	var list := options(t)
	if i < 0 or i >= list.size() or not list[i][2]: return false
	var v := t.visit
	if v.said != "":
		t.visit = {}
		return true
	if i == list.size() - 1:
		return _end(v, {"fortuna": "Una retirada a tiempo. Qué aburrimiento.", "osario": "Le guardo la talla. Vuelva cuando esté peor.", "filomena": "¡COBARDE! ¡Y ENCIMA ANDA RARO! — Que tenga usted buen día.", "salitre": "¡Pues más para mí! Y para el gato. Que en paz descanse.", "misiva": "Le dejo un papelito. Pone que ha estado usted aquí.", "toki": "Bien.", "kaze": "Entonces sube. El fallo sube contigo."}[v.id], "calm", true)
	match v.id:
		"fortuna":
			var heads: bool = v.luck < 50
			if i == 0: t.left = minf(1.0, t.left + BET * 2) if heads else t.left - BET
			else: t.meter = 100.0 if heads else 0.0
			return _end(v, "Cara. Hay que ver lo que hace la inocencia." if heads else "Cruz. No llores, que se te corre la vida.", "happy" if heads else "smug", heads)
		"osario":
			var id: String = [v.a, v.b][i]
			t.left -= price(id)
			t.gain(id)
			return _end(v, "Que lo disfrute. No admito devoluciones, ni a usted.", "happy", true)
		"filomena":
			if i == 0:
				t.left = minf(1.0, t.left + 0.20)
				return _end(v, "¡... Y TU SOMBRERO TAMBIÉN ES FEO! — Tenga, un bocadillo. De verdad que lo siento.", "calm", true)
			t.deals += 2
			t.foe.might *= 1.2
			return _end(v, "¡¿QUÉ ME HAS LLAMADO?! ¡TE VAS A ENTERAR! — Le ha dejado sin palabras. Quédese estas cartas.", "happy", true)
		"salitre":
			if i == 1:
				t.meter = 100.0
				return _end(v, "¡Hala, de un trago! Se te va a quedar la lengua negra hasta el martes.", "happy", true)
			var fine: bool = v.luck < 78
			t.left = minf(1.0, t.left + STEW) if fine else maxf(FLOOR, t.left - 0.12)
			return _end(v, "¡Así me gusta! Rebaña, que lo del fondo es lo que alimenta." if fine else "Uy. Ese trozo se movía. Échate un rato, anda.", "happy" if fine else "hurt", fine)
		"misiva":
			if i == 1:
				t.deals += 1
				return _end(v, "Devuelto. Firme aquí, aquí y en el perro.", "happy", true)
			if v.luck < 70:
				t.gain(v.a)
				return _end(v, "¡Anda, si era «%s»! Alguien le quiere a usted." % _name(v.a), "happy", true)
			t.left -= BOMB
			return _end(v, "Ah. Ese era el ruidito.", "hurt", false)
		"toki":
			t.lose(v.a)
			t.gain(v.b)
			return _end(v, "Trato. Buena piedra.", "calm", true)
		"kaze":
			t.left -= LESSON
			t.gain(v.a)
			return _end(v, "Mejor. Mañana, otra vez. Desde el principio.", "happy", true)
	return false


static func _end(v: Dictionary, said: String, look: String, good: bool) -> bool:
	v.said = said
	v.face = look
	v.good = good
	return true
