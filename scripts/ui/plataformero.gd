extends "res://scripts/ui/computadora.gd"
## Plataformero 2D dentro de la computadora: llevas a tu personaje hasta la meta.
## Mapa: bloques (ver Formato.BLOQUES_2D), E escalera, ^ pinchos, P inicio, M meta,
## o ficha, G guardia.
## Los de aquí miden 20 x 10; los del editor pueden ser más anchos y más altos
## (la vista avanza sola, de lado y de arriba a abajo).
## Con vidas, cada caída (y cada reinicio a mano) cuesta una.

signal portal_cruzado(opciones: Dictionary)
signal checkpoint_respawn(room_id: String, pos: Vector2i)

const Formato = preload("res://scripts/mapas/formato.gd")
const Guion = preload("res://scripts/mapas/guion.gd")
const CELDA = 24
const COLUMNAS = 20
const FILAS = 10
const ANCHO = 12.0
const ALTO = 24.0
const GRAVEDAD = 900.0
const SALTO = 320.0
const VELOCIDAD = 110.0
const CAIDA_MAXIMA = 420.0
const PASO = 1.0 / 60.0
const VELOCIDAD_GUARDIA = 45.0
const VELOCIDAD_ESCALERA = 80.0
## Al saltar desde una escalera, este rato no se vuelve a agarrar.
const ESPERA_ESCALERA = 0.25

const NIVELES = [
	[
		"....................",
		"....................",
		"....................",
		"....................",
		"..................M.",
		"................####",
		"...........###......",
		"......###...........",
		".P..................",
		"#####^^^^^^^^^^^^^^^",
	],
	[
		"....................",
		"....................",
		".M..................",
		"###.................",
		".....###............",
		"..........###.......",
		"...............##...",
		"....................",
		".P...^............##",
		"####################",
	],
	[
		"....................",
		"..................M.",
		"................####",
		"....................",
		"............##......",
		"....................",
		"........##..........",
		"....##..............",
		".P..................",
		"###^^^^^^^^^^^^^^^^^",
	],
]

var mapa = []
## Mapa propio. Si está vacío se usa uno de NIVELES.
var fijo = []
var room_datos = {}
var portales_datos = {}
var portal_bloqueado = Vector2i(-1, -1)
var portal_cercano = Vector2i(-1, -1)
var aviso_portal_cd = 0.0
var columnas = COLUMNAS
var desfase = 0.0
var desfase_y = 0.0
## Para estirar y aplastar al científico al saltar y al caer.
var forma = Vector2.ONE
var vida = 0.0
var mover_vista = true
var fichas = 0
var tomadas = {}
var guardias = []
var reloj = 0.0
var area: Control
var lugar = Vector2.ZERO
var rapidez = Vector2.ZERO
var en_suelo = false
var mirando = 1.0
var recorrido = 0.0
var acumulado = 0.0
var pedir_salto = 0.0
var esperar_soltar = true
var caidas = 0
var dibujos = {}
## A quién controlas (nombre de sprite). Se pone antes de add_child.
var figura = "cientifico"
var cuadros = 2
## Fondo (un PNG de assets/plataforma/fondos). "" = la rejilla.
var fondo = ""
var trepando = false
var sin_agarrar = 0.0


func _ready():
	_elegir_mapa()
	super()


## El mapa de esta computadora: el que ya le pusieron, el suyo propio o uno
## guardado (si no hay ninguno sale uno de NIVELES). El personaje y el fondo
## de la computadora mandan sobre los del mapa.
func _elegir_mapa():
	if fijo.is_empty():
		var propio = opciones["dentro"]
		if propio.is_empty() and opciones["mapa"] != "":
			propio = Formato.leer(opciones["mapa"])
		if propio.get("modo", "") == "plataforma":
			usar_mapa(propio)
	if opciones["personaje"] != "":
		figura = opciones["personaje"]
	if opciones["fondo"] != "":
		fondo = opciones["fondo"]


## Un mapa 2D del editor: sus casillas, a quién controlas y su fondo.
func usar_mapa(m: Dictionary):
	room_datos = m
	fijo = m["filas"]
	portales_datos = {}
	for y in m["filas"].size():
		for x in m["filas"][y].length():
			if m["filas"][y][x] == "O":
				portales_datos[Vector2i(x, y)] = Formato.opciones_de(m, x, y)
	if m.get("jugador", "") != "":
		figura = m["jugador"]
	fondo = m.get("fondo", "")


