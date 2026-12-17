extends "res://scripts/mundo/nivel.gd"
## Salas de ruta: cada sala es un estado, de Quintana Roo a Sonora.
## Sirve para dos cosas:
##   - Roguelite ("ruta"): todos los estados, con puntos y mejoras.
##   - Historia ("viaje"): unas salas fijas camino a Sinaloa (T.VIAJE en textos.gd).
## Órdenes: obedecer baja la guardia; desacatar te hace más buscado.
## Compañeras: Kiu desactiva su obediencia; si caen, un objeto las revive.
## Computadora: resolver su puzzle abre la jaula de una gallina encerrada.

const Computadoras = preload("res://scripts/ui/computadoras.gd")
const Vigia = preload("res://scripts/mundo/vigia.gd")
const INICIO = Vector2(9.0, 14.8)
const SALIDA = Rect2(7.5, 0.0, 3.0, 1.5)
const CORREDORES = [5.0, 8.0, 11.0, 2.2]

var rng = RandomNumberGenerator.new()
var historia = false
var indice = 0
## Qué tan difícil es la sala (guardias y computadora).
var dureza = 0
var tipo_compu = "modulos"
var trabajadores = []
var gallinas = []
var objeto = null
var huella = []
var gracia = 1.5
var proxima_orden = 12.0
var orden_actual = ""
var orden_tiempo = 0.0
var orden_total = 1.0
var ultima = Vector2.ZERO
var ajuste_vision = 0.0
var tiempo_ajuste = 0.0
var terminal
var compu
var encerrada
var barrotes


func construir():
	Sonido.tocar("escape")
	# Aquí hay intentos y vidas propias: la pausa no regresa a un checkpoint.
	hud.al_punto = Callable()
	historia = Game.pantalla == "viaje"
	if historia:
		_preparar_historia()
	indice = int(Game.carrera.get("indice", 0))
	dureza = Game.viaje_sala * 3 if historia else indice
	rng.seed = int(Game.carrera.get("semilla", 1)) + indice * 7919
	cuarto("piso_tierra" if indice % 2 == 0 else "piso_concreto", 18, 16)
	for x in [2.0, 6.0, 10.0, 14.0]:
		for z in [3.0, 6.0, 9.0, 12.0]:
			if rng.randf() < 0.55:
				var textura = "jaula" if rng.randf() < 0.6 else "heno"
				caja(textura, x, z, 2.0, 1.0, 1.0)
	zona(SALIDA.position.x, SALIDA.position.y, SALIDA.size.x, SALIDA.size.y, Color(0.3, 1.0, 0.5, 0.45))
	rotulo("Salida", 9.0, 1.8, 0.4)
	zona(INICIO.x - 1.5, INICIO.y - 0.9, 3.0, 2.0, Color(0.4, 0.6, 1.0, 0.3))
	rotulo("Entrada", 11.8, 0.6, 15.4)
	jugador = actor("kiu%d" % Game.skin, INICIO.x, INICIO.y)
	velocidad = 4.2 + 0.5 * int(Game.carrera.get("velocidad", 0))
	hud.inventario.activar()
	_huevos()

	for i in 3:
		var gallina = actor("gallina", rng.randf_range(1.0, 17.0), CORREDORES[rng.randi_range(0, 3)])
		gallina.tenir(Color(0.55, 0.55, 0.65))
		gallina.datos = {"estado": "obediente"}
		gallinas.append(gallina)
	for i in 1 + int(dureza / 3.0):
		var corredor = CORREDORES[i % CORREDORES.size()]
		var origen = Vector2(rng.randf_range(1.5, 16.5), corredor)
		var trabajador = actor("empleado", origen.x, origen.y)
		var extremos = [Vector2(1.2, corredor), Vector2(16.8, corredor)]
		if i % 2 != 0:
			extremos.reverse()
		trabajador.datos = {"origen": origen, "recorrido": extremos}
		trabajadores.append(trabajador)
	if rng.randf() < 0.6:
		objeto = actor("revivir", rng.randf_range(1.0, 17.0), CORREDORES[rng.randi_range(0, 3)], 0.8)

	_armar_terminal()
	# Ya con todos los muebles puestos, los guardias empiezan a mirar.
	for t in trabajadores:
		var vigia = Vigia.new()
		add_child(vigia)
		vigia.preparar(self, t, {"recorrido": t.datos["recorrido"], "radio": _vision(),
			"paso": 1.5 + dureza * 0.08, "paso_rapido": 2.6 + dureza * 0.1})
		t.datos["vigia"] = vigia
	proxima_orden = rng.randf_range(8.0, 14.0)
	hud.objetivo("Llega a la salida. Libera compañeras con Acción o hackeando la computadora.")
	if historia:
		hud.aviso("Camino a Sinaloa %d/%d: %s" % [Game.viaje_sala + 1, T.VIAJE.size(), T.ESTADOS[indice]], 3.0)
	else:
		hud.aviso("Estado %d/%d: %s" % [indice + 1, T.ESTADOS.size(), T.ESTADOS[indice]], 3.0)


