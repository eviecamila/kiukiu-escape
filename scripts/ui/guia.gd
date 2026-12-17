extends HBoxContainer
## Fila de ayuda con los botones: [A] Continuar   [B] Mostrar todo.
## En teclado agrega la tecla entre paréntesis. En pantalla táctil se pueden tocar.
## Uso: poner([["A", "Continuar"], ["B", "Volver"]])

const UI = preload("res://scripts/ui/ui.gd")
const BOTONES = {
	"A": {"icono": "a", "accion": "kk_accion"},
	"B": {"icono": "b", "accion": "kk_b"},
	"X": {"icono": "x", "accion": "kk_extra"},
}

var pares = []
var tam = 11
var visto_mando = false
var visto_tactil = false
var apretada = ""


func _init():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 10)


func poner(nuevos: Array):
	if nuevos == pares:
		return
	pares = nuevos.duplicate()
	_armar()


func _armar():
	_soltar()
	for hijo in get_children():
		remove_child(hijo)
		hijo.queue_free()
	visto_mando = Game.con_mando
	visto_tactil = Game.tactil
	for par in pares:
		var dato = BOTONES[par[0]]
		var grupo = HBoxContainer.new()
		grupo.add_theme_constant_override("separation", 3)
		grupo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icono = UI.imagen("res://assets/ui/tecla_%s.png" % dato["icono"], Vector2(16, 16))
		grupo.add_child(icono)
		var texto = par[1]
		if not visto_mando and not Game.tactil:
			texto = "(%s) %s" % [Game.nombres_de(dato["accion"], 1), par[1]]
		grupo.add_child(UI.etiqueta(texto, tam))
		if Game.tactil:
			grupo.mouse_filter = Control.MOUSE_FILTER_STOP
			grupo.gui_input.connect(_tocar.bind(dato["accion"]))
		add_child(grupo)


func _process(_delta):
	if (visto_mando != Game.con_mando or visto_tactil != Game.tactil) and not pares.is_empty():
		_armar()


func _tocar(event, accion):
	if event is InputEventMouseButton:
		if event.pressed:
			apretada = accion
			Input.action_press(accion)
		else:
			_soltar()


func _soltar():
	if apretada != "":
		Input.action_release(apretada)
		apretada = ""


func _exit_tree():
	_soltar()
