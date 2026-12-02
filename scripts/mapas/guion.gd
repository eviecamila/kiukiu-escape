extends RefCounted
## Guiones: diálogos con preguntas, preguntas dentro de preguntas, vueltas y condiciones.
##
##   Holis, quieres una patada?
##   > sí
##       Ah bueno
##       Pateo
##   > no -> repite
##       Pego
##       Pero ya en serio...
##       No la quieres?
##
## Las reglas completas están en mapas/LEEME.md. Los guiones con llaves
## {sí: ... }{no: ... } de antes se siguen entendiendo.
##
## Se usa en el juego, en el editor y en la revisión del mapa; aquí no se dibuja nada.
##   await platicar(Guion.leer(texto, "Quién"))          (ver mundo/nivel.gd)

## Nombres que ya significan algo en una condición: no sirven como marca.
const INTERNOS = {"llave": "llave", "llaves": "llave", "huevo": "huevo", "huevos": "huevo",
	"gallina": "gallinas", "gallinas": "gallinas", "vez": "veces", "veces": "veces"}
## Si pegado a ">" viene esto, es una carita (>:v, >.<, >_<) y no una opción.
const CARITAS = ":;=()._<>^-*|/"
## Topes por si un guion se queda dando vueltas.
const PASOS_MAXIMOS = 2000
const ESTADOS_MAXIMOS = 600


# ------------------------------------------------------------ leer
## Regresa {"codigo": [...], "errores": [...], "avisos": [...], "preguntas": cuántas,
## "ponen": marcas que pone, "usan": marcas que pregunta, "viejo": si usa llaves}.
## quien vacío: cada renglón puede empezar con "Nombre: " (si no, es Narración).
## Aunque haya errores, siempre regresa algo que se puede jugar.
static func leer(texto: String, quien: String) -> Dictionary:
	var g = {"codigo": [], "errores": [], "avisos": [], "preguntas": 0, "ponen": [], "usan": [],
		"viejo": es_viejo(texto), "arbol": []}
	if g["viejo"]:
		g["arbol"] = _de_llaves(_leer_llaves(texto, quien, g["errores"]))
	else:
		g["arbol"] = _leer_sangria(texto, quien, g)
	_armar(g, quien)
	_revisar_vueltas(g)
	return g


## Un guion de un solo cuadro.
static func solo(quien: String, texto: String) -> Dictionary:
	return {"codigo": [{"op": "di", "quien": quien, "texto": texto, "n": 1}]}


## La forma de antes: alguna { seguida de un nombre y dos puntos.
static func es_viejo(texto: String) -> bool:
	for renglon in texto.split("\n"):
		var corte = inicio_comentario(renglon)
		if corte >= 0:
			renglon = renglon.left(corte)
		for i in renglon.length():
			if renglon[i] == "{" and (i == 0 or renglon[i - 1] != "\\") and _dos_puntos(renglon, i + 1) >= 0:
				return true
	return false


## Dónde empieza el comentario de un renglón (-1 si no tiene). Es un # al principio
## o después de un espacio, sin número pegado.
static func inicio_comentario(renglon: String) -> int:
	for i in renglon.length():
		if renglon[i] != "#":
			continue
		if i > 0 and renglon[i - 1] != " " and renglon[i - 1] != "\t":
			continue
		if i + 1 < renglon.length() and "0123456789".find(renglon[i + 1]) >= 0:
			continue
		return i
	return -1


## Los espacios y tabs con los que empieza un renglón.
static func sangria_de(renglon: String) -> String:
	var largo = 0
	while largo < renglon.length() and (renglon[largo] == " " or renglon[largo] == "\t"):
		largo += 1
	return renglon.left(largo)


## ¿Lo que se escriba debajo de este renglón va adentro de él? (para el editor)
static func abre_bloque(renglon: String) -> bool:
	var corte = inicio_comentario(renglon)
	if corte >= 0:
		renglon = renglon.left(corte)
	var cuerpo = renglon.strip_edges()
	return es_opcion(cuerpo) or (cuerpo.begins_with("? ") and cuerpo.find("->") < 0)


