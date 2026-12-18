extends RefCounted
## Mapas propios: catálogo de piezas, leer, guardar y revisar.
## Un mapa es un archivo JSON: "filas" (una letra por casilla) y "datos"
## (las opciones de computadoras, puertas, personajes, guardias, casetas y
## escaleras, por casilla "x,y"). Una caseta puede guardar adentro otro mapa
## completo ("dentro"). Un mapa 2.5D puede tener más pisos ("plantas"), cada uno
## con sus propias "filas", "datos" y "piso" (el dibujo del suelo).
## Aquí no hay nada visual: lo usan el editor, el nivel y los menús.

const Guion = preload("res://scripts/mapas/guion.gd")
const Compu = preload("res://scripts/mapas/compu.gd")
const CARPETA_PLATAFORMA = "res://assets/plataforma"
const CARPETA_FONDOS = "res://assets/plataforma/fondos"
const CARPETA_PROYECTO = "res://mapas"
const CARPETA_USUARIO = "user://mapas"
const CARPETA_MUSICA = "res://assets/music"
## true = el editor también aparece en el juego exportado (para quien juega).
const EDITOR_PARA_JUGADORAS = false

## [ancho mínimo, ancho máximo, alto mínimo, alto máximo]
const LIMITES = {"sala": [10, 60, 8, 40], "plataforma": [20, 120, 10, 60]}
## Casetas dentro de casetas: hasta aquí.
const FONDO_MAXIMO = 4
## Pisos que puede tener un mismo mapa 2.5D (el de abajo cuenta).
const PLANTAS_MAXIMAS = 5
## Casillas de vacío entre un piso y el siguiente, ya en el mundo del juego.
const SEPARACION_PISOS = 32
## Tamaño de las casetas, en casillas: [mínimo, máximo]. El ancho siempre es non
## para que la puerta quede en medio. El alto es solo cómo se ve.
const CASETA_ANCHO = [1, 11]
const CASETA_ALTO = [3, 6]
const CASETA_FONDO = [1, 10]
const ESCALERAS = ["U", "B"]
## Casillas de fondo que ocupa una escalera.
const LARGO_ESCALERA = 2
## Lo que se ve de un jalón en el juego, más o menos (en casillas).
const VISTA = {"sala": Vector2i(16, 10), "plataforma": Vector2i(20, 10)}
const VISTA_PLATAFORMA_FULL = Vector2i(32, 18)
## Una casilla está "vacía" si no hay nada que hacer a esta distancia.
const RADIO_INTERES = 5

## Piezas de los mapas 2.5D. "marca" es el letrero chiquito que se ve en el editor.
const SALA = [
	{"c": ".", "nombre": "Piso (borrar)", "icono": "", "marca": "",
		"ayuda": "Casilla vacía. El clic derecho también borra."},
	{"c": "P", "nombre": "Kiu (inicio)", "icono": "res://assets/sprites/kiu0_0.png", "marca": "",
		"ayuda": "Donde empieza Kiu. Solo puede haber uno."},
	{"c": "S", "nombre": "Salida", "icono": "", "marca": "SAL",
		"ayuda": "Al pisarla termina el mapa, si se cumple lo que pide."},
	{"c": "#", "nombre": "Pared", "icono": "res://assets/sprites/pared.png", "marca": "",
		"ayuda": "No se puede pasar y tapa la vista de los guardias."},
	{"c": "J", "nombre": "Jaulas", "icono": "res://assets/sprites/jaula.png", "marca": "",
		"ayuda": "Obstáculo. Tapa la vista."},
	{"c": "H", "nombre": "Heno", "icono": "res://assets/sprites/heno.png", "marca": "",
		"ayuda": "Obstáculo. Tapa la vista."},
	{"c": "X", "nombre": "Bloque invisible", "icono": "", "marca": "⊘",
		"ayuda": "Bloque sólido invisible al jugar. En el editor se muestra con el símbolo ⊘."},
	{"c": "M", "nombre": "Madera", "icono": "res://assets/sprites/madera.png", "marca": "",
		"ayuda": "Obstáculo. Tapa la vista."},
	{"c": "T", "nombre": "Metal", "icono": "res://assets/sprites/metal.png", "marca": "",
		"ayuda": "Obstáculo. Tapa la vista."},
	{"c": "C", "nombre": "Caseta", "icono": "res://assets/sprites/caseta_0.png", "marca": "",
		"ayuda": "La casilla es su puerta: crece hacia los lados y hacia atrás. Guarda otro mapa."},
	{"c": "U", "nombre": "Escalera que sube", "icono": "res://assets/sprites/escalera_sube.png", "marca": "",
		"ayuda": "Lleva al piso de arriba. Se une con la que baja del mismo grupo."},
	{"c": "B", "nombre": "Escalera que baja", "icono": "res://assets/sprites/escalera_baja.png", "marca": "",
		"ayuda": "Lleva al piso de abajo. Se une con la que sube del mismo grupo."},
	{"c": "g", "nombre": "Gallina obediente", "icono": "res://assets/sprites/gallina_0.png", "marca": "",
		"ayuda": "Con Acción, Kiu desactiva su obediencia y lo sigue."},
	{"c": "x", "nombre": "Gallina caída", "icono": "res://assets/sprites/ave_caida_0.png", "marca": "",
		"ayuda": "Se levanta con un huevo."},
	{"c": "r", "nombre": "Huevo (revive)", "icono": "res://assets/sprites/revivir_0.png", "marca": "",
		"ayuda": "Sirve para revivir a una gallina caída."},
	{"c": "k", "nombre": "Llave", "icono": "res://assets/sprites/llave_0.png", "marca": "",
		"ayuda": "Abre una puerta o jaula con llave. Se gasta."},
	{"c": "L", "nombre": "Puerta con llave", "icono": "res://assets/sprites/madera.png", "marca": "LL",
		"ayuda": "Se abre con una llave."},
	{"c": "Q", "nombre": "Gallina bajo llave", "icono": "res://assets/sprites/gallina_0.png", "marca": "LL",
		"ayuda": "Gallina en una jaula que se abre con llave."},
	{"c": "c", "nombre": "Computadora", "icono": "res://assets/sprites/terminal_0.png", "marca": "",
		"ayuda": "Al resolver su puzzle abre las puertas y jaulas de su grupo."},
	{"c": "D", "nombre": "Puerta de compu", "icono": "res://assets/sprites/metal.png", "marca": "",
		"ayuda": "La abre una computadora del mismo grupo."},
	{"c": "K", "nombre": "Gallina bajo compu", "icono": "res://assets/sprites/gallina_0.png", "marca": "",
		"ayuda": "Jaula que abre una computadora del mismo grupo."},
	{"c": "h", "nombre": "Guardia de lado", "icono": "res://assets/sprites/empleado_0.png", "marca": "<>",
		"ayuda": "Camina a los lados. Elige su visión, su actitud y lo que dice."},
	{"c": "v", "nombre": "Guardia vertical", "icono": "res://assets/sprites/empleado_0.png", "marca": "^v",
		"ayuda": "Sube y baja. Elige su visión, su actitud y lo que dice."},
	{"c": "q", "nombre": "Guardia quieto", "icono": "res://assets/sprites/empleado_0.png", "marca": "",
		"ayuda": "Vigila su lugar. Elige a dónde mira, su visión y lo que dice."},
	{"c": "n", "nombre": "Personaje", "icono": "res://assets/sprites/pepe_0.png", "marca": "...",
		"ayuda": "Elige nombre, letrero de acción, diálogo, voz, entrada y qué pasa después."},
	{"c": "!", "nombre": "Nota", "icono": "res://assets/sprites/nota_0.png", "marca": "",
		"ayuda": "Se lee con Acción."},
	{"c": "E", "nombre": "Escondite", "icono": "res://assets/sprites/heno.png", "marca": "ESC",
		"ayuda": "Con Acción Kiu se mete y los guardias no lo ven; sale con Acción o B. No se puede entrar si ya te persiguen o te están viendo. [Provisional]"},
	{"c": "*", "nombre": "Punto de control", "icono": "", "marca": "PC",
		"ayuda": "Si te atrapan después de pisarlo, regresas ahí."},
	{"c": "O", "nombre": "Portal / Conexión", "icono": "", "marca": "PRT",
		"ayuda": "Conecta con otra room o punto. Elige spawn, modo (al tocar o interactuar) y condición."},
	{"c": "Z", "nombre": "Trigger invisible", "icono": "", "marca": "TRG",
		"ayuda": "Zona invisible que ejecuta código al tocarla (change_camera, fade_out, fade_in, teleport_player, play_cutscene)."},
]

