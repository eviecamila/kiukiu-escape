extends Control
## Smartwatch de Kiu (entorno 100% 2D), en pixelart.
## Cacareo (botón A): 1) mantén = posición X, 2) mantén = posición Y, 3) toca = confirmar.
## 2 segundos sin hacer nada cancelan la entrada.
## Con la herramienta de picotazo, el botón 3 cambia entre cacareo y cruceta
## (mueves un marco y picas con A). En pantalla táctil también se puede tocar.
## B cierra el reloj.

signal elegido(id)
signal pide_cerrar

const UI = preload("res://scripts/ui/ui.gd")
const T = preload("res://scripts/textos.gd")
const PixelTexto = preload("res://scripts/ui/pixel_texto.gd")
const Guia = preload("res://scripts/ui/guia.gd")
const DIRECCIONES = {"kk_izq": Vector2.LEFT, "kk_der": Vector2.RIGHT, "kk_arriba": Vector2.UP,
	"kk_abajo": Vector2.DOWN}
const LADO = Vector2(260, 200)
const MARCO = Vector2(304, 268)
const PANTALLA = Vector2(22, 34)
const SEGUNDOS_BARRIDO = 1.6
const SEGUNDOS_CANCELAR = 2.0
const AMARILLO = Color("ffd23f")
const CIAN = Color("78dce6")

var hud = null
var area: Control
var contenido: Control
var cursor: Control
var titulo_lbl
var info_lbl
var guia
var se_puede_cerrar = true
## "cacareo" o "cruceta".
var modo = "cacareo"
var marcado = 0
## true el primer cuadro, para no leer el mismo botón que lo abrió.
var recien = true
var objetivos = []
var fase = "x_espera"
var tiempo = 0.0
var cx = 0.0
var cy = 0.0
var esperar_soltar = true


func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var velo = ColorRect.new()
	velo.color = Color(0.02, 0.01, 0.05, 0.75)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(velo)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var centro = CenterContainer.new()
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col = VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 4)
	centro.add_child(col)

	var cuerpo = Control.new()
	cuerpo.custom_minimum_size = MARCO
	cuerpo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cuerpo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(cuerpo)
	var marco = _imagen("res://assets/ui/reloj_marco.png", Rect2(Vector2.ZERO, MARCO))
	cuerpo.add_child(marco)

	area = Control.new()
	area.position = PANTALLA
	area.size = LADO
	area.clip_contents = true
	area.gui_input.connect(_toque)
	cuerpo.add_child(area)
	var rejilla = Control.new()
	rejilla.size = LADO
	rejilla.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rejilla.draw.connect(_dibujar_fondo.bind(rejilla))
	area.add_child(rejilla)
	contenido = Control.new()
	contenido.size = LADO
	contenido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(contenido)
	titulo_lbl = _texto("", Rect2(6, 0, 150, 20), AMARILLO, 2)
	titulo_lbl.centrado = false
	area.add_child(titulo_lbl)
	cursor = Control.new()
	cursor.size = LADO
	cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cursor.draw.connect(_dibujar_cursor)
	area.add_child(cursor)

	info_lbl = PixelTexto.new()
	info_lbl.escala = 2
	info_lbl.custom_minimum_size = Vector2(600, 20)
	col.add_child(info_lbl)

	guia = Guia.new()
	col.add_child(guia)


# ------------------------------------------------------------ piezas pixelart
func _imagen(ruta, rect: Rect2) -> TextureRect:
	var t = TextureRect.new()
	t.texture = load(ruta)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.position = rect.position
	t.size = rect.size
	return t


func _texto(texto, rect: Rect2, tinta: Color, escala):
	var t = PixelTexto.new()
	t.escala = escala
	t.tinta = tinta
	t.poner(texto)
	t.position = rect.position
	t.size = rect.size
	return t


func _bloque(rect: Rect2, color: Color):
	var r = ColorRect.new()
	r.color = color
	r.position = rect.position
	r.size = rect.size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contenido.add_child(r)


func _dibujar_fondo(lienzo: Control):
	lienzo.draw_rect(Rect2(Vector2.ZERO, LADO), Color("0e2830"))
	for x in range(0, int(LADO.x), 10):
		for y in range(20, int(LADO.y), 10):
			lienzo.draw_rect(Rect2(x + 4, y + 4, 2, 2), Color("17414c"))
	lienzo.draw_rect(Rect2(0, 0, LADO.x, 20), Color("07171d"))
	lienzo.draw_rect(Rect2(0, 18, LADO.x, 2), CIAN)


# ------------------------------------------------------------ vistas
func abrir(vista, puede_cerrar = true):
	visible = true
	se_puede_cerrar = puede_cerrar
	recien = true
	fase = "x_espera"
	esperar_soltar = true
	marcado = 0
	if not Game.tiene_picotazo:
		modo = "cacareo"
	if vista == "mapa":
		_vista_mapa()
	else:
		_vista_apps()
	_ayuda()
	cursor.queue_redraw()


