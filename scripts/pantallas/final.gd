extends Node
## Finales: any% (Kiu se queda en Sinaloa) y verdadero (Kiu patea a Ziegler).

const UI = preload("res://scripts/ui/ui.gd")
const T = preload("res://scripts/textos.gd")
const Guia = preload("res://scripts/ui/guia.gd")


func _ready():
	Sonido.tocar("menu")
	var es_any = Game.final_tipo == "any"
	if not es_any:
		Game.true_completado = true
		Game.any_completado = true
		Game.progreso = 0
	Game.guardar()
	var raiz = UI.pantalla(self)
	var col = UI.columna(raiz, 480, 8)
	var titulo = "Final any%" if es_any else "Final verdadero"
	_centrado(col, UI.etiqueta(titulo, 24, UI.ACENTO))
	_centrado(col, UI.parrafo(T.FINAL_ANY if es_any else T.FINAL_TRUE, 13))
	_centrado(col, UI.etiqueta("Obedeciste: %d   Desacataste: %d" % [Game.obedeciste, Game.desacataste], 14))
	_centrado(col, UI.parrafo("Demo: si te gusta, compra el juego completo (pago único: $X)", 11))
	if OS.has_feature("web"):
		_centrado(col, UI.parrafo("[Espacio reservado para el anuncio de la demo web]", 11, UI.BORDE))
	var primero = null
	if es_any:
		primero = UI.boton("Cambiar de idea: patear a Ziegler", Game.continuar_campana, 13)
		col.add_child(primero)
	var ruta = UI.boton("Jugar el modo roguelite", Game.nueva_carrera, 13)
	col.add_child(ruta)
	col.add_child(UI.boton("Menú principal", _menu, 13))
	var guia = Guia.new()
	col.add_child(guia)
	guia.poner([["A", "Elegir"]])
	if primero == null:
		primero = ruta
	primero.grab_focus.call_deferred()


func _centrado(col, lbl):
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(lbl)


func _menu():
	Game.ir_a.emit("menu")
