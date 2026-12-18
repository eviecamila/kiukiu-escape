extends Node
## Editor de mapas. Clic izquierdo pinta, clic derecho borra, botón central mueve la vista
## y Ctrl + rueda acerca o aleja. "Probar" juega al momento el mapa que estás viendo.
## Una caseta guarda adentro otro mapa: doble clic en ella para diseñarlo aquí mismo.
## Doble clic en una computadora abre su taller: tipo, reto, preguntas, estados o mapa 2D.
## "Casetas de la historia" abre los interiores de las casetas de los capítulos.
## Un mapa 2.5D puede tener varios pisos (barra "Pisos", o Re Pág / Av Pág).

const UI = preload("res://scripts/ui/ui.gd")
const Formato = preload("res://scripts/mapas/formato.gd")
const Compu = preload("res://scripts/mapas/compu.gd")
const Taller = preload("res://scripts/pantallas/taller_compu.gd")
const Dialogo = preload("res://scripts/ui/dialogo.gd")
const Vigia = preload("res://scripts/mundo/vigia.gd")
const Guion = preload("res://scripts/mapas/guion.gd")
const Guionista = preload("res://scripts/pantallas/guionista.gd")
const Historia = preload("res://scripts/mapas/historia.gd")
const Iconos = preload("res://scripts/ui/iconos.gd")
const EditorCutscenes = preload("res://scripts/pantallas/editor_cutscenes.gd")
const Editor3D = preload("res://scripts/pantallas/editor_3d.gd")

## El editor usa el doble de resolución que el juego para que quepa todo.
const BASE = Vector2i(1280, 720)
const BASE_JUEGO = Vector2i(640, 360)
const ZOOMS = [12, 16, 20, 24, 32, 40, 48]
const DESHACER_MAXIMO = 60
const LETRA = 13
## Copia automática antes de cada "Probar".
const BORRADOR = "user://borrador_editor.json"
const AYUDA = "Clic: pintar. Derecho: borrar. Central: mover. Ctrl+rueda: zoom. Alt+rueda: otra pieza. Ctrl+Z / Ctrl+Y: deshacer / rehacer. Doble clic: interior o ajustes. Re/Av Pág: pisos. Dos dedos: zoom y mover."
## Lo que dice el botón "Elegir / editar" al pasar el mouse.
const AYUDA_ELEGIR = "Clic: elegir una pieza y cambiar sus opciones.\nArrastrarla: la mueve.\nCtrl al soltar: la copia idéntica.\nShift + arrastrar: elige varias para moverlas o copiarlas juntas (Shift + clic suma o quita una).\nAlt + rueda: cambiar de pieza."
## Piezas que se colocan de una en una, para llenar sus opciones.
const UNA_POR_UNA = ["n", "!", "C", "c", "h", "v", "q", "U", "B", "O", "Z"]
## Letrero de cada tipo de computadora en el lienzo.
const MARCA_COMPU = {"plataforma": "2D", "cuestionario": "?", "estados": "E"}
const HACIA = {"abajo": Vector2.DOWN, "arriba": Vector2.UP, "izquierda": Vector2.LEFT,
	"derecha": Vector2.RIGHT}
const COLOR_PISO = {"piso_tierra": Color("5a4332"), "piso_concreto": Color("45454f"),
	"piso_pasto": Color("2f5236")}

## El mapa que se guarda en el archivo.
var mapa_raiz = {}
## Room actual dentro del mapa multiroom ("principal" o "room_2", etc.).
var room_actual = "principal"
## Si se está eligiendo el punto de spawn para un portal en otra room.
var eligiendo_spawn = {}
## Casetas por las que entraste: Vector3i(x, y, piso). Vacío = estás afuera.
var camino = []
## Si abriste una caseta de la historia, cuál ("" = un mapa normal).
var historia_id = ""
## Lo que estás editando: mapa_raiz o el interior de una caseta, con todos sus pisos.
var edificio = {}
## El piso que se ve (0 = Piso 1) y sus casillas. En el Piso 1, mapa es edificio.
var planta_actual = 0
var mapa = {}
## En un piso de arriba, calcar en gris las paredes del de abajo.
var ver_calco = true
var capa_camaras: bool = false
var camara_elegida: int = -1
var ver_3d: bool = true
var editor_3d_nodo = null
var boton_vista_3d: Button = null
var boton_capa_cam: Button = null
var ruta = ""
## Nombre con el que está guardado (si lo cambias, se guarda como archivo nuevo).
var nombre_guardado = ""
var sucio = false
var brocha = "#"
var elegida = Vector2i(-1, -1)
var opciones_brocha = {}
var zoom = 24
var ver_vacias = false
var pasado = []
## Lo que se deshizo y todavía se puede rehacer (Ctrl+Y).
var futuro = []
## Varias piezas elegidas con Shift (casillas del piso que se ve).
var varias = []
## Piezas que se están arrastrando: {"celdas", "origen", "actual"}. Vacío = ninguna.
var arrastre = {}
## Rectángulo de Shift + arrastrar: {"desde", "hasta"}. Vacío = ninguno.
var marco = {}
## Qué ícono lleva "Elegir / editar" ahorita (0 mouse, 1 Ctrl, 2 Shift; -1 = ninguno puesto).
var icono_elegir = -1
var iconos_elegir = {}
## Lo que se pide en "Probar desde aquí".
var prueba_aqui = {"llaves": 0, "gallinas": 0}
## Falta guardar en "deshacer" lo que había antes del trazo actual.
var por_anotar = false
## 0 = nada, 1 = pintando, 2 = borrando.
var pintando = 0
var ultima_celda = Vector2i(-1, -1)
var raton = Vector2i(-1, -1)
var vacias = []
var texturas = {}
var texto_anotado = false
## Dedos puestos en la pantalla: índice -> posición.
var dedos = {}
## El pellizco en curso: {"distancia", "zoom", "celda"}. Vacío = ninguno.
var gesto = {}
## Paneo suave en espacios vacíos (mouse o touch).
var pan_activo = false
var pan_dedo = -1
var pan_ultimo = Vector2.ZERO
var pan_objetivo = Vector2.ZERO
var pan_actual = Vector2.ZERO
var pan_suavizando = false
var pan_desde_celda = false
## Medida de la ventana cuando no había teclado en pantalla (la más alta que se ha visto).
var ventana_libre = Vector2i.ZERO
## Lo último que se vio del teclado, para no rehacer todo en cada cuadro.
var escribiendo_visto = false
var alto_teclado_visto = 0

var raiz: Control
var nombre_campo: LineEdit
var paleta: VBoxContainer
var panel_pieza: VBoxContainer
var panel_mapa: VBoxContainer
var revision: Label
var estado: Label
var barra_dentro: HBoxContainer
var barra_rooms: HBoxContainer
var barra_pisos: HBoxContainer
var boton_afuera: Button
var dentro_lbl: Label
var paleta_rollo: ScrollContainer
var lado_rollo: ScrollContainer
var rodillo: ScrollContainer
var lienzo: Control
var musica_tiempo_lbl: Label = null
var musica_estado_lbl: Label = null
## "Listo" cierra el teclado en pantalla.
var boton_listo: Button
## Rollo de más al final del panel de la derecha cuando el teclado tapa la ventana.
var espacio_teclado: Control
var botones_paleta = {}
var boton_vacias: Button
var ventana: Control = null
## La ventana de guiones, cuando es la que está abierta.
var guionista = null
## El taller de computadoras, cuando es el que está abierto.
var taller = null


func _ready():
	get_window().content_scale_size = BASE
	# El editor empieza con la música detenida; se puede previsualizar en su panel.
	Sonido.detener_musica()
	var guardado = Game.editor_estado
	if not guardado.is_empty():
		mapa_raiz = guardado["mapa_raiz"]
		room_actual = guardado.get("room_actual", "principal")
		camino = guardado["camino"]
		historia_id = guardado["historia_id"]
		ruta = guardado["ruta"]
		nombre_guardado = guardado["nombre_guardado"]
		sucio = guardado["sucio"]
		brocha = guardado["brocha"]
		zoom = guardado["zoom"]
		pasado = guardado["pasado"]
		futuro = guardado.get("futuro", [])
		opciones_brocha = guardado["opciones_brocha"]
		ver_vacias = guardado["ver_vacias"]
		planta_actual = guardado["planta_actual"]
		ver_calco = guardado["ver_calco"]
	elif Game.editor_abrir != "":
		mapa_raiz = Formato.leer(Game.editor_abrir)
		if not mapa_raiz.is_empty():
			ruta = Game.editor_abrir
			nombre_guardado = mapa_raiz["nombre"]
	Game.editor_abrir = ""
	Game.editor_estado = {}
	if mapa_raiz.is_empty():
		mapa_raiz = Formato.nuevo("sala")
	_resolver_camino()
	_armar_interfaz()
	_cargar_en_pantalla()
	estado.text = AYUDA
	get_window().size_changed.connect(_ventana_cambio)
	get_viewport().gui_focus_changed.connect(_foco_cambio)
	_ventana_cambio()
	if not guardado.is_empty():
		_poner_vista(guardado["vista"])
		# Si se probó desde el taller de una computadora, se vuelve a abrir.
		var celda: Vector2i = guardado.get("taller", Vector2i(-1, -1))
		if celda.x >= 0 and Formato.letra(mapa, celda.x, celda.y) == "c":
			_seleccionar(celda)
			_abrir_taller()


func _exit_tree():
	Sonido.detener_musica()
	get_window().content_scale_size = BASE_JUEGO
	if get_window().size_changed.is_connected(_ventana_cambio):
		get_window().size_changed.disconnect(_ventana_cambio)
	if get_viewport().gui_focus_changed.is_connected(_foco_cambio):
		get_viewport().gui_focus_changed.disconnect(_foco_cambio)


func _poner_vista(vista):
	await get_tree().process_frame
	await get_tree().process_frame
	rodillo.scroll_horizontal = vista.x
	rodillo.scroll_vertical = vista.y
	pan_objetivo = Vector2(rodillo.scroll_horizontal, rodillo.scroll_vertical)
	pan_actual = pan_objetivo
	pan_suavizando = false


# ------------------------------------------------------------ interfaz
func _armar_interfaz():
	raiz = UI.pantalla(self, Color("15101f"))
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var todo = VBoxContainer.new()
	todo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(todo)
	UI.anclar(todo, [0.0, 0.0, 1.0, 1.0], [8, 8, -8, -8])

	var barra = HFlowContainer.new()
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	todo.add_child(barra)
	barra.add_child(UI.etiqueta("Nombre:", LETRA))
	nombre_campo = LineEdit.new()
	nombre_campo.custom_minimum_size = Vector2(120, 0)
	nombre_campo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nombre_campo.add_theme_font_size_override("font_size", LETRA)
	nombre_campo.text_changed.connect(_cambiar_nombre)
	barra.add_child(nombre_campo)
	barra.add_child(_boton("Nuevo 2.5D", _pedir_nuevo.bind("sala")))
	barra.add_child(_boton("Nuevo 2D", _pedir_nuevo.bind("plataforma")))
	barra.add_child(_boton("Abrir", _pedir_abrir))
	barra.add_child(_boton("Guardar", _guardar))
	barra.add_child(_boton("Cutscenes", _abrir_cutscenes))
	barra.add_child(_boton("PROBAR", _probar))
	barra.add_child(_boton("Deshacer", _deshacer))
	barra.add_child(_boton("Rehacer", _rehacer))
	barra.add_child(_boton("Zoom -", _acercar.bind(-1)))
	barra.add_child(_boton("Zoom +", _acercar.bind(1)))
	boton_vacias = _boton("", _alternar_vacias)
	barra.add_child(boton_vacias)
	boton_capa_cam = _boton("Capa: Cámaras", _alternar_capa_camaras)
	barra.add_child(boton_capa_cam)
	var hueco = Control.new()
	hueco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hueco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.add_child(hueco)
	barra.add_child(_boton("Salir", _pedir_salir))

	barra_dentro = HBoxContainer.new()
	barra_dentro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	todo.add_child(barra_dentro)
	boton_afuera = _boton("Volver afuera", _volver_afuera)
	barra_dentro.add_child(boton_afuera)
	dentro_lbl = UI.etiqueta("", LETRA, UI.ACENTO)
	barra_dentro.add_child(dentro_lbl)

	barra_rooms = HBoxContainer.new()
	barra_rooms.mouse_filter = Control.MOUSE_FILTER_IGNORE
	todo.add_child(barra_rooms)

	barra_pisos = HBoxContainer.new()
	barra_pisos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	todo.add_child(barra_pisos)

	var cuerpo = HBoxContainer.new()
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	todo.add_child(cuerpo)
	paleta = _columna_con_rollo(cuerpo, 200)
	paleta_rollo = paleta.get_parent()
	rodillo = ScrollContainer.new()
	rodillo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rodillo.mouse_filter = Control.MOUSE_FILTER_PASS
	cuerpo.add_child(rodillo)
	rodillo.gui_input.connect(_en_rodillo)
	lienzo = Control.new()
	lienzo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lienzo.mouse_filter = Control.MOUSE_FILTER_PASS
	lienzo.draw.connect(_dibujar)
	lienzo.gui_input.connect(_en_lienzo)
	lienzo.mouse_exited.connect(_salio_el_raton)
	rodillo.add_child(lienzo)
	editor_3d_nodo = Editor3D.new()
	editor_3d_nodo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	editor_3d_nodo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	editor_3d_nodo.visible = false
	cuerpo.add_child(editor_3d_nodo)
	cuerpo.move_child(editor_3d_nodo, rodillo.get_index() + 1)
	var lado = _columna_con_rollo(cuerpo, 280)
	lado_rollo = lado.get_parent()
	lado.add_child(_boton("Casetas de la historia", _pedir_historia))
	lado.add_child(HSeparator.new())
	panel_pieza = VBoxContainer.new()
	lado.add_child(panel_pieza)
	lado.add_child(HSeparator.new())
	revision = UI.parrafo("", LETRA - 1)
	lado.add_child(revision)
	lado.add_child(HSeparator.new())
	panel_mapa = VBoxContainer.new()
	lado.add_child(panel_mapa)
	espacio_teclado = Control.new()
	lado.add_child(espacio_teclado)

	estado = UI.etiqueta("", LETRA - 1, UI.ACENTO)
	todo.add_child(estado)

	# "Listo" va en una capa encima de las ventanas, arriba a la derecha (en porcentajes).
	var capa = CanvasLayer.new()
	capa.layer = 20
	add_child(capa)
	boton_listo = _boton("Listo", _cerrar_teclado)
	boton_listo.visible = false
	UI.anclar_porcentaje(boton_listo, 0.90, 0.055, 0.99, 0.115)
	capa.add_child(boton_listo)


func _boton(texto, accion: Callable) -> Button:
	var b = UI.boton(texto, accion, LETRA)
	b.focus_mode = Control.FOCUS_NONE
	return b


func _columna_con_rollo(padre, ancho) -> VBoxContainer:
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.estilo(Color("1a132b"), Color("2f244f"), 1))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	padre.add_child(panel)
	var rollo = ScrollContainer.new()
	rollo.custom_minimum_size = Vector2(ancho, 0)
	rollo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rollo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(rollo)
	var col = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rollo.add_child(col)
	return col


## Esconde y borra lo que había (seguro aunque lo llame un botón de ahí mismo).
func _vaciar(contenedor):
	for hijo in contenedor.get_children():
		hijo.visible = false
		hijo.queue_free()


func _encabezado(padre, texto):
	padre.add_child(UI.etiqueta(texto, LETRA + 2, UI.ACENTO))


func _cargar_en_pantalla():
	elegida = Vector2i(-1, -1)
	varias = []
	arrastre = {}
	marco = {}
	var existe = brocha == "?"
	for p in Formato.catalogo(mapa["modo"]):
		if p["c"] == brocha:
			existe = true
	if not existe:
		brocha = "#"
	nombre_campo.text = edificio["nombre"]
	_armar_barra_dentro()
	_armar_barra_rooms()
	_armar_barra_pisos()
	_poner_texto_vacias()
	_armar_paleta()
	_armar_panel_mapa()
	_actualizar_vista_3d()
	_armar_panel_pieza()
	_ajustar_lienzo()
	_revisar()


func _armar_paleta():
	_vaciar(paleta)
	botones_paleta = {}
	var piezas = [{"c": "?", "nombre": "Elegir / editar", "icono": ""}]
	piezas.append_array(Formato.catalogo(mapa["modo"]))
	for p in piezas:
		var b = _boton(p["nombre"], _elegir_brocha.bind(p["c"]))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 30)
		if p["icono"] != "":
			b.icon = _textura(p["icono"])
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", 24)
		elif p["c"] == ".":
			# El borrador: una X, para que se entienda que quita.
			b.icon = Iconos.textura("borrador")
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", 24)
			b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if p["c"] == "?":
			b.tooltip_text = AYUDA_ELEGIR
		paleta.add_child(b)
		botones_paleta[p["c"]] = b
	_marcar_brocha()
	_poner_icono_elegir(maxi(icono_elegir, 0))


func _marcar_brocha():
	for c in botones_paleta:
		var activa = c == brocha
		var fondo = UI.BORDE if activa else UI.PANEL
		var orilla = UI.ACENTO if activa else UI.BORDE
		botones_paleta[c].add_theme_stylebox_override("normal", UI.estilo(fondo, orilla))


func _elegir_brocha(c):
	brocha = c
	elegida = Vector2i(-1, -1)
	varias = []
	_marcar_brocha()
	_armar_panel_pieza()
	if editor_3d_nodo != null and editor_3d_nodo.visible:
		editor_3d_nodo.set_brocha(brocha)
	lienzo.queue_redraw()


# ------------------------------------------------------------ panel de la pieza
func _letra_activa() -> String:
	if elegida.x >= 0:
		return Formato.letra(mapa, elegida.x, elegida.y)
	return brocha


func _opciones_de_brocha(c) -> Dictionary:
	if not opciones_brocha.has(c):
		opciones_brocha[c] = Formato.OPCIONES[c].duplicate(true)
	return opciones_brocha[c]


## Las opciones guardadas de esa casilla, para cambiarlas ahí mismo.
func _datos_de(celda: Vector2i) -> Dictionary:
	var k = Formato.clave(celda.x, celda.y)
	if not mapa["datos"].has(k):
		mapa["datos"][k] = {}
	var datos = mapa["datos"][k]
	datos.merge(Formato.OPCIONES[Formato.letra(mapa, celda.x, celda.y)].duplicate(true))
	return datos


