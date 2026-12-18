extends Node3D
## Base de todos los niveles 2.5D: mundo en 3D, movimiento en 2D (plano XZ).
## Cada nivel redefine construir(), actualizar(delta) y al_actuar().

const UI = preload("res://scripts/ui/ui.gd")
const T = preload("res://scripts/textos.gd")
const Actor = preload("res://scripts/mundo/actor.gd")
const Hud = preload("res://scripts/ui/hud.gd")
const Guion = preload("res://scripts/mapas/guion.gd")
const MOSAICO = ["pared", "jaula"]
## Sprites que son un personaje con voz propia (para que gesticulen al hablar).
const PERSONAJES = {"camila": "camila", "pepe": "pepe", "karen": "karen",
	"louis": "louis_z", "jefe": "jefe", "cientifico": "cientifico"}
## Finura de las cuadrículas que usan los guardias para ver y para rodear cosas.
const CELDA_VISTA = 0.25
const CELDA_CAMINO = 0.5
const CUERPO = 0.24

var ancho = 18.0
var largo = 12.0
var solidos = []
var solidos_3d = []
var jugador = null
var camara: Camera3D
var camara_offset = Vector3(0, 8.5, 7.5)
var camara_yaw: float = 0.0
var camara_yaw_meta: float = 0.0
var paso_giro_camara: float = 90.0
var yaw_entrada: float = 0.0
var camara_area_activa: Dictionary = {}
var camara_fov_meta: float = 45.0
var camara_movida_vel: float = 0.12
var jugador_y: float = 0.0
var jugador_vy: float = 0.0
const GRAVEDAD_25D = 22.0
const FUERZA_SALTO = 7.8
var hud
var velocidad = 4.5
var bloqueado = false
var terminado = false
var movimiento_manual = false
var enfriamiento = 0.0
var estaba_ocupado = false
## Quién es quién en el mapa: {"pepe": actor}.
var reparto = {}
## Si no es null, la cámara va con ese personaje (escenas).
var foco = null
## Quién está caminando dentro de una escena.
var caminando = null
var tapa = PackedByteArray()
var tapa_columnas = 0
var tapa_hecha = -1
var rejilla: AStarGrid2D = null
var rejilla_hecha = -1


func _ready():
	var entorno = WorldEnvironment.new()
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("241a3a")
	entorno.environment = env
	add_child(entorno)
	camara = Camera3D.new()
	camara.fov = 45.0
	add_child(camara)
	camara.current = true
	hud = Hud.new()
	add_child(hud)
	hud.dialogo.linea.connect(_al_hablar)
	hud.al_punto = _reintentar
	Game.asegurar_base()
	Game.restaurar_contadores()
	construir()
	_seguir(true)
	_contadores()


# ------------------------------------------------------------ para redefinir
func construir():
	pass


func actualizar(_delta):
	pass


func al_actuar():
	saltar_jugador()


## El botón 3 (Q, X en control): cada nivel decide si lo usa.
func al_extra():
	pass


func texto_contadores() -> String:
	return "Obedeciste: %d   Desacataste: %d" % [Game.obedeciste, Game.desacataste]


# ------------------------------------------------------------ ciclo
func _process(delta):
	var ocupado = bloqueado or hud.ocupado()
	if estaba_ocupado and not ocupado:
		enfriamiento = 0.25
	estaba_ocupado = ocupado
	if enfriamiento > 0.0:
		enfriamiento -= delta
	if terminado or ocupado:
		if jugador != null and not movimiento_manual and jugador != caminando:
			jugador.andando = false
	else:
		if not movimiento_manual:
			_mover_jugador(delta)
		if Input.is_action_just_pressed("kk_accion") and enfriamiento <= 0.0:
			al_actuar()
		if Input.is_action_just_pressed("kk_extra") and enfriamiento <= 0.0:
			al_extra()
		if not terminado and not (bloqueado or hud.ocupado()):
			actualizar(delta)
	_actualizar_salto(delta)
	_seguir(false)
	_contadores()


func _contadores():
	hud.contadores(texto_contadores())


