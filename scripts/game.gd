extends Node
## Estado global: campaña, checkpoints, roguelite, guardado y controles.

signal ir_a(pantalla)

const Formato = preload("res://scripts/mapas/formato.gd")
const RUTA_GUARDADO = "user://kiu_save.cfg"
const CAMPANA = ["formulario", "cine_nacimiento", "cine_camila", "cap4", "cap5",
	"cap6_camila", "cap6_pepe", "reloj", "cine_destino", "viaje", "sinaloa", "jefe", "final"]
## Versión del juego (sale en el menú). 1.0 será el juego completo.
const VERSION = "0.10.0"
## Los controles del juego: acción -> [nombre, teclas, botones, eje, sentido].
## Teclas y botones se pueden cambiar en Opciones > Controles; esto es lo de fábrica.
const CONTROLES = {
	"kk_izq": ["Izquierda", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0],
	"kk_der": ["Derecha", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0],
	"kk_arriba": ["Arriba", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP], JOY_AXIS_LEFT_Y, -1.0],
	"kk_abajo": ["Abajo", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], JOY_AXIS_LEFT_Y, 1.0],
	# Los tres botones del juego: A (botón 1), B (botón 2) y el botón 3.
	"kk_accion": ["A (aceptar)", [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_J], [JOY_BUTTON_A], -1, 0.0],
	"kk_b": ["B (volver)", [KEY_F, KEY_BACKSPACE, KEY_K, KEY_B], [JOY_BUTTON_B], -1, 0.0],
	"kk_extra": ["Botón 3", [KEY_Q, KEY_L], [JOY_BUTTON_X, JOY_BUTTON_Y], -1, 0.0],
	"kk_pausa": ["Pausa", [KEY_ESCAPE, KEY_P], [JOY_BUTTON_START], -1, 0.0],
}
## Del mando solo se cambian estos (el movimiento es la cruceta y el stick).
const BOTONES_CAMBIABLES = ["kk_accion", "kk_b", "kk_extra", "kk_pausa"]
const NOMBRES_BOTON = ["A", "B", "X", "Y", "Atrás", "Guía", "Start", "L3", "R3", "LB", "RB"]
const NOMBRES_TECLA = {KEY_SPACE: "Espacio", KEY_ENTER: "Enter", KEY_KP_ENTER: "Enter (num.)",
	KEY_BACKSPACE: "Retroceso", KEY_ESCAPE: "Esc", KEY_LEFT: "Flecha izq.", KEY_RIGHT: "Flecha der.",
	KEY_UP: "Flecha arriba", KEY_DOWN: "Flecha abajo", KEY_TAB: "Tab", KEY_SHIFT: "Shift",
	KEY_CTRL: "Ctrl", KEY_ALT: "Alt"}
## Tamaños de ventana que se pueden elegir (el juego se dibuja a 640 x 360 y se estira).
const TAMANOS_VENTANA = [Vector2i(640, 360), Vector2i(960, 540), Vector2i(1280, 720),
	Vector2i(1600, 900), Vector2i(1920, 1080)]
const TAM_POR_OMISION = 2
## Velocidad del texto: [nombre, letras por segundo].
const VELOCIDADES_TEXTO = [["Lenta", 20.0], ["Normal", 36.0], ["Rápida", 60.0], ["Instantánea", 1000.0]]
## Capítulos de la campaña donde se puede guardar rápido (los que tienen checkpoints).
const CAPITULOS_RAPIDO = ["cap4", "cap5", "cap6_camila", "cap6_pepe", "reloj", "jefe"]
## Dispositivo de los eventos de "mouse" que en realidad son un dedo en la pantalla.
const DEDO_EMULADO = -1

var pantalla = "menu"
var modo = "campana"
var paso = 0
var progreso = 0
var parametros = {"sexo": "hembra", "rol": "ponedora", "personalidad": "protectora",
	"obediencia": 5, "alimento": 5}