## Piezas de los mapas 2D (el plataformero de la computadora).
const PLATAFORMA = [
	{"c": ".", "nombre": "Aire (borrar)", "icono": "", "marca": "",
		"ayuda": "Casilla vacía. El clic derecho también borra."},
	{"c": "P", "nombre": "Inicio", "icono": "res://assets/sprites/cientifico_0.png", "marca": "",
		"ayuda": "Donde empieza el científico. Solo puede haber uno."},
	{"c": "M", "nombre": "Meta", "icono": "res://assets/plataforma/meta.png", "marca": "",
		"ayuda": "Tocarla resuelve el puzzle."},
	{"c": "#", "nombre": "Ladrillo gris", "icono": "res://assets/plataforma/bloque.png", "marca": "",
		"ayuda": "Piso y paredes. Abajo del mapa no hay nada: hay que poner piso."},
	{"c": "R", "nombre": "Ladrillo rojo", "icono": "res://assets/plataforma/bloques/ladrillo.png",
		"marca": "", "ayuda": "Bloque sólido."},
	{"c": "T", "nombre": "Pasto", "icono": "res://assets/plataforma/bloques/pasto.png", "marca": "",
		"ayuda": "Bloque sólido. Queda bien encima de la tierra."},
	{"c": "D", "nombre": "Tierra", "icono": "res://assets/plataforma/bloques/tierra.png", "marca": "",
		"ayuda": "Bloque sólido."},
	{"c": "W", "nombre": "Madera", "icono": "res://assets/plataforma/bloques/madera.png", "marca": "",
		"ayuda": "Bloque sólido."},
	{"c": "A", "nombre": "Metal", "icono": "res://assets/plataforma/bloques/metal.png", "marca": "",
		"ayuda": "Bloque sólido."},
	{"c": "H", "nombre": "Heno", "icono": "res://assets/plataforma/bloques/heno.png", "marca": "",
		"ayuda": "Bloque sólido."},
	{"c": "1", "nombre": "Bloque tuyo 1", "icono": "res://assets/plataforma/bloques/mio1.png",
		"marca": "1", "ayuda": "Sólido. Cambia su dibujo en assets/plataforma/bloques/mio1.png."},
	{"c": "2", "nombre": "Bloque tuyo 2", "icono": "res://assets/plataforma/bloques/mio2.png",
		"marca": "2", "ayuda": "Sólido. Cambia su dibujo en assets/plataforma/bloques/mio2.png."},
	{"c": "3", "nombre": "Bloque tuyo 3", "icono": "res://assets/plataforma/bloques/mio3.png",
		"marca": "3", "ayuda": "Sólido. Cambia su dibujo en assets/plataforma/bloques/mio3.png."},
	{"c": "E", "nombre": "Escalera", "icono": "res://assets/plataforma/escalera.png", "marca": "",
		"ayuda": "Se trepa con arriba y abajo. La punta de arriba se puede pisar."},
	{"c": "^", "nombre": "Pinchos", "icono": "res://assets/plataforma/pinchos.png", "marca": "",
		"ayuda": "Tocarlos reinicia."},
	{"c": "o", "nombre": "Ficha", "icono": "", "marca": "F",
		"ayuda": "Hay que juntarlas todas para que la meta funcione."},
	{"c": "G", "nombre": "Guardia", "icono": "res://assets/sprites/empleado_0.png", "marca": "",
		"ayuda": "Camina sobre su plataforma. Tocarlo reinicia."},
	{"c": "*", "nombre": "Punto de control", "icono": "", "marca": "PC",
		"ayuda": "Checkpoint: si caes o tocas pinchos, regresas aquí (incluso entre rooms conectadas)."},
	{"c": "O", "nombre": "Portal / Conexión", "icono": "", "marca": "PRT",
		"ayuda": "Conecta con otra room o punto. Elige spawn, modo (al tocar o interactuar) y condición."},
]

## Bloques sólidos de los mapas 2D: letra -> dibujo.
const BLOQUES_2D = {"#": "bloque", "R": "bloques/ladrillo", "T": "bloques/pasto",
	"D": "bloques/tierra", "W": "bloques/madera", "A": "bloques/metal", "H": "bloques/heno",
	"1": "bloques/mio1", "2": "bloques/mio2", "3": "bloques/mio3"}
## Nombres de los fondos que trae el juego (los demás salen con su nombre de archivo).
const NOMBRES_FONDO = {"cielo": "Cielo", "atardecer": "Atardecer", "noche": "Noche",
	"granja": "Granja", "fabrica": "Fábrica", "laboratorio": "Laboratorio"}

const ALTURA_BLOQUE = [0, 10]
const INICIO_BLOQUE = [0, 10]
const BLOQUES_ALTOS = ["#", "J", "H", "M", "T"]
const OPCIONES = {
	"#": {"altura": 1, "inicio_y": 0, "patron": ""},
	"J": {"altura": 1, "inicio_y": 0, "patron": ""},
	"H": {"altura": 1, "inicio_y": 0, "patron": ""},
	"M": {"altura": 1, "inicio_y": 0, "patron": ""},
	"T": {"altura": 1, "inicio_y": 0, "patron": ""},
	"c": Compu.NUEVA,
	"D": {"grupo": "A"},
	"K": {"grupo": "A"},
	"n": {"figura": "empleado", "quien": "", "interaccion": "", "texto": "", "codigo": "", "voz": "",
		"entrada": "no", "despues": "nada", "grupo": "A"},
	"!": {"quien": "Nota", "interaccion": "", "texto": "", "codigo": "", "voz": ""},
	"h": {"quien": "", "interaccion": "", "texto": "", "codigo": "", "voz": "", "vision": 3, "actitud": "persigue",
		"oido": "sordo"},
	"v": {"quien": "", "interaccion": "", "texto": "", "codigo": "", "voz": "", "vision": 3, "actitud": "persigue",
		"oido": "sordo"},
	"q": {"quien": "", "interaccion": "", "texto": "", "codigo": "", "voz": "", "vision": 3, "actitud": "persigue",
		"oido": "sordo", "mira": "abajo"},
	"C": {"interaccion": "", "dentro": {}, "ancho": 3, "alto": 4, "profundidad": 2},
	"U": {"grupo": "A", "interaccion": ""},
	"B": {"grupo": "A", "interaccion": ""},
	"O": {"nombre": "", "destino_room": "", "destino_portal": "", "destino_planta": 0, "spawn_x": -1, "spawn_y": -1,
		"activacion": "on_touch", "condicion": "", "interaccion": "", "aviso": ""},
	"Z": {"codigo": "", "una_vez": "true"},
}
const ACTIVACIONES_PORTAL = [["on_touch", "Al tocar (on_touch)"],
	["on_interact", "Botón de interacción (on_interact)"]]
const TIPOS_VARIABLE = [["bool", "Interruptor (Sí/No)"], ["int", "Contador (Número)"],
	["string", "Texto"]]
const ALCANCES_VARIABLE = [["room", "Solo esta room"], ["mapa", "Todo el mapa"]]
const GUARDIAS = ["h", "v", "q"]
const VISION_MAXIMA = 8
## [valor, texto] para el editor.
const ENTRADAS = [["no", "Ya está ahí"], ["inicio", "Entra al empezar"], ["cerca", "Entra al acercarte"]]
const DESPUES = [["nada", "Nada"], ["llave", "Te da una llave"], ["huevo", "Te da un huevo"],
	["grupo", "Abre las puertas de un grupo"], ["irse", "Se va"]]
const ACTITUDES = [["persigue", "Persigue si te ve"], ["gallinas", "Solo si traes gallinas"],
	["tranquilo", "Tranquilo: no persigue"]]
## Qué hace un guardia cuando cacareas (el botón 3) a menos de RADIO_CACAREO casillas.
const OIDOS = [["sordo", "Sordo: ni se entera"], ["oye", "Oye: va a ver qué fue"],
	["ordena", "Oye y te da una orden"]]
const MIRADAS = [["abajo", "Abajo"], ["arriba", "Arriba"], ["izquierda", "Izquierda"], ["derecha", "Derecha"]]
## A quién controlas. "" = el de siempre (Kiu en 2.5D, el científico en 2D).
const JUGADORES = ["", "kiu", "camila", "pepe", "karen", "cientifico", "empleado", "louis", "jefe",
	"gallina", "gallo"]
const NOMBRES_JUGADOR = {"kiu": "Kiu", "camila": "Camila", "pepe": "Pepe", "karen": "Karen",
	"cientifico": "Científico", "empleado": "Empleado", "louis": "Louis", "jefe": "Jefe",
	"gallina": "Gallina", "gallo": "Gallo"}
const GRUPOS = ["A", "B", "C", "D"]
const COLOR_GRUPO = {"A": Color(0.45, 1.0, 0.6), "B": Color(0.45, 0.75, 1.0),
	"C": Color(1.0, 0.55, 0.85), "D": Color(1.0, 0.65, 0.35)}
const FIGURAS = ["empleado", "camila", "pepe", "karen", "cientifico", "louis", "jefe", "gallina", "gallo"]
const PISOS = ["piso_tierra", "piso_concreto", "piso_pasto"]
const SOLIDOS = ["#", "J", "H", "M", "T", "C", "U", "B", "E"]
const CERRADURAS = ["L", "Q", "D", "K"]
const AVES = ["g", "x", "Q", "K"]
## Lo que cuenta como "algo que pasa" y lo que cuenta como "algo que hacer".
const INTERES = ["P", "S", "g", "x", "r", "k", "L", "Q", "D", "K", "c", "h", "v", "q", "n", "!", "*",
	"U", "B", "E", "O"]
const ACCIONES = ["g", "x", "r", "k", "Q", "K", "c", "h", "v", "q", "n", "!", "E", "O"]
## [valor, texto]. -1 = todas las gallinas.
const REQUISITOS = [[0, "Nada"], [-1, "Todas las gallinas"], [1, "Al menos 1 gallina"],
	[2, "Al menos 2"], [3, "Al menos 3"], [5, "Al menos 5"]]
## [pantalla de la campaña después de la cual entra el mapa, texto]
const MOMENTOS = [["", "No (solo en Mapas)"], ["cine_camila", "Antes del Cap. 4"],
	["cap4", "Después del Cap. 4"], ["cap5", "Después del Cap. 5"],
	["cap6_camila", "Después de Cap. 6 Camila"], ["cap6_pepe", "Después de Cap. 6 Pepe"],
	["cine_destino", "Antes del viaje"], ["viaje", "Antes de Sinaloa"],
	["sinaloa", "Antes del jefe"]]


static func editor_visible() -> bool:
	return EDITOR_PARA_JUGADORAS or OS.is_debug_build()


static func catalogo(modo) -> Array:
	return PLATAFORMA if modo == "plataforma" else SALA


static func pieza(modo, c) -> Dictionary:
	for p in catalogo(modo):
		if p["c"] == c:
			return p
	return catalogo(modo)[0]


# ------------------------------------------------------------ casillas
static func columnas(m) -> int:
	return m["filas"][0].length()


static func renglones(m) -> int:
	return m["filas"].size()


static func dentro(m, x, y) -> bool:
	return x >= 0 and y >= 0 and y < renglones(m) and x < columnas(m)


static func letra(m, x, y) -> String:
	if not dentro(m, x, y):
		return ""
	return m["filas"][y][x]


static func clave(x, y) -> String:
	return "%d,%d" % [x, y]


static func opciones_de(m, x, y) -> Dictionary:
	var juntas = OPCIONES.get(letra(m, x, y), {}).duplicate(true)
	juntas.merge(m["datos"].get(clave(x, y), {}), true)
	return juntas


static func poner(m, x, y, c, extra = {}):
	if not dentro(m, x, y):
		return
	if c == "P":
		for i in renglones(m):
			m["filas"][i] = m["filas"][i].replace("P", ".")
	var fila = m["filas"][y]
	m["filas"][y] = fila.left(x) + c + fila.substr(x + 1)
	m["datos"].erase(clave(x, y))
	if OPCIONES.has(c) and (m["modo"] == "sala" or c == "O"):
		var nuevas = OPCIONES[c].duplicate(true)
		nuevas.merge(extra.duplicate(true), true)
		m["datos"][clave(x, y)] = nuevas


