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
## Variables (de todo el mapa): números, texto y verdadero/falso.
##   > taco = true          (también >taco = true)
##   > monedas += 1
##   > nombre = "Pepe"
##   ? monedas >= 3         ? nombre == "pepe"         ? taco y no hablo
##
## Se usa en el juego, en el editor y en la revisión del mapa; aquí no se dibuja nada.
##   await platicar(Guion.leer(texto, "Quién"))          (ver mundo/nivel.gd)

## Nombres que ya significan algo en una condición: no sirven como marca.
const INTERNOS = {"llave": "llave", "llaves": "llave", "huevo": "huevo", "huevos": "huevo",
	"gallina": "gallinas", "gallinas": "gallinas", "vez": "veces", "veces": "veces"}
## Palabras reservadas: valen lo que el juego sabe del nivel, se escriben en MAYÚSCULAS y no
## se pueden usar como nombre de variable. clave: lo que se le pide a "contar" (ver mapa.gd
## cuantos()); tipo: número o verdadero/falso; g: género de lo que cuentan (para la frase
## "Pide: ..."); platica: solo valen dentro de una plática (no en la salida).
const RESERVADAS = {
	"GALLINAS": {"clave": "gallinas", "tipo": "num", "g": "f", "uno": "gallina contigo", "varios": "gallinas contigo"},
	"GALLINAS_TOTAL": {"clave": "gallinas_total", "tipo": "num", "g": "f", "uno": "gallina en el nivel", "varios": "gallinas en el nivel"},
	"OBEDIENCIA": {"clave": "obediencia", "tipo": "num", "g": "f", "uno": "orden acatada en este nivel", "varios": "órdenes acatadas en este nivel"},
	"OBEDIENCIA_TOTAL": {"clave": "obediencia_total", "tipo": "num", "g": "f", "uno": "orden acatada en toda la partida", "varios": "órdenes acatadas en toda la partida"},
	"DESOBEDIENCIA": {"clave": "desobediencia", "tipo": "num", "g": "f", "uno": "orden desacatada en este nivel", "varios": "órdenes desacatadas en este nivel"},
	"DESOBEDIENCIA_TOTAL": {"clave": "desobediencia_total", "tipo": "num", "g": "f", "uno": "orden desacatada en toda la partida", "varios": "órdenes desacatadas en toda la partida"},
	"LLAVES": {"clave": "llave", "tipo": "num", "g": "f", "uno": "llave en la mochila", "varios": "llaves en la mochila"},
	"HUEVOS": {"clave": "huevo", "tipo": "num", "g": "m", "uno": "huevo en la mochila", "varios": "huevos en la mochila"},
	"VECES": {"clave": "veces", "tipo": "num", "g": "f", "uno": "vez que has platicado con este personaje", "varios": "veces que has platicado con este personaje", "platica": true},
	"PISO": {"clave": "piso", "tipo": "num", "g": "m", "uno": "piso", "varios": "piso"},
	"INTENTOS": {"clave": "intentos", "tipo": "num", "g": "m", "uno": "reintento del nivel", "varios": "reintentos del nivel"},
	"TIEMPO": {"clave": "tiempo", "tipo": "num", "g": "m", "uno": "segundo en el nivel", "varios": "segundos en el nivel"},
	"ESCONDIDO": {"clave": "escondido", "tipo": "bool", "g": "m", "uno": "", "varios": ""},
	"PERSEGUIDO": {"clave": "perseguido", "tipo": "bool", "g": "m", "uno": "", "varios": ""},
}
## Cómo se escribe hoy lo que antes iba en minúsculas.
const NOMBRE_NUEVO = {"llave": "LLAVES", "huevo": "HUEVOS", "gallinas": "GALLINAS", "veces": "VECES"}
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
		"viejo": es_viejo(texto), "arbol": [], "claves": [], "usos": []}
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
	if not _asignacion(cuerpo).is_empty():
		return false
	return cuerpo.length() == 1 or CARITAS.find(cuerpo[1]) < 0


# ------------------------------------------------------------ variables
const LETRAS_DE_NOMBRE = "abcdefghijklmnopqrstuvwxyzáéíóúüñ0123456789_"


## "> taco = true", ">monedas += 1" -> {"nombre", "modo", "valor"}; {} si no es una asignación.
## El nombre es una sola palabra; si no, es una opción que dice algo con un "=".
static func _asignacion(cuerpo: String) -> Dictionary:
	if not cuerpo.begins_with(">"):
		return {}
	var resto = cuerpo.substr(1).strip_edges()
	var largo = 0
	while largo < resto.length() and LETRAS_DE_NOMBRE.find(resto[largo].to_lower()) >= 0:
		largo += 1
	if largo == 0:
		return {}
	var tras = resto.substr(largo).strip_edges()
	var modo = ""
	if tras.begins_with("+="):
		modo = "+="
	elif tras.begins_with("-="):
		modo = "-="
	elif tras.begins_with("=") and not tras.begins_with("=="):
		modo = "="
	if modo == "":
		return {}
	var texto = tras.substr(modo.length()).strip_edges()
	if texto == "":
		return {}
	return {"nombre": resto.left(largo).to_lower(), "modo": modo, "valor": _valor(texto)}


## Lo que se escribe del lado derecho: true/false (o sí/no), un número entero o texto
## (con comillas o sin ellas). Todo en minúsculas.
static func _valor(crudo: String):
	var texto = crudo.strip_edges().to_lower()
	if ["true", "verdadero", "sí", "si", "yes"].has(texto):
		return true
	if ["false", "falso", "no"].has(texto):
		return false
	if texto.is_valid_int():
		return texto.to_int()
	if texto.length() >= 2 and (texto[0] == "\"" or texto[0] == "'") and texto[texto.length() - 1] == texto[0]:
		return texto.substr(1, texto.length() - 2)
	return texto


