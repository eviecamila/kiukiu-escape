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

## El editor usa el doble de resolución que el juego para que quepa todo.
const BASE = Vector2i(1280, 720)
const BASE_JUEGO = Vector2i(640, 360)
const ZOOMS = [12, 16, 20, 24, 32, 40, 48]
const DESHACER_MAXIMO = 60
const LETRA = 15
## Copia automática antes de cada "Probar".
const BORRADOR = "user://borrador_editor.json"
const AYUDA = "Clic: pintar. Derecho: borrar. Central: mover. Ctrl + rueda: zoom. Ctrl+Z: deshacer. Doble clic: interior de caseta o ajustes de computadora. Re/Av Pág: pisos."
## Piezas que se colocan de una en una, para llenar sus opciones.
const UNA_POR_UNA = ["n", "!", "C", "c", "h", "v", "q", "U", "B"]
## Letrero de cada tipo de computadora en el lienzo.
const MARCA_COMPU = {"plataforma": "2D", "cuestionario": "?", "estados": "E"}
const HACIA = {"abajo": Vector2.DOWN, "arriba": Vector2.UP, "izquierda": Vector2.LEFT,
	"derecha": Vector2.RIGHT}
const COLOR_PISO = {"piso_tierra": Color("5a4332"), "piso_concreto": Color("45454f"),
	"piso_pasto": Color("2f5236")}

## El mapa que se guarda en el archivo.
var mapa_raiz = {}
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
## Falta guardar en "deshacer" lo que había antes del trazo actual.
var por_anotar = false
## 0 = nada, 1 = pintando, 2 = borrando.
var pintando = 0
var ultima_celda = Vector2i(-1, -1)
var raton = Vector2i(-1, -1)
var vacias = []
var texturas = {}
var texto_anotado = false

var raiz: Control
var nombre_campo: LineEdit
var paleta: VBoxContainer
var panel_pieza: VBoxContainer
var panel_mapa: VBoxContainer
var revision: Label
var estado: Label
var barra_dentro: HBoxContainer
var barra_pisos: HBoxContainer
var boton_afuera: Button
var dentro_lbl: Label
var rodillo: ScrollContainer
var lienzo: Control
var botones_paleta = {}
var boton_vacias: Button
var ventana: Control = null
## La ventana de guiones, cuando es la que está abierta.
var guionista = null
## El taller de computadoras, cuando es el que está abierto.
var taller = null


func _ready():
	get_window().content_scale_size = BASE
	# El editor va en silencio. Al probar un mapa sí suena su rola.
	Sonido.callar()
	var guardado = Game.editor_estado
	if not guardado.is_empty():
		mapa_raiz = guardado["mapa_raiz"]
		camino = guardado["camino"]
		historia_id = guardado["historia_id"]
		ruta = guardado["ruta"]
		nombre_guardado = guardado["nombre_guardado"]
		sucio = guardado["sucio"]
		brocha = guardado["brocha"]
		zoom = guardado["zoom"]
		pasado = guardado["pasado"]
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
	if not guardado.is_empty():
		_poner_vista(guardado["vista"])
		# Si se probó desde el taller de una computadora, se vuelve a abrir.
		var celda: Vector2i = guardado.get("taller", Vector2i(-1, -1))
		if celda.x >= 0 and Formato.letra(mapa, celda.x, celda.y) == "c":
			_seleccionar(celda)
			_abrir_taller()


func _exit_tree():
	get_window().content_scale_size = BASE_JUEGO


func _poner_vista(vista):
	await get_tree().process_frame
	await get_tree().process_frame
	rodillo.scroll_horizontal = vista.x
	rodillo.scroll_vertical = vista.y