## En la historia la sala siempre es la misma y no hay puntos ni mejoras.
func _preparar_historia():
	Game.viaje_sala = clampi(Game.viaje_sala, 0, T.VIAJE.size() - 1)
	var sala = T.VIAJE[Game.viaje_sala]
	Game.carrera = {"indice": sala["estado"], "puntos": 0, "vidas": 1, "revivir": 1, "velocidad": 0,
		"sigilo": 0, "rebeldia": 0, "obedecio": 0, "semilla": 2030}


func texto_contadores() -> String:
	var c = Game.carrera
	if historia:
		return "Intentos: %d\nObedeciste: %d  Desacataste: %d" % [c.get("vidas", 0),
			Game.obedeciste, Game.desacataste]
	var linea1 = "Puntos: %d  Intentos: %d" % [c.get("puntos", 0), c.get("vidas", 0)]
	var linea2 = "Obedeciste: %d  Desacataste: %d" % [c.get("obedecio", 0), c.get("rebeldia", 0)]
	return linea1 + "\n" + linea2


## Los objetos para revivir se ven en el inventario.
func _huevos():
	hud.inventario.fijar("huevo", "revivir_0", int(Game.carrera.get("revivir", 0)))


func actualizar(delta):
	gracia = maxf(0.0, gracia - delta)
	tiempo_ajuste = maxf(0.0, tiempo_ajuste - delta)
	var p = jugador.punto()
	if huella.is_empty() or p.distance_to(huella.back()) > 0.15:
		huella.append(p)
		if huella.size() > 60:
			huella.pop_front()
	_ordenes(delta)
	_mover_gallinas(delta)
	_mover_trabajadores(delta)
	if terminado:
		return
	p = jugador.punto()
	if objeto != null and p.distance_to(objeto.punto()) < 0.7:
		objeto.visible = false
		objeto = null
		Game.carrera["revivir"] += 1
		_huevos()
		Sonido.efecto("recoger")
		hud.aviso("Objeto para revivir +1")
	var cercana = _gallina_cercana()
	if _junto_a_terminal():
		hud.pista("[Acción] Usar la computadora")
	elif cercana == null:
		hud.pista("")
	elif cercana.datos["estado"] == "obediente":
		hud.pista("[Acción] Desactivar su obediencia")
	else:
		hud.pista("[Acción] Revivir")
	if SALIDA.grow(0.1).has_point(p):
		_superar()


func al_actuar():
	if _junto_a_terminal():
		_usar_terminal()
		return
	var gallina = _gallina_cercana()
	if gallina == null:
		return
	if gallina.datos["estado"] == "obediente":
		gallina.datos["estado"] = "libre"
		gallina.tenir(Color.WHITE)
		Sonido.efecto("cacareo")
		hud.aviso("Kiu desactivó su obediencia")
	elif Game.carrera["revivir"] > 0:
		Game.carrera["revivir"] -= 1
		_huevos()
		gallina.datos["estado"] = "libre"
		gallina.cambiar("gallina")
		Sonido.efecto("revivir")
	else:
		hud.aviso("Necesitas un objeto para revivir")


func _gallina_cercana():
	for gallina in gallinas:
		var estado = gallina.datos["estado"]
		if (estado == "obediente" or estado == "caido") and cerca(jugador, gallina.punto(), 1.2):
			return gallina
	return null


func _mover_gallinas(delta):
	var turno = 0
	for gallina in gallinas:
		gallina.andando = false
		if gallina.datos["estado"] != "libre":
			continue
		turno += 1
		var atras = turno * 6
		if huella.size() > atras:
			var meta = huella[huella.size() - 1 - atras]
			if gallina.punto().distance_to(meta) > 0.05:
				gallina.andando = true
				acercar(gallina, meta, (velocidad + 0.5) * delta)