static func _nodo_asigna(asigna: Dictionary, numero: int, g: Dictionary) -> Dictionary:
	var nombre = asigna["nombre"]
	var valor = asigna["valor"]
	var modo = asigna["modo"]
	if es_reservada(nombre):
		g["errores"].append("Renglón %d: «%s» ya significa algo en las condiciones (es una palabra reservada); usa otro nombre." % [numero, nombre])
	elif modo == "-=" and not (valor is int):
		g["errores"].append("Renglón %d: «-=» resta números, como > %s -= 1." % [numero, nombre])
	elif modo == "+=" and valor is bool:
		g["errores"].append("Renglón %d: «+=» suma números o junta texto; para prender usa > %s = true." % [numero, nombre])
	elif not g["ponen"].has(nombre) and (modo != "=" or _verdad(valor)):
		g["ponen"].append(nombre)
	return {"tipo": "asigna", "nombre": nombre, "modo": modo, "valor": valor, "n": numero, "hijos": []}


## ¿Cuenta como "puesto"? Falso, 0 y texto vacío son lo mismo que no haberlo puesto.
static func _verdad(valor) -> bool:
	if valor == null:
		return false
	if valor is bool:
		return valor
	if valor is int:
		return valor != 0
	return str(valor) != ""


static func _defecto(valor):
	if valor is bool:
		return false
	if valor is int:
		return 0
	return ""


static func _comparar(a, op: String, b) -> bool:
	if b is bool:
		var uno = _verdad(a)
		if op == "==":
			return uno == b
		if op == "!=":
			return uno != b
		return false
	var izq = a
	if b is int:
		izq = a if a is int else 0
	else:
		izq = a if a is String else ""
	if op == "==":
		return izq == b
	if op == "!=":
		return izq != b
	if op == "<":
		return izq < b
	if op == ">":
		return izq > b
	if op == "<=":
		return izq <= b
	return izq >= b


## Dónde está el comparador de "monedas >= 2" (fuera de comillas). donde -1: no hay.
static func _comparador(texto: String) -> Dictionary:
	var comilla = ""
	var i = 0
	while i < texto.length():
		var c = texto[i]
		if comilla != "":
			if c == comilla:
				comilla = ""
		elif c == "\"" or c == "'":
			comilla = c
		else:
			var dos = texto.substr(i, 2)
			if dos == "==" or dos == "!=" or dos == ">=" or dos == "<=":
				return {"donde": i, "op": dos}
			if c == ">" or c == "<":
				return {"donde": i, "op": c}
			if c == "=":
				return {"donde": i, "op": "=="}
		i += 1
	return {"donde": -1, "op": ""}


## Lo que pide la salida del mapa: uno o varios renglones (o separados por coma), todos
## tienen que cumplirse. Cada uno puede ser de la sintaxis nueva ("hablar_1 && GALLINAS >= 3")
## o de la de antes ("taco y no hablo"). Se ignora lo que va después de un #.
## Regresa {"terminos": [...], "errores": [...], "avisos": [...], "usan": variables que alguien
## tiene que poner, "claves": palabras del juego que usa, "usos": [{"clave", "op", "n"}] de lo
## que sí o sí se pide, "pide": la frase "al menos 3 gallinas contigo, y ..."}.
static func condicion(texto: String) -> Dictionary:
	var g = {"errores": [], "avisos": [], "usan": [], "ponen": [], "claves": [], "usos": []}
	var piezas = []
	var numero = 0
	for crudo in texto.split("\n"):
		numero += 1
		for trozo in _separar_comas(_sin_comentario(crudo)):
			if trozo.strip_edges() != "":
				piezas.append([numero, trozo])
	var terminos = []
	for pieza in piezas:
		terminos.append_array(_condicion(pieza[1], pieza[0] if piezas.size() > 1 else 0, g, "salida"))
	var errores = []
	for e in g["errores"]:
		errores.append(e.replace("Renglón 0: ", ""))
	var avisos = []
	for a in g["avisos"]:
		avisos.append(a.replace("Renglón 0: ", ""))
	return {"terminos": terminos, "errores": errores, "avisos": avisos, "usan": g["usan"],
		"claves": g["claves"], "usos": g["usos"], "pide": explicar(terminos)}


## Las marcas y variables con su valor, para mostrarlas ("taco, monedas = 2").
static func describir(marcas: Dictionary) -> String:
	var nombres = marcas.keys()
	nombres.sort()
	var partes = []
	for nombre in nombres:
		var v = marcas[nombre]
		if v is bool:
			partes.append(nombre)
		elif v is String:
			partes.append("%s = \"%s\"" % [nombre, v])
		else:
			partes.append("%s = %s" % [nombre, str(v)])
	return ", ".join(PackedStringArray(partes))


## Qué es un renglón.
static func _nodo(cuerpo: String, quien: String, numero: int, g: Dictionary) -> Dictionary:
	if cuerpo.begins_with("\\"):
		return _linea(cuerpo.substr(1), quien, numero)
	var sin_com = cuerpo
	var idx_hash = sin_com.find("###")
	if idx_hash >= 0:
		sin_com = sin_com.left(idx_hash).strip_edges()
	if sin_com.to_lower() == "main":
		return {"tipo": "noop", "n": numero, "hijos": []}
	var low_c = sin_com.to_lower()
	if low_c.begins_with("play_cutscene(") and sin_com.ends_with(")"):
		var arg = sin_com.substr(14, sin_com.length() - 15).strip_edges()
		if (arg.begins_with("\"") and arg.ends_with("\"")) or (arg.begins_with("'") and arg.ends_with("'")):
			arg = arg.substr(1, arg.length() - 2)
		return {"tipo": "cutscene", "nombre": arg.strip_edges(), "n": numero, "hijos": []}
	var asigna = _asignacion(cuerpo)
	if not asigna.is_empty():
		return _nodo_asigna(asigna, numero, g)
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
		if marca == "" or _es_interno(marca) or es_reservada(marca):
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