func _mover_jugador(delta):
	if jugador == null:
		return
	if Input.is_action_just_pressed("kk_cam_der"):
		camara_yaw_meta += paso_giro_camara
	elif Input.is_action_just_pressed("kk_cam_izq"):
		camara_yaw_meta -= paso_giro_camara
	var v_crudo = Input.get_vector("kk_izq", "kk_der", "kk_arriba", "kk_abajo") + Game.vector_tactil
	v_crudo = v_crudo.limit_length(1.0)
	# Al girar 90°, los controles cambian inmediatamente aunque sigas presionando una dirección.
	yaw_entrada = camara_yaw_meta
	if v_crudo.length() > 0.15:
		var dir3 = Vector3(v_crudo.x, 0.0, v_crudo.y).rotated(Vector3.UP, deg_to_rad(yaw_entrada))
		var v = Vector2(dir3.x, dir3.z)
		var vel = velocidad * (1.65 if Input.is_action_pressed("kk_dash") else 1.0)
		mover(jugador, v * vel * delta)
		jugador.mirar(v.x)
		jugador.andando = true
	else:
		jugador.andando = false


func _limites_camara() -> Rect2:
	return Rect2(0.0, 0.0, float(ancho), float(largo))


func _ajustar_centro_a_bordes(centro: Vector3) -> Vector3:
	var lim = _limites_camara()
	if lim.size.x <= 0.0 or lim.size.y <= 0.0:
		return centro
	var vp_size = get_viewport().get_visible_rect().size
	var aspect = vp_size.x / maxf(1.0, vp_size.y)
	var fov_rad = deg_to_rad(camara_fov_meta)
	var half_v = fov_rad * 0.5
	var pitch_rad = deg_to_rad(48.0)
	var ang_top = maxf(0.15, pitch_rad - half_v)
	var ang_bot = minf(PI * 0.49, pitch_rad + half_v)
	var h_cam = camara_offset.y
	# Distancia en Z al borde superior (considerando altura de pared ~1.0) e inferior.
	var dist_top_pared = maxf(0.0, (h_cam - 1.0) / tan(ang_top) - camara_offset.z)
	var dist_bot_piso = maxf(0.0, camara_offset.z - h_cam / tan(ang_bot))
	# Medio ancho visible en el plano del piso usando la profundidad media hacia el fondo.
	var prof_centro = h_cam * sin(pitch_rad) + camara_offset.z * cos(pitch_rad)
	var medio_x = prof_centro * tan(half_v) * aspect
	var c = centro
	var min_x = lim.position.x + medio_x
	var max_x = lim.end.x - medio_x
	if min_x > max_x:
		c.x = lim.position.x + lim.size.x * 0.5
	else:
		c.x = clampf(c.x, min_x, max_x)
	var min_z = lim.position.y + dist_top_pared
	var max_z = lim.end.y - dist_bot_piso
	if min_z > max_z:
		c.z = lim.position.y + lim.size.y * 0.5
	else:
		c.z = clampf(c.z, min_z, max_z)
	return c


func _seguir(inmediato):
	if jugador == null:
		return
	var es_camara_fija = not camara_area_activa.is_empty()
	camara_yaw = camara_yaw_meta if inmediato else lerpf(camara_yaw, camara_yaw_meta, 0.14)
	var pasos_totales = maxi(1, roundi(360.0 / maxf(1.0, paso_giro_camara)))
	var paso = posmod(roundi(camara_yaw_meta / paso_giro_camara), pasos_totales)
	var meta = Vector3.ZERO
	if es_camara_fija:
		var rx = float(camara_area_activa["x"])
		var ry = float(camara_area_activa["y"])
		var rb = float(camara_area_activa["base"])
		var ra = float(camara_area_activa["altura"])
		var cx = rx + rb * 0.5
		var cz = ry + ra * 0.5
		if pasos_totales == 4:
			# En cámaras custom 2.5D cada giro de 90° se ancla en el centro del borde correspondiente.
			if paso == 0:
				meta = Vector3(cx, camara_offset.y, ry + ra)
			elif paso == 1:
				meta = Vector3(rx + rb, camara_offset.y, cz)
			elif paso == 2:
				meta = Vector3(cx, camara_offset.y, ry)
			else:
				meta = Vector3(rx, camara_offset.y, cz)
		else:
			# En hex3d orbita suavemente por los 6 ángulos de 60° alrededor del área.
			var dir_ang = Vector3(0.0, 0.0, 1.0).rotated(Vector3.UP, deg_to_rad(float(paso) * paso_giro_camara))
			meta = Vector3(cx + dir_ang.x * rb * 0.5, camara_offset.y, cz + dir_ang.z * ra * 0.5)
	else:
		var centro = jugador.position
		if foco != null and is_instance_valid(foco):
			centro = foco.position
		if paso == 0 and paso_giro_camara >= 89.0:
			centro = _ajustar_centro_a_bordes(centro)
		var offset_rotado = camara_offset.rotated(Vector3.UP, deg_to_rad(camara_yaw))
		meta = centro + offset_rotado
		meta.y = camara_offset.y + centro.y
	# La caja de diálogo tapa lo de abajo: la vista se recorre un poco.
	if hud.dialogo.abierto:
		meta += Vector3(0, 0, 1.3).rotated(Vector3.UP, deg_to_rad(camara_yaw))
	if inmediato:
		camara.position = meta
		camara.fov = camara_fov_meta
	else:
		camara.position = camara.position.lerp(meta, camara_movida_vel)
		camara.fov = lerpf(camara.fov, camara_fov_meta, 0.12)
	camara.rotation_degrees = Vector3(-48, camara_yaw, 0)


