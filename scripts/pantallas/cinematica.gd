extends Node
## Cinemáticas pixelart: imagen + texto. El contenido está en textos.gd (CINES).
## El texto sale letra por letra. B lo muestra completo; A pasa al siguiente cuadro
## (solo cuando ya salió todo). Mantener B salta la escena entera.

const UI = preload("res://scripts/ui/ui.gd")
const T = preload("res://scripts/textos.gd")
const Barrido = preload("res://scripts/ui/barrido.gd")
const Guia = preload("res://scripts/ui/guia.gd")
## Cuánto hay que mantener B para saltar toda la escena.
const SEGUNDOS_SALTAR = 1.0

var diapositivas = []
var indice = 0
var imagen: TextureRect
var texto: Label
var salto_lbl: Label
var salto_barra: ProgressBar
var guia
var barrido
var aguante = 0.0
var terminado = false


func _ready():
	Sonido.tocar("granja")
	diapositivas = T.CINES.get(Game.pantalla, [])
	var raiz = UI.pantalla(self, Color.BLACK)
	imagen = TextureRect.new()
	imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	imagen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	raiz.add_child(imagen)
	UI.anclar(imagen, [0.0, 0.0, 1.0, 1.0], [0, 4, 0, -118])

	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.estilo(Color(0.07, 0.05, 0.13, 1.0), UI.ACENTO))
	raiz.add_child(panel)
	UI.anclar(panel, [0.04, 1.0, 0.96, 1.0], [0, -112, 0, -6])
	var col = VBoxContainer.new()
	panel.add_child(col)
	texto = UI.parrafo("", 13)
	texto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(texto)
	var fila = HBoxContainer.new()
	fila.custom_minimum_size = Vector2(0, 18)
	col.add_child(fila)
	salto_lbl = UI.etiqueta("Mantén B para saltar", 9, UI.BORDE)
	fila.add_child(salto_lbl)
	salto_barra = ProgressBar.new()
	salto_barra.show_percentage = false
	salto_barra.max_value = 1.0
	salto_barra.step = 0.01
	salto_barra.custom_minimum_size = Vector2(60, 6)
	salto_barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	salto_barra.modulate.a = 0.0
	fila.add_child(salto_barra)
	guia = Guia.new()
	guia.alignment = BoxContainer.ALIGNMENT_END
	guia.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(guia)
	barrido = Barrido.new()
	add_child(barrido)
	barrido.completo.connect(_al_completar)
	_mostrar()


func _mostrar():
	if indice >= diapositivas.size():
		_terminar()
		return
	var d = diapositivas[indice]
	imagen.texture = load("res://assets/cinematicas/%s.png" % d["img"])
	guia.poner([["B", "Mostrar todo"]])
	barrido.empezar(texto, d["texto"], "Narración")


func _al_completar():
	guia.poner([["A", "Continuar"]])


func _process(delta):
	if terminado:
		return
	aguante = aguante + delta if Input.is_action_pressed("kk_b") else 0.0
	salto_barra.value = aguante / SEGUNDOS_SALTAR
	salto_barra.modulate.a = 1.0 if aguante > 0.2 else 0.0
	if aguante >= SEGUNDOS_SALTAR:
		_terminar()
		return
	# Mientras sale el texto, la A no cuenta.
	if not barrido.corriendo and Input.is_action_just_pressed("kk_accion"):
		Sonido.efecto("boton")
		indice += 1
		_mostrar()


func _terminar():
	if terminado:
		return
	terminado = true
	barrido.parar()
	Game.siguiente()