func es_pantalla_completa() -> bool:
	if bool(room_datos.get("pantalla_completa", false)):
		return true
	if not Game.mapa_raiz.is_empty() and bool(Game.mapa_raiz.get("pantalla_completa", false)):
		return true
	return false


func _columnas_vista() -> int:
	return Formato.VISTA_PLATAFORMA_FULL.x if es_pantalla_completa() else COLUMNAS


func _filas_vista() -> int:
	return Formato.VISTA_PLATAFORMA_FULL.y if es_pantalla_completa() else FILAS


func titulo() -> String:
	if es_pantalla_completa():
		var nom = str(room_datos.get("nombre", "")).strip_edges()
		if nom != "":
			return "> " + nom.to_upper()
	return "> SIMULACIÓN 2D"


func ayuda() -> Array:
	var lista = [["A", "Saltar"]]
	# En "no la cagues" reiniciar sería perder: no se ofrece.
	if opciones["reto"] != "perfecto":
		lista.append(["X", "Reiniciar (-1 vida)" if limites["vidas"] > 0 else "Reiniciar"])
	lista.append(["B", "Salir"])
	return lista


func construir(col):
	area = Control.new()
	if es_pantalla_completa():
		area.custom_minimum_size = Vector2(480, 270)
		area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	else:
		area.custom_minimum_size = Vector2(480, 240)
	area.clip_contents = true
	area.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	area.draw.connect(_dibujar)
	col.add_child(area)
	for nombre in ["pinchos", "meta", "escalera"]:
		dibujos[nombre] = load("res://assets/plataforma/%s.png" % nombre)
	for c in Formato.BLOQUES_2D:
		var ruta = "res://assets/plataforma/%s.png" % Formato.BLOQUES_2D[c]
		if ResourceLoader.exists(ruta):
			dibujos[c] = load(ruta)
	if fondo != "" and ResourceLoader.exists(Formato.ruta_fondo(fondo)):
		dibujos["fondo"] = load(Formato.ruta_fondo(fondo))
	var base = "kiu%d" % Game.skin if figura == "kiu" else figura
	cuadros = 0
	while ResourceLoader.exists("res://assets/sprites/%s_%d.png" % [base, cuadros]):
		dibujos["yo%d" % cuadros] = load("res://assets/sprites/%s_%d.png" % [base, cuadros])
		cuadros += 1
	for i in 2:
		dibujos["empleado%d" % i] = load("res://assets/sprites/empleado_%d.png" % i)


func nuevo_intento():
	caidas = 0
	super()


func generar():
	if fijo.is_empty():
		var tope = clampi(dificultad, 1, NIVELES.size()) - 1
		mapa = NIVELES[rng.randi_range(0, tope)]
	else:
		mapa = fijo
	columnas = mapa[0].length()
	fichas = 0
	for fila in mapa:
		fichas += fila.count("o")


func reiniciar():
	if terminado:
		return
	tomadas = {}
	guardias = []
	for fila in mapa.size():
		var columna = mapa[fila].find("P")
		if columna >= 0:
			lugar = _parado_en(columna, fila)
		for c in columnas:
			if mapa[fila][c] == "G":
				var con_piso = _solido(c, fila + 1) or _punta(c, fila + 1)
				guardias.append({"lugar": _parado_en(c, fila), "mirando": 1.0, "con_piso": con_piso})
	portal_bloqueado = Vector2i(-1, -1)
	portal_cercano = Vector2i(-1, -1)
	if not Game.spawn_pendiente.is_empty():
		var sx = int(Game.spawn_pendiente.get("x", -1))
		var sy = int(Game.spawn_pendiente.get("y", -1))
		Game.spawn_pendiente = {}
		if sx >= 0 and sy >= 0 and sx < columnas and sy < mapa.size():
			lugar = _parado_en(sx, sy)
			if _letra(sx, sy) == "O":
				portal_bloqueado = Vector2i(sx, sy)
	elif not Game.checkpoint_2d.is_empty() and str(Game.checkpoint_2d.get("room", "")) == Game.room_actual:
		var cx = int(Game.checkpoint_2d.get("x", -1))
		var cy = int(Game.checkpoint_2d.get("y", -1))
		if cx >= 0 and cy >= 0 and cx < columnas and cy < mapa.size():
			lugar = _parado_en(cx, cy)
	rapidez = Vector2.ZERO
	en_suelo = false
	pedir_salto = 0.0
	trepando = false
	sin_agarrar = 0.0
	mirando = 1.0
	forma = Vector2.ONE
	mover_vista = true
	if fichas == 0:
		estado_lbl.text = "Llega a la meta."
	elif fichas == 1:
		estado_lbl.text = "Junta la ficha y llega a la meta."
	else:
		estado_lbl.text = "Junta las %d fichas y llega a la meta." % fichas
	area.queue_redraw()


