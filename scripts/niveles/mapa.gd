extends "res://scripts/mundo/nivel.gd"
## Nivel armado con el editor de mapas (o a mano en res://mapas).
## Las piezas y sus letras están en scripts/mapas/formato.gd.
## Si entraste por una caseta, la salida (o B en un interior 2D) te regresa afuera.
## Las gallinas libres te siguen: suben escaleras y cruzan puertas contigo.
## Los pisos se arman todos en el mismo mundo, uno junto a otro y muy separados:
## las escaleras solo te mudan de lugar y lo demás sigue funcionando igual.

const Formato = preload("res://scripts/mapas/formato.gd")
const Computadoras = preload("res://scripts/ui/computadoras.gd")
const Vigia = preload("res://scripts/mundo/vigia.gd")
const Caseta = preload("res://scripts/mundo/caseta.gd")
const Escalera = preload("res://scripts/mundo/escalera.gd")
const Historia = preload("res://scripts/mapas/historia.gd")

## Números que puedes ajustar. La visión de cada guardia se elige en el editor.
const PASO_GUARDIA = 1.6
const PASO_PERSECUCION = 2.8
## Qué tan cerca hay que estar para que alguien "entre al acercarte".
const ENTRA_A = 4.5
## Segundos que un guardia te deja en paz después de platicar.
const TREGUA = 4.0
## Casillas de vacío entre un piso y el siguiente.
const SEPARACION = 32
## Cacareo (botón 3): hasta dónde lo oyen los guardias (casillas), cada cuántos segundos
## se puede repetir y cuántos segundos se queda la parvada reunida a tu alrededor.
const RADIO_CACAREO = 7.0
const ESPERA_CACAREO = 1.5
const REUNIDA = 4.0
const HACIA = {"abajo": Vector2.DOWN, "arriba": Vector2.UP, "izquierda": Vector2.LEFT,
	"derecha": Vector2.RIGHT}
## letra: [textura, alto]
const BLOQUES = {"#": ["pared", 1.0], "J": ["jaula", 1.0], "H": ["heno", 0.8],
	"M": ["madera", 0.8], "T": ["metal", 1.0]}

var mapa = {}
var rng = RandomNumberGenerator.new()
var figura = "kiu"
var inicio = Vector2(1.5, 1.5)
var salidas = []
var gallinas = []
## Las gallinas de todo el nivel, contando las de adentro de las casetas.
var aves_total = 0
## Claves de las que cruzaron la puerta contigo. En 2.5D se vuelven muñecos al
## llegar; un interior 2D solo las lleva de paso.
var parvada = []
var guardias = []
## Llaves y huevos en el piso.
var sueltos = []
var cerraduras = []
var maquinas = []
## Personajes y notas: {"id", "actor", "tipo", "opciones", "lugar", "pendiente"}.
var hablantes = []
var casetas = []
var puestos = []
## Los pisos: {"x0", "ancho", "largo", "datos"}.
var pisos = []
var piso_actual = 0
var escaleras = []
## Las casetas con volumen (para transparentarlas).
var edificios = []
## Casillas de los objetos ya recogidos (para los puntos de control).
var tomadas = []
## Personajes con los que ya platicaste y los que ya hicieron su entrada.
var platicas = []
var llegados = []
var llaves = 0
var revivir = 0
var en_uso = -1
var huella = []
var gracia = 1.5
var proxima_orden = 12.0
var orden_actual = ""
var orden_tiempo = 0.0
var orden_total = 1.0
var ultima = Vector2.ZERO
var ajuste_vision = 0.0
var tiempo_ajuste = 0.0
var espera_cacareo = 0.0
var reunida = 0.0
## La salida de un interior no cuenta hasta que te hayas bajado de ella.
var salida_lista = true
var saliendo = false


func construir():
	mapa = Game.mapa_datos
	if mapa.is_empty():
		mapa = Formato.nuevo("sala")
	rng.randomize()
	# Sin rola propia (un interior), sigue la de afuera.
	if mapa["musica"] != "":
		Sonido.tocar(mapa["musica"])
	if mapa["modo"] == "plataforma":
		_recibir_mochila()
		Game.llegando = false
		_armar_plataforma()
		return
	_armar_pisos()
	figura = mapa["jugador"] if mapa["jugador"] != "" else "kiu"
	jugador = actor("kiu%d" % Game.skin if figura == "kiu" else figura, inicio.x, inicio.y)
	reparto["kiu" if figura == "kiu" else PERSONAJES.get(figura, figura)] = jugador
	hud.inventario.activar()
	proxima_orden = rng.randf_range(8.0, 14.0)
	aves_total = _contar_aves_del_nivel()
	_objetivo()
	var volviendo = Game.punto_control.has("posicion")
	if volviendo:
		_restaurar()
	_recibir_mochila()
	_formar_parvada()
	_mostrar_inventario()
	salida_lista = not _en_salida()
	if Game.llegando:
		# Cruzar una puerta guarda un punto de control (sin anunciarlo).
		Game.llegando = false
		Game.checkpoint(_estado(jugador.punto()), false)
	if not volviendo:
		_intro()


func _intro():
	await platicar(Guion.leer(mapa["intro"], ""), "", "intro")


func _objetivo():
	var texto = mapa["objetivo"].strip_edges()
	if texto == "":
		texto = "Llega a la salida."
		if not Game.pila.is_empty():
			texto = "Para salir, pisa la zona verde."
		elif _pedidas() > 0:
			texto = "Libera gallinas (mínimo %d) y llega a la salida." % _pedidas()
	hud.objetivo(texto)


