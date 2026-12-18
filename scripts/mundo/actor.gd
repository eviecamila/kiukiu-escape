extends Node3D
## Personaje u objeto pixelart sobre el plano XZ. El dibujo va parado y apoyado
## en los pies, así no flota ni se despega de su sombra. Puede hacer gestos:
## feliz, triste, enojado, sorpresa, duda, amor y nervioso (con su globito).

## Ajuste de tamaño por sprite: Kiu mide 32x32 y el resto usa pixel más grande.
const MEDIDAS = {"kiu0": 0.66, "kiu1": 0.66, "kiu2": 0.66, "kiu3": 0.66}
## La cámara mira desde arriba (48 grados): se estira lo alto para compensar.
const ESTIRAR = 1.4945
const GLOBOS = "res://assets/ui/emotes"

const CAPAS_GROSOR = 5
const SEPARACION_GROSOR = 0.026

var sprite: Sprite3D
var sombra: MeshInstance3D
var profundidad_3d: bool = false
var capas_profundidad: Array = []
var cuadros = []
var quietos = []
var una_vez = []
var escala_base = 1.0
var andando = false
var reloj_anim = 0.0
var nombre_sprite = ""
var datos = {}
## Movimientos de los gestos (los anima un Tween).
var salto = 0.0
var temblor = 0.0
var giro = 0.0
var aplaste = Vector2.ONE
var animacion_gesto: Tween = null
var globo: Sprite3D = null
var globo_fijo = ""


func preparar(base, escala = 1.0):
	sprite = Sprite3D.new()
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.shaded = false
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	escala_base = escala
	reloj_anim = randf()
	add_child(sprite)
	_crear_sombra()
	cambiar(base)
	activar_profundidad_3d(true)


## Carga <base>_0, _1, ... para caminar y, si existen, <base>_quieto_0, _1, ...
func cambiar(base):
	nombre_sprite = base
	cuadros = _cargar(base)
	quietos = _cargar(base + "_quieto")
	una_vez = []
	sprite.pixel_size = 0.065 * escala_base * MEDIDAS.get(base, 1.0)
	_poner(cuadros[0])
	sprite.scale = Vector3(1.0, ESTIRAR, 1.0)
	var ancho_sombra = cuadros[0].get_width() * sprite.pixel_size * 0.78
	sombra.scale = Vector3(ancho_sombra, 1.0, ancho_sombra * 0.5)


## El borde de abajo del dibujo queda justo en el piso.
func activar_profundidad_3d(activa: bool = true):
	profundidad_3d = activa
	for c in capas_profundidad:
		if is_instance_valid(c):
			c.queue_free()
	capas_profundidad.clear()
	if not activa:
		sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		return
	# Con profundidad real 3D el sprite usa capas en Z para verse con grosor al girar.
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.double_sided = true
	var mitad = int(CAPAS_GROSOR / 2)
	for i in CAPAS_GROSOR:
		var off = i - mitad
		if off == 0:
			continue
		var capa = Sprite3D.new()
		capa.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		capa.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		capa.shaded = false
		capa.double_sided = true
		capa.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		capa.position = Vector3(0.0, 0.0, float(off) * SEPARACION_GROSOR)
		var factor = 0.86 if absi(off) == 1 else 0.74
		capa.modulate = Color(sprite.modulate.r * factor, sprite.modulate.g * factor, sprite.modulate.b * factor, sprite.modulate.a)
		sprite.add_child(capa)
		capas_profundidad.append(capa)
	_sincronizar_capas()


func _sincronizar_capas():
	if not profundidad_3d or sprite == null or sprite.texture == null:
		return
	var mitad = int(CAPAS_GROSOR / 2)
	var idx = 0
	for i in CAPAS_GROSOR:
		var off = i - mitad
		if off == 0:
			continue
		if idx >= capas_profundidad.size():
			break
		var capa: Sprite3D = capas_profundidad[idx]
		idx += 1
		if not is_instance_valid(capa):
			continue
		capa.texture = sprite.texture
		capa.offset = sprite.offset
		capa.pixel_size = sprite.pixel_size
		capa.flip_h = sprite.flip_h
		var factor = 0.86 if absi(off) == 1 else 0.74
		capa.modulate = Color(sprite.modulate.r * factor, sprite.modulate.g * factor, sprite.modulate.b * factor, sprite.modulate.a)


func _poner(textura: Texture2D):
	sprite.texture = textura
	sprite.offset = Vector2(0.0, textura.get_height() / 2.0)
	_sincronizar_capas()


## Altura del personaje en el mundo.
func altura() -> float:
	return cuadros[0].get_height() * sprite.pixel_size * ESTIRAR


## Reproduce una secuencia una sola vez y luego regresa al sprite actual.
func animar_una_vez(base):
	una_vez = _cargar(base)
	reloj_anim = 0.0
	if una_vez.size() > 0:
		_poner(una_vez[0])


func _cargar(base) -> Array:
	var lista = []
	while ResourceLoader.exists("res://assets/sprites/%s_%d.png" % [base, lista.size()]):
		lista.append(load("res://assets/sprites/%s_%d.png" % [base, lista.size()]))
	return lista


func _crear_sombra():
	sombra = MeshInstance3D.new()
	var redonda = CylinderMesh.new()
	redonda.top_radius = 0.5
	redonda.bottom_radius = 0.5
	redonda.height = 0.002
	redonda.radial_segments = 16
	redonda.rings = 1
	sombra.mesh = redonda
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0, 0, 0, 0.3)
	sombra.material_override = mat
	sombra.position.y = 0.045
	add_child(sombra)