func _armar_panel_pieza():
	_vaciar(panel_pieza)
	if capa_camaras and camara_elegida >= 0:
		_panel_camara()
		return
	if capa_camaras:
		_encabezado(panel_pieza, "Capa: Cámaras")
		panel_pieza.add_child(UI.parrafo("Shift+clic: elegir cámara. Clic derecho o Supr: borrar cámara elegida.", LETRA - 1))
		panel_pieza.add_child(_boton("+ Nueva cámara", _agregar_camara))
		return
	if not varias.is_empty():
		_encabezado(panel_pieza, "%d piezas elegidas" % varias.size())
		panel_pieza.add_child(UI.parrafo("Arrastra una de ellas para moverlas todas juntas. Con Ctrl al soltar se copian (el inicio y las escaleras no se copian).", LETRA - 1))
		panel_pieza.add_child(_boton("Soltar la selección", _deseleccionar))
		return
	if elegida.x >= 0 and not _en_compu():
		panel_pieza.add_child(_boton("Probar desde aquí", _pedir_probar_aqui))
	var c = _letra_activa()
	if c == "?" or c == "":
		panel_pieza.add_child(UI.parrafo("Haz clic en una pieza del mapa para ver o cambiar sus opciones.", LETRA - 1))
		return
	var info = Formato.pieza(mapa["modo"], c)
	_encabezado(panel_pieza, info["nombre"])
	panel_pieza.add_child(UI.parrafo(info["ayuda"], LETRA - 1))
	if not Formato.OPCIONES.has(c) or (mapa["modo"] != "sala" and c != "O"):
		return
	var seleccion = elegida.x >= 0
	var actuales = {}
	if seleccion:
		actuales = Formato.opciones_de(mapa, elegida.x, elegida.y)
	else:
		actuales = _opciones_de_brocha(c)
	if c == "Z":
		_panel_trigger(seleccion, actuales)
		return
	if c == "O":
		_panel_portal(seleccion, actuales)
		return
	if Formato.BLOQUES_ALTOS.has(c):
		_numero(panel_pieza, "Iniciar desde (piso = 0)", 0, 10, int(actuales.get("inicio_y", 0)),
			_cambiar_opcion.bind("inicio_y"))
		_numero(panel_pieza, "Altura (0 a 10)", 0, 10, int(actuales.get("altura", 1)),
			_cambiar_opcion.bind("altura"))
		_campo(panel_pieza, "Estructura custom (ej. 0101)", str(actuales.get("patron", "")),
			_cambiar_texto.bind("patron"))
		panel_pieza.add_child(UI.parrafo("Si es 0101: omite 0, pone 1, omite 2, pone 3 desde 'Iniciar desde'.", LETRA - 2))
		return
	if c == "C":
		_panel_caseta(seleccion, actuales)
		return
	if Formato.ESCALERAS.has(c):
		_panel_escalera(c, seleccion, actuales)
		return
	if c == "c" or c == "D" or c == "K":
		_selector_grupo("Grupo (color)", actuales)
	if c == "c":
		_panel_compu(seleccion, actuales)
		return
	if c == "n":
		var figuras = []
		for figura in Formato.FIGURAS:
			figuras.append([figura, figura.capitalize()])
		_selector(panel_pieza, "Dibujo", figuras, actuales["figura"], _cambiar_opcion.bind("figura"))
	var guardia = Formato.GUARDIAS.has(c)
	if guardia:
		_numero(panel_pieza, "Visión (casillas)", 1, Formato.VISION_MAXIMA, actuales["vision"],
			_cambiar_vision)
		_selector(panel_pieza, "Actitud", Formato.ACTITUDES, actuales["actitud"],
			_cambiar_opcion.bind("actitud"))
		_selector(panel_pieza, "Oído (si cacareas cerca)", Formato.OIDOS, actuales.get("oido", "sordo"),
			_cambiar_opcion.bind("oido"))
		if c == "q":
			_selector(panel_pieza, "Mira hacia", Formato.MIRADAS, actuales["mira"],
				_cambiar_opcion.bind("mira"))
	if guardia or c == "n" or c == "!":
		if seleccion:
			_campos_dialogo(c, actuales)
		else:
			panel_pieza.add_child(UI.parrafo("Colócalo en el mapa y aquí escribes su nombre y lo que dice.", LETRA - 1))


func _selector_grupo(rotulo, actuales):
	var grupos = []
	for grupo in Formato.GRUPOS:
		grupos.append([grupo, "Grupo " + grupo])
	_selector(panel_pieza, rotulo, grupos, actuales["grupo"], _cambiar_opcion.bind("grupo"))


## Nombre, letrero de acción, diálogo y voz de la pieza elegida.
func _campos_dialogo(c, actuales):
	var guardia = Formato.GUARDIAS.has(c)
	var por_defecto = "Hablar con (nombre)"
	if c == "!":
		por_defecto = "Leer"
	_campo(panel_pieza, "Nombre (vacío: Empleado)" if guardia else "Nombre", actuales["quien"],
		_cambiar_texto.bind("quien"))
	_campo(panel_pieza, "Letrero de acción (vacío: %s)" % por_defecto, actuales["interaccion"],
		_cambiar_texto.bind("interaccion"))
	var campo = _area(panel_pieza, "Texto (un renglón = un cuadro)", actuales["texto"],
		_cambiar_texto.bind("texto"), 160)
	_ayuda_guion(panel_pieza, campo, "texto")
	var cod_campo = _area(panel_pieza, "Código (opcional: main, play_cutscene(\"nombre\"), VAR += 2)", str(actuales.get("codigo", "")),
		_cambiar_texto.bind("codigo"), 95)
	cod_campo.syntax_highlighter = _resaltador()
	var caras = ", ".join(PackedStringArray(Dialogo.CARAS))
	panel_pieza.add_child(UI.parrafo("Cara al inicio del renglón, ej. [feliz] Hola. Hay: %s." % caras, LETRA - 2))
	var voces = [["", "La de empleado" if guardia else "Según el nombre"]]
	for voz in Sonido.voces():
		voces.append([voz, voz])
	_selector(panel_pieza, "Voz", voces, actuales["voz"], _cambiar_opcion.bind("voz"))
	if guardia:
		panel_pieza.add_child(UI.parrafo("Con texto o letrero, se le puede hablar mientras patrulla.", LETRA - 2))
	if c == "n":
		_selector(panel_pieza, "Entrada", Formato.ENTRADAS, actuales["entrada"],
			_cambiar_opcion.bind("entrada"))
		_selector(panel_pieza, "Después de platicar (una vez)", Formato.DESPUES, actuales["despues"],
			_cambiar_opcion.bind("despues"))
		if actuales["despues"] == "grupo":
			_selector_grupo("Grupo que abre", actuales)


# ------------------------------------------------------------ computadoras
func _panel_compu(seleccion, actuales):
	var copiada = opciones_brocha.get("c_copiada", false)
	if seleccion:
		panel_pieza.add_child(UI.parrafo(Compu.resumen(actuales), LETRA - 1))
		panel_pieza.add_child(_boton("Configurar (o doble clic)", _abrir_taller))
		panel_pieza.add_child(_boton("Probar esta computadora", _probar_elegida))
		panel_pieza.add_child(_boton("Copiar computadora", _copiar_compu))
		if copiada:
			panel_pieza.add_child(_boton("Pegar la computadora copiada", _pegar_compu))
		return
	if not copiada:
		panel_pieza.add_child(UI.parrafo("Colócala y dale Configurar: tipo (mapa 2D, cuestionario o cambio de estados), formato de dificultad y lo demás.", LETRA - 1))
		return
	panel_pieza.add_child(UI.parrafo("El pincel pone copias de esta:\n" + Compu.resumen(_opciones_de_brocha("c")), LETRA - 1))
	panel_pieza.add_child(_boton("Volver a computadoras nuevas", _soltar_compu))


func _abrir_taller():
	if elegida.x < 0 or Formato.letra(mapa, elegida.x, elegida.y) != "c":
		return
	_cerrar_ventana()
	taller = Taller.new()
	ventana = taller
	raiz.add_child(taller)
	taller.preparar("Computadora en (%d, %d)" % [elegida.x + 1, elegida.y + 1],
		Formato.opciones_de(mapa, elegida.x, elegida.y), _cerrar_taller, _probar_desde_taller,
		_disenar_desde_taller)


## opciones null: sin cambios.
func _cerrar_taller(opciones):
	_cerrar_ventana()
	if opciones != null:
		_aplicar_compu(opciones)


## Pone esas opciones en la computadora elegida (un solo paso de "deshacer").
func _aplicar_compu(opciones: Dictionary):
	if elegida.x < 0 or Formato.letra(mapa, elegida.x, elegida.y) != "c":
		return
	if opciones != Formato.opciones_de(mapa, elegida.x, elegida.y):
		_recordar()
		mapa["datos"][Formato.clave(elegida.x, elegida.y)] = opciones.duplicate(true)
		sucio = true
	_armar_panel_pieza()
	lienzo.queue_redraw()
	_revisar()


func _copiar_compu():
	opciones_brocha["c"] = Formato.opciones_de(mapa, elegida.x, elegida.y).duplicate(true)
	opciones_brocha["c_copiada"] = true
	brocha = "c"
	elegida = Vector2i(-1, -1)
	_marcar_brocha()
	_armar_panel_pieza()
	lienzo.queue_redraw()
	estado.text = "Computadora copiada: haz clic en casillas vacías para poner copias."


func _soltar_compu():
	opciones_brocha.erase("c")
	opciones_brocha.erase("c_copiada")
	_armar_panel_pieza()


func _pegar_compu():
	_aplicar_compu(_opciones_de_brocha("c").duplicate(true))


## Abre el mapa 2D propio de la computadora (copiar: parte del mapa guardado).
func _disenar_desde_taller(opciones: Dictionary, copiar: bool):
	if copiar and opciones["dentro"].is_empty():
		var otro = Formato.leer(opciones["mapa"])
		if otro.get("modo", "") == "plataforma":
			otro["momento"] = ""
			opciones["dentro"] = otro
	if opciones["dentro"].is_empty():
		var nuevo = Formato.interior_nuevo("plataforma")
		nuevo["nombre"] = "mapa de la computadora"
		opciones["dentro"] = nuevo
	_cerrar_ventana()
	_aplicar_compu(opciones)
	_editar_interior()


func _probar_desde_taller(opciones: Dictionary):
	_cerrar_ventana()
	_aplicar_compu(opciones)
	_probar_compu(opciones, true)


func _probar_elegida():
	var opciones = Formato.opciones_de(mapa, elegida.x, elegida.y)
	var fallas = Compu.revisar(opciones)["errores"]
	if opciones["tipo"] == "plataforma" and not opciones["dentro"].is_empty():
		fallas.append_array(Formato.revisar(opciones["dentro"], true)["errores"])
	if not fallas.is_empty():
		estado.text = "No se puede probar todavía. " + fallas[0]
		return
	_probar_compu(opciones)


## Juega solo esa computadora, con su reto. Al salir se regresa aquí.
func _probar_compu(opciones: Dictionary, con_taller = false):
	Formato.escribir(mapa_raiz, BORRADOR)
	Game.editor_estado = _estado_actual()
	if con_taller:
		Game.editor_estado["taller"] = elegida
	Game.compu_prueba = opciones.duplicate(true)
	Game.ir_a.emit("laboratorio")


## ¿Lo que estás viendo es el mapa 2D propio de una computadora?
func _en_compu() -> bool:
	return not camino.is_empty() and _compu_del_camino().has("tipo")


## Las opciones de la pieza por la que entraste ({} si no entraste por ninguna).
func _compu_del_camino() -> Dictionary:
	if camino.is_empty():
		return {}
	var m = mapa_raiz
	for i in camino.size() - 1:
		m = _interior_de_paso(m, camino[i])
	var paso = camino.back()
	var planta = Formato.plantas(m)[paso.z]
	if Formato.letra(planta, paso.x, paso.y) != "c":
		return {}
	return Formato.opciones_de(planta, paso.x, paso.y)


func _volver_a_compu():
	_volver_afuera()
	_abrir_taller()


# ------------------------------------------------------------ casetas
func _panel_caseta(seleccion, actuales):
	var copiada = _opciones_de_brocha("C")
	_selector(panel_pieza, "Ancho (longitud)", [[1, "1 casilla"], [3, "3 casillas"], [5, "5 casillas"],
		[7, "7 casillas"], [9, "9 casillas"], [11, "11 casillas"]],
		int(actuales["ancho"]), _cambiar_opcion.bind("ancho"))
	_selector(panel_pieza, "Fondo (hacia atrás)", _numeros(Formato.CASETA_FONDO),
		int(actuales["profundidad"]), _cambiar_opcion.bind("profundidad"))
	_selector(panel_pieza, "Alto (solo cómo se ve)", _numeros(Formato.CASETA_ALTO),
		int(actuales["alto"]), _cambiar_opcion.bind("alto"))
	if seleccion:
		var cabe_en = Formato.huellas(mapa)[elegida].size
		if cabe_en.x < int(actuales["ancho"]) or cabe_en.y < int(actuales["profundidad"]):
			panel_pieza.add_child(UI.parrafo("Aquí solo cabe de %d x %d: despeja las casillas de alrededor." % [cabe_en.x, cabe_en.y], LETRA - 1))
	if not seleccion:
		if copiada["dentro"].is_empty():
			panel_pieza.add_child(UI.parrafo("Cada caseta que pongas ya trae un cuarto en blanco. Doble clic en ella para diseñarlo.", LETRA - 1))
		else:
			panel_pieza.add_child(UI.parrafo("El pincel pone copias con este interior: %s." % _resumen(copiada["dentro"]), LETRA - 1))
			panel_pieza.add_child(_boton("Volver a casetas nuevas", _soltar_copia))
		return
	_campo(panel_pieza, "Letrero de acción (vacío: Entrar a la caseta)", actuales["interaccion"],
		_cambiar_texto.bind("interaccion"))
	var interior = _interior_en(mapa, elegida)
	var cabe = camino.size() < Formato.FONDO_MAXIMO
	if interior.is_empty():
		panel_pieza.add_child(UI.parrafo("Sin interior: es solo decoración.", LETRA - 1))
		if cabe:
			panel_pieza.add_child(_boton("Crear interior 2.5D", _crear_interior.bind("sala")))
			panel_pieza.add_child(_boton("Crear interior 2D", _crear_interior.bind("plataforma")))
	else:
		panel_pieza.add_child(UI.parrafo("Interior: %s." % _resumen(interior), LETRA - 1))
		panel_pieza.add_child(_boton("Editar interior (o doble clic)", _editar_interior))
		if cabe:
			var otro = "sala" if interior["modo"] == "plataforma" else "plataforma"
			var nombre_otro = "2.5D" if otro == "sala" else "2D"
			panel_pieza.add_child(_boton("Cambiar a %s (en blanco)" % nombre_otro, _crear_interior.bind(otro)))
		panel_pieza.add_child(_boton("Copiar caseta", _copiar_caseta))
		panel_pieza.add_child(_boton("Guardar interior aparte", _guardar_interior))
		panel_pieza.add_child(_boton("Quitar interior", _poner_interior.bind({})))
	if not cabe:
		panel_pieza.add_child(UI.parrafo("Ya no caben más casetas una dentro de otra.", LETRA - 1))
		return
	panel_pieza.add_child(_boton("Usar un mapa guardado", _ventana_interior))
	if not copiada["dentro"].is_empty():
		panel_pieza.add_child(_boton("Pegar la caseta copiada", _pegar_caseta))


func _numeros(limite) -> Array:
	var pares = []
	for n in range(limite[0], limite[1] + 1):
		pares.append([n, str(n)])
	return pares


func _resumen(m) -> String:
	var tipo = "2D" if m["modo"] == "plataforma" else "2.5D"
	var texto = "%s (%s, %d x %d" % [m["nombre"], tipo, Formato.columnas(m), Formato.renglones(m)]
	if Formato.plantas(m).size() > 1:
		texto += ", %d pisos" % Formato.plantas(m).size()
	return texto + ")"


## El mapa guardado dentro de la caseta o computadora de esa casilla ({} si no hay).
func _interior_en(m, celda: Vector2i) -> Dictionary:
	if m["modo"] != "sala" or not ["C", "c"].has(Formato.letra(m, celda.x, celda.y)):
		return {}
	return m["datos"].get(Formato.clave(celda.x, celda.y), {}).get("dentro", {})


## Cuántas casetas, una dentro de otra, trae un mapa.
func _fondo(m) -> int:
	var maximo = 0
	for planta in Formato.plantas(m):
		for y in Formato.renglones(planta):
			for x in Formato.columnas(planta):
				if Formato.letra(planta, x, y) != "C":
					continue
				var interior = _interior_en(planta, Vector2i(x, y))
				if not interior.is_empty():
					maximo = maxi(maximo, 1 + _fondo(interior))
	return maximo


## ¿Ese interior se puede poner en una caseta del mapa que estás viendo?
func _si_cabe(interior: Dictionary) -> bool:
	if interior.is_empty() or camino.size() + 1 + _fondo(interior) <= Formato.FONDO_MAXIMO:
		return true
	estado.text = "No cabe: serían demasiadas casetas una dentro de otra."
	return false


func _poner_interior(interior: Dictionary):
	if elegida.x < 0:
		return
	_recordar()
	_datos_de(elegida)["dentro"] = interior
	sucio = true
	_armar_panel_pieza()
	_revisar()


func _interior_en_blanco(modo) -> Dictionary:
	var jugador = edificio["jugador"] if modo == "sala" else ""
	return Formato.interior_nuevo(modo, jugador, edificio["musica"])


func _crear_interior(modo):
	_poner_interior(_interior_en_blanco(modo))
	_editar_interior()


## Doble clic: entra a diseñar la caseta (si no tenía interior, se le pone).
func _abrir_caseta(celda: Vector2i):
	_seleccionar(celda)
	if not _interior_en(mapa, celda).is_empty():
		_editar_interior()
	elif camino.size() < Formato.FONDO_MAXIMO:
		_crear_interior("sala")


func _editar_interior():
	if elegida.x < 0 or _interior_en(mapa, elegida).is_empty():
		return
	camino.append(Vector3i(elegida.x, elegida.y, planta_actual))
	planta_actual = 0
	_resolver_camino()
	_cargar_en_pantalla()
	_poner_vista(Vector2i.ZERO)


func _volver_afuera():
	if camino.is_empty():
		return
	var paso = camino.pop_back()
	var puerta = Vector2i(paso.x, paso.y)
	planta_actual = paso.z
	_resolver_camino()
	_cargar_en_pantalla()
	_seleccionar(puerta)
	_poner_vista(Vector2i(puerta * zoom - Vector2i(rodillo.size / 2.0)))


## Deja en "edificio" y "mapa" lo que toca según la room, las casetas y el piso.
func _resolver_camino():
	if historia_id != "":
		edificio = mapa_raiz
	else:
		if room_actual != "principal" and not mapa_raiz.get("rooms", {}).has(room_actual):
			room_actual = "principal"
		edificio = Formato.obtener_room(mapa_raiz, room_actual)
		if edificio.is_empty():
			room_actual = "principal"
			edificio = mapa_raiz
	var buenos = []
	for paso in camino:
		var interior = _interior_de_paso(edificio, paso)
		if interior.is_empty():
			break
		edificio = interior
		buenos.append(paso)
	camino = buenos
	var todas = Formato.plantas(edificio)
	planta_actual = clampi(planta_actual, 0, todas.size() - 1)
	mapa = todas[planta_actual]