## Largo del cono de visión de los guardias.
func _vision() -> float:
	var radio = maxf(2.0, 3.5 - 0.4 * int(Game.carrera.get("sigilo", 0)))
	if tiempo_ajuste > 0.0:
		radio = maxf(1.5, radio + ajuste_vision)
	return radio


func _mover_trabajadores(delta):
	for t in trabajadores:
		var vigia = t.datos["vigia"]
		vigia.radio = _vision()
		if vigia.actualizar(delta, jugador.punto(), gracia <= 0.0) == "atrapado":
			_atrapado()
			return
		for gallina in gallinas:
			if gallina.datos["estado"] == "libre" and t.punto().distance_to(gallina.punto()) < 0.55:
				_caer(gallina)


func _caer(gallina):
	gallina.datos["estado"] = "caido"
	gallina.andando = false
	gallina.cambiar("ave_caida")
	gallina.animar_una_vez("ave_cayendo")
	Sonido.efecto("alerta")
	hud.aviso("Una compañera cayó. Puedes revivirla.")


func _atrapado():
	Sonido.efecto("perder")
	if Game.es_chill() or Game.carrera["vidas"] > 0:
		# «Ando chill»: los intentos no se gastan.
		if not Game.es_chill():
			Game.carrera["vidas"] -= 1
		jugador.colocar(INICIO)
		huella = []
		gracia = 2.5
		_cerrar_orden()
		for t in trabajadores:
			t.datos["vigia"].reiniciar(t.datos["origen"])
		for gallina in gallinas:
			if gallina.datos["estado"] == "libre":
				gallina.colocar(INICIO)
		if Game.es_chill():
			hud.aviso("¡Te atraparon! Sin estrés: otra vez.")
		else:
			hud.aviso("¡Te atraparon! Intentos restantes: %d" % Game.carrera["vidas"])
	else:
		terminado = true
		hud.quitar_orden()
		hud.pista("")
		if historia:
			hud.derrota("Te atraparon en %s." % T.ESTADOS[indice], "Reintentar sala", _reintentar)
			return
		Game.cerrar_carrera()
		var resumen = "Te atraparon en %s.\nPuntos: %d   Récord: %d" % [T.ESTADOS[indice], Game.carrera["puntos"], Game.mejor_puntaje]
		hud.derrota(resumen, "Nueva carrera", Game.nueva_carrera)


# ------------------------------------------------------------ terminal
func _armar_terminal():
	var corredor = CORREDORES[rng.randi_range(0, 2)]
	var x = rng.randf_range(2.0, 14.0)
	compu = actor("terminal", x, corredor)
	encerrada = actor("gallina", x + 1.6, corredor)
	encerrada.tenir(Color(0.55, 0.55, 0.65))
	encerrada.datos = {"estado": "encerrada"}
	gallinas.append(encerrada)
	barrotes = caja("jaula", x + 1.05, corredor - 0.45, 1.1, 0.9, 1.0, false, Color(1, 1, 1, 0.45))
	barrotes.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var semilla = 0
	if historia:
		tipo_compu = T.VIAJE[Game.viaje_sala]["compu"]
	else:
		var tipos = Computadoras.NOMBRES.keys()
		tipo_compu = tipos[rng.randi_range(0, tipos.size() - 1)]
		semilla = rng.randi()
	var nivel_compu = 2 + int(dureza / 5.0)
	if tipo_compu == "modulos":
		nivel_compu = 2 + int(dureza / 3.0)
	elif tipo_compu == "plataforma":
		nivel_compu = 1 + int(dureza / 4.0)
	terminal = Computadoras.crear(tipo_compu)
	hud.extra.add_child(terminal)
	terminal.preparar(nivel_compu, semilla)
	terminal.resuelto.connect(_abrir_jaula)
	terminal.cerrado.connect(_cerrar_terminal)


func _junto_a_terminal() -> bool:
	return not terminal.terminado and cerca(jugador, compu.punto(), 1.2)


## Mientras usas la computadora, el mundo se queda quieto.
func _usar_terminal():
	bloqueado = true
	hud.quitar_orden()
	hud.pista("")
	if tipo_compu == "plataforma":
		hud.tactil_encima(true)
	terminal.abrir()