# ------------------------------------------------------------ construcción
func _material(textura, repetir: Vector3) -> StandardMaterial3D:
	var mat = StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/sprites/%s.png" % textura)
	mat.uv1_scale = repetir
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if MOSAICO.has(textura):
		# La textura se repite cada unidad del mundo en vez de estirarse.
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3.ONE
	return mat


func piso(textura, x, z, w, d, altura = 0.0):
	var malla = MeshInstance3D.new()
	var plano = PlaneMesh.new()
	plano.size = Vector2(w, d)
	malla.mesh = plano
	malla.material_override = _material(textura, Vector3(w, d, 1))
	malla.position = Vector3(x + w / 2.0, altura, z + d / 2.0)
	add_child(malla)
	return malla


func caja(textura, x, z, w, d, alto = 1.0, solido = true, tinte = Color.WHITE, y_base = 0.0):
	var malla = MeshInstance3D.new()
	var cubo = BoxMesh.new()
	cubo.size = Vector3(w, alto, d)
	malla.mesh = cubo
	var mat = _material(textura, Vector3(3, 2, 1))
	mat.albedo_color = tinte
	if textura == "jaula":
		# Un tramo completo de jaula a lo alto, sin importar la altura de la caja.
		mat.uv1_scale = Vector3(1.0, 1.0 / maxf(0.1, alto), 1.0)
	malla.material_override = mat
	malla.position = Vector3(x + w / 2.0, y_base + alto / 2.0, z + d / 2.0)
	add_child(malla)
	if solido:
		solidos_3d.append({"rect": Rect2(x, z, w, d), "min_y": float(y_base), "max_y": float(y_base + alto)})
		if y_base <= 0.01:
			solidos.append(Rect2(x, z, w, d))
	return malla


func cuarto(textura_piso, w, d):
	ancho = w
	largo = d
	habitacion(textura_piso, 0, w, d)


## El piso y las paredes de un cuarto que empieza en x0 (no cambia ancho ni largo).
func habitacion(textura_piso, x0, w, d):
	piso(textura_piso, x0, 0, w, d)
	if not bool(Game.mapa_datos.get("bordes", false)):
		return
	# Bordes opcionales en todo el perímetro (arriba, izquierda, derecha y abajo).
	var x = 0.0
	while x < w:
		var seg_w = minf(2.0, w - x)
		caja("pared", x0 + x, -0.6, seg_w, 0.6, 1.6, false)
		caja("pared", x0 + x, d, seg_w, 0.6, 1.0, false)
		x += 2.0
	var z = 0.0
	while z < d:
		var seg_d = minf(2.0, d - z)
		caja("pared", x0 - 0.6, z, 0.6, seg_d, 1.0, false)
		caja("pared", x0 + w, z, 0.6, seg_d, 1.0, false)
		z += 2.0


func zona(x, z, w, d, color: Color):
	var malla = MeshInstance3D.new()
	var plano = PlaneMesh.new()
	plano.size = Vector2(w, d)
	malla.mesh = plano
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	malla.material_override = mat
	malla.position = Vector3(x + w / 2.0, 0.03, z + d / 2.0)
	add_child(malla)
	return malla


func disco(radio, color: Color):
	var malla = MeshInstance3D.new()
	var cil = CylinderMesh.new()
	cil.top_radius = radio
	cil.bottom_radius = radio
	cil.height = 0.02
	malla.mesh = cil
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	malla.material_override = mat
	add_child(malla)
	return malla


func rotulo(texto, x, y, z):
	var l = Label3D.new()
	l.text = texto
	l.font_size = 40
	l.outline_size = 12
	l.pixel_size = 0.0075
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = Vector3(x, y, z)
	add_child(l)
	return l


func actor(base, x, z, escala = 1.0):
	var a = Actor.new()
	add_child(a)
	a.preparar(base, escala)
	a.colocar(Vector2(x, z))
	var clave = "kiu" if base.begins_with("kiu") else PERSONAJES.get(base, "")
	if clave != "" and not reparto.has(clave):
		reparto[clave] = a
	return a