## Lo que traías al cruzar la puerta, y quiénes venían contigo.
func _recibir_mochila():
	if Game.mochila.is_empty():
		return
	llaves = Game.mochila["llaves"]
	revivir = Game.mochila["revivir"]
	parvada = Game.mochila.get("parvada", []).duplicate()
	Game.mochila = {}


## Las gallinas de todo el nivel: el mapa de más afuera con sus casetas o, en las
## casetas de la historia, las de todas las casetas de ese capítulo.
func _contar_aves_del_nivel() -> int:
	if not Game.pila.is_empty() and Game.pila[0].has("volver"):
		var suma = 0
		for caseta in Historia.de_pantalla(Game.pila[0]["volver"]):
			suma += Formato.contar_aves(Historia.interior(caseta["id"]))
		return suma
	return Formato.contar_aves(mapa if Game.pila.is_empty() else Game.pila[0]["mapa"])


func _mostrar_inventario():
	hud.inventario.fijar("llave", "llave_0", llaves)
	hud.inventario.fijar("huevo", "revivir_0", revivir)


## Mapa 2D: se juega en la pantalla de computadora.
func _armar_plataforma():
	var juego = Computadoras.crear("plataforma")
	juego.usar_mapa(mapa)
	hud.extra.add_child(juego)
	juego.preparar(1)
	if Game.pila.is_empty():
		juego.resuelto.connect(_superar)
		juego.cerrado.connect(hud._al_menu)
	else:
		juego.resuelto.connect(_salir_caseta)
		juego.cerrado.connect(_salir_caseta)
	hud.tactil_encima(true)
	_abrir_plataforma(juego)


func _abrir_plataforma(juego):
	bloqueado = true
	await _intro()
	bloqueado = true
	juego.abrir()


# ------------------------------------------------------------ construcción
func _armar_pisos():
	var x0 = 0
	var fondo = 0
	for datos in Formato.plantas(mapa):
		pisos.append({"x0": x0, "ancho": Formato.columnas(datos), "largo": Formato.renglones(datos),
			"datos": datos})
		x0 += Formato.columnas(datos) + SEPARACION
		fondo = maxi(fondo, Formato.renglones(datos))
	ancho = x0 - SEPARACION
	largo = fondo
	for n in pisos.size():
		var planta = pisos[n]
		habitacion(planta["datos"]["piso"], planta["x0"], planta["ancho"], planta["largo"])
		# Lo que no es de ningún piso no se pisa.
		if planta["largo"] < fondo:
			solidos.append(Rect2(planta["x0"], planta["largo"], planta["ancho"], fondo - planta["largo"]))
		if n < pisos.size() - 1:
			solidos.append(Rect2(planta["x0"] + planta["ancho"], 0, SEPARACION, fondo))
		var tamanos = Formato.huellas(planta["datos"])
		for y in planta["largo"]:
			_armar_renglon(n, y, tamanos)


func _armar_renglon(n, y, tamanos):
	var x0 = pisos[n]["x0"]
	var fila = pisos[n]["datos"]["filas"][y]
	var x = 0
	while x < fila.length():
		var c = fila[x]
		var tramo = 1
		# Paredes y jaulas seguidas se hacen de una sola pieza.
		if c == "#" or c == "J":
			while x + tramo < fila.length() and fila[x + tramo] == c:
				tramo += 1
		if BLOQUES.has(c):
			caja(BLOQUES[c][0], x0 + x, y, tramo, 1.0, BLOQUES[c][1])
		elif c != ".":
			_armar_pieza(n, c, x, y, tamanos)
		x += tramo


## x, y: casilla dentro de su piso. En el mundo queda en gx, y.
func _armar_pieza(n, c, x, y, tamanos):
	var gx = pisos[n]["x0"] + x
	var centro = Vector2(gx + 0.5, y + 0.5)
	var id = Formato.clave(gx, y)
	var opciones = Formato.opciones_de(pisos[n]["datos"], x, y)
	match c:
		"P":
			inicio = centro
			zona(gx, y, 1.0, 1.0, Color(0.4, 0.6, 1.0, 0.35))
		"S":
			salidas.append(Rect2(gx, y, 1.0, 1.0))
			zona(gx, y, 1.0, 1.0, Color(0.3, 1.0, 0.5, 0.55))
		"C":
			_armar_caseta(n, id, Vector2i(x, y), opciones, tamanos)
		"U", "B":
			_armar_escalera(n, id, Vector2i(x, y), c == "U", opciones, tamanos)
		"g", "x":
			var caida = c == "x"
			var ave = actor("ave_caida" if caida else "gallina", centro.x, centro.y)
			if not caida:
				ave.tenir(Color(0.55, 0.55, 0.65))
			ave.datos = {"id": id, "ave": _clave_ave(id),
				"estado": "caido" if caida else "obediente"}
			gallinas.append(ave)
		"k", "r":
			var cosa = actor("llave" if c == "k" else "revivir", centro.x, centro.y, 0.8)
			sueltos.append({"id": id, "tipo": c, "actor": cosa})
		"L", "Q", "D", "K":
			_armar_cerradura(c, id, gx, y, opciones)
		"c":
			_armar_maquina(id, centro, opciones)
		"h", "v", "q":
			_armar_guardia(c, id, centro, opciones)
			guardias.back().datos["planta"] = n
		"n", "!":
			var dibujo = opciones["figura"] if c == "n" else "nota"
			var cuerpo = actor(dibujo, centro.x, centro.y, 1.0 if c == "n" else 0.7)
			var pendiente = c == "n" and opciones["entrada"] != "no"
			cuerpo.visible = not pendiente
			hablantes.append({"id": id, "actor": cuerpo, "tipo": c, "opciones": opciones,
				"lugar": centro, "pendiente": pendiente, "planta": n})
		"*":
			var marca = disco(0.45, Color(1.0, 0.85, 0.2, 0.45))
			marca.position = Vector3(centro.x, 0.05, centro.y)
			puestos.append({"id": id, "centro": centro, "disco": marca, "usado": false})


