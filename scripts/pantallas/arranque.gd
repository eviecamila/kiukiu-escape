extends Node
## Arranque estilo Undertale: dibujo de un solo color sobre negro y texto abajo.
## Solo la A (botón 1) lo salta; en pantalla táctil, un toque.
##
## CANCIÓN DE LA INTRO: pon tu archivo como assets/music/propias/intro.ogg (o .mp3/.wav).
## Si no existe, suena la del menú. Para cuadrar los dibujos con tu canción, agrega
## "pausa": segundos a cada diapositiva de ARRANQUE en textos.gd.

const UI = preload("res://scripts/ui/ui.gd")
const T = preload("res://scripts/textos.gd")
const Barrido = preload("res://scripts/ui/barrido.gd")
const Guia = preload("res://scripts/ui/guia.gd")
## Cambia aquí el color de los dibujos.
const COLOR_DIBUJO = Color("ffd23f")
## Segundos que se queda cada cuadro cuando su texto ya salió.
const PAUSA = 2.8
const APAGADO = 0.6

var indice = 0
var raiz: Control
var imagen: TextureRect
var texto: Label
var guia
var barrido
var cancion = "menu"
var espera = 0.0
var saliendo = false
var animacion: Tween


func _ready():
	cancion = "intro" if Sonido.existe("intro") else "menu"
	Sonido.tocar(cancion)
	raiz = UI.pantalla(self, Color.BLACK)
	imagen = TextureRect.new()
	imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	imagen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	imagen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(imagen)
	UI.anclar(imagen, [0.0, 0.0, 1.0, 1.0], [0, 8, 0, -108])
	texto = UI.parrafo("", 15)
	texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(texto)
	UI.anclar(texto, [0.1, 1.0, 0.9, 1.0], [0, -100, 0, -26])
	guia = Guia.new()
	raiz.add_child(guia)
	UI.anclar(guia, [0.0, 1.0, 1.0, 1.0], [0, -22, 0, -4])
	guia.poner([["A", "Saltar"]])
	barrido = Barrido.new()
	barrido.con_b = false  # aquí solo manda la A
	add_child(barrido)
	_mostrar()


func _mostrar():
	var d = T.ARRANQUE[indice]
	imagen.texture = load("res://assets/arranque/%s.png" % d["img"])
	imagen.modulate = Color(COLOR_DIBUJO, 0.0)
	animacion = create_tween()
	animacion.tween_property(imagen, "modulate:a", 1.0, 0.8)
	espera = 0.0
	barrido.empezar(texto, d["texto"], "Narración")


func _process(delta):
	if saliendo:
		return
	# Se sale al soltar, para que el menú no reciba la misma pulsación.
	if Input.is_action_just_released("kk_accion"):
		_salir()
		return
	if barrido.corriendo:
		return
	# La última diapositiva se queda hasta que se presione A.
	if indice >= T.ARRANQUE.size() - 1:
		guia.poner([["A", "Continuar"]])
		return
	espera += delta
	if espera >= float(T.ARRANQUE[indice].get("pausa", PAUSA)):
		indice += 1
		_mostrar()


func _input(event):
	if event is InputEventScreenTouch and not event.pressed and not saliendo:
		_salir()


func _salir():
	saliendo = true
	barrido.parar()
	Sonido.efecto("boton")
	create_tween().tween_property(raiz, "modulate:a", 0.0, APAGADO)
	# Si la intro tiene canción propia, se apaga suavecito antes del menú.
	if cancion != "menu":
		Sonido.desvanecer(APAGADO)
	await get_tree().create_timer(APAGADO).timeout
	Game.ir_a.emit("menu")