# ------------------------------------------------------------ movimiento
func libre(p: Vector2, radio = 0.3) -> bool:
	if p.x < radio or p.y < radio or p.x > ancho - radio or p.y > largo - radio:
		return false
	for s in solidos:
		if s.grow(radio).has_point(p):
			return false
	return true


func _altura_suelo(p: Vector2, alt_actual: float, radio = 0.26) -> float:
	var max_suelo = 0.0
	for s in solidos_3d:
		var r: Rect2 = s["rect"]
		var top_y: float = s["max_y"]
		if r.grow(radio).has_point(p) and top_y <= alt_actual + 0.25 and top_y > max_suelo:
			max_suelo = top_y
	return max_suelo


func _libre_en_altura(p: Vector2, alt_actual: float, radio = 0.28) -> bool:
	if p.x < radio or p.y < radio or p.x > ancho - radio or p.y > largo - radio:
		return false
	for s in solidos_3d:
		var r: Rect2 = s["rect"]
		var min_y: float = s["min_y"]
		var max_y: float = s["max_y"]
		if alt_actual < max_y - 0.14 and alt_actual + 0.85 > min_y:
			if r.grow(radio).has_point(p):
				return false
	return true


func mover(quien, avance: Vector2) -> bool:
	var inicio = quien.punto()
	var p = inicio
	var usar_3d = (quien == jugador)
	var en_x = Vector2(p.x + avance.x, p.y)
	if (_libre_en_altura(en_x, jugador_y) if usar_3d else libre(en_x)):
		p = en_x
	var en_y = Vector2(p.x, p.y + avance.y)
	if (_libre_en_altura(en_y, jugador_y) if usar_3d else libre(en_y)):
		p = en_y
	quien.colocar(p)
	return p.distance_to(inicio) > 0.001


func cerca(a, p: Vector2, radio = 1.1) -> bool:
	return a.punto().distance_to(p) <= radio


## Avanza en línea recta hacia meta (para rutas ya despejadas). true al llegar.
func acercar(quien, meta: Vector2, paso: float) -> bool:
	var p = quien.punto()
	var falta = meta - p
	if falta.length() <= paso:
		quien.colocar(meta)
		return true
	var avance = falta.normalized() * paso
	quien.colocar(p + avance)
	quien.mirar(avance.x)
	return false


# ------------------------------------------------------------ vista y caminos
func _rellenar_celdas(lista, columnas_r, filas_r, celda, margen):
	for s in solidos:
		var r = s.grow(margen)
		var x0 = maxi(0, int(floorf(r.position.x / celda)))
		var y0 = maxi(0, int(floorf(r.position.y / celda)))
		var x1 = mini(columnas_r, int(ceilf(r.end.x / celda)))
		var y1 = mini(filas_r, int(ceilf(r.end.y / celda)))
		for y in range(y0, y1):
			for x in range(x0, x1):
				if r.has_point(Vector2(x + 0.5, y + 0.5) * celda):
					lista[y * columnas_r + x] = 1


## ¿Ese punto tapa la vista? (afuera del mapa también)
func tapado(p: Vector2) -> bool:
	if tapa_hecha != solidos.size():
		tapa_hecha = solidos.size()
		tapa_columnas = int(ceilf(ancho / CELDA_VISTA))
		var filas_t = int(ceilf(largo / CELDA_VISTA))
		tapa = PackedByteArray()
		tapa.resize(tapa_columnas * filas_t)
		tapa.fill(0)
		_rellenar_celdas(tapa, tapa_columnas, filas_t, CELDA_VISTA, 0.0)
	if p.x < 0.0 or p.y < 0.0 or p.x >= ancho or p.y >= largo:
		return true
	return tapa[int(p.y / CELDA_VISTA) * tapa_columnas + int(p.x / CELDA_VISTA)] == 1


## Hasta dónde llega la mirada en esa dirección.
func rayo(desde: Vector2, direccion: Vector2, largo_max: float) -> float:
	var d = 0.0
	while d < largo_max:
		var sigue = minf(d + 0.2, largo_max)
		if tapado(desde + direccion * sigue):
			return d
		d = sigue
	return largo_max