## Primera casilla con esa letra, o (-1, -1).
static func buscar(m, c) -> Vector2i:
	for y in renglones(m):
		var x = m["filas"][y].find(c)
		if x >= 0:
			return Vector2i(x, y)
	return Vector2i(-1, -1)


static func contar(m) -> Dictionary:
	var cuenta = {}
	for fila in m["filas"]:
		for c in fila:
			cuenta[c] = cuenta.get(c, 0) + 1
	return cuenta


## Cambia el tamaño. En 2.5D se agrega o quita a la derecha y abajo; en 2D la altura
## se agrega o quita por ARRIBA, para que el piso se quede donde está. El inicio y
## la salida (o meta) se mudan adentro. Regresa cuántas piezas quedaron fuera.
static func redimensionar(m, nuevo_ancho, nuevo_alto) -> int:
	var limite = LIMITES[m["modo"]]
	var w = clampi(nuevo_ancho, limite[0], limite[1])
	var h = clampi(nuevo_alto, limite[2], limite[3])
	var plano = m["modo"] == "plataforma"
	var viejas = m["filas"]
	var salto = h - viejas.size() if plano else 0
	var filas = []
	for y in h:
		var fila = ""
		var origen = y - salto
		if origen >= 0 and origen < viejas.size():
			fila = viejas[origen]
		filas.append(fila.left(w) + ".".repeat(maxi(0, w - fila.length())))
	m["filas"] = filas
	var importantes = ["P", "M"] if plano else ["P", "S"]
	var por_mudar = {}
	var fuera = 0
	for y in viejas.size():
		for x in viejas[y].length():
			var c = viejas[y][x]
			var ny = y + salto
			if c == "." or (x < w and ny >= 0 and ny < h):
				continue
			if importantes.has(c):
				por_mudar[c] = Vector2i(clampi(x, 0, w - 1), clampi(ny, 0, h - 1))
			else:
				fuera += 1
	var datos = {}
	for k in m["datos"]:
		var xy = k.split(",")
		var x = int(xy[0])
		var y = int(xy[1]) + salto
		if x < w and y >= 0 and y < h:
			datos[clave(x, y)] = m["datos"][k]
	m["datos"] = datos
	for c in importantes:
		if por_mudar.has(c) and buscar(m, c).x < 0:
			var lugar = _hueco(m, por_mudar[c])
			if lugar.x >= 0:
				poner(m, lugar.x, lugar.y, c)
	return fuera


## La casilla vacía más cercana (en 2D, de preferencia con piso abajo).
static func _hueco(m, cerca_de: Vector2i) -> Vector2i:
	var mejor = Vector2i(-1, -1)
	var puntos = INF
	for y in renglones(m):
		for x in columnas(m):
			if letra(m, x, y) != ".":
				continue
			var valor = Vector2(x - cerca_de.x, y - cerca_de.y).length()
			if m["modo"] == "plataforma" and not BLOQUES_2D.has(letra(m, x, y + 1)):
				valor += 1000.0
			if valor < puntos:
				puntos = valor
				mejor = Vector2i(x, y)
	return mejor


# ------------------------------------------------------------ pisos
## Todos los pisos, de abajo hacia arriba. El primero es el mapa mismo.
## En qué columna del mundo del juego empieza el piso n (los pisos van uno junto a otro).
static func x_de_planta(m, n: int) -> int:
	var x0 = 0
	var todas = plantas(m)
	for i in mini(n, todas.size()):
		x0 += columnas(todas[i]) + SEPARACION_PISOS
	return x0


static func plantas(m) -> Array:
	var todas = [m]
	todas.append_array(m.get("plantas", []))
	return todas


static func nombre_planta(n) -> String:
	return "Piso %d" % (n + 1)


## La llave de una casilla cuando importa el piso (n = 0 es el de abajo).
static func clave_en(x, y, n) -> String:
	return clave(x, y) if n == 0 else "%d:%s" % [n, clave(x, y)]


static func planta_nueva(w, h, textura) -> Dictionary:
	var filas = []
	for y in h:
		filas.append(".".repeat(w))
	return {"modo": "sala", "piso": textura, "filas": filas, "datos": {}}


## Agrega un piso hasta arriba, del tamaño del anterior. Regresa su número, o -1.
static func agregar_planta(m) -> int:
	var todas = plantas(m)
	if m["modo"] != "sala" or todas.size() >= PLANTAS_MAXIMAS:
		return -1
	var anterior = todas[todas.size() - 1]
	if not m.has("plantas"):
		m["plantas"] = []
	m["plantas"].append(planta_nueva(columnas(anterior), renglones(anterior), "piso_concreto"))
	return todas.size()


## Quita el piso de hasta arriba (el Piso 1 no se quita).
static func quitar_planta(m) -> bool:
	if m.get("plantas", []).is_empty():
		return false
	m["plantas"].pop_back()
	if m["plantas"].is_empty():
		m.erase("plantas")
	return true


static func contar_todo(m) -> Dictionary:
	var cuenta = {}
	for planta in plantas(m):
		var una = contar(planta)
		for c in una:
			cuenta[c] = cuenta.get(c, 0) + una[c]
	return cuenta


## Todas las gallinas de un mapa 2.5D: las de sus pisos y las de sus casetas.
static func contar_aves(m) -> int:
	if m.is_empty() or m["modo"] != "sala":
		return 0
	var suma = 0
	for planta in plantas(m):
		for y in renglones(planta):
			for x in columnas(planta):
				var c = letra(planta, x, y)
				if c in AVES:
					suma += 1
				elif c == "C":
					var adentro = opciones_de(planta, x, y)["dentro"]
					if not adentro.is_empty():
						suma += contar_aves(adentro)
	return suma


# ------------------------------------------------------------ lo que ocupa cada cosa
## Casetas y escaleras ocupan más que su casilla, pero solo sobre piso vacío.
## Regresa {casilla de la pieza: Rect2i de las casillas que llena} (un piso).
static func huellas(m) -> Dictionary:
	var todas = {}
	if m["modo"] != "sala":
		return todas
	var tomadas = {}
	# La casilla frente a cada puerta se respeta.
	var puertas = {}
	for y in renglones(m):
		for x in columnas(m):
			if letra(m, x, y) == "C":
				puertas[Vector2i(x, y + 1)] = true
	# Primero las escaleras, que son chicas.
	for y in renglones(m):
		for x in columnas(m):
			if not ESCALERAS.has(letra(m, x, y)):
				continue
			var largo = LARGO_ESCALERA
			while largo > 1 and not _cabe(m, Rect2i(x, y - largo + 1, 1, largo), Vector2i(x, y),
					tomadas, puertas):
				largo -= 1
			_apartar(Rect2i(x, y - largo + 1, 1, largo), Vector2i(x, y), todas, tomadas)
	for y in renglones(m):
		for x in columnas(m):
			if letra(m, x, y) == "C":
				_apartar(_huella_caseta(m, x, y, tomadas, puertas), Vector2i(x, y), todas, tomadas)
	return todas


## La caseta se achica (primero de fondo, luego de ancho) hasta que cabe.
static func _huella_caseta(m, x, y, tomadas, puertas) -> Rect2i:
	var o = opciones_de(m, x, y)
	for ancho in range(int(o["ancho"]), 0, -2):
		for fondo in range(int(o["profundidad"]), 0, -1):
			var r = Rect2i(x - (ancho >> 1), y - fondo + 1, ancho, fondo)
			if _cabe(m, r, Vector2i(x, y), tomadas, puertas):
				return r
	return Rect2i(x, y, 1, 1)


static func _cabe(m, r: Rect2i, propia: Vector2i, tomadas, puertas) -> bool:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c = Vector2i(x, y)
			if c == propia:
				continue
			if letra(m, x, y) != "." or tomadas.has(c) or puertas.has(c):
				return false
	return true


static func _apartar(r: Rect2i, ancla: Vector2i, todas, tomadas):
	todas[ancla] = r
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			tomadas[Vector2i(x, y)] = ancla


## {casilla llena: casilla de la pieza que la llena}.
static func ocupadas(m) -> Dictionary:
	var celdas = {}
	var todas = huellas(m)
	for ancla in todas:
		_apartar(todas[ancla], ancla, {}, celdas)
	return celdas


## ¿Se puede estar ahí sin contar puertas ni jaulas cerradas?
static func sin_estorbo(m, c: Vector2i, llenas) -> bool:
	return dentro(m, c.x, c.y) and not llenas.has(c) and not SOLIDOS.has(letra(m, c.x, c.y))


## La otra punta de una escalera: Vector3i(x, y, piso), o (-1, -1, -1).
static func pareja(m, n, x, y) -> Vector3i:
	var nada = Vector3i(-1, -1, -1)
	var todas = plantas(m)
	var c = letra(todas[n], x, y)
	if not ESCALERAS.has(c):
		return nada
	var otro = n + 1 if c == "U" else n - 1
	if otro < 0 or otro >= todas.size():
		return nada
	var busco = "B" if c == "U" else "U"
	var grupo = opciones_de(todas[n], x, y)["grupo"]
	var planta = todas[otro]
	for fy in renglones(planta):
		for fx in columnas(planta):
			if letra(planta, fx, fy) == busco and opciones_de(planta, fx, fy)["grupo"] == grupo:
				return Vector3i(fx, fy, otro)
	return nada


## La casilla libre donde apareces junto a una escalera de ese piso, o (-1, -1).
static func llegada(m, x, y) -> Vector2i:
	var r = huellas(m).get(Vector2i(x, y), Rect2i(x, y, 1, 1))
	var llenas = ocupadas(m)
	var orden = [Vector2i(x, y + 1)]
	for fila in range(r.end.y - 1, r.position.y - 1, -1):
		orden.append(Vector2i(x - 1, fila))
		orden.append(Vector2i(x + 1, fila))
	orden.append(Vector2i(x, r.position.y - 1))
	# De preferencia piso limpio; nunca encima de la salida.
	for limpio in [true, false]:
		for c in orden:
			if not sin_estorbo(m, c, llenas):
				continue
			var encima = letra(m, c.x, c.y)
			if CERRADURAS.has(encima) or encima == "S":
				continue
			if not limpio or encima == "." or encima == "*":
				return c
	return Vector2i(-1, -1)