## Las casillas que ocupa una pieza grande, ya en el mundo.
func _sitio(n, celda: Vector2i, tamanos) -> Rect2:
	var r: Rect2i = tamanos[celda]
	return Rect2(pisos[n]["x0"] + r.position.x, r.position.y, r.size.x, r.size.y)


func _armar_caseta(n, id, celda: Vector2i, opciones, tamanos):
	var area = _sitio(n, celda, tamanos)
	var edificio = Caseta.new()
	add_child(edificio)
	edificio.preparar(area, opciones["alto"])
	solidos.append(area)
	edificios.append(edificio)
	if opciones["dentro"].is_empty():
		return
	var datos = pisos[n]["datos"]
	var puerta = Vector2(pisos[n]["x0"] + celda.x + 0.5, celda.y + 1.0)
	var tapada = not Formato.sin_estorbo(datos, celda + Vector2i(0, 1), Formato.ocupadas(datos))
	var marca = disco(0.5, Color(0.4, 0.65, 1.0, 0.4))
	marca.position = Vector3(puerta.x, 0.04, puerta.y + 0.35)
	marca.visible = not tapada
	casetas.append({"id": id, "puerta": puerta, "area": area, "tapada": tapada, "opciones": opciones})


func _armar_escalera(n, id, celda: Vector2i, sube: bool, opciones, tamanos):
	var area = _sitio(n, celda, tamanos)
	var obra = Escalera.new()
	add_child(obra)
	obra.preparar(area, sube)
	solidos.append(area)
	var destino = {}
	var otra = Formato.pareja(mapa, n, celda.x, celda.y)
	if otra.x >= 0:
		var sale = Formato.llegada(pisos[otra.z]["datos"], otra.x, otra.y)
		if sale.x >= 0:
			destino = {"planta": otra.z,
				"punto": Vector2(pisos[otra.z]["x0"] + sale.x + 0.5, sale.y + 0.5)}
			var marca = disco(0.45, Color(1.0, 0.7, 0.35, 0.4))
			marca.position = Vector3(area.get_center().x, 0.04, area.end.y + 0.35)
	escaleras.append({"id": id, "sube": sube, "area": area, "destino": destino, "opciones": opciones})


func _armar_cerradura(c, id, x, y, opciones):
	var con_llave = c == "L" or c == "Q"
	var grupo = ""
	var tinte = Color(1.0, 0.82, 0.25)
	if not con_llave:
		grupo = opciones["grupo"]
		tinte = Formato.COLOR_GRUPO[grupo]
	var ave = null
	var muro = null
	if c == "L" or c == "D":
		muro = caja("madera" if con_llave else "metal", x, y, 1.0, 1.0, 1.0, false, tinte)
	else:
		ave = actor("gallina", x + 0.5, y + 0.5)
		ave.tenir(Color(0.55, 0.55, 0.65))
		ave.datos = {"id": id, "ave": _clave_ave(id), "estado": "encerrada"}
		gallinas.append(ave)
		muro = caja("jaula", x + 0.05, y + 0.05, 0.9, 0.9, 1.0, false, Color(tinte, 0.55))
		muro.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var area = Rect2(x, y, 1.0, 1.0)
	solidos.append(area)
	cerraduras.append({"id": id, "tipo": c, "grupo": grupo, "muro": muro, "area": area,
		"ave": ave, "abierta": false})


func _armar_maquina(id, centro, opciones):
	var cuerpo = actor("terminal", centro.x, centro.y)
	var marca = disco(0.55, Color(Formato.COLOR_GRUPO[opciones["grupo"]], 0.45))
	marca.position = Vector3(centro.x, 0.05, centro.y)
	# Todo lo de la computadora (tipo, reto, preguntas, su mapa 2D) va en sus opciones.
	var compu = Computadoras.crear(opciones)
	hud.extra.add_child(compu)
	compu.preparar(int(compu.opciones["nivel"]))
	compu.resuelto.connect(_hackeada.bind(maquinas.size()))
	compu.cerrado.connect(_cerrar_compu)
	compu.perdido.connect(_compu_perdida)
	maquinas.append({"id": id, "actor": cuerpo, "pantalla": compu, "numero": maquinas.size(),
		"grupo": opciones["grupo"], "tipo": compu.opciones["tipo"], "hecha": false})


func _armar_guardia(c, id, centro, opciones):
	var guardia = actor("empleado", centro.x, centro.y)
	var vaiven = Vector2.ZERO
	if c == "h":
		vaiven = Vector2.RIGHT
	elif c == "v":
		vaiven = Vector2.DOWN
	var vigia = Vigia.new()
	add_child(vigia)
	vigia.preparar(self, guardia, {"vaiven": vaiven, "mira": HACIA[opciones.get("mira", "abajo")],
		"radio": float(opciones["vision"]), "paso": PASO_GUARDIA, "paso_rapido": PASO_PERSECUCION,
		"con_mirada": opciones["actitud"] != "tranquilo"})
	guardia.datos = {"id": id, "opciones": opciones, "vigia": vigia, "tregua": 0.0}
	guardias.append(guardia)


# ------------------------------------------------------------ juego
func texto_contadores() -> String:
	if mapa.is_empty() or mapa["modo"] == "plataforma":
		return ""
	var partes = PackedStringArray()
	if pisos.size() > 1:
		partes.append(Formato.nombre_planta(piso_actual))
	if aves_total > 0:
		partes.append("Gallinas: %d/%d" % [_libres(), aves_total])
	if mapa["ordenes"]:
		partes.append("Obedeciste: %d  Desacataste: %d" % [Game.obedeciste, Game.desacataste])
	return "\n".join(partes)


