extends Control
## Joystick virtual y botones A, B y 3 para pantalla táctil (multitáctil).
## Posiciones normalizadas (porcentaje del viewport), escala y opacidad configurables en Game.layout_tactil.
## Sprites propios: pon tus PNG en assets/ui/ (ver LEEME_botones.txt).
## Si un archivo no existe, se dibuja un círculo como antes.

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
	Game.layout_tactil_cambio.connect(queue_redraw)
	resized.connect(queue_redraw)


func _base_min() -> float:
	var ref = minf(size.x, size.y)
	return ref if ref > 10.0 else 360.0


func _radio_joy() -> float:
	var cfg = Game.obtener_layout_control("joystick")
	return maxf(32.0, _base_min() * 0.12) * float(cfg.get("escala", 1.0))


func _radio_boton(accion: String) -> float:
	var cfg = Game.obtener_layout_control(accion)
	var factor = 0.105 if accion == "kk_accion" else 0.075
	return maxf(22.0, _base_min() * factor) * float(cfg.get("escala", 1.0))


func _opacidad(id: String) -> float:
	var cfg = Game.obtener_layout_control(id)
	return clampf(float(cfg.get("opacidad", 0.85)), 0.2, 1.0)


func _pos_control(id: String) -> Vector2:
	var cfg = Game.obtener_layout_control(id)
	var pos = cfg.get("pos", [0.5, 0.5])
	var r = _radio_joy() if id == "joystick" else _radio_boton(id)
	var px = clampf(float(pos[0]) * size.x, r + 4.0, maxf(r + 4.0, size.x - r - 4.0))
	var py = clampf(float(pos[1]) * size.y, r + 4.0, maxf(r + 4.0, size.y - r - 4.0))
	return Vector2(px, py)


func _pos_boton(accion) -> Vector2:
	return _pos_control(accion)


func _boton_en(donde: Vector2) -> String:
	if donde.distance_to(_pos_boton("kk_accion")) <= _radio_boton("kk_accion") * 1.25:
		return "kk_accion"
	for accion in CHICOS:
		if donde.distance_to(_pos_boton(accion)) <= _radio_boton(accion) * 1.35:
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
		_toque(DEDO_MOUSE, event.position, event.pressed)
	elif event is InputEventMouseMotion and event.device != Game.DEDO_EMULADO:
		_arrastre(DEDO_MOUSE, event.position)


func _toque(dedo, donde: Vector2, apretado: bool):
	if apretado:
		var accion = _boton_en(donde)
		if accion != "":
			dedos[dedo] = accion
			Input.action_press(accion)
		elif dedo_joy == -1:
			var joy_pos = _pos_control("joystick")
			var radio_tacto = _radio_joy() * 1.65
			var en_zona_izq = donde.x < size.x * 0.45 and donde.y > size.y * 0.30
			if donde.distance_to(joy_pos) <= radio_tacto or en_zona_izq:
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
		var radio = maxf(16.0, _radio_joy())
		Game.vector_tactil = ((donde - centro) / radio).limit_length(1.0)
		queue_redraw()


func _draw():
	var radio_joy = _radio_joy()
	var op_joy = _opacidad("joystick")
	var base = centro if dedo_joy != -1 else _pos_control("joystick")
	if not _sprite("joystick_base", base, radio_joy * 2.0, op_joy):
		draw_circle(base, radio_joy, Color(1, 1, 1, 0.18 * op_joy))
	var perilla = base + Game.vector_tactil * radio_joy
	if not _sprite("joystick_perilla", perilla, radio_joy * 0.85, op_joy):
		draw_circle(perilla, radio_joy * 0.42, Color(1, 0.82, 0.25, 0.72 * op_joy))

	var hundido = dedos.values().has("kk_accion")
	var nombre = "boton_accion"
	if hundido and texturas.has("boton_accion_hundido"):
		nombre = "boton_accion_hundido"
	var en_a = _pos_boton("kk_accion")
	var radio_a = _radio_boton("kk_accion")
	var op_a = _opacidad("kk_accion")
	var alfa_a = minf(1.0, op_a * (1.15 if hundido else 0.95))
	if not _sprite(nombre, en_a, radio_a * 1.9, alfa_a):
		draw_circle(en_a, radio_a, Color(0.2, 0.7, 0.2, (0.85 if hundido else 0.5) * op_a))
		draw_string(get_theme_default_font(), en_a + Vector2(-radio_a * 0.6, radio_a * 0.2), "A",
			HORIZONTAL_ALIGNMENT_CENTER, int(radio_a * 1.2), maxi(14, int(radio_a * 0.55)),
			Color(1, 1, 1, op_a))

	for accion in CHICOS:
		var op_c = _opacidad(accion)
		var apretado = dedos.values().has(accion)
		var alfa_chico = minf(1.0, op_c * (1.15 if apretado else 0.85))
		var radio_c = _radio_boton(accion)
		var dibujo = CHICOS[accion]
		var en = _pos_boton(accion)
		if not _sprite(dibujo, en, radio_c * 2.0, alfa_chico):
			var letra = "B" if accion == "kk_b" else "X"
			draw_circle(en, radio_c, Color(0.35, 0.35, 0.7, (0.85 if apretado else 0.5) * op_c))
			draw_string(get_theme_default_font(), en + Vector2(-radio_c * 0.6, radio_c * 0.22), letra,
				HORIZONTAL_ALIGNMENT_CENTER, int(radio_c * 1.2), maxi(12, int(radio_c * 0.55)),
				Color(1, 1, 1, op_c))


## Dibuja un sprite propio centrado; regresa false si no existe.
func _sprite(nombre, en: Vector2, lado: float, alfa = 1.0) -> bool:
	if not texturas.has(nombre):
		return false
	draw_texture_rect(texturas[nombre], Rect2(en - Vector2(lado, lado) / 2.0, Vector2(lado, lado)),
		false, Color(1, 1, 1, alfa))
	return true


func _exit_tree():
	Game.vector_tactil = Vector2.ZERO
	for accion in dedos.values():
		Input.action_release(accion)
	dedos = {}