var obedeciste = 0
var desacataste = 0
var tiene_picotazo = false
var punto_control = {}
## Marcas de los guiones ("+ nombre") y cuántas veces has platicado con cada quien.
## Duran lo que dura el mapa o el capítulo (casetas incluidas).
var marcas = {}
var visitas = {}
## Contadores al empezar el nivel actual (es lo que se guarda en disco).
var inicio_nivel = {"obedeciste": 0, "desacataste": 0, "picotazo": false}
var carrera = {}
## Historia: sala actual del viaje, finales conseguidos y cuál se acaba de ver.
var viaje_sala = 0
var any_completado = false
var true_completado = false
var final_tipo = "true"
## Pruebas (solo al correr desde el editor): nada de esto se guarda.
var en_prueba = false
var abrir_todo = false
var mejor_puntaje = 0
var skin = 0
var volumen_musica = 0.8
var volumen_sfx = 0.9
## Controles táctiles: "auto" (si hay pantalla táctil), "si" o "no". Con "si" en una
## compu, el mouse hace de dedo.
var tactil_modo = "auto"
var tactil = false
var vector_tactil = Vector2.ZERO
var pantalla_completa = false
var tam_ventana = TAM_POR_OMISION
var velocidad_texto = 1
## Teclas y botones que cambiaste: acción -> lista. Lo que no esté aquí usa los de fábrica.
var teclas_propias = {}
var botones_propios = {}
## Guardado rápido (uno solo): {"paso", "punto", "usado"}. Guarda tu último checkpoint.
## Se puede cargar una sola vez; la segunda, el capítulo empieza de nuevo.
var rapido = {}
## true cuando hubo un checkpoint nuevo desde el último guardado o carga rápida.
var rapido_listo = true
var rapido_ref = {}
## true si "punto_control" es un checkpoint de verdad (y no solo los contadores).
var punto_real = false
## true mientras lo último que se usó fue un control (para los iconos de botones).
var con_mando = false
## Letras que sirven en los menús pero no en el editor (ahí se escriben).
var teclas_menu = []
## Mapas propios: el que se está jugando, de dónde viene ("historia", "suelto" o "editor")
## y los que faltan antes del siguiente capítulo.
var mapa_datos = {}
## La computadora que el editor mandó a probar al laboratorio.
var compu_prueba = {}
var mapa_origen = "suelto"
var mapas_pendientes = []
## Casetas: los mapas de afuera mientras estás dentro de una [{"mapa", "estado", "puerta"}].
var pila = []
## Lo que cambiaste en cada interior, para encontrarlo igual si vuelves a entrar.
var interiores = {}
## Llaves, huevos y gallinas que pasan de un mapa a otro por la puerta.
var mochila = {}
## true: acabas de cruzar una puerta y el mapa debe guardar un punto de control.
var llegando = false
## Lo que el editor de mapas tenía abierto (para regresar después de probar).
var editor_estado = {}
var editor_abrir = ""


func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_sin_raton)
	_crear_controles()
	cargar()
	aplicar_tactil()
	if pantalla_completa or tam_ventana != TAM_POR_OMISION:
		aplicar_pantalla()


# ------------------------------------------------------------------ controles
func _crear_controles():
	aplicar_controles()
	# Menús con control: asegura A para aceptar, B para volver y la cruceta para moverse.
	_accion("ui_accept", [], [JOY_BUTTON_A])
	_accion("ui_cancel", [], [JOY_BUTTON_B])
	_accion("ui_up", [], [JOY_BUTTON_DPAD_UP])
	_accion("ui_down", [], [JOY_BUTTON_DPAD_DOWN])
	_accion("ui_left", [], [JOY_BUTTON_DPAD_LEFT])
	_accion("ui_right", [], [JOY_BUTTON_DPAD_RIGHT])
	for par in [["ui_accept", KEY_E], ["ui_accept", KEY_J], ["ui_cancel", KEY_F],
			["ui_cancel", KEY_K], ["ui_cancel", KEY_B], ["ui_cancel", KEY_BACKSPACE],
			["ui_up", KEY_W], ["ui_down", KEY_S], ["ui_left", KEY_A], ["ui_right", KEY_D]]:
		var ev = InputEventKey.new()
		ev.device = -1
		ev.physical_keycode = par[1]
		teclas_menu.append([par[0], ev])
	usar_pantalla(pantalla)


