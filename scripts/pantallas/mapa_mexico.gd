extends Node3D
## Overworld 3D estilo Celeste para Kiu Kiu's Escape: "La Ruta a Sonora".
## Silueta 3D low-poly de México + Isla Cozumel, Path3D con barco y troca,
## cámara con inercia/roll, banderines superiores y postal lateral deslizante.

const Formato = preload("res://scripts/mapas/formato.gd")
const ChapterData = preload("res://scripts/datos/ChapterData.gd")
const ChapterScript = preload("res://scripts/datos/ChapterScript.gd")
const UI = preload("res://scripts/ui/ui.gd")
const Guia = preload("res://scripts/ui/guia.gd")

const BASE_W = 640.0
const BASE_H = 360.0
const ESCALA_MAPA = 0.045

## Coordenadas base 2D (640x360) -> se proyectan al plano XZ del mundo 3D.
const MEXICO_POLY_2D = [
	Vector2(56, 36), Vector2(88, 38), Vector2(104, 48), Vector2(138, 52),
	Vector2(174, 52), Vector2(210, 62), Vector2(232, 74), Vector2(252, 88),
	Vector2(276, 86), Vector2(298, 102), Vector2(316, 126), Vector2(332, 152),
	Vector2(342, 172), Vector2(354, 194), Vector2(372, 214), Vector2(392, 232),
	Vector2(416, 240), Vector2(438, 232), Vector2(450, 212), Vector2(458, 196),
	Vector2(484, 194), Vector2(506, 202), Vector2(500, 224), Vector2(490, 246),
	Vector2(474, 252), Vector2(468, 270), Vector2(448, 272), Vector2(432, 278),
	Vector2(414, 274), Vector2(400, 290), Vector2(380, 286), Vector2(362, 272),
	Vector2(334, 274), Vector2(302, 266), Vector2(272, 252), Vector2(242, 234),
	Vector2(220, 218), Vector2(206, 196), Vector2(194, 172), Vector2(178, 148),
	Vector2(158, 124), Vector2(136, 98), Vector2(118, 82), Vector2(104, 68),
	Vector2(92, 58), Vector2(78, 56), Vector2(70, 74), Vector2(82, 100),
	Vector2(96, 126), Vector2(104, 148), Vector2(94, 152), Vector2(82, 128),
	Vector2(68, 98), Vector2(58, 72), Vector2(50, 46),
]

