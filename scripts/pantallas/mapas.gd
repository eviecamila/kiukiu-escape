extends Node
## Lista de mapas propios: jugarlos o abrirlos en el editor.

const UI = preload("res://scripts/ui/ui.gd")
const Formato = preload("res://scripts/mapas/formato.gd")
const Guia = preload("res://scripts/ui/guia.gd")


func _ready():
	if Game.en_prueba:
		Game.terminar_prueba()
	Sonido.tocar("menu")
	var raiz = UI.pantalla(self)
	var col = UI.columna(raiz, 460, 6)
	var titulo = UI.etiqueta("Mapas", 22, UI.ACENTO)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(titulo)
	var primero = null
	var lista = Formato.listar()
	if lista.is_empty():
		var vacio = UI.parrafo("Todavía no hay mapas.", 13)
		vacio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(vacio)
	else:
		var rollo = ScrollContainer.new()
		rollo.custom_minimum_size = Vector2(460, 210)
		rollo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		rollo.follow_focus = true
		col.add_child(rollo)
		var filas = VBoxContainer.new()
		filas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rollo.add_child(filas)
		for entrada in lista:
			var fila = HBoxContainer.new()
			filas.add_child(fila)
			var m = entrada["mapa"]
			var tipo = "2D" if m["modo"] == "plataforma" else "2.5D"
			var b = UI.boton("%s  (%s)" % [m["nombre"], tipo], _jugar.bind(m), 12)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fila.add_child(b)
			if Formato.editor_visible():
				fila.add_child(UI.boton("Editar", _editar.bind(entrada["ruta"]), 12))
			if primero == null:
				primero = b
	if Formato.editor_visible():
		var nuevo = UI.boton("Editor de mapas (con mouse)", _editar.bind(""), 13)
		col.add_child(nuevo)
		if primero == null:
			primero = nuevo
	var volver = UI.boton("Volver", _volver, 13)
	col.add_child(volver)
	var guia = Guia.new()
	col.add_child(guia)
	guia.poner([["A", "Elegir"], ["B", "Volver"]])
	if primero == null:
		primero = volver
	primero.grab_focus.call_deferred()


func _jugar(m):
	if Formato.buscar(m, "P").x < 0:
		return
	Game.abrir_mapa(m.duplicate(true), "suelto")


## ruta vacía = abre el editor con un mapa nuevo.
func _editar(ruta):
	Game.editor_estado = {}
	Game.editor_abrir = ruta
	Game.ir_a.emit("editor")


func _volver():
	Game.ir_a.emit("menu")


func _process(_delta):
	if Input.is_action_just_pressed("kk_b"):
		Sonido.efecto("boton")
		_volver()