func _asegurar_rejilla():
	if rejilla != null and rejilla_hecha == solidos.size():
		return
	rejilla_hecha = solidos.size()
	var columnas_r = int(ancho / CELDA_CAMINO)
	var filas_r = int(largo / CELDA_CAMINO)
	rejilla = AStarGrid2D.new()
	rejilla.region = Rect2i(0, 0, columnas_r, filas_r)
	rejilla.cell_size = Vector2(CELDA_CAMINO, CELDA_CAMINO)
	rejilla.offset = Vector2(CELDA_CAMINO, CELDA_CAMINO) / 2.0
	rejilla.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	rejilla.update()
	var llenas = PackedByteArray()
	llenas.resize(columnas_r * filas_r)
	llenas.fill(0)
	_rellenar_celdas(llenas, columnas_r, filas_r, CELDA_CAMINO, CUERPO)
	for y in filas_r:
		for x in columnas_r:
			if llenas[y * columnas_r + x] == 1:
				rejilla.set_point_solid(Vector2i(x, y))


## La casilla de camino libre más cercana a ese punto.
func _casilla_libre(p: Vector2) -> Vector2i:
	var tope = rejilla.region.size - Vector2i.ONE
	var centro = Vector2i((p / CELDA_CAMINO).floor()).clamp(Vector2i.ZERO, tope)
	for anillo in 5:
		for dy in range(-anillo, anillo + 1):
			for dx in range(-anillo, anillo + 1):
				var c = centro + Vector2i(dx, dy)
				if rejilla.region.has_point(c) and not rejilla.is_point_solid(c):
					return c
	return centro


## ¿Se puede ir en línea recta sin chocar?
func despejado(desde: Vector2, hasta: Vector2) -> bool:
	_asegurar_rejilla()
	var pasos = int(ceilf(desde.distance_to(hasta) / 0.2))
	for i in range(1, pasos + 1):
		var c = Vector2i((desde.lerp(hasta, float(i) / pasos) / CELDA_CAMINO).floor())
		if not rejilla.region.has_point(c) or rejilla.is_point_solid(c):
			return false
	return true


## Puntos por los que hay que pasar para llegar rodeando obstáculos.
func camino(desde: Vector2, hasta: Vector2) -> Array:
	_asegurar_rejilla()
	var puntos = []
	for c in rejilla.get_id_path(_casilla_libre(desde), _casilla_libre(hasta), true):
		puntos.append((Vector2(c) + Vector2(0.5, 0.5)) * CELDA_CAMINO)
	if puntos.size() > 1:
		puntos.remove_at(0)
	return puntos


## ¿Hay línea de visión entre dos puntos? (los obstáculos tapan)
func a_la_vista(desde: Vector2, hasta: Vector2) -> bool:
	for i in range(1, 12):
		var p = desde.lerp(hasta, i / 12.0)
		for s in solidos:
			if s.has_point(p):
				return false
	return true


# ------------------------------------------------------------ historia
## lineas = [[quién, texto], ...]. Un tercer dato opcional cambia la voz.
func hablar(lineas):
	bloqueado = true
	for linea in lineas:
		await hud.dialogo.decir(linea[0], linea[1], linea[2] if linea.size() > 2 else "")
	bloqueado = false


## Un guion con preguntas (ver mapas/guion.gd). guion = Guion.leer(texto, quien).
## quien_id: quién es, para contar cuántas veces han platicado ("? veces 2").
## Regresa true si la plática se cortó ("-> cortar" o una vuelta sin salida).
func platicar(guion: Dictionary, voz = "", quien_id = "") -> bool:
	bloqueado = true
	var veces = 1
	if quien_id != "":
		var clave = Game.lugar_actual() + "/" + quien_id
		veces = Game.visitas.get(clave, 0) + 1
		Game.visitas[clave] = veces
	var vars_hilo = Game.variables_actuales()
	var hilo = Guion.empezar(guion, vars_hilo, _contar.bind(veces))
	var cortada = false
	while true:
		var cosa = Guion.avanzar(hilo)
		if cosa["tipo"] == "fin":
			cortada = cosa["cortar"]
			break
		if cosa["tipo"] == "di":
			await hud.dialogo.decir(cosa["quien"], cosa["texto"], voz)
		elif cosa["tipo"] == "cutscene":
			await reproducir_cutscene_por_nombre(cosa["nombre"])
		else:
			var cual = await hud.dialogo.preguntar(cosa["quien"], cosa["texto"], cosa["opciones"], voz)
			Guion.elegir(hilo, cual)
	Game.sincronizar_variables(vars_hilo)
	bloqueado = false
	return cortada


func _contar(que: String, veces: int) -> int:
	if que == "veces":
		return veces
	return cuantos(que)


## Cuántas cosas traes ("llave", "huevo", "gallinas"). Los niveles que las tienen
## lo redefinen.
func cuantos(_que: String) -> int:
	return 0


