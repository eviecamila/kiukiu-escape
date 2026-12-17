extends Control
## Editor de cutscenes integrado al editor de mapas.
## Cutscene: { "name": String, "frames": Array[Frame] }
## Frame: { "id": int (único), "image": String, "text": String, "autoskip_time": float, "can_skip": bool }

const UI = preload("res://scripts/ui/ui.gd")
const Barrido = preload("res://scripts/ui/barrido.gd")

const LETRA = 14

var cutscenes: Array = []
var cs_idx: int = -1
var frame_idx: int = -1
var al_cerrar: Callable = Callable()

# UI principal
var lista_cs: VBoxContainer
var lista_frames: VBoxContainer
var nombre_cs_edit: LineEdit
var frame_id_lbl: Label
var img_edit: LineEdit
var img_preview: TextureRect
var texto_edit: TextEdit
var autoskip_spin: SpinBox
var canskip_chk: CheckBox
var panel_frame_box: VBoxContainer
var aviso_lbl: Label
var file_dialog: FileDialog

# Vista previa (reproductor)
var preview_layer: Control = null
var prev_img: TextureRect = null
var prev_txt: Label = null
var prev_info: Label = null
var prev_barrido = null
var prev_idx: int = 0
var prev_timer: float = 0.0
var prev_activo: bool = false
var prev_frames: Array = []

var _cargando_ui: bool = false

# Recortador de imagen
var crop_layer: Control = null
var crop_img: Image = null
var crop_tex: ImageTexture = null
var crop_canvas: Control = null
var crop_rect: Rect2i = Rect2i()
var crop_draw_rect: Rect2 = Rect2()
var crop_dragging: bool = false
var crop_start: Vector2 = Vector2.ZERO
var crop_x_spin: SpinBox = null
var crop_y_spin: SpinBox = null
var crop_w_spin: SpinBox = null
var crop_h_spin: SpinBox = null
var crop_name_edit: LineEdit = null
var crop_info_lbl: Label = null
var _crop_syncing: bool = false


func preparar(iniciales: Array, cerrar_cb: Callable):
	al_cerrar = cerrar_cb
	cutscenes = []
	for c in iniciales:
		if c is Dictionary:
			cutscenes.append(_normalizar_cutscene(c))
	_armar_ui()
	if not cutscenes.is_empty():
		cs_idx = 0
		if not cutscenes[0]["frames"].is_empty():
			frame_idx = 0
	_refrescar_todo()


func _normalizar_cutscene(c: Dictionary) -> Dictionary:
	var frames_limpios = []
	var usados = {}
	var next_id = 1
	var crudos = c.get("frames", [])
	if crudos is Array:
		for f in crudos:
			if not (f is Dictionary):
				continue
			var fid = int(f.get("id", next_id))
			if fid <= 0 or usados.has(fid):
				while usados.has(next_id):
					next_id += 1
				fid = next_id
			usados[fid] = true
			next_id = maxi(next_id, fid + 1)
			frames_limpios.append({
				"id": fid,
				"image": str(f.get("image", "")),
				"text": str(f.get("text", "")),
				"autoskip_time": maxf(0.0, float(f.get("autoskip_time", 0.0))),
				"can_skip": bool(f.get("can_skip", true)),
			})
	return {
		"name": str(c.get("name", "Nueva cutscene")),
		"frames": frames_limpios,
	}


func _siguiente_frame_id(cs: Dictionary) -> int:
	var max_id = 0
	for f in cs["frames"]:
		max_id = maxi(max_id, int(f.get("id", 0)))
	return max_id + 1


