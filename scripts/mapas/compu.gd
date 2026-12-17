extends RefCounted
## Cómo es una computadora: sus datos, valores permitidos y revisión.
## Aquí no hay nada visual: lo usan el editor, el nivel y las pantallas de las compus.

## [valor, texto] para el editor.
const TIPOS = [["plataforma", "Mapa 2D"], ["cuestionario", "Cuestionario"],
	["estados", "Cambio de estados"]]
const RETOS = [["libre", "Sin límite"], ["vidas", "Vidas"], ["tiempo", "Tiempo"],
	["perfecto", "No la cagues"], ["limitado", "Limitado (tú eliges todo)"]]
const AL_PERDER = [["reintentar", "Se cierra y se puede reintentar"],
	["nivel", "Pierdes el nivel (punto de control)"]]
const BANCOS = [["", "Las que yo escriba"], ["preguntas", "Del juego: seguridad"],
	["mate", "Del juego: matemáticas"], ["sql", "Del juego: SQL"]]
const ORDENES = [["fijo", "En el orden en que están"], ["azar", "Al azar"]]
## Tipos de antes (y los que usan los capítulos): cómo se traducen.
const NOMBRES = {
	"modulos": "9 módulos",
	"preguntas": "Preguntas",
	"mate": "Matemáticas",
	"sql": "SQL",
	"plataforma": "Plataformero 2D",
}

## [mínimo, máximo]
const COLUMNAS = [1, 8]
const RENGLONES = [1, 6]
const CUANTOS_ESTADOS = [2, 6]
const VIDAS = [1, 9]
const SEGUNDOS = [5, 600]
const MOVIMIENTOS = [1, 99]
const OPCIONES_MAXIMAS = 4
const PREGUNTAS_MAXIMAS = 40
const LARGO_ESTADO = 12
## Combinaciones que revisa el solucionador antes de conformarse con la mejor.
const BUSQUEDA_MAXIMA = 20000

## Una computadora nueva. "mapa" es un archivo 2D guardado y "dentro", uno propio.
const NUEVA = {"grupo": "A", "tipo": "estados", "nivel": 2, "titulo": "", "mensaje": "",
	"reto": "libre", "vidas": 3, "segundos": 30, "movimientos": 10, "al_perder": "reintentar",
	"mapa": "", "dentro": {}, "personaje": "", "fondo": "",
	"banco": "", "preguntas": [], "orden": "fijo", "revolver": true, "pasar": 0,
	"columnas": 3, "renglones": 3, "estados": ["libre", "OBEDECE"], "meta": 0,
	"al_azar": true, "inicial": []}
const NUMEROS = {"nivel": [1, 48], "vidas": VIDAS, "segundos": SEGUNDOS,
	"movimientos": MOVIMIENTOS, "pasar": [0, PREGUNTAS_MAXIMAS], "columnas": COLUMNAS,
	"renglones": RENGLONES, "meta": [0, 5]}


## La computadora de un tipo suelto ("mate", "modulos"...), como las de los capítulos.
static func de_tipo(tipo: String, nivel = 2) -> Dictionary:
	return normalizar({"tipo": tipo, "nivel": nivel})


## Revisa lo leído de un archivo y completa lo que falte. No toca "dentro": el
## mapa 2D lo revisa formato.gd.
static func normalizar(leidas: Dictionary) -> Dictionary:
	var o = NUEVA.duplicate(true)
	for campo in leidas:
		if not o.has(campo):
			o[campo] = leidas[campo]
			continue
		var valor = leidas[campo]
		match campo:
			"preguntas":
				o[campo] = _preguntas(valor)
			"estados":
				o[campo] = _estados(valor)
			"inicial":
				o[campo] = _enteros(valor)
			"dentro":
				o[campo] = valor if valor is Dictionary else {}
			"revolver", "al_azar":
				o[campo] = bool(valor)
			_:
				if NUMEROS.has(campo):
					o[campo] = clampi(int(valor), NUMEROS[campo][0], NUMEROS[campo][1])
				else:
					o[campo] = str(valor)
	# Los tipos de antes.
	var antes = str(o["tipo"])
	if antes == "modulos":
		o["tipo"] = "estados"
	elif antes in ["preguntas", "mate", "sql"]:
		o["tipo"] = "cuestionario"
		o["banco"] = antes
	if not _tiene(TIPOS, o["tipo"]):
		o["tipo"] = "estados"
	if not _tiene(retos_de(o["tipo"]), o["reto"]):
		o["reto"] = "libre"
	for par in [["al_perder", AL_PERDER], ["banco", BANCOS], ["orden", ORDENES]]:
		if not _tiene(par[1], o[par[0]]):
			o[par[0]] = par[1][0][0]
	o["meta"] = clampi(o["meta"], 0, o["estados"].size() - 1)
	if not o["inicial"].is_empty():
		o["inicial"] = tablero(o)
	return o