func _armar_barra_rooms():
	_vaciar(barra_rooms)
	barra_rooms.visible = camino.is_empty() and historia_id == ""
	if not barra_rooms.visible:
		return
	barra_rooms.add_child(UI.etiqueta("Rooms:", LETRA))
	var lista = Formato.lista_rooms(mapa_raiz)
	for r in lista:
		var etiqueta = "%s [%s]" % [r["nombre"], "2D" if r["modo"] == "plataforma" else "2.5D"]
		var b = _boton(etiqueta, _ir_a_room.bind(r["id"]))
		if r["id"] == room_actual:
			b.add_theme_stylebox_override("normal", UI.estilo(UI.BORDE, UI.ACENTO))
		barra_rooms.add_child(b)
	barra_rooms.add_child(_boton("+ Room 2.5D", _agregar_room.bind("sala")))
	barra_rooms.add_child(_boton("+ Room 2D", _agregar_room.bind("plataforma")))
	if room_actual != "principal":
		barra_rooms.add_child(_boton("Quitar room", _pedir_quitar_room))
	var otro_nombre = "2D" if edificio["modo"] == "sala" else "2.5D"
	barra_rooms.add_child(_boton("Editar en vista %s" % otro_nombre, _alternar_modo_room))


func _ir_a_room(id: String):
	if id == room_actual and camino.is_empty():
		return
	room_actual = id
	camino = []
	planta_actual = 0
	_resolver_camino()
	_cargar_en_pantalla()
	_poner_vista(Vector2i.ZERO)


func _agregar_room(modo_room: String):
	_recordar()
	var rid = Formato.agregar_room(mapa_raiz, modo_room)
	if modo_room == "plataforma" and bool(mapa_raiz.get("pantalla_completa", false)):
		var nueva_r = mapa_raiz["rooms"][rid]
		nueva_r["pantalla_completa"] = true
		Formato.redimensionar(nueva_r, maxi(Formato.columnas(nueva_r), Formato.VISTA_PLATAFORMA_FULL.x), maxi(Formato.renglones(nueva_r), Formato.VISTA_PLATAFORMA_FULL.y))
	sucio = true
	room_actual = rid
	camino = []
	planta_actual = 0
	_resolver_camino()
	_cargar_en_pantalla()
	estado.text = "Room nueva creada (%s). Conéctala con un Portal (O)." % ("2D" if modo_room == "plataforma" else "2.5D")


func _pedir_quitar_room():
	if room_actual == "principal":
		return
	var col = _abrir_ventana("¿Quitar la room «%s»?" % edificio["nombre"])
	col.add_child(UI.parrafo("Se borrarán sus piezas y portales hacia ella quedarán sueltos. Deshacer lo regresa.", LETRA - 1))
	col.add_child(_boton("Quitar room", _quitar_room))
	col.add_child(_boton("Cancelar", _cerrar_ventana))


func _quitar_room():
	_cerrar_ventana()
	if room_actual == "principal":
		return
	_recordar()
	Formato.quitar_room(mapa_raiz, room_actual)
	room_actual = "principal"
	planta_actual = 0
	sucio = true
	_resolver_camino()
	_cargar_en_pantalla()


func _alternar_modo_room():
	var nuevo_modo = "plataforma" if edificio["modo"] == "sala" else "sala"
	_recordar()
	Formato.convertir_modo_room(edificio, nuevo_modo)
	planta_actual = 0
	sucio = true
	_resolver_camino()
	_cargar_en_pantalla()
	estado.text = "Room cambiada a vista/modo %s conservando sus datos." % ("2D" if nuevo_modo == "plataforma" else "2.5D")


func _interior_de_paso(m, paso: Vector3i) -> Dictionary:
	var todas = Formato.plantas(m)
	if paso.z >= todas.size():
		return {}
	return _interior_en(todas[paso.z], Vector2i(paso.x, paso.y))


func _armar_barra_dentro():
	barra_dentro.visible = not camino.is_empty() or historia_id != ""
	boton_afuera.visible = not camino.is_empty()
	if not barra_dentro.visible:
		return
	var primero = mapa_raiz["nombre"]
	if historia_id != "":
		primero = "Historia: " + Historia.nombre_de(historia_id)
	var partes = PackedStringArray([primero])
	var m = mapa_raiz
	for paso in camino:
		var planta = Formato.plantas(m)[paso.z]
		var que = "computadora" if Formato.letra(planta, paso.x, paso.y) == "c" else "caseta"
		m = _interior_de_paso(m, paso)
		var donde = "%s (%d, %d)" % [que, paso.x + 1, paso.y + 1]
		if paso.z > 0:
			donde += " del %s" % Formato.nombre_planta(paso.z)
		partes.append("%s: %s" % [donde, m["nombre"]])
	dentro_lbl.text = "Estás adentro:  " + "  >  ".join(partes)
	if not camino.is_empty():
		dentro_lbl.text += "     (Esc: volver afuera)"


# ------------------------------------------------------------ pisos
func _armar_barra_pisos():
	_vaciar(barra_pisos)
	barra_pisos.visible = edificio["modo"] == "sala"
	if not barra_pisos.visible:
		return
	var total = Formato.plantas(edificio).size()
	barra_pisos.add_child(UI.etiqueta("Pisos:", LETRA))
	for n in total:
		var b = _boton(Formato.nombre_planta(n), _ir_a_planta.bind(n))
		if n == planta_actual:
			b.add_theme_stylebox_override("normal", UI.estilo(UI.BORDE, UI.ACENTO))
		barra_pisos.add_child(b)
	if total < Formato.PLANTAS_MAXIMAS:
		barra_pisos.add_child(_boton("+ Agregar piso", _agregar_planta))
	if total > 1:
		barra_pisos.add_child(_boton("Quitar el de arriba", _pedir_quitar_planta))
		barra_pisos.add_child(_boton("Calcar el de abajo: %s" % ("sí" if ver_calco else "no"), _alternar_calco))


func _ir_a_planta(n):
	if n < 0 or n >= Formato.plantas(edificio).size() or n == planta_actual:
		return
	planta_actual = n
	_resolver_camino()
	_cargar_en_pantalla()


func _agregar_planta():
	_recordar()
	var n = Formato.agregar_planta(edificio)
	if n < 0:
		return
	sucio = true
	_ir_a_planta(n)
	estado.text = "%s agregado. Se llega con una escalera que sube en el de abajo." % Formato.nombre_planta(n)


func _pedir_quitar_planta():
	var todas = Formato.plantas(edificio)
	if todas.size() < 2:
		return
	var arriba = todas[todas.size() - 1]
	if Formato.contar(arriba).get(".", 0) == Formato.columnas(arriba) * Formato.renglones(arriba):
		_quitar_planta()
		return
	var col = _abrir_ventana("¿Quitar el %s con todo lo que tiene?" % Formato.nombre_planta(todas.size() - 1))
	col.add_child(UI.parrafo("También se quitan las escaleras que subían ahí. Deshacer lo regresa.", LETRA - 1))
	col.add_child(_boton("Quitar el piso", _quitar_planta))
	col.add_child(_boton("Cancelar", _cerrar_ventana))


func _quitar_planta():
	_cerrar_ventana()
	_recordar()
	if not Formato.quitar_planta(edificio):
		return
	var todas = Formato.plantas(edificio)
	var ultima_planta = todas[todas.size() - 1]
	for y in Formato.renglones(ultima_planta):
		for x in Formato.columnas(ultima_planta):
			if Formato.letra(ultima_planta, x, y) == "U":
				Formato.poner(ultima_planta, x, y, ".")
	sucio = true
	_resolver_camino()
	_cargar_en_pantalla()
	estado.text = "Piso quitado. Deshacer lo regresa."


func _alternar_calco():
	ver_calco = not ver_calco
	_armar_barra_pisos()
	lienzo.queue_redraw()


# ------------------------------------------------------------ portales
func _panel_portal(seleccion: bool, actuales: Dictionary):
	if not seleccion:
		panel_pieza.add_child(UI.parrafo("Coloca el portal en el mapa para elegir su room y portal destino, activación (tocar o interactuar) y condición.", LETRA - 1))
		return
	_campo(panel_pieza, "Nombre / ID de este portal (opcional)",
		str(actuales.get("nombre", "")), _cambiar_texto.bind("nombre"))
	var rooms_opc = [["", "Misma room (teletransporte)"]]
	for r in Formato.lista_rooms(mapa_raiz):
		var suf = " [actual]" if r["id"] == room_actual else ""
		rooms_opc.append([r["id"], "%s (%s)%s" % [r["nombre"], "2D" if r["modo"] == "plataforma" else "2.5D", suf]])
	var dest_id = str(actuales.get("destino_room", ""))
	_selector(panel_pieza, "Room destino", rooms_opc, dest_id, _cambiar_portal_room)
	var dest_room = edificio if dest_id == "" else Formato.obtener_room(mapa_raiz, dest_id)
	var dest_portal = str(actuales.get("destino_portal", ""))
	var portales_opc = [["", "Manual (Spawn X/Y o inicio P)"]]
	var misma_room = dest_id == "" or dest_id == room_actual
	if not dest_room.is_empty():
		var n_pisos_dest = Formato.plantas(dest_room).size()
		for p in Formato.portales_de_room(dest_room):
			if misma_room and p["planta"] == planta_actual and p["x"] == elegida.x and p["y"] == elegida.y:
				continue
			var tit = p["nombre"] if p["nombre"] != "" else "Portal"
			var etiqueta = "%s (%d, %d)" % [tit, p["x"] + 1, p["y"] + 1]
			if n_pisos_dest > 1:
				etiqueta += " — %s" % Formato.nombre_planta(p["planta"])
			portales_opc.append([p["clave"], etiqueta])
	_selector(panel_pieza, "Portal destino", portales_opc, dest_portal, _cambiar_portal_destino)
	if not dest_room.is_empty() and dest_room.get("modo", "sala") == "sala":
		var todas_p = Formato.plantas(dest_room)
		if todas_p.size() > 1:
			var pisos_opc = []
			for i in todas_p.size():
				pisos_opc.append([i, Formato.nombre_planta(i)])
			_selector(panel_pieza, "Piso destino", pisos_opc, int(actuales.get("destino_planta", 0)),
				_cambiar_portal_int.bind("destino_planta"))
	var max_x = maxi(59, Formato.columnas(dest_room) - 1) if not dest_room.is_empty() else 79
	var max_y = maxi(39, Formato.renglones(dest_room) - 1) if not dest_room.is_empty() else 39
	_numero(panel_pieza, "Spawn X (-1 = inicio P)", -1, max_x, int(actuales.get("spawn_x", -1)),
		_cambiar_portal_int.bind("spawn_x"))
	_numero(panel_pieza, "Spawn Y (-1 = inicio P)", -1, max_y, int(actuales.get("spawn_y", -1)),
		_cambiar_portal_int.bind("spawn_y"))
	if not dest_room.is_empty() and camino.is_empty():
		panel_pieza.add_child(_boton("Elegir spawn en el mapa destino", _elegir_spawn_en_destino))
	_selector(panel_pieza, "Modo de activación", Formato.ACTIVACIONES_PORTAL,
		str(actuales.get("activacion", "on_touch")), _cambiar_opcion.bind("activacion"))
	if str(actuales.get("activacion", "on_touch")) == "on_interact":
		_campo(panel_pieza, "Letrero de acción (vacío: Usar portal)",
			str(actuales.get("interaccion", "")), _cambiar_texto.bind("interaccion"))
	_campo_condicion_portal(actuales)
	_campo(panel_pieza, "Aviso si falta condición (opcional)",
		str(actuales.get("aviso", "")), _cambiar_texto.bind("aviso"))


func _campo_condicion_portal(actuales: Dictionary):
	panel_pieza.add_child(UI.etiqueta("Condición (variable, opcional)", LETRA - 1))
	var campo = LineEdit.new()
	campo.add_theme_font_size_override("font_size", LETRA - 1)
	campo.text = str(actuales.get("condicion", ""))
	panel_pieza.add_child(campo)
	var trad = UI.parrafo("", LETRA - 2, Color("9ad7ff"))
	var err = UI.parrafo("", LETRA - 2, Color("ff6b6b"))
	panel_pieza.add_child(trad)
	panel_pieza.add_child(err)
	var refrescar = func(txt):
		var c = Guion.condicion(txt)
		if txt.strip_edges() == "":
			trad.text = "Siempre abierto."
		elif c["terminos"].is_empty():
			trad.text = ""
		else:
			trad.text = "Pide: %s." % c["pide"]
		err.text = "\n".join(PackedStringArray(c["errores"]))
	campo.text_changed.connect(func(txt):
		_cambiar_texto(txt, "condicion")
		refrescar.call(txt)
		_revisar())
	refrescar.call(campo.text)


func _cambiar_portal_room(valor):
	if elegida.x < 0:
		return
	var datos = _datos_de(elegida)
	if str(datos.get("destino_room", "")) == str(valor):
		return
	_recordar()
	datos["destino_room"] = str(valor)
	datos["destino_portal"] = ""
	datos["destino_planta"] = 0
	datos["spawn_x"] = -1
	datos["spawn_y"] = -1
	sucio = true
	_armar_panel_pieza()
	_revisar()
	lienzo.queue_redraw()


func _cambiar_portal_destino(valor):
	if elegida.x < 0:
		return
	var ref = str(valor)
	var datos = _datos_de(elegida)
	if str(datos.get("destino_portal", "")) == ref:
		return
	_recordar()
	datos["destino_portal"] = ref
	if ref != "":
		var dest_id = str(datos.get("destino_room", ""))
		var dest_room = edificio if dest_id == "" else Formato.obtener_room(mapa_raiz, dest_id)
		var p = Formato.resolver_portal_destino(dest_room, ref)
		if not p.is_empty():
			datos["destino_planta"] = int(p["planta"])
			datos["spawn_x"] = int(p["x"])
			datos["spawn_y"] = int(p["y"])
	sucio = true
	_armar_panel_pieza()
	_revisar()
	lienzo.queue_redraw()


func _cambiar_portal_int(valor, campo):
	if elegida.x < 0:
		return
	var v = int(valor)
	var datos = _datos_de(elegida)
	if int(datos.get(campo, -1)) == v:
		return
	_recordar()
	datos[campo] = v
	datos["destino_portal"] = ""
	sucio = true
	_revisar()


func _elegir_spawn_en_destino():
	if elegida.x < 0 or Formato.letra(mapa, elegida.x, elegida.y) != "O":
		return
	var actuales = Formato.opciones_de(mapa, elegida.x, elegida.y)
	var dest_id = str(actuales.get("destino_room", ""))
	if dest_id == "":
		dest_id = room_actual
	var dest_planta = int(actuales.get("destino_planta", 0))
	eligiendo_spawn = {"room": room_actual, "planta": planta_actual, "celda": elegida}
	if dest_id != room_actual:
		room_actual = dest_id
	planta_actual = dest_planta
	_resolver_camino()
	_cargar_en_pantalla()
	estado.text = "Haz clic en la casilla donde aparecerá Kiu al cruzar el portal (Esc cancela)."


func _aplicar_spawn_elegido(celda: Vector2i):
	var info = eligiendo_spawn
	eligiendo_spawn = {}
	var origen_room = Formato.obtener_room(mapa_raiz, info["room"])
	if not origen_room.is_empty():
		var planta_orig = Formato.plantas(origen_room)[clampi(info["planta"], 0, Formato.plantas(origen_room).size() - 1)]
		var k = Formato.clave(info["celda"].x, info["celda"].y)
		if planta_orig["datos"].has(k):
			_recordar()
			planta_orig["datos"][k]["destino_planta"] = planta_actual
			planta_orig["datos"][k]["spawn_x"] = celda.x
			planta_orig["datos"][k]["spawn_y"] = celda.y
			if Formato.letra(mapa, celda.x, celda.y) == "O":
				planta_orig["datos"][k]["destino_portal"] = "%d:%d,%d" % [planta_actual, celda.x, celda.y]
			else:
				planta_orig["datos"][k]["destino_portal"] = ""
			sucio = true
	room_actual = info["room"]
	planta_actual = info["planta"]
	_resolver_camino()
	_cargar_en_pantalla()
	_seleccionar(info["celda"])
	estado.text = "Spawn del portal fijado en (%d, %d)." % [celda.x + 1, celda.y + 1]


# ------------------------------------------------------------ escaleras
func _panel_escalera(c, seleccion, actuales):
	var hacia = "arriba" if c == "U" else "abajo"
	if not seleccion:
		panel_pieza.add_child(UI.parrafo("Al ponerla se une con una suelta del piso de %s; si no hay, se crea su par ahí (y el piso, si hace falta)." % hacia, LETRA - 1))
		return
	_selector_grupo("Grupo (une las dos puntas)", actuales)
	var otra = Formato.pareja(edificio, planta_actual, elegida.x, elegida.y)
	if otra.x < 0:
		panel_pieza.add_child(UI.parrafo("Todavía no tiene par en el piso de %s." % hacia, LETRA - 1))
		return
	panel_pieza.add_child(UI.parrafo("Lleva al %s, casilla (%d, %d)." % [
		Formato.nombre_planta(otra.z), otra.x + 1, otra.y + 1], LETRA - 1))
	panel_pieza.add_child(_boton("Ir a su par", _ir_a_pieza.bind(otra)))
	var verbo = "Subir" if c == "U" else "Bajar"
	_campo(panel_pieza, "Letrero de acción (vacío: %s al %s)" % [verbo, Formato.nombre_planta(otra.z)],
		actuales["interaccion"], _cambiar_texto.bind("interaccion"))


func _ir_a_pieza(donde: Vector3i):
	_ir_a_planta(donde.z)
	_seleccionar(Vector2i(donde.x, donde.y))
	_poner_vista(Vector2i(Vector2i(donde.x, donde.y) * zoom - Vector2i(rodillo.size / 2.0)))


## Un grupo que no usen las escaleras entre el piso "bajo" y el de encima.
func _grupo_libre(bajo) -> String:
	var usados = {}
	var todas = Formato.plantas(edificio)
	for par in [[bajo, "U"], [bajo + 1, "B"]]:
		if par[0] >= todas.size():
			continue
		var planta = todas[par[0]]
		for y in Formato.renglones(planta):
			for x in Formato.columnas(planta):
				if Formato.letra(planta, x, y) == par[1]:
					usados[Formato.opciones_de(planta, x, y)["grupo"]] = true
	for grupo in Formato.GRUPOS:
		if not usados.has(grupo):
			return grupo
	return ""