func _armar_ui():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var velo = ColorRect.new()
	velo.color = Color(0.04, 0.03, 0.09, 0.99)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(velo)

	var marco = MarginContainer.new()
	marco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	marco.add_theme_constant_override("margin_left", 14)
	marco.add_theme_constant_override("margin_right", 14)
	marco.add_theme_constant_override("margin_top", 10)
	marco.add_theme_constant_override("margin_bottom", 10)
	add_child(marco)

	var root_col = VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 8)
	marco.add_child(root_col)

	# Barra superior
	var barra = HBoxContainer.new()
	barra.add_theme_constant_override("separation", 8)
	root_col.add_child(barra)
	barra.add_child(UI.etiqueta("Editor de Cutscenes", 18, UI.ACENTO))
	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.add_child(spacer)
	barra.add_child(UI.boton("Vista previa", _iniciar_preview, LETRA))
	barra.add_child(UI.boton("Guardar y cerrar", _guardar_y_cerrar, LETRA))
	barra.add_child(UI.boton("Cancelar", _cancelar, LETRA))

	# Cuerpo en 3 columnas
	var cuerpo = HBoxContainer.new()
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_theme_constant_override("separation", 10)
	root_col.add_child(cuerpo)

	# Columna 1: Lista de Cutscenes
	var col_cs = VBoxContainer.new()
	col_cs.custom_minimum_size = Vector2(200, 0)
	col_cs.add_theme_constant_override("separation", 6)
	cuerpo.add_child(col_cs)
	col_cs.add_child(UI.etiqueta("Cutscenes", LETRA + 1, UI.ACENTO))
	var btns_cs = HBoxContainer.new()
	col_cs.add_child(btns_cs)
	var b_nueva = UI.boton("+ Nueva", _nueva_cutscene, LETRA - 1)
	b_nueva.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btns_cs.add_child(b_nueva)
	btns_cs.add_child(UI.boton("Borrar", _borrar_cutscene, LETRA - 1))
	var rollo_cs = ScrollContainer.new()
	rollo_cs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col_cs.add_child(rollo_cs)
	lista_cs = VBoxContainer.new()
	lista_cs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_cs.add_theme_constant_override("separation", 4)
	rollo_cs.add_child(lista_cs)

	# Columna 2: Frames de la Cutscene seleccionada
	var col_fr = VBoxContainer.new()
	col_fr.custom_minimum_size = Vector2(220, 0)
	col_fr.add_theme_constant_override("separation", 6)
	cuerpo.add_child(col_fr)
	col_fr.add_child(UI.etiqueta("Nombre:", LETRA - 1))
	nombre_cs_edit = LineEdit.new()
	nombre_cs_edit.add_theme_font_size_override("font_size", LETRA)
	nombre_cs_edit.text_changed.connect(_on_nombre_cs_changed)
	col_fr.add_child(nombre_cs_edit)
	col_fr.add_child(UI.etiqueta("Frames (en orden)", LETRA + 1, UI.ACENTO))
	var btns_fr = HBoxContainer.new()
	col_fr.add_child(btns_fr)
	var b_fr = UI.boton("+ Frame", _nuevo_frame, LETRA - 1)
	b_fr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btns_fr.add_child(b_fr)
	btns_fr.add_child(UI.boton("↑", _mover_frame.bind(-1), LETRA - 1))
	btns_fr.add_child(UI.boton("↓", _mover_frame.bind(1), LETRA - 1))
	btns_fr.add_child(UI.boton("✕", _borrar_frame, LETRA - 1))
	var rollo_fr = ScrollContainer.new()
	rollo_fr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col_fr.add_child(rollo_fr)
	lista_frames = VBoxContainer.new()
	lista_frames.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_frames.add_theme_constant_override("separation", 4)
	rollo_fr.add_child(lista_frames)

	# Columna 3: Propiedades del Frame
	var rollo_ed = ScrollContainer.new()
	rollo_ed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rollo_ed.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_child(rollo_ed)
	panel_frame_box = VBoxContainer.new()
	panel_frame_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_frame_box.add_theme_constant_override("separation", 6)
	rollo_ed.add_child(panel_frame_box)

	panel_frame_box.add_child(UI.etiqueta("Propiedades del Frame", LETRA + 1, UI.ACENTO))
	frame_id_lbl = UI.etiqueta("ID: -", LETRA, Color("9ad7ff"))
	panel_frame_box.add_child(frame_id_lbl)

	panel_frame_box.add_child(UI.etiqueta("Imagen 2D (ruta res:// o archivo):", LETRA - 1))
	var fila_img = HBoxContainer.new()
	fila_img.add_theme_constant_override("separation", 6)
	panel_frame_box.add_child(fila_img)
	img_edit = LineEdit.new()
	img_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	img_edit.add_theme_font_size_override("font_size", LETRA - 1)
	img_edit.placeholder_text = "res://assets/cinematicas/..."
	img_edit.text_changed.connect(_on_img_changed)
	fila_img.add_child(img_edit)
	fila_img.add_child(UI.boton("Elegir...", _abrir_selector_imagen, LETRA - 1))
	fila_img.add_child(UI.boton("Recortar...", _abrir_recorte, LETRA - 1))

	img_preview = TextureRect.new()
	img_preview.custom_minimum_size = Vector2(0, 140)
	img_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel_frame_box.add_child(img_preview)

	panel_frame_box.add_child(UI.etiqueta("Texto de la cutscene:", LETRA - 1))
	texto_edit = TextEdit.new()
	texto_edit.custom_minimum_size = Vector2(0, 96)
	texto_edit.add_theme_font_size_override("font_size", LETRA - 1)
	texto_edit.text_changed.connect(_on_texto_changed)
	panel_frame_box.add_child(texto_edit)

	var fila_auto = HBoxContainer.new()
	fila_auto.add_theme_constant_override("separation", 8)
	panel_frame_box.add_child(fila_auto)
	fila_auto.add_child(UI.etiqueta("autoskip_time (seg, 0 = esperar botón):", LETRA - 1))
	autoskip_spin = SpinBox.new()
	autoskip_spin.min_value = 0.0
	autoskip_spin.max_value = 120.0
	autoskip_spin.step = 0.5
	autoskip_spin.value = 0.0
	autoskip_spin.value_changed.connect(_on_autoskip_changed)
	fila_auto.add_child(autoskip_spin)

	canskip_chk = CheckBox.new()
	canskip_chk.text = "can_skip (permitir saltar este frame antes de terminar)"
	canskip_chk.add_theme_font_size_override("font_size", LETRA - 1)
	canskip_chk.toggled.connect(_on_canskip_toggled)
	panel_frame_box.add_child(canskip_chk)

	aviso_lbl = UI.etiqueta("", LETRA - 1, Color("ffd23f"))
	root_col.add_child(aviso_lbl)

	# Diálogo de selección de imagen 2D
	file_dialog = FileDialog.new()
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Imágenes 2D"])
	file_dialog.file_selected.connect(_on_imagen_elegida)
	add_child(file_dialog)


