extends "res://scripts/mundo/nivel.gd"
## Jefe final (final verdadero): Louis Z.
## 1. Hackea las 3 computadoras para bajar su escudo (esquiva las ondas de obediencia).
## 2. Acércate y patéalo 3 veces.
## Todos los números de la pelea están aquí arriba, para ajustarlos.

const Computadoras = preload("res://scripts/ui/computadoras.gd")

const INICIO = Vector2(9.0, 12.5)
const TRONO = Vector2(9.0, 3.0)
## Computadoras: qué puzzle tiene cada una, dónde está y su dificultad.
const COMPUTADORAS = [
	{"tipo": "modulos", "lugar": Vector2(2.0, 4.0), "nivel": 3},
	{"tipo": "mate", "lugar": Vector2(16.0, 4.0), "nivel": 3},
	{"tipo": "plataforma", "lugar": Vector2(14.0, 11.0), "nivel": 3},
]
## A dónde salta Ziegler después de la primera y la segunda patada.
const SALTOS = [Vector2(4.0, 9.0), Vector2(14.0, 3.0)]
const PATADAS = 3
const VIDAS = 3
const RADIO_ESCUDO = 2.2
const RADIO_ONDA = 1.4
const PAUSA_ONDAS = 3.2
const AVISO_ONDA = 1.2

var louis
var escudo
var maquinas = []
var pantallas = []
var hackeadas = []
var abierta = -1
var vidas = VIDAS
var patadas = 0
var gracia = 0.0
var proxima_onda = 3.0
var onda_tiempo = 0.0
var onda_total = 1.0
var onda_centro = Vector2.ZERO
var onda_borde = null
var onda_relleno = null


func construir():
	Sonido.tocar("jefe")
	cuarto("piso_concreto", 18, 14)
	for x in [5.0, 12.0]:
		for z in [6.0, 9.0]:
			caja("metal", x, z, 1.0, 1.0, 1.0)
	louis = actor("louis", TRONO.x, TRONO.y)
	rotulo("Louis Z.", TRONO.x, 2.6, TRONO.y)
	escudo = disco(RADIO_ESCUDO, Color(0.4, 0.8, 1.0, 0.3))
	escudo.position = Vector3(TRONO.x, 0.05, TRONO.y)
	jugador = actor("kiu%d" % Game.skin, INICIO.x, INICIO.y)

	for i in COMPUTADORAS.size():
		var dato = COMPUTADORAS[i]
		var lugar = dato["lugar"]
		maquinas.append(actor("terminal", lugar.x, lugar.y))
		rotulo(Computadoras.NOMBRES[dato["tipo"]], lugar.x, 1.6, lugar.y)
		var pantalla_compu = Computadoras.crear(dato["tipo"])
		hud.extra.add_child(pantalla_compu)
		pantalla_compu.preparar(dato["nivel"])
		pantalla_compu.resuelto.connect(_hackeada.bind(i))
		pantalla_compu.cerrado.connect(_cerrar_compu)
		pantallas.append(pantalla_compu)

	if Game.punto_control.has("hackeadas"):
		for i in Game.punto_control["hackeadas"]:
			_marcar(i)
		_revisar_escudo()
		_objetivo()
	else:
		_intro()


func _intro():
	await hablar(T.JEFE_INTRO)
	checkpoint({"hackeadas": []})
	_objetivo()


func _objetivo():
	if _sin_escudo():
		hud.objetivo("¡El escudo cayó! Patea a Ziegler (%d de %d)." % [patadas, PATADAS])
	else:
		hud.objetivo("Hackea las computadoras para bajar su escudo (%d de %d)." % [hackeadas.size(), COMPUTADORAS.size()])


func texto_contadores() -> String:
	return "Intentos: %d\nObedeciste: %d  Desacataste: %d" % [vidas, Game.obedeciste, Game.desacataste]


func _sin_escudo() -> bool:
	return hackeadas.size() >= COMPUTADORAS.size()


func actualizar(delta):
	if bloqueado:
		return
	gracia = maxf(0.0, gracia - delta)
	jugador.tenir(Color(1.0, 0.5, 0.5) if gracia > 0.0 else Color.WHITE)
	louis.mirar(jugador.position.x - louis.position.x)
	if not _sin_escudo():
		_empujar()
	_ondas(delta)
	if terminado:
		return
	var i = _compu_cercana()
	if i >= 0:
		hud.pista("[Acción] Hackear: " + Computadoras.NOMBRES[COMPUTADORAS[i]["tipo"]])
	elif _sin_escudo() and cerca(jugador, louis.punto(), 1.4):
		hud.pista("[Acción] Patear a Ziegler")
	elif not _sin_escudo() and cerca(jugador, louis.punto(), RADIO_ESCUDO + 0.2):
		hud.pista("Su escudo no te deja pasar")
	else:
		hud.pista("")