## Posición (esquina superior izquierda) de alguien parado en esa casilla.
func _parado_en(columna, fila) -> Vector2:
	return Vector2(columna * CELDA + (CELDA - ANCHO) / 2.0, (fila + 1) * CELDA - ALTO)


## Sin foco en ningún botón: Espacio y A son para saltar.
func al_abrir():
	ultimo = null
	get_viewport().gui_release_focus()
	esperar_soltar = true
	acumulado = 0.0


func actualizar(delta):
	if terminado:
		return
	aviso_portal_cd = maxf(0.0, aviso_portal_cd - delta)
	if Input.is_action_just_pressed("kk_extra") and opciones["reto"] != "perfecto":
		_reiniciar_a_mano()
		return
	if esperar_soltar:
		if not Input.is_action_pressed("kk_accion"):
			esperar_soltar = false
	elif Input.is_action_just_pressed("kk_accion"):
		if portal_cercano.x >= 0 and portales_datos.has(portal_cercano):
			var pop = portales_datos[portal_cercano]
			if pop.get("activacion", "on_touch") == "on_interact":
				_activar_portal_2d(portal_cercano, pop)
				return
		pedir_salto = 0.12
	# Arriba también salta, menos cuando hay una escalera que trepar.
	if Input.is_action_just_pressed("kk_arriba") and not trepando and not _en_escalera(lugar):
		pedir_salto = 0.12
	var direccion = Input.get_axis("kk_izq", "kk_der") + Game.vector_tactil.x
	if absf(direccion) < 0.3:
		direccion = 0.0
	direccion = signf(direccion)
	var subir = Input.get_axis("kk_arriba", "kk_abajo") + Game.vector_tactil.y
	subir = signf(subir) if absf(subir) >= 0.5 else 0.0
	acumulado += minf(delta, 0.1)
	while acumulado >= PASO and not terminado:
		acumulado -= PASO
		_paso(direccion, subir)
	area.queue_redraw()


func _reiniciar_a_mano():
	if quitar_vida("SIN VIDAS"):
		return
	reiniciar()


## Un paso de física (siempre dura lo mismo, para que el salto no cambie).
## vertical: -1 arriba, 1 abajo (para las escaleras).
func _paso(direccion, vertical = 0.0):
	sin_agarrar = maxf(0.0, sin_agarrar - PASO)
	if not trepando and vertical != 0.0 and sin_agarrar <= 0.0:
		_agarrar(vertical)
	if trepando:
		_trepar(direccion, vertical)
	else:
		_andar(direccion)
	vida += PASO
	forma = forma.move_toward(Vector2.ONE, PASO * 1.8)
	_mover_guardias()
	_revisar()