## Pone en el InputMap las teclas y botones que toca (los de fábrica o los tuyos).
## Esc siempre pausa, aunque cambies la tecla de pausa.
func aplicar_controles():
	for accion in CONTROLES:
		var dato = CONTROLES[accion]
		var teclas = teclas_de(accion)
		if accion == "kk_pausa" and not teclas.has(KEY_ESCAPE):
			teclas = teclas + [KEY_ESCAPE]
		if InputMap.has_action(accion):
			InputMap.action_erase_events(accion)
		_accion(accion, teclas, botones_de(accion), dato[3], dato[4])


func teclas_de(accion) -> Array:
	return teclas_propias.get(accion, CONTROLES[accion][1])


func botones_de(accion) -> Array:
	return botones_propios.get(accion, CONTROLES[accion][2])


func nombre_tecla(codigo) -> String:
	if NOMBRES_TECLA.has(codigo):
		return NOMBRES_TECLA[codigo]
	return OS.get_keycode_string(codigo)


func nombre_boton(indice) -> String:
	if indice >= 0 and indice < NOMBRES_BOTON.size():
		return NOMBRES_BOTON[indice]
	return "Botón %d" % indice


## Las teclas de una acción en una frase: "E, Espacio o Enter".
func nombres_de(accion, maximo = 3) -> String:
	var nombres = PackedStringArray()
	for tecla in teclas_de(accion):
		if nombres.size() >= maximo:
			break
		nombres.append(nombre_tecla(tecla))
	if nombres.is_empty():
		return "sin tecla"
	if nombres.size() == 1:
		return nombres[0]
	var ultima = nombres[nombres.size() - 1]
	nombres.remove_at(nombres.size() - 1)
	return "%s o %s" % [", ".join(nombres), ultima]


## Los botones del mando de una acción: "A" o "X, Y".
func nombres_boton_de(accion) -> String:
	var nombres = PackedStringArray()
	for boton in botones_de(accion):
		nombres.append(nombre_boton(boton))
	if nombres.is_empty():
		return "sin botón"
	return ", ".join(nombres)


## Los controles, tal como salen en la pausa y en Opciones.
func ayuda_controles() -> String:
	var mover = "WASD / flechas"
	for accion in ["kk_izq", "kk_der", "kk_arriba", "kk_abajo"]:
		if teclas_propias.has(accion):
			mover = "%s, %s, %s, %s" % [nombres_de("kk_izq", 1), nombres_de("kk_der", 1),
				nombres_de("kk_arriba", 1), nombres_de("kk_abajo", 1)]
			break
	return "Mover: %s / cruceta / stick\nA: %s\nB: %s\nBotón 3 (X en control): %s" % [
		mover, nombres_de("kk_accion", 3), nombres_de("kk_b", 2), nombres_de("kk_extra", 1)]


## Esa tecla pasa a ser de la acción. Si otra la tenía, se la quita; si se queda sin
## teclas, recibe las que tú tenías (se intercambian).
func poner_tecla(accion, tecla):
	var anterior = teclas_de(accion)
	for otra in CONTROLES:
		if otra == accion:
			continue
		var lista = teclas_de(otra)
		if lista.has(tecla):
			var nueva = lista.duplicate()
			nueva.erase(tecla)
			if nueva.is_empty():
				nueva = anterior.duplicate()
			teclas_propias[otra] = nueva
	teclas_propias[accion] = [tecla]
	aplicar_controles()
	guardar_ajustes()


func poner_boton(accion, boton):
	var anterior = botones_de(accion)
	for otra in BOTONES_CAMBIABLES:
		if otra == accion:
			continue
		var lista = botones_de(otra)
		if lista.has(boton):
			var nueva = lista.duplicate()
			nueva.erase(boton)
			if nueva.is_empty():
				nueva = anterior.duplicate()
			botones_propios[otra] = nueva
	botones_propios[accion] = [boton]
	aplicar_controles()
	guardar_ajustes()