func actualizar(delta):
	if jugador == null:
		return
	for h in hablantes:
		if h["pendiente"] and h["planta"] == piso_actual and _toca_entrar(h):
			_llega(h)
			return
	gracia = maxf(0.0, gracia - delta)
	tiempo_ajuste = maxf(0.0, tiempo_ajuste - delta)
	espera_cacareo = maxf(0.0, espera_cacareo - delta)
	reunida = maxf(0.0, reunida - delta)
	var p = jugador.punto()
	if huella.is_empty() or p.distance_to(huella.back()) > 0.15:
		huella.append(p)
		if huella.size() > 240:
			huella.pop_front()
	if mapa["ordenes"]:
		_ordenes(delta)
	_mover_gallinas(delta)
	_mover_guardias(delta)
	if terminado:
		return
	_recoger()
	_tocar_puestos()
	_transparentar()
	hud.pista(_pista())
	if not _en_salida():
		salida_lista = true
	elif not Game.pila.is_empty():
		if salida_lista:
			_salir_caseta()
	elif _libres() >= _pedidas():
		_superar()


func al_actuar():
	if jugador == null:
		return
	var algo = _cercano()
	if algo.is_empty():
		return
	match algo["clase"]:
		"maquina":
			_usar_compu(algo["cosa"])
		"cerradura":
			_usar_llave(algo["cosa"])
		"hablante":
			_conversar(algo["cosa"])
		"guardia":
			_platicar_guardia(algo["cosa"])
		"caseta":
			_entrar(algo["cosa"])
		"escalera":
			_usar_escalera(algo["cosa"])
		"gallina":
			_ayudar(algo["cosa"])


## Botón 3: cacarear. La parvada se reúne a tu alrededor un rato (sin que te muevas) y
## los guardias que oyen van a ver qué pasó, o te dan una orden. Ojo: llamas la atención.
func al_extra():
	if jugador == null or espera_cacareo > 0.0 or mapa["modo"] == "plataforma":
		return
	espera_cacareo = ESPERA_CACAREO
	Sonido.efecto("cacareo")
	_anillo_cacareo()
	if _libres() > 0:
		reunida = REUNIDA
	var donde = jugador.punto()
	for guardia in guardias:
		var datos = guardia.datos
		var oido = datos["opciones"].get("oido", "sordo")
		if oido == "sordo" or datos["planta"] != piso_actual:
			continue
		if guardia.punto().distance_to(donde) > RADIO_CACAREO:
			continue
		if oido == "ordena" and mapa["ordenes"]:
			# Con las órdenes prendidas el guardia grita una; si ya hay una, no hace más.
			if orden_actual == "":
				_dar_orden()
		else:
			datos["vigia"].oir(donde)


## Un anillo que se abre desde ti hasta donde llega el cacareo.
func _anillo_cacareo():
	var malla = ImmediateMesh.new()
	var material = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color(1.0, 0.95, 0.5, 0.65)
	malla.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 24:
		var a = Vector2.from_angle(TAU * i / 24.0)
		var b = Vector2.from_angle(TAU * (i + 1) / 24.0)
		for v in [a * 0.9, a, b, a * 0.9, b, b * 0.9]:
			malla.surface_add_vertex(Vector3(v.x, 0.0, v.y))
	malla.surface_end()
	var aro = MeshInstance3D.new()
	aro.mesh = malla
	aro.material_override = material
	var donde = jugador.punto()
	aro.position = Vector3(donde.x, 0.07, donde.y)
	aro.scale = Vector3(0.5, 1.0, 0.5)
	add_child(aro)
	var abrir = create_tween()
	abrir.set_parallel(true)
	abrir.tween_property(aro, "scale", Vector3(RADIO_CACAREO, 1.0, RADIO_CACAREO), 0.7)
	abrir.tween_property(material, "albedo_color:a", 0.0, 0.7)
	abrir.chain().tween_callback(aro.queue_free)


## Lo más cercano con lo que se puede interactuar.
func _cercano() -> Dictionary:
	var p = jugador.punto()
	var mejor = {}
	var distancia = 1.25
	for maquina in maquinas:
		var d = p.distance_to(maquina["actor"].punto())
		if not maquina["hecha"] and d < distancia:
			distancia = d
			mejor = {"clase": "maquina", "cosa": maquina}
	for cerradura in cerraduras:
		var d = p.distance_to(cerradura["area"].get_center())
		if not cerradura["abierta"] and d < distancia:
			distancia = d
			mejor = {"clase": "cerradura", "cosa": cerradura}
	for hablante in hablantes:
		var d = p.distance_to(hablante["actor"].punto())
		if not hablante["pendiente"] and d < distancia:
			distancia = d
			mejor = {"clase": "hablante", "cosa": hablante}
	for gallina in gallinas:
		var d = p.distance_to(gallina.punto())
		var estado = gallina.datos["estado"]
		if (estado == "obediente" or estado == "caido") and d < distancia:
			distancia = d
			mejor = {"clase": "gallina", "cosa": gallina}
	for caseta in casetas:
		# Se entra por la puerta; si quedó tapada, desde cualquier lado.
		var d = INF
		if caseta["tapada"]:
			d = _hasta(p, caseta["area"]) + 0.35
		elif p.y > caseta["puerta"].y - 0.05:
			d = p.distance_to(caseta["puerta"]) - 0.15
		if d < distancia:
			distancia = d
			mejor = {"clase": "caseta", "cosa": caseta}
	for escalera in escaleras:
		var d = _hasta(p, escalera["area"]) + 0.35
		if d < distancia:
			distancia = d
			mejor = {"clase": "escalera", "cosa": escalera}
	for guardia in guardias:
		var o = guardia.datos["opciones"]
		if o["texto"].strip_edges() == "" and o["interaccion"].strip_edges() == "":
			continue
		var tranquilo = guardia.datos["vigia"].estado in ["patrulla", "regresa"]
		var d = p.distance_to(guardia.punto()) - 0.15
		if tranquilo and d < distancia:
			distancia = d
			mejor = {"clase": "guardia", "cosa": guardia}
	return mejor