static func _tiene(lista, valor) -> bool:
	for par in lista:
		if par[0] == valor:
			return true
	return false


static func _preguntas(valor) -> Array:
	var lista = []
	if not (valor is Array):
		return lista
	for cruda in valor.slice(0, PREGUNTAS_MAXIMAS):
		if not (cruda is Dictionary):
			continue
		var ops = []
		if cruda.get("ops") is Array:
			for op in cruda["ops"].slice(0, OPCIONES_MAXIMAS):
				ops.append(str(op))
		if ops.is_empty():
			ops.append("")
		var bien = []
		var marcadas = cruda.get("bien", [0])
		if not (marcadas is Array):
			marcadas = [marcadas]
		for i in marcadas:
			if int(i) >= 0 and int(i) < ops.size() and not bien.has(int(i)):
				bien.append(int(i))
		if bien.is_empty():
			bien.append(0)
		lista.append({"p": str(cruda.get("p", "")), "ops": ops, "bien": bien})
	return lista


static func _estados(valor) -> Array:
	var lista = []
	if valor is Array:
		for nombre in valor.slice(0, CUANTOS_ESTADOS[1]):
			lista.append(str(nombre).left(LARGO_ESTADO))
	while lista.size() < CUANTOS_ESTADOS[0]:
		lista.append(NUEVA["estados"][lista.size()])
	return lista


static func _enteros(valor) -> Array:
	var lista = []
	if valor is Array:
		for n in valor:
			lista.append(int(n))
	return lista


## Una pregunta en blanco.
static func pregunta_nueva() -> Dictionary:
	return {"p": "", "ops": ["", ""], "bien": [0]}


## Los formatos de dificultad que acepta ese tipo ("Vidas" no aplica a los estados).
static func retos_de(tipo: String) -> Array:
	var lista = []
	for par in RETOS:
		if not (tipo == "estados" and par[0] == "vidas"):
			lista.append(par)
	return lista


## Lo que se limita al jugar: lo del reto, menos lo que «Ando chill» apaga (las vidas, y el
## tiempo salvo que lo pidas en Opciones). Para mostrarlo en el editor se usa limites().
static func limites_de_juego(o: Dictionary, chill = false, chill_con_tiempo = false) -> Dictionary:
	var l = limites(o)
	if chill:
		l["vidas"] = 0
		if not chill_con_tiempo:
			l["segundos"] = 0
	return l


## Qué se limita. 0 = sin límite. "justo": solo los toques exactos (estados).
static func limites(o: Dictionary) -> Dictionary:
	var l = {"vidas": 0, "segundos": 0, "movimientos": 0, "justo": false}
	var estados = o["tipo"] == "estados"
	match o["reto"]:
		"vidas":
			l["vidas"] = o["vidas"]
		"tiempo":
			l["segundos"] = o["segundos"]
		"perfecto":
			l["segundos"] = o["segundos"]
			if estados:
				l["justo"] = true
			else:
				l["vidas"] = 1
		"limitado":
			l["segundos"] = o["segundos"]
			if estados:
				l["movimientos"] = o["movimientos"]
			else:
				l["vidas"] = o["vidas"]
	return l


# ------------------------------------------------------------ cambio de estados
static func casillas(o: Dictionary) -> int:
	return o["columnas"] * o["renglones"]


## El estado inicial escrito, ajustado al tamaño (lo que falte queda resuelto).
static func tablero(o: Dictionary) -> Array:
	var lista = []
	for i in casillas(o):
		var valor = o["inicial"][i] if i < o["inicial"].size() else o["meta"]
		lista.append(clampi(int(valor), 0, o["estados"].size() - 1))
	return lista


## Cambia el ancho o el alto sin mover de lugar lo que ya estaba puesto.
static func cambiar_medidas(o: Dictionary, columnas: int, renglones: int):
	if not o["inicial"].is_empty():
		var viejo = tablero(o)
		var nuevo = []
		for y in renglones:
			for x in columnas:
				var dentro = x < o["columnas"] and y < o["renglones"]
				nuevo.append(viejo[y * o["columnas"] + x] if dentro else o["meta"])
		o["inicial"] = nuevo
	o["columnas"] = columnas
	o["renglones"] = renglones


## La casilla y sus vecinas (arriba, abajo, izquierda y derecha).
static func vecinas(i: int, columnas: int, renglones: int) -> Array:
	var x = i % columnas
	var y = floori(i / float(columnas))
	var lista = []
	for paso in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nx = x + paso.x
		var ny = y + paso.y
		if nx >= 0 and nx < columnas and ny >= 0 and ny < renglones:
			lista.append(ny * columnas + nx)
	return lista