const CAPITULOS_DEF = [
	{"id": "cozumel", "cap": "00", "nombre": "Isla Cozumel", "sub": "Aguas claras · Inicio del viaje",
		"nota": "Toma el ferry desde el muelle para cruzar hacia tierra firme.", "xy": Vector2(522, 226),
		"color": Color("38bdf8"), "transporte": ChapterData.TipoTransporte.BARCO, "duracion": 1.25,
		"lugar": "quintana_roo.cozumel.muelle", "gallinas": 2, "lado_b": false},
	{"id": "quintana_roo", "cap": "01", "nombre": "Quintana Roo", "sub": "Selva baja y costa caribeña",
		"nota": "Saliendo del puerto, la troca arranca rumbo al poniente.", "xy": Vector2(490, 232),
		"color": Color("22d3ee"), "transporte": ChapterData.TipoTransporte.TROCA, "duracion": 1.05,
		"lugar": "quintana_roo.ciudad.zona", "gallinas": 3, "lado_b": true},
	{"id": "campeche", "cap": "02", "nombre": "Campeche", "sub": "Murallas y selva húmeda",
		"nota": "Cruces tranquilos antes de entrar a la zona de ríos.", "xy": Vector2(456, 224),
		"color": Color("4ade80"), "transporte": ChapterData.TipoTransporte.TROCA, "duracion": 1.0,
		"lugar": "campeche.ciudad.zona", "gallinas": 3, "lado_b": false},
	{"id": "tabasco", "cap": "03", "nombre": "Tabasco", "sub": "Ríos y puentes vigilados",
		"nota": "Alta humedad, lanchas y retenes en el camino.", "xy": Vector2(422, 248),
		"color": Color("22c55e"), "transporte": ChapterData.TipoTransporte.TROCA, "duracion": 1.15,
		"lugar": "tabasco.ciudad.zona", "gallinas": 3, "lado_b": false},
	{"id": "veracruz", "cap": "04", "nombre": "Veracruz", "sub": "El corredor del Golfo",
		"nota": "Tramo largo junto al mar y vías del tren.", "xy": Vector2(368, 230),
		"color": Color("2dd4bf"), "transporte": ChapterData.TipoTransporte.TROCA, "duracion": 0.95,
		"lugar": "veracruz.ciudad.zona", "gallinas": 4, "lado_b": false},
	{"id": "puebla", "cap": "05", "nombre": "Puebla", "sub": "Paso entre volcanes",
		"nota": "Subida fría hacia el centro del país.", "xy": Vector2(334, 234),
		"color": Color("fb923c"), "transporte": ChapterData.TipoTransporte.TROCA, "duracion": 0.9,
		"lugar": "puebla.ciudad.zona", "gallinas": 3, "lado_b": false},
	{"id": "cdmx", "cap": "06", "nombre": "CDMX", "sub": "El Valle · Transbordo central",
		"nota": "Calles llenas, túneles y cambios de ruta.", "xy": Vector2(304, 222),
		"color": Color("f472b6"), "transporte": ChapterData.TipoTransporte.TROCA, "duracion": 1.15,
		"lugar": "cdmx.ciudad.zona", "gallinas": 4, "lado_b": true},
	{"id": "jalisco", "cap": "07", "nombre": "Jalisco", "sub": "Occidente · Tierra de agave",
		"nota": "Cruces rápidos rumbo a la costa del Pacífico.", "xy": Vector2(236, 198),
		"color": Color("facc15"), "transporte": ChapterData.TipoTransporte.TROCA, "duracion": 0.95,
		"lugar": "jalisco.ciudad.zona", "gallinas": 3, "lado_b": false},
	{"id": "nayarit", "cap": "08", "nombre": "Nayarit", "sub": "Sierra y costa verde",
		"nota": "Curvas de montaña y miradores hacia el mar.", "xy": Vector2(204, 174),
		"color": Color("a3e635"), "transporte": ChapterData.TipoTransporte.TROCA, "duracion": 1.1,
		"lugar": "nayarit.ciudad.zona", "gallinas": 3, "lado_b": false},
	{"id": "sinaloa", "cap": "09", "nombre": "Sinaloa", "sub": "La recta final del Pacífico",
		"nota": "Último gran tramo antes de la frontera norte.", "xy": Vector2(162, 128),
		"color": Color("ff5c7c"), "transporte": ChapterData.TipoTransporte.TROCA, "duracion": 1.15,
		"lugar": "sinaloa.ciudad.zona", "gallinas": 4, "lado_b": true},
	{"id": "sonora", "cap": "10", "nombre": "Sonora", "sub": "Desierto · La meta final",
		"nota": "Sol alto, arena dorada y el final del viaje.", "xy": Vector2(114, 72),
		"color": Color("fbbf24"), "transporte": ChapterData.TipoTransporte.NINGUNO, "duracion": 1.0,
		"lugar": "sonora.ciudad.zona", "gallinas": 5, "lado_b": false},
]

var capitulos: Array[ChapterData] = []
var rutas: Array[Path3D] = []
var nodos_3d: Array[MeshInstance3D] = []
var mapas_por_estado: Dictionary = {}

var cam_pivot: Node3D
var cam: Camera3D
var oceano_mat: StandardMaterial3D
var pin_kiu: Node3D
var barco: Node3D
var troca: Node3D
var vehiculos_root: Node3D

var ui_layer: CanvasLayer
var cinta_superior: HBoxContainer
var banderines: Array[Control] = []
var tarjeta: PanelContainer
var encabezado_tarjeta: ColorRect
var polaroid_lbl: Label
var lbl_cap: Label
var lbl_nombre: Label
var lbl_sub: Label
var lbl_nota: Label
var lbl_stats: Label
var lbl_estado_mapa: Label
var btn_jugar: Button
var transicion: ColorRect

var indice: int = 0
var viajando: bool = false
var entrando_nivel: bool = false
var tiempo: float = 0.0
var cam_roll_actual: float = 0.0
var cam_roll_meta: float = 0.0
var pos_tarjeta_abierta: float = 0.0
var pos_tarjeta_oculta: float = 0.0
var tween_tarjeta: Tween
var tween_viaje: Tween


func _ready() -> void:
	Sonido.tocar("menu")
	_indexar_mapas_editor()
	_construir_datos()
	_construir_ambiente()
	_construir_mundo()
	_construir_rutas()
	_construir_vehiculos()
	_construir_pin_kiu()
	_construir_camara()
	_construir_ui()

	var inicial := capitulos[indice]
	pin_kiu.global_position = inicial.posicion_3d + Vector3(0.0, 0.85, 0.0)
	cam_pivot.global_position = inicial.posicion_3d + inicial.offset_camara
	cam.look_at(inicial.posicion_3d, Vector3.UP)
	_actualizar_banderines()
	_mostrar_tarjeta(inicial)


func _a_3d(xy: Vector2, altura: float = 0.35) -> Vector3:
	return Vector3((xy.x - BASE_W * 0.5) * ESCALA_MAPA, altura, (xy.y - BASE_H * 0.5) * ESCALA_MAPA)