## Quien habla hace su gesto en el mapa.
func _al_hablar(quien, cara):
	var a = reparto.get(Sonido.clave_voz(quien))
	if a == null or not is_instance_valid(a) or not a.visible:
		return
	# Si la escena ya le puso una cara, no se la quita el brinquito de hablar.
	if cara == "" and a.gesticulando():
		return
	a.gesto(cara)


## Camina en línea recta (para entradas y salidas de escena).
func caminar(quien, hasta: Vector2, paso_escena = 4.0):
	var desde = quien.punto()
	if desde.distance_to(hasta) < 0.05:
		return
	quien.mirar(hasta.x - desde.x)
	quien.andando = true
	caminando = quien
	var t = create_tween()
	t.tween_method(quien.colocar, desde, hasta, desde.distance_to(hasta) / paso_escena)
	await t.finished
	caminando = null
	quien.andando = false


## Escena corta: una lista de pasos, en orden. Cada paso puede traer:
##   "camara": personaje               la cámara va con él (null: contigo)
##   "entra": personaje, "desde": V2, "hasta": V2
##   "camina": personaje, "hasta": V2
##   "sale": personaje, "hasta": V2    camina y desaparece
##   "cara": personaje, "como": "enojado"   (ver CARAS en ui/dialogo.gd; "" brinca)
##   "dice": ["Quién", "Texto"]        un cuadro de diálogo
##   "espera": segundos
func escena(pasos):
	var antes = bloqueado
	bloqueado = true
	hud.pista("")
	for paso in pasos:
		if paso.has("camara"):
			foco = paso["camara"]
		if paso.has("entra"):
			var nuevo = paso["entra"]
			nuevo.colocar(paso["desde"])
			nuevo.visible = true
			await caminar(nuevo, paso["hasta"])
		if paso.has("camina"):
			await caminar(paso["camina"], paso["hasta"])
		if paso.has("cara"):
			paso["cara"].gesto(paso.get("como", ""))
		if paso.has("espera"):
			var pausa = create_tween()
			pausa.tween_interval(paso["espera"])
			await pausa.finished
		if paso.has("dice"):
			var linea = paso["dice"]
			bloqueado = true
			await hud.dialogo.decir(linea[0], linea[1], linea[2] if linea.size() > 2 else "")
		if paso.has("sale"):
			await caminar(paso["sale"], paso["hasta"])
			paso["sale"].visible = false
	foco = null
	bloqueado = antes


func checkpoint(estado):
	Game.checkpoint(estado)
	hud.aviso("Checkpoint guardado")


## loss(): se pierde la partida, pero se regresa al último checkpoint.
func loss(motivo):
	if terminado:
		return
	terminado = true
	hud.quitar_orden()
	hud.pista("")
	Sonido.efecto("perder")
	hud.derrota(motivo, "Volver al último checkpoint", _reintentar)


func _reintentar():
	Game.intentos_nivel += 1
	Game.ir_a.emit(Game.pantalla)


func ganar():
	terminado = true
	Game.siguiente()


func saltar_jugador():
	if jugador == null:
		return
	var suelo_y = _altura_suelo(jugador.punto(), jugador_y)
	if jugador_y > suelo_y + 0.05:
		return
	jugador_vy = FUERZA_SALTO


func _actualizar_salto(delta: float):
	if jugador == null:
		return
	var suelo_y = _altura_suelo(jugador.punto(), jugador_y)
	if jugador_y > suelo_y or jugador_vy > 0.0:
		jugador_vy -= GRAVEDAD_25D * delta
		jugador_y += jugador_vy * delta
		if jugador_y <= suelo_y:
			jugador_y = suelo_y
			jugador_vy = 0.0
		jugador.position.y = jugador_y
		if jugador.sombra != null:
			jugador.sombra.position.y = 0.01 + (suelo_y - jugador_y)


func _buscar_cutscene(nombre: String) -> Dictionary:
	var meta = nombre.strip_edges().to_lower()
	if meta == "":
		return {}
	var fuentes = [Game.mapa_datos]
	if not Game.pila.is_empty():
		fuentes.append(Game.pila[0].get("mapa", {}))
	for f in fuentes:
		if not (f is Dictionary):
			continue
		for cs in f.get("cutscenes", []):
			if cs is Dictionary and str(cs.get("name", "")).strip_edges().to_lower() == meta:
				return cs
	return {}