## Una escalera no queda sola: toma el grupo de una suelta del otro piso o crea su
## par en la misma casilla (y el piso, si todavía no existe). Regresa sus opciones.
func _unir_escalera(c, celda: Vector2i) -> Dictionary:
	var otro = planta_actual + (1 if c == "U" else -1)
	var par = "B" if c == "U" else "U"
	if otro >= Formato.plantas(edificio).size():
		Formato.agregar_planta(edificio)
		_armar_barra_pisos()
	var alla = Formato.plantas(edificio)[otro]
	var donde = Formato.nombre_planta(otro)
	for y in Formato.renglones(alla):
		for x in Formato.columnas(alla):
			if Formato.letra(alla, x, y) == par and Formato.pareja(edificio, otro, x, y).x < 0:
				estado.text = "Unida con la del %s, casilla (%d, %d)." % [donde, x + 1, y + 1]
				return {"grupo": Formato.opciones_de(alla, x, y)["grupo"]}
	var grupo = _grupo_libre(mini(planta_actual, otro))
	if grupo == "":
		estado.text = "Ya hay %d escaleras entre esos dos pisos: esta quedó sin par propio." % Formato.GRUPOS.size()
		return {"grupo": Formato.GRUPOS[0]}
	var lugar = celda
	if Formato.letra(alla, celda.x, celda.y) != ".":
		lugar = Formato._hueco(alla, celda)
	if lugar.x < 0:
		estado.text = "En el %s no hay lugar para su par." % donde
	else:
		Formato.poner(alla, lugar.x, lugar.y, par, {"grupo": grupo})
		estado.text = "Su par quedó en el %s, casilla (%d, %d)." % [donde, lugar.x + 1, lugar.y + 1]
	return {"grupo": grupo}


## Deja el pincel poniendo copias de la caseta elegida.
func _copiar_caseta():
	opciones_brocha["C"] = _datos_de(elegida).duplicate(true)
	brocha = "C"
	elegida = Vector2i(-1, -1)
	_marcar_brocha()
	_armar_panel_pieza()
	lienzo.queue_redraw()
	estado.text = "Caseta copiada: haz clic en casillas vacías para poner copias."


func _soltar_copia():
	opciones_brocha["C"] = Formato.OPCIONES["C"].duplicate(true)
	_armar_panel_pieza()


func _pegar_caseta():
	var copia = _opciones_de_brocha("C").duplicate(true)
	if elegida.x < 0 or not _si_cabe(copia["dentro"]):
		return
	_recordar()
	mapa["datos"][Formato.clave(elegida.x, elegida.y)] = copia
	sucio = true
	_armar_panel_pieza()
	_revisar()


## El interior de la caseta elegida, como un mapa más de la lista.
func _guardar_interior():
	var copia = _interior_en(mapa, elegida).duplicate(true)
	if copia.is_empty():
		return
	var destino = Formato.ruta_libre(copia["nombre"])
	if Formato.escribir(copia, destino):
		estado.text = "Interior guardado aparte en %s" % destino
	else:
		estado.text = "No se pudo guardar en %s" % destino


func _ventana_interior():
	var col = _abrir_ventana("¿Qué mapa va adentro? (se pone una copia)")
	var filas = _filas_con_rollo(col)
	for entrada in Formato.listar():
		filas.add_child(_boton(_renglon_de_lista(entrada), _usar_mapa.bind(entrada["ruta"])))
	col.add_child(_boton("Cancelar", _cerrar_ventana))


func _usar_mapa(de_donde):
	_cerrar_ventana()
	var otro = Formato.leer(de_donde)
	if otro.is_empty():
		estado.text = "No se pudo leer %s" % de_donde
		return
	if not _si_cabe(otro):
		return
	otro["momento"] = ""
	_poner_interior(otro)


func _cambiar_opcion(valor, campo):
	var c = _letra_activa()
	if elegida.x >= 0:
		var datos = _datos_de(elegida)
		if datos[campo] == valor:
			return
		_recordar()
		# Cambiar el grupo de una escalera también cambia el de su par.
		var otra = Vector3i(-1, -1, -1)
		if campo == "grupo" and Formato.ESCALERAS.has(c):
			otra = Formato.pareja(edificio, planta_actual, elegida.x, elegida.y)
		datos[campo] = valor
		if otra.x >= 0:
			var alla = Formato.plantas(edificio)[otra.z]
			var suyas = Formato.opciones_de(alla, otra.x, otra.y)
			suyas["grupo"] = valor
			alla["datos"][Formato.clave(otra.x, otra.y)] = suyas
		sucio = true
		_revisar()
		lienzo.queue_redraw()
	# El pincel recuerda cómo es la pieza, pero no lo que es solo de una.
	if not ["voz", "entrada", "despues"].has(campo):
		_opciones_de_brocha(c)[campo] = valor
	_armar_panel_pieza()
	lienzo.queue_redraw()


## La visión no vuelve a armar el panel, para poder seguir picando las flechitas.
func _cambiar_vision(valor):
	var vision = int(valor)
	var c = _letra_activa()
	if elegida.x >= 0:
		var datos = _datos_de(elegida)
		if datos["vision"] == vision:
			return
		_recordar()
		datos["vision"] = vision
		sucio = true
	_opciones_de_brocha(c)["vision"] = vision
	lienzo.queue_redraw()


## Textos que se van escribiendo (solo de la pieza elegida).
func _cambiar_texto(valor, campo):
	var c = _letra_activa()
	if elegida.x >= 0:
		var lc = Formato.letra(mapa, elegida.x, elegida.y)
		if not Formato.OPCIONES.get(lc, {}).has(campo):
			return
		var datos = _datos_de(elegida)
		if datos.get(campo, "") == valor:
			return
		if not texto_anotado:
			_recordar()
			texto_anotado = true
		datos[campo] = valor
		sucio = true
		_revisar()
		lienzo.queue_redraw()
	elif Formato.OPCIONES.get(c, {}).has(campo):
		_opciones_de_brocha(c)[campo] = valor
		lienzo.queue_redraw()


# ------------------------------------------------------------ panel del mapa
func _armar_panel_mapa():
	_vaciar(panel_mapa)
	var plano = mapa["modo"] == "plataforma"
	var adentro = _es_interior()
	var tipo = "2D" if plano else "2.5D"
	_encabezado(panel_mapa, ("Interior " if adentro else "Mapa ") + tipo)
	if Formato.plantas(edificio).size() > 1:
		panel_mapa.add_child(UI.parrafo("El tamaño y el suelo son de cada piso (estás en el %s). Lo demás es de todos." % Formato.nombre_planta(planta_actual), LETRA - 2))
	var en_compu = _en_compu()
	if en_compu:
		panel_mapa.add_child(UI.parrafo("Es el mapa de una computadora: llegar a la meta la resuelve. PROBAR la juega con su reto. Esc: volver.", LETRA - 1))
		panel_mapa.add_child(_boton("Volver a la computadora", _volver_a_compu))
	elif adentro:
		var como_sale = "Llegar a la meta o picar B" if plano else "Pisar la salida"
		panel_mapa.add_child(UI.parrafo("%s regresa afuera." % como_sale, LETRA - 1))
	var limite = Formato.LIMITES[mapa["modo"]]
	_numero(panel_mapa, "Ancho (casillas)", limite[0], limite[1], Formato.columnas(mapa), _cambiar_ancho)
	_numero(panel_mapa, "Alto (casillas)", limite[2], limite[3], Formato.renglones(mapa), _cambiar_alto)
	if plano:
		var vista_2d = Formato.VISTA_PLATAFORMA_FULL if bool(edificio.get("pantalla_completa", false)) else Formato.VISTA["plataforma"]
		panel_mapa.add_child(UI.parrafo("La altura crece por arriba. En pantalla caben %d×%d casillas y la vista sigue al personaje." % [vista_2d.x, vista_2d.y], LETRA - 2))
		var cb_full = CheckBox.new()
		cb_full.text = "Pantalla completa (32×18)"
		cb_full.add_theme_font_size_override("font_size", LETRA - 1)
		cb_full.focus_mode = Control.FOCUS_NONE
		cb_full.button_pressed = bool(edificio.get("pantalla_completa", false))
		cb_full.toggled.connect(func(v):
			_recordar()
			edificio["pantalla_completa"] = v
			if v:
				var w_act = Formato.columnas(mapa)
				var h_act = Formato.renglones(mapa)
				if w_act < Formato.VISTA_PLATAFORMA_FULL.x or h_act < Formato.VISTA_PLATAFORMA_FULL.y:
					Formato.redimensionar(mapa, maxi(w_act, Formato.VISTA_PLATAFORMA_FULL.x), maxi(h_act, Formato.VISTA_PLATAFORMA_FULL.y))
					_ajustar_lienzo()
					lienzo.queue_redraw()
				estado.text = "Mapa 2D en pantalla completa (32×18)."
			else:
				estado.text = "Mapa 2D en ventana normal (20×10)."
			sucio = true
			_armar_panel_mapa())
		panel_mapa.add_child(cb_full)
	var jugadores = []
	for quien in Formato.JUGADORES:
		var normal = "Normal (el científico)" if plano else "Normal (Kiu)"
		jugadores.append([quien, normal if quien == "" else Formato.NOMBRES_JUGADOR[quien]])
	_selector(panel_mapa, "A quién controlas", jugadores, edificio["jugador"], _cambiar_mapa.bind("jugador"))
	if plano:
		var fondos = [["", Formato.nombre_fondo("")]]
		for fondo in Formato.fondos():
			fondos.append([fondo, Formato.nombre_fondo(fondo)])
		_selector(panel_mapa, "Fondo", fondos, edificio["fondo"], _cambiar_mapa.bind("fondo"))
	if en_compu:
		panel_mapa.add_child(UI.parrafo("Si la computadora tiene su propio personaje o fondo, mandan esos.", LETRA - 2))
		return
	if not plano:
		var suelos = []
		for suelo in Formato.PISOS:
			suelos.append([suelo, suelo.trim_prefix("piso_").capitalize()])
		_selector(panel_mapa, "Suelo", suelos, mapa["piso"], _cambiar_mapa.bind("piso"))
		if not adentro:
			_selector(panel_mapa, "La salida pide", Formato.REQUISITOS, edificio["salida"],
				_cambiar_mapa.bind("salida"))
			var pide = _area(panel_mapa, "La salida también pide (una condición por renglón)",
				edificio.get("salida_si", ""), _escribir_y_revisar.bind("salida_si"), 84)
			pide.syntax_highlighter = _resaltador()
			panel_mapa.add_child(UI.parrafo("Ej.: hablar_1 && GALLINAS >= 3  # comentario. Se juntan con && (y), || (o), ! (no) y paréntesis; se comparan con == != < > <= >=. Deben cumplirse todos los renglones. En MAYÚSCULAS van las palabras del juego (GALLINAS, OBEDIENCIA, DESOBEDIENCIA, LLAVES...); las demás son variables que se llenan en un diálogo con  > taco = True.", LETRA - 2))
			_explicar_salida(panel_mapa, pide)
			_campo(panel_mapa, "Aviso en la salida si falta (opcional)", edificio.get("salida_pista", ""),
				_escribir_mapa.bind("salida_pista"))
		var casilla = CheckBox.new()
		var cb_bordes = CheckBox.new()
		cb_bordes.text = "Bordes en todo el perímetro"
		cb_bordes.add_theme_font_size_override("font_size", LETRA - 1)
		cb_bordes.focus_mode = Control.FOCUS_NONE
		cb_bordes.button_pressed = bool(edificio.get("bordes", false))
		cb_bordes.toggled.connect(func(v):
			_recordar()
			edificio["bordes"] = v
			sucio = true)
		panel_mapa.add_child(cb_bordes)
		casilla.text = "Órdenes (obedecer o no)"
		casilla.add_theme_font_size_override("font_size", LETRA - 1)
		casilla.focus_mode = Control.FOCUS_NONE
		casilla.button_pressed = edificio["ordenes"]
		casilla.toggled.connect(_cambiar_mapa.bind("ordenes"))
		panel_mapa.add_child(casilla)
		_campo(panel_mapa, "Objetivo en pantalla (opcional)", edificio["objetivo"], _escribir_mapa.bind("objetivo"))
	var rolas = []
	if adentro:
		rolas.append(["", "La misma de afuera"])
	for rola in Formato.musicas():
		rolas.append([rola, rola])
	_selector(panel_mapa, "Música", rolas, edificio["musica"], _cambiar_musica)
	_armar_reproductor_musica(panel_mapa)
	panel_mapa.add_child(HSeparator.new())
	var vars_count = edificio.get("variables", []).size()
	panel_mapa.add_child(_boton("Variables de room/mapa (%d)" % vars_count, _abrir_variables))
	var cod_nivel = _area(panel_mapa, "Código del nivel (opcional: main, play_cutscene(\"nombre\"), VAR += 2)", str(edificio.get("codigo", "")),
		_escribir_mapa.bind("codigo"), 95)
	cod_nivel.syntax_highlighter = _resaltador()
	var al_empezar = _area(panel_mapa, "Al empezar (opcional, Nombre: texto)", edificio["intro"],
		_escribir_mapa.bind("intro"))
	_ayuda_guion(panel_mapa, al_empezar, "intro")
	if adentro:
		return
	_selector(panel_mapa, "Aparece en la historia", Formato.MOMENTOS, edificio["momento"],
		_cambiar_mapa.bind("momento"))
	_campo(panel_mapa, "Lugar (estado.ciudad.lugar)", edificio.get("lugar", ""),
		_escribir_y_revisar.bind("lugar"))
	_campo(panel_mapa, "Región (opcional)", edificio.get("region", ""), _escribir_mapa.bind("region"))
	if plano:
		panel_mapa.add_child(UI.parrafo("También puede ir en una computadora: guárdalo y elígelo en una de tipo Mapa 2D (o diseña uno dentro de ella).", LETRA - 1))


func _selector(padre, rotulo, pares, actual, accion: Callable):
	padre.add_child(UI.etiqueta(rotulo, LETRA - 1))
	var lista = OptionButton.new()
	lista.add_theme_font_size_override("font_size", LETRA - 1)
	lista.focus_mode = Control.FOCUS_NONE
	lista.clip_text = true
	var puesto = -1
	for i in pares.size():
		lista.add_item(pares[i][1])
		if pares[i][0] == actual:
			puesto = i
	lista.select(puesto)
	lista.item_selected.connect(_elegido.bind(pares, accion))
	padre.add_child(lista)


func _elegido(indice, pares, accion: Callable):
	accion.call(pares[indice][0])


func _campo(padre, rotulo, valor, accion: Callable):
	padre.add_child(UI.etiqueta(rotulo, LETRA - 1))
	var campo = LineEdit.new()
	campo.add_theme_font_size_override("font_size", LETRA - 1)
	campo.text = valor
	campo.text_changed.connect(accion)
	padre.add_child(campo)


func _area(padre, rotulo, valor, accion: Callable, alto = 120) -> TextEdit:
	padre.add_child(UI.etiqueta(rotulo, LETRA - 1))
	var campo = TextEdit.new()
	campo.custom_minimum_size = Vector2(0, alto)
	campo.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	campo.add_theme_font_size_override("font_size", LETRA - 1)
	campo.text = valor
	campo.text_changed.connect(_texto_largo.bind(campo, accion))
	padre.add_child(campo)
	return campo


func _texto_largo(campo, accion: Callable):
	accion.call(campo.text)


## Colores para lo que pide la salida: palabras del juego, True y False, números, símbolos,
## textos y #comentarios. Una palabra reservada mal escrita no se pinta: así se nota.
func _resaltador() -> CodeHighlighter:
	var colores = CodeHighlighter.new()
	colores.number_color = Color("ffd75e")
	colores.symbol_color = Color("7fd6ff")
	colores.function_color = Color("e6e6f0")
	colores.member_variable_color = Color("e6e6f0")
	for nombre in Guion.RESERVADAS:
		colores.add_keyword_color(nombre, Color("ff9ad5"))
	colores.add_keyword_color("True", Color("8fe388"))
	colores.add_keyword_color("False", Color("8fe388"))
	colores.add_color_region("\"", "\"", Color("ffb86b"))
	colores.add_color_region("#", "", Color("7c7c96"), true)
	return colores


## Debajo del campo de la salida: cómo lo entendió el juego (azul), lo que está mal escrito
## (rojo) y los avisos (amarillo).
func _explicar_salida(padre, campo: TextEdit):
	var traduccion = UI.parrafo("", LETRA - 2, Color("9ad7ff"))
	var fallas = UI.parrafo("", LETRA - 2, Color("ff6b6b"))
	var avisos = UI.parrafo("", LETRA - 2, Color("ffd75e"))
	padre.add_child(traduccion)
	padre.add_child(fallas)
	padre.add_child(avisos)
	campo.text_changed.connect(_poner_explicacion.bind(campo, traduccion, fallas, avisos))
	_poner_explicacion(campo, traduccion, fallas, avisos)


func _poner_explicacion(campo, traduccion, fallas, avisos):
	var pide = Guion.condicion(campo.text)
	if campo.text.strip_edges() == "":
		traduccion.text = "Pide: nada más que lo de arriba."
	elif pide["terminos"].is_empty():
		traduccion.text = ""
	else:
		traduccion.text = "Pide: %s." % pide["pide"]
	if pide["errores"].is_empty():
		fallas.text = ""
	else:
		fallas.text = "Mal escrito (el juego se salta lo que no entiende, y el mapa no entra a la historia):\n" + "\n".join(PackedStringArray(pide["errores"]))
	avisos.text = "\n".join(PackedStringArray(pide["avisos"]))


## Debajo de un texto con diálogo: la ventana de guiones y revisión al momento.
func _ayuda_guion(padre, campo: TextEdit, destino: String):
	padre.add_child(_boton("Abrir editor de guion (preguntas)", _abrir_guion.bind(campo, destino)))
	var revisado = UI.parrafo("", LETRA - 2)
	padre.add_child(revisado)
	campo.text_changed.connect(_revisar_guion.bind(campo, revisado))
	_revisar_guion(campo, revisado)


func _revisar_guion(campo, revisado):
	var guion = Guion.leer(campo.text, "x")
	var lineas = PackedStringArray()
	for falla in guion["errores"]:
		lineas.append("Ojo: " + falla)
	if lineas.is_empty():
		lineas.append("Preguntas en este texto: %d" % guion["preguntas"])
		if not guion["avisos"].is_empty():
			lineas.append("Avisos: %d (míralos en el editor de guion)" % guion["avisos"].size())
	revisado.text = "\n".join(lineas)


## destino: "texto" (la pieza elegida) o "intro" (al empezar el mapa).
func _abrir_guion(campo: TextEdit, destino: String):
	var titulo = "Guion: al empezar el mapa"
	var quien = ""
	if destino == "texto":
		if elegida.x < 0:
			return
		var datos = Formato.opciones_de(mapa, elegida.x, elegida.y)
		quien = datos["quien"].strip_edges()
		if quien == "":
			quien = "Empleado" if Formato.GUARDIAS.has(Formato.letra(mapa, elegida.x, elegida.y)) else "???"
		titulo = "Guion de " + quien
	var texto = campo.text
	campo.release_focus()
	_cerrar_ventana()
	guionista = Guionista.new()
	ventana = guionista
	raiz.add_child(guionista)
	guionista.preparar(titulo, texto, quien, _cerrar_guion.bind(destino), _guardar_guion.bind(destino))