func _vaciar(titulo):
	titulo_lbl.poner(titulo)
	objetivos = []
	for hijo in contenido.get_children():
		hijo.queue_free()


func _icono(id, nombre, dibujo, rect: Rect2, color: Color):
	_bloque(Rect2(rect.position + Vector2(4, 4), rect.size), Color(0, 0, 0, 0.45))
	_bloque(rect, Color.BLACK)
	_bloque(rect.grow(-2), color)
	_bloque(Rect2(rect.position + Vector2(2, 2), Vector2(rect.size.x - 4, 2)), color.lightened(0.35))
	var centro_x = rect.position.x + floorf(rect.size.x / 2.0)
	contenido.add_child(_imagen("res://assets/ui/icono_%s.png" % dibujo,
		Rect2(centro_x - 20, rect.position.y + 6, 40, 40)))
	contenido.add_child(_texto(nombre, Rect2(rect.position.x, rect.position.y + 46, rect.size.x, 20), Color.WHITE, 2))
	objetivos.append({"id": id, "rect": rect})


func _vista_apps():
	_vaciar("Apps")
	_icono("chat", "Chat", "chat", Rect2(20, 28, 100, 72), Color("5a4a8a"))
	_icono("qways", "QWays", "mapa", Rect2(140, 28, 100, 72), Color("2f8f5b"))
	_icono("hora", "Hora", "hora", Rect2(20, 114, 100, 72), Color("8a4a6a"))
	_icono("ajustes", "Ajustes", "ajustes", Rect2(140, 114, 100, 72), Color("55606e"))


func _vista_mapa():
	_vaciar("QWays")
	var margen = Vector2(20, 20)
	contenido.add_child(_imagen("res://assets/ui/reloj_mapa.png", Rect2(margen, Vector2(220, 160))))
	for nombre in T.DESTINOS:
		var p = margen + T.DESTINOS[nombre]
		_bloque(Rect2(p - Vector2(6, 6), Vector2(12, 12)), Color.BLACK)
		_bloque(Rect2(p - Vector2(4, 4), Vector2(8, 8)), Color("e2303e"))
		_bloque(Rect2(p - Vector2(4, 4), Vector2(4, 4)), Color("ff9aa6"))
		var largo_texto = nombre.length() * 6.0
		var x = clampf(p.x - largo_texto / 2.0, 2.0, LADO.x - largo_texto - 2.0)
		contenido.add_child(_texto(nombre, Rect2(x, p.y - 18.0, largo_texto, 10), Color.WHITE, 1))
		objetivos.append({"id": nombre, "rect": Rect2(p - Vector2(18, 16), Vector2(36, 28))})


func aviso(texto):
	info_lbl.poner(texto)


func _ayuda():
	var botones = [["A", "Picar" if modo == "cruceta" else "Cacarear"]]
	if Game.tiene_picotazo:
		botones.append(["X", "Cacareo" if modo == "cruceta" else "Cruceta"])
	if se_puede_cerrar:
		botones.append(["B", "Cerrar"])
	guia.poner(botones)
	if modo == "cruceta":
		aviso("Mueve el marco y pica con A")
		return
	match fase:
		"x_espera":
			aviso("1: mantén A (horizontal)")
		"x_barrido":
			aviso("Suelta para fijar")
		"y_espera":
			aviso("2: mantén A (vertical)")
		"y_barrido":
			aviso("Suelta para fijar")
		"confirmar":
			aviso("3: toca A y confirma")


## Cuántos cacareos van (se muestran como 3 huevos en la barra de arriba).
func _paso_actual() -> int:
	if fase == "x_espera" or fase == "x_barrido":
		return 1
	if fase == "y_espera" or fase == "y_barrido":
		return 2
	return 3


func _cambiar_fase(nueva):
	fase = nueva
	tiempo = 0.0
	_ayuda()


func _process(delta):
	if not visible:
		return
	if get_tree().paused or hud.ocupado() or recien:
		recien = false
		esperar_soltar = true
		return
	if se_puede_cerrar and Input.is_action_just_pressed("kk_b"):
		_cerrar()
		return
	if Input.is_action_just_pressed("kk_extra"):
		if Game.tiene_picotazo:
			_cambiar_modo()
		elif se_puede_cerrar:
			_cerrar()
		return
	if modo == "cruceta":
		_con_cruceta()
		cursor.queue_redraw()
		return
	var pulsado = Input.is_action_pressed("kk_accion")
	if esperar_soltar:
		if not pulsado:
			esperar_soltar = false
		return
	match fase:
		"x_espera":
			if pulsado:
				Sonido.efecto("cacareo")
				_cambiar_fase("x_barrido")
		"x_barrido":
			tiempo += delta
			cx = pingpong(tiempo / SEGUNDOS_BARRIDO, 1.0) * LADO.x
			if not pulsado:
				_cambiar_fase("y_espera")
		"y_espera":
			tiempo += delta
			if pulsado:
				Sonido.efecto("cacareo")
				_cambiar_fase("y_barrido")
			elif tiempo >= SEGUNDOS_CANCELAR:
				_cancelar()
		"y_barrido":
			tiempo += delta
			cy = pingpong(tiempo / SEGUNDOS_BARRIDO, 1.0) * LADO.y
			if not pulsado:
				_cambiar_fase("confirmar")
		"confirmar":
			tiempo += delta
			if pulsado:
				Sonido.efecto("cacareo")
				_cambiar_fase("x_espera")
				esperar_soltar = true
				_activar(Vector2(cx, cy))
			elif tiempo >= SEGUNDOS_CANCELAR:
				_cancelar()
	cursor.queue_redraw()


