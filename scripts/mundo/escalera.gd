extends Node3D
## Una escalera con volumen. La que sube son escalones que van del frente hacia el
## fondo; la que baja es un hueco en el piso con barandal.
## Uso: add_child y preparar(sitio, sube). "sitio" son las casillas que ocupa (x, z).

const ESCALONES = 5
## Altura del pasamanos sobre cada escalón.
const ALTO_MANO = 0.5
const CONTRAHUELLA = Color(0.55, 0.55, 0.55)
const FILO = Color(0.86, 0.66, 0.45)
const HUECO = Color(0.08, 0.05, 0.09)


func preparar(sitio: Rect2, sube: bool):
	var x0 = sitio.position.x + 0.07
	var w = sitio.size.x - 0.14
	var z1 = sitio.end.y - 0.07
	var d = sitio.size.y - 0.14
	if sube:
		var paso = d / ESCALONES
		for i in ESCALONES:
			var h = 0.28 * (i + 1)
			var z = z1 - paso * (i + 1)
			_bloque(Vector3(x0, 0.0, z), Vector3(w, h, paso), CONTRAHUELLA, true)
			# La huella (donde se pisa) va clara, para que se note cada escalón.
			_bloque(Vector3(x0, h, z + 0.05), Vector3(w, 0.05, paso - 0.05), FILO, false)
		_pasamanos(x0, x0 + w, z1, z1 - d)
		return
	var z0 = z1 - d
	_bloque(Vector3(x0, 0.01, z0), Vector3(w, 0.02, d), HUECO, false)
	for i in ESCALONES - 1:
		var luz = 1.0 - i * 0.23
		var z = z1 - d * (i + 1) / ESCALONES
		_bloque(Vector3(x0 + 0.1, 0.035, z), Vector3(w - 0.2, 0.015, d / (ESCALONES * 2.0)),
			Color(FILO.r * luz, FILO.g * luz, FILO.b * luz), false)
	# Barandal en los lados y al fondo; el frente queda abierto.
	for x in [x0, x0 + w - 0.09]:
		_bloque(Vector3(x, 0.58, z0), Vector3(0.09, 0.08, d), Color.WHITE, true)
		for z in [z0, z1 - 0.09]:
			_bloque(Vector3(x, 0.0, z), Vector3(0.09, 0.66, 0.09), Color.WHITE, true)
	_bloque(Vector3(x0, 0.58, z0), Vector3(w, 0.08, 0.09), Color.WHITE, true)


## Dos pasamanos inclinados, uno a cada lado, con un poste abajo y otro arriba.
func _pasamanos(izq, der, frente, fondo):
	var abajo = Vector2(frente - 0.06, 0.28 + ALTO_MANO)
	var arriba = Vector2(fondo + 0.06, 0.28 * ESCALONES + ALTO_MANO)
	var corre = abajo.x - arriba.x
	var sube = arriba.y - abajo.y
	for x in [izq - 0.02, der - 0.06]:
		_bloque(Vector3(x, 0.0, abajo.x - 0.04), Vector3(0.08, abajo.y, 0.08), Color.WHITE, true)
		_bloque(Vector3(x, 0.0, arriba.x - 0.04), Vector3(0.08, arriba.y, 0.08), Color.WHITE, true)
		var barra = _bloque(Vector3(x, (abajo.y + arriba.y) / 2.0 - 0.04, (abajo.x + arriba.x) / 2.0
			- sqrt(corre * corre + sube * sube) / 2.0),
			Vector3(0.08, 0.08, sqrt(corre * corre + sube * sube)), Color.WHITE, true)
		barra.rotation.x = atan2(sube, corre)


func _bloque(esquina: Vector3, tam: Vector3, tinte: Color, con_madera: bool):
	var cubo = BoxMesh.new()
	cubo.size = tam
	var mat = StandardMaterial3D.new()
	if con_madera:
		mat.albedo_texture = load("res://assets/sprites/madera.png")
		mat.uv1_scale = Vector3(3, 2, 1)
	mat.albedo_color = tinte
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var malla = MeshInstance3D.new()
	malla.mesh = cubo
	malla.material_override = mat
	malla.position = esquina + tam / 2.0
	add_child(malla)
	return malla