## Lo escrito en la ventana pasa al mapa (con un solo paso de "deshacer").
func _poner_guion(texto: String, destino: String):
	if destino == "texto":
		texto_anotado = false
		_cambiar_texto(texto, "texto")
		texto_anotado = false
	elif edificio["intro"] != texto:
		_recordar()
		edificio["intro"] = texto
		sucio = true
	_armar_panel_pieza()
	_armar_panel_mapa()
	_revisar()


## texto null: se descartó.
func _cerrar_guion(texto, destino: String):
	_cerrar_ventana()
	if texto != null:
		_poner_guion(texto, destino)


func _guardar_guion(texto: String, destino: String) -> bool:
	_poner_guion(texto, destino)
	return _guardar()


func _numero(padre, rotulo, minimo, maximo, actual, accion: Callable):
	padre.add_child(UI.etiqueta(rotulo, LETRA - 1))
	var campo = SpinBox.new()
	campo.min_value = minimo
	campo.max_value = maximo
	campo.value = actual
	campo.value_changed.connect(accion)
	padre.add_child(campo)


func _cambiar_nombre(texto):
	edificio["nombre"] = texto
	sucio = true
	_armar_barra_dentro()
	_armar_barra_rooms()


func _cambiar_musica(valor):
	_cambiar_mapa(valor, "musica")
	if Sonido.esta_reproduciendo() or Sonido.esta_pausada():
		if str(valor) == "":
			Sonido.detener_musica()
		else:
			Sonido.tocar(str(valor))


func _armar_reproductor_musica(padre: VBoxContainer):
	var caja = PanelContainer.new()
	caja.add_theme_stylebox_override("panel", UI.estilo(Color("221a3c"), UI.BORDE, 1))
	padre.add_child(caja)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	caja.add_child(col)
	var fila = HBoxContainer.new()
	fila.add_theme_constant_override("separation", 4)
	col.add_child(fila)
	var b_play = _boton("▶ Play", _musica_play)
	b_play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(b_play)
	var b_pausa = _boton("⏸ Pausa", _musica_pausa)
	b_pausa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(b_pausa)
	var b_stop = _boton("⏹ Stop", _musica_stop)
	b_stop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(b_stop)
	var info_fila = HBoxContainer.new()
	col.add_child(info_fila)
	musica_estado_lbl = UI.etiqueta("Detenida", LETRA - 2, UI.ACENTO)
	musica_estado_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_fila.add_child(musica_estado_lbl)
	musica_tiempo_lbl = UI.etiqueta("0:00 / 0:00", LETRA - 2)
	info_fila.add_child(musica_tiempo_lbl)


func _musica_play():
	var pista = str(edificio.get("musica", ""))
	if pista == "" and not camino.is_empty():
		pista = str(mapa_raiz.get("musica", ""))
	if pista == "":
		estado.text = "Esta room no tiene música asignada."
		return
	Sonido.reproducir_vista_previa(pista)
	_refrescar_tiempo_musica()


func _musica_pausa():
	Sonido.pausar_musica()
	_refrescar_tiempo_musica()


func _musica_stop():
	Sonido.detener_musica()
	_refrescar_tiempo_musica()


func _formato_mmss(seg: float) -> String:
	var s = maxi(0, int(floorf(seg)))
	return "%d:%02d" % [s / 60, s % 60]


func _refrescar_tiempo_musica():
	if musica_tiempo_lbl == null or not is_instance_valid(musica_tiempo_lbl):
		return
	var pos = Sonido.posicion_musica()
	var dur = Sonido.duracion_musica()
	musica_tiempo_lbl.text = "%s / %s" % [_formato_mmss(pos), _formato_mmss(dur)]
	if Sonido.esta_reproduciendo():
		musica_estado_lbl.text = "Reproduciendo"
	elif Sonido.esta_pausada():
		musica_estado_lbl.text = "En pausa"
	else:
		musica_estado_lbl.text = "Detenida"


# ------------------------------------------------------------ variables de room/mapa
func _abrir_variables():
	var col = _abrir_ventana("Variables de «%s»" % edificio["nombre"])
	col.add_child(UI.parrafo("Crea interruptores, contadores o textos. Se pueden usar en condiciones de portales, salidas y guiones.", LETRA - 2))
	if not edificio.has("variables") or not (edificio["variables"] is Array):
		edificio["variables"] = []
	var lista_scroll = _filas_con_rollo(col)
	lista_scroll.get_parent().custom_minimum_size = Vector2(460, 210)
	var vars: Array = edificio["variables"]
	if vars.is_empty():
		lista_scroll.add_child(UI.parrafo("Todavía no hay variables creadas en esta room.", LETRA - 1))
	for i in vars.size():
		var v: Dictionary = vars[i]
		var fila = HBoxContainer.new()
		fila.add_theme_constant_override("separation", 6)
		lista_scroll.add_child(fila)
		var lbl = UI.etiqueta("%s (%s, %s)" % [v["nombre"], v["tipo"], v["alcance"]], LETRA - 2, UI.ACENTO)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(lbl)
		if v["tipo"] == "bool":
			var chk = CheckBox.new()
			chk.text = "Sí" if bool(v["valor"]) else "No"
			chk.button_pressed = bool(v["valor"])
			chk.focus_mode = Control.FOCUS_NONE
			chk.toggled.connect(func(est):
				_recordar()
				v["valor"] = est
				chk.text = "Sí" if est else "No"
				sucio = true)
			fila.add_child(chk)
		elif v["tipo"] == "int":
			var sp = SpinBox.new()
			sp.min_value = -9999
			sp.max_value = 9999
			sp.value = int(v["valor"])
			sp.value_changed.connect(func(val):
				_recordar()
				v["valor"] = int(val)
				sucio = true)
			fila.add_child(sp)
		else:
			var le = LineEdit.new()
			le.custom_minimum_size = Vector2(110, 0)
			le.text = str(v["valor"])
			le.text_changed.connect(func(txt):
				v["valor"] = txt
				sucio = true)
			fila.add_child(le)
		fila.add_child(_boton("X", func():
			_recordar()
			vars.remove_at(i)
			sucio = true
			_armar_panel_mapa()
			_revisar()
			_abrir_variables()))

	col.add_child(HSeparator.new())
	col.add_child(UI.etiqueta("Nueva variable:", LETRA - 1, UI.ACENTO))
	var nueva_fila = HBoxContainer.new()
	nueva_fila.add_theme_constant_override("separation", 6)
	col.add_child(nueva_fila)
	var nombre_ed = LineEdit.new()
	nombre_ed.placeholder_text = "nombre_var"
	nombre_ed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nueva_fila.add_child(nombre_ed)
	var tipo_op = OptionButton.new()
	for t in Formato.TIPOS_VARIABLE:
		tipo_op.add_item(t[1])
	nueva_fila.add_child(tipo_op)
	var alc_op = OptionButton.new()
	for a in Formato.ALCANCES_VARIABLE:
		alc_op.add_item(a[1])
	nueva_fila.add_child(alc_op)
	var err_lbl = UI.etiqueta("", LETRA - 2, Color("ff6b6b"))
	col.add_child(err_lbl)
	var botones_f = HBoxContainer.new()
	col.add_child(botones_f)
	botones_f.add_child(_boton("+ Agregar", func():
		var limpio = Formato.limpiar_nombre_variable(nombre_ed.text)
		if limpio == "" or Guion.es_reservada(limpio):
			err_lbl.text = "Nombre inválido o palabra reservada."
			return
		for ex in vars:
			if ex["nombre"] == limpio:
				err_lbl.text = "Ya existe una variable llamada «%s»." % limpio
				return
		var tipo_sel = Formato.TIPOS_VARIABLE[tipo_op.selected][0]
		var alc_sel = Formato.ALCANCES_VARIABLE[alc_op.selected][0]
		var def_val = false if tipo_sel == "bool" else (0 if tipo_sel == "int" else "")
		_recordar()
		vars.append({"nombre": limpio, "tipo": tipo_sel, "valor": def_val, "alcance": alc_sel})
		sucio = true
		_armar_panel_mapa()
		_revisar()
		_abrir_variables()))
	botones_f.add_child(_boton("Cerrar", _cerrar_ventana))


func _cambiar_mapa(valor, campo):
	# El suelo es de cada piso; lo demás, de todo el mapa.
	var de_quien = mapa if campo == "piso" else edificio
	if de_quien[campo] == valor:
		return
	_recordar()
	de_quien[campo] = valor
	sucio = true
	_revisar()


## Igual, pero para texto que se va escribiendo (sin llenar el "deshacer").
func _escribir_mapa(valor, campo):
	if edificio.get(campo, "") == valor:
		return
	edificio[campo] = valor
	sucio = true


## Igual, y revisa el mapa de nuevo (lo que se escribe cuenta para la revisión).
func _escribir_y_revisar(valor, campo):
	_escribir_mapa(valor, campo)
	_revisar()


func _cambiar_ancho(valor):
	_cambiar_medidas(int(valor), Formato.renglones(mapa))


func _cambiar_alto(valor):
	_cambiar_medidas(Formato.columnas(mapa), int(valor))


func _cambiar_medidas(w, h):
	if w == Formato.columnas(mapa) and h == Formato.renglones(mapa):
		return
	_recordar()
	var fuera = Formato.redimensionar(mapa, w, h)
	elegida = Vector2i(-1, -1)
	sucio = true
	if fuera > 0:
		estado.text = "Al achicar se quitaron %d pieza(s) que quedaron fuera. Deshacer las regresa." % fuera
	_armar_panel_pieza()
	_ajustar_lienzo()
	_revisar()


## ¿Lo que estás viendo es el interior de una caseta?
func _es_interior() -> bool:
	return not camino.is_empty() or historia_id != ""


# ------------------------------------------------------------ pintar
func _instantanea() -> Dictionary:
	return {"mapa": mapa_raiz.duplicate(true), "room": room_actual, "camino": camino.duplicate(),
		"planta": planta_actual}


func _recordar():
	pasado.append(_instantanea())
	if pasado.size() > DESHACER_MAXIMO:
		pasado.pop_front()
	# Lo nuevo borra lo que se podía rehacer.
	futuro.clear()


func _deshacer():
	if pasado.is_empty():
		estado.text = "No hay nada que deshacer."
		return
	futuro.append(_instantanea())
	if futuro.size() > DESHACER_MAXIMO:
		futuro.pop_front()
	_volver_a(pasado.pop_back())


func _rehacer():
	if futuro.is_empty():
		estado.text = "No hay nada que rehacer."
		return
	pasado.append(_instantanea())
	if pasado.size() > DESHACER_MAXIMO:
		pasado.pop_front()
	_volver_a(futuro.pop_back())


func _volver_a(antes: Dictionary):
	mapa_raiz = antes["mapa"]
	room_actual = antes.get("room", "principal")
	camino = antes["camino"]
	planta_actual = antes["planta"]
	_resolver_camino()
	sucio = true
	_cargar_en_pantalla()


func _celda(punto: Vector2) -> Vector2i:
	return Vector2i(int(floorf(punto.x / zoom)), int(floorf(punto.y / zoom)))