# ------------------------------------------------------------ condiciones (sintaxis nueva)
## ¿Es el nombre de algo que el juego se queda? (en minúsculas, sin acentos de más)
static func es_reservada(nombre: String) -> bool:
	if INTERNOS.has(nombre) or nombre == "y" or nombre == "no" or nombre == "si" or nombre == "sí":
		return true
	return RESERVADAS.has(nombre.to_upper())


## Quita el comentario: todo desde un # que no esté entre comillas.
static func _sin_comentario(texto: String) -> String:
	var comilla = ""
	for i in texto.length():
		var c = texto[i]
		if comilla != "":
			if c == comilla:
				comilla = ""
		elif c == "\"" or c == "'":
			comilla = c
		elif c == "#":
			return texto.left(i)
	return texto


## Lo mismo pero sin lo que va entre comillas (para buscar símbolos sin confundirse).
static func _sin_comillas(texto: String) -> String:
	var comilla = ""
	var salida = ""
	for i in texto.length():
		var c = texto[i]
		if comilla != "":
			if c == comilla:
				comilla = ""
		elif c == "\"" or c == "'":
			comilla = c
		else:
			salida += c
	return salida


## Parte por las comas que no estén entre comillas.
static func _separar_comas(texto: String) -> Array:
	var trozos = []
	var actual = ""
	var comilla = ""
	for i in texto.length():
		var c = texto[i]
		if comilla != "":
			if c == comilla:
				comilla = ""
			actual += c
		elif c == "\"" or c == "'":
			comilla = c
			actual += c
		elif c == ",":
			trozos.append(actual)
			actual = ""
		else:
			actual += c
	trozos.append(actual)
	return trozos


## ¿Una palabra toda en MAYÚSCULAS (de tres letras para arriba)? Así se reconoce la sintaxis nueva.
static func _es_mayuscula(palabra: String) -> bool:
	return palabra.length() >= 3 and palabra == palabra.to_upper() and palabra != palabra.to_lower()


## ¿Esta condición está escrita con la sintaxis nueva (&&, ||, !, paréntesis o palabras
## reservadas en MAYÚSCULAS)? Si no, es la de antes (y, no, llave 2) o una comparación suelta.
static func _es_nueva(texto: String) -> bool:
	var s = _sin_comillas(texto)
	if _comilla_sin_cerrar(texto):
		return true
	if s.find("&") >= 0 or s.find("|") >= 0 or s.find("(") >= 0 or s.find(")") >= 0:
		return true
	var i = s.find("!")
	while i >= 0:
		if i + 1 >= s.length() or s[i + 1] != "=":
			return true
		i = s.find("!", i + 1)
	var palabra = ""
	for k in s.length() + 1:
		var c = s[k] if k < s.length() else " "
		if LETRAS_DE_NOMBRE.find(c.to_lower()) >= 0:
			palabra += c
		else:
			if _es_mayuscula(palabra):
				return true
			palabra = ""
	if s.strip_edges().is_valid_int():
		return true
	# Una comparación con un número a la izquierda o sin lado izquierdo ("3 == 3", "== 3") no
	# existía en la sintaxis de antes: se lee con la nueva para decir qué le falta.
	for parte in s.to_lower().split(" y "):
		var pedazo = parte.strip_edges()
		if pedazo.begins_with("no "):
			pedazo = pedazo.substr(3).strip_edges()
		var primero = pedazo.substr(0, 1)
		if primero != "" and "=<>".find(primero) >= 0:
			return true
		var cmp = _comparador(pedazo)
		if cmp["donde"] > 0 and pedazo.left(cmp["donde"]).strip_edges().is_valid_int():
			return true
	return false


## ¿Quedó una comilla abierta sin cerrar? ("nombre == \"pepe")
static func _comilla_sin_cerrar(texto: String) -> bool:
	var comilla = ""
	for i in texto.length():
		var c = texto[i]
		if comilla != "":
			if c == comilla:
				comilla = ""
		elif c == "\"" or c == "'":
			comilla = c
	return comilla != ""


## Una condición de un renglón: la sintaxis nueva o la de antes. contexto: "salida" (lo que
## la salida pide) o "platica" (un ? o una opción de un diálogo).
static func _condicion(texto: String, numero: int, g: Dictionary, contexto = "platica") -> Array:
	var limpio = _sin_comentario(texto).strip_edges()
	if limpio == "":
		return []
	if _es_nueva(limpio):
		return _condicion_nueva(limpio, numero, g, contexto)
	return _condicion_vieja(limpio, numero, g)


static func _condicion_nueva(texto: String, numero: int, g: Dictionary, contexto: String) -> Array:
	var p = {"f": [], "i": 0, "error": "", "avisos": [], "ctx": contexto, "claves": []}
	p["f"] = _fichas(texto, p)
	var arbol = null
	if p["error"] == "":
		arbol = _p_o(p)
		if arbol != null and p["i"] < p["f"].size():
			arbol = _sobra(p)
	var cabecera = "Renglón %d: " % numero
	if p["error"] != "" or arbol == null:
		g["errores"].append(cabecera + (p["error"] if p["error"] != "" else "No se entiende esa condición."))
		return []
	for aviso in p["avisos"]:
		g["avisos"].append(cabecera + aviso)
	var necesarias = []
	_necesarias(arbol, true, necesarias)
	for nombre in necesarias:
		if not g["usan"].has(nombre):
			g["usan"].append(nombre)
	for clave in p["claves"]:
		if not g["claves"].has(clave):
			g["claves"].append(clave)
	_usos(arbol, g["usos"])
	return [{"que": "expr", "arbol": arbol, "no": false, "n": 1, "marca": ""}]