func _cs_actual():
	if cs_idx < 0 or cs_idx >= cutscenes.size():
		return null
	return cutscenes[cs_idx]


func _frame_actual():
	var cs = _cs_actual()
	if cs == null:
		return null
	if frame_idx < 0 or frame_idx >= cs["frames"].size():
		return null
	return cs["frames"][frame_idx]


func _refrescar_todo():
	_cargando_ui = true
	for h in lista_cs.get_children():
		h.queue_free()
	for i in cutscenes.size():
		var cs = cutscenes[i]
		var tit = str(cs["name"]) if str(cs["name"]).strip_edges() != "" else "(Sin nombre)"
		var b = UI.boton("%s (%d)" % [tit, cs["frames"].size()], _seleccionar_cs.bind(i), LETRA - 1)
		if i == cs_idx:
			b.modulate = UI.ACENTO
		lista_cs.add_child(b)

	for h in lista_frames.get_children():
		h.queue_free()
	var cs = _cs_actual()
	nombre_cs_edit.editable = cs != null
	if cs != null:
		nombre_cs_edit.text = cs["name"]
		for i in cs["frames"].size():
			var f = cs["frames"][i]
			var snip = str(f["text"]).replace("\n", " ").strip_edges()
			if snip.length() > 16:
				snip = snip.substr(0, 16) + "…"
			var marca = "" if f["can_skip"] else " [🔒]"
			var b = UI.boton("#%d%s %s" % [int(f["id"]), marca, snip], _seleccionar_frame.bind(i), LETRA - 2)
			if i == frame_idx:
				b.modulate = UI.ACENTO
			lista_frames.add_child(b)
	else:
		nombre_cs_edit.text = ""

	var f = _frame_actual()
	var hay_f = f != null
	img_edit.editable = hay_f
	texto_edit.editable = hay_f
	autoskip_spin.editable = hay_f
	canskip_chk.disabled = not hay_f
	if hay_f:
		frame_id_lbl.text = "ID único: #%d  (Orden %d de %d)" % [int(f["id"]), frame_idx + 1, cs["frames"].size()]
		img_edit.text = f["image"]
		texto_edit.text = f["text"]
		autoskip_spin.value = float(f["autoskip_time"])
		canskip_chk.button_pressed = bool(f["can_skip"])
		_cargar_preview_imagen(f["image"], img_preview)
	else:
		frame_id_lbl.text = "Selecciona o crea un Frame"
		img_edit.text = ""
		texto_edit.text = ""
		autoskip_spin.value = 0.0
		canskip_chk.button_pressed = true
		img_preview.texture = null
	_cargando_ui = false


