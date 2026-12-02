extends "res://scripts/mundo/nivel.gd"
## Cap. 6, puzzle de Pepe: maneja la camioneta y detente en el punto medio.

const META_INICIO = -80.0
const META_FIN = -92.0
const PUNTO_MEDIO_CAMINO = -45.0
const CONOS = [Vector2(2.0, -14.0), Vector2(6.0, -22.0), Vector2(4.0, -30.0),
	Vector2(1.6, -38.0), Vector2(5.6, -50.0), Vector2(2.8, -58.0),
	Vector2(6.4, -65.0), Vector2(2.2, -72.0)]

var rapidez = 0.0
var golpes = 0
var conos = []
var medio_guardado = false


func construir():
	Sonido.tocar("escape")
	movimiento_manual = true
	camara_offset = Vector3(0.0, 10.0, 9.0)
	piso("piso_pasto", -14.0, -130.0, 36.0, 145.0)
	piso("camino", 0.0, -130.0, 8.0, 145.0, 0.01)
	zona(0.0, META_FIN, 8.0, META_INICIO - META_FIN, Color(0.3, 1.0, 0.5, 0.45))
	rotulo("Punto medio", 4.0, 2.2, -86.0)
	for p in CONOS:
		conos.append(actor("cono", p.x, p.y, 0.8))
	jugador = actor("pepe", 4.0, 0.0)
	jugador.sprite.visible = false
	_armar_camioneta(jugador)
	hud.objetivo("Arriba: acelerar. Abajo: frenar. Detente en el punto medio.")
	if Game.punto_control.has("z"):
		jugador.colocar(Vector2(4.0, Game.punto_control["z"]))
		medio_guardado = true
	else:
		_intro()


func _intro():
	await hablar([["Narración", T.CAP6_PEPE_INTRO]])


func _armar_camioneta(base):
	var rojo = Color(0.85, 0.35, 0.35)
	_pieza(base, "metal", Vector3(0.0, 0.75, -0.7), Vector3(1.3, 0.9, 0.9), rojo)
	_pieza(base, "vidrio", Vector3(0.0, 1.22, -0.7), Vector3(1.05, 0.06, 0.55))
	_pieza(base, "metal", Vector3(0.0, 0.45, 0.55), Vector3(1.3, 0.35, 1.6), rojo)
	_pieza(base, "madera", Vector3(0.0, 0.95, 0.65), Vector3(0.8, 0.6, 0.8))
	for x in [-0.72, 0.72]:
		for z in [-0.7, 0.85]:
			_pieza(base, "llanta", Vector3(x, 0.22, z), Vector3(0.22, 0.44, 0.44))


func _pieza(padre, textura, centro: Vector3, tam: Vector3, tinte = Color.WHITE):
	var malla = MeshInstance3D.new()
	var cubo = BoxMesh.new()
	cubo.size = tam
	malla.mesh = cubo
	var mat = _material(textura, Vector3(3, 2, 1))
	mat.albedo_color = tinte
	malla.material_override = mat
	malla.position = centro
	padre.add_child(malla)


func texto_contadores() -> String:
	var faltan = 0
	if jugador != null:
		faltan = maxi(0, int(jugador.punto().y - META_INICIO))
	return "Golpes: %d/3   Faltan: %d m" % [golpes, faltan]


func actualizar(delta):
	var eje = Input.get_vector("kk_izq", "kk_der", "kk_arriba", "kk_abajo") + Game.vector_tactil
	if eje.y < -0.3:
		rapidez += 5.0 * delta
	elif eje.y > 0.3:
		rapidez -= 11.0 * delta
	else:
		rapidez -= 1.2 * delta
	rapidez = clampf(rapidez, 0.0, 9.0)
	var p = jugador.punto()
	if rapidez > 0.1:
		p.x = clampf(p.x + clampf(eje.x, -1.0, 1.0) * 4.0 * delta, 0.8, 7.2)
	p.y -= rapidez * delta
	jugador.colocar(p)

	for cono in conos:
		var d = cono.punto() - p
		if cono.visible and absf(d.x) < 0.95 and absf(d.y) < 1.4:
			cono.visible = false
			golpes += 1
			rapidez *= 0.35
			Sonido.efecto("alerta")
			if golpes >= 3:
				loss("Chocaste demasiado.")
				return
	if not medio_guardado and p.y < PUNTO_MEDIO_CAMINO:
		medio_guardado = true
		checkpoint({"z": PUNTO_MEDIO_CAMINO})
	if p.y < META_FIN - 0.5:
		loss("Te pasaste del punto medio.")
		return
	if p.y <= META_INICIO:
		hud.pista("[Acción] Liberar a Kiu" if rapidez < 0.3 else "Frena aquí")
	else:
		hud.pista("")


func al_actuar():
	var z = jugador.punto().y
	if z <= META_INICIO and z >= META_FIN - 0.5 and rapidez < 0.3:
		_liberar()


func _liberar():
	terminado = true
	rapidez = 0.0
	hud.pista("")
	hud.objetivo("")
	var p = jugador.punto()
	var kiu = actor("kiu%d" % Game.skin, p.x - 1.7, p.y + 0.4)
	actor("reloj", p.x - 2.5, p.y + 0.8, 0.7)
	Sonido.efecto("revivir")
	var pasos = [{"cara": kiu}]
	for linea in T.CAP6_CIERRE:
		pasos.append({"dice": linea})
	await escena(pasos)
	ganar()