func _pista() -> String:
	var algo = _cercano()
	if not algo.is_empty():
		var cosa = algo["cosa"]
		match algo["clase"]:
			"maquina":
				return "[Acción] Usar la computadora (grupo %s)" % cosa["grupo"]
			"cerradura":
				if cosa["grupo"] != "":
					return "Se abre desde una computadora del grupo %s" % cosa["grupo"]
				return "[Acción] Abrir con llave" if llaves > 0 else "Necesitas una llave"
			"hablante":
				return "[Acción] " + _letrero(cosa["opciones"], cosa["tipo"])
			"guardia":
				return "[Acción] " + _letrero(cosa.datos["opciones"], "n")
			"caseta":
				var propio = cosa["opciones"]["interaccion"].strip_edges()
				return "[Acción] " + (propio if propio != "" else "Entrar a la caseta")
			"escalera":
				if cosa["destino"].is_empty():
					return "Esta escalera no lleva a ningún lado"
				var propio = cosa["opciones"]["interaccion"].strip_edges()
				if propio == "":
					propio = "%s al %s" % ["Subir" if cosa["sube"] else "Bajar",
						Formato.nombre_planta(cosa["destino"]["planta"])]
				return "[Acción] " + propio
			"gallina":
				if cosa.datos["estado"] == "obediente":
					return "[Acción] Desactivar su obediencia"
				return "[Acción] Revivir" if revivir > 0 else "Necesitas un huevo para revivirla"
	if Game.pila.is_empty() and _en_salida() and _libres() < _pedidas():
		return "Faltan gallinas: %d de %d" % [_libres(), _pedidas()]
	return ""


## El letrero de acción que escribiste, o uno según el personaje.
func _letrero(opciones, tipo) -> String:
	var propio = opciones["interaccion"].strip_edges()
	if propio != "":
		return propio
	if tipo == "!":
		return "Leer"
	var quien = opciones["quien"].strip_edges()
	return "Hablar con %s" % quien if quien != "" else "Hablar"


func _usar_compu(maquina):
	en_uso = maquina["numero"]
	bloqueado = true
	hud.quitar_orden()
	hud.pista("")
	if maquina["tipo"] == "plataforma":
		hud.tactil_encima(true)
	maquina["pantalla"].abrir()


func _cerrar_compu():
	hud.tactil_encima(false)
	if en_uso >= 0:
		maquinas[en_uso]["pantalla"].visible = false
	en_uso = -1
	bloqueado = false
	gracia = maxf(gracia, 1.0)


## Se perdió el reto de una computadora que castiga con perder el nivel.
func _compu_perdida(motivo):
	_cerrar_compu()
	loss(motivo)


func _hackeada(numero):
	var maquina = maquinas[numero]
	maquina["hecha"] = true
	_cerrar_compu()
	_abrir_grupo(maquina["grupo"])


func _abrir_grupo(grupo):
	var cuantas = 0
	for cerradura in cerraduras:
		if not cerradura["abierta"] and cerradura["grupo"] == grupo:
			_abrir(cerradura)
			cuantas += 1
	Sonido.efecto("ok")
	hud.aviso("Se abrió el grupo %s (%d)" % [grupo, cuantas])


func _usar_llave(cerradura):
	if cerradura["grupo"] != "":
		hud.aviso("Esta se abre desde una computadora")
		return
	if llaves <= 0:
		hud.aviso("Necesitas una llave")
		return
	llaves -= 1
	_mostrar_inventario()
	_abrir(cerradura)
	Sonido.efecto("ok")


func _abrir(cerradura):
	cerradura["abierta"] = true
	cerradura["muro"].visible = false
	solidos.erase(cerradura["area"])
	var ave = cerradura["ave"]
	if ave != null:
		ave.datos["estado"] = "libre"
		ave.tenir(Color.WHITE)


func _ayudar(gallina):
	if gallina.datos["estado"] == "obediente":
		gallina.datos["estado"] = "libre"
		gallina.tenir(Color.WHITE)
		Sonido.efecto("cacareo")
		hud.aviso("Kiu desactivó su obediencia" if figura == "kiu" else "Desactivaste su obediencia")
	elif revivir > 0:
		revivir -= 1
		_mostrar_inventario()
		gallina.datos["estado"] = "libre"
		gallina.cambiar("gallina")
		gallina.tenir(Color.WHITE)
		Sonido.efecto("revivir")
	else:
		hud.aviso("Necesitas un huevo para revivirla")


func _recoger():
	var p = jugador.punto()
	for cosa in sueltos.duplicate():
		if p.distance_to(cosa["actor"].punto()) < 0.7:
			sueltos.erase(cosa)
			cosa["actor"].visible = false
			tomadas.append(cosa["id"])
			Sonido.efecto("recoger")
			if cosa["tipo"] == "k":
				llaves += 1
				hud.aviso("Llave al inventario")
			else:
				revivir += 1
				hud.aviso("Huevo al inventario")
			_mostrar_inventario()


## Para las condiciones de los guiones ("? llave", "? gallinas 2").
func cuantos(que: String) -> int:
	match que:
		"llave":
			return llaves
		"huevo":
			return revivir
		"gallinas":
			return _libres()
	return 0