func restablecer_teclas():
	teclas_propias = {}
	aplicar_controles()
	guardar_ajustes()


func restablecer_botones():
	botones_propios = {}
	aplicar_controles()
	guardar_ajustes()


func _accion(nombre, teclas, botones, eje = -1, sentido = 0.0):
	if not InputMap.has_action(nombre):
		InputMap.add_action(nombre, 0.3)
	for tecla in teclas:
		var ev = InputEventKey.new()
		ev.device = -1
		ev.physical_keycode = tecla
		InputMap.action_add_event(nombre, ev)
	for boton in botones:
		var jb = InputEventJoypadButton.new()
		jb.device = -1
		jb.button_index = boton
		InputMap.action_add_event(nombre, jb)
	if eje >= 0:
		var jm = InputEventJoypadMotion.new()
		jm.device = -1
		jm.axis = eje
		jm.axis_value = sentido
		InputMap.action_add_event(nombre, jm)


## La pantalla actual decide si hay mouse: solo el editor de mapas lo usa.
func usar_pantalla(id):
	pantalla = id
	var editor = id == "editor"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if (editor or tactil) else Input.MOUSE_MODE_HIDDEN
	for par in teclas_menu:
		var puesta = InputMap.action_has_event(par[0], par[1])
		if editor and puesta:
			InputMap.action_erase_event(par[0], par[1])
		elif not editor and not puesta:
			InputMap.action_add_event(par[0], par[1])


func _input(event):
	# F11: pantalla completa, en cualquier pantalla.
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		alternar_pantalla_completa()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		con_mando = true
	elif event is InputEventKey:
		con_mando = false
	elif event is InputEventMouse and pantalla != "editor" and not tactil and event.device != DEDO_EMULADO:
		# El mouse no hace nada en el juego (salvo con controles táctiles: ahí es un dedo).
		# Los toques en pantalla sí pasan.
		get_viewport().set_input_as_handled()


## Fuera del editor, los botones no se iluminan con el mouse. Godot calcula el
## "encima" aunque el clic se descarte, así que se apaga en cada botón: se ven
## igual con el mouse encima y, sin pantalla táctil, ni siquiera lo detectan.
func _sin_raton(nodo: Node):
	if not (nodo is BaseButton) or pantalla == "editor":
		return
	nodo.add_theme_stylebox_override("hover", nodo.get_theme_stylebox("normal"))
	nodo.add_theme_color_override("font_hover_color", nodo.get_theme_color("font_color"))
	if not tactil:
		nodo.mouse_filter = Control.MOUSE_FILTER_IGNORE


# ------------------------------------------------------------------ campaña
func nueva_campana():
	modo = "campana"
	paso = 0
	progreso = 0
	obedeciste = 0
	desacataste = 0
	tiene_picotazo = false
	_sin_punto()
	viaje_sala = 0
	mapas_pendientes = []
	_olvidar_casetas()
	_olvidar_rapido()
	_marcar_inicio()
	guardar()
	ir_a.emit(CAMPANA[0])


func continuar_campana():
	modo = "campana"
	paso = clampi(progreso, 0, CAMPANA.size() - 1)
	_sin_punto()
	obedeciste = inicio_nivel["obedeciste"]
	desacataste = inicio_nivel["desacataste"]
	tiene_picotazo = inicio_nivel["picotazo"]
	_olvidar_casetas()
	_cargar_rapido()
	_seguir_campana()


func siguiente():
	var terminada = CAMPANA[clampi(paso, 0, CAMPANA.size() - 1)]
	paso += 1
	_sin_punto()
	if paso >= CAMPANA.size():
		ir_a.emit("menu")
		return
	progreso = paso
	mapas_pendientes = []
	_olvidar_casetas()
	_olvidar_rapido()
	if not en_prueba:
		mapas_pendientes = Formato.de_momento(terminada)
	_marcar_inicio()
	guardar()
	_seguir_campana()


