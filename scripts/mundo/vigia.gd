extends Node3D
## La mirada de un guardia. Patrulla su ruta, sospecha cuando algo le llama la
## atención, te persigue rodeando obstáculos, te busca donde te vio por última vez
## y regresa a su puesto. Ve en forma de cono (y siente si te le pegas). Las
## paredes y los muebles tapan.
## Uso: add_child, preparar(nivel, actor, opciones) y actualizar(delta, ...) en cada cuadro.

const ANGULO = 1.92  # radianes (110 grados)
const CERCA = 0.75
const RAYOS = 20
const COLORES = {
	"patrulla": Color(1.0, 0.85, 0.3, 0.17),
	"regresa": Color(1.0, 0.85, 0.3, 0.17),
	"sospecha": Color(1.0, 0.55, 0.1, 0.3),
	"busca": Color(1.0, 0.55, 0.1, 0.24),
	"persigue": Color(1.0, 0.12, 0.12, 0.32),
}
const GLOBOS = {"patrulla": "", "regresa": "", "sospecha": "sospecha", "busca": "duda", "persigue": "alerta"}

var nivel
var cuerpo
## Puntos que recorre en orden (si tiene 2 o más).
var recorrido = []
## O bien camina en línea recta y se regresa al chocar.
var vaiven = Vector2.ZERO
var radio = 3.0
var paso = 1.7
var paso_rapido = 2.8
## false: no persigue (solo avisa con "visto").
var persigue = true
## false: no mira a nadie (solo camina y platica).
var con_mirada = true

var estado = "patrulla"
var mira = Vector2.DOWN
var mira_base = Vector2.DOWN
## 0 a 1. Al llenarse, te vio.
var sospecha = 0.0
var meta = 0
var ultimo = Vector2.ZERO
var puesto = Vector2.ZERO
var ruta_actual = []
var recalcular = 0.0
var sin_ver = 0.0
var en_estado = 0.0
var buscando = 0.0
var tiempo = 0.0
var cono: ImmediateMesh
var material: StandardMaterial3D
var dibujo: MeshInstance3D


## opciones: recorrido, vaiven, mira, radio, paso, paso_rapido, persigue, con_mirada.
func preparar(n, quien, opciones: Dictionary = {}):
	nivel = n
	cuerpo = quien
	recorrido = opciones.get("recorrido", [])
	vaiven = opciones.get("vaiven", Vector2.ZERO)
	radio = opciones.get("radio", radio)
	paso = opciones.get("paso", paso)
	paso_rapido = opciones.get("paso_rapido", paso_rapido)
	persigue = opciones.get("persigue", persigue)
	con_mirada = opciones.get("con_mirada", con_mirada)
	mira_base = opciones.get("mira", Vector2.DOWN)
	if vaiven != Vector2.ZERO:
		mira_base = vaiven
	elif recorrido.size() > 1:
		mira_base = (recorrido[1] - recorrido[0]).normalized()
		meta = 1
	mira = mira_base
	puesto = cuerpo.punto()

	cono = ImmediateMesh.new()
	material = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	dibujo = MeshInstance3D.new()
	dibujo.mesh = cono
	dibujo.material_override = material
	add_child(dibujo)
	_dibujar()


## Regresa a su lugar como si nada hubiera pasado.
func reiniciar(donde: Vector2):
	cuerpo.colocar(donde)
	puesto = donde
	mira = mira_base
	sospecha = 0.0
	ruta_actual = []
	meta = 1 if recorrido.size() > 1 else 0
	_cambiar_estado("patrulla")
	_dibujar()


## Deja de buscarte y regresa a lo suyo (por ejemplo, si cambiaste de piso).
func olvidar():
	sospecha = 0.0
	ruta_actual = []
	if estado != "patrulla":
		_cambiar_estado("regresa")
	_dibujar()


## ¿Puede ver ese punto ahora?
func ve_a(objetivo: Vector2) -> bool:
	if not con_mirada:
		return false
	var donde = cuerpo.punto()
	var falta = objetivo - donde
	var d = falta.length()
	if d > maxf(radio, CERCA):
		return false
	if d > CERCA and absf(mira.angle_to(falta)) > ANGULO / 2.0:
		return false
	if d < 0.05:
		return true
	return nivel.rayo(donde, falta / d, d) >= d - 0.05


## Oyó un ruido (un cacareo) en ese punto: va a ver qué fue. Si en el camino te ve, te
## persigue como siempre. Si ya te perseguía, no se distrae.
func oir(origen: Vector2):
	if estado == "persigue":
		return
	if estado == "patrulla":
		puesto = cuerpo.punto()
	ultimo = origen
	sin_ver = 0.0
	buscando = 0.0
	_cambiar_estado("busca")


## Voltea a ver a alguien (para platicar).
func voltear(hacia: Vector2):
	var falta = hacia - cuerpo.punto()
	if falta.length() > 0.01:
		mira = falta.normalized()
		cuerpo.mirar(mira.x)
		cuerpo.andando = false
		_dibujar()