# ------------------------------------------------------------ forma nueva (con sangría)
static func _leer_sangria(texto: String, quien: String, g: Dictionary) -> Array:
	var raiz = []
	var pila = []
	var numero = 0
	for crudo in texto.split("\n"):
		numero += 1
		var renglon = crudo
		var corte = inicio_comentario(renglon)
		if corte >= 0:
			renglon = renglon.left(corte)
		renglon = renglon.replace("\\#", "#").replace("\\{", "{")
		var cuerpo = renglon.strip_edges()
		if cuerpo == "":
			continue
		var sangria = _sangria(renglon)
		if pila.is_empty():
			pila.append({"sangria": sangria, "hijos": raiz})
		var bajo = false
		while pila.size() > 1 and sangria < pila.back()["sangria"]:
			pila.pop_back()
			bajo = true
		var tope = pila.back()
		if sangria > tope["sangria"]:
			var arriba = null
			if not tope["hijos"].is_empty():
				arriba = tope["hijos"].back()
			if arriba != null and arriba["tipo"] == "di" and es_opcion(cuerpo) and not bajo:
				# Opciones con Tab debajo de su pregunta: también se vale.
				pila.append({"sangria": sangria, "hijos": tope["hijos"]})
			elif bajo:
				g["errores"].append("Renglón %d: su sangría no empata con ningún nivel; usa Tab igual que sus vecinos." % numero)
			elif arriba != null and (arriba["tipo"] == "opcion" or arriba["tipo"] == "si" or arriba["tipo"] == "sino"):
				pila.append({"sangria": sangria, "hijos": arriba["hijos"]})
			else:
				g["avisos"].append("Renglón %d: tiene Tab de más (no está dentro de ninguna opción)." % numero)
		elif sangria < tope["sangria"]:
			g["avisos"].append("Renglón %d: está más a la izquierda que el primer renglón." % numero)
			tope["sangria"] = sangria
		pila.back()["hijos"].append(_nodo(cuerpo, quien, numero, g))
	return raiz


static func _sangria(renglon: String) -> int:
	var total = 0
	for i in renglon.length():
		if renglon[i] == "\t":
			total += 4
		elif renglon[i] == " ":
			total += 1
		else:
			break
	return total


static func es_opcion(cuerpo: String) -> bool:
	if not cuerpo.begins_with(">"):
		return false
	return cuerpo.length() == 1 or CARITAS.find(cuerpo[1]) < 0


## Qué es un renglón.
static func _nodo(cuerpo: String, quien: String, numero: int, g: Dictionary) -> Dictionary:
	if cuerpo.begins_with("\\"):
		return _linea(cuerpo.substr(1), quien, numero)
	if cuerpo.begins_with("->"):
		return {"tipo": "salto", "a": _destino(cuerpo.substr(2), numero, g), "n": numero, "hijos": []}
	if cuerpo.begins_with("=="):
		var nombre = cuerpo.replace("=", "").strip_edges().to_lower()
		if ["", "fin", "repite", "repetir", "otra vez", "cortar"].has(nombre):
			g["errores"].append("Renglón %d: ponle otro nombre a ese ==." % numero)
		return {"tipo": "etiqueta", "nombre": nombre, "n": numero, "hijos": []}
	if es_opcion(cuerpo):
		return _opcion(cuerpo.substr(1).strip_edges(), numero, g)
	if cuerpo.begins_with("? "):
		var resto = cuerpo.substr(2).strip_edges()
		var flecha = ""
		var donde = resto.rfind("->")
		if donde >= 0:
			flecha = _destino(resto.substr(donde + 2), numero, g)
			resto = resto.left(donde).strip_edges()
		if resto.to_lower() == "si no" or resto.to_lower() == "sino":
			return {"tipo": "sino", "flecha": flecha, "n": numero, "hijos": []}
		return {"tipo": "si", "cond": _condicion(resto, numero, g), "flecha": flecha, "n": numero,
			"hijos": []}
	if cuerpo.begins_with("+ "):
		var marca = cuerpo.substr(2).strip_edges().to_lower()
		var valor = true
		if marca.begins_with("no "):
			valor = false
			marca = marca.substr(3).strip_edges()
		if marca == "" or _es_interno(marca):
			g["errores"].append("Renglón %d: «%s» no sirve como marca; usa otro nombre." % [numero, marca])
		elif valor and not g["ponen"].has(marca):
			g["ponen"].append(marca)
		return {"tipo": "marca", "marca": marca, "valor": valor, "n": numero, "hijos": []}
	if cuerpo.begins_with("{") or cuerpo.begins_with("}"):
		g["avisos"].append("Renglón %d: las llaves eran la forma de antes; ahora las opciones se escriben con >." % numero)
	return _linea(cuerpo, quien, numero)