# ------------------------------------------------------------ interfaz
func _armar_interfaz():
	raiz = UI.pantalla(self, Color("15101f"))
	var todo = VBoxContainer.new()
	raiz.add_child(todo)
	UI.anclar(todo, [0.0, 0.0, 1.0, 1.0], [8, 8, -8, -8])

	var barra = HBoxContainer.new()
	todo.add_child(barra)
	barra.add_child(UI.etiqueta("Nombre:", LETRA))
	nombre_campo = LineEdit.new()
	nombre_campo.custom_minimum_size = Vector2(210, 0)
	nombre_campo.add_theme_font_size_override("font_size", LETRA)
	nombre_campo.text_changed.connect(_cambiar_nombre)
	barra.add_child(nombre_campo)
	barra.add_child(_boton("Nuevo 2.5D", _pedir_nuevo.bind("sala")))
	barra.add_child(_boton("Nuevo 2D", _pedir_nuevo.bind("plataforma")))
	barra.add_child(_boton("Abrir", _pedir_abrir))
	barra.add_child(_boton("Guardar", _guardar))
	barra.add_child(_boton("PROBAR", _probar))
	barra.add_child(_boton("Deshacer", _deshacer))
	barra.add_child(_boton("Zoom -", _acercar.bind(-1)))
	barra.add_child(_boton("Zoom +", _acercar.bind(1)))
	boton_vacias = _boton("", _alternar_vacias)
	barra.add_child(boton_vacias)
	var hueco = Control.new()
	hueco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.add_child(hueco)
	barra.add_child(_boton("Salir", _pedir_salir))

	barra_dentro = HBoxContainer.new()
	todo.add_child(barra_dentro)
	boton_afuera = _boton("Volver afuera", _volver_afuera)
	barra_dentro.add_child(boton_afuera)
	dentro_lbl = UI.etiqueta("", LETRA, UI.ACENTO)
	barra_dentro.add_child(dentro_lbl)

	barra_pisos = HBoxContainer.new()
	todo.add_child(barra_pisos)

	var cuerpo = HBoxContainer.new()
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	todo.add_child(cuerpo)
	paleta = _columna_con_rollo(cuerpo, 220)
	rodillo = ScrollContainer.new()
	rodillo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cuerpo.add_child(rodillo)
	lienzo = Control.new()
	lienzo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lienzo.draw.connect(_dibujar)
	lienzo.gui_input.connect(_en_lienzo)
	lienzo.mouse_exited.connect(_salio_el_raton)
	rodillo.add_child(lienzo)
	var lado = _columna_con_rollo(cuerpo, 300)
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

	estado = UI.etiqueta("", LETRA - 1, UI.ACENTO)
	todo.add_child(estado)


func _boton(texto, accion: Callable) -> Button:
	var b = UI.boton(texto, accion, LETRA)
	b.focus_mode = Control.FOCUS_NONE
	return b


func _columna_con_rollo(padre, ancho) -> VBoxContainer:
	var rollo = ScrollContainer.new()
	rollo.custom_minimum_size = Vector2(ancho, 0)
	rollo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	padre.add_child(rollo)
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
	var existe = brocha == "?"
	for p in Formato.catalogo(mapa["modo"]):
		if p["c"] == brocha:
			existe = true
	if not existe:
		brocha = "#"
	nombre_campo.text = edificio["nombre"]
	_armar_barra_dentro()
	_armar_barra_pisos()
	_poner_texto_vacias()
	_armar_paleta()
	_armar_panel_mapa()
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
		paleta.add_child(b)
		botones_paleta[p["c"]] = b
	_marcar_brocha()


func _marcar_brocha():
	for c in botones_paleta:
		var activa = c == brocha
		var fondo = UI.BORDE if activa else UI.PANEL
		var orilla = UI.ACENTO if activa else UI.BORDE
		botones_paleta[c].add_theme_stylebox_override("normal", UI.estilo(fondo, orilla))


