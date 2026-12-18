extends Node
## Editor de Chapters: permite codificar qué mapa y metadatos incluye cada estado
## de La Ruta a Sonora (ejemplo: code lvl_0 / load_map("map_2,5D")).

const UI = preload("res://scripts/ui/ui.gd")
const Formato = preload("res://scripts/mapas/formato.gd")
const ChapterScript = preload("res://scripts/datos/ChapterScript.gd")

const CHAPTERS = [
	{"id": "cozumel", "cap": "00", "nombre": "Isla Cozumel", "transporte": "barco"},
	{"id": "quintana_roo", "cap": "01", "nombre": "Quintana Roo", "transporte": "troca"},
	{"id": "campeche", "cap": "02", "nombre": "Campeche", "transporte": "troca"},
	{"id": "tabasco", "cap": "03", "nombre": "Tabasco", "transporte": "troca"},
	{"id": "veracruz", "cap": "04", "nombre": "Veracruz", "transporte": "troca"},
	{"id": "puebla", "cap": "05", "nombre": "Puebla", "transporte": "troca"},
	{"id": "cdmx", "cap": "06", "nombre": "CDMX", "transporte": "troca"},
	{"id": "jalisco", "cap": "07", "nombre": "Jalisco", "transporte": "troca"},
	{"id": "nayarit", "cap": "08", "nombre": "Nayarit", "transporte": "troca"},
	{"id": "sinaloa", "cap": "09", "nombre": "Sinaloa", "transporte": "troca"},
	{"id": "sonora", "cap": "10", "nombre": "Sonora", "transporte": "ninguno"},
]

const LETRA = 9

var lista_chapters: VBoxContainer
var editor: CodeEdit
var lbl_titulo: Label
var lbl_estado: Label
var lbl_resumen: Label
var lista_mapas: VBoxContainer
var actual_idx: int = 0
var sucio: bool = false


func _ready() -> void:
	Sonido.tocar("menu")
	var raiz := UI.pantalla(self)

	var fondo := ColorRect.new()
	fondo.color = Color("0e101c")
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fondo)

	var marco := VBoxContainer.new()
	marco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	marco.offset_left = 8
	marco.offset_top = 8
	marco.offset_right = -8
	marco.offset_bottom = -8
	marco.add_theme_constant_override("separation", 6)
	raiz.add_child(marco)

	# Barra superior
	var barra := HBoxContainer.new()
	barra.add_theme_constant_override("separation", 5)
	marco.add_child(barra)

	var t := UI.etiqueta("EDITOR DE CHAPTERS", 13, UI.ACENTO)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.add_child(t)

	barra.add_child(_boton("Guardar (Ctrl+S)", _guardar))
	barra.add_child(_boton("Probar Chapter", _probar))
	barra.add_child(_boton("Mapa MX", func(): Game.ir_a.emit("mapa_mexico")))
	barra.add_child(_boton("Menú", _volver))

	# Cuerpo principal: 3 columnas
	var cuerpo := HBoxContainer.new()
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_theme_constant_override("separation", 6)
	marco.add_child(cuerpo)

	# Columna izquierda: chapters
	var pan_izq := _panel(cuerpo, 134)
	pan_izq.add_child(UI.etiqueta("Chapters", LETRA, UI.ACENTO))
	var scroll_izq := ScrollContainer.new()
	scroll_izq.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_izq.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pan_izq.add_child(scroll_izq)
	lista_chapters = VBoxContainer.new()
	lista_chapters.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_chapters.add_theme_constant_override("separation", 3)
	scroll_izq.add_child(lista_chapters)

	# Columna centro: CodeEdit + validación
	var pan_cen := _panel(cuerpo, 0)
	pan_cen.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_titulo = UI.etiqueta("", 11, UI.TEXTO)
	pan_cen.add_child(lbl_titulo)

	editor = CodeEdit.new()
	editor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	editor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	editor.gutters_draw_line_numbers = true
	editor.add_theme_font_size_override("font_size", 10)
	editor.add_theme_color_override("background_color", Color("15192b"))
	editor.add_theme_color_override("font_color", Color("e2e8f0"))
	editor.text_changed.connect(_al_editar)
	pan_cen.add_child(editor)

	lbl_resumen = UI.parrafo("", LETRA - 1)
	lbl_resumen.add_theme_color_override("font_color", Color("93c5fd"))
	pan_cen.add_child(lbl_resumen)

	# Columna derecha: mapas y snippets
	var pan_der := _panel(cuerpo, 160)
	pan_der.add_child(UI.etiqueta("Insertar mapa", LETRA, UI.ACENTO))
	var scroll_m := ScrollContainer.new()
	scroll_m.custom_minimum_size = Vector2(0, 120)
	scroll_m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_m.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pan_der.add_child(scroll_m)
	lista_mapas = VBoxContainer.new()
	lista_mapas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_mapas.add_theme_constant_override("separation", 2)
	scroll_m.add_child(lista_mapas)

	pan_der.add_child(UI.etiqueta("Comandos rápidos", LETRA, UI.ACENTO))
	var snippets := [
		["title(...)", 'title("Nuevo título")'],
		["subtitle(...)", 'subtitle("Subtítulo")'],
		["gallinas(3)", "gallinas(3)"],
		["transport(...)", 'transport("troca")'],
		["lado_b(true)", "lado_b(true)"],
	]
	for sn in snippets:
		pan_der.add_child(_boton(sn[0], _insertar_linea.bind(sn[1])))

	lbl_estado = UI.etiqueta("Listo. Guardado en user://chapters/", LETRA, Color("94a3b8"))
	marco.add_child(lbl_estado)

	_poblar_mapas()
	_poblar_chapters()
	_seleccionar(0)