## Un toque: la casilla y sus vecinas pasan al siguiente estado.
static func tocar(casilla: Array, i: int, columnas: int, renglones: int, cuantos: int):
	for j in vecinas(i, columnas, renglones):
		casilla[j] = (casilla[j] + 1) % cuantos


## Un estado inicial al azar que sí se puede resolver ("toques" casillas distintas).
static func al_azar(o: Dictionary, toques: int, rng: RandomNumberGenerator) -> Array:
	var total = casillas(o)
	var cuantos = o["estados"].size()
	var resuelto = []
	resuelto.resize(total)
	resuelto.fill(o["meta"])
	for intento in 30:
		var lista = resuelto.duplicate()
		var orden = range(total)
		for i in total:
			var j = rng.randi_range(i, total - 1)
			var guardada = orden[i]
			orden[i] = orden[j]
			orden[j] = guardada
		for i in orden.slice(0, clampi(toques, 1, total)):
			for vez in rng.randi_range(1, cuantos - 1):
				tocar(lista, i, o["columnas"], o["renglones"], cuantos)
		if lista != resuelto:
			return lista
	# Casi imposible: un solo toque en la primera casilla siempre cambia algo.
	tocar(resuelto, 0, o["columnas"], o["renglones"], cuantos)
	return resuelto


## ¿Se puede dejar todo en "meta"? Regresa {"hay", "toques", "veces", "exacto"}:
## "veces" es cuántas veces tocar cada casilla en la solución más corta hallada.
## Resuelve el sistema de ecuaciones (módulo la cantidad de estados) diagonalizando.
static func resolver(inicial: Array, columnas: int, renglones: int, cuantos: int, meta: int) -> Dictionary:
	var nada = {"hay": false, "toques": 0, "veces": [], "exacto": true}
	var total = columnas * renglones
	var a = []
	var v = []
	var b = []
	for i in total:
		var fila = []
		fila.resize(total)
		fila.fill(0)
		a.append(fila)
		var identidad = fila.duplicate()
		identidad[i] = 1
		v.append(identidad)
		b.append(posmod(meta - int(inicial[i]), cuantos))
	for j in total:
		for i in vecinas(j, columnas, renglones):
			a[i][j] = 1
	var k = 0
	while k < total:
		var pivote = Vector2i(-1, -1)
		var menor = cuantos
		for i in range(k, total):
			for j in range(k, total):
				if a[i][j] != 0 and a[i][j] < menor:
					menor = a[i][j]
					pivote = Vector2i(j, i)
		if pivote.x < 0:
			break
		var otra = a[k]
		a[k] = a[pivote.y]
		a[pivote.y] = otra
		var guardado = b[k]
		b[k] = b[pivote.y]
		b[pivote.y] = guardado
		for matriz in [a, v]:
			for fila in matriz:
				var valor = fila[k]
				fila[k] = fila[pivote.x]
				fila[pivote.x] = valor
		var p = a[k][k]
		var limpio = true
		for i in range(k + 1, total):
			if a[i][k] == 0:
				continue
			var q = floori(a[i][k] / float(p))
			for j in range(k, total):
				a[i][j] = posmod(a[i][j] - q * a[k][j], cuantos)
			b[i] = posmod(b[i] - q * b[k], cuantos)
			if a[i][k] != 0:
				limpio = false
		for j in range(k + 1, total):
			if a[k][j] == 0:
				continue
			var q = floori(a[k][j] / float(p))
			for matriz in [a, v]:
				for fila in matriz:
					fila[j] = posmod(fila[j] - q * fila[k], cuantos)
			if a[k][j] != 0:
				limpio = false
		# Si quedaron residuos, son menores que el pivote: se repite con ellos.
		if limpio:
			k += 1
	var base = []
	base.resize(total)
	base.fill(0)
	var libres = []
	for i in total:
		var d = a[i][i]
		var g = _mcd(d, cuantos)
		if b[i] % g != 0:
			return nada
		var m = floori(cuantos / float(g))
		if m > 1:
			base[i] = posmod(floori(b[i] / float(g)) * _inverso(floori(d / float(g)), m), m)
		if g > 1:
			var salto = []
			for fila in total:
				salto.append(posmod(v[fila][i] * m, cuantos))
			libres.append({"salto": salto, "tope": g})
	var veces = []
	for fila in total:
		var suma = 0
		for j in total:
			suma += v[fila][j] * base[j]
		veces.append(posmod(suma, cuantos))
	# Entre todas las soluciones, la de menos toques.
	var mejores = veces.duplicate()
	var menos = _sumar(veces)
	var cuenta = []
	cuenta.resize(libres.size())
	cuenta.fill(0)
	var vistas = 1
	var exacto = true
	while true:
		var cual = 0
		while cual < libres.size():
			var salto = libres[cual]["salto"]
			for i in total:
				veces[i] = (veces[i] + salto[i]) % cuantos
			cuenta[cual] += 1
			if cuenta[cual] < libres[cual]["tope"]:
				break
			cuenta[cual] = 0
			cual += 1
		if cual >= libres.size():
			break
		var toques = _sumar(veces)
		if toques < menos:
			menos = toques
			mejores = veces.duplicate()
		vistas += 1
		if vistas >= BUSQUEDA_MAXIMA:
			exacto = false
			break
	return {"hay": true, "toques": menos, "veces": mejores, "exacto": exacto}