func colocar(p: Vector2):
	position = Vector3(p.x, position.y, p.y) if position.y > 0.0 else Vector3(p.x, 0.0, p.y)


func punto() -> Vector2:
	return Vector2(position.x, position.z)


func mirar(direccion_x):
	if absf(direccion_x) > 0.05:
		sprite.flip_h = direccion_x < 0.0
		_sincronizar_capas()


func tenir(color: Color):
	sprite.modulate = color
	_sincronizar_capas()


# ------------------------------------------------------------ gestos
## Hace un gesto. "" o "normal" es el brinquito de quien está hablando.
func gesto(cara: String = ""):
	_quieto_de_gestos()
	if cara != "" and cara != "normal":
		_mostrar_globo(cara, 1.8)
	animacion_gesto = create_tween()
	var t = animacion_gesto
	match cara:
		"feliz":
			for i in 2:
				t.tween_property(self, "salto", 0.42, 0.12)
				t.tween_property(self, "salto", 0.0, 0.12)
		"sorpresa":
			t.tween_property(self, "aplaste", Vector2(1.15, 0.85), 0.07)
			t.tween_property(self, "aplaste", Vector2(0.9, 1.12), 0.08)
			t.parallel().tween_property(self, "salto", 0.55, 0.14)
			t.tween_property(self, "salto", 0.0, 0.14)
			t.parallel().tween_property(self, "aplaste", Vector2.ONE, 0.14)
		"enojado":
			for i in 5:
				t.tween_property(self, "temblor", 0.09, 0.035)
				t.tween_property(self, "temblor", -0.09, 0.035)
			t.tween_property(self, "temblor", 0.0, 0.035)
		"nervioso":
			for i in 8:
				t.tween_property(self, "temblor", 0.035, 0.03)
				t.tween_property(self, "temblor", -0.035, 0.03)
			t.tween_property(self, "temblor", 0.0, 0.03)
		"triste":
			t.tween_property(self, "aplaste", Vector2(1.08, 0.86), 0.45)
			t.tween_interval(0.8)
			t.tween_property(self, "aplaste", Vector2.ONE, 0.4)
		"duda":
			t.tween_property(self, "giro", 0.22, 0.2)
			t.tween_interval(0.7)
			t.tween_property(self, "giro", 0.0, 0.2)
		"amor":
			for i in 2:
				t.tween_property(self, "giro", 0.14, 0.2)
				t.tween_property(self, "giro", -0.14, 0.2)
			t.tween_property(self, "giro", 0.0, 0.15)
		_:
			t.tween_property(self, "salto", 0.2, 0.09)
			t.tween_property(self, "salto", 0.0, 0.11)


func gesticulando() -> bool:
	return animacion_gesto != null and animacion_gesto.is_running()


func _quieto_de_gestos():
	if animacion_gesto != null:
		animacion_gesto.kill()
		animacion_gesto = null
	salto = 0.0
	temblor = 0.0
	giro = 0.0
	aplaste = Vector2.ONE


## Globito sobre la cabeza que se queda puesto hasta llamar marcar("").
func marcar(nombre: String):
	if nombre == globo_fijo:
		return
	globo_fijo = nombre
	_quitar_globo()
	if nombre != "":
		_mostrar_globo(nombre, 0.0)


func _quitar_globo():
	if globo != null and is_instance_valid(globo):
		globo.queue_free()
	globo = null


## segundos = 0: no se quita solo.
func _mostrar_globo(nombre, segundos):
	var ruta = "%s/%s.png" % [GLOBOS, nombre]
	if not ResourceLoader.exists(ruta):
		return
	_quitar_globo()
	globo = Sprite3D.new()
	globo.texture = load(ruta)
	globo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	globo.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	globo.shaded = false
	globo.no_depth_test = true
	globo.render_priority = 5
	globo.pixel_size = 0.06
	globo.position = Vector3(0.0, altura() + 0.35, 0.0)
	add_child(globo)
	if segundos > 0.0:
		var t = globo.create_tween()
		t.tween_interval(segundos)
		t.tween_callback(globo.queue_free)


func _process(delta):
	if cuadros.size() == 0:
		return
	reloj_anim += delta
	# Rebote al caminar y respiración suave al estar quieto.
	var paso_alto = 0.0
	var respiro = 1.0
	if andando and cuadros.size() > 1:
		paso_alto = absf(sin(reloj_anim * 7.0 * PI)) * 0.07
	elif cuadros.size() > 1:
		respiro = 1.0 + sin(reloj_anim * 2.6) * 0.015
	sprite.position = Vector3(temblor, salto + paso_alto, 0.0)
	sprite.rotation = Vector3(0.0, 0.0, giro)
	sprite.scale = Vector3(aplaste.x, ESTIRAR * aplaste.y * respiro, 1.0)
	if una_vez.size() > 0:
		var paso = int(reloj_anim * 14.0)
		if paso < una_vez.size():
			_poner(una_vez[paso])
			return
		una_vez = []
	if andando and cuadros.size() > 1:
		_poner(cuadros[int(reloj_anim * 7.0) % cuadros.size()])
	elif quietos.size() > 0:
		_poner(quietos[int(reloj_anim * 3.0) % quietos.size()])
	else:
		_poner(cuadros[0])
