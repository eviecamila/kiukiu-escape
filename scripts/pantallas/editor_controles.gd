extends Node
## Editor visual de controles táctiles: permite arrastrar cada control de forma independiente
## (guardando posición normalizada en porcentaje del viewport), ajustar escala/zoom y opacidad,
## y guardar, cargar o restablecer valores por defecto.

const UI = preload("res://scripts/ui/ui.gd")

const CONTROLES_EDITABLES = [
	{"id": "joystick", "nombre": "Joystick"},
	{"id": "kk_accion", "nombre": "Botón A"},
	{"id": "kk_b", "nombre": "Botón B"},
	{"id": "kk_extra", "nombre": "Botón 3 (X)"},
	{"id": "kk_pausa", "nombre": "Pausa (II)"},
]

var borrador = {}
var seleccionado = "kk_accion"
var arrastrando = false
var dedo_activo = -1
var offset_arrastre = Vector2.ZERO
var texturas = {}

var raiz: Control
var lienzo: Control
var barra: PanelContainer
var nombre_lbl: Label
var escala_slider: HSlider
var escala_lbl: Label
var opacidad_slider: HSlider
var opacidad_lbl: Label
var aviso_lbl: Label
var actualizando_ui = false


func _ready():
	borrador = _copia_layout_actual()
	for nombre in ["joystick_base", "joystick_perilla", "boton_accion", "tecla_b", "tecla_x"]:
		var ruta = "res://assets/ui/%s.png" % nombre
		if ResourceLoader.exists(ruta):
			texturas[nombre] = load(ruta)
	raiz = UI.pantalla(self, Color("130d24"))
	lienzo = Control.new()
	lienzo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lienzo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lienzo.draw.connect(_dibujar)
	lienzo.gui_input.connect(_en_lienzo)
	raiz.add_child(lienzo)
	_armar_panel()
	_refrescar_panel()


func _copia_layout_actual() -> Dictionary:
	var copia = {}
	for item in CONTROLES_EDITABLES:
		copia[item["id"]] = Game.obtener_layout_control(item["id"]).duplicate(true)
	return copia


func _armar_panel():
	barra = PanelContainer.new()
	barra.add_theme_stylebox_override("panel", UI.estilo(Color(0.11, 0.08, 0.21, 0.92), UI.ACENTO))
	raiz.add_child(barra)
	UI.anclar_porcentaje(barra, 0.03, 0.03, 0.72, 0.42)

	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	barra.add_child(col)

	var titulo = UI.etiqueta("Editor de controles táctiles (arrastra cada botón)", 13, UI.ACENTO)
	col.add_child(titulo)

	nombre_lbl = UI.etiqueta("", 12)
	col.add_child(nombre_lbl)

	var fila_escala = HBoxContainer.new()
	fila_escala.add_theme_constant_override("separation", 6)
	col.add_child(fila_escala)
	fila_escala.add_child(UI.etiqueta("Escala:", 11))
	escala_slider = HSlider.new()
	escala_slider.min_value = 0.5
	escala_slider.max_value = 2.0
	escala_slider.step = 0.05
	escala_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	escala_slider.value_changed.connect(_cambio_escala)
	fila_escala.add_child(escala_slider)
	escala_lbl = UI.etiqueta("100%", 11, UI.ACENTO)
	escala_lbl.custom_minimum_size = Vector2(44, 0)
	fila_escala.add_child(escala_lbl)

	var fila_op = HBoxContainer.new()
	fila_op.add_theme_constant_override("separation", 6)
	col.add_child(fila_op)
	fila_op.add_child(UI.etiqueta("Opacidad:", 11))
	opacidad_slider = HSlider.new()
	opacidad_slider.min_value = 0.2
	opacidad_slider.max_value = 1.0
	opacidad_slider.step = 0.05
	opacidad_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opacidad_slider.value_changed.connect(_cambio_opacidad)
	fila_op.add_child(opacidad_slider)
	opacidad_lbl = UI.etiqueta("85%", 11, UI.ACENTO)
	opacidad_lbl.custom_minimum_size = Vector2(44, 0)
	fila_op.add_child(opacidad_lbl)

	var fila_btns = HBoxContainer.new()
	fila_btns.add_theme_constant_override("separation", 5)
	col.add_child(fila_btns)
	for par in [["Guardar", _guardar], ["Cargar", _cargar], ["Restablecer", _restablecer], ["Volver", _volver]]:
		var b = UI.boton(par[0], par[1], 11)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		fila_btns.add_child(b)

	aviso_lbl = UI.etiqueta("Toca o arrastra cualquier botón fuera de este cuadro.", 10, UI.TEXTO)
	col.add_child(aviso_lbl)