func _panel(padre: Node, ancho: int) -> VBoxContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UI.estilo(Color("111424"), Color("2e3556"), 1))
	if ancho > 0:
		pc.custom_minimum_size = Vector2(ancho, 0)
	padre.add_child(pc)
	var vb := VBoxContainer.new()
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 4)
	pc.add_child(vb)
	return vb


func _boton(texto: String, accion: Callable) -> Button:
	var b := UI.boton(texto, accion, LETRA)
	b.pressed.connect(Sonido.efecto.bind("boton"))
	return b


func _poblar_chapters() -> void:
	for h in lista_chapters.get_children():
		h.queue_free()
	for i in CHAPTERS.size():
		var ch: Dictionary = CHAPTERS[i]
		var marca := "● " if ChapterScript.existe(ch["id"]) else "· "
		var b := _boton("%s%s %s" % [marca, ch["cap"], ch["nombre"]], _seleccionar.bind(i))
		if i == actual_idx:
			b.add_theme_stylebox_override("normal", UI.estilo(UI.BORDE, UI.ACENTO))
		lista_chapters.add_child(b)


func _poblar_mapas() -> void:
	for h in lista_mapas.get_children():
		h.queue_free()
	var lista := Formato.listar()
	if lista.is_empty():
		lista_mapas.add_child(UI.parrafo("Aún no hay mapas guardados.", LETRA - 1))
		return
	for entrada in lista:
		var m: Dictionary = entrada["mapa"]
		var nom := str(m.get("nombre", "sin nombre"))
		var tipo := "2D" if str(m.get("modo", "")) == "plataforma" else "3D"
		lista_mapas.add_child(_boton("[%s] %s" % [tipo, nom], _insertar_linea.bind('load_map("%s")' % nom)))


func _plantilla(ch: Dictionary) -> String:
	return (
		"code lvl_%s\n" % str(int(ch["cap"]))
		+ '# Escribe el nombre de tu mapa guardado:\n'
		+ 'load_map("")\n'
		+ 'title("%s")\n' % ch["nombre"]
		+ 'transport("%s")\n' % ch["transporte"]
	)


func _seleccionar(idx: int) -> void:
	actual_idx = clampi(idx, 0, CHAPTERS.size() - 1)
	var ch: Dictionary = CHAPTERS[actual_idx]
	var guardado := ChapterScript.cargar(ch["id"])
	if guardado.is_empty():
		editor.text = _plantilla(ch)
	else:
		editor.text = str(guardado.get("codigo", ""))
	sucio = false
	lbl_titulo.text = "Chapter %s · %s (%s)" % [ch["cap"], ch["nombre"], ch["id"]]
	_poblar_chapters()
	_validar()


func _al_editar() -> void:
	sucio = true
	_validar()


func _insertar_linea(texto: String) -> void:
	var txt := editor.text
	if txt != "" and not txt.ends_with("\n"):
		txt += "\n"
	editor.text = txt + texto + "\n"
	sucio = true
	_validar()


func _validar() -> void:
	var parsed := ChapterScript.parsear(editor.text)
	var datos: Dictionary = parsed["datos"]
	var errores: Array = parsed["errores"]
	if not errores.is_empty():
		lbl_resumen.add_theme_color_override("font_color", Color("fb7185"))
		lbl_resumen.text = errores[0]
		return
	var mapa_nom := str(datos.get("load_map", ""))
	if mapa_nom == "":
		lbl_resumen.add_theme_color_override("font_color", Color("fde68a"))
		lbl_resumen.text = "Sin load_map() asignado todavía."
		return
	var enc := ChapterScript.buscar_mapa(mapa_nom)
	if enc.is_empty():
		lbl_resumen.add_theme_color_override("font_color", Color("fb923c"))
		lbl_resumen.text = 'No se encontró el mapa "%s".' % mapa_nom
	else:
		lbl_resumen.add_theme_color_override("font_color", Color("6dff9a"))
		var modo := "2D" if str(enc["mapa"].get("modo", "")) == "plataforma" else "3D"
		lbl_resumen.text = 'OK · load_map("%s") [%s]' % [mapa_nom, modo]


func _guardar() -> void:
	var ch: Dictionary = CHAPTERS[actual_idx]
	if ChapterScript.guardar(ch["id"], editor.text):
		sucio = false
		lbl_estado.text = "Guardado: %s (%s)" % [ch["nombre"], ChapterScript.ruta_de(ch["id"])]
		Sonido.efecto("ok")
		_poblar_chapters()
		_validar()
	else:
		lbl_estado.text = "No se pudo guardar el chapter."
		Sonido.efecto("alerta")


func _probar() -> void:
	var parsed := ChapterScript.parsear(editor.text)
	var mapa_nom := str(parsed["datos"].get("load_map", ""))
	if mapa_nom == "":
		lbl_estado.text = 'Primero asigna un mapa con load_map("nombre").'
		Sonido.efecto("alerta")
		return
	var enc := ChapterScript.buscar_mapa(mapa_nom)
	if enc.is_empty():
		lbl_estado.text = 'Mapa "%s" no encontrado en tus mapas guardados.' % mapa_nom
		Sonido.efecto("alerta")
		return
	_guardar()
	Sonido.efecto("ok")
	Game.abrir_mapa(enc["mapa"], "suelto", enc.get("ruta", ""))


func _unhandled_key_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey and ev.pressed):
		return
	if ev.ctrl_pressed and ev.keycode == KEY_S:
		_guardar()
		get_viewport().set_input_as_handled()
	elif ev.keycode == KEY_ESCAPE:
		_volver()
		get_viewport().set_input_as_handled()


func _volver() -> void:
	Sonido.efecto("boton")
	Game.ir_a.emit("menu")
