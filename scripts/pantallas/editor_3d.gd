extends Control
## Editor 3D integrado (controlado 100% por la barra lateral izquierda).
## Clic izq: colocar/elegir/borrar según la brocha activa. Clic der: borrar.
## Botón central o Shift+arrastrar: girar cámara. Rueda: zoom. Q/E: altura Y. R: rotar bloque.

const UI = preload("res://scripts/ui/ui.gd")
const Formato = preload("res://scripts/mapas/formato.gd")

const BLOQUES_25D = {
	"#": ["pared", 1.0],
	"J": ["jaula", 1.0],
	"H": ["heno", 1.0],
	"M": ["madera", 1.0],
	"I": ["metal", 1.0],
}
const TIPO_DE_LETRA = {
	"#": "pared",
	"J": "jaula",
	"H": "heno",
	"M": "madera",
	"I": "metal",
	"X": "invisible",
}
const COLOR_MARCA = {
	"P": Color(0.25, 0.72, 1.0),
	"S": Color(0.25, 0.95, 0.45),
	"c": Color(0.68, 0.35, 1.0),
	"C": Color(1.0, 0.85, 0.25),
	"n": Color(0.95, 0.55, 0.85),
	"!": Color(1.0, 0.95, 0.65),
	"k": Color(1.0, 0.82, 0.15),
	"r": Color(1.0, 0.65, 0.4),
	"g": Color(0.9, 0.5, 0.25),
	"x": Color(0.9, 0.35, 0.25),
	"Z": Color(0.25, 1.0, 0.85),
	"O": Color(0.4, 0.85, 1.0),
	"h": Color(1.0, 0.35, 0.35),
	"v": Color(1.0, 0.35, 0.35),
	"q": Color(1.0, 0.35, 0.35),
	"U": Color(0.85, 0.65, 0.35),
	"B": Color(0.75, 0.55, 0.25),
}
const ETIQUETA_MARCA = {
	"P": "START (Kiu)",
	"S": "SALIDA",
	"c": "PC",
	"C": "CASETA",
	"n": "NPC",
	"!": "NOTA",
	"k": "LLAVE",
	"r": "HUEVO",
	"g": "GALLINA",
	"x": "CAÍDA",
	"Z": "TRIGGER",
	"O": "PORTAL",
	"h": "GUARDIA",
	"v": "GUARDIA",
	"q": "GUARDIA",
	"U": "SUBE",
	"B": "BAJA",
}

var mapa_datos: Dictionary = {}
var bloques: Array = []
var embebido: bool = true
var al_cambiar_bloques: Callable
var al_poner_pieza: Callable
var al_seleccionar: Callable

var brocha_actual: String = "#"
var capa_y: int = 0
var rotacion_deg: int = 0
var ancho: int = 16
var largo: int = 12

var vp_container: SubViewportContainer
var vp: SubViewport
var mundo: Node3D
var nodo_base: Node3D
var nodo_piezas: Node3D
var nodo_bloques: Node3D
var camara: Camera3D
var fantasma: MeshInstance3D

var objetivo: Vector3 = Vector3(8, 0, 6)
var orbita_yaw: float = 35.0
var orbita_pitch: float = 38.0
var orbita_dist: float = 18.0
var orbitando: bool = false
var ultimo_raton: Vector2 = Vector2.ZERO

var lbl_info: Label
var lbl_capa: Label
var lbl_rot: Label
var lbl_herr: Label
var materiales: Dictionary = {}
var mallas_bloques: Dictionary = {}