func _cargar_preview_imagen(ruta: String, target: TextureRect):
	var r = ruta.strip_edges()
	if r == "":
		target.texture = null
		return
	if ResourceLoader.exists(r):
		target.texture = load(r)
		return
	if FileAccess.file_exists(r):
		var img = Image.load_from_file(r)
		if img != null:
			target.texture = ImageTexture.create_from_image(img)
			return
	target.texture = null


func _seleccionar_cs(i: int):
	cs_idx = i
	var cs = _cs_actual()
	frame_idx = 0 if (cs != null and not cs["frames"].is_empty()) else -1
	_refrescar_todo()


func _seleccionar_frame(i: int):
	frame_idx = i
	_refrescar_todo()


func _nueva_cutscene():
	var cs = {
		"name": "Cutscene %d" % (cutscenes.size() + 1),
		"frames": [{
			"id": 1,
			"image": "",
			"text": "Escribe el texto del primer frame...",
			"autoskip_time": 0.0,
			"can_skip": true,
		}]
	}
	cutscenes.append(cs)
	cs_idx = cutscenes.size() - 1
	frame_idx = 0
	_refrescar_todo()


func _borrar_cutscene():
	if _cs_actual() == null:
		return
	cutscenes.remove_at(cs_idx)
	cs_idx = mini(cs_idx, cutscenes.size() - 1)
	var cs = _cs_actual()
	frame_idx = 0 if (cs != null and not cs["frames"].is_empty()) else -1
	_refrescar_todo()


func _nuevo_frame():
	var cs = _cs_actual()
	if cs == null:
		aviso_lbl.text = "Primero crea o selecciona una cutscene."
		return
	var fid = _siguiente_frame_id(cs)
	cs["frames"].append({
		"id": fid,
		"image": "",
		"text": "",
		"autoskip_time": 0.0,
		"can_skip": true,
	})
	frame_idx = cs["frames"].size() - 1
	aviso_lbl.text = "Frame #%d agregado." % fid
	_refrescar_todo()


func _borrar_frame():
	var cs = _cs_actual()
	if _frame_actual() == null:
		return
	cs["frames"].remove_at(frame_idx)
	frame_idx = mini(frame_idx, cs["frames"].size() - 1)
	_refrescar_todo()


func _mover_frame(delta: int):
	var cs = _cs_actual()
	if _frame_actual() == null:
		return
	var nuevo = frame_idx + delta
	if nuevo < 0 or nuevo >= cs["frames"].size():
		return
	var tmp = cs["frames"][frame_idx]
	cs["frames"][frame_idx] = cs["frames"][nuevo]
	cs["frames"][nuevo] = tmp
	frame_idx = nuevo
	_refrescar_todo()


func _on_nombre_cs_changed(val: String):
	if _cargando_ui or _cs_actual() == null:
		return
	_cs_actual()["name"] = val
	if cs_idx >= 0 and cs_idx < lista_cs.get_child_count():
		var b = lista_cs.get_child(cs_idx)
		if b is Button:
			b.text = "%s (%d)" % [val if val.strip_edges() != "" else "(Sin nombre)", _cs_actual()["frames"].size()]


func _on_img_changed(val: String):
	if _cargando_ui or _frame_actual() == null:
		return
	_frame_actual()["image"] = val
	_cargar_preview_imagen(val, img_preview)


func _on_texto_changed():
	if _cargando_ui or _frame_actual() == null:
		return
	_frame_actual()["text"] = texto_edit.text


func _on_autoskip_changed(val: float):
	if _cargando_ui or _frame_actual() == null:
		return
	_frame_actual()["autoskip_time"] = maxf(0.0, val)


func _on_canskip_toggled(pressed: bool):
	if _cargando_ui or _frame_actual() == null:
		return
	_frame_actual()["can_skip"] = pressed


func _abrir_selector_imagen():
	if _frame_actual() == null:
		return
	file_dialog.current_dir = ProjectSettings.globalize_path("res://assets/cinematicas")
	file_dialog.popup_centered_ratio(0.7)


