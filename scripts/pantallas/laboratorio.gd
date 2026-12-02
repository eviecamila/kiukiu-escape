extends Node
## Solo para pruebas: abre cualquier computadora suelta (desde el menú) o la que
## manda el editor de mapas con "Probar".

const UI = preload("res://scripts/ui/ui.gd")
const Computadoras = preload("res://scripts/ui/computadoras.gd")
const Compu = preload("res://scripts/mapas/compu.gd")
const Tactil = preload("res://scripts/ui/tactil.gd")
const Guia = preload("res://scripts/ui/guia.gd")

var raiz: Control
var col: VBoxContainer
var aviso: Label
## El botón que toma el foco al cerrar una computadora.
var primero: Button
var boton_dificultad: Button
var boton_reto: Button
var dificultad = 2
var reto = 0
var abierta = null
var controles: Control = null
## La computadora que mandó el editor ({} = el menú de pruebas).
var del_editor = {}


func _ready():
	del_editor = Game.compu_prueba
	Game.compu_prueba = {}
	raiz = UI.pantalla(self)
	col = UI.columna(raiz, 300, 4)
	var titulo = UI.etiqueta("Probar computadoras", 18, UI.ACENTO)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(titulo)
	if del_editor.is_empty():
		_armar_menu()
	else:
		_armar_prueba()
	primero.grab_focus.call_deferred()


func _armar_menu():
	Sonido.tocar("menu")
	boton_dificultad = UI.boton("Dificultad: %d" % dificultad, _cambiar_dificultad, 13)
	col.add_child(boton_dificultad)
	boton_reto = UI.boton("", _cambiar_reto, 13)
	col.add_child(boton_reto)
	_decir_reto()
	for tipo in Computadoras.NOMBRES:
		col.add_child(UI.boton(Computadoras.NOMBRES[tipo], _abrir.bind(tipo), 13))
	_pie("Menú principal")
	primero = boton_dificultad


## Prueba desde el editor: se abre de una vez.
func _armar_prueba():
	primero = UI.boton("Otra vez", _abrir_del_editor, 13)
	col.add_child(primero)
	_pie("Volver al editor")
	_abrir_del_editor.call_deferred()


func _pie(salida):
	aviso = UI.parrafo("", 12, Color("6dff9a"))
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(aviso)
	col.add_child(UI.boton(salida, _salir, 13))
	var guia = Guia.new()
	col.add_child(guia)
	guia.poner([["A", "Elegir"], ["B", "Volver"]])


func _cambiar_dificultad():
	dificultad = dificultad % 3 + 1
	boton_dificultad.text = "Dificultad: %d" % dificultad


func _cambiar_reto():
	reto = (reto + 1) % Compu.RETOS.size()
	_decir_reto()


func _decir_reto():
	boton_reto.text = "Formato: %s" % Compu.RETOS[reto][1].get_slice(" (", 0)


func _abrir(tipo):
	var opciones = Compu.de_tipo(tipo, dificultad)
	# No todos los formatos aplican a todos los tipos.
	for par in Compu.retos_de(opciones["tipo"]):
		if par[0] == Compu.RETOS[reto][0]:
			opciones["reto"] = par[0]
	_jugar(opciones)


func _abrir_del_editor():
	_jugar(del_editor.duplicate(true))


func _jugar(opciones: Dictionary):
	if abierta != null:
		return
	col.visible = false
	abierta = Computadoras.crear(opciones)
	raiz.add_child(abierta)
	abierta.preparar(int(abierta.opciones["nivel"]))
	abierta.resuelto.connect(_cerrar.bind("Resuelta"))
	abierta.cerrado.connect(_cerrar.bind("Se cerró sin resolverla"))
	abierta.perdido.connect(_perdida)
	if Game.tactil and abierta.opciones["tipo"] == "plataforma":
		controles = Tactil.new()
		raiz.add_child(controles)
	abierta.abrir()


func _perdida(motivo):
	_cerrar("Perdiste: %s\nEn el juego se regresa al punto de control." % motivo)


func _cerrar(mensaje):
	if abierta == null:
		return
	abierta.visible = false
	abierta.queue_free()
	abierta = null
	if controles != null:
		controles.visible = false
		controles.queue_free()
		controles = null
	col.visible = true
	aviso.text = mensaje
	primero.grab_focus.call_deferred()


func _salir():
	Game.ir_a.emit("menu" if del_editor.is_empty() else "editor")


func _process(_delta):
	if abierta == null and Input.is_action_just_pressed("kk_b"):
		Sonido.efecto("boton")
		_salir()