func _libres() -> int:
	var cuantas = 0
	for gallina in gallinas:
		if gallina.datos["estado"] == "libre":
			cuantas += 1
	return cuantas


## Cuántas pide la salida. Las de adentro de las casetas también cuentan.
func _pedidas() -> int:
	if mapa["salida"] < 0:
		return aves_total
	return mini(mapa["salida"], aves_total)


func _en_salida() -> bool:
	var p = jugador.punto()
	for area in salidas:
		if area.grow(0.1).has_point(p):
			return true
	return false


# ------------------------------------------------------------ personajes
func _toca_entrar(h) -> bool:
	if h["opciones"]["entrada"] == "inicio":
		return true
	var p = jugador.punto()
	return p.distance_to(h["lugar"]) < ENTRA_A and a_la_vista(p, h["lugar"])


## Un lugar despejado desde donde pueda llegar (o irse) caminando.
func _de_donde(destino: Vector2) -> Vector2:
	for lejos in [5.0, 4.0, 3.0, 2.0]:
		for lado in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
			var p = destino + lado * lejos
			if libre(p) and despejado(p, destino):
				return p
	return destino


## El personaje entra a la escena y dice lo suyo.
func _llega(h):
	h["pendiente"] = false
	llegados.append(h["id"])
	var cuerpo = h["actor"]
	Sonido.efecto("mensaje")
	await escena([{"camara": cuerpo, "entra": cuerpo, "desde": _de_donde(h["lugar"]),
		"hasta": h["lugar"]}, {"cara": cuerpo, "como": "sorpresa"}])
	foco = cuerpo
	await _conversar(h)
	foco = null


func _conversar(h):
	var cuerpo = h["actor"]
	var opciones = h["opciones"]
	var quien = opciones["quien"].strip_edges()
	if quien == "":
		quien = "???"
	var guion = Guion.leer(opciones["texto"], quien)
	var despues = opciones.get("despues", "nada")
	var entro = opciones.get("entrada", "no") != "no"
	if guion["codigo"].is_empty() and despues == "nada" and not entro:
		guion = Guion.solo(quien, "(Sin texto: escríbelo en el editor.)")
	reparto[Sonido.clave_voz(quien)] = cuerpo
	cuerpo.mirar(jugador.position.x - cuerpo.position.x)
	hud.pista("")
	# Si se cortó ("-> cortar"), todavía no cuenta: se puede volver a platicar.
	var cortada = await platicar(guion, opciones["voz"], h["id"])
	if cortada or platicas.has(h["id"]):
		return
	platicas.append(h["id"])
	match despues:
		"llave":
			llaves += 1
			_mostrar_inventario()
			Sonido.efecto("recoger")
			hud.aviso("Llave al inventario")
		"huevo":
			revivir += 1
			_mostrar_inventario()
			Sonido.efecto("recoger")
			hud.aviso("Huevo al inventario")
		"grupo":
			_abrir_grupo(opciones["grupo"])
		"irse":
			hablantes.erase(h)
			await escena([{"sale": cuerpo, "hasta": _de_donde(cuerpo.punto())}])


func _platicar_guardia(guardia):
	var opciones = guardia.datos["opciones"]
	var quien = opciones["quien"].strip_edges()
	if quien == "":
		quien = "Empleado"
	var guion = Guion.leer(opciones["texto"], quien)
	if guion["codigo"].is_empty():
		guion = Guion.solo(quien, "(Sin texto: escríbelo en el editor.)")
	var voz = opciones["voz"] if opciones["voz"] != "" else "empleado"
	guardia.datos["vigia"].voltear(jugador.punto())
	guardia.datos["tregua"] = TREGUA
	reparto[Sonido.clave_voz(quien)] = guardia
	hud.pista("")
	await platicar(guion, voz, guardia.datos["id"])


# ------------------------------------------------------------ casetas
func _entrar(caseta):
	terminado = true
	hud.pista("")
	hud.quitar_orden()
	Sonido.efecto("boton")
	Game.entrar_caseta(caseta["opciones"]["dentro"], caseta["id"],
		_estado(jugador.punto(), true))


func _salir_caseta():
	if saliendo:
		return
	saliendo = true
	terminado = true
	hud.pista("")
	hud.quitar_orden()
	Sonido.efecto("boton")
	# El interior se recuerda con Kiu en la entrada, para la próxima visita.
	Game.salir_caseta(_estado(inicio, true))


## Distancia a la orilla de algo grande.
func _hasta(p: Vector2, area: Rect2) -> float:
	return p.distance_to(p.clamp(area.position, area.end))


# ------------------------------------------------------------ escaleras
func _usar_escalera(escalera):
	if escalera["destino"].is_empty():
		hud.aviso("Esta escalera no lleva a ningún lado")
		return
	bloqueado = true
	hud.pista("")
	jugador.andando = false
	Sonido.efecto("escalera")
	await hud.parpadeo(_mudarse.bind(escalera["destino"]))
	bloqueado = false


## Kiu y quienes lo siguen aparecen en el otro piso.
func _mudarse(destino):
	var punto: Vector2 = destino["punto"]
	piso_actual = destino["planta"]
	jugador.colocar(punto)
	huella.clear()
	for gallina in gallinas:
		if gallina.datos["estado"] == "libre":
			gallina.colocar(punto)
	for guardia in guardias:
		guardia.datos["vigia"].olvidar()
	if orden_actual == "entrada":
		_cerrar_orden()
	gracia = maxf(gracia, 1.5)
	salida_lista = not _en_salida()
	_transparentar()
	_seguir(true)
	Game.checkpoint(_estado(punto), false)
	hud.aviso(Formato.nombre_planta(piso_actual))


