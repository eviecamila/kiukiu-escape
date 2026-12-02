extends Node
## Cap. 2: selección de parámetros del ave (pantalla 100% 2D, con música de piano).
## A la izquierda la gallina cambia según lo que elijas.
## Al terminar: "¿Así está bien?" y, al decir que sí, interrumpe Louis Z.

const UI = preload("res://scripts/ui/ui.gd")
const T = preload("res://scripts/textos.gd")
const GallinaViva = preload("res://scripts/ui/gallina_viva.gd")
const Barrido = preload("res://scripts/ui/barrido.gd")
const Guia = preload("res://scripts/ui/guia.gd")

var valores = {}
var enviado = false
var raiz: Control
var col: VBoxContainer
var listo: Button
var ventana: Control = null
var gallina
var guia
var barrido
## true cuando Louis Z. ya terminó de hablar y se puede continuar.
var puede_seguir = false


func _ready():
	Sonido.tocar("piano")
	valores = Game.parametros.duplicate()
	raiz = UI.pantalla(self)
	col = UI.columna(raiz, 580, 8)
	var titulo = UI.etiqueta("Selección de parámetros de ave", 20, UI.ACENTO)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(titulo)

	var cuerpo = HBoxContainer.new()
	cuerpo.add_theme_constant_override("separation", 14)
	cuerpo.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(cuerpo)
	var marco = PanelContainer.new()
	marco.add_theme_stylebox_override("panel", UI.estilo(Color(0.14, 0.11, 0.25, 1.0)))
	cuerpo.add_child(marco)
	gallina = GallinaViva.new()
	marco.add_child(gallina)
	gallina.poner(valores, Game.skin)

	var tabla = GridContainer.new()
	tabla.columns = 2
	tabla.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tabla.add_theme_constant_override("h_separation", 12)
	tabla.add_theme_constant_override("v_separation", 8)
	cuerpo.add_child(tabla)

	var primero = null
	for clave in ["sexo", "rol", "personalidad"]:
		var rotulo = UI.etiqueta(clave.capitalize(), 14)
		tabla.add_child(rotulo)
		var b = UI.boton("<  %s  >" % valores[clave], Callable(), 13)
		b.custom_minimum_size = Vector2(200, 0)
		b.pressed.connect(_rotar.bind(clave, b, 1))
		b.gui_input.connect(_lados.bind(clave, b))
		_resaltar(b, rotulo)
		tabla.add_child(b)
		if primero == null:
			primero = b

	_deslizador(tabla, "obediencia", "Escala de obediencia")
	_deslizador(tabla, "alimento", "Consumo de alimento")

	listo = UI.boton("Incubar", _preguntar, 15)
	col.add_child(listo)
	guia = Guia.new()
	col.add_child(guia)
	guia.poner([["A", "Elegir"]])
	barrido = Barrido.new()
	add_child(barrido)
	barrido.completo.connect(_al_completar)
	primero.grab_focus.call_deferred()

	raiz.modulate.a = 0.0
	var anim = create_tween()
	anim.tween_property(raiz, "modulate:a", 1.0, 0.7)


## El nombre del renglón que se está cambiando se pinta de amarillo.
func _resaltar(control: Control, rotulo: Label):
	control.focus_entered.connect(rotulo.add_theme_color_override.bind("font_color", UI.ACENTO))
	control.focus_exited.connect(rotulo.add_theme_color_override.bind("font_color", UI.TEXTO))


func _deslizador(tabla, clave, nombre):
	var rotulo = UI.etiqueta(nombre, 14)
	tabla.add_child(rotulo)
	var fila = HBoxContainer.new()
	tabla.add_child(fila)
	var barra = HSlider.new()
	barra.min_value = 0
	barra.max_value = 10
	barra.step = 1
	barra.value = valores[clave]
	barra.custom_minimum_size = Vector2(176, 20)
	_resaltar(barra, rotulo)
	fila.add_child(barra)
	var numero = UI.etiqueta(str(int(valores[clave])), 14, UI.ACENTO)
	fila.add_child(numero)
	barra.value_changed.connect(_cambio.bind(clave, numero))


func _cambio(valor, clave, numero):
	valores[clave] = int(valor)
	numero.text = str(int(valor))
	gallina.poner(valores, Game.skin)
	Sonido.voz("Kiu")