func preparar(mapa_actual: Dictionary, on_bloques: Callable = Callable(), on_pieza: Callable = Callable(), on_sel: Callable = Callable(), brocha_inicial: String = "#"):
	mapa_datos = mapa_actual
	al_cambiar_bloques = on_bloques
	al_poner_pieza = on_pieza
	al_seleccionar = on_sel
	brocha_actual = brocha_inicial
	ancho = maxi(4, Formato.columnas(mapa_datos))
	largo = maxi(4, Formato.renglones(mapa_datos))
	objetivo = Vector3(float(ancho) * 0.5, 0.8, float(largo) * 0.5)
	orbita_dist = maxf(14.0, maxf(float(ancho), float(largo)) * 0.95)
	bloques.clear()
	for b in mapa_datos.get("bloques_3d", []):
		if b is Dictionary:
			bloques.append({
				"x": int(b.get("x", 0)),
				"y": int(b.get("y", 0)),
				"z": int(b.get("z", 0)),
				"tipo": str(b.get("tipo", "pared")),
				"rot": int(b.get("rot", 0)),
			})
	for h in get_children():
		h.queue_free()
	materiales.clear()
	mallas_bloques.clear()
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_armar_ui()
	_armar_escena_3d()
	_reconstruir_base()
	_reconstruir_piezas()
	_reconstruir_bloques()
	_actualizar_camara()
	_actualizar_texto_herramienta()


func set_brocha(c: String):
	brocha_actual = c
	_actualizar_texto_herramienta()


func refrescar_piezas():
	if nodo_piezas != null:
		_reconstruir_piezas()


func _actualizar_texto_herramienta():
	if lbl_herr == null:
		return
	if brocha_actual == "?":
		lbl_herr.text = "Modo: Elegir / editar"
	elif brocha_actual == ".":
		lbl_herr.text = "Modo: Borrar"
	elif TIPO_DE_LETRA.has(brocha_actual):
		lbl_herr.text = "Bloque: %s" % TIPO_DE_LETRA[brocha_actual].capitalize()
	else:
		var et = ETIQUETA_MARCA.get(brocha_actual, brocha_actual)
		lbl_herr.text = "Pieza: %s" % et


func _armar_ui():
	var fondo = ColorRect.new()
	fondo.color = Color("120e1a")
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)

	var vbox = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(vbox)

	var barra = HFlowContainer.new()
	vbox.add_child(barra)
	lbl_herr = UI.etiqueta("Bloque: Pared", 13, UI.ACENTO)
	barra.add_child(lbl_herr)
	barra.add_child(UI.boton("Y -", _cambiar_capa.bind(-1), 13))
	lbl_capa = UI.etiqueta("Capa Y: 0", 13, Color("7ce8ff"))
	barra.add_child(lbl_capa)
	barra.add_child(UI.boton("Y +", _cambiar_capa.bind(1), 13))
	lbl_rot = UI.etiqueta("Rot: 0°", 13, Color("ffd23f"))
	barra.add_child(UI.boton("Rotar (R)", _rotar_pieza, 13))
	barra.add_child(lbl_rot)
	barra.add_child(UI.boton("Limpiar 3D", _limpiar_todo, 13))

	vp_container = SubViewportContainer.new()
	vp_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vp_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vp_container.stretch = true
	vp_container.mouse_filter = Control.MOUSE_FILTER_STOP
	vp_container.gui_input.connect(_en_viewport)
	vbox.add_child(vp_container)

	vp = SubViewport.new()
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.world_3d = World3D.new()
	vp_container.add_child(vp)

	lbl_info = UI.etiqueta("Clic izq: usar herramienta | Clic der: borrar | Rueda: zoom | Central / Shift+arrastrar: girar | Q/E: altura Y | R: rotar | WASD: mover", 12, Color("d8d0ec"))
	vbox.add_child(lbl_info)


func _armar_escena_3d():
	mundo = Node3D.new()
	vp.add_child(mundo)

	var env = WorldEnvironment.new()
	var e = Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("1f1b2b")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.95, 0.93, 1.0)
	e.ambient_light_energy = 1.15
	env.environment = e
	mundo.add_child(env)

	var luz = DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-52, 35, 0)
	luz.light_energy = 0.8
	mundo.add_child(luz)

	camara = Camera3D.new()
	camara.fov = 50.0
	camara.near = 0.1
	camara.far = 220.0
	mundo.add_child(camara)

	nodo_base = Node3D.new()
	mundo.add_child(nodo_base)
	nodo_piezas = Node3D.new()
	mundo.add_child(nodo_piezas)
	nodo_bloques = Node3D.new()
	mundo.add_child(nodo_bloques)

	fantasma = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = Vector3(1.02, 1.02, 1.02)
	fantasma.mesh = bm
	var fmat = StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.albedo_color = Color(0.25, 0.9, 1.0, 0.35)
	fantasma.material_override = fmat
	fantasma.visible = false
	mundo.add_child(fantasma)