func _cargar_imagen_cutscene(ruta: String) -> Texture2D:
	var r = ruta.strip_edges()
	if r == "":
		return null
	if ResourceLoader.exists(r):
		return load(r)
	if FileAccess.file_exists(r):
		var img = Image.load_from_file(r)
		if img != null:
			return ImageTexture.create_from_image(img)
	var abs_r = ProjectSettings.globalize_path(r)
	if FileAccess.file_exists(abs_r):
		var img2 = Image.load_from_file(abs_r)
		if img2 != null:
			return ImageTexture.create_from_image(img2)
	return null


func reproducir_cutscene_por_nombre(nombre: String):
	var cs = _buscar_cutscene(nombre)
	if cs.is_empty():
		hud.aviso("Cutscene no encontrada: %s" % nombre)
		return
	var frames = cs.get("frames", [])
	if frames.is_empty():
		return
	var BarridoCls = preload("res://scripts/ui/barrido.gd")
	var capa = Control.new()
	capa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.raiz.add_child(capa)
	var bg = ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa.add_child(bg)
	var img_rect = TextureRect.new()
	img_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	capa.add_child(img_rect)
	UI.anclar(img_rect, [0.0, 0.0, 1.0, 1.0], [8, 8, -8, -118])
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.estilo(Color(0.07, 0.05, 0.13, 1.0), UI.ACENTO))
	capa.add_child(panel)
	UI.anclar(panel, [0.04, 1.0, 0.96, 1.0], [0, -112, 0, -6])
	var lbl = UI.parrafo("", 13)
	lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(lbl)
	var barrido = BarridoCls.new()
	capa.add_child(barrido)

	for f in frames:
		img_rect.texture = _cargar_imagen_cutscene(str(f.get("image", "")))
		var puede_saltar = bool(f.get("can_skip", true))
		var auto_t = maxf(0.0, float(f.get("autoskip_time", 0.0)))
		var timer = auto_t
		barrido.empezar(lbl, str(f.get("text", "")), "")
		while true:
			await get_tree().process_frame
			var dt = get_process_delta_time()
			if Input.is_action_just_pressed("kk_b") and barrido.corriendo and puede_saltar:
				barrido.terminar()
			if Input.is_action_just_pressed("kk_accion"):
				if not barrido.corriendo or puede_saltar:
					break
			if auto_t > 0.0 and not barrido.corriendo:
				timer -= dt
				if timer <= 0.0:
					break
	barrido.parar()
	capa.queue_free()


## Ejecuta un bloque de código simple línea por línea:
##   main                       -> ejecuta el diálogo (ejecutar_main)
##   play_cutscene("nombre")    -> reproduce esa cutscene
##   VAR += N / -= N / = valor  -> modifica variables o recursos (GALLINAS, LLAVES, HUEVOS)
func ejecutar_codigo(codigo_txt: String, ejecutar_main: Callable) -> bool:
	var cortada = false
	var lineas = codigo_txt.split("\n")
	for cruda in lineas:
		var linea = cruda
		var idx_com = linea.find("###")
		if idx_com >= 0:
			linea = linea.left(idx_com)
		linea = linea.strip_edges()
		if linea == "" or linea.begins_with("#"):
			continue
		var low = linea.to_lower()
		if low == "main":
			if ejecutar_main.is_valid():
				cortada = bool(await ejecutar_main.call())
		elif low.begins_with("play_cutscene(") and linea.ends_with(")"):
			var arg = _limpiar_arg_codigo(linea.substr(14, linea.length() - 15))
			await reproducir_cutscene_por_nombre(arg)
		elif low == "fade_out" or (low.begins_with("fade_out(") and linea.ends_with(")")):
			var seg_out = 0.5
			if low.begins_with("fade_out("):
				var a_out = _limpiar_arg_codigo(linea.substr(9, linea.length() - 10))
				if a_out.is_valid_float():
					seg_out = float(a_out)
			await hud.fade_out(seg_out)
		elif low == "fade_in" or (low.begins_with("fade_in(") and linea.ends_with(")")):
			var seg_in = 0.5
			if low.begins_with("fade_in("):
				var a_in = _limpiar_arg_codigo(linea.substr(8, linea.length() - 9))
				if a_in.is_valid_float():
					seg_in = float(a_in)
			await hud.fade_in(seg_in)
		elif low == "focus_player" or low == "focus_player()":
			focus_player()
		elif low.begins_with("change_camera(") and linea.ends_with(")"):
			var cam_id = _limpiar_arg_codigo(linea.substr(14, linea.length() - 15))
			await cambiar_camara_por_id(cam_id)
		elif low.begins_with("teleport_player(") and linea.ends_with(")"):
			var lugar_dest = _limpiar_arg_codigo(linea.substr(16, linea.length() - 17))
			teleport_player_a_lugar(lugar_dest)
			return cortada
		else:
			_ejecutar_asignacion_codigo(linea)
	return cortada