static func _linea(cuerpo: String, quien: String, numero: int) -> Dictionary:
	var habla = quien if quien != "" else "Narración"
	var corte = cuerpo.find(": ")
	if quien == "" and corte > 0 and corte <= 20:
		habla = cuerpo.left(corte)
		cuerpo = cuerpo.substr(corte + 2)
	return {"tipo": "di", "quien": habla, "texto": cuerpo, "n": numero, "hijos": []}


## "opción ? condición -> destino" (lo de ? y lo de -> son opcionales).
static func _opcion(resto: String, numero: int, g: Dictionary) -> Dictionary:
	var flecha = ""
	var donde = resto.rfind("->")
	if donde >= 0:
		flecha = _destino(resto.substr(donde + 2), numero, g)
		resto = resto.left(donde).strip_edges()
	var cond = []
	var signo = resto.find(" ? ")
	if signo >= 0:
		cond = _condicion(resto.substr(signo + 3), numero, g)
		resto = resto.left(signo).strip_edges()
	if resto.ends_with(":"):
		resto = resto.left(resto.length() - 1).strip_edges()
	if resto == "":
		g["errores"].append("Renglón %d: esa opción no tiene nombre." % numero)
		resto = "..."
	return {"tipo": "opcion", "texto": resto, "cond": cond, "flecha": flecha, "n": numero, "hijos": []}


static func _destino(crudo: String, numero: int, g: Dictionary) -> String:
	var a = crudo.strip_edges().to_lower()
	if a == "repetir" or a == "otra vez":
		a = "repite"
	if a == "":
		g["errores"].append("Renglón %d: falta a dónde va la flecha ->." % numero)
	return a


static func _es_interno(texto: String) -> bool:
	var palabras = texto.split(" ", false)
	if palabras.size() == 0 or not INTERNOS.has(palabras[0]):
		return false
	return palabras.size() == 1 or (palabras.size() == 2 and palabras[1].is_valid_int())


## "no pateada y llave 2" -> lista de cosas que deben cumplirse todas.
static func _condicion(texto: String, numero: int, g: Dictionary) -> Array:
	var terminos = []
	for parte in texto.strip_edges().to_lower().split(" y "):
		var p = parte.strip_edges()
		var niega = false
		if p.begins_with("no "):
			niega = true
			p = p.substr(3).strip_edges()
		if p == "":
			g["errores"].append("Renglón %d: falta qué revisar después del ?." % numero)
			continue
		if _es_interno(p):
			var palabras = p.split(" ", false)
			var que = INTERNOS[palabras[0]]
			var cuantos = 1
			if palabras.size() == 2:
				cuantos = palabras[1].to_int()
			elif que == "veces":
				g["errores"].append("Renglón %d: a «veces» le falta el número, como ? veces 2." % numero)
			terminos.append({"no": niega, "que": que, "n": cuantos, "marca": ""})
		else:
			terminos.append({"no": niega, "que": "marca", "n": 1, "marca": p})
			if not g["usan"].has(p):
				g["usan"].append(p)
	return terminos


# ------------------------------------------------------------ del árbol a los pasos
static func _armar(g: Dictionary, quien: String):
	var etiquetas = {}
	var saltos = []
	_bloque(g["arbol"], g, -1, quien, etiquetas, saltos)
	for salto in saltos:
		if etiquetas.has(salto[1]):
			g["codigo"][salto[0]]["a"] = etiquetas[salto[1]]
		else:
			g["errores"].append("Renglón %d: no hay ningún == %s a dónde ir." % [salto[2], salto[1]])
			g["codigo"][salto[0]]["a"] = salto[0] + 1


