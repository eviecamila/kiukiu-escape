extends Node
## Sinaloa: aquí termina el any%. Kiu decide quedarse o ir a patear a Ziegler.

const UI = preload("res://scripts/ui/ui.gd")
const T = preload("res://scripts/textos.gd")
const Guia = preload("res://scripts/ui/guia.gd")


func _ready():
	Sonido.tocar("menu")
	var nuevo = not Game.any_completado
	Game.any_completado = true
	Game.guardar()
	var raiz = UI.pantalla(self)
	var col = UI.columna(raiz, 460, 10)
	_centrado(col, UI.etiqueta("Sinaloa", 24, UI.ACENTO))
	col.add_child(UI.imagen("res://assets/sprites/kiu%d_0.png" % Game.skin, Vector2(0, 72)))
	_centrado(col, UI.parrafo(T.SINALOA_PREGUNTA, 14))
	var quedarse = UI.boton(T.SINALOA_OPCIONES[0], Game.quedarse_en_sinaloa, 14)
	col.add_child(quedarse)
	col.add_child(UI.boton(T.SINALOA_OPCIONES[1], Game.siguiente, 14))
	if nuevo:
		_centrado(col, UI.etiqueta("¡Roguelite desbloqueado!", 12, Color("6dff9a")))
	var guia = Guia.new()
	col.add_child(guia)
	guia.poner([["A", "Elegir"]])
	quedarse.grab_focus.call_deferred()


func _centrado(col, lbl):
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(lbl)
