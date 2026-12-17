extends Node
## Lista de mapas propios. Cada mapa trae su nombre (para jugarlo) y cuatro botones con
## ícono: subir, bajar, editar y eliminar. Aquí el mouse se ve siempre; los íconos dicen
## qué hacen al pasar el mouse encima.

const UI = preload("res://scripts/ui/ui.gd")
const Formato = preload("res://scripts/mapas/formato.gd")
const Guia = preload("res://scripts/ui/guia.gd")
const Iconos = preload("res://scripts/ui/iconos.gd")

var raiz: Control
## El fondo de la pantalla: se queda cuando se vuelve a armar la lista.
var fondo: Node = null
var rollo: ScrollContainer = null
var lista = []
## Los botones de cada mapa por su ruta: {"nombre", "arriba", "abajo"}.
var botones = {}
## La ventana de "¿Eliminar?", si está abierta, y el botón que estaba seleccionado antes.
var capa: Control = null
var antes: Control = null
var cuerpo: Control = null


func _ready():
	if Game.en_prueba:
		Game.terminar_prueba()
	Sonido.tocar("menu")
	raiz = UI.pantalla(self)
	fondo = raiz.get_child(0)
	_armar()


## Arma toda la pantalla. foco: ruta del mapa que queda seleccionado ("" = el primero) y
## cual: su botón ("nombre", "arriba" o "abajo").
func _armar(foco = "", cual = "nombre", mensaje = ""):
	var desplazado = 0
	if rollo != null and is_instance_valid(rollo):
		desplazado = rollo.scroll_vertical
	for hijo in raiz.get_children():
		if hijo == fondo:
			continue
		raiz.remove_child(hijo)
		hijo.queue_free()
	capa = null
	antes = null
	rollo = null
	botones = {}
	lista = Formato.listar()
	var vp = UI.tam_viewport(self)
	var col = UI.columna(raiz, roundi(vp.x * 0.78), 6)
	cuerpo = col
	var titulo = UI.etiqueta("Mapas", 22, UI.ACENTO)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(titulo)
	if lista.is_empty():
		var vacio = UI.parrafo("Todavía no hay mapas.", 13)
		vacio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(vacio)
	else:
		rollo = ScrollContainer.new()
		rollo.custom_minimum_size = Vector2(0, maxf(160.0, vp.y * 0.54))
		rollo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rollo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		rollo.follow_focus = true
		col.add_child(rollo)
		var filas = VBoxContainer.new()
		filas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		filas.add_theme_constant_override("separation", 3)
		rollo.add_child(filas)
		for i in lista.size():
			_armar_fila(filas, i)
	var aviso = UI.parrafo(mensaje, 12, UI.ACENTO)
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(aviso)
	var primero = null
	if Formato.editor_visible():
		primero = UI.boton("Editor de mapas", _editar.bind(""), 13)
		col.add_child(primero)
	var volver = UI.boton("Volver", _volver, 13)
	col.add_child(volver)
	var guia = Guia.new()
	col.add_child(guia)
	guia.poner([["A", "Elegir"], ["B", "Volver"]])
	if primero == null:
		primero = volver
	var seleccionado = primero
	if botones.has(foco):
		seleccionado = botones[foco].get(cual, botones[foco]["nombre"])
		if seleccionado.disabled:
			seleccionado = botones[foco]["nombre"]
	elif not lista.is_empty():
		seleccionado = botones[lista[0]["ruta"]]["nombre"]
	seleccionado.grab_focus.call_deferred()
	if rollo != null and desplazado > 0:
		_devolver_desplazamiento.call_deferred(desplazado)


func _devolver_desplazamiento(valor):
	if rollo != null and is_instance_valid(rollo):
		rollo.scroll_vertical = valor


func _armar_fila(filas, i):
	var entrada = lista[i]
	var m = entrada["mapa"]
	var fila = HBoxContainer.new()
	fila.add_theme_constant_override("separation", 3)
	filas.add_child(fila)
	var tipo = "2D" if m["modo"] == "plataforma" else "2.5D"
	var nombre = UI.boton("%s  (%s)" % [m["nombre"], tipo], _jugar.bind(entrada), 12)
	nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nombre.clip_text = true
	nombre.tooltip_text = "Jugar este mapa"
	fila.add_child(nombre)
	var icono_tam = 20 if (Game.tactil or Game.es_movil()) else 16
	var arriba = Iconos.boton(UI, "arriba", "Mover arriba", _mover.bind(i, -1), icono_tam)
	arriba.disabled = i == 0
	fila.add_child(arriba)
	var abajo = Iconos.boton(UI, "abajo", "Mover abajo", _mover.bind(i, 1), icono_tam)
	abajo.disabled = i == lista.size() - 1
	fila.add_child(abajo)
	if Formato.editor_visible():
		fila.add_child(Iconos.boton(UI, "pluma", "Editar mapa", _editar.bind(entrada["ruta"]), icono_tam))
		fila.add_child(Iconos.boton(UI, "papelera", "Eliminar mapa", _pedir_eliminar.bind(entrada), icono_tam))
	botones[entrada["ruta"]] = {"nombre": nombre, "arriba": arriba, "abajo": abajo}