func _indexar_mapas_editor() -> void:
	mapas_por_estado.clear()
	for entrada in Formato.listar():
		var m: Dictionary = entrada["mapa"]
		var lug := str(m.get("lugar", "")).strip_edges().to_lower()
		if lug == "":
			continue
		var est := lug.split(".")[0]
		if not mapas_por_estado.has(est):
			mapas_por_estado[est] = []
		mapas_por_estado[est].append(entrada)


func _construir_datos() -> void:
	capitulos.clear()
	for d in CAPITULOS_DEF:
		var copia: Dictionary = d.duplicate()
		var h := 0.22 if d["id"] == "cozumel" else 0.42
		copia["pos"] = _a_3d(d["xy"], h)
		copia["offset"] = Vector3(2.4, 5.8, 6.8)
		var ch := ChapterData.crear(copia)
		var sc := ChapterScript.cargar(ch.id)
		if not sc.is_empty():
			var sd: Dictionary = sc.get("datos", {})
			if str(sd.get("title", "")) != "":
				ch.nombre = str(sd["title"])
			if str(sd.get("subtitle", "")) != "":
				ch.subtitulo = str(sd["subtitle"])
			if int(sd.get("gallinas", -1)) >= 0:
				ch.gallinas_totales = int(sd["gallinas"])
			if bool(sd.get("tiene_lado_b", false)):
				ch.tiene_lado_b = bool(sd["lado_b"])
			var tr := str(sd.get("transport", ""))
			match tr:
				"barco": ch.transporte_hacia_siguiente = ChapterData.TipoTransporte.BARCO
				"troca": ch.transporte_hacia_siguiente = ChapterData.TipoTransporte.TROCA
				"avion": ch.transporte_hacia_siguiente = ChapterData.TipoTransporte.AVION
				"tren": ch.transporte_hacia_siguiente = ChapterData.TipoTransporte.TREN
				"ninguno": ch.transporte_hacia_siguiente = ChapterData.TipoTransporte.NINGUNO
			var lm := str(sd.get("load_map", ""))
			if lm != "":
				var enc := ChapterScript.buscar_mapa(lm)
				if not enc.is_empty():
					mapas_por_estado[ch.id] = [enc]
		capitulos.append(ch)


# ------------------------------------------------------------ atmósfera y luces
func _construir_ambiente() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var smat := ProceduralSkyMaterial.new()
	smat.sky_top_color = Color("0c122e")
	smat.sky_horizon_color = Color("432e59")
	smat.ground_horizon_color = Color("2b2342")
	smat.ground_bottom_color = Color("0b1021")
	smat.sun_angle_max = 18.0
	sky.sky_material = smat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65
	env.fog_enabled = true
	env.fog_light_color = Color("2b2648")
	env.fog_density = 0.016
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.15
	we.environment = env
	add_child(we)

	# Luz clave cálida (durazno/dorado)
	var sol := DirectionalLight3D.new()
	sol.light_color = Color("ffd7a8")
	sol.light_energy = 1.25
	sol.rotation_degrees = Vector3(-48, -32, 0)
	sol.shadow_enabled = true
	add_child(sol)

	# Luz de contra fría (lavanda/azul) sin sombras
	var relleno := DirectionalLight3D.new()
	relleno.light_color = Color("7b9aff")
	relleno.light_energy = 0.55
	relleno.rotation_degrees = Vector3(-28, 145, 0)
	add_child(relleno)


# ------------------------------------------------------------ mundo 3D low-poly
func _construir_mundo() -> void:
	# Océano estilizado
	var oceano := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(72, 48)
	pm.subdivide_width = 16
	pm.subdivide_depth = 16
	oceano.mesh = pm
	oceano_mat = StandardMaterial3D.new()
	oceano_mat.albedo_color = Color("113254")
	oceano_mat.roughness = 0.35
	oceano_mat.metallic = 0.15
	oceano_mat.emission_enabled = true
	oceano_mat.emission = Color("0c2b47")
	oceano_mat.emission_energy_multiplier = 0.35
	oceano.material_override = oceano_mat
	add_child(oceano)

	# Silueta 3D extruida de México
	var mexico := _crear_isla_extruida(MEXICO_POLY_2D, 0.42, Color("2e5968"), Color("1e3a4c"))
	add_child(mexico)

	# Isla Cozumel (independiente para que el barco cruce agua real)
	var coz_c: Vector2 = CAPITULOS_DEF[0]["xy"]
	var coz_poly := [
		coz_c + Vector2(-9, -6), coz_c + Vector2(6, -10),
		coz_c + Vector2(12, 0), coz_c + Vector2(4, 10),
		coz_c + Vector2(-8, 6),
	]
	add_child(_crear_isla_extruida(coz_poly, 0.22, Color("3ba8a6"), Color("1e6070")))

	# Partículas ambientales sutiles (estrellas/brisa)
	var amb := CPUParticles3D.new()
	amb.amount = 42
	amb.lifetime = 5.0
	amb.preprocess = 2.0
	amb.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	amb.emission_box_extents = Vector3(14, 2.5, 9)
	amb.position = Vector3(0, 2.6, 0)
	amb.gravity = Vector3(0.06, -0.05, 0.02)
	amb.initial_velocity_min = 0.1
	amb.initial_velocity_max = 0.35
	var p_mesh := BoxMesh.new()
	p_mesh.size = Vector3(0.08, 0.08, 0.08)
	var p_mat := StandardMaterial3D.new()
	p_mat.albedo_color = Color("f1f5ff")
	p_mat.emission_enabled = true
	p_mat.emission = Color("b6d8ff")
	p_mat.emission_energy_multiplier = 1.4
	p_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	p_mesh.material = p_mat
	amb.mesh = p_mesh
	add_child(amb)

	# Nodos visuales y landmarks low-poly por estado
	for i in capitulos.size():
		var cap := capitulos[i]
		var nodo := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.22
		cm.bottom_radius = 0.28
		cm.height = 0.14
		nodo.mesh = cm
		var nmat := StandardMaterial3D.new()
		nmat.albedo_color = cap.color_acento
		nmat.emission_enabled = true
		nmat.emission = cap.color_acento
		nmat.emission_energy_multiplier = 0.55
		nodo.material_override = nmat
		nodo.position = cap.posicion_3d
		add_child(nodo)
		nodos_3d.append(nodo)
		_agregar_landmark(cap)