func _andar(direccion):
	rapidez.x = direccion * VELOCIDAD
	if direccion != 0.0:
		mirando = direccion
		recorrido += PASO
	if pedir_salto > 0.0 and en_suelo:
		rapidez.y = -SALTO
		pedir_salto = 0.0
		forma = Vector2(0.82, 1.2)
		Sonido.efecto("ok")
	pedir_salto = maxf(0.0, pedir_salto - PASO)
	rapidez.y = minf(rapidez.y + GRAVEDAD * PASO, CAIDA_MAXIMA)

	var nx = lugar.x + rapidez.x * PASO
	if _choca(Vector2(nx, lugar.y)):
		if rapidez.x > 0.0:
			nx = floorf((nx + ANCHO - 0.001) / CELDA) * CELDA - ANCHO
		else:
			nx = (floorf(nx / CELDA) + 1.0) * CELDA
	lugar.x = nx

	var ny = lugar.y + rapidez.y * PASO
	var estaba_en_suelo = en_suelo
	var golpe = rapidez.y
	en_suelo = false
	var punta = _cae_en_punta(ny)
	if _choca(Vector2(lugar.x, ny)):
		if rapidez.y > 0.0:
			ny = floorf((ny + ALTO - 0.001) / CELDA) * CELDA - ALTO
			en_suelo = true
		else:
			ny = (floorf(ny / CELDA) + 1.0) * CELDA
		rapidez.y = 0.0
	elif punta >= 0:
		ny = punta * CELDA - ALTO
		en_suelo = true
		rapidez.y = 0.0
	if en_suelo and not estaba_en_suelo and golpe > 120.0:
		forma = Vector2(1.22, 0.8)
	lugar.y = ny


## Se agarra de la escalera que toca (o de la que tiene bajo los pies).
func _agarrar(vertical):
	# Se acomoda al centro de la escalera.
	var columna = floorf((lugar.x + ANCHO / 2.0) / CELDA)
	var x = columna * CELDA + (CELDA - ANCHO) / 2.0
	if _choca(Vector2(x, lugar.y)):
		x = lugar.x
	var hay = _en_escalera(Vector2(x, lugar.y))
	if vertical > 0.0:
		var abajo = Vector2(x, lugar.y + 1.0)
		hay = (hay or _en_escalera(abajo)) and not _choca(abajo)
	if not hay:
		return
	lugar.x = x
	trepando = true
	en_suelo = false
	pedir_salto = 0.0
	rapidez = Vector2.ZERO
	forma = Vector2.ONE


## En la escalera no hay gravedad. A salta; de lado se baja uno.
func _trepar(direccion, vertical):
	if pedir_salto > 0.0:
		trepando = false
		pedir_salto = 0.0
		sin_agarrar = ESPERA_ESCALERA
		rapidez = Vector2(direccion * VELOCIDAD, -SALTO)
		forma = Vector2(0.82, 1.2)
		Sonido.efecto("ok")
		return
	rapidez = Vector2.ZERO
	if vertical != 0.0:
		recorrido += PASO
		rapidez.y = vertical * VELOCIDAD_ESCALERA
		var ny = lugar.y + rapidez.y * PASO
		if _choca(Vector2(lugar.x, ny)):
			if vertical > 0.0:
				# Llegó al piso.
				lugar.y = floorf((ny + ALTO - 0.001) / CELDA) * CELDA - ALTO
				trepando = false
				en_suelo = true
			else:
				lugar.y = (floorf(ny / CELDA) + 1.0) * CELDA
		elif vertical < 0.0 and not _en_escalera(Vector2(lugar.x, ny)):
			# Llegó a la punta: se queda parado encima.
			lugar.y = floorf((lugar.y + ALTO - 0.001) / CELDA) * CELDA - ALTO
			trepando = false
			en_suelo = true
		else:
			lugar.y = ny
	elif direccion != 0.0:
		mirando = direccion
		rapidez.x = direccion * VELOCIDAD
		var nx = lugar.x + rapidez.x * PASO
		if not _choca(Vector2(nx, lugar.y)):
			lugar.x = nx
	if trepando and not _en_escalera(lugar):
		trepando = false


## Caminan de lado y se regresan al chocar o al llegar a la orilla de su plataforma.
func _mover_guardias():
	reloj += PASO
	for guardia in guardias:
		var p = guardia["lugar"]
		var nx = p.x + guardia["mirando"] * VELOCIDAD_GUARDIA * PASO
		var frente = nx
		if guardia["mirando"] > 0.0:
			frente = nx + ANCHO
		var orilla = guardia["con_piso"] and not _pisable_en(Vector2(frente, p.y + ALTO + 1.0))
		if orilla or _choca(Vector2(nx, p.y)):
			guardia["mirando"] = -guardia["mirando"]
		else:
			guardia["lugar"] = Vector2(nx, p.y)