func _on_imagen_elegida(path: String):
	if _frame_actual() == null:
		return
	var proj = ProjectSettings.globalize_path("res://")
	var guardada = path
	if path.begins_with(proj):
		guardada = "res://" + path.substr(proj.length()).trim_prefix("/")
	_frame_actual()["image"] = guardada
	img_edit.text = guardada
	_cargar_preview_imagen(guardada, img_preview)


func _guardar_y_cerrar():
	if al_cerrar.is_valid():
		al_cerrar.call(cutscenes.duplicate(true))


func _cancelar():
	if al_cerrar.is_valid():
		al_cerrar.call(null)


# ------------------------------------------------------------ vista previa
func _iniciar_preview():
	var cs = _cs_actual()
	if cs == null or cs["frames"].is_empty():
		aviso_lbl.text = "No hay frames para previsualizar."
		return
	prev_frames = cs["frames"]
	prev_idx = 0
	prev_activo = true
	preview_layer = Control.new()
	preview_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(preview_layer)
	var bg = ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview_layer.add_child(bg)
	prev_img = TextureRect.new()
	prev_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	prev_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	prev_img.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview_layer.add_child(prev_img)
	UI.anclar(prev_img, [0.0, 0.0, 1.0, 1.0], [16, 16, -16, -130])
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.estilo(Color(0.07, 0.05, 0.13, 1.0), UI.ACENTO))
	preview_layer.add_child(panel)
	UI.anclar(panel, [0.05, 1.0, 0.95, 1.0], [0, -120, 0, -12])
	var col = VBoxContainer.new()
	panel.add_child(col)
	prev_txt = UI.parrafo("", 16)
	prev_txt.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(prev_txt)
	var pie = HBoxContainer.new()
	col.add_child(pie)
	prev_info = UI.etiqueta("", 12, Color("9ad7ff"))
	prev_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pie.add_child(prev_info)
	pie.add_child(UI.boton("Cerrar preview", _cerrar_preview, 12))
	prev_barrido = Barrido.new()
	preview_layer.add_child(prev_barrido)
	_mostrar_prev_frame()


func _mostrar_prev_frame():
	if prev_idx >= prev_frames.size():
		_cerrar_preview()
		return
	var f = prev_frames[prev_idx]
	_cargar_preview_imagen(str(f["image"]), prev_img)
	prev_timer = float(f["autoskip_time"])
	var estado_skip = "Saltable" if f["can_skip"] else "Obligatorio hasta terminar texto"
	prev_info.text = "Frame #%d (%d/%d) · %s · [C] Avanzar · [X] Mostrar todo" % [
		int(f["id"]), prev_idx + 1, prev_frames.size(), estado_skip]
	prev_barrido.empezar(prev_txt, str(f["text"]), "")


func _process(delta):
	if not prev_activo:
		return
	var f = prev_frames[prev_idx]
	var puede_saltar = bool(f["can_skip"])
	if Input.is_action_just_pressed("kk_b") and prev_barrido.corriendo and puede_saltar:
		prev_barrido.terminar()
	if Input.is_action_just_pressed("kk_accion"):
		if not prev_barrido.corriendo or puede_saltar:
			prev_idx += 1
			_mostrar_prev_frame()
			return
	if float(f["autoskip_time"]) > 0.0 and not prev_barrido.corriendo:
		prev_timer -= delta
		if prev_timer <= 0.0:
			prev_idx += 1
			_mostrar_prev_frame()


func _cerrar_preview():
	prev_activo = false
	if prev_barrido != null:
		prev_barrido.parar()
		prev_barrido = null
	if preview_layer != null and is_instance_valid(preview_layer):
		preview_layer.queue_free()
	preview_layer = null


# ------------------------------------------------------------ recortar imagen
func _cargar_image_cruda(ruta: String) -> Image:
	var r = ruta.strip_edges()
	if r == "":
		return null
	if ResourceLoader.exists(r):
		var res = load(r)
		if res is Texture2D:
			var img_res = res.get_image()
			if img_res != null:
				return img_res.duplicate()
			var path_abs = ProjectSettings.globalize_path(r)
			if FileAccess.file_exists(path_abs):
				return Image.load_from_file(path_abs)
	if FileAccess.file_exists(r):
		return Image.load_from_file(r)
	var abs_r = ProjectSettings.globalize_path(r)
	if FileAccess.file_exists(abs_r):
		return Image.load_from_file(abs_r)
	return null


