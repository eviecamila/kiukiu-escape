extends Control
## Joystick virtual y botones A, B y 3 para pantalla táctil (multitáctil).
## Sprites propios: pon tus PNG en assets/ui/ (ver LEEME_botones.txt).
## Si un archivo no existe, se dibuja un círculo como antes.

const RADIO = 40.0
const RADIO_BOTON = 34.0
const RADIO_CHICO = 22.0
const LADO_BOTON = 64.0  # 4 veces el sprite de 16x16
const SPRITES = ["joystick_base", "joystick_perilla", "boton_accion", "boton_accion_hundido",
	"tecla_b", "tecla_x"]
## Acción de cada botón chico y su dibujo.
const CHICOS = {"kk_b": "tecla_b", "kk_extra": "tecla_x"}
## El "dedo" del mouse (los dedos de verdad son 0, 1, 2...).
const DEDO_MOUSE = 99

var texturas = {}
var dedo_joy = -1
## dedo -> acción que está presionando
var dedos = {}
var centro = Vector2.ZERO


func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for nombre in SPRITES:
		var ruta = "res://assets/ui/%s.png" % nombre
		if ResourceLoader.exists(ruta):
			texturas[nombre] = load(ruta)


func _pos_boton(accion) -> Vector2:
	if accion == "kk_b":
		return Vector2(size.x - 130, size.y - 40)
	if accion == "kk_extra":
		return Vector2(size.x - 40, size.y - 130)
	return Vector2(size.x - 62, size.y - 62)


func _boton_en(donde: Vector2) -> String:
	if donde.distance_to(_pos_boton("kk_accion")) <= RADIO_BOTON * 1.2:
		return "kk_accion"
	for accion in CHICOS:
		if donde.distance_to(_pos_boton(accion)) <= RADIO_CHICO * 1.3:
			return accion
	return ""


func _input(event):
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		_toque(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		_arrastre(event.index, event.position)
	elif event is InputEventMouseButton and event.device != Game.DEDO_EMULADO \
			and event.button_index == MOUSE_BUTTON_LEFT:
		# Con los controles táctiles prendidos en una compu, el mouse es un dedo.
		# (Los toques de pantalla que Godot copia como mouse traen DEDO_EMULADO: se ignoran.)
		_toque(DEDO_MOUSE, event.position, event.pressed)
	elif event is InputEventMouseMotion and event.device != Game.DEDO_EMULADO:
		_arrastre(DEDO_MOUSE, event.position)


func _toque(dedo, donde: Vector2, apretado: bool):
	if apretado:
		var accion = _boton_en(donde)
		if accion != "":
			dedos[dedo] = accion
			Input.action_press(accion)
		elif dedo_joy == -1 and donde.x < size.x * 0.45 and donde.y > size.y * 0.35:
			dedo_joy = dedo
			centro = donde
	else:
		if dedos.has(dedo):
			Input.action_release(dedos[dedo])
			dedos.erase(dedo)
		if dedo == dedo_joy:
			dedo_joy = -1
			Game.vector_tactil = Vector2.ZERO
	queue_redraw()


func _arrastre(dedo, donde: Vector2):
	if dedo == dedo_joy:
		Game.vector_tactil = ((donde - centro) / RADIO).limit_length(1.0)
		queue_redraw()


func _draw():
	var base = centro if dedo_joy != -1 else Vector2(70, size.y - 70)
	if not _sprite("joystick_base", base, RADIO * 2.0):
		draw_circle(base, RADIO, Color(1, 1, 1, 0.12))
	var perilla = base + Game.vector_tactil * RADIO
	if not _sprite("joystick_perilla", perilla, 32.0):
		draw_circle(perilla, 16.0, Color(1, 0.82, 0.25, 0.6))
	var hundido = dedos.values().has("kk_accion")
	var nombre = "boton_accion"
	if hundido and texturas.has("boton_accion_hundido"):
		nombre = "boton_accion_hundido"
	var en_a = _pos_boton("kk_accion")
	if not _sprite(nombre, en_a, LADO_BOTON):
		var alfa = 0.75 if hundido else 0.4
		draw_circle(en_a, RADIO_BOTON, Color(0.2, 0.7, 0.2, alfa))
		draw_string(get_theme_default_font(), en_a + Vector2(-24, 6), "A",
			HORIZONTAL_ALIGNMENT_CENTER, 48, 18)
	for accion in CHICOS:
		var alfa_chico = 1.0 if dedos.values().has(accion) else 0.65
		var dibujo = CHICOS[accion]
		if texturas.has(dibujo):
			var en = _pos_boton(accion)
			draw_texture_rect(texturas[dibujo], Rect2(en - Vector2(24, 24), Vector2(48, 48)),
				false, Color(1, 1, 1, alfa_chico))


## Dibuja un sprite propio centrado; regresa false si no existe.
func _sprite(nombre, en: Vector2, lado: float) -> bool:
	if not texturas.has(nombre):
		return false
	draw_texture_rect(texturas[nombre], Rect2(en - Vector2(lado, lado) / 2.0, Vector2(lado, lado)), false)
	return true


func _exit_tree():
	Game.vector_tactil = Vector2.ZERO
	for accion in dedos.values():
		Input.action_release(accion)
	dedos = {}