## La letra de una casilla ("" fuera del mapa).
func _letra(columna: int, fila: int) -> String:
	if columna < 0 or columna >= columnas or fila < 0 or fila >= mapa.size():
		return ""
	return mapa[fila][columna]


func _solido(columna: int, fila: int) -> bool:
	return Formato.BLOQUES_2D.has(_letra(columna, fila))


## La casilla de hasta arriba de una escalera: se puede pisar.
func _punta(columna: int, fila: int) -> bool:
	return _letra(columna, fila) == "E" and _letra(columna, fila - 1) != "E"


## Hay piso en ese punto (para que los guardias no se caigan).
func _pisable_en(p: Vector2) -> bool:
	var columna = int(floorf(p.x / CELDA))
	var fila = int(floorf(p.y / CELDA))
	return _solido(columna, fila) or _punta(columna, fila)


## El centro del cuerpo (en p) toca una escalera.
func _en_escalera(p: Vector2) -> bool:
	var columna = int(floorf((p.x + ANCHO / 2.0) / CELDA))
	var y0 = int(floorf(p.y / CELDA))
	var y1 = int(floorf((p.y + ALTO - 0.001) / CELDA))
	for fila in range(y0, y1 + 1):
		if _letra(columna, fila) == "E":
			return true
	return false


## Cayendo desde arriba sobre la punta de una escalera: el renglón, o -1.
func _cae_en_punta(ny: float) -> int:
	if rapidez.y <= 0.0:
		return -1
	var fila = int(ceilf((lugar.y + ALTO - 0.001) / CELDA))
	if ny + ALTO <= fila * CELDA:
		return -1
	var x0 = int(floorf(lugar.x / CELDA))
	var x1 = int(floorf((lugar.x + ANCHO - 0.001) / CELDA))
	for columna in range(x0, x1 + 1):
		if _punta(columna, fila):
			return fila
	return -1


func _choca(p: Vector2) -> bool:
	var x0 = int(floorf(p.x / CELDA))
	var x1 = int(floorf((p.x + ANCHO - 0.001) / CELDA))
	var y0 = int(floorf(p.y / CELDA))
	var y1 = int(floorf((p.y + ALTO - 0.001) / CELDA))
	for fila in range(y0, y1 + 1):
		for columna in range(x0, x1 + 1):
			if columna < 0 or columna >= columnas or fila < 0:
				return true
			if _solido(columna, fila):
				return true
	return false


## Pinchos, guardias, fichas, meta y caídas.
func _revisar():
	if lugar.y > mapa.size() * CELDA:
		_caer()
		return
	var cuerpo = Rect2(lugar, Vector2(ANCHO, ALTO))
	for guardia in guardias:
		if cuerpo.intersects(Rect2(guardia["lugar"], Vector2(ANCHO, ALTO)).grow(-1.0)):
			_caer()
			return
	var x0 = int(floorf((lugar.x + 1.0) / CELDA))
	var x1 = int(floorf((lugar.x + ANCHO - 1.0) / CELDA))
	var y0 = int(floorf(lugar.y / CELDA))
	var y1 = int(floorf((lugar.y + ALTO - 0.001) / CELDA))
	var encontrado_interact = Vector2i(-1, -1)
	var sigue_bloqueado = false
	for fila in range(maxi(y0, 0), mini(y1, mapa.size() - 1) + 1):
		for columna in range(maxi(x0, 0), mini(x1, columnas - 1) + 1):
			var cosa = mapa[fila][columna]
			if cosa == "^" and lugar.y + ALTO > fila * CELDA + CELDA * 0.55:
				_caer()
				return
			if cosa == "o" and not tomadas.has(Vector2i(columna, fila)):
				tomadas[Vector2i(columna, fila)] = true
				Sonido.efecto("recoger")
				estado_lbl.text = "Fichas: %d de %d" % [tomadas.size(), fichas]
			if cosa == "M":
				if tomadas.size() >= fichas:
					completar("> CONDICIÓN DESBLOQUEADA")
					return
				estado_lbl.text = "Faltan fichas: %d" % (fichas - tomadas.size())
			if cosa == "*":
				var cp_room = str(Game.checkpoint_2d.get("room", ""))
				var cp_x = int(Game.checkpoint_2d.get("x", -1))
				var cp_y = int(Game.checkpoint_2d.get("y", -1))
				if cp_room != Game.room_actual or cp_x != columna or cp_y != fila:
					Game.checkpoint_2d = {"room": Game.room_actual, "x": columna, "y": fila}
					Sonido.efecto("checkpoint")
					estado_lbl.text = "Punto de control guardado."
			if cosa == "O":
				var cel = Vector2i(columna, fila)
				if cel == portal_bloqueado:
					sigue_bloqueado = true
				var pop = portales_datos.get(cel, {})
				if pop.get("activacion", "on_touch") == "on_interact":
					encontrado_interact = cel
				elif cel != portal_bloqueado:
					if _activar_portal_2d(cel, pop):
						return
	if not sigue_bloqueado:
		portal_bloqueado = Vector2i(-1, -1)
	if encontrado_interact != portal_cercano:
		portal_cercano = encontrado_interact
		if portal_cercano.x >= 0:
			var pop = portales_datos.get(portal_cercano, {})
			var msg = str(pop.get("interaccion", "")).strip_edges()
			estado_lbl.text = "[A] " + (msg if msg != "" else "Entrar al portal")