## Las fichas: "GALLINAS>=3 && taco" -> pal, op, num, &&, pal.
static func _fichas(texto: String, p: Dictionary) -> Array:
	var fichas = []
	var i = 0
	var n = texto.length()
	while i < n:
		var c = texto[i]
		var dos = texto.substr(i, 2)
		if c == " " or c == "\t":
			i += 1
		elif dos == "&&" or dos == "||":
			fichas.append({"t": dos, "txt": dos})
			i += 2
		elif c == "&" or c == "|":
			_falla(p, "Un solo %s no sirve; para «%s» se escribe %s." % [c, "Y" if c == "&" else "O", c + c])
			return fichas
		elif dos == "==" or dos == "!=" or dos == ">=" or dos == "<=":
			fichas.append({"t": "op", "v": dos, "txt": dos})
			i += 2
		elif c == "<" or c == ">" or c == "=":
			fichas.append({"t": "op", "v": c, "txt": c})
			i += 1
		elif c == "!" or c == "(" or c == ")":
			fichas.append({"t": c, "txt": c})
			i += 1
		elif c == ",":
			_falla(p, "La coma solo separa condiciones en el campo de la salida; aquí se junta con && (y) o || (o).")
			return fichas
		elif c == "\"" or c == "'":
			var fin = texto.find(c, i + 1)
			if fin < 0:
				_falla(p, "Falta cerrar las comillas.")
				return fichas
			fichas.append({"t": "str", "v": texto.substr(i + 1, fin - i - 1).to_lower(),
				"txt": texto.substr(i, fin - i + 1)})
			i = fin + 1
		elif LETRAS_DE_NOMBRE.find(c.to_lower()) >= 0 or (c == "-" and i + 1 < n and "0123456789".find(texto[i + 1]) >= 0):
			var j = i + 1
			while j < n and LETRAS_DE_NOMBRE.find(texto[j].to_lower()) >= 0:
				j += 1
			var palabra = texto.substr(i, j - i)
			if palabra.is_valid_int():
				fichas.append({"t": "num", "v": palabra.to_int(), "txt": palabra})
			elif c == "-":
				_falla(p, "Un «-» solo sirve pegado a un número, como -1.")
				return fichas
			else:
				fichas.append({"t": "pal", "v": palabra, "txt": palabra})
			i = j
		else:
			_falla(p, "El símbolo «%s» no se entiende aquí." % c)
			return fichas
	return fichas


static func _falla(p: Dictionary, texto: String) -> Variant:
	if p["error"] == "":
		p["error"] = texto
	return null


static func _ficha(p: Dictionary) -> Variant:
	if p["i"] < p["f"].size():
		return p["f"][p["i"]]
	return null


static func _ve(p: Dictionary, tipo: String) -> bool:
	return p["i"] < p["f"].size() and p["f"][p["i"]]["t"] == tipo


static func _hay_operando(p: Dictionary) -> bool:
	var f = _ficha(p)
	return f != null and (f["t"] == "num" or f["t"] == "str" or f["t"] == "pal")


## o := y ("||" y)*
static func _p_o(p: Dictionary) -> Variant:
	var izq = _p_y(p)
	while izq != null and _ve(p, "||"):
		p["i"] += 1
		var der = _p_y(p)
		if der == null:
			return null
		izq = {"t": "o", "a": izq, "b": der}
	return izq


## y := no ("&&" no)*
static func _p_y(p: Dictionary) -> Variant:
	var izq = _p_no(p)
	while izq != null and _ve(p, "&&"):
		p["i"] += 1
		var der = _p_no(p)
		if der == null:
			return null
		izq = {"t": "y", "a": izq, "b": der}
	return izq


## no := "!" no | comparación. El ! niega todo lo que sigue hasta el siguiente && o ||:
## "!GALLINAS == 3" es "!(GALLINAS == 3)".
static func _p_no(p: Dictionary) -> Variant:
	if _ve(p, "!"):
		p["i"] += 1
		var dentro = _p_no(p)
		if dentro == null:
			return null
		return {"t": "no", "a": dentro}
	return _p_cmp(p)


## comparación := "(" o ")" | operando [op operando]
static func _p_cmp(p: Dictionary) -> Variant:
	if _ve(p, "("):
		p["i"] += 1
		var dentro = _p_o(p)
		if dentro == null:
			return null
		if not _ve(p, ")"):
			return _falla(p, "Falta cerrar el paréntesis.")
		p["i"] += 1
		return dentro
	var izq = _p_operando(p)
	if izq == null:
		return null
	if not _ve(p, "op"):
		return _suelto(p, izq)
	var ficha = p["f"][p["i"]]
	p["i"] += 1
	if not _hay_operando(p):
		if _ve(p, "("):
			return _falla(p, "Los paréntesis no van dentro de una comparación; escribe el valor directo.")
		return _falla(p, "A «%s» le falta un lado." % ficha["txt"])
	var der = _p_operando(p)
	if der == null:
		return null
	if _ve(p, "op"):
		return _encadenada(p, izq, ficha["txt"], der)
	return _armar_cmp(p, izq, ficha["v"], der)


## Un número, un texto o una palabra (variable, palabra reservada, True o False).
static func _p_operando(p: Dictionary) -> Variant:
	var f = _ficha(p)
	if f == null:
		return _falla(p, _falta_despues(p))
	if f["t"] == "num":
		p["i"] += 1
		return {"k": "num", "v": f["v"]}
	if f["t"] == "str":
		p["i"] += 1
		return {"k": "str", "v": f["v"]}
	if f["t"] != "pal":
		return _falla(p, _falta_aqui(p, f))
	p["i"] += 1
	return _palabra(p, f["v"])


static func _anterior(p: Dictionary) -> Variant:
	if p["i"] > 0 and p["i"] <= p["f"].size():
		return p["f"][p["i"] - 1]
	return null


## Se acabó el renglón y faltaba algo.
static func _falta_despues(p: Dictionary) -> String:
	var antes = _anterior(p)
	if antes == null:
		return "No hay nada que revisar."
	var t = antes["t"]
	if t == "&&" or t == "||" or t == "!":
		return "Falta lo que va después de %s." % t
	if t == "op":
		return "A «%s» le falta un lado." % antes["txt"]
	if t == "(":
		return "Falta cerrar el paréntesis."
	return "Falta algo después de «%s»." % antes["txt"]