func _crear_isla_extruida(puntos_2d: Array, altura: float, col_top: Color, col_lado: Color) -> MeshInstance3D:
	var poly := PackedVector2Array(puntos_2d)
	var tris := Geometry2D.triangulate_polygon(poly)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Cara superior
	st.set_color(col_top)
	for i in range(0, tris.size(), 3):
		var a := _a_3d(poly[tris[i]], altura)
		var b := _a_3d(poly[tris[i + 1]], altura)
		var c := _a_3d(poly[tris[i + 2]], altura)
		st.set_normal(Vector3.UP)
		st.add_vertex(a)
		st.add_vertex(b)
		st.add_vertex(c)

	# Paredes laterales (acantilado low-poly)
	st.set_color(col_lado)
	for i in poly.size():
		var j := (i + 1) % poly.size()
		var a0 := _a_3d(poly[i], 0.0)
		var b0 := _a_3d(poly[j], 0.0)
		var a1 := _a_3d(poly[i], altura)
		var b1 := _a_3d(poly[j], altura)
		var n := (b1 - a1).cross(a0 - a1).normalized()
		st.set_normal(n)
		st.add_vertex(a1)
		st.add_vertex(b1)
		st.add_vertex(b0)
		st.add_vertex(a1)
		st.add_vertex(b0)
		st.add_vertex(a0)

	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.85
	mi.material_override = mat
	return mi


func _agregar_landmark(cap: ChapterData) -> void:
	var p := cap.posicion_3d + Vector3(-0.35, 0.0, -0.35)
	var m := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.roughness = 0.8
	match cap.id:
		"quintana_roo", "campeche":
			var pyr := CylinderMesh.new()
			pyr.top_radius = 0.06
			pyr.bottom_radius = 0.34
			pyr.height = 0.42
			pyr.radial_segments = 4
			m.mesh = pyr
			mat.albedo_color = Color("d8c39e")
			p += Vector3(0, 0.2, 0)
		"puebla":
			var volc := CylinderMesh.new()
			volc.top_radius = 0.08
			volc.bottom_radius = 0.52
			volc.height = 0.72
			volc.radial_segments = 7
			m.mesh = volc
			mat.albedo_color = Color("94a3b8")
			p += Vector3(0, 0.34, 0)
		"cdmx", "jalisco":
			var torre := BoxMesh.new()
			torre.size = Vector3(0.24, 0.62, 0.24)
			m.mesh = torre
			mat.albedo_color = Color("cbd5e1")
			p += Vector3(0, 0.3, 0)
		"nayarit", "sinaloa":
			var cerro := CylinderMesh.new()
			cerro.top_radius = 0.02
			cerro.bottom_radius = 0.42
			cerro.height = 0.58
			cerro.radial_segments = 5
			m.mesh = cerro
			mat.albedo_color = Color("5f8f6b")
			p += Vector3(0, 0.28, 0)
		"sonora":
			var mesa := BoxMesh.new()
			mesa.size = Vector3(0.55, 0.36, 0.35)
			m.mesh = mesa
			mat.albedo_color = Color("d97706")
			p += Vector3(0, 0.18, 0)
		_:
			var faro := CylinderMesh.new()
			faro.top_radius = 0.06
			faro.bottom_radius = 0.11
			faro.height = 0.45
			m.mesh = faro
			mat.albedo_color = Color("f8fafc")
			p += Vector3(0, 0.22, 0)
	m.material_override = mat
	m.position = p
	add_child(m)