func _mat(textura: String) -> StandardMaterial3D:
	if materiales.has(textura):
		return materiales[textura]
	var m = StandardMaterial3D.new()
	var ruta = "res://assets/sprites/%s.png" % textura
	if ResourceLoader.exists(ruta):
		m.albedo_texture = load(ruta)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	materiales[textura] = m
	return m


func _reconstruir_base():
	for h in nodo_base.get_children():
		h.queue_free()
	var piso_m = MeshInstance3D.new()
	var plane = BoxMesh.new()
	plane.size = Vector3(float(ancho), 0.08, float(largo))
	piso_m.mesh = plane
	piso_m.material_override = _mat(str(mapa_datos.get("piso", "piso_tierra")))
	piso_m.position = Vector3(float(ancho) * 0.5, -0.04, float(largo) * 0.5)
	nodo_base.add_child(piso_m)

	var im = ImmediateMesh.new()
	var lmat = StandardMaterial3D.new()
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lmat.vertex_color_use_as_albedo = true
	im.surface_begin(Mesh.PRIMITIVE_LINES, lmat)
	var col_g = Color(1, 1, 1, 0.22)
	for x in ancho + 1:
		im.surface_set_color(col_g)
		im.surface_add_vertex(Vector3(float(x), 0.01, 0.0))
		im.surface_add_vertex(Vector3(float(x), 0.01, float(largo)))
	for z in largo + 1:
		im.surface_set_color(col_g)
		im.surface_add_vertex(Vector3(0.0, 0.01, float(z)))
		im.surface_add_vertex(Vector3(float(ancho), 0.01, float(z)))
	im.surface_set_color(Color(1.0, 0.25, 0.25))
	im.surface_add_vertex(Vector3(0, 0.03, 0))
	im.surface_add_vertex(Vector3(float(ancho) + 1.5, 0.03, 0))
	im.surface_set_color(Color(0.3, 1.0, 0.35))
	im.surface_add_vertex(Vector3(0, 0.0, 0))
	im.surface_add_vertex(Vector3(0, 8.0, 0))
	im.surface_set_color(Color(0.3, 0.65, 1.0))
	im.surface_add_vertex(Vector3(0, 0.03, 0))
	im.surface_add_vertex(Vector3(0, 0.03, float(largo) + 1.5))
	im.surface_end()
	var rej = MeshInstance3D.new()
	rej.mesh = im
	nodo_base.add_child(rej)


func _reconstruir_piezas():
	for h in nodo_piezas.get_children():
		h.queue_free()
	var filas = mapa_datos.get("filas", [])
	for z in filas.size():
		var fila = str(filas[z])
		for x in fila.length():
			var c = fila[x]
			if c == ".":
				continue
			if BLOQUES_25D.has(c):
				var op = Formato.opciones_de(mapa_datos, x, z)
				var alt = maxi(1, int(op.get("altura", 1)))
				var ini = maxi(0, int(op.get("inicio_y", 0)))
				var m = MeshInstance3D.new()
				var bm = BoxMesh.new()
				bm.size = Vector3(1.0, float(alt), 1.0)
				m.mesh = bm
				var rm = _mat(BLOQUES_25D[c][0]).duplicate()
				rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				rm.albedo_color = Color(1, 1, 1, 0.52)
				m.material_override = rm
				m.position = Vector3(float(x) + 0.5, float(ini) + float(alt) * 0.5, float(z) + 0.5)
				nodo_piezas.add_child(m)
			else:
				var op_p = Formato.opciones_de(mapa_datos, x, z)
				var alt_p = float(op_p.get("altura_y", 0))
				_crear_marcador_pieza(c, x, z, alt_p)