func _abrir_recorte():
	var f = _frame_actual()
	if f == null:
		aviso_lbl.text = "Primero selecciona un frame."
		return
	crop_img = _cargar_image_cruda(str(f["image"]))
	if crop_img == null:
		aviso_lbl.text = "Carga primero una imagen válida antes de recortar."
		return
	if crop_img.is_compressed():
		crop_img.decompress()
	crop_tex = ImageTexture.create_from_image(crop_img)
	var iw = crop_img.get_width()
	var ih = crop_img.get_height()
	crop_rect = Rect2i(0, 0, iw, ih)

	crop_layer = Control.new()
	crop_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(crop_layer)
	var bg = ColorRect.new()
	bg.color = Color(0.03, 0.02, 0.07, 0.98)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	crop_layer.add_child(bg)

	var margen = MarginContainer.new()
	margen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margen.add_theme_constant_override("margin_left", 16)
	margen.add_theme_constant_override("margin_right", 16)
	margen.add_theme_constant_override("margin_top", 12)
	margen.add_theme_constant_override("margin_bottom", 12)
	crop_layer.add_child(margen)

	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	margen.add_child(col)

	var top = HBoxContainer.new()
	col.add_child(top)
	top.add_child(UI.etiqueta("Recortar imagen (arrastra sobre la imagen o ajusta X/Y/W/H)", 15, UI.ACENTO))
	var sp = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(UI.boton("Cancelar", _cerrar_recorte, LETRA - 1))

	crop_canvas = Control.new()
	crop_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	crop_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crop_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	crop_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	crop_canvas.draw.connect(_dibujar_crop)
	crop_canvas.gui_input.connect(_input_crop)
	col.add_child(crop_canvas)

	var fila_nums = HBoxContainer.new()
	fila_nums.add_theme_constant_override("separation", 6)
	col.add_child(fila_nums)
	crop_x_spin = _crear_crop_spin(fila_nums, "X:", 0, iw - 1, 0)
	crop_y_spin = _crear_crop_spin(fila_nums, "Y:", 0, ih - 1, 0)
	crop_w_spin = _crear_crop_spin(fila_nums, "W:", 1, iw, iw)
	crop_h_spin = _crear_crop_spin(fila_nums, "H:", 1, ih, ih)

	var fila_save = HBoxContainer.new()
	fila_save.add_theme_constant_override("separation", 8)
	col.add_child(fila_save)
	fila_save.add_child(UI.etiqueta("Guardar como (.png):", LETRA - 1))
	crop_name_edit = LineEdit.new()
	crop_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crop_name_edit.add_theme_font_size_override("font_size", LETRA - 1)
	var base_nom = str(f["image"]).get_file().get_basename()
	crop_name_edit.text = (base_nom if base_nom != "" else "arte") + "_recorte"
	fila_save.add_child(crop_name_edit)
	fila_save.add_child(UI.boton("Guardar recorte", _guardar_recorte, LETRA))

	crop_info_lbl = UI.etiqueta("Original: %dx%d px  |  Recorte: %dx%d px" % [iw, ih, iw, ih], LETRA - 2, Color("9ad7ff"))
	col.add_child(crop_info_lbl)
	crop_canvas.queue_redraw()


func _crear_crop_spin(padre: Control, rot: String, mn: int, mx: int, val: int) -> SpinBox:
	padre.add_child(UI.etiqueta(rot, LETRA - 1))
	var s = SpinBox.new()
	s.min_value = mn
	s.max_value = mx
	s.step = 1
	s.value = val
	s.value_changed.connect(_on_crop_spin_changed)
	padre.add_child(s)
	return s


func _on_crop_spin_changed(_val):
	if _crop_syncing or crop_img == null:
		return
	var iw = crop_img.get_width()
	var ih = crop_img.get_height()
	var x = clampi(int(crop_x_spin.value), 0, iw - 1)
	var y = clampi(int(crop_y_spin.value), 0, ih - 1)
	var w = clampi(int(crop_w_spin.value), 1, iw - x)
	var h = clampi(int(crop_h_spin.value), 1, ih - y)
	crop_rect = Rect2i(x, y, w, h)
	crop_info_lbl.text = "Original: %dx%d px  |  Recorte: %dx%d px en (%d, %d)" % [iw, ih, w, h, x, y]
	crop_canvas.queue_redraw()