func _cerrar_terminal():
	hud.tactil_encima(false)
	terminal.visible = false
	bloqueado = false
	gracia = maxf(gracia, 1.0)


func _abrir_jaula():
	_cerrar_terminal()
	barrotes.visible = false
	encerrada.datos["estado"] = "libre"
	encerrada.tenir(Color.WHITE)
	Sonido.efecto("cacareo")
	hud.aviso("¡Jaula abierta! Se une a Kiu.")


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
	elif p.distance_to(INICIO) < 2.0:
		_resolver(true)
	elif orden_tiempo <= 0.0:
		_resolver(false)
	ultima = p
	if orden_actual != "":
		var texto = T.ORDEN_QUIETOS if orden_actual == "quietos" else T.ORDEN_ENTRADA
		hud.orden(texto, orden_tiempo / orden_total)


func _dar_orden():
	var lejos = jugador.punto().distance_to(INICIO) > 3.5
	orden_actual = "entrada" if lejos and rng.randf() < 0.5 else "quietos"
	orden_total = 6.0 if orden_actual == "entrada" else 2.5
	orden_tiempo = orden_total
	ultima = jugador.punto()
	Sonido.efecto("alerta")


func _resolver(obedecio):
	if obedecio:
		Game.carrera["obedecio"] = Game.carrera.get("obedecio", 0) + 1
		if historia:
			Game.obedeciste += 1
		ajuste_vision = -0.8
		hud.aviso("Obedeciste: bajan la guardia un momento")
	else:
		Game.carrera["rebeldia"] += 1
		ajuste_vision = 0.8
		if historia:
			Game.desacataste += 1
			hud.aviso("Desacataste: ahora te buscan más")
		else:
			Game.carrera["puntos"] += 50
			hud.aviso("Desacataste: +50 puntos, pero te buscan más")
	tiempo_ajuste = 8.0
	_cerrar_orden()


func _cerrar_orden():
	orden_actual = ""
	proxima_orden = rng.randf_range(12.0, 18.0)
	hud.quitar_orden()


# ------------------------------------------------------------ fin de sala
func _superar():
	terminado = true
	hud.pista("")
	hud.quitar_orden()
	var contigo = 0
	for gallina in gallinas:
		if gallina.datos["estado"] == "libre":
			contigo += 1
	var ganados = 100 + 50 * contigo
	Game.carrera["puntos"] += ganados
	Sonido.efecto("checkpoint")
	hud.en_derrota = true  # evita que la pausa quite esta ventana
	if historia:
		_superar_historia()
		return
	if indice >= T.ESTADOS.size() - 1:
		Game.cerrar_carrera()
		var resumen = "Puntos: %d   Récord: %d" % [Game.carrera["puntos"], Game.mejor_puntaje]
		hud.modal("¡Llegaste a Sonora!", resumen,
			[["Nueva carrera", Game.nueva_carrera], ["Menú principal", hud._al_menu]])
		return
	var mejoras = T.MEJORAS.keys()
	mejoras.remove_at(rng.randi_range(0, mejoras.size() - 1))
	var botones = []
	for id in mejoras:
		botones.append([T.MEJORAS[id], _mejorar.bind(id)])
	var detalle = "+%d puntos (compañeras contigo: %d). Elige una mejora:" % [ganados, contigo]
	hud.modal("Pasaste %s" % T.ESTADOS[indice], detalle, botones)


func _superar_historia():
	var botones = [["Seguir", Game.siguiente], ["Menú principal", hud._al_menu]]
	if Game.viaje_sala >= T.VIAJE.size() - 1:
		hud.modal("¡Llegaste a %s!" % T.ESTADOS[indice], "Aquí termina el viaje.", botones)
		return
	Game.avanzar_viaje()
	var parada = T.ESTADOS[T.VIAJE[Game.viaje_sala]["estado"]]
	botones[0] = ["Seguir", _siguiente_sala]
	hud.modal("Pasaste %s" % T.ESTADOS[indice], "Siguiente parada: %s" % parada, botones)


func _siguiente_sala():
	Game.ir_a.emit("viaje")


func _mejorar(id):
	Game.carrera[id] += 1
	Game.carrera["indice"] += 1
	Game.ir_a.emit("ruta")