## Primero los mapas propios que tocan en este momento; luego el capítulo.
func _seguir_campana():
	while not mapas_pendientes.is_empty():
		var datos = Formato.leer(mapas_pendientes[0])
		if not datos.is_empty():
			abrir_mapa(datos, "historia")
			return
		mapas_pendientes.pop_front()
	ir_a.emit(CAMPANA[paso])


# ------------------------------------------------------------------ mapas propios
func abrir_mapa(datos, origen):
	mapa_datos = datos
	mapa_origen = origen
	_sin_punto()
	_olvidar_casetas()
	ir_a.emit("mapa")


func _olvidar_casetas():
	pila = []
	interiores = {}
	mochila = {}
	llegando = false


## Cada caseta se identifica por las puertas que cruzaste para llegar.
func lugar_actual() -> String:
	var puertas = PackedStringArray()
	for afuera in pila:
		puertas.append(afuera["puerta"])
	return "/".join(puertas)


## Entrar a una caseta. estado: cómo se queda el mapa de afuera.
func entrar_caseta(interior: Dictionary, puerta: String, estado: Dictionary):
	pila.append({"mapa": mapa_datos, "estado": estado, "puerta": puerta})
	mapa_datos = interior
	_cruzar(interiores.get(lugar_actual(), {}), estado)


## Entrar a una caseta de un nivel de la historia (ver mapas/historia.gd).
func entrar_caseta_historia(interior: Dictionary, id: String, estado: Dictionary):
	mapa_origen = "historia"
	pila = [{"mapa": {}, "estado": estado, "puerta": id, "volver": pantalla}]
	mapa_datos = interior
	_cruzar(interiores.get(lugar_actual(), {}), estado)


## Salir de la caseta. estado: cómo se queda el interior.
func salir_caseta(estado: Dictionary):
	if pila.is_empty():
		return
	interiores[lugar_actual()] = estado
	var afuera = pila.pop_back()
	mapa_datos = afuera["mapa"]
	_cruzar(afuera["estado"], estado, afuera.get("volver", "mapa"))


func _cruzar(destino: Dictionary, vengo: Dictionary, a_donde = "mapa"):
	# Lo que cruza contigo: llaves, huevos y las gallinas que te siguen.
	mochila = {"llaves": vengo.get("llaves", 0), "revivir": vengo.get("revivir", 0),
		"parvada": vengo.get("parvada", []).duplicate()}
	punto_control = destino.duplicate(true)
	punto_real = not punto_control.is_empty()
	if not punto_control.is_empty():
		# Los contadores de la historia no regresan en el tiempo.
		punto_control["obedeciste"] = obedeciste
		punto_control["desacataste"] = desacataste
		punto_control["picotazo"] = tiene_picotazo
		punto_control["marcas"] = marcas.duplicate()
		punto_control["visitas"] = visitas.duplicate()
	llegando = a_donde == "mapa"
	ir_a.emit(a_donde)


## Se pasó un mapa propio que estaba dentro de la historia.
func mapa_ganado():
	if not mapas_pendientes.is_empty():
		mapas_pendientes.pop_front()
	_sin_punto()
	_marcar_inicio()
	guardar()
	_seguir_campana()


## Probar desde el editor: nada de esto se guarda en la partida.
func probar_mapa(datos):
	en_prueba = true
	abrir_mapa(datos, "editor")


## A dónde lleva el botón de salir de la pausa.
func destino_salir() -> String:
	if pantalla == "mapa" and mapa_origen == "editor":
		return "editor"
	return "menu"


## checkpoint(): guarda un punto de control en el estado actual del nivel.
func checkpoint(estado, con_sonido = true):
	punto_control = estado.duplicate(true)
	punto_control["obedeciste"] = obedeciste
	punto_control["desacataste"] = desacataste
	punto_control["picotazo"] = tiene_picotazo
	punto_control["marcas"] = marcas.duplicate()
	punto_control["visitas"] = visitas.duplicate()
	punto_real = true
	# Un checkpoint distinto al del último guardado rápido cuenta como avance.
	if punto_control != rapido_ref:
		rapido_listo = true
	if con_sonido:
		Sonido.efecto("checkpoint")