## sospechoso: si lo que hace el objetivo le importa. Regresa "visto" justo cuando
## se llena la sospecha, "atrapado" si te alcanza persiguiéndote, o "".
func actualizar(delta, objetivo: Vector2, sospechoso: bool) -> String:
	tiempo += delta
	en_estado += delta
	var donde = cuerpo.punto()
	var ve = sospechoso and ve_a(objetivo)
	var aviso = ""
	if ve:
		ultimo = objetivo
		sin_ver = 0.0
		# De lejos tarda más en darse cuenta; si ya andaba buscando, casi nada.
		var tarda = lerpf(0.3, 0.9, clampf(donde.distance_to(objetivo) / radio, 0.0, 1.0))
		if estado == "busca" or estado == "persigue":
			tarda = 0.15
		sospecha = minf(1.0, sospecha + delta / tarda)
	else:
		sin_ver += delta
		if estado != "persigue":
			sospecha = maxf(0.0, sospecha - delta * 0.6)

	match estado:
		"patrulla", "regresa":
			if sospecha > 0.08:
				if estado == "patrulla":
					puesto = donde
				_cambiar_estado("sospecha")
			elif estado == "regresa":
				if _ir(puesto, paso, delta) or en_estado > 8.0:
					_cambiar_estado("patrulla")
			else:
				_patrullar(delta, objetivo, sospechoso)
		"sospecha":
			cuerpo.andando = false
			if ve:
				_girar(objetivo - donde)
			if sospecha >= 1.0 and ve:
				aviso = "visto"
				if persigue:
					Sonido.efecto("alerta")
					_cambiar_estado("persigue")
			elif sospecha <= 0.0:
				_cambiar_estado("regresa")
		"persigue":
			if not sospechoso:
				_cambiar_estado("regresa")
			elif sin_ver > 0.3:
				buscando = 0.0
				_cambiar_estado("busca")
			else:
				_ir(objetivo, paso_rapido, delta)
				if cuerpo.punto().distance_to(objetivo) < 0.6:
					aviso = "atrapado"
		"busca":
			if ve and sospecha >= 1.0:
				_cambiar_estado("persigue")
			elif _ir(ultimo, paso_rapido * 0.75, delta) or en_estado > 4.0:
				# Llegó: mira para todos lados un rato.
				buscando += delta
				cuerpo.andando = false
				_girar(Vector2.from_angle(tiempo * 3.0))
				if buscando > 2.2:
					sospecha = 0.0
					_cambiar_estado("regresa")
	_dibujar()
	return aviso


func _cambiar_estado(nuevo):
	estado = nuevo
	en_estado = 0.0
	ruta_actual = []
	cuerpo.marcar(GLOBOS[nuevo])


func _patrullar(delta, objetivo: Vector2, sospechoso: bool):
	var donde = cuerpo.punto()
	# Si alguien que no le preocupa está enfrente, se detiene en vez de atravesarlo.
	var hacia = objetivo - donde
	if not sospechoso and hacia.length() < 0.8 and hacia.dot(mira) > 0.0:
		cuerpo.andando = false
		return
	if recorrido.size() > 1:
		if _ir(recorrido[meta], paso, delta):
			meta = (meta + 1) % recorrido.size()
	elif vaiven != Vector2.ZERO:
		var siguiente = donde + vaiven * paso * delta
		if nivel.libre(siguiente):
			_girar(vaiven)
			cuerpo.colocar(siguiente)
			cuerpo.andando = true
		else:
			vaiven = -vaiven
	else:
		# Quieto en su puesto: barre la mirada de un lado a otro.
		cuerpo.andando = false
		_girar(mira_base.rotated(sin(tiempo * 0.8) * 1.1))


## Camina hacia allá rodeando obstáculos. true cuando llega.
func _ir(destino: Vector2, velocidad_paso: float, delta) -> bool:
	var donde = cuerpo.punto()
	if donde.distance_to(destino) < 0.15:
		cuerpo.andando = false
		return true
	recalcular -= delta
	if nivel.despejado(donde, destino):
		ruta_actual = [destino]
	elif ruta_actual.is_empty() or recalcular <= 0.0:
		ruta_actual = nivel.camino(donde, destino)
		recalcular = 0.35
	if ruta_actual.is_empty():
		cuerpo.andando = false
		return true
	var siguiente: Vector2 = ruta_actual[0]
	var tramo = siguiente - donde
	var avance = velocidad_paso * delta
	if tramo.length() <= avance:
		cuerpo.colocar(siguiente)
		ruta_actual.pop_front()
	else:
		cuerpo.colocar(donde + tramo.normalized() * avance)
	_girar(tramo)
	cuerpo.andando = true
	return false


func _girar(hacia: Vector2):
	if hacia.length() < 0.01:
		return
	mira = Vector2.from_angle(lerp_angle(mira.angle(), hacia.angle(), 0.2))
	cuerpo.mirar(mira.x)


func _dibujar():
	cono.clear_surfaces()
	if not con_mirada:
		return
	material.albedo_color = COLORES[estado]
	var donde = cuerpo.punto()
	var centro = Vector3(donde.x, 0.06, donde.y)
	var inicio = mira.angle() - ANGULO / 2.0
	var puntos = []
	for i in RAYOS + 1:
		var direccion = Vector2.from_angle(inicio + ANGULO * i / RAYOS)
		var p = donde + direccion * nivel.rayo(donde, direccion, radio)
		puntos.append(Vector3(p.x, 0.06, p.y))
	cono.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in RAYOS:
		cono.surface_add_vertex(centro)
		cono.surface_add_vertex(puntos[i])
		cono.surface_add_vertex(puntos[i + 1])
	# El circulito de "te siento aunque no te vea".
	for i in 12:
		var a = Vector2.from_angle(TAU * i / 12.0) * CERCA
		var b = Vector2.from_angle(TAU * (i + 1) / 12.0) * CERCA
		cono.surface_add_vertex(centro)
		cono.surface_add_vertex(centro + Vector3(a.x, 0.0, a.y))
		cono.surface_add_vertex(centro + Vector3(b.x, 0.0, b.y))
	cono.surface_end()