func _elegir_brocha(c):
	brocha = c
	elegida = Vector2i(-1, -1)
	_marcar_brocha()
	_armar_panel_pieza()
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
	var c = _letra_activa()
	if c == "?" or c == "":
		panel_pieza.add_child(UI.parrafo("Haz clic en una pieza del mapa para ver o cambiar sus opciones.", LETRA - 1))
		return
	var info = Formato.pieza(mapa["modo"], c)
	_encabezado(panel_pieza, info["nombre"])
	panel_pieza.add_child(UI.parrafo(info["ayuda"], LETRA - 1))
	if mapa["modo"] != "sala" or not Formato.OPCIONES.has(c):
		return
	var seleccion = elegida.x >= 0
	var actuales = {}
	if seleccion:
		actuales = Formato.opciones_de(mapa, elegida.x, elegida.y)
	else:
		actuales = _opciones_de_brocha(c)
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
		_cambiar_texto.bind("texto"), 220)
	_ayuda_guion(panel_pieza, campo, "texto")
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
	_selector(panel_pieza, "Ancho", [[1, "1 casilla"], [3, "3 casillas"], [5, "5 casillas"]],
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


## Deja en "edificio" y "mapa" lo que toca según las casetas y el piso.
func _resolver_camino():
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
	if elegida.x < 0:
		return
	if not Formato.OPCIONES.get(Formato.letra(mapa, elegida.x, elegida.y), {}).has(campo):
		return
	var datos = _datos_de(elegida)
	if datos[campo] == valor:
		return
	if not texto_anotado:
		_recordar()
		texto_anotado = true
	datos[campo] = valor
	sucio = true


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
		panel_mapa.add_child(UI.parrafo("La altura crece por arriba. En pantalla caben %d renglones y la vista sigue al personaje." % Formato.VISTA["plataforma"].y, LETRA - 2))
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
		var casilla = CheckBox.new()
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
	_selector(panel_mapa, "Música", rolas, edificio["musica"], _cambiar_mapa.bind("musica"))
	var al_empezar = _area(panel_mapa, "Al empezar (opcional, Nombre: texto)", edificio["intro"],
		_escribir_mapa.bind("intro"))
	_ayuda_guion(panel_mapa, al_empezar, "intro")
	if adentro:
		return
	_selector(panel_mapa, "Aparece en la historia", Formato.MOMENTOS, edificio["momento"],
		_cambiar_mapa.bind("momento"))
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
	if edificio[campo] == valor:
		return
	edificio[campo] = valor
	sucio = true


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
func _recordar():
	pasado.append({"mapa": mapa_raiz.duplicate(true), "camino": camino.duplicate(),
		"planta": planta_actual})
	if pasado.size() > DESHACER_MAXIMO:
		pasado.pop_front()


func _deshacer():
	if pasado.is_empty():
		estado.text = "No hay nada que deshacer."
		return
	var antes = pasado.pop_back()
	mapa_raiz = antes["mapa"]
	camino = antes["camino"]
	planta_actual = antes["planta"]
	_resolver_camino()
	sucio = true
	_cargar_en_pantalla()


func _celda(punto: Vector2) -> Vector2i:
	return Vector2i(int(floorf(punto.x / zoom)), int(floorf(punto.y / zoom)))


func _en_lienzo(evento):
	if evento is InputEventMouseButton:
		if evento.button_index == MOUSE_BUTTON_LEFT or evento.button_index == MOUSE_BUTTON_RIGHT:
			if evento.pressed:
				lienzo.grab_focus()
				if evento.double_click and evento.button_index == MOUSE_BUTTON_LEFT and _doble_clic(_celda(evento.position)):
					lienzo.accept_event()
					return
				pintando = 1 if evento.button_index == MOUSE_BUTTON_LEFT else 2
				ultima_celda = _celda(evento.position)
				_clic(ultima_celda)
			elif pintando != 0:
				pintando = 0
				_revisar()
		elif evento.pressed and evento.is_command_or_control_pressed():
			if evento.button_index == MOUSE_BUTTON_WHEEL_UP:
				_acercar(1)
				lienzo.accept_event()
			elif evento.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_acercar(-1)
				lienzo.accept_event()
	elif evento is InputEventMouseMotion:
		if evento.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			rodillo.scroll_horizontal -= int(evento.relative.x)
			rodillo.scroll_vertical -= int(evento.relative.y)
			return
		var celda = _celda(evento.position)
		if celda != raton:
			raton = celda
			if Formato.dentro(mapa, celda.x, celda.y):
				var info = Formato.pieza(mapa["modo"], Formato.letra(mapa, celda.x, celda.y))
				estado.text = "Casilla %d, %d: %s" % [celda.x + 1, celda.y + 1, info["nombre"]]
			lienzo.queue_redraw()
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
	var con_opciones = mapa["modo"] == "sala" and Formato.OPCIONES.has(brocha)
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
	if mapa["modo"] == "sala" and Formato.OPCIONES.has(c):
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
	var resultado = Formato.revisar(edificio, _es_interior())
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
	if elegida.x >= 0:
		lienzo.draw_rect(Rect2(elegida.x * zoom, elegida.y * zoom, zoom, zoom), UI.ACENTO, false, 3.0)
		if not plano and Formato.GUARDIAS.has(Formato.letra(mapa, elegida.x, elegida.y)):
			_dibujar_vision(elegida)


## El fondo del mapa 2D, repetido desde abajo (del alto que se ve en el juego).
func _dibujar_fondo_2d(w, h):
	var donde = Formato.ruta_fondo(edificio["fondo"])
	if edificio["fondo"] == "" or not ResourceLoader.exists(donde):
		return
	var textura = _textura(donde)
	var medida = textura.get_size()
	var alto = float(mini(h, Formato.VISTA["plataforma"].y) * zoom)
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
	camino = []
	planta_actual = 0
	_resolver_camino()
	ruta = de_donde
	nombre_guardado = otro["nombre"]
	pasado = []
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
	col.add_child(_boton("Cancelar", _cerrar_ventana))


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
	Game.probar_mapa(edificio.duplicate(true))


## Todo lo del editor, para regresar igual después de probar.
func _estado_actual() -> Dictionary:
	return {"mapa_raiz": mapa_raiz, "camino": camino, "ruta": ruta,
		"historia_id": historia_id,
		"nombre_guardado": nombre_guardado,
		"sucio": sucio, "brocha": brocha, "zoom": zoom, "pasado": pasado,
		"opciones_brocha": opciones_brocha, "ver_vacias": ver_vacias,
		"planta_actual": planta_actual, "ver_calco": ver_calco,
		"vista": Vector2i(rodillo.scroll_horizontal, rodillo.scroll_vertical)}


func _pedir_salir():
	_antes_de_dejarlo(_salir)


func _salir():
	Game.editor_estado = {}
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
	if evento.keycode == KEY_ESCAPE:
		if camino.is_empty():
			_pedir_salir()
		else:
			_volver_afuera()
	elif evento.keycode == KEY_PAGEUP:
		_ir_a_planta(planta_actual + 1)
	elif evento.keycode == KEY_PAGEDOWN:
		_ir_a_planta(planta_actual - 1)
	elif evento.is_command_or_control_pressed() and evento.keycode == KEY_Z:
		_deshacer()
	elif evento.is_command_or_control_pressed() and evento.keycode == KEY_S:
		_guardar()