## pregunta: el número del paso de la pregunta en cuya opción estamos (-1 afuera).
static func _bloque(nodos: Array, g: Dictionary, pregunta: int, quien: String, etiquetas: Dictionary,
		saltos: Array):
	var codigo = g["codigo"]
	var i = 0
	while i < nodos.size():
		var nodo = nodos[i]
		var sigue = null
		if i + 1 < nodos.size():
			sigue = nodos[i + 1]
		var tipo = nodo["tipo"]
		if tipo == "di":
			if sigue != null and sigue["tipo"] == "opcion":
				i = _pregunta(nodos, i + 1, nodo, g, quien, etiquetas, saltos)
				continue
			if sigue != null and sigue["tipo"] == "salto" and sigue["a"] == "repite" and pregunta >= 0:
				# El renglón justo arriba de "-> repite" es la nueva pregunta.
				codigo.append({"op": "repite", "ref": pregunta, "quien": nodo["quien"],
					"texto": nodo["texto"], "n": nodo["n"]})
				i += 2
				continue
			codigo.append({"op": "di", "quien": nodo["quien"], "texto": nodo["texto"], "n": nodo["n"]})
		elif tipo == "opcion":
			g["errores"].append("Renglón %d: la opción «%s» no tiene pregunta; ponla en el renglón de arriba." % [nodo["n"], nodo["texto"]])
			i = _pregunta(nodos, i, null, g, quien, etiquetas, saltos)
			continue
		elif tipo == "si":
			var revisa = codigo.size()
			codigo.append({"op": "si", "cond": nodo["cond"], "a_no": -1, "n": nodo["n"]})
			_adentro(nodo, g, pregunta, quien, etiquetas, saltos)
			if sigue != null and sigue["tipo"] == "sino":
				var brinco = codigo.size()
				codigo.append({"op": "salta", "a": -1, "n": sigue["n"], "auto": true})
				codigo[revisa]["a_no"] = codigo.size()
				_adentro(sigue, g, pregunta, quien, etiquetas, saltos)
				codigo[brinco]["a"] = codigo.size()
				i += 2
				continue
			codigo[revisa]["a_no"] = codigo.size()
		elif tipo == "sino":
			g["errores"].append("Renglón %d: «? si no» va justo después de un bloque «?», con la misma sangría." % nodo["n"])
			_adentro(nodo, g, pregunta, quien, etiquetas, saltos)
		elif tipo == "salto":
			var a = nodo["a"]
			if a == "fin" or a == "cortar":
				codigo.append({"op": "fin", "cortar": a == "cortar", "n": nodo["n"]})
			elif a == "repite":
				if pregunta < 0:
					g["errores"].append("Renglón %d: «-> repite» va dentro de una opción." % nodo["n"])
				else:
					codigo.append({"op": "repite", "ref": pregunta, "quien": "", "texto": "",
						"n": nodo["n"]})
			elif a != "":
				saltos.append([codigo.size(), a, nodo["n"]])
				codigo.append({"op": "salta", "a": -1, "n": nodo["n"]})
		elif tipo == "etiqueta":
			if etiquetas.has(nodo["nombre"]):
				g["errores"].append("Renglón %d: ya hay otro == %s." % [nodo["n"], nodo["nombre"]])
			else:
				etiquetas[nodo["nombre"]] = codigo.size()
		elif tipo == "marca":
			codigo.append({"op": "marca", "marca": nodo["marca"], "valor": nodo["valor"], "n": nodo["n"]})
		i += 1


## Lo que va dentro de una opción o de un "?", y al final su flecha.
static func _adentro(nodo: Dictionary, g: Dictionary, pregunta: int, quien: String,
		etiquetas: Dictionary, saltos: Array):
	var hijos = nodo["hijos"].duplicate()
	if nodo["flecha"] != "":
		hijos.append({"tipo": "salto", "a": nodo["flecha"], "n": nodo["n"], "hijos": []})
	if hijos.is_empty() and nodo["tipo"] != "opcion":
		g["avisos"].append("Renglón %d: ese «?» no tiene nada adentro (¿faltó el Tab?)." % nodo["n"])
	_bloque(hijos, g, pregunta, quien, etiquetas, saltos)