## Había una ficha que no es un operando donde tenía que ir uno.
static func _falta_aqui(p: Dictionary, f: Dictionary) -> String:
	var antes = _anterior(p)
	if antes != null and (antes["t"] == "&&" or antes["t"] == "||" or antes["t"] == "!"):
		return "Falta lo que va después de %s." % antes["t"]
	if antes != null and antes["t"] == "op":
		return "A «%s» le falta un lado." % antes["txt"]
	var t = f["t"]
	if t == "&&" or t == "||":
		return "Falta lo que va antes de %s." % t
	if t == "op":
		return "A «%s» le falta un lado." % f["txt"]
	if t == ")":
		if antes != null and antes["t"] == "(":
			return "Los paréntesis están vacíos."
		return "Sobra un paréntesis que cierra."
	if t == "(":
		return "Los paréntesis no van dentro de una comparación; escribe el valor directo."
	return "Aquí falta algo."


## Sobraron fichas al final: ¿qué faltaba entre la última y la que sigue?
static func _sobra(p: Dictionary) -> Variant:
	var f = p["f"][p["i"]]
	if f["t"] == ")":
		return _falla(p, "Sobra un paréntesis que cierra.")
	if f["t"] == "pal":
		var baja = f["v"].to_lower()
		if baja == "y":
			return _falla(p, "Mezclaste la sintaxis de antes con la nueva: en vez de «y» se escribe &&.")
		if baja == "o":
			return _falla(p, "Para «O» se escribe ||, no «o».")
		if baja == "no":
			return _falla(p, "Mezclaste la sintaxis de antes con la nueva: en vez de «no» se escribe !.")
	var antes = _anterior(p)
	return _falla(p, "Falta algo entre «%s» y «%s»: ¿&&, || o una comparación?" % [antes["txt"], f["txt"]])


## Una palabra suelta: True, False, palabra reservada, variable. null si está mal escrita.
static func _palabra(p: Dictionary, w: String) -> Variant:
	var baja = w.to_lower()
	var alta = w.to_upper()
	if baja == "true" or baja == "false":
		return {"k": "bool", "v": baja == "true"}
	if RESERVADAS.has(alta):
		if w != alta:
			if _ve(p, "num"):
				return _falla(p, "Mezclaste la sintaxis de antes con la nueva; escribe %s >= %d." % [alta, p["f"][p["i"]]["v"]])
			return _falla(p, "«%s» es una palabra reservada y se escribe en MAYÚSCULAS: %s." % [w, alta])
		var r = RESERVADAS[alta]
		if r.has("platica") and p["ctx"] == "salida":
			return _falla(p, "%s solo vale dentro de una plática; en la salida no tiene sentido." % alta)
		if not p["claves"].has(r["clave"]):
			p["claves"].append(r["clave"])
		return {"k": "res", "nombre": alta, "clave": r["clave"], "tipo": r["tipo"]}
	if baja == "y" or baja == "no" or baja == "si" or baja == "sí":
		return _falla(p, "Mezclaste la sintaxis de antes con la nueva: en vez de «%s» se usa %s." % [
			baja, "&&" if baja == "y" else "!"])
	if INTERNOS.has(baja):
		var nuevo = NOMBRE_NUEVO[INTERNOS[baja]]
		if _ve(p, "num"):
			return _falla(p, "Mezclaste la sintaxis de antes con la nueva; escribe %s >= %d." % [nuevo, p["f"][p["i"]]["v"]])
		return _falla(p, "«%s» se escribe %s (en MAYÚSCULAS y en plural)." % [w, nuevo])
	if _es_mayuscula(w):
		var cerca = _parecida(alta)
		if cerca != "":
			return _falla(p, "«%s» no es una palabra reservada; ¿quisiste decir %s?" % [w, cerca])
	return {"k": "var", "nombre": baja}


## La palabra reservada que más se parece (a una o dos letras), o "".
static func _parecida(palabra: String) -> String:
	var mejor = ""
	var tope = 1 if palabra.length() <= 6 else 2
	for nombre in RESERVADAS:
		if _distancia(palabra, nombre) <= tope:
			mejor = nombre
	return mejor


## Cuántas letras hay que cambiar para pasar de una palabra a otra.
static func _distancia(a: String, b: String) -> int:
	var antes = []
	for j in b.length() + 1:
		antes.append(j)
	for i in a.length():
		var ahora = [i + 1]
		for j in b.length():
			var costo = 0 if a[i] == b[j] else 1
			ahora.append(mini(mini(ahora[j] + 1, antes[j + 1] + 1), antes[j] + costo))
		antes = ahora
	return antes[b.length()]


static func _es_literal(o: Dictionary) -> bool:
	return o["k"] == "num" or o["k"] == "str" or o["k"] == "bool"


static func _texto_operando(o: Dictionary) -> String:
	var k = o["k"]
	if k == "num":
		return str(o["v"])
	if k == "str":
		return "\"%s\"" % o["v"]
	if k == "bool":
		return "True" if o["v"] else "False"
	return o["nombre"]


static func _voltea(op: String) -> String:
	if op == "<":
		return ">"
	if op == ">":
		return "<"
	if op == "<=":
		return ">="
	if op == ">=":
		return "<="
	return op


## Un operando solo, sin comparar: lo único que vale es una variable o una palabra
## reservada de verdadero/falso (o True / False).
static func _suelto(p: Dictionary, o: Dictionary) -> Variant:
	var k = o["k"]
	if k == "bool":
		return {"t": "const", "v": o["v"]}
	if k == "num":
		return _falla(p, "El número %d solo no dice nada: falta compararlo, por ejemplo GALLINAS >= %d." % [o["v"], o["v"]])
	if k == "str":
		return _falla(p, "El texto «%s» solo no dice nada: falta compararlo con una variable." % o["v"])
	if k == "res":
		if o["tipo"] == "num":
			return _falla(p, "%s es un número; compárala con un número, como %s == 3." % [o["nombre"], o["nombre"]])
		return {"t": "res", "clave": o["clave"], "nombre": o["nombre"]}
	return {"t": "var", "nombre": o["nombre"]}