func _jugar(entrada):
	if Formato.buscar(entrada["mapa"], "P").x < 0:
		_armar(entrada["ruta"], "nombre", "Ese mapa no tiene inicio: ábrelo en el editor.")
		return
	Game.abrir_mapa(entrada["mapa"].duplicate(true), "suelto", entrada["ruta"])


## Cambia de lugar con el vecino de arriba (paso -1) o de abajo (paso 1).
func _mover(i, paso):
	var j = i + paso
	if j < 0 or j >= lista.size():
		return
	var rutas = []
	for entrada in lista:
		rutas.append(entrada["ruta"])
	var guardada = rutas[i]
	rutas[i] = rutas[j]
	rutas[j] = guardada
	var cual = "arriba" if paso < 0 else "abajo"
	if Formato.guardar_orden(rutas):
		_armar(guardada, cual)
	else:
		_armar(guardada, cual, "No se pudo guardar el orden.")


## ruta vacía = abre el editor con un mapa nuevo.
func _editar(ruta):
	Game.editor_estado = {}
	Game.editor_abrir = ruta
	Game.ir_a.emit("editor")


# ------------------------------------------------------------ eliminar
## Pregunta con dos botones antes de borrar el archivo.
func _pedir_eliminar(entrada):
	if capa != null:
		return
	antes = get_viewport().gui_get_focus_owner()
	_congelar(cuerpo, true)
	capa = Control.new()
	raiz.add_child(capa)
	capa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var velo = ColorRect.new()
	velo.color = Color(0.03, 0.02, 0.08, 0.9)
	capa.add_child(velo)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col = UI.columna(capa, 360, 8)
	var t = UI.etiqueta("¿Eliminar este mapa?", 20, UI.ACENTO)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(t)
	var d = UI.parrafo("%s\n(%s)\nSe borra el archivo y no se puede deshacer." % [
		entrada["mapa"]["nombre"], entrada["ruta"].get_file()], 13)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(d)
	var fila = HBoxContainer.new()
	fila.add_theme_constant_override("separation", 6)
	col.add_child(fila)
	var si = UI.boton("Sí, eliminar", _eliminar.bind(entrada), 13)
	si.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(si)
	var no = UI.boton("No", _cerrar_pregunta, 13)
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(no)
	no.grab_focus.call_deferred()


## Mientras está la pregunta, lo de atrás no se puede seleccionar con el teclado.
func _congelar(nodo, congelar: bool):
	for hijo in nodo.get_children():
		if hijo is BaseButton:
			hijo.focus_mode = Control.FOCUS_NONE if congelar else Control.FOCUS_ALL
		_congelar(hijo, congelar)


func _cerrar_pregunta():
	if capa != null:
		raiz.remove_child(capa)
		capa.queue_free()
		capa = null
		_congelar(cuerpo, false)
		if antes != null and is_instance_valid(antes):
			antes.grab_focus.call_deferred()


func _eliminar(entrada):
	var otro = ""
	for i in lista.size():
		if lista[i]["ruta"] == entrada["ruta"]:
			if i + 1 < lista.size():
				otro = lista[i + 1]["ruta"]
			elif i > 0:
				otro = lista[i - 1]["ruta"]
	var nombre = entrada["mapa"]["nombre"]
	if Formato.eliminar(entrada["ruta"]):
		_armar(otro, "nombre", "Se eliminó «%s»." % nombre)
	else:
		_armar(entrada["ruta"], "nombre", "No se pudo eliminar «%s»." % nombre)


func _volver():
	Game.ir_a.emit("menu")


func _process(_delta):
	if Input.is_action_just_pressed("kk_b"):
		Sonido.efecto("boton")
		if capa != null:
			_cerrar_pregunta()
		else:
			_volver()