func _ejecutar_asignacion_codigo(linea: String):
	var op = ""
	var pos = -1
	for candidato in ["+=", "-=", "="]:
		pos = linea.find(candidato)
		if pos > 0:
			op = candidato
			break
	if op == "":
		return
	var nombre = linea.left(pos).strip_edges()
	var val_txt = linea.substr(pos + op.length()).strip_edges()
	if nombre == "":
		return
	var val_num = val_txt.to_int() if val_txt.is_valid_int() else (val_txt.to_float() if val_txt.is_valid_float() else 0)
	var nombre_up = nombre.to_upper()
	if nombre_up in ["GALLINA", "GALLINAS", "LLAVE", "LLAVES", "HUEVO", "HUEVOS"] and op in ["+=", "-="]:
		var delta_n = int(val_num) if op == "+=" else -int(val_num)
		_al_modificar_recurso(nombre_up, delta_n)
		return
	var vars = Game.variables_actuales()
	if op == "+=":
		vars[nombre] = (vars.get(nombre, 0) if (vars.get(nombre, 0) is int or vars.get(nombre, 0) is float) else 0) + val_num
	elif op == "-=":
		vars[nombre] = (vars.get(nombre, 0) if (vars.get(nombre, 0) is int or vars.get(nombre, 0) is float) else 0) - val_num
	else:
		if val_txt.to_lower() == "true":
			vars[nombre] = true
		elif val_txt.to_lower() == "false":
			vars[nombre] = false
		elif val_txt.is_valid_int():
			vars[nombre] = val_txt.to_int()
		elif val_txt.is_valid_float():
			vars[nombre] = val_txt.to_float()
		elif (val_txt.begins_with("\"") and val_txt.ends_with("\"")) or (val_txt.begins_with("'") and val_txt.ends_with("'")):
			vars[nombre] = val_txt.substr(1, val_txt.length() - 2)
		else:
			vars[nombre] = val_txt
	Game.sincronizar_variables(vars)


func _al_modificar_recurso(_nombre_up: String, _delta: int):
	pass


func _limpiar_arg_codigo(bruto: String) -> String:
	var arg = bruto.strip_edges()
	if (arg.begins_with("\"") and arg.ends_with("\"")) or (arg.begins_with("'") and arg.ends_with("'")):
		arg = arg.substr(1, arg.length() - 2)
	return arg.strip_edges()


func focus_player():
	camara_area_activa = {}
	foco = null
	camara_fov_meta = 45.0
	camara_movida_vel = 0.12


func cambiar_camara_por_id(cam_id: String):
	if cam_id.strip_edges() == "" or cam_id.to_lower() == "player":
		focus_player()
		return
	var encontrada = {}
	for c in Game.mapa_datos.get("camaras", []):
		if c is Dictionary and str(c.get("id", "")).strip_edges().to_lower() == cam_id.to_lower():
			encontrada = c
			break
	if encontrada.is_empty():
		hud.aviso("Cámara no encontrada: %s" % cam_id)
		return
	var mov = str(encontrada.get("movida", "move")).to_lower()
	if mov == "fade":
		await hud.fade_out(0.28)
		camara_area_activa = encontrada
		camara_fov_meta = 45.0
		_seguir(true)
		await hud.fade_in(0.28)
	elif mov == "swipe":
		camara_movida_vel = 0.32
		camara_fov_meta = 45.0
		camara_area_activa = encontrada
	elif mov == "zoom_in":
		camara_movida_vel = 0.14
		camara_fov_meta = 32.0
		camara_area_activa = encontrada
	elif mov == "zoom_out":
		camara_movida_vel = 0.14
		camara_fov_meta = 58.0
		camara_area_activa = encontrada
	else:
		camara_movida_vel = 0.12
		camara_fov_meta = 45.0
		camara_area_activa = encontrada


func teleport_player_a_lugar(lugar_dest: String):
	var meta = lugar_dest.strip_edges().to_lower()
	if meta == "":
		return
	var FormatoCls = preload("res://scripts/mapas/formato.gd")
	for entrada in FormatoCls.listar():
		var l = str(entrada["mapa"].get("lugar", "")).strip_edges().to_lower()
		if l == meta:
			terminado = true
			Game.abrir_mapa(entrada["mapa"], "suelto", entrada["ruta"])
			return
	hud.aviso("Nivel no encontrado para lugar: %s" % lugar_dest)