func _cancelar():
	_cambiar_fase("x_espera")
	aviso("Cancelado. Empieza de nuevo.")


func _cambiar_modo():
	modo = "cacareo" if modo == "cruceta" else "cruceta"
	Sonido.efecto("boton")
	_cambiar_fase("x_espera")
	esperar_soltar = true
	cursor.queue_redraw()


func _con_cruceta():
	if objetivos.is_empty():
		return
	marcado = clampi(marcado, 0, objetivos.size() - 1)
	for accion in DIRECCIONES:
		if Input.is_action_just_pressed(accion):
			var nuevo = _vecino(DIRECCIONES[accion])
			if nuevo != marcado:
				marcado = nuevo
				Sonido.efecto("boton")
	if esperar_soltar:
		esperar_soltar = Input.is_action_pressed("kk_accion")
	elif Input.is_action_just_pressed("kk_accion"):
		Sonido.efecto("cacareo")
		_activar(objetivos[marcado]["rect"].get_center())


## El objetivo más cercano hacia ese lado (o el mismo si no hay).
func _vecino(hacia: Vector2) -> int:
	var desde = objetivos[marcado]["rect"].get_center()
	var mejor = marcado
	var puntos = INF
	for i in objetivos.size():
		var falta = objetivos[i]["rect"].get_center() - desde
		var adelante = falta.dot(hacia)
		if i == marcado or adelante <= 1.0:
			continue
		var valor = adelante + absf(falta.cross(hacia)) * 2.0
		if valor < puntos:
			puntos = valor
			mejor = i
	return mejor


func _dibujar_cursor():
	if modo == "cruceta":
		if marcado < objetivos.size():
			var marco: Rect2 = objetivos[marcado]["rect"].grow(3.0)
			var color = AMARILLO if int(Time.get_ticks_msec() / 250) % 2 == 0 else Color.WHITE
			cursor.draw_rect(marco, color, false, 3.0)
		return
	var paso = _paso_actual()
	for i in 3:
		var x = LADO.x - 52 + i * 16
		var color = AMARILLO if i < paso else Color("2a5560")
		cursor.draw_rect(Rect2(x + 2, 3, 6, 2), color)
		cursor.draw_rect(Rect2(x, 5, 10, 8), color)
		cursor.draw_rect(Rect2(x + 2, 13, 6, 2), color)
	var gx = floorf(cx / 2.0) * 2.0
	var gy = floorf(cy / 2.0) * 2.0
	if fase == "x_barrido" or fase == "y_espera" or fase == "y_barrido":
		for y in range(20, int(LADO.y), 8):
			cursor.draw_rect(Rect2(gx - 1, y, 2, 6), AMARILLO)
	if fase == "y_barrido":
		for x in range(0, int(LADO.x), 8):
			cursor.draw_rect(Rect2(x, gy - 1, 6, 2), AMARILLO)
	if fase == "confirmar":
		for y in range(20, int(LADO.y), 8):
			cursor.draw_rect(Rect2(gx - 1, y, 2, 3), Color(1, 0.82, 0.25, 0.6))
		for x in range(0, int(LADO.x), 8):
			cursor.draw_rect(Rect2(x, gy - 1, 3, 2), Color(1, 0.82, 0.25, 0.6))
		for d in [Vector2(-8, -8), Vector2(4, -8), Vector2(-8, 4), Vector2(4, 4)]:
			cursor.draw_rect(Rect2(Vector2(gx, gy) + d, Vector2(4, 4)), AMARILLO)
		cursor.draw_rect(Rect2(gx - 2, gy - 2, 4, 4), Color.WHITE)


## Toques en la pantalla (el mouse no cuenta: solo llegan los dedos).
func _toque(event):
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if Game.tiene_picotazo:
				_activar(event.position)
			else:
				aviso("Aún no puedes picotear: cacarea.")


func _activar(p: Vector2):
	for o in objetivos:
		if o["rect"].has_point(p):
			Sonido.efecto("ok")
			elegido.emit(o["id"])
			return
	aviso("Ahí no hay nada.")


func _cerrar():
	Sonido.efecto("boton")
	pide_cerrar.emit()