func _dibujar_crop():
	if crop_tex == null or crop_canvas == null:
		return
	var area = crop_canvas.size
	var iw = float(crop_img.get_width())
	var ih = float(crop_img.get_height())
	var esc = minf(area.x / iw, area.y / ih)
	var dw = iw * esc
	var dh = ih * esc
	crop_draw_rect = Rect2((area.x - dw) * 0.5, (area.y - dh) * 0.5, dw, dh)
	crop_canvas.draw_rect(Rect2(Vector2.ZERO, area), Color(0.08, 0.06, 0.14, 1.0))
	crop_canvas.draw_texture_rect(crop_tex, crop_draw_rect, false)
	# Rectángulo de recorte en pantalla
	var r = Rect2(
		crop_draw_rect.position + Vector2(crop_rect.position) * esc,
		Vector2(crop_rect.size) * esc
	)
	crop_canvas.draw_rect(r, Color(1.0, 0.85, 0.25, 0.18))
	crop_canvas.draw_rect(r, Color("ffd23f"), false, 2.0)


func _pos_a_pixel_crop(pos: Vector2) -> Vector2i:
	var iw = crop_img.get_width()
	var ih = crop_img.get_height()
	if crop_draw_rect.size.x <= 1.0 or crop_draw_rect.size.y <= 1.0:
		return Vector2i.ZERO
	var nx = clampf((pos.x - crop_draw_rect.position.x) / crop_draw_rect.size.x, 0.0, 1.0)
	var ny = clampf((pos.y - crop_draw_rect.position.y) / crop_draw_rect.size.y, 0.0, 1.0)
	return Vector2i(clampi(int(round(nx * iw)), 0, iw), clampi(int(round(ny * ih)), 0, ih))


func _input_crop(event: InputEvent):
	if crop_img == null:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			crop_dragging = true
			crop_start = Vector2(_pos_a_pixel_crop(event.position))
		else:
			crop_dragging = false
	elif event is InputEventMouseMotion and crop_dragging:
		var fin = Vector2(_pos_a_pixel_crop(event.position))
		var x1 = int(minf(crop_start.x, fin.x))
		var y1 = int(minf(crop_start.y, fin.y))
		var x2 = int(maxf(crop_start.x, fin.x))
		var y2 = int(maxf(crop_start.y, fin.y))
		var iw = crop_img.get_width()
		var ih = crop_img.get_height()
		x1 = clampi(x1, 0, iw - 1)
		y1 = clampi(y1, 0, ih - 1)
		var w = clampi(x2 - x1, 1, iw - x1)
		var h = clampi(y2 - y1, 1, ih - y1)
		crop_rect = Rect2i(x1, y1, w, h)
		_crop_syncing = true
		crop_x_spin.value = x1
		crop_y_spin.value = y1
		crop_w_spin.value = w
		crop_h_spin.value = h
		_crop_syncing = false
		crop_info_lbl.text = "Original: %dx%d px  |  Recorte: %dx%d px en (%d, %d)" % [iw, ih, w, h, x1, y1]
		crop_canvas.queue_redraw()


func _guardar_recorte():
	if crop_img == null or _frame_actual() == null:
		return
	var nom = crop_name_edit.text.strip_edges().replace(" ", "_")
	if nom == "":
		nom = "recorte_%d" % Time.get_unix_time_from_system()
	if not nom.to_lower().ends_with(".png"):
		nom += ".png"
	var recorte = crop_img.get_region(crop_rect)
	var res_path = "res://assets/cinematicas/" + nom
	var abs_dir = ProjectSettings.globalize_path("res://assets/cinematicas")
	DirAccess.make_dir_recursive_absolute(abs_dir)
	var err = recorte.save_png(ProjectSettings.globalize_path(res_path))
	var final_path = res_path
	if err != OK:
		var user_dir = "user://cinematicas"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(user_dir))
		final_path = user_dir + "/" + nom
		err = recorte.save_png(ProjectSettings.globalize_path(final_path))
	if err == OK:
		_frame_actual()["image"] = final_path
		img_edit.text = final_path
		_cargar_preview_imagen(final_path, img_preview)
		aviso_lbl.text = "Recorte guardado: " + final_path
		_cerrar_recorte()
	else:
		crop_info_lbl.text = "No se pudo guardar el PNG (error %d)." % err


func _cerrar_recorte():
	crop_dragging = false
	if crop_layer != null and is_instance_valid(crop_layer):
		crop_layer.queue_free()
	crop_layer = null
	crop_canvas = null