func _nombre_de(id: String) -> String:
	for item in CONTROLES_EDITABLES:
		if item["id"] == id:
			return item["nombre"]
	return id


func _refrescar_panel():
	actualizando_ui = true
	var cfg = borrador[seleccionado]
	var pos = cfg["pos"]
	nombre_lbl.text = "Seleccionado: %s  (Pos: %d%%, %d%%)" % [
		_nombre_de(seleccionado), roundi(pos[0] * 100.0), roundi(pos[1] * 100.0)]
	escala_slider.value = float(cfg["escala"])
	escala_lbl.text = "%d%%" % roundi(float(cfg["escala"]) * 100.0)
	opacidad_slider.value = float(cfg["opacidad"])
	opacidad_lbl.text = "%d%%" % roundi(float(cfg["opacidad"]) * 100.0)
	actualizando_ui = false
	lienzo.queue_redraw()


func _cambio_escala(valor: float):
	if actualizando_ui:
		return
	borrador[seleccionado]["escala"] = valor
	_refrescar_panel()


func _cambio_opacidad(valor: float):
	if actualizando_ui:
		return
	borrador[seleccionado]["opacidad"] = valor
	_refrescar_panel()


func _guardar():
	Game.establecer_layout_tactil(borrador)
	Sonido.efecto("ok")
	aviso_lbl.text = "Layout guardado correctamente."


func _cargar():
	Game.cargar_layout_tactil()
	borrador = _copia_layout_actual()
	Sonido.efecto("boton")
	aviso_lbl.text = "Último layout guardado recargado."
	_refrescar_panel()


func _restablecer():
	Game.restablecer_layout_tactil()
	borrador = _copia_layout_actual()
	Sonido.efecto("boton")
	aviso_lbl.text = "Valores por defecto restablecidos."
	_refrescar_panel()


func _volver():
	Sonido.efecto("boton")
	Game.ir_a.emit("menu")


func _base_min() -> float:
	var ref = minf(lienzo.size.x, lienzo.size.y)
	return ref if ref > 10.0 else 360.0


func _radio_de(id: String) -> float:
	var cfg = borrador[id]
	var factor = 0.12
	if id == "kk_accion":
		factor = 0.105
	elif id == "kk_pausa":
		factor = 0.055
	elif id != "joystick":
		factor = 0.075
	return maxf(20.0, _base_min() * factor) * float(cfg["escala"])


func _pos_px(id: String) -> Vector2:
	var pos = borrador[id]["pos"]
	var r = _radio_de(id)
	var vp = lienzo.size
	return Vector2(
		clampf(float(pos[0]) * vp.x, r + 4.0, maxf(r + 4.0, vp.x - r - 4.0)),
		clampf(float(pos[1]) * vp.y, r + 4.0, maxf(r + 4.0, vp.y - r - 4.0))
	)


func _control_en(punto: Vector2) -> String:
	for i in range(CONTROLES_EDITABLES.size() - 1, -1, -1):
		var id = CONTROLES_EDITABLES[i]["id"]
		if punto.distance_to(_pos_px(id)) <= _radio_de(id) * 1.25:
			return id
	return ""


func _en_lienzo(event):
	if event is InputEventScreenTouch:
		if event.pressed:
			if dedo_activo == -1:
				_empezar_toque(event.index, event.position)
		elif event.index == dedo_activo:
			_terminar_toque()
	elif event is InputEventScreenDrag and event.index == dedo_activo:
		_mover_toque(event.position)
	elif event is InputEventMouseButton and event.device != Game.DEDO_EMULADO and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_empezar_toque(99, event.position)
		elif dedo_activo == 99:
			_terminar_toque()
	elif event is InputEventMouseMotion and dedo_activo == 99 and arrastrando:
		_mover_toque(event.position)


func _empezar_toque(dedo: int, donde: Vector2):
	var id = _control_en(donde)
	if id == "":
		return
	seleccionado = id
	dedo_activo = dedo
	arrastrando = true
	offset_arrastre = _pos_px(id) - donde
	_refrescar_panel()