func _activar_portal_2d(_celda: Vector2i, pop: Dictionary) -> bool:
	var cond_txt = str(pop.get("condicion", "")).strip_edges()
	if cond_txt != "":
		var terminos = Guion.condicion(cond_txt)["terminos"]
		if not Guion.cumple(Game.variables_actuales(), func(_k): return 0, terminos):
			if aviso_portal_cd <= 0.0:
				var msg = str(pop.get("aviso", "")).strip_edges()
				estado_lbl.text = msg if msg != "" else "Portal cerrado (falta condición)."
				aviso_portal_cd = 1.4
			return false
	var dest_id = str(pop.get("destino_room", ""))
	if dest_id == "" or dest_id == Game.room_actual:
		var sx = int(pop.get("spawn_x", -1))
		var sy = int(pop.get("spawn_y", -1))
		var ref_portal = str(pop.get("destino_portal", "")).strip_edges()
		if ref_portal != "" and not Game.mapa_datos.is_empty():
			var p_dest = Formato.resolver_portal_destino(Game.mapa_datos, ref_portal)
			if not p_dest.is_empty():
				sx = int(p_dest["x"])
				sy = int(p_dest["y"])
		if sx >= 0 and sy >= 0 and sx < columnas and sy < mapa.size():
			lugar = _parado_en(sx, sy)
			rapidez = Vector2.ZERO
			portal_bloqueado = Vector2i(sx, sy) if _letra(sx, sy) == "O" else Vector2i(-1, -1)
			Sonido.efecto("escalera")
		return true
	terminado = true
	portal_cruzado.emit(pop)
	return true


func _caer():
	caidas += 1
	if quitar_vida("SIN VIDAS"):
		return
	if not Game.checkpoint_2d.is_empty():
		var cp_room = str(Game.checkpoint_2d.get("room", ""))
		if cp_room != "" and cp_room != Game.room_actual:
			terminado = true
			var cp_pos = Vector2i(int(Game.checkpoint_2d.get("x", 0)), int(Game.checkpoint_2d.get("y", 0)))
			checkpoint_respawn.emit(cp_room, cp_pos)
			return
	Sonido.efecto("alerta")
	reiniciar()
	estado_lbl.text = "Caídas: %d. Otra vez." % caidas


var _origen_escala = Vector2.ZERO
var _factor_escala = 1.0