## En qué piso queda un punto del mundo.
func _piso_de(x: float) -> int:
	for n in pisos.size():
		if x < pisos[n]["x0"] + pisos[n]["ancho"]:
			return n
	return 0


## Las casetas que tapen a Kiu o a un guardia se ven transparentes.
func _transparentar():
	var bultos = [jugador.punto()]
	for guardia in guardias:
		if guardia.datos["planta"] == piso_actual:
			bultos.append(guardia.punto())
	for edificio in edificios:
		edificio.revisar_tapados(bultos)


# ------------------------------------------------------------ aves y guardias
## Cada gallina se distingue por la caseta donde nació y su casilla.
func _clave_ave(id: String) -> String:
	return "%s|%s" % [Game.lugar_actual(), id]


## La gallina con esa clave. Si nació en otro lado, entra aquí de visita.
func _ave_con(clave: String):
	for gallina in gallinas:
		if gallina.datos["ave"] == clave:
			return gallina
	var ave = actor("gallina", inicio.x, inicio.y)
	ave.datos = {"id": clave, "ave": clave, "estado": "libre", "ajena": true}
	gallinas.append(ave)
	return ave


## Deja una gallina como va: libre, caída o "ido" (se fue de este mapa).
func _poner_ave(gallina, estado: String, donde: Vector2):
	gallina.datos["estado"] = estado
	gallina.visible = estado != "ido"
	if estado == "libre":
		gallina.cambiar("gallina")
	elif estado == "caido":
		gallina.cambiar("ave_caida")
	else:
		return
	gallina.tenir(Color.WHITE)
	gallina.colocar(donde)


## Quienes cruzaron la puerta contigo aparecen donde estás.
func _formar_parvada():
	for clave in parvada:
		_poner_ave(_ave_con(clave), "libre", jugador.punto())
	parvada = []


## Dónde se para la gallina número "turno" cuando la parvada está reunida: en corros
## de 6 alrededor de quien juegas.
func _lugar_en_el_corro(turno: int) -> Vector2:
	var corro = floori((turno - 1) / 6.0)
	var angulo = TAU * ((turno - 1) % 6) / 6.0 + corro * 0.5
	return jugador.punto() + Vector2.from_angle(angulo) * (0.8 + 0.55 * corro)


func _mover_gallinas(delta):
	var turno = 0
	for gallina in gallinas:
		gallina.andando = false
		if gallina.datos["estado"] != "libre":
			continue
		turno += 1
		var atras = turno * 6
		var meta = Vector2.ZERO
		var hay_meta = false
		if reunida > 0.0:
			# Reunida: va a su lugar en el corro (si hay un obstáculo en medio, sigue tu huella).
			meta = _lugar_en_el_corro(turno)
			hay_meta = despejado(gallina.punto(), meta)
		if not hay_meta and huella.size() > atras:
			meta = huella[huella.size() - 1 - atras]
			hay_meta = true
		if hay_meta and gallina.punto().distance_to(meta) > 0.05:
			gallina.andando = true
			acercar(gallina, meta, (velocidad + 0.5) * delta)


## Las órdenes cambian un rato qué tan lejos ven.
func _vision(base) -> float:
	if tiempo_ajuste > 0.0:
		return maxf(1.0, base + ajuste_vision)
	return float(base)


func _mover_guardias(delta):
	for guardia in guardias:
		var datos = guardia.datos
		# Los de otros pisos esperan a que llegues.
		if datos["planta"] != piso_actual:
			continue
		var vigia = datos["vigia"]
		var actitud = datos["opciones"]["actitud"]
		datos["tregua"] = maxf(0.0, datos["tregua"] - delta)
		var le_importa = actitud == "persigue" or (actitud == "gallinas" and _libres() > 0)
		vigia.radio = _vision(datos["opciones"]["vision"])
		if vigia.actualizar(delta, jugador.punto(),
				le_importa and gracia <= 0.0 and datos["tregua"] <= 0.0) == "atrapado":
			loss("Te atraparon.")
			return
		if not le_importa:
			continue
		for gallina in gallinas:
			if gallina.datos["estado"] == "libre" and guardia.punto().distance_to(gallina.punto()) < 0.55:
				_caer(gallina)


func _caer(gallina):
	gallina.datos["estado"] = "caido"
	gallina.andando = false
	gallina.cambiar("ave_caida")
	gallina.animar_una_vez("ave_cayendo")
	Sonido.efecto("alerta")
	hud.aviso("Una compañera cayó. Puedes revivirla.")


# ------------------------------------------------------------ puntos de control
func _tocar_puestos():
	for puesto in puestos:
		if not puesto["usado"] and jugador.punto().distance_to(puesto["centro"]) < 0.6:
			puesto["usado"] = true
			puesto["disco"].visible = false
			checkpoint(_estado(puesto["centro"]))