func _mover_toque(donde: Vector2):
	if not arrastrando or lienzo.size.x <= 1.0 or lienzo.size.y <= 1.0:
		return
	var meta = donde + offset_arrastre
	var nx = clampf(meta.x / lienzo.size.x, 0.04, 0.96)
	var ny = clampf(meta.y / lienzo.size.y, 0.06, 0.94)
	borrador[seleccionado]["pos"] = [nx, ny]
	_refrescar_panel()


func _terminar_toque():
	arrastrando = false
	dedo_activo = -1


func _dibujar():
	var vp = lienzo.size
	var rejilla = Color(1, 1, 1, 0.06)
	for i in range(1, 10):
		var x = vp.x * i / 10.0
		var y = vp.y * i / 10.0
		lienzo.draw_line(Vector2(x, 0), Vector2(x, vp.y), rejilla)
		lienzo.draw_line(Vector2(0, y), Vector2(vp.x, y), rejilla)

	for item in CONTROLES_EDITABLES:
		var id = item["id"]
		var centro = _pos_px(id)
		var r = _radio_de(id)
		var op = float(borrador[id]["opacidad"])
		if id == "joystick":
			if texturas.has("joystick_base"):
				lienzo.draw_texture_rect(texturas["joystick_base"], Rect2(centro - Vector2(r, r), Vector2(r * 2.0, r * 2.0)), false, Color(1, 1, 1, op))
			else:
				lienzo.draw_circle(centro, r, Color(1, 1, 1, 0.18 * op))
			if texturas.has("joystick_perilla"):
				var rp = r * 0.42
				lienzo.draw_texture_rect(texturas["joystick_perilla"], Rect2(centro - Vector2(rp, rp), Vector2(rp * 2.0, rp * 2.0)), false, Color(1, 1, 1, op))
			else:
				lienzo.draw_circle(centro, r * 0.42, Color(1, 0.82, 0.25, 0.72 * op))
		elif id == "kk_accion":
			if texturas.has("boton_accion"):
				var lado = r * 1.9
				lienzo.draw_texture_rect(texturas["boton_accion"], Rect2(centro - Vector2(lado, lado) / 2.0, Vector2(lado, lado)), false, Color(1, 1, 1, op))
			else:
				lienzo.draw_circle(centro, r, Color(0.2, 0.7, 0.2, 0.65 * op))
				lienzo.draw_string(lienzo.get_theme_default_font(), centro + Vector2(-r * 0.5, r * 0.2), "A", HORIZONTAL_ALIGNMENT_CENTER, int(r), maxi(13, int(r * 0.55)), Color(1, 1, 1, op))
		elif id == "kk_pausa":
			var tam = Vector2(r * 2.1, r * 1.9)
			var rect = Rect2(centro - tam / 2.0, tam)
			lienzo.draw_rect(rect, Color(0.18, 0.14, 0.31, 0.9 * op))
			lienzo.draw_rect(rect, Color(0.42, 0.35, 0.66, op), false, 2.0)
			lienzo.draw_string(lienzo.get_theme_default_font(), centro + Vector2(-tam.x / 2.0, r * 0.3), "II", HORIZONTAL_ALIGNMENT_CENTER, int(tam.x), maxi(12, int(r * 0.75)), Color(1, 1, 1, op))
		else:
			var tex_id = "tecla_b" if id == "kk_b" else "tecla_x"
			if texturas.has(tex_id):
				lienzo.draw_texture_rect(texturas[tex_id], Rect2(centro - Vector2(r, r), Vector2(r * 2.0, r * 2.0)), false, Color(1, 1, 1, op))
			else:
				var letra = "B" if id == "kk_b" else "X"
				lienzo.draw_circle(centro, r, Color(0.35, 0.35, 0.7, 0.65 * op))
				lienzo.draw_string(lienzo.get_theme_default_font(), centro + Vector2(-r * 0.5, r * 0.2), letra, HORIZONTAL_ALIGNMENT_CENTER, int(r), maxi(12, int(r * 0.55)), Color(1, 1, 1, op))

		if id == seleccionado:
			lienzo.draw_arc(centro, r + 5.0, 0.0, TAU, 36, UI.ACENTO, 2.5)