## Si un nivel empieza sin checkpoint, recuerda los contadores iniciales.
func asegurar_base():
	if punto_control.is_empty():
		punto_control = {"obedeciste": obedeciste, "desacataste": desacataste,
			"picotazo": tiene_picotazo, "marcas": marcas.duplicate(),
			"visitas": visitas.duplicate()}


## Parte de loss(): regresa los contadores al último checkpoint.
func restaurar_contadores():
	if punto_control.has("obedeciste"):
		obedeciste = punto_control["obedeciste"]
		desacataste = punto_control["desacataste"]
		tiene_picotazo = punto_control["picotazo"]
	if punto_control.has("marcas"):
		marcas = punto_control["marcas"].duplicate()
		visitas = punto_control["visitas"].duplicate()


## Se empieza un nivel desde cero: sin punto de control, marcas ni visitas.
func _sin_punto():
	punto_control = {}
	punto_real = false
	marcas = {}
	visitas = {}


func _marcar_inicio():
	inicio_nivel = {"obedeciste": obedeciste, "desacataste": desacataste,
		"picotazo": tiene_picotazo}


# ------------------------------------------------------------------ finales
## El roguelite se abre al llegar a Sinaloa (any%).
func roguelite_abierto() -> bool:
	return any_completado or (abrir_todo and OS.is_debug_build())


## Historia: se pasó una sala del viaje (se guarda de inmediato).
func avanzar_viaje():
	viaje_sala += 1
	_sin_punto()
	_marcar_inicio()
	guardar()


func quedarse_en_sinaloa():
	final_tipo = "any"
	ir_a.emit("final")


# ------------------------------------------------------------------ pruebas
## Salta directo a una parte del juego sin tocar la partida guardada.
func probar(id):
	en_prueba = true
	modo = "campana"
	_sin_punto()
	viaje_sala = 0
	mapas_pendientes = []
	_olvidar_casetas()
	tiene_picotazo = false
	if CAMPANA.has(id):
		paso = CAMPANA.find(id)
		progreso = paso
		_marcar_inicio()
	ir_a.emit(id)


func terminar_prueba():
	en_prueba = false
	progreso = 0
	viaje_sala = 0
	any_completado = false
	true_completado = false
	obedeciste = 0
	desacataste = 0
	tiene_picotazo = false
	mejor_puntaje = 0
	mapas_pendientes = []
	_marcar_inicio()
	cargar()


# ------------------------------------------------------------------ roguelite
func nueva_carrera():
	modo = "ruta"
	_sin_punto()
	carrera = {"indice": 0, "puntos": 0, "vidas": 1, "revivir": 1, "velocidad": 0,
		"sigilo": 0, "rebeldia": 0, "semilla": randi()}
	ir_a.emit("ruta")


func cerrar_carrera():
	mejor_puntaje = maxi(mejor_puntaje, int(carrera.get("puntos", 0)))
	guardar()


# ------------------------------------------------------------------ opciones
## Tamaño de ventana y pantalla completa solo existen en compu.
func puede_ventana() -> bool:
	return not OS.has_feature("mobile") and not OS.has_feature("web")


func texto_ventana() -> String:
	var tam = TAMANOS_VENTANA[clampi(tam_ventana, 0, TAMANOS_VENTANA.size() - 1)]
	return "%d x %d" % [tam.x, tam.y]


func aplicar_pantalla():
	if not puede_ventana():
		return
	if pantalla_completa:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var tam = TAMANOS_VENTANA[clampi(tam_ventana, 0, TAMANOS_VENTANA.size() - 1)]
	var area = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	# Si la ventana no cabe en tu pantalla, se achica para que quepa.
	tam = Vector2i(mini(tam.x, area.size.x), mini(tam.y, area.size.y))
	DisplayServer.window_set_size(tam)
	DisplayServer.window_set_position(area.position + (area.size - tam) / 2)


func alternar_pantalla_completa():
	pantalla_completa = not pantalla_completa
	aplicar_pantalla()
	guardar_ajustes()


func siguiente_tamano():
	tam_ventana = (tam_ventana + 1) % TAMANOS_VENTANA.size()
	pantalla_completa = false
	aplicar_pantalla()
	guardar_ajustes()