func _en_lienzo(evento):
	if not gesto.is_empty() and (evento is InputEventMouseButton or evento is InputEventMouseMotion):
		# Dos dedos puestos: el primero también se cuenta como mouse, y no debe pintar.
		return
	if evento is InputEventMouseButton:
		if evento.button_index == MOUSE_BUTTON_LEFT or evento.button_index == MOUSE_BUTTON_RIGHT:
			if evento.pressed:
				var celda_clic = _celda(evento.position)
				if capa_camaras:
					var idx_cam = _camara_en_celda(celda_clic)
					if evento.button_index == MOUSE_BUTTON_RIGHT and idx_cam >= 0:
						_borrar_camara(idx_cam)
						lienzo.accept_event()
						return
					elif evento.button_index == MOUSE_BUTTON_LEFT and evento.shift_pressed:
						camara_elegida = idx_cam
						_armar_panel_pieza()
						lienzo.queue_redraw()
						lienzo.accept_event()
						return
				if not eligiendo_spawn.is_empty() and evento.button_index == MOUSE_BUTTON_LEFT:
					if Formato.dentro(mapa, celda_clic.x, celda_clic.y):
						_aplicar_spawn_elegido(celda_clic)
						lienzo.accept_event()
					return
				lienzo.grab_focus()
				if pintando == 3 or pintando == 4:
					# Ya se está arrastrando: otro botón no hace nada.
					return
				if evento.double_click and evento.button_index == MOUSE_BUTTON_LEFT and _doble_clic(celda_clic):
					lienzo.accept_event()
					return
				if evento.button_index == MOUSE_BUTTON_LEFT and brocha == "?":
					if Formato.dentro(mapa, celda_clic.x, celda_clic.y) and Formato.letra(mapa, celda_clic.x, celda_clic.y) == "." and not evento.shift_pressed:
						# Clic en casilla vacía con Elegir: permite deslizar si se arrastra.
						pan_desde_celda = true
						_deseleccionar()
						return
					_empezar_arrastre(celda_clic, evento)
					return
				if not Formato.dentro(mapa, celda_clic.x, celda_clic.y):
					# Clic fuera de la cuadrícula: deja pasar a _unhandled_input para panear.
					return
				pintando = 1 if evento.button_index == MOUSE_BUTTON_LEFT else 2
				ultima_celda = celda_clic
				_clic(ultima_celda)
			else:
				pan_desde_celda = false
				if pintando == 3 or pintando == 4:
					if evento.button_index == MOUSE_BUTTON_LEFT:
						_terminar_arrastre(evento)
				elif pintando != 0:
					pintando = 0
					_revisar()
		elif evento.pressed and evento.alt_pressed and (evento.button_index == MOUSE_BUTTON_WHEEL_UP or evento.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			_ciclar_brocha(-1 if evento.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			lienzo.accept_event()
		elif evento.pressed and evento.is_command_or_control_pressed():
			if evento.button_index == MOUSE_BUTTON_WHEEL_UP:
				_acercar(1)
				lienzo.accept_event()
			elif evento.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_acercar(-1)
				lienzo.accept_event()
	elif evento is InputEventMouseMotion:
		if evento.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			_mover_pan(-evento.relative, true)
			return
		var celda = _celda(evento.position)
		if celda != raton:
			raton = celda
			if Formato.dentro(mapa, celda.x, celda.y):
				var info = Formato.pieza(mapa["modo"], Formato.letra(mapa, celda.x, celda.y))
				estado.text = "Casilla %d, %d: %s" % [celda.x + 1, celda.y + 1, info["nombre"]]
			lienzo.queue_redraw()
		if pintando == 3 or pintando == 4:
			if celda != ultima_celda:
				ultima_celda = celda
				if pintando == 3:
					arrastre["actual"] = celda
				else:
					marco["hasta"] = celda
				lienzo.queue_redraw()
			return
		if pintando != 0 and celda != ultima_celda:
			_trazo(ultima_celda, celda)
			ultima_celda = celda


func _salio_el_raton():
	raton = Vector2i(-1, -1)
	lienzo.queue_redraw()


func _clic(celda: Vector2i):
	if not Formato.dentro(mapa, celda.x, celda.y):
		pintando = 0
		return
	var actual = Formato.letra(mapa, celda.x, celda.y)
	var con_opciones = Formato.OPCIONES.has(brocha) and (mapa["modo"] == "sala" or brocha == "O")
	# Clic sobre una pieza igual (o con "Elegir"): se edita, no se pisa su texto.
	if pintando == 1 and (brocha == "?" or (con_opciones and actual == brocha)):
		pintando = 0
		_seleccionar(celda)
		return
	por_anotar = true
	_pintar(celda)
	if pintando == 1 and con_opciones and Formato.letra(mapa, celda.x, celda.y) == brocha:
		_seleccionar(celda)
		if UNA_POR_UNA.has(brocha):
			pintando = 0
			_revisar()


## true si el doble clic abrió una caseta o una computadora (con su pincel o con
## "Elegir / editar").
func _doble_clic(celda: Vector2i) -> bool:
	if mapa["modo"] != "sala":
		return false
	var c = Formato.letra(mapa, celda.x, celda.y)
	if not (c == "C" or c == "c") or not (brocha == c or brocha == "?"):
		return false
	pintando = 0
	if c == "c":
		_seleccionar(celda)
		_abrir_taller()
	else:
		_abrir_caseta(celda)
	return true


func _trazo(desde: Vector2i, hasta: Vector2i):
	var pasos = maxi(absi(hasta.x - desde.x), absi(hasta.y - desde.y))
	for i in range(1, pasos + 1):
		var p = Vector2(desde).lerp(Vector2(hasta), i / float(pasos))
		_pintar(Vector2i(roundi(p.x), roundi(p.y)))


func _pintar(celda: Vector2i):
	if not Formato.dentro(mapa, celda.x, celda.y):
		return
	var c = "." if pintando == 2 else brocha
	if c == "?" or Formato.letra(mapa, celda.x, celda.y) == c:
		return
	if mapa["modo"] == "sala":
		var estorbo = ""
		if c == "P" and planta_actual > 0:
			estorbo = "El inicio solo va en el Piso 1."
		elif c == "B" and planta_actual == 0:
			estorbo = "La que baja va de un piso de arriba hacia abajo: en el Piso 1 pon la que sube."
		elif c == "U" and planta_actual >= Formato.PLANTAS_MAXIMAS - 1:
			estorbo = "Ya no caben más pisos arriba."
		if estorbo != "":
			estado.text = estorbo
			return
	var extra = {}
	if Formato.OPCIONES.has(c) and (mapa["modo"] == "sala" or c == "O"):
		extra = _opciones_de_brocha(c).duplicate(true)
		if c == "C":
			if not _si_cabe(extra["dentro"]):
				extra = {}
			elif extra["dentro"].is_empty() and camino.size() < Formato.FONDO_MAXIMO:
				# Toda caseta nueva trae su cuarto.
				extra["dentro"] = _interior_en_blanco("sala")
	if por_anotar:
		_recordar()
		por_anotar = false
	if not _interior_en(mapa, celda).is_empty():
		estado.text = "Quitaste una pieza con un mapa adentro. Deshacer la regresa."
	if mapa["modo"] == "sala" and Formato.ESCALERAS.has(Formato.letra(mapa, celda.x, celda.y)):
		var suelta = Formato.pareja(edificio, planta_actual, celda.x, celda.y)
		if suelta.x >= 0:
			estado.text = "Su par del %s quedó suelta (bórrala si ya no la quieres)." % Formato.nombre_planta(suelta.z)
	if mapa["modo"] == "sala" and Formato.ESCALERAS.has(c):
		extra = _unir_escalera(c, celda)
	Formato.poner(mapa, celda.x, celda.y, c, extra)
	if celda == elegida:
		elegida = Vector2i(-1, -1)
		_armar_panel_pieza()
	sucio = true
	lienzo.queue_redraw()


func _seleccionar(celda: Vector2i):
	elegida = celda
	texto_anotado = false
	_armar_panel_pieza()
	lienzo.queue_redraw()


# ------------------------------------------------------------ elegir, mover y copiar
## Con "Elegir / editar": arrastrar una pieza la mueve (con Ctrl al soltar, la copia) y
## Shift + arrastrar elige varias para moverlas o copiarlas juntas.
func _empezar_arrastre(celda: Vector2i, evento):
	if not Formato.dentro(mapa, celda.x, celda.y):
		_deseleccionar()
		return
	ultima_celda = celda
	if evento.shift_pressed:
		pintando = 4
		marco = {"desde": celda, "hasta": celda}
		lienzo.queue_redraw()
		return
	if Formato.letra(mapa, celda.x, celda.y) == ".":
		varias = []
		_seleccionar(celda)
		return
	if varias.size() > 1 and varias.has(celda):
		arrastre = {"celdas": varias.duplicate(), "origen": celda, "actual": celda}
	else:
		varias = []
		_seleccionar(celda)
		arrastre = {"celdas": [celda], "origen": celda, "actual": celda}
	pintando = 3


func _terminar_arrastre(evento):
	var modo = pintando
	pintando = 0
	if modo == 4:
		_cerrar_marco()
		return
	if arrastre.is_empty():
		return
	var celdas: Array = arrastre["celdas"]
	var delta: Vector2i = arrastre["actual"] - arrastre["origen"]
	arrastre = {}
	if delta != Vector2i.ZERO:
		_mover_o_copiar(celdas, delta, evento.is_command_or_control_pressed())
	lienzo.queue_redraw()


## Shift + clic suma o quita una pieza; Shift + arrastrar suma todas las del rectángulo.
func _cerrar_marco():
	var a: Vector2i = marco["desde"]
	var b: Vector2i = marco["hasta"]
	marco = {}
	var grupo = varias.duplicate()
	if grupo.is_empty() and elegida.x >= 0 and Formato.letra(mapa, elegida.x, elegida.y) != ".":
		grupo.append(elegida)
	if a == b:
		var c = Formato.letra(mapa, a.x, a.y)
		if c == "" or c == ".":
			lienzo.queue_redraw()
			return
		if grupo.has(a):
			grupo.erase(a)
		else:
			grupo.append(a)
	else:
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
				var celda = Vector2i(x, y)
				var c = Formato.letra(mapa, x, y)
				if c != "" and c != "." and not grupo.has(celda):
					grupo.append(celda)
	varias = []
	elegida = Vector2i(-1, -1)
	if grupo.size() == 1:
		_seleccionar(grupo[0])
		return
	varias = grupo
	_armar_panel_pieza()
	lienzo.queue_redraw()
	if grupo.is_empty():
		estado.text = "No hay piezas ahí."
	else:
		estado.text = "%d piezas elegidas. Arrastra una para moverlas; con Ctrl se copian." % grupo.size()


## Mueve (o copia) las piezas de esas casillas, todas juntas, delta casillas más allá.
## Lo que había en el destino se pisa. Todo se deshace de un jalón.
func _mover_o_copiar(celdas: Array, delta: Vector2i, copiar: bool):
	var sala = mapa["modo"] == "sala"
	var piezas = []
	var sin_copiar = 0
	for celda in celdas:
		var c = Formato.letra(mapa, celda.x, celda.y)
		if c == "" or c == ".":
			continue
		var destino: Vector2i = celda + delta
		if not Formato.dentro(mapa, destino.x, destino.y):
			estado.text = "No cabe: alguna pieza se saldría del mapa."
			return
		if copiar and (c == "P" or (sala and Formato.ESCALERAS.has(c))):
			sin_copiar += 1
			continue
		var datos = {}
		if mapa["datos"].has(Formato.clave(celda.x, celda.y)) and (sala or c == "O"):
			datos = mapa["datos"][Formato.clave(celda.x, celda.y)].duplicate(true)
		piezas.append({"de": celda, "a": destino, "c": c, "datos": datos})
	if piezas.is_empty():
		estado.text = "Esas piezas no se pueden copiar (el inicio y las escaleras van una por una)."
		return
	_recordar()
	if not copiar:
		for p in piezas:
			Formato.poner(mapa, p["de"].x, p["de"].y, ".")
	var con_mapa_adentro = 0
	for p in piezas:
		var a: Vector2i = p["a"]
		if not _interior_en(mapa, a).is_empty():
			con_mapa_adentro += 1
		Formato.poner(mapa, a.x, a.y, p["c"], p["datos"])
	varias = []
	elegida = Vector2i(-1, -1)
	sucio = true
	if piezas.size() == 1:
		_seleccionar(piezas[0]["a"])
	else:
		for p in piezas:
			varias.append(p["a"])
		_armar_panel_pieza()
	_revisar()
	var texto = "%s %d pieza(s)." % ["Copiaste" if copiar else "Moviste", piezas.size()]
	if sin_copiar > 0:
		texto += " %d no se copió (inicio o escalera)." % sin_copiar
	if con_mapa_adentro > 0:
		texto += " Se pisó una caseta con un mapa adentro: Deshacer la regresa."
	estado.text = texto


## Suelta lo elegido (clic en lo oscuro, fuera del mapa).
func _deseleccionar():
	if elegida.x < 0 and varias.is_empty():
		return
	elegida = Vector2i(-1, -1)
	varias = []
	_armar_panel_pieza()
	lienzo.queue_redraw()


func _en_rodillo(evento):
	if not gesto.is_empty():
		return
	if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		_deseleccionar()
	elif evento is InputEventScreenTouch:
		var global_pos = rodillo.global_position + evento.position
		var en_lienzo = Rect2(lienzo.position, lienzo.size).has_point(evento.position)
		if evento.pressed:
			if dedos.size() <= 1 and (not en_lienzo or pan_desde_celda) and _en_area_vacia_para_pan(global_pos):
				pan_activo = true
				pan_dedo = evento.index
				pan_ultimo = global_pos
				_sincronizar_pan()
				rodillo.accept_event()
		elif evento.index == pan_dedo:
			pan_activo = false
			pan_dedo = -1
			pan_desde_celda = false
			rodillo.accept_event()
	elif evento is InputEventScreenDrag and pan_activo and evento.index == pan_dedo:
		var global_pos = rodillo.global_position + evento.position
		_mover_pan(-(global_pos - pan_ultimo), false)
		pan_ultimo = global_pos
		rodillo.accept_event()


## Paneo (deslizar) suave al arrastrar con mouse o touch en espacios vacíos del editor.
func _unhandled_input(evento):
	if ventana != null or not gesto.is_empty():
		return
	if evento is InputEventScreenTouch:
		if evento.pressed:
			if dedos.size() <= 1 and _en_area_vacia_para_pan(evento.position):
				pan_activo = true
				pan_dedo = evento.index
				pan_ultimo = evento.position
				_sincronizar_pan()
		elif evento.index == pan_dedo:
			pan_activo = false
			pan_dedo = -1
			pan_desde_celda = false
	elif evento is InputEventScreenDrag and pan_activo and evento.index == pan_dedo:
		_mover_pan(-(evento.position - pan_ultimo), false)
		pan_ultimo = evento.position
		get_viewport().set_input_as_handled()
	elif evento is InputEventMouseButton and evento.device != Game.DEDO_EMULADO:
		if evento.button_index == MOUSE_BUTTON_LEFT or evento.button_index == MOUSE_BUTTON_MIDDLE:
			if evento.pressed:
				if _en_area_vacia_para_pan(evento.position):
					pan_activo = true
					pan_dedo = -99
					pan_ultimo = evento.position
					_sincronizar_pan()
			elif pan_dedo == -99:
				pan_activo = false
				pan_dedo = -1
				pan_desde_celda = false
	elif evento is InputEventMouseMotion and evento.device != Game.DEDO_EMULADO and pan_activo and pan_dedo == -99:
		_mover_pan(-evento.relative, false)
		get_viewport().set_input_as_handled()


func _en_area_vacia_para_pan(pos: Vector2) -> bool:
	if paleta_rollo != null and paleta_rollo.get_parent().get_global_rect().has_point(pos):
		return false
	if lado_rollo != null and lado_rollo.get_parent().get_global_rect().has_point(pos):
		return false
	if rodillo == null:
		return false
	# Si tocó sobre el lienzo mientras pintaba (sin pan_desde_celda), no interferir.
	if pintando != 0 and not pan_desde_celda:
		return false
	return true


func _sincronizar_pan():
	pan_actual = Vector2(rodillo.scroll_horizontal, rodillo.scroll_vertical)
	pan_objetivo = pan_actual
	pan_suavizando = false


func _mover_pan(delta_px: Vector2, inmediato: bool):
	if not pan_suavizando:
		pan_actual = Vector2(rodillo.scroll_horizontal, rodillo.scroll_vertical)
		pan_objetivo = pan_actual
	var max_x = maxf(0.0, lienzo.custom_minimum_size.x - rodillo.size.x)
	var max_y = maxf(0.0, lienzo.custom_minimum_size.y - rodillo.size.y)
	pan_objetivo = Vector2(
		clampf(pan_objetivo.x + delta_px.x, 0.0, max_x),
		clampf(pan_objetivo.y + delta_px.y, 0.0, max_y)
	)
	if inmediato:
		pan_actual = pan_objetivo
		rodillo.scroll_horizontal = roundi(pan_actual.x)
		rodillo.scroll_vertical = roundi(pan_actual.y)
		pan_suavizando = false
	else:
		pan_suavizando = true


## Alt + rueda: la pieza siguiente (rueda abajo) o anterior (rueda arriba) de la paleta.
func _ciclar_brocha(paso):
	var letras = botones_paleta.keys()
	if letras.is_empty():
		return
	var nueva = posmod(letras.find(brocha) + paso, letras.size())
	_elegir_brocha(letras[nueva])
	var rollo = paleta.get_parent()
	if rollo is ScrollContainer:
		rollo.ensure_control_visible(botones_paleta[brocha])
	estado.text = "Pieza: %s" % botones_paleta[brocha].text


## El ícono de "Elegir / editar" cambia con las teclas: mouse, Ctrl (copiar) o Shift (varias).
func _poner_icono_elegir(modo):
	icono_elegir = modo
	if not botones_paleta.has("?"):
		return
	var nombre = ["raton", "portapapeles", "seleccion"][modo]
	if not iconos_elegir.has(nombre):
		iconos_elegir[nombre] = Iconos.textura(nombre)
	var b = botones_paleta["?"]
	b.icon = iconos_elegir[nombre]
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", 24)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta):
	_vigilar_teclado()
	_refrescar_tiempo_musica()
	if pan_suavizando and rodillo != null:
		pan_actual = pan_actual.lerp(pan_objetivo, minf(1.0, delta * 18.0))
		rodillo.scroll_horizontal = roundi(pan_actual.x)
		rodillo.scroll_vertical = roundi(pan_actual.y)
		if pan_actual.distance_to(pan_objetivo) < 0.4:
			pan_actual = pan_objetivo
			rodillo.scroll_horizontal = roundi(pan_actual.x)
			rodillo.scroll_vertical = roundi(pan_actual.y)
			pan_suavizando = false
	if not gesto.is_empty():
		_seguir_gesto()
	var modo = 0
	if Input.is_key_pressed(KEY_SHIFT):
		modo = 2
	elif Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_META):
		modo = 1
	if modo != icono_elegir:
		_poner_icono_elegir(modo)
		if not arrastre.is_empty():
			lienzo.queue_redraw()


# ------------------------------------------------------------ dos dedos
## Con dos dedos sobre el mapa: pellizcar acerca o aleja y arrastrar mueve la vista. Se leen
## los toques a mano porque el primer dedo también llega como mouse.
func _input(evento):
	if evento is InputEventScreenTouch:
		if evento.pressed:
			dedos[evento.index] = evento.position
			if dedos.size() == 2 and gesto.is_empty():
				_empezar_gesto()
		else:
			dedos.erase(evento.index)
			if dedos.size() < 2:
				gesto = {}
	elif evento is InputEventScreenDrag:
		dedos[evento.index] = evento.position


## Si la app pierde el foco a media pellizcada, los "soltó el dedo" nunca llegan.
func _notification(que):
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT or que == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		dedos = {}
		gesto = {}


func _empezar_gesto():
	if ventana != null:
		return
	var puntos = dedos.values()
	var area = rodillo.get_global_rect()
	if not area.has_point(puntos[0]) or not area.has_point(puntos[1]):
		return
	_cancelar_trazo()
	var centro = (puntos[0] + puntos[1]) / 2.0 - rodillo.global_position
	var vista = Vector2(rodillo.scroll_horizontal, rodillo.scroll_vertical)
	gesto = {"distancia": maxf(puntos[0].distance_to(puntos[1]), 1.0), "zoom": float(zoom),
		"celda": (vista + centro) / float(zoom)}


## Cada cuadro: el zoom más cercano a lo que marcan los dedos, y el punto del mapa que estaba
## bajo los dedos se queda bajo los dedos (así también se mueve la vista).
func _seguir_gesto():
	if dedos.size() != 2:
		return
	var puntos = dedos.values()
	var distancia = maxf(puntos[0].distance_to(puntos[1]), 1.0)
	var quiere = gesto["zoom"] * distancia / gesto["distancia"]
	var nuevo = zoom
	for z in ZOOMS:
		if absf(z - quiere) < absf(nuevo - quiere):
			nuevo = z
	# Que el temblor de los dedos no lo haga brincar entre dos tamaños.
	if nuevo != zoom and absf(nuevo - quiere) + 1.5 < absf(zoom - quiere):
		zoom = nuevo
		_ajustar_lienzo()
		estado.text = "Zoom: %d" % zoom
	var centro = (puntos[0] + puntos[1]) / 2.0 - rodillo.global_position
	var meta = gesto["celda"] * float(zoom) - centro
	rodillo.scroll_horizontal = int(meta.x)
	rodillo.scroll_vertical = int(meta.y)


## Al caer el segundo dedo, lo que pintaba el primero era un pellizco y no un trazo: se deshace.
func _cancelar_trazo():
	if pintando == 3 or pintando == 4:
		arrastre = {}
		marco = {}
		pintando = 0
		lienzo.queue_redraw()
	elif pintando != 0:
		pintando = 0
		# Si ya se pintó algo, "deshacer" guardó cómo estaba antes del trazo.
		if not por_anotar and not pasado.is_empty():
			_volver_a(pasado.pop_back())
		por_anotar = false


# ------------------------------------------------------------ teclado en pantalla
## true si el foco está en un campo de texto (con teclado en pantalla, es el que escribe).
func _escribiendo() -> bool:
	var foco = get_viewport().gui_get_focus_owner()
	return foco is LineEdit or foco is TextEdit


## En el celular el teclado en pantalla le quita como la mitad de la altura a la ventana y
## toda la interfaz se hace chiquita. Mientras se escribe, la escala se queda igual y lo que
## falta de alto se resuelve con rollo (los paneles ya se desplazan).
func _ventana_cambio():
	var tam = get_window().size
	if tam.x != ventana_libre.x or tam.y > ventana_libre.y:
		ventana_libre = tam
	var vp = get_viewport().get_visible_rect().size
	if paleta_rollo != null and is_instance_valid(paleta_rollo):
		paleta_rollo.custom_minimum_size.x = clampf(vp.x * 0.17, 170.0, 260.0)
	if lado_rollo != null and is_instance_valid(lado_rollo):
		lado_rollo.custom_minimum_size.x = clampf(vp.x * 0.24, 240.0, 340.0)
	_ajustar_por_teclado()


func _ajustar_por_teclado():
	if not is_inside_tree():
		return
	var tam = get_window().size
	var factor = float(tam.y) / maxf(1.0, float(ventana_libre.y))
	var encogida = _escribiendo() and tam.x == ventana_libre.x and factor < 0.9
	var meta = BASE
	if encogida:
		meta = Vector2i(BASE.x, maxi(240, roundi(BASE.y * factor)))
	if get_window().content_scale_size != meta:
		get_window().content_scale_size = meta
	# Si el teclado tapa la ventana en vez de encogerla, el panel de la derecha pide rollo.
	var tapado = 0.0
	if not encogida and _escribiendo():
		var alto_px = DisplayServer.virtual_keyboard_get_height()
		if alto_px > 0:
			tapado = alto_px * get_viewport().get_visible_rect().size.y / maxf(1.0, float(tam.y))
	espacio_teclado.custom_minimum_size = Vector2(0, tapado)


## Cada cuadro, solo mira si cambió algo: un campo con foco, o el alto del teclado.
func _vigilar_teclado():
	var escribe = _escribiendo()
	var alto = DisplayServer.virtual_keyboard_get_height()
	if escribe == escribiendo_visto and alto == alto_teclado_visto:
		return
	escribiendo_visto = escribe
	alto_teclado_visto = alto
	boton_listo.visible = escribe and (alto > 0 or Game.tactil or DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD))
	_ajustar_por_teclado()


func _cerrar_teclado():
	var foco = get_viewport().gui_get_focus_owner()
	if foco != null:
		foco.release_focus()
	DisplayServer.virtual_keyboard_hide()
	_vigilar_teclado()


## Al tocar un campo de texto, el panel donde está se desplaza hasta mostrarlo.
func _foco_cambio(control):
	if not (control is LineEdit or control is TextEdit):
		return
	var rollo = control.get_parent()
	while rollo != null and not (rollo is ScrollContainer):
		rollo = rollo.get_parent()
	if rollo == null:
		return
	# Espera a que el teclado ya haya cambiado la ventana.
	await get_tree().create_timer(0.35).timeout
	if is_instance_valid(control) and is_instance_valid(rollo):
		rollo.ensure_control_visible(control)


# ------------------------------------------------------------ vista
func _ajustar_lienzo():
	lienzo.focus_mode = Control.FOCUS_CLICK
	lienzo.custom_minimum_size = Vector2(Formato.columnas(mapa), Formato.renglones(mapa)) * zoom
	lienzo.queue_redraw()


func _acercar(paso):
	var cual = ZOOMS.find(zoom)
	zoom = ZOOMS[clampi(cual + paso, 0, ZOOMS.size() - 1)]
	_ajustar_lienzo()


func _alternar_vacias():
	ver_vacias = not ver_vacias
	_poner_texto_vacias()
	_revisar()


func _poner_texto_vacias():
	boton_vacias.text = "Zonas vacías: %s" % ("sí" if ver_vacias else "no")
	boton_vacias.visible = mapa["modo"] == "sala"


func _revisar():
	var resultado = Formato.revisar(edificio, _es_interior(), mapa_raiz)
	var lineas = []
	vacias = []
	if mapa["modo"] == "sala":
		var zonas = Formato.zonas_vacias(mapa)
		vacias = zonas["celdas"]
		if Formato.plantas(edificio).size() > 1:
			lineas.append("En el %s:" % Formato.nombre_planta(planta_actual))
		lineas.append("Cosas que hacer: %d (%.1f por pantalla)" % [zonas["cosas"], zonas["por_pantalla"]])
		lineas.append("Piso sin nada cerca: %d%%" % zonas["porcentaje"])
	else:
		var cuenta = Formato.contar(mapa)
		lineas.append("Pinchos: %d   Guardias: %d   Fichas: %d" % [cuenta.get("^", 0),
			cuenta.get("G", 0), cuenta.get("o", 0)])
		lineas.append("Que se pueda pasar solo se sabe probándolo.")
	for falta in resultado["errores"]:
		lineas.append("FALTA: " + falta)
	for aviso in resultado["avisos"]:
		lineas.append("Ojo: " + aviso)
	if resultado["errores"].is_empty() and resultado["avisos"].is_empty():
		lineas.append("Sin problemas detectados.")
	revision.text = "\n".join(PackedStringArray(lineas))
	lienzo.queue_redraw()