## El escudo regresa a Kiu a la orilla.
func _empujar():
	var separacion = jugador.punto() - louis.punto()
	if separacion.length() < RADIO_ESCUDO and separacion.length() > 0.01:
		jugador.colocar(louis.punto() + separacion.normalized() * RADIO_ESCUDO)


func al_actuar():
	var i = _compu_cercana()
	if i >= 0:
		_abrir_compu(i)
	elif _sin_escudo() and cerca(jugador, louis.punto(), 1.4):
		_patear()


func _compu_cercana() -> int:
	for i in maquinas.size():
		if not hackeadas.has(i) and cerca(jugador, maquinas[i].punto(), 1.2):
			return i
	return -1


# ------------------------------------------------------------ computadoras
## Mientras usas una computadora, la pelea se queda quieta.
func _abrir_compu(i):
	abierta = i
	bloqueado = true
	_quitar_onda()
	hud.pista("")
	if COMPUTADORAS[i]["tipo"] == "plataforma":
		hud.tactil_encima(true)
	pantallas[i].abrir()


func _cerrar_compu():
	hud.tactil_encima(false)
	if abierta >= 0:
		pantallas[abierta].visible = false
	abierta = -1
	bloqueado = false
	gracia = maxf(gracia, 1.0)
	proxima_onda = _pausa_ondas()


func _hackeada(i):
	_cerrar_compu()
	_marcar(i)
	Sonido.efecto("cacareo")
	checkpoint({"hackeadas": hackeadas})
	_revisar_escudo()
	if _sin_escudo():
		hud.aviso("¡Escudo desactivado!")
	_objetivo()


func _marcar(i):
	if not hackeadas.has(i):
		hackeadas.append(i)
	maquinas[i].tenir(Color(0.4, 1.0, 0.5))


func _revisar_escudo():
	escudo.visible = not _sin_escudo()


# ------------------------------------------------------------ ondas
## Cada computadora hackeada (y cada patada) hace que ataque más seguido.
func _pausa_ondas() -> float:
	return maxf(1.2, PAUSA_ONDAS - 0.45 * (hackeadas.size() + patadas))


func _ondas(delta):
	if onda_borde == null:
		louis.andando = false
		proxima_onda -= delta
		if proxima_onda <= 0.0:
			_lanzar_onda()
		return
	louis.andando = true
	onda_tiempo -= delta
	var avance = clampf(1.0 - onda_tiempo / onda_total, 0.05, 1.0)
	onda_relleno.scale = Vector3(avance, 1.0, avance)
	if onda_tiempo <= 0.0:
		var alcanzado = jugador.punto().distance_to(onda_centro) < RADIO_ONDA
		_quitar_onda()
		proxima_onda = _pausa_ondas()
		if alcanzado and gracia <= 0.0:
			_golpeado()


## La onda marca el piso donde está Kiu: cuando se llena el círculo, golpea.
func _lanzar_onda():
	onda_centro = jugador.punto()
	onda_total = maxf(0.8, AVISO_ONDA - 0.08 * (hackeadas.size() + patadas))
	onda_tiempo = onda_total
	onda_borde = disco(RADIO_ONDA, Color(1.0, 0.2, 0.3, 0.22))
	onda_borde.position = Vector3(onda_centro.x, 0.06, onda_centro.y)
	onda_relleno = disco(RADIO_ONDA, Color(1.0, 0.2, 0.3, 0.5))
	onda_relleno.position = Vector3(onda_centro.x, 0.08, onda_centro.y)
	onda_relleno.scale = Vector3(0.05, 1.0, 0.05)
	Sonido.efecto("alerta")


func _quitar_onda():
	if onda_borde != null:
		onda_borde.queue_free()
		onda_relleno.queue_free()
		onda_borde = null
		onda_relleno = null


func _golpeado():
	vidas -= 1
	gracia = 1.0
	Sonido.efecto("perder")
	if vidas <= 0:
		loss(T.JEFE_DERROTA)
	else:
		hud.aviso("¡Te alcanzó la onda! Intentos: %d" % vidas)


# ------------------------------------------------------------ patadas
func _patear():
	patadas += 1
	Sonido.efecto("cacareo")
	_quitar_onda()
	if patadas >= PATADAS:
		_derrotar()
		return
	var destino = SALTOS[(patadas - 1) % SALTOS.size()]
	louis.colocar(destino)
	proxima_onda = 1.5
	hud.aviso("¡Patada! Ziegler huye.")
	_objetivo()


func _derrotar():
	bloqueado = true
	hud.pista("")
	jugador.tenir(Color.WHITE)
	louis.tenir(Color(1.0, 0.4, 0.4))
	louis.andando = false
	await hablar(T.JEFE_FIN)
	Game.final_tipo = "true"
	Game.true_completado = true
	ganar()