func letras_por_segundo() -> float:
	return VELOCIDADES_TEXTO[clampi(velocidad_texto, 0, VELOCIDADES_TEXTO.size() - 1)][1]


func nombre_velocidad_texto() -> String:
	return VELOCIDADES_TEXTO[clampi(velocidad_texto, 0, VELOCIDADES_TEXTO.size() - 1)][0]


func siguiente_velocidad_texto():
	velocidad_texto = (velocidad_texto + 1) % VELOCIDADES_TEXTO.size()
	guardar_ajustes()


## De 0 a 100% de 20 en 20, y vuelve a empezar.
func siguiente_volumen(v) -> float:
	var n = roundi(v * 5.0) + 1
	if n > 5:
		n = 0
	return n / 5.0


func aplicar_tactil():
	if tactil_modo == "si":
		tactil = true
	elif tactil_modo == "no":
		tactil = false
	else:
		tactil = DisplayServer.is_touchscreen_available()
	usar_pantalla(pantalla)


func texto_tactil() -> String:
	if tactil_modo == "si":
		return "Sí"
	if tactil_modo == "no":
		return "No"
	return "Auto (%s)" % ("Sí" if DisplayServer.is_touchscreen_available() else "No")


func siguiente_tactil():
	tactil_modo = {"auto": "si", "si": "no", "no": "auto"}[tactil_modo]
	aplicar_tactil()
	guardar_ajustes()


# ------------------------------------------------------------------ guardado rápido
## Solo en los capítulos de la campaña (no en mapas propios ni en el roguelite).
func rapido_en_pantalla() -> bool:
	return modo == "campana" and not en_prueba and CAPITULOS_RAPIDO.has(pantalla) \
		and CAMPANA.find(pantalla) == paso


func rapido_disponible() -> bool:
	return rapido_en_pantalla() and punto_real and rapido_listo


func texto_rapido() -> String:
	if rapido_disponible():
		return "Guardar rápido"
	if not punto_real:
		return "Guardar rápido (sin checkpoint)"
	return "Guardar rápido (avanza más)"


## Guarda tu último checkpoint en disco. Después hay que llegar a otro para guardar de nuevo.
func guardar_rapido() -> bool:
	if not rapido_disponible():
		return false
	rapido = {"paso": paso, "punto": punto_control.duplicate(true), "usado": false}
	rapido_ref = punto_control.duplicate(true)
	rapido_listo = false
	guardar()
	return true


## ¿Hay un guardado rápido sin usar de donde vas en la campaña?
func rapido_vigente() -> bool:
	return not rapido.is_empty() and not bool(rapido.get("usado", false)) \
		and int(rapido.get("paso", -1)) == clampi(progreso, 0, CAMPANA.size() - 1)


func _olvidar_rapido():
	rapido = {}
	rapido_ref = {}
	rapido_listo = true


## Al continuar la campaña: si hay guardado rápido de este capítulo, se sigue desde ahí
## y se marca como usado. Si ya estaba usado, se borra y el capítulo empieza de nuevo.
func _cargar_rapido():
	rapido_listo = true
	rapido_ref = {}
	if rapido.is_empty() or not mapas_pendientes.is_empty():
		return
	var punto = rapido.get("punto", {})
	if not rapido_vigente() or not (punto is Dictionary) or punto.is_empty():
		_olvidar_rapido()
		guardar()
		return
	rapido["usado"] = true
	punto_control = punto.duplicate(true)
	punto_real = true
	rapido_ref = punto.duplicate(true)
	rapido_listo = false
	guardar()


# ------------------------------------------------------------------ guardado
## Lo que no es partida: volumen, pantalla, texto, controles.
func _poner_ajustes(cfg: ConfigFile):
	cfg.set_value("kiu", "musica", volumen_musica)
	cfg.set_value("kiu", "sfx", volumen_sfx)
	cfg.set_value("kiu", "tactil", tactil_modo)
	cfg.set_value("kiu", "pantalla_completa", pantalla_completa)
	cfg.set_value("kiu", "ventana", tam_ventana)
	cfg.set_value("kiu", "texto", velocidad_texto)
	cfg.set_value("kiu", "teclas", teclas_propias)
	cfg.set_value("kiu", "botones", botones_propios)