static func _encadenada(p: Dictionary, izq: Dictionary, signo: String, medio: Dictionary) -> Variant:
	var f = p["f"][p["i"]]
	p["i"] += 1
	var sugerencia = ""
	if _hay_operando(p):
		var der = _p_operando(p)
		if der == null:
			return null
		sugerencia = "; escribe %s %s %s && %s %s %s" % [_texto_operando(izq), signo,
			_texto_operando(medio), _texto_operando(medio), f["txt"], _texto_operando(der)]
	return _falla(p, "No se encadenan comparaciones%s." % sugerencia)


## Una comparación de verdad: revisa que los tipos casen.
static func _armar_cmp(p: Dictionary, izq: Dictionary, signo: String, der: Dictionary) -> Variant:
	var op = signo
	if op == "=":
		p["avisos"].append("Un solo = se lee como ==; mejor escribe ==.")
		op = "=="
	var literal_izq = _es_literal(izq)
	if literal_izq and _es_literal(der):
		return _falla(p, "Comparar dos valores fijos no sirve de nada: siempre da lo mismo.")
	if literal_izq:
		var otro = izq
		izq = der
		der = otro
		op = _voltea(op)
	var orden = op != "==" and op != "!="
	if izq["k"] == "res":
		if izq["tipo"] == "num":
			if der["k"] == "bool" or der["k"] == "str" or (der["k"] == "res" and der["tipo"] == "bool"):
				return _falla(p, "%s es un número; compárala con un número, como %s %s." % [
					izq["nombre"], izq["nombre"], "== 3" if der["k"] == "str" else ">= 1"])
		else:
			if der["k"] == "num" or der["k"] == "str" or (der["k"] == "res" and der["tipo"] == "num"):
				return _falla(p, "%s es verdadero o falso: úsala sola (%s) o con == True." % [izq["nombre"], izq["nombre"]])
			if orden:
				return _falla(p, "%s es verdadero o falso: solo sirven == y !=." % izq["nombre"])
	if izq["k"] == "var" and der["k"] == "res" and der["tipo"] == "bool" and orden:
		return _falla(p, "%s es verdadero o falso: solo sirven == y !=." % der["nombre"])
	if orden and (der["k"] == "bool" or der["k"] == "str"):
		return _falla(p, "Con texto o True/False solo sirven == y !=.")
	if izq["k"] == "res" and izq["nombre"] == "GALLINAS" and der["k"] == "res" \
			and der["nombre"] == "GALLINAS_TOTAL" and (op == ">" or op == "!="):
		if op == ">":
			p["avisos"].append("GALLINAS > GALLINAS_TOTAL nunca se cumple.")
	return {"t": "cmp", "izq": izq, "op": op, "der": der}


# ---- evaluar
static func _evaluar(n: Dictionary, marcas: Dictionary, contar: Callable) -> bool:
	var t = n["t"]
	if t == "y":
		return _evaluar(n["a"], marcas, contar) and _evaluar(n["b"], marcas, contar)
	if t == "o":
		return _evaluar(n["a"], marcas, contar) or _evaluar(n["b"], marcas, contar)
	if t == "no":
		return not _evaluar(n["a"], marcas, contar)
	if t == "const":
		return n["v"]
	if t == "var":
		return _verdad(marcas.get(n["nombre"]))
	if t == "res":
		return int(contar.call(n["clave"])) != 0
	return _comparar_valores(_valor_de(n["izq"], marcas, contar), n["op"], _valor_de(n["der"], marcas, contar))


static func _valor_de(o: Dictionary, marcas: Dictionary, contar: Callable):
	var k = o["k"]
	if k == "var":
		return marcas.get(o["nombre"])
	if k == "res":
		var cuanto = int(contar.call(o["clave"]))
		if o["tipo"] == "bool":
			return cuanto != 0
		return cuanto
	return o["v"]


static func _comparar_valores(a, op: String, b) -> bool:
	if a == null and b == null:
		a = 0
		b = 0
	elif a == null:
		a = _defecto(b)
	elif b == null:
		b = _defecto(a)
	if a is bool or b is bool:
		var uno = _verdad(a)
		var dos = _verdad(b)
		if op == "==":
			return uno == dos
		if op == "!=":
			return uno != dos
		return false
	if a is int or b is int:
		return _ordenar(a if a is int else 0, op, b if b is int else 0)
	return _ordenar(str(a).to_lower(), op, str(b).to_lower())


static func _ordenar(x, op: String, y) -> bool:
	if op == "==":
		return x == y
	if op == "!=":
		return x != y
	if op == "<":
		return x < y
	if op == ">":
		return x > y
	if op == "<=":
		return x <= y
	return x >= y


## Las variables que alguien tiene que poner para que esto pueda cumplirse.
static func _necesarias(n: Dictionary, positivo: bool, lista: Array):
	var t = n["t"]
	if t == "y" and positivo:
		_necesarias(n["a"], positivo, lista)
		_necesarias(n["b"], positivo, lista)
	elif t == "no":
		_necesarias(n["a"], not positivo, lista)
	elif t == "var" and positivo:
		if not lista.has(n["nombre"]):
			lista.append(n["nombre"])
	elif t == "cmp" and positivo:
		var izq = n["izq"]
		var der = n["der"]
		if izq["k"] == "var" and _es_literal(der):
			if not _comparar_valores(null, n["op"], der["v"]) and not lista.has(izq["nombre"]):
				lista.append(izq["nombre"])


