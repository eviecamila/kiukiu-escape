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
var jugador = null
var camara: Camera3D
var camara_offset = Vector3(0, 8.5, 7.5)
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
	pass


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
	_seguir(false)
	_contadores()


func _contadores():
	hud.contadores(texto_contadores())


func _mover_jugador(delta):
	if jugador == null:
		return
	var v = Input.get_vector("kk_izq", "kk_der", "kk_arriba", "kk_abajo") + Game.vector_tactil
	v = v.limit_length(1.0)
	if v.length() > 0.15:
		mover(jugador, v * velocidad * delta)
		jugador.mirar(v.x)
		jugador.andando = true
	else:
		jugador.andando = false


func _seguir(inmediato):
	if jugador == null:
		return
	var centro = jugador.position
	if foco != null and is_instance_valid(foco):
		centro = foco.position
	var meta = centro + camara_offset
	meta.y = camara_offset.y
	# La caja de diálogo tapa lo de abajo: la vista se recorre un poco.
	if hud.dialogo.abierto:
		meta.z += 1.3
	if inmediato:
		camara.position = meta
	else:
		camara.position = camara.position.lerp(meta, 0.12)
	camara.rotation_degrees = Vector3(-48, 0, 0)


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


func caja(textura, x, z, w, d, alto = 1.0, solido = true, tinte = Color.WHITE):
	var malla = MeshInstance3D.new()
	var cubo = BoxMesh.new()
	cubo.size = Vector3(w, alto, d)
	malla.mesh = cubo
	var mat = _material(textura, Vector3(3, 2, 1))
	mat.albedo_color = tinte
	if textura == "jaula":
		# Un tramo completo de jaula a lo alto, sin importar la altura de la caja.
		mat.uv1_scale = Vector3(1.0, 1.0 / alto, 1.0)
	malla.material_override = mat
	malla.position = Vector3(x + w / 2.0, alto / 2.0, z + d / 2.0)
	add_child(malla)
	if solido:
		solidos.append(Rect2(x, z, w, d))
	return malla


func cuarto(textura_piso, w, d):
	ancho = w
	largo = d
	habitacion(textura_piso, 0, w, d)


## El piso y las paredes de un cuarto que empieza en x0 (no cambia ancho ni largo).
func habitacion(textura_piso, x0, w, d):
	piso(textura_piso, x0, 0, w, d)
	var x = 0.0
	while x < w:
		caja("pared", x0 + x, -0.6, minf(2.0, w - x), 0.6, 1.6, false)
		x += 2.0
	var z = 0.0
	while z < d:
		caja("pared", x0 - 0.6, z, 0.6, minf(2.0, d - z), 1.0, false)
		caja("pared", x0 + w, z, 0.6, minf(2.0, d - z), 1.0, false)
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


func mover(quien, avance: Vector2) -> bool:
	var inicio = quien.punto()
	var p = inicio
	var en_x = Vector2(p.x + avance.x, p.y)
	if libre(en_x):
		p = en_x
	var en_y = Vector2(p.x, p.y + avance.y)
	if libre(en_y):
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
	var hilo = Guion.empezar(guion, Game.marcas, _contar.bind(veces))
	var cortada = false
	while true:
		var cosa = Guion.avanzar(hilo)
		if cosa["tipo"] == "fin":
			cortada = cosa["cortar"]
			break
		if cosa["tipo"] == "di":
			await hud.dialogo.decir(cosa["quien"], cosa["texto"], voz)
		else:
			var cual = await hud.dialogo.preguntar(cosa["quien"], cosa["texto"], cosa["opciones"], voz)
			Guion.elegir(hilo, cual)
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
	Game.ir_a.emit(Game.pantalla)


func ganar():
	terminado = true
	Game.siguiente()