## Las opciones seguidas de una misma pregunta. Regresa por dónde seguir.
static func _pregunta(nodos: Array, desde: int, linea, g: Dictionary, quien: String,
		etiquetas: Dictionary, saltos: Array) -> int:
	var codigo = g["codigo"]
	var habla = quien if quien != "" else "Narración"
	var texto = "..."
	var renglon = nodos[desde]["n"]
	if linea != null:
		habla = linea["quien"]
		texto = linea["texto"]
		renglon = linea["n"]
	var numero = codigo.size()
	var paso = {"op": "pregunta", "quien": habla, "texto": texto, "opciones": [], "sigue": -1,
		"n": renglon}
	codigo.append(paso)
	g["preguntas"] += 1
	var al_final = []
	var vistas = {}
	var con_algo = false
	var j = desde
	while j < nodos.size() and nodos[j]["tipo"] == "opcion":
		var o = nodos[j]
		if vistas.has(o["texto"]) and o["cond"].is_empty():
			g["avisos"].append("Renglón %d: la opción «%s» está repetida." % [o["n"], o["texto"]])
		vistas[o["texto"]] = true
		paso["opciones"].append({"texto": o["texto"], "cond": o["cond"], "a": codigo.size()})
		_adentro(o, g, numero, quien, etiquetas, saltos)
		al_final.append(codigo.size())
		codigo.append({"op": "salta", "a": -1, "n": o["n"], "auto": true})
		if not o["hijos"].is_empty() or o["flecha"] != "":
			con_algo = true
		j += 1
	if not g["viejo"] and not con_algo and j < nodos.size() and nodos[j]["tipo"] == "di":
		var ultima = nodos[j - 1]
		g["avisos"].append("Renglón %d: «%s» no tiene nada adentro; si lo de abajo era suyo, ponle Tab." % [ultima["n"], ultima["texto"]])
	if paso["opciones"].size() > 4:
		g["avisos"].append("Renglón %d: más de 4 opciones tapan mucho la pantalla." % renglon)
	paso["sigue"] = codigo.size()
	for k in al_final:
		codigo[k]["a"] = codigo.size()
	return j


# ------------------------------------------------------------ revisar las vueltas
## A qué pasos se podría ir desde el paso i.
static func _destinos(codigo: Array, i: int) -> Array:
	var c = codigo[i]
	var op = c["op"]
	if op == "fin":
		return []
	if op == "salta":
		return [c["a"]]
	if op == "si":
		return [i + 1, c["a_no"]]
	if op == "pregunta" or op == "repite":
		var paso = c
		if op == "repite":
			paso = codigo[c["ref"]]
		var lista = []
		var libres = false
		for o in paso["opciones"]:
			lista.append(o["a"])
			if o["cond"].is_empty():
				libres = true
		if not libres:
			lista.append(paso["sigue"])
		return lista
	return [i + 1]


## ¿Desde el paso i se llega al final? segura: sin depender de que se cumpla nada
## (basta una opción sin condición que lleve a la salida).
static func _sale(codigo: Array, i: int, salen: Dictionary, segura: bool) -> bool:
	var c = codigo[i]
	var op = c["op"]
	if op == "fin":
		return true
	var destinos = _destinos(codigo, i)
	if segura:
		if op == "pregunta" or op == "repite":
			var paso = c
			if op == "repite":
				paso = codigo[c["ref"]]
			var libres = []
			for o in paso["opciones"]:
				if o["cond"].is_empty():
					libres.append(o["a"])
			if not libres.is_empty():
				for d in libres:
					if d >= codigo.size() or salen.has(d):
						return true
				return false
		for d in destinos:
			if d < codigo.size() and not salen.has(d):
				return false
		return true
	for d in destinos:
		if d >= codigo.size() or salen.has(d):
			return true
	return false


static func _con_salida(codigo: Array, segura: bool) -> Dictionary:
	var salen = {}
	var cambio = true
	while cambio:
		cambio = false
		for i in range(codigo.size() - 1, -1, -1):
			if not salen.has(i) and _sale(codigo, i, salen, segura):
				salen[i] = true
				cambio = true
	return salen