# ------------------------------------------------------------ crear, leer y guardar
## Un interior en blanco. En 2.5D: cuarto chico con la entrada y la salida abajo.
## musica "" = sigue sonando la de afuera.
static func interior_nuevo(modo, jugador = "", musica = "") -> Dictionary:
	var m = nuevo(modo)
	if modo == "plataforma":
		redimensionar(m, 24, 10)
	else:
		var filas = []
		for y in 10:
			filas.append(".".repeat(14))
		m["filas"] = filas
		m["datos"] = {}
		poner(m, 6, 7, "P")
		poner(m, 6, 9, "S")
	m["nombre"] = "interior"
	m["jugador"] = jugador
	m["musica"] = musica
	return m


static func nuevo(modo) -> Dictionary:
	var plano = modo == "plataforma"
	var w = 40 if plano else 30
	var h = 10 if plano else 18
	var filas = []
	for y in h:
		filas.append(".".repeat(w))
	var m = {"version": 1, "nombre": "mi mapa 2d" if plano else "mi mapa", "modo": modo,
		"piso": "piso_tierra", "musica": "escape.ogg", "objetivo": "", "intro": "",
		"salida": 0, "salida_si": "", "salida_pista": "", "lugar": "", "region": "",
		"ordenes": false, "bordes": false, "pantalla_completa": false, "momento": "", "jugador": "", "fondo": "", "filas": filas,
		"datos": {}, "variables": [], "cutscenes": [], "codigo": "", "camaras": [], "bloques_3d": []}
	if plano:
		m["filas"][h - 1] = "#".repeat(w)
		poner(m, 1, h - 2, "P")
		poner(m, w - 3, h - 2, "M")
	else:
		poner(m, 2, h - 3, "P")
		poner(m, w - 3, 2, "S")
	return m


## Revisa lo leído de un archivo (sirve aunque lo hayas editado a mano).
static func normalizar(crudo, fondo = 0) -> Dictionary:
	if not (crudo is Dictionary):
		return {}
	var originales = crudo.get("filas", [])
	if not (originales is Array) or originales.is_empty():
		return {}
	var modo = "plataforma" if str(crudo.get("modo", "")) == "plataforma" else "sala"
	var m = nuevo(modo)
	for campo in ["nombre", "piso", "musica", "objetivo", "intro", "momento", "jugador", "fondo",
			"salida_si", "salida_pista", "lugar", "region"]:
		if crudo.has(campo):
			m[campo] = str(crudo[campo])
	m["salida"] = int(crudo.get("salida", 0))
	m["ordenes"] = bool(crudo.get("ordenes", false))
	m["bordes"] = bool(crudo.get("bordes", false))
	m["pantalla_completa"] = bool(crudo.get("pantalla_completa", false))
	if not PISOS.has(m["piso"]):
		m["piso"] = PISOS[0]
	if not JUGADORES.has(m["jugador"]):
		m["jugador"] = ""
	var validas = []
	for p in catalogo(modo):
		validas.append(p["c"])
	var limpias = []
	var mas_ancha = 0
	for original in originales:
		var limpia = ""
		for c in str(original):
			limpia += c if validas.has(c) else "."
		limpias.append(limpia)
		mas_ancha = maxi(mas_ancha, limpia.length())
	m["filas"] = limpias
	m["datos"] = {}
	redimensionar(m, mas_ancha, limpias.size())
	var guardados = crudo.get("datos", {})
	if guardados is Dictionary:
		for y in renglones(m):
			for x in columnas(m):
				var c = letra(m, x, y)
				if OPCIONES.has(c) and (modo == "sala" or c == "O"):
					m["datos"][clave(x, y)] = _limpiar_opciones(c, guardados.get(clave(x, y), {}), fondo)
	if crudo.has("respaldo_piezas") and crudo["respaldo_piezas"] is Dictionary:
		m["respaldo_piezas"] = crudo["respaldo_piezas"].duplicate(true)
	m["variables"] = normalizar_variables(crudo.get("variables", []))
	m["cutscenes"] = normalizar_cutscenes(crudo.get("cutscenes", []))
	m["codigo"] = str(crudo.get("codigo", ""))
	m["camaras"] = normalizar_camaras(crudo.get("camaras", []))
	m["bloques_3d"] = normalizar_bloques_3d(crudo.get("bloques_3d", []))
	var rooms_crudas = crudo.get("rooms", {})
	if rooms_crudas is Dictionary and not rooms_crudas.is_empty():
		var limpias_rooms = {}
		for rid in rooms_crudas:
			var id_str = str(rid).strip_edges()
			if id_str == "" or id_str == "principal":
				continue
			var r_norm = normalizar(rooms_crudas[rid], fondo)
			if not r_norm.is_empty():
				r_norm.erase("rooms")
				limpias_rooms[id_str] = r_norm
		if not limpias_rooms.is_empty():
			m["rooms"] = limpias_rooms
	var arriba = crudo.get("plantas", [])
	if modo == "sala" and arriba is Array and not arriba.is_empty():
		m["plantas"] = []
		for cruda in arriba.slice(0, PLANTAS_MAXIMAS - 1):
			m["plantas"].append(_normalizar_planta(cruda, m, fondo))
	return m


static func normalizar_variables(crudo) -> Array:
	var lista = []
	var vistas = {}
	if not (crudo is Array):
		return lista
	for item in crudo:
		if not (item is Dictionary):
			continue
		var nombre = limpiar_nombre_variable(str(item.get("nombre", "")))
		if nombre == "" or Guion.es_reservada(nombre) or vistas.has(nombre):
			continue
		vistas[nombre] = true
		var tipo = str(item.get("tipo", "bool"))
		if not ["bool", "int", "string"].has(tipo):
			tipo = "bool"
		var alcance = str(item.get("alcance", "room"))
		if not ["room", "mapa"].has(alcance):
			alcance = "room"
		var valor_crudo = item.get("valor", false)
		var valor
		if tipo == "bool":
			valor = bool(valor_crudo)
		elif tipo == "int":
			valor = int(valor_crudo)
		else:
			valor = str(valor_crudo)
		lista.append({"nombre": nombre, "tipo": tipo, "valor": valor, "alcance": alcance})
	return lista


static func limpiar_nombre_variable(texto: String) -> String:
	var limpio = ""
	for c in texto.strip_edges().to_lower():
		if Guion.LETRAS_DE_NOMBRE.find(c) >= 0:
			limpio += c
		elif c == " " and limpio != "" and not limpio.ends_with("_"):
			limpio += "_"
	return limpio.trim_suffix("_")


## Lista de rooms del mapa: [{"id", "nombre", "modo", "datos"}].
static func lista_rooms(raiz: Dictionary) -> Array:
	var lista = [{"id": "principal", "nombre": str(raiz.get("nombre", "Principal")),
		"modo": str(raiz.get("modo", "sala")), "datos": raiz}]
	var extra = raiz.get("rooms", {})
	if extra is Dictionary:
		var ids = extra.keys()
		ids.sort()
		for rid in ids:
			var r = extra[rid]
			if r is Dictionary:
				lista.append({"id": str(rid), "nombre": str(r.get("nombre", rid)),
					"modo": str(r.get("modo", "sala")), "datos": r})
	return lista


static func obtener_room(raiz: Dictionary, id: String) -> Dictionary:
	if id == "" or id == "principal":
		return raiz
	return raiz.get("rooms", {}).get(id, {})


static func agregar_room(raiz: Dictionary, modo_room = "sala", nombre = "") -> String:
	if not raiz.has("rooms") or not (raiz["rooms"] is Dictionary):
		raiz["rooms"] = {}
	var n = 2
	while raiz["rooms"].has("room_%d" % n):
		n += 1
	var rid = "room_%d" % n
	var nueva = nuevo(modo_room)
	nueva["nombre"] = nombre if nombre != "" else "Room %d" % n
	nueva["musica"] = ""
	raiz["rooms"][rid] = nueva
	return rid


static func quitar_room(raiz: Dictionary, id: String) -> bool:
	if id == "" or id == "principal" or not raiz.has("rooms"):
		return false
	if not raiz["rooms"].has(id):
		return false
	raiz["rooms"].erase(id)
	if raiz["rooms"].is_empty():
		raiz.erase("rooms")
	return true


## Cambia una room entre modo 2.5D ("sala") y 2D ("plataforma") conservando los
## datos de la room y traduciendo piezas equivalentes sin perder piezas propias de la otra vista.
static func convertir_modo_room(room: Dictionary, nuevo_modo: String):
	var viejo_modo = str(room.get("modo", "sala"))
	if viejo_modo == nuevo_modo or not ["sala", "plataforma"].has(nuevo_modo):
		return
	var respaldo = room.get("respaldo_piezas", {})
	if not (respaldo is Dictionary):
		respaldo = {}
	respaldo[viejo_modo] = {"filas": room["filas"].duplicate(), "datos": room["datos"].duplicate(true)}
	var a_2d = {"S": "M", "H": "H", "M": "W", "T": "A", "h": "G", "v": "G", "q": "G",
		"k": "o", "r": "o", "U": "E", "B": "E", "P": "P", "#": "#", "O": "O", ".": "."}
	var a_25d = {"M": "S", "W": "M", "A": "T", "H": "H", "G": "h", "o": "k",
		"E": "U", "P": "P", "#": "#", "O": "O", ".": ".", "R": "#", "T": "#", "D": "#",
		"1": "#", "2": "#", "3": "#"}
	var mapa_conv = a_2d if nuevo_modo == "plataforma" else a_25d
	var nuevas_filas = []
	var nuevos_datos = {}
	var h = renglones(room)
	var w = columnas(room)
	var previo = respaldo.get(nuevo_modo, {})
	var previo_filas = previo.get("filas", [])
	var previo_datos = previo.get("datos", {})
	for y in h:
		var fila = ""
		for x in w:
			var orig = letra(room, x, y)
			var dest = mapa_conv.get(orig, "")
			if dest == "" and previo_filas is Array and y < previo_filas.size() and x < previo_filas[y].length():
				var cand = previo_filas[y][x]
				if (nuevo_modo == "sala" and cand != ".") or (nuevo_modo == "plataforma" and cand != "."):
					dest = cand
			if dest == "":
				dest = "."
			fila += dest
			var k = clave(x, y)
			if dest == "O" and room["datos"].has(k):
				nuevos_datos[k] = room["datos"][k].duplicate(true)
			elif OPCIONES.has(dest) and nuevo_modo == "sala":
				if room["datos"].has(k):
					nuevos_datos[k] = _limpiar_opciones(dest, room["datos"][k], 0)
				elif previo_datos is Dictionary and previo_datos.has(k):
					nuevos_datos[k] = _limpiar_opciones(dest, previo_datos[k], 0)
				else:
					nuevos_datos[k] = OPCIONES[dest].duplicate(true)
		nuevas_filas.append(fila)
	room["modo"] = nuevo_modo
	room["filas"] = nuevas_filas
	room["datos"] = nuevos_datos
	room["respaldo_piezas"] = respaldo