func _dibujar():
	var cols_v = _columnas_vista()
	var filas_v = _filas_vista()
	var ancho_vista = cols_v * CELDA
	var alto_vista = filas_v * CELDA
	if es_pantalla_completa() and area.size.x > 0 and area.size.y > 0:
		_factor_escala = minf(area.size.x / float(ancho_vista), area.size.y / float(alto_vista))
		_origen_escala = Vector2(
			floorf((area.size.x - ancho_vista * _factor_escala) * 0.5),
			floorf((area.size.y - alto_vista * _factor_escala) * 0.5))
		area.draw_rect(Rect2(Vector2.ZERO, area.size), Color("06140d"))
		area.draw_set_transform(_origen_escala, 0.0, Vector2(_factor_escala, _factor_escala))
	else:
		_factor_escala = 1.0
		_origen_escala = Vector2.ZERO
	var tope = maxf(0.0, columnas * CELDA - ancho_vista)
	desfase = clampf(floorf(lugar.x + ANCHO / 2.0 - ancho_vista / 2.0), 0.0, tope)
	_seguir_en_alto(alto_vista)
	_dibujar_fondo(ancho_vista, alto_vista, cols_v, filas_v)
	var primera = int(desfase / CELDA)
	var arriba = int(desfase_y / CELDA)
	for fila in range(arriba, mini(mapa.size(), arriba + filas_v + 1)):
		for columna in range(primera, mini(columnas, primera + cols_v + 1)):
			var cosa = mapa[fila][columna]
			var cuadro = Rect2(columna * CELDA - desfase, fila * CELDA - desfase_y, CELDA, CELDA)
			if cosa == "#":
				var origen = Vector2((columna % 4) * 12, (fila % 4) * 12)
				area.draw_texture_rect_region(dibujos["#"], cuadro, Rect2(origen, Vector2(12, 12)))
			elif Formato.BLOQUES_2D.has(cosa):
				if dibujos.has(cosa):
					area.draw_texture_rect(dibujos[cosa], cuadro, false)
				else:
					area.draw_rect(cuadro, Color("6b6f7a"))
			elif cosa == "E":
				area.draw_texture_rect(dibujos["escalera"], cuadro, false)
			elif cosa == "^":
				area.draw_texture_rect(dibujos["pinchos"], cuadro, false)
			elif cosa == "o" and not tomadas.has(Vector2i(columna, fila)):
				_dibujar_ficha(cuadro.get_center() + Vector2(0.0, roundf(sin(vida * 4.0 + columna) * 2.0)))
			elif cosa == "M":
				# Se ve apagada mientras falten fichas.
				var tinte = Color.WHITE if tomadas.size() >= fichas else Color(1, 1, 1, 0.4)
				area.draw_texture_rect(dibujos["meta"], cuadro, false, tinte)
			elif cosa == "*":
				var activo = str(Game.checkpoint_2d.get("room", "")) == Game.room_actual and int(Game.checkpoint_2d.get("x", -1)) == columna and int(Game.checkpoint_2d.get("y", -1)) == fila
				var col_pc = Color("6dff9a") if activo else Color("ffd23f")
				var pulso_pc = 0.75 + 0.25 * sin(vida * 5.0 + columna)
				var mastil = Rect2(cuadro.position.x + 5, cuadro.position.y + 3, 2, CELDA - 3)
				area.draw_rect(mastil, Color("d8e2dc"))
				var bandera = PackedVector2Array([
					Vector2(cuadro.position.x + 7, cuadro.position.y + 4),
					Vector2(cuadro.position.x + CELDA - 4, cuadro.position.y + 9),
					Vector2(cuadro.position.x + 7, cuadro.position.y + 14)])
				area.draw_colored_polygon(bandera, Color(col_pc, 0.85 * pulso_pc))
				if activo:
					area.draw_rect(cuadro.grow(-2.0), Color(col_pc, 0.22 * pulso_pc))
			elif cosa == "O":
				var pop = portales_datos.get(Vector2i(columna, fila), {})
				var es_interact = pop.get("activacion", "on_touch") == "on_interact"
				var base_c = Color(0.85, 0.4, 1.0) if es_interact else Color(0.2, 0.9, 1.0)
				var pulso = 0.75 + 0.25 * sin(vida * 5.0 + columna)
				area.draw_rect(cuadro.grow(-2.0), Color(base_c, 0.35 * pulso))
				area.draw_rect(cuadro.grow(-4.0), Color(base_c, 0.85), false, 2.0)
				area.draw_rect(cuadro.grow(-8.0), Color(1, 1, 1, 0.7 * pulso))
	for guardia in guardias:
		var paso_g = int(reloj * 6.0) % 2
		_dibujar_persona("empleado%d" % paso_g, guardia["lugar"], guardia["mirando"], Vector2.ONE, paso_g)
	var andando = en_suelo and absf(rapidez.x) > 1.0
	var paso = int(recorrido * 8.0)
	# Rebote de un pixel al caminar; quieto, "respira" más despacio.
	var rebote = paso % 2 if andando else (int(vida * 2.0) % 2 if en_suelo else 0)
	var cuadro_yo = 0
	var hacia = mirando
	if trepando:
		# Trepando, se voltea de un lado a otro.
		hacia = 1.0 if int(recorrido * 5.0) % 2 == 0 else -1.0
		rebote = 0
	elif andando:
		cuadro_yo = paso % cuadros
	elif not en_suelo:
		cuadro_yo = mini(1, cuadros - 1)
	_dibujar_persona("yo%d" % cuadro_yo, lugar, hacia, forma, rebote)
	area.draw_set_transform(Vector2.ZERO)