static func _revisar_vueltas(g: Dictionary):
	var codigo = g["codigo"]
	var llega = {}
	var pendientes = [0]
	while not pendientes.is_empty():
		var i = pendientes.pop_back()
		if i >= codigo.size() or llega.has(i):
			continue
		llega[i] = true
		pendientes.append_array(_destinos(codigo, i))
	var salen = _con_salida(codigo, false)
	var seguras = _con_salida(codigo, true)
	var atorado = 0
	var dudoso = 0
	var muerto = 0
	for i in codigo.size():
		var c = codigo[i]
		var n = c["n"]
		# El renglón que se reporta es el de la flecha que regresa.
		var regresa = c["op"] == "repite" or (c["op"] == "salta" and c["a"] <= i)
		if llega.has(i):
			if not regresa:
				continue
			if not salen.has(i):
				if atorado == 0 or n < atorado:
					atorado = n
			elif not seguras.has(i) and (dudoso == 0 or n < dudoso):
				dudoso = n
		elif not c.has("auto") and (muerto == 0 or n < muerto):
			muerto = n
	if atorado > 0:
		g["errores"].append("Renglón %d: aquí la plática da vueltas sin salida. Alguna opción tiene que dejar salir." % atorado)
	elif dudoso > 0:
		g["avisos"].append("Renglón %d: de esta vuelta solo se sale si se cumple una condición." % dudoso)
	if muerto > 0:
		g["avisos"].append("Renglón %d: esto nunca pasa (hay una flecha que lo brinca)." % muerto)


# ------------------------------------------------------------ platicar
## marcas: diccionario que se va llenando con los "+". contar: Callable que recibe
## "llave", "huevo", "gallinas" o "veces" y regresa cuántas.
static func empezar(guion: Dictionary, marcas: Dictionary, contar: Callable) -> Dictionary:
	return {"guion": guion, "i": 0, "marcas": marcas, "contar": contar, "esperando": [],
		"vistos": {}}


## Avanza hasta lo siguiente que se ve. Regresa {"tipo": "di", "quien", "texto", "n"},
## {"tipo": "pregunta", "quien", "texto", "opciones", "n"} (contesta con elegir) o
## {"tipo": "fin", "cortar": si terminó con "-> cortar" o se quedó sin salida, "atorado"}.
static func avanzar(hilo: Dictionary) -> Dictionary:
	var codigo = hilo["guion"]["codigo"]
	var vueltas = 0
	while hilo["i"] < codigo.size():
		var i = hilo["i"]
		var c = codigo[i]
		var op = c["op"]
		vueltas += 1
		if vueltas > PASOS_MAXIMOS:
			return {"tipo": "fin", "cortar": true, "atorado": true}
		if op == "di" or op == "pregunta" or op == "repite":
			var clave = _clave(i, hilo["marcas"])
			# Ya habíamos pasado por aquí y no hay forma de salir: mejor cortar que atorar.
			if hilo["vistos"].has(clave) and not _hay_salida(hilo, i):
				return {"tipo": "fin", "cortar": true, "atorado": true}
			hilo["vistos"][clave] = true
		if op == "di":
			hilo["i"] = i + 1
			return {"tipo": "di", "quien": c["quien"], "texto": c["texto"], "n": c["n"]}
		elif op == "pregunta" or op == "repite":
			var paso = c
			var habla = c["quien"]
			var texto = c["texto"]
			if op == "repite":
				paso = codigo[c["ref"]]
				if texto == "":
					habla = paso["quien"]
					texto = paso["texto"]
			var nombres = []
			hilo["esperando"] = []
			for o in paso["opciones"]:
				if cumple(hilo["marcas"], hilo["contar"], o["cond"]):
					nombres.append(o["texto"])
					hilo["esperando"].append(o["a"])
			if nombres.is_empty():
				hilo["i"] = paso["sigue"]
				return {"tipo": "di", "quien": habla, "texto": texto, "n": c["n"]}
			return {"tipo": "pregunta", "quien": habla, "texto": texto, "opciones": nombres,
				"n": c["n"]}
		elif op == "salta":
			hilo["i"] = c["a"]
		elif op == "si":
			if cumple(hilo["marcas"], hilo["contar"], c["cond"]):
				hilo["i"] = i + 1
			else:
				hilo["i"] = c["a_no"]
		elif op == "marca":
			_marcar_en(hilo["marcas"], c)
			hilo["i"] = i + 1
		else:
			return {"tipo": "fin", "cortar": c["cortar"], "atorado": false}
	return {"tipo": "fin", "cortar": false, "atorado": false}