func _crear_marcador_pieza(c: String, x: int, z: int, alt_y: float = 0.0):
	var col: Color = COLOR_MARCA.get(c, Color(0.9, 0.9, 0.9))
	var pad = MeshInstance3D.new()
	var pm = CylinderMesh.new()
	pm.top_radius = 0.42
	pm.bottom_radius = 0.42
	pm.height = 0.14
	pm.radial_segments = 16
	pad.mesh = pm
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	pad.material_override = mat
	pad.position = Vector3(float(x) + 0.5, alt_y + 0.08, float(z) + 0.5)
	nodo_piezas.add_child(pad)

	var lbl = Label3D.new()
	lbl.text = ETIQUETA_MARCA.get(c, c) + ("" if alt_y <= 0.01 else " [Y:%d]" % int(roundf(alt_y)))
	lbl.font_size = 42
	lbl.pixel_size = 0.0085
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.modulate = col.lightened(0.25)
	lbl.outline_modulate = Color.BLACK
	lbl.outline_size = 8
	lbl.position = Vector3(float(x) + 0.5, alt_y + 0.85, float(z) + 0.5)
	nodo_piezas.add_child(lbl)


func _clave(x: int, y: int, z: int) -> String:
	return "%d,%d,%d" % [x, y, z]


func _reconstruir_bloques():
	for h in nodo_bloques.get_children():
		h.queue_free()
	mallas_bloques.clear()
	for b in bloques:
		_crear_malla_bloque(b)


func _crear_malla_bloque(b: Dictionary):
	var x = int(b["x"])
	var y = int(b["y"])
	var z = int(b["z"])
	var k = _clave(x, y, z)
	if mallas_bloques.has(k) and is_instance_valid(mallas_bloques[k]):
		mallas_bloques[k].queue_free()
	var m = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = Vector3(1.0, 1.0, 1.0)
	m.mesh = bm
	var tipo_b = str(b.get("tipo", "pared"))
	if tipo_b == "invisible":
		var imat = StandardMaterial3D.new()
		imat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		imat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		imat.albedo_color = Color(1.0, 0.25, 0.35, 0.22)
		m.material_override = imat
		var sym = Label3D.new()
		sym.text = "⊘"
		sym.font_size = 96
		sym.pixel_size = 0.0085
		sym.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sym.no_depth_test = true
		sym.modulate = Color(1.0, 0.45, 0.5)
		sym.outline_modulate = Color.BLACK
		sym.outline_size = 8
		m.add_child(sym)
	else:
		m.material_override = _mat(tipo_b)
	m.position = Vector3(float(x) + 0.5, float(y) + 0.5, float(z) + 0.5)
	m.rotation_degrees.y = float(int(b.get("rot", 0)))
	nodo_bloques.add_child(m)
	mallas_bloques[k] = m


func _cambiar_capa(delta: int):
	capa_y = clampi(capa_y + delta, 0, 12)
	lbl_capa.text = "Capa Y: %d" % capa_y


func _rotar_pieza():
	rotacion_deg = (rotacion_deg + 90) % 360
	lbl_rot.text = "Rot: %d°" % rotacion_deg


func _limpiar_todo():
	bloques.clear()
	_reconstruir_bloques()
	lbl_info.text = "Bloques 3D limpiados."
	_notificar_bloques()


func _actualizar_camara():
	var ry = deg_to_rad(orbita_yaw)
	var rp = deg_to_rad(orbita_pitch)
	var off = Vector3(sin(ry) * cos(rp), sin(rp), cos(ry) * cos(rp)) * orbita_dist
	camara.position = objetivo + off
	camara.look_at(objetivo, Vector3.UP)


func _process(delta: float):
	if not visible:
		return
	var pan = Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		pan.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		pan.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		pan.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		pan.y += 1.0
	if pan != Vector2.ZERO:
		var dir = Vector3(pan.x, 0.0, pan.y).rotated(Vector3.UP, deg_to_rad(orbita_yaw)).normalized()
		objetivo += dir * 10.0 * delta
		_actualizar_camara()