static func _mcd(x: int, y: int) -> int:
	while y != 0:
		var resto = x % y
		x = y
		y = resto
	return x


static func _inverso(x: int, m: int) -> int:
	for i in range(1, m):
		if (x * i) % m == 1:
			return i
	return 0


static func _sumar(lista: Array) -> int:
	var suma = 0
	for n in lista:
		suma += n
	return suma


# ------------------------------------------------------------ revisión y resumen
## Cosas raras de una computadora. "errores": no se puede pasar.
static func revisar(o: Dictionary) -> Dictionary:
	var errores = []
	var avisos = []
	if o["tipo"] == "cuestionario" and o["banco"] == "":
		var buenas = 0
		for n in o["preguntas"].size():
			var dato = o["preguntas"][n]
			if dato["p"].strip_edges() == "":
				avisos.append("La pregunta %d no tiene texto (no sale)." % (n + 1))
				continue
			var llenas = 0
			var correcta = false
			for i in dato["ops"].size():
				if dato["ops"][i].strip_edges() != "":
					llenas += 1
					correcta = correcta or dato["bien"].has(i)
			if llenas < dato["ops"].size():
				avisos.append("La pregunta %d tiene opciones vacías (no salen)." % (n + 1))
			if not correcta:
				avisos.append("La pregunta %d tiene vacía su respuesta correcta (no sale)." % (n + 1))
				continue
			buenas += 1
		if buenas == 0:
			avisos.append("No tiene preguntas listas: saldrán las del juego.")
		elif o["pasar"] > buenas:
			avisos.append("Pide %d correctas y solo hay %d preguntas: se piden %d." % [
				o["pasar"], buenas, buenas])
	if o["tipo"] == "estados" and not o["al_azar"]:
		var s = resolver(tablero(o), o["columnas"], o["renglones"], o["estados"].size(), o["meta"])
		if not s["hay"]:
			errores.append("El estado inicial no tiene solución.")
		elif s["toques"] == 0:
			errores.append("El estado inicial ya está resuelto.")
		elif o["reto"] == "limitado" and o["movimientos"] < s["toques"]:
			errores.append("Con %d movimientos no alcanza: se necesitan %d." % [
				o["movimientos"], s["toques"]])
	if o["tipo"] == "estados":
		var vistos = {}
		for nombre in o["estados"]:
			if nombre.strip_edges() == "":
				avisos.append("Hay un estado sin nombre.")
			elif vistos.has(nombre):
				avisos.append("Hay dos estados que se llaman «%s»." % nombre)
			vistos[nombre] = true
	return {"errores": errores, "avisos": avisos}


static func texto_de(lista, valor) -> String:
	for par in lista:
		if par[0] == valor:
			return par[1]
	return str(valor)


## Una línea que dice cómo es (para el panel del editor).
static func resumen(o: Dictionary) -> String:
	var lineas = PackedStringArray()
	var que = texto_de(TIPOS, o["tipo"])
	match o["tipo"]:
		"estados":
			que += ", %d x %d, %d estados" % [o["columnas"], o["renglones"], o["estados"].size()]
		"cuestionario":
			if o["banco"] == "":
				que += ", %d preguntas tuyas" % o["preguntas"].size()
			else:
				que += ", %s" % texto_de(BANCOS, o["banco"]).to_lower()
		"plataforma":
			if not o["dentro"].is_empty():
				que += ", con su propio mapa"
			elif o["mapa"] != "":
				que += ", " + o["mapa"].get_file()
			else:
				que += ", al azar"
	lineas.append(que)
	var l = limites(o)
	var reto = texto_de(RETOS, o["reto"])
	var partes = PackedStringArray()
	if l["segundos"] > 0:
		partes.append("%d s" % l["segundos"])
	if l["vidas"] > 0:
		partes.append("%d vida%s" % [l["vidas"], "" if l["vidas"] == 1 else "s"])
	if l["movimientos"] > 0:
		partes.append("%d movimientos" % l["movimientos"])
	if l["justo"]:
		partes.append("toques exactos")
	if not partes.is_empty():
		reto = "%s: %s" % [reto.get_slice(" (", 0), ", ".join(partes)]
	lineas.append(reto)
	return "\n".join(lineas)