# ------------------------------------------------------------ rutas Path3D
func _construir_rutas() -> void:
	rutas.clear()
	for i in range(capitulos.size() - 1):
		var a := capitulos[i]
		var b := capitulos[i + 1]
		var p3d := Path3D.new()
		var curve := Curve3D.new()
		var medio := (a.posicion_3d + b.posicion_3d) * 0.5
		# Arco suave en el agua para el ferry; curva ligera en carretera para la troca.
		var offset_arco := Vector3(0.0, 0.12, -0.35) if a.transporte_hacia_siguiente == ChapterData.TipoTransporte.BARCO else Vector3(0.0, 0.06, -0.18)
		curve.add_point(a.posicion_3d + Vector3(0, 0.06, 0))
		curve.add_point(medio + offset_arco)
		curve.add_point(b.posicion_3d + Vector3(0, 0.06, 0))
		p3d.curve = curve

		var seg := PathFollow3D.new()
		seg.rotation_mode = PathFollow3D.ROTATION_Y
		seg.loop = false
		p3d.add_child(seg)
		add_child(p3d)
		rutas.append(p3d)

		# Marcadores punteados a lo largo de la ruta
		var es_agua := a.transporte_hacia_siguiente == ChapterData.TipoTransporte.BARCO
		var col_p := Color("7dd3fc") if es_agua else Color("facc15")
		for s in range(1, 6):
			var pt := curve.sample_baked(curve.get_baked_length() * (float(s) / 6.0))
			var dot := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.11, 0.04, 0.11)
			dot.mesh = bm
			var dmat := StandardMaterial3D.new()
			dmat.albedo_color = col_p
			dmat.emission_enabled = true
			dmat.emission = col_p
			dmat.emission_energy_multiplier = 0.7
			dot.material_override = dmat
			dot.position = pt + Vector3(0, 0.04, 0)
			add_child(dot)


# ------------------------------------------------------------ vehículos 3D
func _construir_vehiculos() -> void:
	vehiculos_root = Node3D.new()
	add_child(vehiculos_root)

	# Barco / Ferry (Cozumel -> Quintana Roo)
	barco = Node3D.new()
	var casco := _caja_3d(Vector3(0.38, 0.14, 0.72), Color("f8fafc"), Vector3(0, 0.08, 0))
	var franja := _caja_3d(Vector3(0.4, 0.06, 0.74), Color("0284c7"), Vector3(0, 0.04, 0))
	var cabina := _caja_3d(Vector3(0.24, 0.18, 0.3), Color("e2e8f0"), Vector3(0, 0.22, -0.05))
	var chimenea := _caja_3d(Vector3(0.08, 0.14, 0.08), Color("f97316"), Vector3(0, 0.34, 0.08))
	for p in [casco, franja, cabina, chimenea]:
		barco.add_child(p)
	var estela := _crear_particulas_vehiculo(Color("e0f2fe"), Vector3(0, 0.03, 0.42))
	barco.add_child(estela)
	barco.visible = false
	vehiculos_root.add_child(barco)

	# Troca / Camioneta (Quintana Roo -> Campeche -> ...)
	troca = Node3D.new()
	var chasis := _caja_3d(Vector3(0.3, 0.14, 0.56), Color("ef4444"), Vector3(0, 0.12, 0))
	var cab_t := _caja_3d(Vector3(0.28, 0.14, 0.26), Color("dc2626"), Vector3(0, 0.24, -0.08))
	var cristal := _caja_3d(Vector3(0.24, 0.08, 0.06), Color("bae6fd"), Vector3(0, 0.24, -0.21))
	for p in [chasis, cab_t, cristal]:
		troca.add_child(p)
	for wx in [-0.15, 0.15]:
		for wz in [-0.18, 0.18]:
			troca.add_child(_caja_3d(Vector3(0.08, 0.1, 0.1), Color("1e293b"), Vector3(wx, 0.05, wz)))
	var polvo := _crear_particulas_vehiculo(Color("fde68a"), Vector3(0, 0.05, 0.34))
	troca.add_child(polvo)
	troca.visible = false
	vehiculos_root.add_child(troca)