## Cómo está el mapa ahorita (para puntos de control y casetas).
## cruzando: vas a pasar una puerta, así que las gallinas libres se van contigo
## (en "parvada") y aquí ya no quedan.
func _estado(centro: Vector2, cruzando = false) -> Dictionary:
	if mapa["modo"] == "plataforma":
		return {"llaves": llaves, "revivir": revivir, "parvada": parvada.duplicate()}
	var abiertas = []
	for cerradura in cerraduras:
		if cerradura["abierta"]:
			abiertas.append(cerradura["id"])
	# "gallinas": las que nacieron aquí; "ajenas": las que vinieron de otro lado.
	var estados = {}
	var ajenas = {}
	var caidas = {}
	var siguen = []
	for gallina in gallinas:
		var estado = gallina.datos["estado"]
		if cruzando and estado == "libre":
			siguen.append(gallina.datos["ave"])
			estado = "ido"
		if not gallina.datos.has("ajena"):
			estados[gallina.datos["id"]] = estado
		elif estado != "ido":
			ajenas[gallina.datos["ave"]] = estado
		if estado == "caido":
			caidas[gallina.datos["ave"]] = gallina.punto()
	var hechas = []
	for maquina in maquinas:
		if maquina["hecha"]:
			hechas.append(maquina["id"])
	var usados = []
	for puesto in puestos:
		if puesto["usado"]:
			usados.append(puesto["id"])
	return {"posicion": centro, "llaves": llaves, "revivir": revivir, "tomadas": tomadas.duplicate(),
		"abiertas": abiertas, "gallinas": estados, "ajenas": ajenas, "caidas": caidas,
		"parvada": siguen, "hechas": hechas, "puestos": usados,
		"platicas": platicas.duplicate(), "llegados": llegados.duplicate()}


func _restaurar():
	var guardado = Game.punto_control
	jugador.colocar(guardado["posicion"])
	piso_actual = _piso_de(guardado["posicion"].x)
	gracia = 2.5
	llaves = guardado["llaves"]
	revivir = guardado["revivir"]
	tomadas = guardado["tomadas"].duplicate()
	for cosa in sueltos.duplicate():
		if tomadas.has(cosa["id"]):
			cosa["actor"].visible = false
			sueltos.erase(cosa)
	for cerradura in cerraduras:
		if guardado["abiertas"].has(cerradura["id"]):
			_abrir(cerradura)
	var ajenas = guardado.get("ajenas", {})
	for clave in ajenas:
		_ave_con(clave)
	var caidas = guardado.get("caidas", {})
	for gallina in gallinas:
		var estado = gallina.datos["estado"]
		if gallina.datos.has("ajena"):
			estado = ajenas.get(gallina.datos["ave"], "ido")
		else:
			estado = guardado["gallinas"].get(gallina.datos["id"], estado)
		var donde = guardado["posicion"]
		if estado == "caido":
			donde = caidas.get(gallina.datos["ave"], gallina.punto())
		_poner_ave(gallina, estado, donde)
	for maquina in maquinas:
		if guardado["hechas"].has(maquina["id"]):
			maquina["hecha"] = true
	for puesto in puestos:
		if guardado["puestos"].has(puesto["id"]):
			puesto["usado"] = true
			puesto["disco"].visible = false
	platicas = guardado.get("platicas", []).duplicate()
	llegados = guardado.get("llegados", []).duplicate()
	for h in hablantes.duplicate():
		if llegados.has(h["id"]):
			h["pendiente"] = false
			h["actor"].visible = true
		if platicas.has(h["id"]) and h["opciones"].get("despues", "nada") == "irse":
			h["actor"].visible = false
			hablantes.erase(h)


# ------------------------------------------------------------ órdenes
func _ordenes(delta):
	if orden_actual == "":
		proxima_orden -= delta
		if proxima_orden <= 0.0:
			_dar_orden()
		return
	orden_tiempo -= delta
	var p = jugador.punto()
	if orden_actual == "quietos":
		if orden_total - orden_tiempo > 0.7 and p.distance_to(ultima) > 0.005:
			_resolver(false)
		elif orden_tiempo <= 0.0:
			_resolver(true)
	elif p.distance_to(inicio) < 2.0:
		_resolver(true)
	elif orden_tiempo <= 0.0:
		_resolver(false)
	ultima = p
	if orden_actual != "":
		var texto = T.ORDEN_QUIETOS if orden_actual == "quietos" else T.ORDEN_ENTRADA
		hud.orden(texto, orden_tiempo / orden_total)


## "Regresen a la entrada" da más tiempo mientras más lejos estés.
func _dar_orden():
	var distancia = jugador.punto().distance_to(inicio)
	orden_actual = "entrada" if piso_actual == 0 and distancia > 3.5 and rng.randf() < 0.5 \
		else "quietos"
	orden_total = 2.5
	if orden_actual == "entrada":
		orden_total = 4.0 + distancia / velocidad * 1.5
	orden_tiempo = orden_total
	ultima = jugador.punto()
	Sonido.efecto("alerta")


func _resolver(obedecio):
	if obedecio:
		Game.obedeciste += 1
		ajuste_vision = -0.8
		hud.aviso("Obedeciste: bajan la guardia un momento")
	else:
		Game.desacataste += 1
		ajuste_vision = 0.8
		hud.aviso("Desacataste: ahora te buscan más")
	tiempo_ajuste = 8.0
	_cerrar_orden()


func _cerrar_orden():
	orden_actual = ""
	proxima_orden = rng.randf_range(12.0, 18.0)
	hud.quitar_orden()


# ------------------------------------------------------------ final
func _superar():
	terminado = true
	hud.pista("")
	hud.quitar_orden()
	Sonido.efecto("checkpoint")
	hud.en_derrota = true  # evita que la pausa quite esta ventana
	var detalle = mapa["nombre"]
	if aves_total > 0:
		detalle += "\nGallinas contigo: %d de %d" % [_libres(), aves_total]
	var botones = [["Elegir otro mapa", _a_mapas], ["Menú principal", hud._al_menu]]
	if Game.mapa_origen == "historia":
		botones = [["Seguir", Game.mapa_ganado], ["Menú principal", hud._al_menu]]
	elif Game.mapa_origen == "editor":
		botones = [["Volver al editor", hud._al_menu], ["Jugar otra vez", _otra_vez]]
	hud.modal("¡Mapa superado!", detalle, botones)


func _a_mapas():
	Game.ir_a.emit("mapas")


func _otra_vez():
	Game.abrir_mapa(Game.mapa_datos, "editor")