## Los "GALLINAS >= 3" que sí o sí tienen que cumplirse (los que van unidos con &&).
static func _usos(n: Dictionary, lista: Array):
	var t = n["t"]
	if t == "y":
		_usos(n["a"], lista)
		_usos(n["b"], lista)
	elif t == "cmp":
		var izq = n["izq"]
		var der = n["der"]
		if izq["k"] == "res" and izq["tipo"] == "num" and der["k"] == "num":
			lista.append({"clave": izq["clave"], "op": n["op"], "n": der["v"]})


# ---- en palabras
## "Pide: 3 gallinas contigo o más, y ..." Cómo entendió el juego esas condiciones.
static func explicar(terminos: Array) -> String:
	var partes = []
	for t in terminos:
		partes.append(_frase_termino(t))
	if partes.size() <= 1:
		return "".join(PackedStringArray(partes))
	var ultima = partes.pop_back()
	return ", ".join(PackedStringArray(partes)) + " y " + ultima


static func _frase_termino(t: Dictionary) -> String:
	var que = t["que"]
	if que == "expr":
		return _frase_nodo(t["arbol"])
	var texto = ""
	if que == "marca":
		return ("no «%s»" if t["no"] else "«%s»") % t["marca"]
	if que == "cmp":
		texto = _frase_variable(t["marca"], t["op"], t["valor"])
	else:
		texto = _frase_cantidad(que, t["op"] if t.has("op") else ">=", t["n"])
	if t["no"]:
		return "no pasa que " + texto
	return texto


static func _frase_nodo(n: Dictionary) -> String:
	var t = n["t"]
	if t == "const":
		return "siempre" if n["v"] else "nunca"
	if t == "var":
		return "«%s»" % n["nombre"]
	if t == "res":
		return _frase_bool(n["clave"], true)
	if t == "no":
		var a = n["a"]
		if a["t"] == "var":
			return "no «%s»" % a["nombre"]
		if a["t"] == "res":
			return _frase_bool(a["clave"], false)
		return "no (%s)" % _frase_nodo(a)
	if t == "y" or t == "o":
		return _frase_hijo(n["a"], t) + (" y " if t == "y" else " o ") + _frase_hijo(n["b"], t)
	return _frase_cmp(n)


static func _frase_hijo(n: Dictionary, padre: String) -> String:
	var texto = _frase_nodo(n)
	if (padre == "y" and n["t"] == "o") or (padre == "o" and n["t"] == "y"):
		return "(" + texto + ")"
	return texto


static func _frase_cmp(n: Dictionary) -> String:
	var izq = n["izq"]
	var der = n["der"]
	var op = n["op"]
	if izq["k"] == "res" and izq["tipo"] == "num" and der["k"] == "num":
		return _frase_cantidad(izq["clave"], op, der["v"])
	if der["k"] == "bool" and (izq["k"] == "res" or izq["k"] == "var"):
		var quiere = der["v"] == (op == "==")
		if izq["k"] == "res":
			return _frase_bool(izq["clave"], quiere)
		return ("«%s»" if quiere else "no «%s»") % izq["nombre"]
	if izq["k"] == "var" and _es_literal(der):
		return _frase_variable(izq["nombre"], op, der["v"])
	return "%s %s %s" % [_nombre_de(izq), _palabras_de(op), _nombre_de(der)]


static func _nombre_de(o: Dictionary) -> String:
	var k = o["k"]
	if k == "var":
		return "«%s»" % o["nombre"]
	if k == "res":
		return o["nombre"]
	if k == "bool":
		return "verdadero" if o["v"] else "falso"
	return _texto_operando(o)


static func _palabras_de(op: String) -> String:
	if op == "==":
		return "es igual a"
	if op == "!=":
		return "es distinto de"
	if op == ">=":
		return "es al menos"
	if op == ">":
		return "es más de"
	if op == "<=":
		return "es como mucho"
	return "es menos de"


static func _frase_variable(nombre: String, op: String, valor) -> String:
	if valor is bool:
		return ("«%s»" if valor == (op == "==") else "no «%s»") % nombre
	var que = str(valor) if valor is int else "\"%s\"" % str(valor)
	return "«%s» %s %s" % [nombre, _palabras_de(op), que]


static func _frase_bool(clave: String, quiere: bool) -> String:
	if clave == "escondido":
		return "estás escondido" if quiere else "no estás escondido"
	return "te persigue un guardia" if quiere else "no te persigue ningún guardia"


## Los datos de una palabra reservada a partir de su clave ("gallinas" -> GALLINAS).
static func _de_clave(clave: String) -> Dictionary:
	for nombre in RESERVADAS:
		if RESERVADAS[nombre]["clave"] == clave:
			return RESERVADAS[nombre]
	return {"clave": clave, "tipo": "num", "g": "m", "uno": clave, "varios": clave}


static func _frase_cantidad(clave: String, op: String, n: int) -> String:
	var r = _de_clave(clave)
	if clave == "piso":
		if op == "==":
			return "estar en el piso %d" % n
		if op == "!=":
			return "no estar en el piso %d" % n
		if op == ">=":
			return "estar del piso %d para arriba" % n
		if op == ">":
			return "estar arriba del piso %d" % n
		if op == "<=":
			return "estar del piso %d para abajo" % n
		return "estar abajo del piso %d" % n
	var que = r["uno"] if n == 1 else r["varios"]
	var ninguna = ("ninguna " if r["g"] == "f" else "ningún ") + r["uno"]
	if op == ">=":
		return "al menos %d %s" % [n, que]
	if op == ">":
		return "más de %d %s" % [n, que]
	if op == "<=":
		return ninguna if n == 0 else "%d %s o menos" % [n, que]
	if op == "<":
		if n <= 0:
			return "(esto nunca se cumple)"
		return ninguna if n == 1 else "menos de %d %s" % [n, que]
	if op == "==":
		return ninguna if n == 0 else "exactamente %d %s" % [n, que]
	return "distinto de %d %s" % [n, que]


