extends "res://scripts/mundo/nivel.gd"
## Kiu en el camino: chats, tutorial del cacareo, app QWays y herramienta de picotazo.
## Etapas: 1 camina, 2 llega Pepe, 3 tutorial de Camila, 4 buscar herramienta, 5 elegir destino.
## A las casetas se puede entrar: su interior se diseña en el editor.
## Las gallinas que liberes adentro salen contigo y te siguen por el camino.

const Reloj = preload("res://scripts/ui/reloj.gd")
const Guia = preload("res://scripts/ui/guia.gd")
const Historia = preload("res://scripts/mapas/historia.gd")
const Formato = preload("res://scripts/mapas/formato.gd")
const Caseta = preload("res://scripts/mundo/caseta.gd")
## Qué tan cerca de la puerta (a los lados y desde la orilla) se puede entrar.
const PUERTA_ANCHO = 1.2
const PUERTA_FONDO = 1.4
## Tamaño de las casetas del camino, en casillas.
const CASETA_ANCHO = 3.0
const CASETA_ALTO = 4.0
const CASETA_PROFUNDIDAD = 2.0

var reloj
var reloj_guia
var herramienta
var etapa = 0
var recorrido = 0.0
var anterior = Vector2.ZERO
## Lo que traigas de adentro de las casetas.
var llaves = 0
var revivir = 0
## Las gallinas que vienen contigo: sus claves y sus muñecos.
var parvada = []
var aves = []
var huella = []


func construir():
	Sonido.tocar("granja")
	ancho = 22.0
	largo = 13.0
	piso("piso_pasto", -6, -4, 34, 21)
	piso("camino", -6, 5.2, 34, 2.6, 0.01)
	for p in [Vector2(5, 2), Vector2(11, 9.5), Vector2(15, 2.5), Vector2(3, 10), Vector2(18, 9)]:
		caja("heno", p.x, p.y, 1.6, 1.0, 0.8)
	for caseta in Historia.de_pantalla("reloj"):
		var puerta: Vector2 = caseta["lugar"]
		var edificio = Caseta.new()
		add_child(edificio)
		edificio.preparar(Rect2(puerta.x - CASETA_ANCHO / 2.0, puerta.y - CASETA_PROFUNDIDAD,
			CASETA_ANCHO, CASETA_PROFUNDIDAD), CASETA_ALTO)
		var marca = disco(0.5, Color(0.4, 0.65, 1.0, 0.4))
		marca.position = Vector3(puerta.x, 0.03, puerta.y + 0.35)
	jugador = actor("kiu%d" % Game.skin, 2.5, 6.5)
	# Si vienes saliendo de una caseta, apareces en su puerta.
	if Game.punto_control.has("posicion"):
		jugador.colocar(Game.punto_control["posicion"])
		recorrido = Game.punto_control["recorrido"]
	velocidad = 3.4 + float(Game.parametros.get("alimento", 5)) * 0.16
	herramienta = actor("picotazo", 19.5, 2.0)
	herramienta.visible = false
	anterior = jugador.punto()

	reloj = Reloj.new()
	reloj.hud = hud
	hud.extra.add_child(reloj)
	reloj.visible = false
	reloj.elegido.connect(_en_reloj)
	reloj.pide_cerrar.connect(_cerrar_reloj)

	reloj_guia = Guia.new()
	reloj_guia.alignment = BoxContainer.ALIGNMENT_END
	hud.raiz.add_child(reloj_guia)
	hud.raiz.move_child(reloj_guia, hud.extra.get_index())
	UI.anclar(reloj_guia, [1.0, 0.0, 1.0, 0.0], [-170, 8, -44, 28])
	reloj_guia.poner([["X", "Reloj"]])
	reloj_guia.visible = false
	hud.inventario.activar()
	if not Game.mochila.is_empty():
		llaves = Game.mochila["llaves"]
		revivir = Game.mochila["revivir"]
		parvada = Game.mochila.get("parvada", []).duplicate()
		Game.mochila = {}
	for _clave in parvada:
		aves.append(actor("gallina", jugador.punto().x, jugador.punto().y))
	hud.inventario.fijar("llave", "llave_0", llaves)
	hud.inventario.fijar("huevo", "revivir_0", revivir)

	etapa = int(Game.punto_control.get("etapa", 0))
	if etapa < 5:
		Game.tiene_picotazo = false
	if etapa >= 1:
		hud.inventario.poner("reloj", "reloj_0")
	if etapa >= 5:
		hud.inventario.poner("picotazo", "picotazo_0")
	if etapa >= 4:
		reloj_guia.visible = true
		herramienta.visible = etapa == 4
		_objetivo_final()
	elif etapa == 2:
		hud.objetivo("El reloj todavía no responde. Sigue moviéndote.")
	elif etapa == 1:
		hud.objetivo("Camina por el camino.")
	else:
		_inicio()