## El fondo elegido, avanzando más lento que el mapa; sin fondo, la rejilla.
func _dibujar_fondo(ancho_vista, alto_vista, cols_v = COLUMNAS, filas_v = FILAS):
	if dibujos.has("fondo"):
		var textura: Texture2D = dibujos["fondo"]
		var medida = textura.get_size()
		var ancho = maxf(1.0, floorf(medida.x * alto_vista / maxf(1.0, medida.y)))
		var x = fposmod(-floorf(desfase * 0.35), ancho) - ancho
		while x < ancho_vista:
			area.draw_texture_rect(textura, Rect2(x, 0, ancho, alto_vista), false)
			x += ancho
		return
	area.draw_rect(Rect2(0, 0, ancho_vista, alto_vista), Color("0a1c22"))
	var corrimiento = fposmod(-desfase, CELDA)
	var corrimiento_y = fposmod(-desfase_y, CELDA)
	for i in cols_v + 1:
		area.draw_rect(Rect2(corrimiento + i * CELDA, 0, 1, alto_vista), Color("12313a"))
	for i in filas_v + 1:
		area.draw_rect(Rect2(0, corrimiento_y + i * CELDA, ancho_vista, 1), Color("12313a"))


## La vista sube y baja solo cuando el científico sale de la franja del centro.
func _seguir_en_alto(alto_vista):
	var tope = maxf(0.0, mapa.size() * CELDA - alto_vista)
	var centro = lugar.y + ALTO / 2.0
	if mover_vista:
		desfase_y = centro - alto_vista * 0.6
		mover_vista = false
	if centro - desfase_y < alto_vista * 0.35:
		desfase_y = centro - alto_vista * 0.35
	elif centro - desfase_y > alto_vista * 0.65:
		desfase_y = centro - alto_vista * 0.65
	desfase_y = clampf(floorf(desfase_y), 0.0, tope)


func _dibujar_ficha(centro: Vector2):
	var puntos = PackedVector2Array([centro + Vector2(0, -7), centro + Vector2(7, 0),
		centro + Vector2(0, 7), centro + Vector2(-7, 0)])
	area.draw_colored_polygon(puntos, Color("ffd23f"))


## Se dibuja desde los pies. estira deforma (saltos); rebote sube un pixel.
func _dibujar_persona(dibujo, donde: Vector2, hacia, estira: Vector2, rebote):
	var pies = Vector2(floorf(donde.x + ANCHO / 2.0 - desfase), floorf(donde.y + ALTO - desfase_y))
	area.draw_rect(Rect2(pies.x - 7, pies.y - 2, 14, 2), Color(0, 0, 0, 0.35))
	var xform = Transform2D.IDENTITY.scaled(Vector2(_factor_escala, _factor_escala))
	xform.origin = _origen_escala
	var local_xform = Transform2D.IDENTITY.scaled(Vector2(hacia * estira.x, estira.y))
	local_xform.origin = pies - Vector2(0, rebote)
	area.draw_set_transform_matrix(xform * local_xform)
	var medida: Vector2 = dibujos[dibujo].get_size()
	if medida.y > 28.0:
		medida *= 24.0 / medida.y
	area.draw_texture_rect(dibujos[dibujo], Rect2(-floorf(medida.x / 2.0), -medida.y, medida.x, medida.y), false)
	area.draw_set_transform(_origen_escala, 0.0, Vector2(_factor_escala, _factor_escala))