## Un piso de arriba: igual que un mapa, pero sin inicio ni datos generales.
static func _normalizar_planta(cruda, base, fondo) -> Dictionary:
	var copia = {"filas": [".".repeat(columnas(base))]}
	if cruda is Dictionary and cruda.get("filas") is Array and not cruda["filas"].is_empty():
		copia = cruda.duplicate()
		copia.erase("plantas")
	copia["modo"] = "sala"
	var limpia = normalizar(copia, fondo)
	var textura = str(copia.get("piso", "piso_concreto"))
	if not PISOS.has(textura):
		textura = "piso_concreto"
	var filas = []
	for fila in limpia["filas"]:
		filas.append(fila.replace("P", "."))
	return {"modo": "sala", "piso": textura, "filas": filas, "datos": limpia["datos"]}


static func _limpiar_opciones(c, leidas, fondo) -> Dictionary:
	if c == "c":
		return _limpiar_compu(leidas)
	var limpias = OPCIONES[c].duplicate(true)
	if not (leidas is Dictionary):
		return limpias
	for campo in limpias.keys():
		if not leidas.has(campo):
			continue
		if campo in ["vision", "ancho", "alto", "profundidad", "altura", "inicio_y", "destino_planta", "spawn_x", "spawn_y"]:
			limpias[campo] = int(leidas[campo])
		elif campo == "dentro":
			if fondo < FONDO_MAXIMO:
				limpias[campo] = normalizar(leidas[campo], fondo + 1)
		else:
			limpias[campo] = str(leidas[campo])
	if c == "O":
		if not _valores(ACTIVACIONES_PORTAL).has(limpias.get("activacion", "on_touch")):
			limpias["activacion"] = "on_touch"
		limpias["destino_planta"] = maxi(0, limpias.get("destino_planta", 0))
		limpias["spawn_x"] = maxi(-1, limpias.get("spawn_x", -1))
		limpias["spawn_y"] = maxi(-1, limpias.get("spawn_y", -1))
		return limpias
	if limpias.has("grupo") and not GRUPOS.has(limpias["grupo"]):
		limpias["grupo"] = "A"
	if limpias.has("figura") and not FIGURAS.has(limpias["figura"]):
		limpias["figura"] = "empleado"
	if limpias.has("altura"):
		limpias["altura"] = clampi(limpias["altura"], ALTURA_BLOQUE[0], ALTURA_BLOQUE[1])
	if limpias.has("inicio_y"):
		limpias["inicio_y"] = clampi(limpias["inicio_y"], INICIO_BLOQUE[0], INICIO_BLOQUE[1])
	if limpias.has("patron"):
		var limpio_p = ""
		for ch in str(limpias["patron"]).strip_edges():
			if ch == "0" or ch == "1":
				limpio_p += ch
		limpias["patron"] = limpio_p.substr(0, 12)
	if limpias.has("vision"):
		limpias["vision"] = clampi(limpias["vision"], 1, VISION_MAXIMA)
	if limpias.has("ancho"):
		limpias["ancho"] = clampi(limpias["ancho"], CASETA_ANCHO[0], CASETA_ANCHO[1]) | 1
		limpias["alto"] = clampi(limpias["alto"], CASETA_ALTO[0], CASETA_ALTO[1])
		limpias["profundidad"] = clampi(limpias["profundidad"], CASETA_FONDO[0], CASETA_FONDO[1])
	for par in [["entrada", ENTRADAS], ["despues", DESPUES], ["actitud", ACTITUDES],
			["oido", OIDOS], ["mira", MIRADAS]]:
		if limpias.has(par[0]) and not _valores(par[1]).has(limpias[par[0]]):
			limpias[par[0]] = par[1][0][0]
	return limpias


## Las opciones de una computadora. Su mapa 2D propio se revisa como cualquier mapa.
static func _limpiar_compu(leidas) -> Dictionary:
	var o = Compu.normalizar(leidas if leidas is Dictionary else {})
	if not GRUPOS.has(o["grupo"]):
		o["grupo"] = "A"
	if not JUGADORES.has(o["personaje"]):
		o["personaje"] = ""
	# Solo mapas 2D: no traen nada anidado adentro.
	if not o["dentro"].is_empty():
		var es_plano = str(o["dentro"].get("modo", "")) == "plataforma"
		o["dentro"] = normalizar(o["dentro"]) if es_plano else {}
	return o


static func _valores(lista) -> Array:
	var valores = []
	for par in lista:
		valores.append(par[0])
	return valores


static func leer(ruta) -> Dictionary:
	if not FileAccess.file_exists(ruta):
		return {}
	return normalizar(JSON.parse_string(FileAccess.get_file_as_string(ruta)))


static func escribir(m, ruta) -> bool:
	DirAccess.make_dir_recursive_absolute(ruta.get_base_dir())
	var archivo = FileAccess.open(ruta, FileAccess.WRITE)
	if archivo == null:
		return false
	archivo.store_string(JSON.stringify(m, "\t", false) + "\n")
	archivo.close()
	return true


## Corriendo desde Godot los mapas quedan dentro del proyecto (y salen al exportar).
static func carpeta_de_guardado() -> String:
	return CARPETA_PROYECTO if OS.has_feature("editor") else CARPETA_USUARIO


static func nombre_archivo(nombre) -> String:
	var sin_acentos = {"á": "a", "é": "e", "í": "i", "ó": "o", "ú": "u", "ü": "u", "ñ": "n"}
	var resultado = ""
	for original in nombre.to_lower().strip_edges():
		var c = sin_acentos.get(original, original)
		if c in "abcdefghijklmnopqrstuvwxyz0123456789_-":
			resultado += c
		elif c == " ":
			resultado += "_"
	return resultado if resultado != "" else "mapa"


## Una ruta que todavía no exista, para no pisar otro mapa.
static func ruta_libre(nombre) -> String:
	var base = "%s/%s" % [carpeta_de_guardado(), nombre_archivo(nombre)]
	var ruta = base + ".json"
	var numero = 2
	while FileAccess.file_exists(ruta):
		ruta = "%s_%d.json" % [base, numero]
		numero += 1
	return ruta


## El orden de la lista de Mapas: un nombre de archivo por renglón.
const ARCHIVO_ORDEN = "orden.txt"


static func _ruta_orden() -> String:
	return "%s/%s" % [carpeta_de_guardado(), ARCHIVO_ORDEN]


static func leer_orden() -> Array:
	var nombres = []
	if FileAccess.file_exists(_ruta_orden()):
		for linea in FileAccess.get_file_as_string(_ruta_orden()).split("\n"):
			var nombre = linea.strip_edges()
			if nombre != "" and not nombres.has(nombre):
				nombres.append(nombre)
	return nombres


## rutas: todos los mapas, en el orden que se quiere. Solo se guardan los nombres de archivo.
static func guardar_orden(rutas: Array) -> bool:
	DirAccess.make_dir_recursive_absolute(_ruta_orden().get_base_dir())
	var archivo = FileAccess.open(_ruta_orden(), FileAccess.WRITE)
	if archivo == null:
		return false
	for ruta in rutas:
		archivo.store_line(str(ruta).get_file())
	archivo.close()
	return true


## Los mapas en el orden guardado; los que no estén ahí (nuevos) van al final.
static func ordenar(lista: Array) -> Array:
	var orden = leer_orden()
	if orden.is_empty():
		return lista
	var resultado = []
	var usadas = []
	for nombre in orden:
		for i in lista.size():
			if not usadas.has(i) and lista[i]["ruta"].get_file() == nombre:
				resultado.append(lista[i])
				usadas.append(i)
	for i in lista.size():
		if not usadas.has(i):
			resultado.append(lista[i])
	return resultado


## Borra el archivo de un mapa. false si no se pudo (por ejemplo, en un juego exportado).
static func eliminar(ruta: String) -> bool:
	if not FileAccess.file_exists(ruta):
		return false
	return DirAccess.remove_absolute(ruta) == OK


## Todos los mapas: [{"ruta", "mapa"}], en el orden de la lista de Mapas.
static func listar() -> Array:
	var lista = _listar_por_nombre()
	return ordenar(lista)


static func _listar_por_nombre() -> Array:
	var lista = []
	for carpeta in [CARPETA_PROYECTO, CARPETA_USUARIO]:
		if not DirAccess.dir_exists_absolute(carpeta):
			continue
		var archivos = Array(DirAccess.get_files_at(carpeta))
		archivos.sort()
		for archivo in archivos:
			if not archivo.ends_with(".json"):
				continue
			var ruta = "%s/%s" % [carpeta, archivo]
			var m = leer(ruta)
			if not m.is_empty():
				lista.append({"ruta": ruta, "mapa": m})
	return lista


## Mapas que van en la historia justo después de esa pantalla (solo los que se pueden pasar).
static func de_momento(pantalla) -> Array:
	var rutas = []
	for entrada in listar():
		if entrada["mapa"]["momento"] == pantalla and revisar(entrada["mapa"])["errores"].is_empty():
			rutas.append(entrada["ruta"])
	return rutas


## Rolas disponibles, como ruta dentro de assets/music.
static func musicas() -> Array:
	var lista = []
	for sub in ["", "propias/"]:
		var carpeta = "%s/%s" % [CARPETA_MUSICA, sub]
		if not DirAccess.dir_exists_absolute(carpeta):
			continue
		for archivo in ResourceLoader.list_directory(carpeta):
			if archivo.get_extension().to_lower() in ["ogg", "mp3", "wav"]:
				lista.append(sub + archivo)
	return lista


## Fondos de los mapas 2D: cada PNG de assets/plataforma/fondos. "" = la rejilla.
static func fondos() -> Array:
	var lista = []
	if DirAccess.dir_exists_absolute(CARPETA_FONDOS):
		for archivo in ResourceLoader.list_directory(CARPETA_FONDOS):
			if archivo.get_extension().to_lower() == "png":
				lista.append(archivo.get_basename())
	lista.sort()
	return lista