func _inicio():
	jugador.gesto("duda")
	hud.inventario.poner("reloj", "reloj_0")
	await hablar([["Narración", T.PERDIDO]])
	etapa = 1
	hud.objetivo("Camina por el camino.")


func _mensaje_pepe():
	etapa = 2
	recorrido = 0.0
	Sonido.efecto("mensaje")
	var lineas = []
	for l in T.CHAT_PEPE:
		lineas.append(["Chat: Pepe", l])
	await hablar(lineas)
	recorrido = 0.0
	hud.objetivo("El reloj todavía no responde. Sigue moviéndote.")


func _mensaje_camila():
	etapa = 3
	Sonido.efecto("mensaje")
	var lineas = []
	for l in T.CHAT_CAMILA:
		lineas.append(["Chat: Camila", l])
	await hablar(lineas)
	bloqueado = true
	hud.objetivo("")
	hud.tactil_encima(true)
	reloj.abrir("apps", false)


func _en_reloj(id):
	if etapa == 3:
		if id == "qways":
			etapa = 4
			reloj.abrir("mapa", false)
			Sonido.efecto("mensaje")
			await hablar([["Chat: Camila", T.CHAT_CAMILA_2]])
			_cerrar_reloj()
			herramienta.visible = true
			reloj_guia.visible = true
			checkpoint({"etapa": 4})
			_objetivo_final()
		else:
			reloj.aviso("Camila te pidió abrir QWays.")
		return
	if id == "qways":
		reloj.abrir("mapa")
	elif id == "Obregón":
		Sonido.efecto("revivir")
		ganar()
	elif T.DESTINOS.has(id):
		reloj.aviso("Ese no es tu destino.")
	else:
		reloj.aviso("Esa app no hace nada todavía.")


func _objetivo_final():
	if etapa == 4:
		hud.objetivo("Abre el reloj y marca Obregón en QWays. Hay una herramienta en el mapa.")
	else:
		hud.objetivo("Abre el reloj y marca Obregón en QWays.")


func _abrir_reloj():
	bloqueado = true
	hud.pista("")
	hud.tactil_encima(true)
	Sonido.efecto("boton")
	reloj.abrir("apps")


func _cerrar_reloj():
	reloj.visible = false
	hud.tactil_encima(false)
	bloqueado = false


## En fila detrás de Kiu, como en los mapas del editor.
func _mover_aves(delta):
	var p = jugador.punto()
	if huella.is_empty() or p.distance_to(huella.back()) > 0.15:
		huella.append(p)
		if huella.size() > 240:
			huella.pop_front()
	for turno in aves.size():
		var ave = aves[turno]
		ave.andando = false
		var atras = (turno + 1) * 6
		if huella.size() > atras:
			var meta = huella[huella.size() - 1 - atras]
			if ave.punto().distance_to(meta) > 0.05:
				ave.andando = true
				acercar(ave, meta, (velocidad + 0.5) * delta)


func actualizar(delta):
	_mover_aves(delta)
	if etapa >= 4 and Input.is_action_just_pressed("kk_extra"):
		_abrir_reloj()
		return
	var p = jugador.punto()
	recorrido += p.distance_to(anterior)
	anterior = p
	hud.pista("")
	if etapa == 1 and recorrido > 3.0:
		_mensaje_pepe()
	elif etapa == 2 and recorrido > 3.5:
		_mensaje_camila()
	elif etapa == 4 and cerca(jugador, herramienta.punto()):
		hud.pista("[Acción] Tomar la herramienta")
	elif not _caseta_cercana().is_empty():
		hud.pista("[Acción] Entrar a la caseta")


func al_actuar():
	if etapa == 4 and cerca(jugador, herramienta.punto()):
		etapa = 5
		Game.tiene_picotazo = true
		herramienta.visible = false
		hud.inventario.poner("picotazo", "picotazo_0")
		jugador.gesto("feliz")
		Sonido.efecto("recoger")
		checkpoint({"etapa": 5})
		hud.aviso("¡Herramienta de picotazo! En el reloj, el botón 3 activa la cruceta.", 3.5)
		_objetivo_final()
		return
	var caseta = _caseta_cercana()
	if not caseta.is_empty():
		_entrar_caseta(caseta)


func _caseta_cercana() -> Dictionary:
	var p = jugador.punto()
	for caseta in Historia.de_pantalla("reloj"):
		if absf(p.x - caseta["lugar"].x) < PUERTA_ANCHO and p.y < PUERTA_FONDO:
			return caseta
	return {}


func _entrar_caseta(caseta):
	var interior = Historia.interior(caseta["id"])
	var fallas = Formato.revisar(interior, true)["errores"]
	if not fallas.is_empty():
		hud.aviso("Esa caseta tiene un error: " + fallas[0], 3.5)
		return
	terminado = true
	hud.pista("")
	Sonido.efecto("boton")
	Game.entrar_caseta_historia(interior, caseta["id"], {"etapa": etapa, "posicion": jugador.punto(),
		"recorrido": recorrido, "llaves": llaves, "revivir": revivir, "parvada": parvada})