func _caja_3d(tam: Vector3, col: Color, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.7
	mi.material_override = mat
	mi.position = pos
	return mi


func _crear_particulas_vehiculo(col: Color, pos: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = pos
	p.emitting = false
	p.amount = 18
	p.lifetime = 0.65
	p.gravity = Vector3(0, 0.18, 0)
	p.initial_velocity_min = 0.15
	p.initial_velocity_max = 0.4
	var bm := BoxMesh.new()
	bm.size = Vector3(0.09, 0.09, 0.09)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.material = mat
	p.mesh = bm
	return p


# ------------------------------------------------------------ pin Kiu + cámara
func _construir_pin_kiu() -> void:
	pin_kiu = Node3D.new()
	var sp := Sprite3D.new()
	var ruta := "res://assets/sprites/kiu%d_0.png" % Game.skin
	if ResourceLoader.exists(ruta):
		sp.texture = load(ruta)
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.pixel_size = 0.032
	sp.position = Vector3(0, 0.35, 0)
	pin_kiu.add_child(sp)
	add_child(pin_kiu)


func _construir_camara() -> void:
	cam_pivot = Node3D.new()
	add_child(cam_pivot)
	cam = Camera3D.new()
	cam.fov = 42.0
	cam.current = true
	cam_pivot.add_child(cam)


# ------------------------------------------------------------ UI estilo Celeste
func _construir_ui() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	var raiz := Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(raiz)

	# Título discreto arriba izquierda
	var header := VBoxContainer.new()
	header.position = Vector2(14, 10)
	header.add_theme_constant_override("separation", 0)
	raiz.add_child(header)
	header.add_child(UI.etiqueta("LA RUTA A SONORA", 13, UI.ACENTO))
	header.add_child(UI.etiqueta("COZUMEL → SONORA", 8, Color("cbd5e1")))

	# Cinta superior de banderines
	var scroll_cinta := CenterContainer.new()
	scroll_cinta.set_anchors_preset(Control.PRESET_TOP_WIDE)
	scroll_cinta.offset_top = 8
	scroll_cinta.offset_bottom = 64
	scroll_cinta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(scroll_cinta)

	cinta_superior = HBoxContainer.new()
	cinta_superior.add_theme_constant_override("separation", 4)
	scroll_cinta.add_child(cinta_superior)
	_construir_cinta_superior()

	# Tarjeta postal estilo Celeste (derecha)
	tarjeta = PanelContainer.new()
	var est_tarjeta := StyleBoxFlat.new()
	est_tarjeta.bg_color = Color("f6efe2")
	est_tarjeta.border_color = Color("1f2433")
	est_tarjeta.set_border_width_all(2)
	est_tarjeta.set_corner_radius_all(6)
	est_tarjeta.shadow_color = Color(0, 0, 0, 0.35)
	est_tarjeta.shadow_size = 8
	est_tarjeta.shadow_offset = Vector2(0, 4)
	tarjeta.add_theme_stylebox_override("panel", est_tarjeta)
	tarjeta.size = Vector2(216, 250)
	pos_tarjeta_abierta = BASE_W - 230.0
	pos_tarjeta_oculta = BASE_W + 40.0
	tarjeta.position = Vector2(pos_tarjeta_abierta, 66)
	raiz.add_child(tarjeta)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	tarjeta.add_child(col)

	encabezado_tarjeta = ColorRect.new()
	encabezado_tarjeta.custom_minimum_size = Vector2(0, 8)
	col.add_child(encabezado_tarjeta)

	lbl_cap = UI.etiqueta("", 8, Color("64748b"))
	col.add_child(lbl_cap)

	lbl_nombre = UI.etiqueta("", 16, Color("1f2433"))
	col.add_child(lbl_nombre)

	lbl_sub = UI.etiqueta("", 9, Color("0284c7"))
	col.add_child(lbl_sub)

	# Polaroid inclinada (-3°)
	var polaroid := PanelContainer.new()
	var est_pol := StyleBoxFlat.new()
	est_pol.bg_color = Color("ffffff")
	est_pol.border_color = Color("cbd5e1")
	est_pol.set_border_width_all(1)
	est_pol.set_corner_radius_all(3)
	est_pol.shadow_color = Color(0, 0, 0, 0.2)
	est_pol.shadow_size = 4
	polaroid.add_theme_stylebox_override("panel", est_pol)
	polaroid.custom_minimum_size = Vector2(0, 46)
	polaroid.pivot_offset = Vector2(96, 23)
	polaroid.rotation_degrees = -2.5
	polaroid_lbl = UI.etiqueta("VISTA PREVIA · NIVEL", 8, Color("475569"))
	polaroid_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	polaroid_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	polaroid.add_child(polaroid_lbl)
	col.add_child(polaroid)

	lbl_nota = UI.parrafo("", 8)
	lbl_nota.add_theme_color_override("font_color", Color("334155"))
	col.add_child(lbl_nota)

	lbl_stats = UI.etiqueta("", 8, Color("475569"))
	col.add_child(lbl_stats)

	lbl_estado_mapa = UI.parrafo("", 8)
	lbl_estado_mapa.add_theme_color_override("font_color", Color("64748b"))
	col.add_child(lbl_estado_mapa)

	var fila_nav := HBoxContainer.new()
	fila_nav.add_theme_constant_override("separation", 4)
	col.add_child(fila_nav)
	var b_prev := UI.boton("←", _ir_a_rel.bind(1), 10)
	b_prev.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila_nav.add_child(b_prev)
	var b_next := UI.boton("→", _ir_a_rel.bind(-1), 10)
	b_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila_nav.add_child(b_next)

	btn_jugar = UI.boton("JUGAR", _intentar_jugar, 11)
	col.add_child(btn_jugar)

	var b_volver := UI.boton("Volver al menú", _volver, 9)
	col.add_child(b_volver)

	# Guía tipo consola abajo derecha
	var guia := Guia.new()
	guia.alignment = BoxContainer.ALIGNMENT_END
	raiz.add_child(guia)
	UI.anclar_porcentaje(guia, 0.35, 0.91, 0.985, 0.99)
	guia.poner([["A", "Entrar"], ["B", "Menú"], ["X", "Siguiente"]])

	# Wipe/fade de entrada al nivel
	transicion = ColorRect.new()
	transicion.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	transicion.color = Color(0.04, 0.05, 0.1, 0.0)
	transicion.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(transicion)


func _construir_cinta_superior() -> void:
	for h in cinta_superior.get_children():
		h.queue_free()
	banderines.clear()
	for i in capitulos.size():
		var cap := capitulos[i]
		var cont := Control.new()
		cont.custom_minimum_size = Vector2(24, 30)
		cont.pivot_offset = Vector2(12, 0)

		var pan := Panel.new()
		pan.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var est := StyleBoxFlat.new()
		est.bg_color = cap.color_acento
		est.border_color = Color.WHITE
		est.set_border_width_all(1)
		est.set_corner_radius_all(3)
		pan.add_theme_stylebox_override("panel", est)
		cont.add_child(pan)

		var num := UI.etiqueta(cap.numero_capitulo, 8, Color.WHITE)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		num.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cont.add_child(num)

		if cap.tiene_lado_b:
			var badge := UI.etiqueta("!", 8, Color("ff4d8d"))
			badge.position = Vector2(18, -5)
			cont.add_child(badge)

		cont.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				if not viajando and not entrando_nivel:
					_ir_a(i)
		)
		cinta_superior.add_child(cont)
		banderines.append(cont)


func _actualizar_banderines() -> void:
	for i in banderines.size():
		var b := banderines[i]
		var tw := create_tween().set_parallel(true)
		if i == indice:
			tw.tween_property(b, "scale", Vector2(1.18, 1.38), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(b, "modulate", Color.WHITE, 0.14)
		else:
			tw.tween_property(b, "scale", Vector2(0.88, 0.72), 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(b, "modulate", Color(0.82, 0.86, 0.96, 0.65), 0.14)


func _mostrar_tarjeta(cap: ChapterData) -> void:
	encabezado_tarjeta.color = cap.color_acento
	lbl_cap.text = "CAPÍTULO %s / %02d" % [cap.numero_capitulo, capitulos.size() - 1]
	lbl_nombre.text = cap.nombre
	lbl_sub.text = cap.subtitulo
	lbl_sub.add_theme_color_override("font_color", cap.color_acento.darkened(0.25))
	lbl_nota.text = cap.descripcion
	lbl_stats.text = "Gallinas: 0/%d  ·  Caídas: 0" % cap.gallinas_totales

	var encontrados: Array = mapas_por_estado.get(cap.id, [])
	if encontrados.is_empty():
		var ej := cap.lugar_editor if cap.lugar_editor != "" else "%s.ciudad.zona" % cap.id
		lbl_estado_mapa.text = "Próximamente · lugar: %s" % ej
		polaroid_lbl.text = "CAP. %s · %s" % [cap.numero_capitulo, cap.nombre.to_upper()]
		btn_jugar.text = "Próximamente"
		btn_jugar.disabled = true
	else:
		var nom_m := str(encontrados[0]["mapa"].get("nombre", cap.nombre))
		lbl_estado_mapa.text = "Listo: %s" % nom_m
		polaroid_lbl.text = nom_m.to_upper()
		btn_jugar.text = "JUGAR"
		btn_jugar.disabled = false

	if tween_tarjeta != null:
		tween_tarjeta.kill()
	tarjeta.position.x = pos_tarjeta_oculta
	tarjeta.modulate.a = 0.0
	tween_tarjeta = create_tween().set_parallel(true)
	tween_tarjeta.tween_property(tarjeta, "position:x", pos_tarjeta_abierta, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween_tarjeta.tween_property(tarjeta, "modulate:a", 1.0, 0.2)


func _ocultar_tarjeta() -> void:
	if tween_tarjeta != null:
		tween_tarjeta.kill()
	tween_tarjeta = create_tween().set_parallel(true)
	tween_tarjeta.tween_property(tarjeta, "position:x", pos_tarjeta_oculta, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween_tarjeta.tween_property(tarjeta, "modulate:a", 0.0, 0.14)


# ------------------------------------------------------------ loop y viaje
func _process(delta: float) -> void:
	tiempo += delta
	if oceano_mat != null:
		oceano_mat.albedo_color = Color("113254").lerp(Color("164069"), 0.5 + 0.5 * sin(tiempo * 0.9))

	if not viajando and not entrando_nivel:
		if Input.is_action_just_pressed("kk_izq") or Input.is_action_just_pressed("ui_left"):
			_ir_a_rel(1)
		elif Input.is_action_just_pressed("kk_der") or Input.is_action_just_pressed("ui_right"):
			_ir_a_rel(-1)
		elif Input.is_action_just_pressed("kk_extra"):
			_ir_a_rel(1)
		elif Input.is_action_just_pressed("kk_accion") or Input.is_action_just_pressed("ui_accept"):
			_intentar_jugar()
		elif Input.is_action_just_pressed("kk_b") or Input.is_action_just_pressed("ui_cancel"):
			_volver()
			return

	var cap := capitulos[indice]
	if not viajando:
		pin_kiu.global_position = cap.posicion_3d + Vector3(0.0, 0.85 + sin(tiempo * 4.2) * 0.14, 0.0)

	if not entrando_nivel:
		var foco := pin_kiu.global_position if viajando else cap.posicion_3d
		var meta_cam := foco + cap.offset_camara
		cam_pivot.global_position = cam_pivot.global_position.lerp(meta_cam, 1.0 - exp(-5.2 * delta))
		cam.look_at(foco, Vector3.UP)
		cam_roll_actual = lerpf(cam_roll_actual, cam_roll_meta, 1.0 - exp(-7.0 * delta))
		cam.rotation.z = deg_to_rad(cam_roll_actual)
		cam_roll_meta = lerpf(cam_roll_meta, 0.0, 1.0 - exp(-4.5 * delta))


func _ir_a_rel(d: int) -> void:
	_ir_a(indice + d)


func _ir_a(nuevo: int) -> void:
	if viajando or entrando_nivel or nuevo < 0 or nuevo >= capitulos.size() or nuevo == indice:
		return
	var origen := indice
	var dir := 1 if nuevo > origen else -1
	indice = nuevo
	cam_roll_meta = -4.2 * dir
	Sonido.efecto("boton")
	_ocultar_tarjeta()
	_actualizar_banderines()

	var idx_tramo := mini(origen, indice)
	var tramo := capitulos[idx_tramo]
	var path_node := rutas[idx_tramo]
	var seguidor := path_node.get_child(0) as PathFollow3D
	var vehiculo: Node3D = barco if tramo.transporte_hacia_siguiente == ChapterData.TipoTransporte.BARCO else (troca if tramo.transporte_hacia_siguiente == ChapterData.TipoTransporte.TROCA else null)

	viajando = true
	if vehiculo != null:
		vehiculo.visible = true
		_set_particulas(vehiculo, true)
		vehiculo.reparent(seguidor, false)
		vehiculo.transform = Transform3D.IDENTITY

	var r0 := 0.0 if dir > 0 else 1.0
	var r1 := 1.0 if dir > 0 else 0.0
	seguidor.progress_ratio = r0

	if tween_viaje != null:
		tween_viaje.kill()
	tween_viaje = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween_viaje.tween_method(func(r: float):
		seguidor.progress_ratio = r
		pin_kiu.global_position = seguidor.global_position + Vector3(0, 0.72, 0)
	, r0, r1, tramo.duracion_viaje)
	tween_viaje.tween_callback(func():
		if vehiculo != null:
			_set_particulas(vehiculo, false)
			vehiculo.reparent(vehiculos_root, true)
			vehiculo.visible = false
		viajando = false
		pin_kiu.global_position = capitulos[indice].posicion_3d + Vector3(0.0, 0.85, 0.0)
		_mostrar_tarjeta(capitulos[indice])
	)


func _set_particulas(nodo: Node3D, activo: bool) -> void:
	for h in nodo.get_children():
		if h is CPUParticles3D:
			h.emitting = activo


func _intentar_jugar() -> void:
	if viajando or entrando_nivel:
		return
	var cap := capitulos[indice]
	var encontrados: Array = mapas_por_estado.get(cap.id, [])
	if encontrados.is_empty():
		Sonido.efecto("alerta")
		return
	entrando_nivel = true
	Sonido.efecto("ok")
	var entrada: Dictionary = encontrados[0]
	var tw := create_tween().set_parallel(true)
	tw.tween_property(cam_pivot, "global_position", cap.posicion_3d + Vector3(0.4, 2.2, 2.8), 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(transicion, "color:a", 1.0, 0.5).set_delay(0.1)
	tw.chain().tween_callback(func():
		Game.abrir_mapa(entrada["mapa"], "suelto", entrada.get("ruta", ""))
	)


func _volver() -> void:
	Sonido.efecto("boton")
	Game.ir_a.emit("menu")