## Guarda solo los ajustes (sirve también en pruebas, sin tocar la partida).
func guardar_ajustes():
	var cfg = ConfigFile.new()
	cfg.load(RUTA_GUARDADO)
	_poner_ajustes(cfg)
	cfg.save(RUTA_GUARDADO)


## Solo se quedan las acciones que existen y listas de números.
func _limpiar_propios(crudo, validas: Array) -> Dictionary:
	var limpio = {}
	if not (crudo is Dictionary):
		return limpio
	for accion in crudo:
		if validas.has(accion) and crudo[accion] is Array and not crudo[accion].is_empty():
			var lista = []
			for valor in crudo[accion]:
				lista.append(int(valor))
			limpio[accion] = lista
	return limpio


func guardar():
	if en_prueba:
		return
	var cfg = ConfigFile.new()
	cfg.set_value("kiu", "progreso", progreso)
	cfg.set_value("kiu", "parametros", parametros)
	cfg.set_value("kiu", "obedeciste", inicio_nivel["obedeciste"])
	cfg.set_value("kiu", "desacataste", inicio_nivel["desacataste"])
	cfg.set_value("kiu", "picotazo", inicio_nivel["picotazo"])
	cfg.set_value("kiu", "mejor", mejor_puntaje)
	cfg.set_value("kiu", "viaje_sala", viaje_sala)
	cfg.set_value("kiu", "any", any_completado)
	cfg.set_value("kiu", "true", true_completado)
	cfg.set_value("kiu", "skin", skin)
	_poner_ajustes(cfg)
	cfg.set_value("kiu", "mapas", mapas_pendientes)
	cfg.set_value("kiu", "rapido", rapido)
	cfg.save(RUTA_GUARDADO)


func cargar():
	var cfg = ConfigFile.new()
	if cfg.load(RUTA_GUARDADO) != OK:
		return
	progreso = cfg.get_value("kiu", "progreso", 0)
	parametros = cfg.get_value("kiu", "parametros", parametros)
	obedeciste = cfg.get_value("kiu", "obedeciste", 0)
	desacataste = cfg.get_value("kiu", "desacataste", 0)
	tiene_picotazo = cfg.get_value("kiu", "picotazo", false)
	mejor_puntaje = cfg.get_value("kiu", "mejor", 0)
	viaje_sala = cfg.get_value("kiu", "viaje_sala", 0)
	any_completado = cfg.get_value("kiu", "any", false)
	true_completado = cfg.get_value("kiu", "true", false)
	skin = cfg.get_value("kiu", "skin", 0)
	volumen_musica = cfg.get_value("kiu", "musica", 0.8)
	volumen_sfx = cfg.get_value("kiu", "sfx", 0.9)
	mapas_pendientes = cfg.get_value("kiu", "mapas", [])
	tactil_modo = str(cfg.get_value("kiu", "tactil", "auto"))
	if not ["auto", "si", "no"].has(tactil_modo):
		tactil_modo = "auto"
	pantalla_completa = bool(cfg.get_value("kiu", "pantalla_completa", false))
	tam_ventana = clampi(int(cfg.get_value("kiu", "ventana", TAM_POR_OMISION)), 0, TAMANOS_VENTANA.size() - 1)
	velocidad_texto = clampi(int(cfg.get_value("kiu", "texto", 1)), 0, VELOCIDADES_TEXTO.size() - 1)
	teclas_propias = _limpiar_propios(cfg.get_value("kiu", "teclas", {}), CONTROLES.keys())
	botones_propios = _limpiar_propios(cfg.get_value("kiu", "botones", {}), BOTONES_CAMBIABLES)
	rapido = cfg.get_value("kiu", "rapido", {})
	if not (rapido is Dictionary):
		rapido = {}
	aplicar_controles()
	aplicar_tactil()
	_marcar_inicio()