func _unhandled_key_input(ev: InputEvent):
	if not visible or not (ev is InputEventKey) or not ev.pressed or ev.echo:
		return
	if ev.keycode == KEY_Q:
		_cambiar_capa(-1)
	elif ev.keycode == KEY_E:
		_cambiar_capa(1)
	elif ev.keycode == KEY_R:
		_rotar_pieza()


func _raycast(pos_raton: Vector2) -> Dictionary:
	var orig = camara.project_ray_origin(pos_raton)
	var dir = camara.project_ray_normal(pos_raton)
	var mejor_t = 1e9
	var mejor_idx = -1
	var mejor_normal = Vector3.UP
	for i in bloques.size():
		var b = bloques[i]
		var mn = Vector3(float(b["x"]), float(b["y"]), float(b["z"]))
		var mx = mn + Vector3.ONE
		var hit = _ray_aabb(orig, dir, mn, mx)
		if hit["hit"] and hit["t"] < mejor_t:
			mejor_t = hit["t"]
			mejor_idx = i
			mejor_normal = hit["normal"]
	if mejor_idx >= 0:
		var b = bloques[mejor_idx]
		return {
			"es_bloque": true,
			"idx": mejor_idx,
			"celda": Vector3i(int(b["x"]), int(b["y"]), int(b["z"])),
			"vecino": Vector3i(int(b["x"]) + roundi(mejor_normal.x), int(b["y"]) + roundi(mejor_normal.y), int(b["z"]) + roundi(mejor_normal.z)),
		}
	if absf(dir.y) > 0.001:
		var t_p = (float(capa_y) - orig.y) / dir.y
		if t_p > 0.0:
			var p = orig + dir * t_p
			var cx = int(floorf(p.x))
			var cz = int(floorf(p.z))
			if cx >= 0 and cx < ancho and cz >= 0 and cz < largo:
				return {
					"es_bloque": false,
					"idx": -1,
					"celda": Vector3i(cx, capa_y, cz),
					"vecino": Vector3i(cx, capa_y, cz),
				}
	return {}


func _ray_aabb(orig: Vector3, dir: Vector3, mn: Vector3, mx: Vector3) -> Dictionary:
	var tmin = -1e9
	var tmax = 1e9
	var normal = Vector3.ZERO
	for axis in 3:
		var o = orig[axis]
		var d = dir[axis]
		if absf(d) < 1e-6:
			if o < mn[axis] or o > mx[axis]:
				return {"hit": false}
		else:
			var t1 = (mn[axis] - o) / d
			var t2 = (mx[axis] - o) / d
			var n = Vector3.ZERO
			n[axis] = -1.0
			if t1 > t2:
				var tmp = t1
				t1 = t2
				t2 = tmp
				n[axis] = 1.0
			if t1 > tmin:
				tmin = t1
				normal = n
			tmax = minf(tmax, t2)
			if tmin > tmax:
				return {"hit": false}
	if tmin < 0.0:
		return {"hit": false}
	return {"hit": true, "t": tmin, "normal": normal}