static func nombre_fondo(fondo: String) -> String:
	if fondo == "":
		return "Rejilla (el de siempre)"
	return NOMBRES_FONDO.get(fondo, fondo.capitalize())


static func ruta_fondo(fondo: String) -> String:
	return "%s/%s.png" % [CARPETA_FONDOS, fondo]


# ------------------------------------------------------------ revisión
## "errores": no se puede terminar (no entra a la historia). "avisos": cosas raras.
static func revisar(m, es_interior = false, raiz = {}) -> Dictionary:
	var errores = []
	var avisos = []
	var cuenta = contar_todo(m)
	var es_subroom = not raiz.is_empty() and m != raiz
	if not es_subroom and contar(m).get("P", 0) != 1:
		errores.append("Tiene que haber un inicio (y solo uno)%s." % (
			" en el Piso 1" if plantas(m).size() > 1 else ""))
	elif es_subroom and contar(m).get("P", 0) > 1:
		errores.append("Solo puede haber un inicio (P) en el Piso 1 de esta room.")
	_revisar_guion(m["intro"], "", "Al empezar. ", avisos)
	if not es_interior:
		_revisar_lugar(m, avisos)
	# Las marcas valen en todo el mapa, así que se revisan desde afuera.
	if not es_interior:
		_revisar_marcas(m, avisos)
	var mapa_base = raiz if not raiz.is_empty() else m
	var tiene_multiroom = not mapa_base.get("rooms", {}).is_empty()
	var hay_portal = cuenta.get("O", 0) > 0
	_revisar_portales(m, mapa_base, errores, avisos)
	if m["modo"] == "plataforma":
		if cuenta.get("M", 0) == 0 and not (tiene_multiroom and hay_portal):
			errores.append("Falta la meta.")
		return {"errores": errores, "avisos": avisos}
	if cuenta.get("S", 0) == 0 and not (tiene_multiroom and hay_portal):
		errores.append("Falta una salida.")
	if not es_interior:
		_revisar_salida_si(m, errores, avisos)
	_revisar_piezas(m, cuenta, avisos)
	_revisar_compus(m, errores, avisos)
	_revisar_escaleras(m, avisos)
	_revisar_casetas(m, errores, avisos)
	# En un interior o sub-room con portal la salida puede estar en otra room.
	if errores.is_empty() and not es_interior and not (tiene_multiroom and hay_portal and cuenta.get("S", 0) == 0):
		_revisar_camino(m, errores)
	return {"errores": errores, "avisos": avisos}



static func bloque_es_custom(op: Dictionary) -> bool:
	return int(op.get("altura", 1)) != 1 or int(op.get("inicio_y", 0)) != 0 or str(op.get("patron", "")).strip_edges() != ""

static func portales_de_room(m: Dictionary) -> Array:
	var lista = []
	if m.is_empty():
		return lista
	var todas = plantas(m)
	for n in todas.size():
		var planta = todas[n]
		for y in renglones(planta):
			for x in columnas(planta):
				if letra(planta, x, y) != "O":
					continue
				var o = opciones_de(planta, x, y)
				lista.append({
					"clave": "%d:%d,%d" % [n, x, y],
					"planta": n,
					"x": x,
					"y": y,
					"nombre": str(o.get("nombre", "")).strip_edges(),
				})
	return lista


static func resolver_portal_destino(dest_room: Dictionary, ref_portal: String) -> Dictionary:
	var ref = ref_portal.strip_edges()
	if ref == "" or dest_room.is_empty():
		return {}
	var lista = portales_de_room(dest_room)
	for p in lista:
		if p["clave"] == ref:
			return p
	for p in lista:
		if p["nombre"] != "" and p["nombre"] == ref:
			return p
	return {}


static func _revisar_portales(m, raiz: Dictionary, errores: Array, avisos: Array):
	var todas = plantas(m)
	for n in todas.size():
		var planta = todas[n]
		for y in renglones(planta):
			for x in columnas(planta):
				if letra(planta, x, y) != "O":
					continue
				var o = opciones_de(planta, x, y)
				var donde = "Portal %s: " % _donde(m, n, x, y)
				var dest_id = str(o.get("destino_room", ""))
				var dest_room = m if dest_id == "" else obtener_room(raiz, dest_id)
				if dest_room.is_empty():
					errores.append(donde + "la room destino «%s» no existe." % dest_id)
					continue
				var ref_portal = str(o.get("destino_portal", "")).strip_edges()
				if ref_portal != "":
					if resolver_portal_destino(dest_room, ref_portal).is_empty():
						avisos.append(donde + "el portal destino «%s» ya no existe en la room destino." % ref_portal)
				else:
					var dest_plantas = plantas(dest_room)
					var dp = clampi(int(o.get("destino_planta", 0)), 0, dest_plantas.size() - 1)
					var dp_datos = dest_plantas[dp]
					var sx = int(o.get("spawn_x", -1))
					var sy = int(o.get("spawn_y", -1))
					if sx >= 0 and (sx >= columnas(dp_datos) or sy < 0 or sy >= renglones(dp_datos)):
						avisos.append(donde + "el punto de aparición (%d, %d) está fuera de la room destino." % [sx + 1, sy + 1])
					elif sx < 0 and sy < 0 and buscar(dp_datos, "P").x < 0:
						avisos.append(donde + "la room destino no tiene inicio (P) ni spawn fijo.")
				var cond = str(o.get("condicion", "")).strip_edges()
				if cond != "":
					var c = Guion.condicion(cond)
					for falla in c["errores"]:
						errores.append(donde + "condición inválida: " + falla)


static func _revisar_guion(texto: String, quien: String, donde: String, avisos: Array):
	var guion = Guion.leer(texto, quien)
	for falla in guion["errores"] + guion["avisos"]:
		avisos.append(donde + falla)


## El lugar va como estado.ciudad.lugar (por ejemplo nayarit.tepic.cuarto).
static func _revisar_lugar(m, avisos: Array):
	var lugar = m.get("lugar", "").strip_edges()
	if lugar != "" and lugar.split(".").size() != 3:
		avisos.append("El lugar va como estado.ciudad.lugar (con dos puntos), por ejemplo nayarit.tepic.cuarto.")


## Lo que la salida pide además de las gallinas (variables de los diálogos).
static func _revisar_salida_si(m, errores: Array, avisos: Array):
	var texto = m.get("salida_si", "").strip_edges()
	if texto == "":
		return
	var pide = Guion.condicion(texto)
	for falla in pide["errores"]:
		errores.append("«La salida también pide» no se entiende: " + falla)
	for aviso in pide["avisos"]:
		avisos.append("«La salida también pide»: " + aviso)
	var ponen = {}
	var usan = {}
	_juntar_marcas(m, ponen, usan)
	for nombre in pide["usan"]:
		if not ponen.has(nombre):
			avisos.append("La salida pide «%s», pero ningún diálogo la pone: no se podría salir." % nombre)
	if not m["ordenes"] and (pide["claves"].has("obediencia") or pide["claves"].has("desobediencia")):
		avisos.append("La salida pide OBEDIENCIA o DESOBEDIENCIA, pero el mapa no tiene «Órdenes (obedecer o no)»: valen 0 siempre.")
	var gallinas = contar_aves(m)
	var pisos = plantas(m).size()
	for uso in pide["usos"]:
		var pide_n = uso["n"]
		var op = uso["op"]
		if uso["clave"] == "gallinas" and ((op == ">=" or op == "==") and pide_n > gallinas or op == ">" and pide_n >= gallinas):
			avisos.append("La salida pide %s gallinas contigo, pero en el mapa solo hay %d: no se podría salir." % [
				"más de %d" % pide_n if op == ">" else str(pide_n), gallinas])
		elif uso["clave"] == "piso" and ((op == ">=" or op == "==") and pide_n > pisos or op == ">" and pide_n >= pisos):
			avisos.append("La salida pide estar en el piso %d, pero el mapa solo tiene %d: no se podría salir." % [
				pide_n + 1 if op == ">" else pide_n, pisos])


static func _revisar_marcas(m, avisos: Array):
	var ponen = {}
	var usan = {}
	var claves = {}
	_juntar_marcas(m, ponen, usan, claves)
	for marca in usan:
		if not ponen.has(marca):
			avisos.append("Un guion pregunta por «%s», pero ninguno la pone con «+ %s»." % [marca, marca])
	if not m["ordenes"] and (claves.has("obediencia") or claves.has("desobediencia")):
		avisos.append("Un guion usa OBEDIENCIA o DESOBEDIENCIA, pero el mapa no tiene «Órdenes (obedecer o no)»: valen 0 siempre.")


## Las marcas de todos los guiones del mapa, con sus pisos, casetas, variables y rooms.
static func _juntar_marcas(m, ponen: Dictionary, usan: Dictionary, claves = {}):
	var textos = [m.get("intro", "")]
	for item in m.get("variables", []):
		if item is Dictionary:
			var n = str(item.get("nombre", "")).strip_edges().to_lower()
			if n != "":
				ponen[n] = true
	if m.get("rooms") is Dictionary:
		for rid in m["rooms"]:
			if m["rooms"][rid] is Dictionary:
				_juntar_marcas(m["rooms"][rid], ponen, usan, claves)
	if m["modo"] == "sala":
		for planta in plantas(m):
			for y in renglones(planta):
				for x in columnas(planta):
					var c = letra(planta, x, y)
					if not OPCIONES.has(c):
						continue
					var o = opciones_de(planta, x, y)
					if o.has("texto"):
						textos.append(o["texto"])
					if c == "C" and not o["dentro"].is_empty():
						_juntar_marcas(o["dentro"], ponen, usan, claves)
	for texto in textos:
		var guion = Guion.leer(texto, "x")
		for marca in guion["ponen"]:
			ponen[marca] = true
		for marca in guion["usan"]:
			usan[marca] = true
		for palabra in guion["claves"]:
			claves[palabra] = true


## "(x, y)", y de qué piso si hay más de uno.
static func _donde(m, n, x, y) -> String:
	var lugar = "(%d, %d)" % [x + 1, y + 1]
	if plantas(m).size() > 1:
		lugar += " del %s" % nombre_planta(n)
	return lugar