func _textura(donde) -> Texture2D:
	if not texturas.has(donde):
		texturas[donde] = load(donde)
	return texturas[donde]


## El dibujo completo dentro del cuadro, sin deformarlo.
func _ajustada(textura: Texture2D, cuadro: Rect2) -> Rect2:
	var medida = textura.get_size()
	var factor = minf(cuadro.size.x / medida.x, cuadro.size.y / medida.y)
	var reducida = medida * factor
	return Rect2(cuadro.position + (cuadro.size - reducida) / 2.0, reducida)


func _dibujar():
	var w = Formato.columnas(mapa)
	var h = Formato.renglones(mapa)
	var plano = mapa["modo"] == "plataforma"
	var fondo = Color("0a1c22")
	if not plano:
		fondo = COLOR_PISO[mapa["piso"]]
	lienzo.draw_rect(Rect2(0, 0, w * zoom, h * zoom), fondo)
	if plano:
		_dibujar_fondo_2d(w, h)
	if not plano:
		_dibujar_calco()
		_dibujar_huellas()
	for y in h:
		for x in w:
			var c = Formato.letra(mapa, x, y)
			if c != ".":
				_dibujar_pieza(c, Rect2(x * zoom, y * zoom, zoom, zoom), x, y)
	if ver_vacias:
		for celda in vacias:
			lienzo.draw_rect(Rect2(celda.x * zoom, celda.y * zoom, zoom, zoom), Color(1.0, 0.15, 0.3, 0.35))
	var raya = Color(1, 1, 1, 0.09)
	for x in w + 1:
		lienzo.draw_line(Vector2(x * zoom, 0), Vector2(x * zoom, h * zoom), raya)
	for y in h + 1:
		lienzo.draw_line(Vector2(0, y * zoom), Vector2(w * zoom, y * zoom), raya)
	if raton.x >= 0 and Formato.dentro(mapa, raton.x, raton.y):
		# Marco grande: más o menos lo que se ve en pantalla estando ahí.
		var vista = Formato.VISTA[mapa["modo"]]
		var esquina = Vector2(raton - vista / 2) * zoom
		if plano:
			esquina.y = clampi(raton.y - vista.y / 2, 0, maxi(0, h - vista.y)) * zoom
		lienzo.draw_rect(Rect2(esquina, Vector2(vista) * zoom), Color(1, 1, 1, 0.35), false, 1.0)
		lienzo.draw_rect(Rect2(raton.x * zoom, raton.y * zoom, zoom, zoom), Color.WHITE, false, 1.0)
	for celda in varias:
		var cuadro = Rect2(celda.x * zoom, celda.y * zoom, zoom, zoom)
		lienzo.draw_rect(cuadro, Color(UI.ACENTO, 0.25))
		lienzo.draw_rect(cuadro, UI.ACENTO, false, 2.0)
	if not marco.is_empty():
		var a: Vector2i = marco["desde"]
		var b: Vector2i = marco["hasta"]
		var rect = Rect2(Vector2(mini(a.x, b.x), mini(a.y, b.y)) * zoom,
			Vector2(absi(a.x - b.x) + 1, absi(a.y - b.y) + 1) * zoom)
		lienzo.draw_rect(rect, Color(UI.ACENTO, 0.15))
		lienzo.draw_rect(rect, UI.ACENTO, false, 2.0)
	if not arrastre.is_empty():
		var salto: Vector2i = arrastre["actual"] - arrastre["origen"]
		if salto != Vector2i.ZERO:
			var copiando = Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_META)
			var color = Color(0.4, 1.0, 0.55) if copiando else Color.WHITE
			for celda in arrastre["celdas"]:
				var llega: Vector2i = celda + salto
				var cuadro = Rect2(llega.x * zoom, llega.y * zoom, zoom, zoom)
				lienzo.draw_rect(cuadro, Color(color, 0.3))
				lienzo.draw_rect(cuadro, color, false, 2.0)
	if elegida.x >= 0:
		lienzo.draw_rect(Rect2(elegida.x * zoom, elegida.y * zoom, zoom, zoom), UI.ACENTO, false, 3.0)
		if not plano and Formato.GUARDIAS.has(Formato.letra(mapa, elegida.x, elegida.y)):
			_dibujar_vision(elegida)
	if capa_camaras:
		_dibujar_capa_camaras(w, h)


## El fondo del mapa 2D, repetido desde abajo (del alto que se ve en el juego).
func _dibujar_fondo_2d(w, h):
	var donde = Formato.ruta_fondo(edificio["fondo"])
	if edificio["fondo"] == "" or not ResourceLoader.exists(donde):
		return
	var textura = _textura(donde)
	var medida = textura.get_size()
	var alto_vista_2d = Formato.VISTA_PLATAFORMA_FULL.y if bool(edificio.get("pantalla_completa", false)) else Formato.VISTA["plataforma"].y
	var alto = float(mini(h, alto_vista_2d) * zoom)
	var ancho = alto * medida.x / medida.y
	var abajo = float(h * zoom)
	while abajo > 0.0:
		var tapa_y = minf(alto, abajo)
		var x = 0.0
		while x < w * zoom:
			var tapa_x = minf(ancho, w * zoom - x)
			var trozo = Rect2(0.0, medida.y * (1.0 - tapa_y / alto), medida.x * tapa_x / ancho,
				medida.y * tapa_y / alto)
			lienzo.draw_texture_rect_region(textura, Rect2(x, abajo - tapa_y, tapa_x, tapa_y), trozo)
			x += ancho
		abajo -= alto


## En gris, lo sólido del piso de abajo, para alinear.
func _dibujar_calco():
	if planta_actual == 0 or not ver_calco:
		return
	var abajo = Formato.plantas(edificio)[planta_actual - 1]
	var llenas = Formato.ocupadas(abajo)
	for y in Formato.renglones(abajo):
		for x in Formato.columnas(abajo):
			if not Formato.dentro(mapa, x, y):
				continue
			if llenas.has(Vector2i(x, y)) or Formato.SOLIDOS.has(Formato.letra(abajo, x, y)):
				lienzo.draw_rect(Rect2(x * zoom, y * zoom, zoom, zoom), Color(1, 1, 1, 0.16))


## Las casillas que llenan las casetas y las escaleras. La casilla con el dibujo
## es la puerta (en las casetas) o el primer escalón.
func _dibujar_huellas():
	var tamanos = Formato.huellas(mapa)
	for pieza_en in tamanos:
		var r: Rect2i = tamanos[pieza_en]
		var cuadro = Rect2(Vector2(r.position) * zoom, Vector2(r.size) * zoom)
		var color = Color(1.0, 0.85, 0.2)
		if Formato.letra(mapa, pieza_en.x, pieza_en.y) != "C":
			color = Color(0.75, 0.5, 0.3)
		lienzo.draw_rect(cuadro, Color(color, 0.38))
		lienzo.draw_rect(cuadro.grow(-1.0), color, false, 2.0)


## Hasta dónde alcanza a ver el guardia elegido (las paredes le tapan).
func _dibujar_vision(celda: Vector2i):
	var datos = Formato.opciones_de(mapa, celda.x, celda.y)
	var centro = (Vector2(celda) + Vector2(0.5, 0.5)) * zoom
	var radio = float(datos["vision"] * zoom)
	if Formato.letra(mapa, celda.x, celda.y) != "q":
		lienzo.draw_arc(centro, radio, 0.0, TAU, 48, UI.ACENTO, 2.0)
		return
	var hacia = HACIA[datos["mira"]].angle()
	var puntos = PackedVector2Array([centro])
	for i in 13:
		var angulo = hacia + Vigia.ANGULO * (i / 12.0 - 0.5)
		puntos.append(centro + Vector2.from_angle(angulo) * radio)
	puntos.append(centro)
	lienzo.draw_polyline(puntos, UI.ACENTO, 2.0)


func _dibujar_pieza(c, cuadro: Rect2, x, y):
	var info = Formato.pieza(mapa["modo"], c)
	var tinte = Color.WHITE
	var marca = info["marca"]
	if mapa["modo"] == "sala":
		if c == "S":
			lienzo.draw_rect(cuadro, Color(0.2, 0.75, 0.4))
		elif c == "*":
			lienzo.draw_rect(cuadro, Color(0.75, 0.6, 0.15))
		elif c == "L":
			tinte = Color(1.0, 0.82, 0.25)
		elif c == "g":
			tinte = Color(0.65, 0.65, 0.8)
		if c == "c" or c == "D" or c == "K":
			var grupo = Formato.opciones_de(mapa, x, y)["grupo"]
			var color_grupo = Formato.COLOR_GRUPO[grupo]
			marca = grupo
			if c == "c":
				marca += " " + MARCA_COMPU[Formato.opciones_de(mapa, x, y)["tipo"]]
			if c == "D":
				tinte = color_grupo
			else:
				lienzo.draw_rect(cuadro, Color(color_grupo, 0.4))
		if c == "Q":
			lienzo.draw_rect(cuadro, Color(1.0, 0.82, 0.25, 0.4))
		if Formato.ESCALERAS.has(c):
			marca = Formato.opciones_de(mapa, x, y)["grupo"]
		if c == "C" and not _interior_en(mapa, Vector2i(x, y)).is_empty():
			lienzo.draw_rect(cuadro, Color(0.3, 0.55, 1.0, 0.55))
			marca = "2D" if _interior_en(mapa, Vector2i(x, y))["modo"] == "plataforma" else "2.5"
		if c == "n" and Formato.opciones_de(mapa, x, y)["despues"] == "grupo":
			marca = Formato.opciones_de(mapa, x, y)["grupo"]
	var es_bloque_custom = false
	if mapa["modo"] == "sala" and Formato.BLOQUES_ALTOS.has(c):
		es_bloque_custom = Formato.bloque_es_custom(Formato.opciones_de(mapa, x, y))
	if c == "O":
		var op = Formato.opciones_de(mapa, x, y)
		var es_interact = op.get("activacion", "on_touch") == "on_interact"
		var color_p = Color(0.85, 0.4, 1.0) if es_interact else Color(0.2, 0.9, 1.0)
		lienzo.draw_rect(cuadro.grow(-1.0), Color(color_p, 0.35))
		lienzo.draw_rect(cuadro.grow(-2.0), color_p, false, 2.0)
		var dest_r = str(op.get("destino_room", ""))
		marca = ("E:" if es_interact else "T:") + (dest_r if dest_r != "" else "aqui")
	var icono = info["icono"]
	if mapa["modo"] == "sala" and c == "n":
		icono = "res://assets/sprites/%s_0.png" % Formato.opciones_de(mapa, x, y)["figura"]
	if c == "P" and edificio["jugador"] != "":
		var figura = "kiu0" if edificio["jugador"] == "kiu" else edificio["jugador"]
		icono = "res://assets/sprites/%s_0.png" % figura
	if icono != "":
		var textura = _textura(icono)
		lienzo.draw_texture_rect(textura, _ajustada(textura, cuadro), false, tinte)
	if mapa["modo"] == "sala" and (c == "Q" or c == "K"):
		lienzo.draw_texture_rect(_textura("res://assets/sprites/jaula.png"), cuadro, false, Color(1, 1, 1, 0.6))
	if es_bloque_custom:
		# Ícono discreto de herramienta/llave en esquina superior derecha: indica bloque modificado.
		var r = maxf(3.0, zoom * 0.16)
		var centro_i = cuadro.position + Vector2(cuadro.size.x - r - 2.0, r + 2.0)
		lienzo.draw_circle(centro_i, r + 1.0, Color(0.08, 0.06, 0.12, 0.88))
		lienzo.draw_circle(centro_i, r * 0.72, Color("ffd23f"))
		lienzo.draw_line(centro_i + Vector2(-r * 0.7, r * 0.7), centro_i + Vector2(r * 0.4, -r * 0.4), Color("1b1430"), maxf(1.5, r * 0.45))
	if marca != "":
		var letra_fuente = lienzo.get_theme_default_font()
		var medida = maxi(8, int(zoom * 0.45))
		var donde = cuadro.position + Vector2(1, cuadro.size.y - 2)
		lienzo.draw_string_outline(letra_fuente, donde, marca, HORIZONTAL_ALIGNMENT_LEFT, -1, medida, 4, Color.BLACK)
		lienzo.draw_string(letra_fuente, donde, marca, HORIZONTAL_ALIGNMENT_LEFT, -1, medida, Color.WHITE)


# ------------------------------------------------------------ archivos y ventanas
func _abrir_ventana(texto) -> VBoxContainer:
	_cerrar_ventana()
	ventana = Control.new()
	raiz.add_child(ventana)
	ventana.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var velo = ColorRect.new()
	velo.color = Color(0.02, 0.01, 0.05, 0.9)
	ventana.add_child(velo)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col = UI.columna(ventana, 460, 8)
	_encabezado(col, texto)
	return col


func _cerrar_ventana():
	if ventana != null:
		ventana.visible = false
		ventana.queue_free()
		ventana = null
		guionista = null
		taller = null


## Si hay cambios sin guardar, pregunta antes de seguir.
func _antes_de_dejarlo(seguir: Callable):
	if not sucio:
		seguir.call()
		return
	var col = _abrir_ventana("Hay cambios sin guardar")
	col.add_child(_boton("Guardar y seguir", _guardar_y.bind(seguir)))
	col.add_child(_boton("Seguir sin guardar", _sin_guardar.bind(seguir)))
	col.add_child(_boton("Cancelar", _cerrar_ventana))


func _guardar_y(seguir: Callable):
	_cerrar_ventana()
	if _guardar():
		seguir.call()


func _sin_guardar(seguir: Callable):
	_cerrar_ventana()
	seguir.call()


## Siempre guarda el mapa completo (con los interiores de sus casetas).
func _guardar() -> bool:
	if mapa_raiz["nombre"].strip_edges() == "":
		mapa_raiz["nombre"] = "mi mapa"
		if camino.is_empty():
			nombre_campo.text = mapa_raiz["nombre"]
	var destino = ruta
	var renombrado = ruta != "" and mapa_raiz["nombre"] != nombre_guardado
	var solo_lectura = ruta.begins_with("res://") and not OS.has_feature("editor")
	if historia_id != "":
		# Las casetas de la historia siempre van a su propio archivo.
		destino = Historia.ruta_de_guardado(historia_id)
		renombrado = false
	elif ruta == "" or renombrado or solo_lectura:
		destino = Formato.ruta_libre(mapa_raiz["nombre"])
	if not Formato.escribir(mapa_raiz, destino):
		estado.text = "No se pudo guardar en %s" % destino
		return false
	ruta = destino
	nombre_guardado = mapa_raiz["nombre"]
	sucio = false
	estado.text = "Guardado en %s" % destino
	if renombrado:
		estado.text += " (el archivo con el nombre anterior sigue ahí)"
	return true


func _pedir_nuevo(modo):
	_antes_de_dejarlo(_nuevo.bind(modo))


func _nuevo(modo):
	_poner_mapa(Formato.nuevo(modo), "")


func _poner_mapa(otro, de_donde, de_historia = ""):
	historia_id = de_historia
	mapa_raiz = otro
	room_actual = "principal"
	eligiendo_spawn = {}
	camino = []
	planta_actual = 0
	_resolver_camino()
	ruta = de_donde
	nombre_guardado = otro["nombre"]
	pasado = []
	futuro = []
	sucio = false
	_cargar_en_pantalla()
	rodillo.scroll_horizontal = 0
	rodillo.scroll_vertical = 0


func _pedir_abrir():
	_antes_de_dejarlo(_ventana_abrir)


func _ventana_abrir():
	var col = _abrir_ventana("Abrir mapa")
	var filas = _filas_con_rollo(col)
	for entrada in Formato.listar():
		filas.add_child(_boton(_renglon_de_lista(entrada), _abrir.bind(entrada["ruta"])))
	if FileAccess.file_exists(BORRADOR):
		filas.add_child(_boton("Recuperar lo último que probaste", _abrir.bind(BORRADOR)))
	col.add_child(_boton("Importar mapa (.kamf / .json)", _importar))
	col.add_child(_boton("Exportar mapa (.kamf)", _exportar))
	col.add_child(_boton("Cancelar", _cerrar_ventana))


# ------------------------------------------------------------ exportar e importar (.kamf)
## Abre un selector para guardar el mapa completo en formato .kamf (Kiukiu Map File).
func _exportar():
	_cerrar_ventana()
	var elector = FileDialog.new()
	elector.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	elector.access = FileDialog.ACCESS_FILESYSTEM
	elector.use_native_dialog = true
	elector.title = "Exportar mapa (.kamf)"
	elector.filters = PackedStringArray(["*.kamf ; Kiukiu Map File (.kamf)"])
	var carpeta = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if carpeta != "":
		elector.current_dir = carpeta
	elector.current_file = Formato.nombre_archivo(mapa_raiz["nombre"]) + Formato.EXTENSION_KAMF
	elector.file_selected.connect(_exportar_archivo.bind(elector))
	elector.canceled.connect(elector.queue_free)
	add_child(elector)
	elector.popup_centered_ratio(0.7)


func _exportar_archivo(destino: String, elector: FileDialog):
	elector.queue_free()
	if not destino.to_lower().ends_with(Formato.EXTENSION_KAMF):
		destino += Formato.EXTENSION_KAMF
	if not Formato.exportar_kamf(mapa_raiz, destino):
		estado.text = "No se pudo exportar a %s" % destino
		return
	estado.text = "Exportado en formato .kamf a %s" % ProjectSettings.globalize_path(destino)


func _importar():
	_cerrar_ventana()
	var elector = FileDialog.new()
	elector.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	elector.access = FileDialog.ACCESS_FILESYSTEM
	elector.use_native_dialog = true
	elector.title = "Importar un mapa (.kamf / .json)"
	elector.filters = PackedStringArray(["*.kamf,*.json ; Mapas de Kiu (.kamf / .json)"])
	elector.file_selected.connect(_importar_archivo.bind(elector))
	elector.canceled.connect(elector.queue_free)
	add_child(elector)
	elector.popup_centered_ratio(0.7)