## La sintaxis de antes: "no pateada y llave 2" -> lista de cosas que deben cumplirse todas.
## Sigue sirviendo; las palabras del juego en minúsculas (llave, gallinas...) dan un aviso.
static func _condicion_vieja(texto: String, numero: int, g: Dictionary) -> Array:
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
		var cmp = _comparador(p)
		if cmp["donde"] > 0:
			var izq = p.left(cmp["donde"]).strip_edges()
			var der = p.substr(cmp["donde"] + cmp["op"].length()).strip_edges()
			if izq == "" or der == "":
				g["errores"].append("Renglón %d: a «%s» le falta un lado." % [numero, p])
				continue
			var valor = _valor(der)
			if INTERNOS.has(izq):
				if not (valor is int):
					g["errores"].append("Renglón %d: «%s» se compara con un número, como %s >= 2." % [numero, izq, izq])
					continue
				_anota_vieja(INTERNOS[izq], izq, cmp["op"], valor, niega, numero, g)
				terminos.append({"no": niega, "que": INTERNOS[izq], "n": valor, "marca": "", "op": cmp["op"]})
			else:
				terminos.append({"no": niega, "que": "cmp", "n": 1, "marca": izq, "op": cmp["op"],
					"valor": valor})
				# Si sin haberla puesto ya se cumple, no hace falta que alguien la ponga.
				if _comparar(_defecto(valor), cmp["op"], valor) == niega and not g["usan"].has(izq):
					g["usan"].append(izq)
			continue
		if _es_interno(p):
			var palabras = p.split(" ", false)
			var que = INTERNOS[palabras[0]]
			var cuantos = 1
			if palabras.size() == 2:
				cuantos = palabras[1].to_int()
			elif que == "veces":
				g["errores"].append("Renglón %d: a «veces» le falta el número, como ? veces 2." % numero)
			_anota_vieja(que, palabras[0], ">=", cuantos, niega, numero, g)
			terminos.append({"no": niega, "que": que, "n": cuantos, "marca": ""})
		else:
			terminos.append({"no": niega, "que": "marca", "n": 1, "marca": p})
			if not g["usan"].has(p):
				g["usan"].append(p)
	return terminos


## Lo que usa una condición de la sintaxis de antes: su palabra del juego, y el aviso de
## que ahora se escribe en MAYÚSCULAS.
static func _anota_vieja(que: String, escrita: String, op: String, n: int, niega: bool, numero: int, g: Dictionary):
	if not g["claves"].has(que):
		g["claves"].append(que)
	if not niega:
		g["usos"].append({"clave": que, "op": op, "n": n})
	var aviso = "Renglón %d: «%s» ahora se escribe %s; así todavía funciona, pero conviene cambiarlo." % [
		numero, escrita, NOMBRE_NUEVO[que]]
	if not g["avisos"].has(aviso):
		g["avisos"].append(aviso)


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
		elif tipo == "cutscene":
			codigo.append({"op": "cutscene", "nombre": nodo["nombre"], "n": nodo["n"]})
		elif tipo == "noop":
			pass
		elif tipo == "asigna":
			codigo.append({"op": "asigna", "nombre": nodo["nombre"], "modo": nodo["modo"],
				"valor": nodo["valor"], "n": nodo["n"]})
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
		elif op == "cutscene":
			hilo["i"] = i + 1
			return {"tipo": "cutscene", "nombre": c["nombre"], "n": c["n"]}
		elif op == "asigna":
			_asignar_en(hilo["marcas"], c)
			hilo["i"] = i + 1
		else:
			return {"tipo": "fin", "cortar": c["cortar"], "atorado": false}
	return {"tipo": "fin", "cortar": false, "atorado": false}


static func elegir(hilo: Dictionary, cual: int):
	hilo["i"] = hilo["esperando"][cual]


static func cumple(marcas: Dictionary, contar: Callable, terminos: Array) -> bool:
	for t in terminos:
		var hay = false
		if t["que"] == "expr":
			hay = _evaluar(t["arbol"], marcas, contar)
		elif t["que"] == "marca":
			hay = _verdad(marcas.get(t["marca"]))
		elif t["que"] == "cmp":
			hay = _comparar(marcas.get(t["marca"], _defecto(t["valor"])), t["op"], t["valor"])
		elif t.has("op"):
			hay = _comparar(contar.call(t["que"]), t["op"], t["n"])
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


## "> nombre = v", "+=" y "-=". Lo falso, el 0 y el texto vacío se borran: es no haberlo puesto.
static func _asignar_en(marcas: Dictionary, paso: Dictionary):
	var nombre = paso["nombre"]
	var nuevo = paso["valor"]
	if paso["modo"] == "+=":
		var actual = marcas.get(nombre)
		if nuevo is int:
			nuevo = (actual if actual is int else 0) + nuevo
		else:
			nuevo = (actual if actual is String else "") + str(nuevo)
	elif paso["modo"] == "-=":
		var actual = marcas.get(nombre)
		nuevo = (actual if actual is int else 0) - nuevo
	if _verdad(nuevo):
		marcas[nombre] = nuevo
	else:
		marcas.erase(nombre)


static func _clave(i: int, marcas: Dictionary) -> String:
	var nombres = marcas.keys()
	nombres.sort()
	var partes = PackedStringArray()
	for nombre in nombres:
		var v = marcas[nombre]
		if v is bool:
			partes.append(nombre)
		else:
			partes.append("%s=%s" % [nombre, str(v)])
	return str(i) + "|" + ",".join(partes)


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
		elif op == "asigna":
			var cambiadas = marcas.duplicate()
			_asignar_en(cambiadas, c)
			pendientes.append([i + 1, cambiadas])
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
		if dicho.begins_with("#") or dicho.begins_with(">") or dicho.begins_with("->") or dicho.begins_with("==") \
				or dicho.begins_with("? ") or dicho.begins_with("+ ") or dicho.begins_with("\\") \
				or es_opcion(dicho):
			dicho = "\\" + dicho
		salida.append(sangria + dicho)