## Izquierda y derecha cambian la opción (A también pasa a la siguiente).
func _lados(event, clave, b):
	for par in [["ui_left", -1], ["ui_right", 1]]:
		if event.is_action_pressed(par[0]):
			if event is InputEventJoypadMotion and not Input.is_action_just_pressed(par[0]):
				b.accept_event()
				return
			_rotar(clave, b, par[1])
			b.accept_event()
			return


func _rotar(clave, b, sentido):
	var lista = T.PARAMETROS[clave]
	var i = posmod(lista.find(valores[clave]) + sentido, lista.size())
	valores[clave] = lista[i]
	b.text = "<  %s  >" % lista[i]
	gallina.poner(valores, Game.skin)
	Sonido.efecto("boton")


# ------------------------------------------------------------ confirmación
func _preguntar():
	if enviado or ventana != null:
		return
	Sonido.efecto("boton")
	col.visible = false
	ventana = Control.new()
	raiz.add_child(ventana)
	ventana.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var caja = UI.columna(ventana, 300, 8)
	var pregunta = UI.etiqueta(T.FORM_PREGUNTA, 20, UI.ACENTO)
	pregunta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(pregunta)
	var muestra = GallinaViva.new()
	muestra.custom_minimum_size = Vector2(108, 108)
	muestra.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	caja.add_child(muestra)
	muestra.poner(valores, Game.skin)
	var resumen = "%s · %s · %s\nObediencia %d · Alimento %d" % [valores["sexo"], valores["rol"],
		valores["personalidad"], valores["obediencia"], valores["alimento"]]
	var detalle = UI.parrafo(resumen, 12)
	detalle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(detalle)
	var si = UI.boton("Sí", _interrumpir, 15)
	caja.add_child(si)
	caja.add_child(UI.boton("No, cambiar algo", _regresar, 13))
	var ayuda = Guia.new()
	caja.add_child(ayuda)
	ayuda.poner([["A", "Elegir"], ["B", "Regresar"]])
	si.grab_focus.call_deferred()


func _regresar():
	Sonido.efecto("boton")
	ventana.visible = false
	ventana.queue_free()
	ventana = null
	col.visible = true
	listo.grab_focus.call_deferred()


func _process(_delta):
	if ventana != null and not enviado and Input.is_action_just_pressed("kk_b"):
		_regresar()
	elif puede_seguir and Input.is_action_just_pressed("kk_accion"):
		puede_seguir = false
		Sonido.efecto("boton")
		Game.siguiente()


func _interrumpir():
	if enviado:
		return
	enviado = true
	Game.parametros = valores.duplicate()
	ventana.visible = false
	ventana.queue_free()
	Sonido.tocar("sigilo")
	Sonido.efecto("alerta")
	ventana = Control.new()
	raiz.add_child(ventana)
	ventana.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var negro = ColorRect.new()
	negro.color = Color.BLACK
	ventana.add_child(negro)
	negro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var caja = UI.columna(ventana, 460, 8)
	var cara = UI.imagen("res://assets/ui/retrato_louis.png", Vector2(0, 144))
	caja.add_child(cara)
	var quien = UI.etiqueta(T.FORM_LOUIS[0], 14, Color("ff5a6a"))
	quien.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(quien)
	var dicho = UI.parrafo(T.FORM_LOUIS[1], 15)
	dicho.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dicho.custom_minimum_size = Vector2(460, 48)
	dicho.visible_characters = 0
	caja.add_child(dicho)
	guia = Guia.new()
	guia.custom_minimum_size = Vector2(0, 18)
	caja.add_child(guia)

	# Parpadeo del retrato y luego el texto, letra por letra, con su voz.
	var anim = create_tween()
	for i in 3:
		anim.tween_property(cara, "modulate", Color(1.0, 0.25, 0.3), 0.08)
		anim.tween_property(cara, "modulate", Color.WHITE, 0.08)
	await anim.finished
	guia.poner([["B", "Mostrar todo"]])
	barrido.empezar(dicho, T.FORM_LOUIS[1], T.FORM_LOUIS[0])


func _al_completar():
	puede_seguir = true
	guia.poner([["A", "Continuar"]])