func _en_viewport(ev: InputEvent):
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed:
			orbita_dist = maxf(5.0, orbita_dist - 1.5)
			_actualizar_camara()
			return
		if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed:
			orbita_dist = minf(60.0, orbita_dist + 1.5)
			_actualizar_camara()
			return
		if ev.button_index == MOUSE_BUTTON_MIDDLE or (ev.button_index == MOUSE_BUTTON_LEFT and ev.shift_pressed):
			orbitando = ev.pressed
			ultimo_raton = ev.position
			return
		if ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			var info = _raycast(ev.position)
			if info.is_empty():
				return
			var v: Vector3i = info["vecino"]
			var c3: Vector3i = info["celda"]
			if brocha_actual == "?":
				if al_seleccionar.is_valid():
					al_seleccionar.call(Vector2i(c3.x, c3.z))
				lbl_info.text = "Seleccionado (%d, %d)" % [c3.x, c3.z]
			elif brocha_actual == ".":
				_borrar_en(info)
			elif TIPO_DE_LETRA.has(brocha_actual):
				if v.x >= 0 and v.x < ancho and v.y >= 0 and v.y <= 15 and v.z >= 0 and v.z < largo:
					_poner_bloque(v.x, v.y, v.z, TIPO_DE_LETRA[brocha_actual])
			else:
				var tgt_p: Vector3i = v if info["es_bloque"] else c3
				if al_poner_pieza.is_valid():
					al_poner_pieza.call(Vector2i(tgt_p.x, tgt_p.z), brocha_actual, tgt_p.y)
				_reconstruir_piezas()
				lbl_info.text = "Colocado %s en (%d, %d, Y:%d)" % [ETIQUETA_MARCA.get(brocha_actual, brocha_actual), tgt_p.x, tgt_p.z, tgt_p.y]
		elif ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
			var info_r = _raycast(ev.position)
			if not info_r.is_empty():
				_borrar_en(info_r)
	elif ev is InputEventMouseMotion:
		if orbitando:
			var delta_m = ev.position - ultimo_raton
			ultimo_raton = ev.position
			orbita_yaw -= delta_m.x * 0.45
			orbita_pitch = clampf(orbita_pitch + delta_m.y * 0.35, 10.0, 82.0)
			_actualizar_camara()
			return
		var hover = _raycast(ev.position)
		if hover.is_empty():
			fantasma.visible = false
		else:
			var target: Vector3i = hover["vecino"] if TIPO_DE_LETRA.has(brocha_actual) else hover["celda"]
			if target.x >= 0 and target.x < ancho and target.y >= 0 and target.y <= 15 and target.z >= 0 and target.z < largo:
				fantasma.visible = true
				fantasma.position = Vector3(float(target.x) + 0.5, float(target.y) + 0.5, float(target.z) + 0.5)
				fantasma.rotation_degrees.y = float(rotacion_deg)
			else:
				fantasma.visible = false


func _borrar_en(info: Dictionary):
	if info["es_bloque"]:
		var idx = int(info["idx"])
		if idx >= 0 and idx < bloques.size():
			var b = bloques[idx]
			var k = _clave(int(b["x"]), int(b["y"]), int(b["z"]))
			if mallas_bloques.has(k) and is_instance_valid(mallas_bloques[k]):
				mallas_bloques[k].queue_free()
			mallas_bloques.erase(k)
			bloques.remove_at(idx)
			lbl_info.text = "Bloque borrado (%d total)" % bloques.size()
			_notificar_bloques()
			return
	var c3: Vector3i = info["celda"]
	if al_poner_pieza.is_valid():
		al_poner_pieza.call(Vector2i(c3.x, c3.z), ".", 0)
	_reconstruir_piezas()
	lbl_info.text = "Casilla (%d, %d) limpiada" % [c3.x, c3.z]


func _poner_bloque(x: int, y: int, z: int, tipo: String):
	for i in bloques.size():
		var b = bloques[i]
		if int(b["x"]) == x and int(b["y"]) == y and int(b["z"]) == z:
			b["tipo"] = tipo
			b["rot"] = rotacion_deg
			_crear_malla_bloque(b)
			lbl_info.text = "Bloque actualizado (%d, %d, %d · %d°)" % [x, y, z, rotacion_deg]
			_notificar_bloques()
			return
	var nuevo_b = {"x": x, "y": y, "z": z, "tipo": tipo, "rot": rotacion_deg}
	bloques.append(nuevo_b)
	_crear_malla_bloque(nuevo_b)
	lbl_info.text = "Bloque puesto (%d, %d, %d · %d°) — %d total" % [x, y, z, rotacion_deg, bloques.size()]
	_notificar_bloques()


func _notificar_bloques():
	if embebido and al_cambiar_bloques.is_valid():
		al_cambiar_bloques.call(bloques.duplicate(true))