static func elegir(hilo: Dictionary, cual: int):
	hilo["i"] = hilo["esperando"][cual]


static func cumple(marcas: Dictionary, contar: Callable, terminos: Array) -> bool:
	for t in terminos:
		var hay = false
		if t["que"] == "marca":
			hay = marcas.has(t["marca"])
		else:
			hay = contar.call(t["que"]) >= t["n"]
		if hay == t["no"]:
			return false
	return true


static func _marcar_en(marcas: Dictionary, paso: Dictionary):
	if paso["valor"]:
		marcas[paso["marca"]] = true
	else:
		marcas.erase(paso["marca"])


static func _clave(i: int, marcas: Dictionary) -> String:
	var nombres = marcas.keys()
	nombres.sort()
	return str(i) + "|" + ",".join(PackedStringArray(nombres))


## Prueba todos los caminos desde aquí, con lo que se trae ahorita.
static func _hay_salida(hilo: Dictionary, desde: int) -> bool:
	var codigo = hilo["guion"]["codigo"]
	var pendientes = [[desde, hilo["marcas"].duplicate()]]
	var hechos = {}
	while not pendientes.is_empty():
		var estado = pendientes.pop_back()
		var i = estado[0]
		var marcas = estado[1]
		if i >= codigo.size():
			return true
		var clave = _clave(i, marcas)
		if hechos.has(clave):
			continue
		hechos[clave] = true
		if hechos.size() > ESTADOS_MAXIMOS:
			return true
		var c = codigo[i]
		var op = c["op"]
		if op == "fin":
			return true
		elif op == "salta":
			pendientes.append([c["a"], marcas])
		elif op == "si":
			if cumple(marcas, hilo["contar"], c["cond"]):
				pendientes.append([i + 1, marcas])
			else:
				pendientes.append([c["a_no"], marcas])
		elif op == "marca":
			var nuevas = marcas.duplicate()
			_marcar_en(nuevas, c)
			pendientes.append([i + 1, nuevas])
		elif op == "pregunta" or op == "repite":
			var paso = c
			if op == "repite":
				paso = codigo[c["ref"]]
			var alguna = false
			for o in paso["opciones"]:
				if cumple(marcas, hilo["contar"], o["cond"]):
					alguna = true
					pendientes.append([o["a"], marcas])
			if not alguna:
				pendientes.append([paso["sigue"], marcas])
		else:
			pendientes.append([i + 1, marcas])
	return false


# ------------------------------------------------------------ la forma de antes (llaves)
## Regresa una lista de {"quien", "texto", "opciones": [{"texto", "pasos"}], "n"}.
static func _leer_llaves(texto: String, quien: String, errores: Array) -> Array:
	# El primero es el guion principal; los demás, las opciones que siguen abiertas.
	# "abierta": la pregunta que todavía puede recibir otra opción pegada.
	var pila = [{"pasos": [], "etiqueta": "", "pregunta": null, "abierta": null}]
	var renglon = ""
	var numero = 1
	var i = 0
	while i < texto.length():
		var c = texto[i]
		if c == "{":
			var puntos = _dos_puntos(texto, i + 1)
			if puntos < 0:
				errores.append("Renglón %d: después de { va la opción y dos puntos, como {sí:" % numero)
				renglon += c
				i += 1
				continue
			_cerrar_renglon(pila.back(), renglon, quien, numero)
			renglon = ""
			var etiqueta = texto.substr(i + 1, puntos - i - 1).strip_edges()
			if etiqueta == "":
				errores.append("Renglón %d: hay una opción sin nombre." % numero)
				etiqueta = "..."
			var actual = pila.back()
			var pregunta = actual["abierta"]
			if pregunta == null:
				if actual["pasos"].is_empty() or not actual["pasos"].back()["opciones"].is_empty():
					actual["pasos"].append(_paso_viejo(quien if quien != "" else "Narración", "", numero))
				pregunta = actual["pasos"].back()
			actual["abierta"] = null
			pila.append({"pasos": [], "etiqueta": etiqueta, "pregunta": pregunta, "abierta": null})
			i = puntos + 1
			continue
		if c == "}":
			if pila.size() == 1:
				errores.append("Renglón %d: hay un } que no cierra ninguna opción." % numero)
			else:
				# Un ":" solito antes de cerrar (como en ":}") no es un cuadro.
				if renglon.strip_edges() != ":":
					_cerrar_renglon(pila.back(), renglon, quien, numero)
				renglon = ""
				_cerrar_opcion(pila)
			i += 1
			continue
		if c == "\n":
			_cerrar_renglon(pila.back(), renglon, quien, numero)
			renglon = ""
			numero += 1
		else:
			renglon += c
		i += 1
	_cerrar_renglon(pila.back(), renglon, quien, numero)
	while pila.size() > 1:
		errores.append("Falta cerrar con } la opción «%s»." % pila.back()["etiqueta"])
		_cerrar_opcion(pila)
	return pila[0]["pasos"]