static func _revisar_casetas(m, errores, avisos):
	var todas = plantas(m)
	for n in todas.size():
		var planta = todas[n]
		var tamanos = huellas(planta)
		var llenas = ocupadas(planta)
		for y in renglones(planta):
			for x in columnas(planta):
				if letra(planta, x, y) != "C":
					continue
				var o = opciones_de(planta, x, y)
				var donde = "Caseta %s: " % _donde(m, n, x, y)
				var r = tamanos[Vector2i(x, y)]
				if r.size.x < o["ancho"] or r.size.y < o["profundidad"]:
					avisos.append(donde + "no cabe de %d x %d y queda de %d x %d." % [
						o["ancho"], o["profundidad"], r.size.x, r.size.y])
				if o["dentro"].is_empty():
					continue
				if not sin_estorbo(planta, Vector2i(x, y + 1), llenas):
					avisos.append(donde + "la puerta (la casilla de abajo) está tapada.")
				var revision = revisar(o["dentro"], true)
				for texto in revision["errores"]:
					errores.append(donde + texto)
				for texto in revision["avisos"]:
					avisos.append(donde + texto)


static func _revisar_compus(m, errores, avisos):
	var todas = plantas(m)
	for n in todas.size():
		var planta = todas[n]
		for y in renglones(planta):
			for x in columnas(planta):
				if letra(planta, x, y) != "c":
					continue
				var o = opciones_de(planta, x, y)
				var donde = "Computadora %s: " % _donde(m, n, x, y)
				var revision = Compu.revisar(o)
				if o["tipo"] == "plataforma" and not o["dentro"].is_empty():
					var suya = revisar(o["dentro"], true)
					revision["errores"].append_array(suya["errores"])
					revision["avisos"].append_array(suya["avisos"])
				for texto in revision["errores"]:
					errores.append(donde + texto)
				for texto in revision["avisos"]:
					avisos.append(donde + texto)


static func _revisar_escaleras(m, avisos):
	var todas = plantas(m)
	var con_llegada = {0: true}
	var vistas = {}
	for n in todas.size():
		var planta = todas[n]
		for y in renglones(planta):
			for x in columnas(planta):
				var c = letra(planta, x, y)
				if not ESCALERAS.has(c):
					continue
				var grupo = opciones_de(planta, x, y)["grupo"]
				var donde = "Escalera %s: " % _donde(m, n, x, y)
				var marca = "%d%s%s" % [n, c, grupo]
				if vistas.has(marca):
					avisos.append(donde + "ya hay otra igual del grupo %s; ponle otro grupo." % grupo)
				vistas[marca] = true
				var otra = pareja(m, n, x, y)
				if otra.x >= 0:
					con_llegada[otra.z] = true
				elif c == "U" and n == todas.size() - 1:
					avisos.append(donde + "sube, pero no hay piso de arriba.")
				elif c == "B" and n == 0:
					avisos.append(donde + "baja, pero no hay piso de abajo.")
				else:
					avisos.append(donde + "le falta su par: una que %s del grupo %s en el %s." % [
						"baje" if c == "U" else "suba", grupo,
						nombre_planta(n + 1 if c == "U" else n - 1)])
				if llegada(planta, x, y).x < 0:
					avisos.append(donde + "no tiene una casilla libre al lado.")
	for n in todas.size():
		if not con_llegada.has(n):
			avisos.append("%s: ninguna escalera llega a ese piso." % nombre_planta(n))


## Llaves y huevos que se pueden sacar de ahí (contando casetas).
static func _regalos(m) -> Dictionary:
	var suma = {"llaves": 0, "huevos": 0}
	if m["modo"] != "sala":
		return suma
	for planta in plantas(m):
		for y in renglones(planta):
			for x in columnas(planta):
				var c = letra(planta, x, y)
				if c == "k":
					suma["llaves"] += 1
				elif c == "r":
					suma["huevos"] += 1
				elif c == "L" or c == "Q":
					suma["llaves"] -= 1
				elif c == "x":
					suma["huevos"] -= 1
				elif c == "n" or c == "C":
					var o = opciones_de(planta, x, y)
					if c == "n" and o["despues"] == "llave":
						suma["llaves"] += 1
					elif c == "n" and o["despues"] == "huevo":
						suma["huevos"] += 1
					elif c == "C" and not o["dentro"].is_empty():
						var mas = _regalos(o["dentro"])
						suma["llaves"] += maxi(0, mas["llaves"])
						suma["huevos"] += maxi(0, mas["huevos"])
	return suma


## Lo que hay para liberar adentro de una caseta (y de las de más adentro).
## Optimista: las enjauladas cuentan como si se pudieran abrir.
static func _aves_adentro(m) -> Dictionary:
	var suma = {"sanas": 0, "caidas": 0, "huevos": 0}
	if m["modo"] != "sala":
		return suma
	for planta in plantas(m):
		for y in renglones(planta):
			for x in columnas(planta):
				var c = letra(planta, x, y)
				if c in ["g", "Q", "K"]:
					suma["sanas"] += 1
				elif c == "x":
					suma["caidas"] += 1
				elif c == "r":
					suma["huevos"] += 1
				elif c == "n" or c == "C":
					var o = opciones_de(planta, x, y)
					if c == "n" and o["despues"] == "huevo":
						suma["huevos"] += 1
					elif c == "C" and not o["dentro"].is_empty():
						var mas = _aves_adentro(o["dentro"])
						for que in mas:
							suma[que] += mas[que]
	return suma


static func _revisar_piezas(m, cuenta, avisos):
	var saldo = _regalos(m)
	if saldo["llaves"] < 0:
		avisos.append("Faltan %d llaves para tantas cerraduras." % -saldo["llaves"])
	if saldo["huevos"] < 0:
		avisos.append("Hay más gallinas caídas que huevos.")
	var compus = {}
	var puertas = {}
	var sin_texto = 0
	var perdidos = 0
	var todas = plantas(m)
	for n in todas.size():
		var planta = todas[n]
		for y in renglones(planta):
			for x in columnas(planta):
				var c = letra(planta, x, y)
				if not OPCIONES.has(c):
					continue
				var o = opciones_de(planta, x, y)
				if o.has("texto"):
					_revisar_guion(o["texto"], "x", "Texto de %s. " % _donde(m, n, x, y), avisos)
				if c == "c":
					compus[o["grupo"]] = true
					if (o["tipo"] == "plataforma" and o["dentro"].is_empty() and o["mapa"] != ""
							and not FileAccess.file_exists(o["mapa"])):
						perdidos += 1
				elif c == "D" or c == "K":
					puertas[o["grupo"]] = true
				elif c == "n" and o["despues"] == "grupo":
					compus[o["grupo"]] = true
				elif (c == "n" and o["despues"] == "nada") or c == "!":
					if o["texto"].strip_edges() == "":
						sin_texto += 1
	for grupo in puertas:
		if not compus.has(grupo):
			avisos.append("Hay puertas del grupo %s sin computadora %s." % [grupo, grupo])
	for grupo in compus:
		if not puertas.has(grupo):
			avisos.append("El grupo %s no abre nada." % grupo)
	if sin_texto > 0:
		avisos.append("%d personajes o notas sin texto." % sin_texto)
	if perdidos > 0:
		avisos.append("Una computadora pide un mapa 2D que ya no existe (usará uno al azar).")
	var inicio = buscar(m, "P")
	for y in renglones(m):
		for x in columnas(m):
			if GUARDIAS.has(letra(m, x, y)) and maxi(absi(x - inicio.x), absi(y - inicio.y)) <= 2:
				avisos.append("Un guardia empieza pegado al inicio.")
				return


## ¿Se puede llegar a la salida y juntar las gallinas que pide? (revisión aproximada)
static func _revisar_camino(m, errores):
	var llega = alcance(m)
	var hay_salida = false
	var gallinas = 0
	var caidas = 0
	var huevos = 0
	var total = contar_aves(m)
	var grande = false
	var todas = plantas(m)
	for n in todas.size():
		var planta = todas[n]
		for r in huellas(planta).values():
			if r.size.x * r.size.y > 1:
				grande = true
		for y in renglones(planta):
			for x in columnas(planta):
				var c = letra(planta, x, y)
				var k = clave_en(x, y, n)
				if c == "C":
					var o = opciones_de(planta, x, y)
					if llega["vistas"].has(k) and not o["dentro"].is_empty():
						# Las de adentro pueden salir contigo, así que cuentan.
						var suyas = _aves_adentro(o["dentro"])
						gallinas += suyas["sanas"]
						caidas += suyas["caidas"]
						huevos += suyas["huevos"]
					continue
				if not llega["vistas"].has(k):
					continue
				if c == "S":
					hay_salida = true
				elif c == "g":
					gallinas += 1
				elif c == "x":
					caidas += 1
				elif c == "r" or (c == "n" and opciones_de(planta, x, y)["despues"] == "huevo"):
					huevos += 1
				elif (c == "Q" or c == "K") and llega["abiertas"].has(k):
					gallinas += 1
	var pista = " Las casetas y escaleras ocupan varias casillas: revisa que no tapen el paso." if grande else ""
	if not hay_salida:
		errores.append("No hay camino hasta la salida." + pista)
	var pedidas = total if m["salida"] < 0 else mini(m["salida"], total)
	var posibles = gallinas + mini(caidas, huevos)
	if posibles < pedidas:
		errores.append("La salida pide %d gallinas y solo se pueden liberar %d.%s" % [pedidas, posibles, pista])