## Si ya tienes un mapa con ese nombre, el importado se guarda como copia (nunca lo pisa).
func _importar_archivo(archivo: String, elector: FileDialog):
	elector.queue_free()
	if not FileAccess.file_exists(archivo):
		estado.text = "No se pudo abrir %s" % archivo
		return
	var otro = Formato.importar_kamf(archivo)
	if otro.is_empty():
		estado.text = "Ese archivo no parece un mapa de Kiu (.kamf o .json)."
		return
	var nombre = otro["nombre"].strip_edges()
	if nombre == "":
		nombre = "mapa importado"
	var usados = []
	for entrada in Formato.listar():
		usados.append(entrada["mapa"]["nombre"])
	var copia = false
	var propuesto = nombre
	var numero = 2
	while usados.has(propuesto):
		copia = true
		propuesto = "%s (copia)" % nombre if numero == 2 else "%s (copia %d)" % [nombre, numero - 1]
		numero += 1
	otro["nombre"] = propuesto
	var destino = Formato.ruta_libre(propuesto)
	if not Formato.escribir(otro, destino):
		estado.text = "No se pudo guardar el mapa importado en %s" % destino
		return
	_poner_mapa(otro, destino)
	estado.text = "Importado como «%s»." % propuesto
	if copia:
		estado.text += " Ya tenías uno llamado «%s»: este se guardó como copia." % nombre


# ------------------------------------------------------------ casetas de la historia
func _pedir_historia():
	_antes_de_dejarlo(_ventana_historia)


func _ventana_historia():
	var col = _abrir_ventana("¿Qué caseta de la historia?")
	for caseta in Historia.CASETAS:
		var como = "en blanco" if Historia.ruta_actual(caseta["id"]) == "" else "diseñada"
		col.add_child(_boton("%s  (%s)" % [caseta["nombre"], como], _abrir_historia.bind(caseta["id"])))
	col.add_child(UI.parrafo("Diséñala, dale Guardar y ya sale así en el juego.", LETRA - 1))
	col.add_child(_boton("Cancelar", _cerrar_ventana))


func _abrir_historia(id):
	_cerrar_ventana()
	_poner_mapa(Historia.interior(id), Historia.ruta_actual(id), id)
	estado.text = "Interior de la historia: %s. La salida regresa a Kiu al camino." % Historia.nombre_de(id)


func _filas_con_rollo(col) -> VBoxContainer:
	var rollo = ScrollContainer.new()
	rollo.custom_minimum_size = Vector2(460, 360)
	rollo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(rollo)
	var filas = VBoxContainer.new()
	filas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rollo.add_child(filas)
	return filas


func _renglon_de_lista(entrada) -> String:
	var tipo = "2D" if entrada["mapa"]["modo"] == "plataforma" else "2.5D"
	return "%s  (%s)  %s" % [entrada["mapa"]["nombre"], tipo, entrada["ruta"].get_file()]


func _abrir(de_donde):
	_cerrar_ventana()
	var otro = Formato.leer(de_donde)
	if otro.is_empty():
		estado.text = "No se pudo leer %s" % de_donde
		return
	var es_borrador = de_donde == BORRADOR
	_poner_mapa(otro, "" if es_borrador else de_donde)
	sucio = es_borrador


func _probar():
	if Formato.buscar(edificio, "P").x < 0:
		estado.text = "Pon el inicio (en el Piso 1) antes de probar."
		return
	if _en_compu():
		var fallas = Formato.revisar(edificio, true)["errores"]
		if not fallas.is_empty():
			estado.text = "No se puede probar todavía. " + fallas[0]
			return
		_probar_compu(_compu_del_camino())
		return
	Formato.escribir(mapa_raiz, BORRADOR)
	Game.editor_estado = _estado_actual()
	if camino.is_empty() and historia_id == "":
		Game.probar_mapa(mapa_raiz.duplicate(true))
	else:
		Game.probar_mapa(edificio.duplicate(true))


# ------------------------------------------------------------ probar desde aquí
## Las gallinas del mapa (sueltas o en jaula), en orden: [{"id", "jaula"}].
func _gallinas_del_mapa() -> Array:
	var aves = []
	var todas = Formato.plantas(edificio)
	for n in todas.size():
		var x0 = Formato.x_de_planta(edificio, n)
		var piso = todas[n]
		for y in Formato.renglones(piso):
			for x in Formato.columnas(piso):
				var c = Formato.letra(piso, x, y)
				if c == "g" or c == "x" or c == "Q" or c == "K":
					aves.append({"id": Formato.clave(x0 + x, y), "jaula": c == "Q" or c == "K"})
	return aves


func _pedir_probar_aqui():
	if elegida.x < 0:
		return
	if Formato.buscar(edificio, "P").x < 0:
		estado.text = "Pon el inicio (en el Piso 1) antes de probar."
		return
	var letra = Formato.letra(mapa, elegida.x, elegida.y)
	var sala = mapa["modo"] == "sala"
	if sala and Formato.SOLIDOS.has(letra):
		estado.text = "Esa casilla es un obstáculo: elige una libre para empezar ahí."
		return
	if not sala and not [".", "P", "o", "E"].has(letra):
		estado.text = "Elige una casilla de aire para empezar ahí."
		return
	var col = _abrir_ventana("Probar desde aquí")
	var donde = "casilla %d, %d" % [elegida.x + 1, elegida.y + 1]
	if sala and Formato.plantas(edificio).size() > 1:
		donde += " del %s" % Formato.nombre_planta(planta_actual)
	col.add_child(UI.parrafo("Empiezas en la %s. Solo es para probar: nada se guarda en el mapa ni en tu partida." % donde, LETRA - 1))
	prueba_aqui = {"llaves": 0, "gallinas": 0}
	if sala:
		_numero(col, "Llaves que llevas", 0, 9, 0, _poner_prueba.bind("llaves"))
		var aves = _gallinas_del_mapa().size()
		if aves > 0:
			_numero(col, "Gallinas que te siguen (hay %d)" % aves, 0, aves, 0, _poner_prueba.bind("gallinas"))
	col.add_child(_boton("Probar desde aquí", _probar_aqui))
	col.add_child(_boton("Cancelar", _cerrar_ventana))


func _poner_prueba(valor, campo):
	prueba_aqui[campo] = int(valor)


func _probar_aqui():
	var celda = elegida
	_cerrar_ventana()
	Formato.escribir(mapa_raiz, BORRADOR)
	Game.editor_estado = _estado_actual()
	if mapa["modo"] != "sala":
		# En 2D basta con mover el inicio (en una copia: el mapa no se toca).
		var copia_raiz = mapa_raiz.duplicate(true)
		var copia_room = Formato.obtener_room(copia_raiz, room_actual)
		Formato.poner(copia_room, celda.x, celda.y, "P")
		Game.probar_mapa(copia_raiz)
		if room_actual != "principal":
			Game.room_actual = room_actual
			Game.mapa_datos = copia_room
		return
	var aves = _gallinas_del_mapa()
	var estados = {}
	var abiertas = []
	for i in mini(prueba_aqui["gallinas"], aves.size()):
		estados[aves[i]["id"]] = "libre"
		if aves[i]["jaula"]:
			abiertas.append(aves[i]["id"])
	var x0 = Formato.x_de_planta(edificio, planta_actual)
	var desde = {"posicion": Vector2(x0 + celda.x + 0.5, celda.y + 0.5),
		"llaves": prueba_aqui["llaves"], "revivir": 0, "tomadas": [], "abiertas": abiertas,
		"gallinas": estados, "ajenas": {}, "caidas": {}, "parvada": [], "hechas": [],
		"puestos": [], "platicas": [], "llegados": []}
	var raiz_copia = mapa_raiz.duplicate(true)
	Game.probar_mapa(raiz_copia, desde)
	if room_actual != "principal":
		Game.room_actual = room_actual
		Game.mapa_datos = Game.obtener_room(room_actual)


## Todo lo del editor, para regresar igual después de probar.
func _estado_actual() -> Dictionary:
	return {"mapa_raiz": mapa_raiz, "room_actual": room_actual, "camino": camino, "ruta": ruta,
		"historia_id": historia_id,
		"nombre_guardado": nombre_guardado,
		"sucio": sucio, "brocha": brocha, "zoom": zoom, "pasado": pasado, "futuro": futuro,
		"opciones_brocha": opciones_brocha, "ver_vacias": ver_vacias,
		"planta_actual": planta_actual, "ver_calco": ver_calco,
		"vista": Vector2i(rodillo.scroll_horizontal, rodillo.scroll_vertical)}


func _pedir_salir():
	_antes_de_dejarlo(_salir)


func _salir():
	Game.editor_estado = {}
	get_window().content_scale_size = BASE_JUEGO
	Game.ir_a.emit("mapas")


func _unhandled_key_input(evento):
	if not evento.pressed or evento.echo:
		return
	if ventana != null:
		# En el taller y en la ventana de guiones, Esc pasa lo hecho al mapa (no lo tira).
		if taller != null:
			if evento.keycode == KEY_ESCAPE:
				taller.terminar()
			elif evento.is_command_or_control_pressed() and evento.keycode == KEY_S:
				taller.terminar()
				_guardar()
		elif guionista != null:
			if evento.keycode == KEY_ESCAPE:
				guionista.terminar()
			elif evento.is_command_or_control_pressed() and evento.keycode == KEY_S:
				guionista.guardar_ya()
		elif evento.keycode == KEY_ESCAPE:
			_cerrar_ventana()
		return
	if capa_camaras and camara_elegida >= 0 and evento.keycode == KEY_DELETE:
		_borrar_camara(camara_elegida)
		return
	if evento.keycode == KEY_ESCAPE:
		if not eligiendo_spawn.is_empty():
			var info = eligiendo_spawn
			eligiendo_spawn = {}
			room_actual = info["room"]
			planta_actual = info["planta"]
			_resolver_camino()
			_cargar_en_pantalla()
			_seleccionar(info["celda"])
			estado.text = "Selección de spawn cancelada."
		elif camino.is_empty():
			_pedir_salir()
		else:
			_volver_afuera()
	elif evento.keycode == KEY_PAGEUP:
		_ir_a_planta(planta_actual + 1)
	elif evento.keycode == KEY_PAGEDOWN:
		_ir_a_planta(planta_actual - 1)
	elif evento.is_command_or_control_pressed() and evento.keycode == KEY_Y:
		_rehacer()
	elif evento.is_command_or_control_pressed() and evento.keycode == KEY_Z:
		if evento.shift_pressed:
			_rehacer()
		else:
			_deshacer()
	elif evento.is_command_or_control_pressed() and evento.keycode == KEY_S:
		_guardar()


func _abrir_cutscenes():
	_cerrar_ventana()
	var ed_cs = EditorCutscenes.new()
	ventana = ed_cs
	raiz.add_child(ed_cs)
	ed_cs.preparar(mapa_raiz.get("cutscenes", []), _cerrar_cutscenes)


func _cerrar_cutscenes(resultado):
	_cerrar_ventana()
	if resultado != null:
		_recordar()
		mapa_raiz["cutscenes"] = Formato.normalizar_cutscenes(resultado)
		sucio = true
		estado.text = "Cutscenes actualizadas (%d)." % mapa_raiz["cutscenes"].size()


# ------------------------------------------------------------ trigger invisible (Z)
func _panel_trigger(seleccion: bool, actuales: Dictionary):
	if not seleccion:
		panel_pieza.add_child(UI.parrafo("Coloca el trigger invisible en el mapa para escribir el código que se ejecutará al tocarlo.", LETRA - 1))
		return
	_selector(panel_pieza, "Se activa", [["true", "Solo una vez"], ["false", "Cada vez que se toca"]],
		str(actuales.get("una_vez", "true")), _cambiar_opcion.bind("una_vez"))
	var cod = _area(panel_pieza, "Código del trigger", str(actuales.get("codigo", "")),
		_cambiar_texto.bind("codigo"), 150)
	cod.syntax_highlighter = _resaltador()
	panel_pieza.add_child(UI.parrafo("Funciones: change_camera(\"cam_1\"), focus_player(), fade_out(0.5), fade_in(0.5), play_cutscene(\"nombre\"), teleport_player(\"estado.ciudad.pueblo\"), GALLINAS += 2.", LETRA - 2))


# ------------------------------------------------------------ capa de cámaras (Camera)
func _alternar_capa_camaras():
	capa_camaras = not capa_camaras
	if not capa_camaras:
		camara_elegida = -1
	boton_capa_cam.modulate = UI.ACENTO if capa_camaras else Color.WHITE
	_armar_panel_pieza()
	lienzo.queue_redraw()


func _camaras_actuales() -> Array:
	if not edificio.has("camaras") or not (edificio["camaras"] is Array):
		edificio["camaras"] = []
	return edificio["camaras"]


func _camara_en_celda(celda: Vector2i) -> int:
	var cams = _camaras_actuales()
	for i in range(cams.size() - 1, -1, -1):
		var c = cams[i]
		var r = Rect2i(int(c["x"]), int(c["y"]), int(c["base"]), int(c["altura"]))
		if r.has_point(celda):
			return i
	return -1


func _agregar_camara():
	var cams = _camaras_actuales()
	var n = cams.size() + 1
	_recordar()
	cams.append({
		"id": "cam_%d" % n,
		"x": maxi(0, int(Formato.columnas(mapa) / 2) - 4),
		"y": maxi(0, int(Formato.renglones(mapa) / 2) - 3),
		"base": mini(8, Formato.columnas(mapa)),
		"altura": mini(6, Formato.renglones(mapa)),
		"movida": "move",
	})
	camara_elegida = cams.size() - 1
	sucio = true
	_armar_panel_pieza()
	lienzo.queue_redraw()


func _borrar_camara(idx: int):
	var cams = _camaras_actuales()
	if idx < 0 or idx >= cams.size():
		return
	_recordar()
	cams.remove_at(idx)
	camara_elegida = -1
	sucio = true
	_armar_panel_pieza()
	lienzo.queue_redraw()


func _panel_camara():
	var cams = _camaras_actuales()
	if camara_elegida < 0 or camara_elegida >= cams.size():
		return
	var c = cams[camara_elegida]
	_encabezado(panel_pieza, "Cámara: %s" % c["id"])
	_campo(panel_pieza, "ID de cámara", str(c["id"]), func(v):
		c["id"] = v.strip_edges()
		sucio = true
		lienzo.queue_redraw())
	_numero(panel_pieza, "X", 0, maxi(0, Formato.columnas(mapa) - 1), int(c["x"]), func(v):
		c["x"] = int(v)
		sucio = true
		lienzo.queue_redraw())
	_numero(panel_pieza, "Y", 0, maxi(0, Formato.renglones(mapa) - 1), int(c["y"]), func(v):
		c["y"] = int(v)
		sucio = true
		lienzo.queue_redraw())
	_numero(panel_pieza, "Base (ancho)", 1, Formato.columnas(mapa), int(c["base"]), func(v):
		c["base"] = int(v)
		sucio = true
		lienzo.queue_redraw())
	_numero(panel_pieza, "Altura (largo)", 1, Formato.renglones(mapa), int(c["altura"]), func(v):
		c["altura"] = int(v)
		sucio = true
		lienzo.queue_redraw())
	_selector(panel_pieza, "Tipo de movida", Formato.MOVIDAS_CAMARA, str(c.get("movida", "move")), func(v):
		c["movida"] = str(v)
		sucio = true
		lienzo.queue_redraw())
	panel_pieza.add_child(_boton("Borrar esta cámara", _borrar_camara.bind(camara_elegida)))


func _dibujar_capa_camaras(w: int, h: int):
	# Difumina los bloques debajo para que resalten los perímetros de las cámaras.
	lienzo.draw_rect(Rect2(0, 0, w * zoom, h * zoom), Color(0.03, 0.02, 0.08, 0.55))
	var letra_fuente = lienzo.get_theme_default_font()
	var cams = _camaras_actuales()
	for i in cams.size():
		var c = cams[i]
		var r = Rect2(int(c["x"]) * zoom, int(c["y"]) * zoom, int(c["base"]) * zoom, int(c["altura"]) * zoom)
		var col = Color("ffd23f") if i == camara_elegida else Color(0.3, 0.95, 1.0)
		lienzo.draw_rect(r, Color(col, 0.14))
		lienzo.draw_rect(r, col, false, 3.0 if i == camara_elegida else 2.0)
		var cx_r = r.position.x + r.size.x * 0.5
		var cy_r = r.position.y + r.size.y * 0.5
		for punto_ancla in [
			Vector2(cx_r, r.end.y),
			Vector2(r.end.x, cy_r),
			Vector2(cx_r, r.position.y),
			Vector2(r.position.x, cy_r),
		]:
			lienzo.draw_circle(punto_ancla, 4.5, col)
		var txt = "%s (%dx%d · %s)" % [c["id"], int(c["base"]), int(c["altura"]), c.get("movida", "move")]
		var pos = r.position + Vector2(6, 16)
		lienzo.draw_string_outline(letra_fuente, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 3, Color.BLACK)
		lienzo.draw_string(letra_fuente, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col)


func _alternar_vista_3d():
	ver_3d = not ver_3d
	_actualizar_vista_3d()


func _actualizar_vista_3d():
	if editor_3d_nodo == null or rodillo == null:
		return
	var mostrar_3d = mapa.get("modo", "sala") != "plataforma"
	rodillo.visible = not mostrar_3d
	editor_3d_nodo.visible = mostrar_3d
	if mostrar_3d:
		editor_3d_nodo.preparar(mapa, _al_cambiar_bloques_3d, _al_poner_pieza_3d, _al_seleccionar_3d, brocha)


func _al_seleccionar_3d(celda: Vector2i):
	if Formato.dentro(mapa, celda.x, celda.y):
		_seleccionar(celda)


func _al_poner_pieza_3d(celda: Vector2i, c: String, altura_y: int = 0):
	if not Formato.dentro(mapa, celda.x, celda.y):
		return
	_recordar()
	if c == "P":
		for y_p in Formato.renglones(mapa):
			for x_p in Formato.columnas(mapa):
				if Formato.letra(mapa, x_p, y_p) == "P":
					Formato.poner(mapa, x_p, y_p, ".")
	Formato.poner(mapa, celda.x, celda.y, c)
	var k_p = Formato.clave(celda.x, celda.y)
	if c == ".":
		if mapa.has("datos") and mapa["datos"].has(k_p):
			mapa["datos"][k_p].erase("altura_y")
	elif altura_y > 0:
		if not mapa.has("datos"):
			mapa["datos"] = {}
		if not mapa["datos"].has(k_p):
			mapa["datos"][k_p] = {}
		mapa["datos"][k_p]["altura_y"] = str(altura_y)
	elif mapa.has("datos") and mapa["datos"].has(k_p):
		mapa["datos"][k_p].erase("altura_y")
	sucio = true
	if c != ".":
		_seleccionar(celda)
	else:
		elegida = Vector2i(-1, -1)
		_armar_panel_pieza()


func _al_cambiar_bloques_3d(lista: Array):
	mapa["bloques_3d"] = Formato.normalizar_bloques_3d(lista)
	sucio = true


func _abrir_editor_3d():
	ver_3d = true
	_actualizar_vista_3d()


func _cerrar_editor_3d(resultado):
	_cerrar_ventana()
	if resultado != null:
		_recordar()
		mapa["bloques_3d"] = Formato.normalizar_bloques_3d(resultado)
		sucio = true
		estado.text = "Bloques 3D guardados (%d)." % mapa["bloques_3d"].size()