static func _paso_viejo(quien: String, texto: String, numero: int) -> Dictionary:
	return {"quien": quien, "texto": texto, "opciones": [], "n": numero}


## Dónde están los dos puntos que terminan el nombre de la opción (-1 si no hay).
static func _dos_puntos(texto: String, desde: int) -> int:
	for j in range(desde, texto.length()):
		var c = texto[j]
		if c == ":":
			return j
		if c == "\n" or c == "{" or c == "}":
			break
	return -1


static func _cerrar_renglon(bloque: Dictionary, renglon: String, quien: String, numero: int):
	var limpio = renglon.strip_edges()
	if limpio == "":
		return
	var nodo = _linea(limpio, quien, numero)
	bloque["pasos"].append(_paso_viejo(nodo["quien"], nodo["texto"], numero))
	# Después de un renglón normal, una { ya es de una pregunta nueva.
	bloque["abierta"] = null


static func _cerrar_opcion(pila: Array):
	var bloque = pila.pop_back()
	bloque["pregunta"]["opciones"].append({"texto": bloque["etiqueta"], "pasos": bloque["pasos"]})
	pila.back()["abierta"] = bloque["pregunta"]


static func _de_llaves(pasos: Array) -> Array:
	var nodos = []
	for p in pasos:
		nodos.append({"tipo": "di", "quien": p["quien"], "texto": p["texto"], "n": p["n"], "hijos": []})
		for o in p["opciones"]:
			nodos.append({"tipo": "opcion", "texto": o["texto"], "cond": [], "flecha": "",
				"n": p["n"], "hijos": _de_llaves(o["pasos"])})
	return nodos


## Reescribe un guion con llaves en la forma nueva.
static func convertir(texto: String, quien: String) -> String:
	if not es_viejo(texto):
		return texto
	var renglones = []
	_escribir(leer(texto, quien)["arbol"], 0, quien, renglones)
	return "\n".join(PackedStringArray(renglones))


static func _escribir(nodos: Array, nivel: int, quien: String, salida: Array):
	var sangria = "\t".repeat(nivel)
	for nodo in nodos:
		if nodo["tipo"] == "opcion":
			salida.append(sangria + "> " + nodo["texto"])
			_escribir(nodo["hijos"], nivel + 1, quien, salida)
			continue
		var dicho = nodo["texto"]
		if dicho == "":
			dicho = "..."
		if quien == "" and nodo["quien"] != "Narración":
			dicho = nodo["quien"] + ": " + dicho
		# Lo que ahora significa algo se escapa con \.
		dicho = dicho.replace(" #", " \\#")
		if dicho.begins_with("#") or dicho.begins_with("->") or dicho.begins_with("==") \
				or dicho.begins_with("? ") or dicho.begins_with("+ ") or dicho.begins_with("\\") \
				or es_opcion(dicho):
			dicho = "\\" + dicho
		salida.append(sangria + dicho)