## Recorre el mapa desde el inicio, juntando llaves, abriendo lo que se pueda y
## usando las escaleras.
static func alcance(m) -> Dictionary:
	var todas = plantas(m)
	var llenas = []
	for planta in todas:
		llenas.append(ocupadas(planta))
	var inicio = buscar(m, "P")
	var vistas = {clave_en(inicio.x, inicio.y, 0): true}
	var abiertas = {}
	var pendientes = [Vector3i(inicio.x, inicio.y, 0)]
	var cerradas = []
	var llaves = 0
	var grupos = {}
	while true:
		while not pendientes.is_empty():
			var aqui = pendientes.pop_back()
			var n = aqui.z
			var planta = todas[n]
			var p = Vector2i(aqui.x, aqui.y)
			var c = letra(planta, p.x, p.y)
			if c == "k":
				llaves += 1
			elif c == "c":
				grupos[opciones_de(planta, p.x, p.y)["grupo"]] = true
			elif c == "n":
				var o = opciones_de(planta, p.x, p.y)
				if o["despues"] == "llave":
					llaves += 1
				elif o["despues"] == "grupo":
					grupos[o["grupo"]] = true
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q = p + d
				if not dentro(planta, q.x, q.y):
					continue
				if llenas[n].has(q) or SOLIDOS.has(letra(planta, q.x, q.y)):
					var pieza_de = llenas[n].get(q, q)
					var k = clave_en(pieza_de.x, pieza_de.y, n)
					if vistas.has(k):
						continue
					var cosa = letra(planta, pieza_de.x, pieza_de.y)
					if cosa == "C":
						# Se entra por la puerta; si está tapada, vale cualquier lado.
						var frente = pieza_de + Vector2i(0, 1)
						if p != frente and sin_estorbo(planta, frente, llenas[n]):
							continue
						vistas[k] = true
						var o = opciones_de(planta, pieza_de.x, pieza_de.y)
						if not o["dentro"].is_empty():
							llaves += maxi(0, _regalos(o["dentro"])["llaves"])
					elif ESCALERAS.has(cosa):
						vistas[k] = true
						var otra = pareja(m, n, pieza_de.x, pieza_de.y)
						if otra.x < 0:
							continue
						var sale = llegada(todas[otra.z], otra.x, otra.y)
						if sale.x < 0:
							continue
						vistas[clave_en(otra.x, otra.y, otra.z)] = true
						var alla = clave_en(sale.x, sale.y, otra.z)
						if not vistas.has(alla):
							vistas[alla] = true
							pendientes.append(Vector3i(sale.x, sale.y, otra.z))
					continue
				var libre = clave_en(q.x, q.y, n)
				if vistas.has(libre):
					continue
				vistas[libre] = true
				if CERRADURAS.has(letra(planta, q.x, q.y)):
					cerradas.append(Vector3i(q.x, q.y, n))
				else:
					pendientes.append(Vector3i(q.x, q.y, n))
		var cual = _abrible(todas, cerradas, llaves, grupos)
		if cual < 0:
			break
		var celda = cerradas[cual]
		cerradas.remove_at(cual)
		if letra(todas[celda.z], celda.x, celda.y) in ["L", "Q"]:
			llaves -= 1
		abiertas[clave_en(celda.x, celda.y, celda.z)] = true
		pendientes.append(celda)
	return {"vistas": vistas, "abiertas": abiertas}


## Primero lo que abren las computadoras (gratis), luego puertas y al final jaulas.
static func _abrible(todas, cerradas, llaves, grupos) -> int:
	for i in cerradas.size():
		var p = cerradas[i]
		var planta = todas[p.z]
		if letra(planta, p.x, p.y) in ["D", "K"] and grupos.has(opciones_de(planta, p.x, p.y)["grupo"]):
			return i
	if llaves > 0:
		for tipo in ["L", "Q"]:
			for i in cerradas.size():
				var p = cerradas[i]
				if letra(todas[p.z], p.x, p.y) == tipo:
					return i
	return -1


## Casillas de piso que no tienen nada cerca, y cuántas cosas hay por pantalla (un piso).
static func zonas_vacias(m) -> Dictionary:
	var cosas = []
	var acciones = 0
	for y in renglones(m):
		for x in columnas(m):
			var c = letra(m, x, y)
			if INTERES.has(c):
				cosas.append(Vector2i(x, y))
			if ACCIONES.has(c):
				acciones += 1
	var llenas = ocupadas(m)
	var vacias = []
	var piso = 0
	for y in renglones(m):
		for x in columnas(m):
			if llenas.has(Vector2i(x, y)) or SOLIDOS.has(letra(m, x, y)):
				continue
			piso += 1
			var lejos = true
			for p in cosas:
				if maxi(absi(p.x - x), absi(p.y - y)) <= RADIO_INTERES:
					lejos = false
					break
			if lejos:
				vacias.append(Vector2i(x, y))
	var porcentaje = 0
	if piso > 0:
		porcentaje = roundi(100.0 * vacias.size() / piso)
	var vista = VISTA["sala"]
	var pantallas = maxf(1.0, piso / float(vista.x * vista.y))
	return {"celdas": vacias, "porcentaje": porcentaje, "cosas": acciones,
		"por_pantalla": acciones / pantallas}

static func normalizar_cutscenes(crudas) -> Array:
	var lista = []
	if not (crudas is Array):
		return lista
	for c in crudas:
		if not (c is Dictionary):
			continue
		var frames = []
		var usados = {}
		var next_id = 1
		var f_crudos = c.get("frames", [])
		if f_crudos is Array:
			for f in f_crudos:
				if not (f is Dictionary):
					continue
				var fid = int(f.get("id", next_id))
				if fid <= 0 or usados.has(fid):
					while usados.has(next_id):
						next_id += 1
					fid = next_id
				usados[fid] = true
				next_id = maxi(next_id, fid + 1)
				frames.append({
					"id": fid,
					"image": str(f.get("image", "")),
					"text": str(f.get("text", "")),
					"autoskip_time": maxf(0.0, float(f.get("autoskip_time", 0.0))),
					"can_skip": bool(f.get("can_skip", true)),
				})
		lista.append({
			"name": str(c.get("name", "Cutscene")),
			"frames": frames,
		})
	return lista

const MOVIDAS_CAMARA = [
	["move", "Move (deslizar)"],
	["swipe", "Swipe (rápido)"],
	["fade", "Fade (desvanecer)"],
	["zoom_in", "Zoom in"],
	["zoom_out", "Zoom out"],
]


static func normalizar_camaras(crudas) -> Array:
	var lista = []
	if not (crudas is Array):
		return lista
	var usados = {}
	var next_id = 1
	for c in crudas:
		if not (c is Dictionary):
			continue
		var cid = str(c.get("id", "")).strip_edges()
		if cid == "" or usados.has(cid):
			while usados.has("cam_%d" % next_id):
				next_id += 1
			cid = "cam_%d" % next_id
			next_id += 1
		usados[cid] = true
		var mov = str(c.get("movida", "move")).strip_edges().to_lower()
		if not _valores(MOVIDAS_CAMARA).has(mov):
			mov = "move"
		lista.append({
			"id": cid,
			"x": maxi(0, int(c.get("x", 0))),
			"y": maxi(0, int(c.get("y", 0))),
			"base": maxi(1, int(c.get("base", 8))),
			"altura": maxi(1, int(c.get("altura", 6))),
			"movida": mov,
		})
	return lista


# ------------------------------------------------------------ formato .kamf (Kiukiu Map File)
const EXTENSION_KAMF = ".kamf"
const VERSION_KAMF = "1"


static func _recolectar_assets_cutscenes(m: Dictionary) -> Dictionary:
	var assets = {}
	var cs_list = m.get("cutscenes", [])
	if not (cs_list is Array):
		return assets
	for cs in cs_list:
		if not (cs is Dictionary):
			continue
		for fr in cs.get("frames", []):
			if not (fr is Dictionary):
				continue
			var img_ruta = str(fr.get("image", "")).strip_edges()
			if img_ruta == "" or assets.has(img_ruta):
				continue
			if FileAccess.file_exists(img_ruta):
				var bytes = FileAccess.get_file_as_bytes(img_ruta)
				if not bytes.is_empty():
					assets[img_ruta] = Marshalls.raw_to_base64(bytes)
	return assets


static func exportar_kamf(m: Dictionary, destino: String) -> bool:
	var ruta = destino
	if not ruta.to_lower().ends_with(EXTENSION_KAMF):
		ruta += EXTENSION_KAMF
	DirAccess.make_dir_recursive_absolute(ruta.get_base_dir())
	var paquete = {
		"formato": "KAMF",
		"version": VERSION_KAMF,
		"juego": "KiuKiuEscape",
		"mapa": m,
		"assets": _recolectar_assets_cutscenes(m),
	}
	var archivo = FileAccess.open(ruta, FileAccess.WRITE)
	if archivo == null:
		return false
	archivo.store_string(JSON.stringify(paquete, "\t"))
	archivo.close()
	return true


static func _extraer_asset_kamf(ruta_orig: String, b64: String) -> String:
	var bytes = Marshalls.base64_to_raw(b64)
	if bytes.is_empty():
		return ""
	var nombre = ruta_orig.get_file()
	if nombre == "":
		return ""
	var carpeta = "res://assets/cinematicas" if OS.has_feature("editor") else "user://cinematicas"
	DirAccess.make_dir_recursive_absolute(carpeta)
	var dest = "%s/%s" % [carpeta, nombre]
	var f = FileAccess.open(dest, FileAccess.WRITE)
	if f == null and carpeta != "user://cinematicas":
		carpeta = "user://cinematicas"
		DirAccess.make_dir_recursive_absolute(carpeta)
		dest = "%s/%s" % [carpeta, nombre]
		f = FileAccess.open(dest, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_buffer(bytes)
	f.close()
	return dest


static func importar_kamf(archivo: String) -> Dictionary:
	if not FileAccess.file_exists(archivo):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(archivo))
	if not (parsed is Dictionary):
		return {}
	var mapa_crudo = parsed
	var mapeo_assets = {}
	if str(parsed.get("formato", "")).to_upper() == "KAMF" and parsed.get("mapa") is Dictionary:
		mapa_crudo = parsed["mapa"]
		var assets = parsed.get("assets", {})
		if assets is Dictionary:
			for k in assets.keys():
				var extraida = _extraer_asset_kamf(str(k), str(assets[k]))
				if extraida != "":
					mapeo_assets[str(k)] = extraida
	var norm = normalizar(mapa_crudo)
	if norm.is_empty():
		return {}
	if not mapeo_assets.is_empty() and norm.get("cutscenes") is Array:
		for cs in norm["cutscenes"]:
			if not (cs is Dictionary):
				continue
			for fr in cs.get("frames", []):
				if fr is Dictionary:
					var ir = str(fr.get("image", ""))
					if mapeo_assets.has(ir):
						fr["image"] = mapeo_assets[ir]
	return norm


static func normalizar_bloques_3d(crudos) -> Array:
	var lista = []
	if not (crudos is Array):
		return lista
	var validos = ["pared", "madera", "heno", "metal", "jaula", "invisible"]
	for b in crudos:
		if not (b is Dictionary):
			continue
		var tipo = str(b.get("tipo", "pared")).strip_edges().to_lower()
		if not validos.has(tipo):
			tipo = "pared"
		lista.append({
			"x": maxi(0, int(b.get("x", 0))),
			"y": maxi(0, int(b.get("y", 0))),
			"z": maxi(0, int(b.get("z", 0))),
			"tipo": tipo,
			"rot": int(b.get("rot", 0)) % 360,
		})
	return lista
