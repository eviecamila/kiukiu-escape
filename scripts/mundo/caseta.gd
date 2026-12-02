extends Node3D
## La caseta con volumen, armada con las caras de tu dibujo (assets/sprites/caseta_*.png,
## que salen de caseta_0.png con herramientas/gen_v7.py). La puerta mira hacia la cámara.
## Uso: add_child y preparar(sitio, alto). "sitio" son las casillas que ocupa (x, z).

## Forma del frente, igual que en el dibujo: a qué altura empieza el techo y qué
## tanto del ancho se va en cada inclinación.
const ALERO = 0.6
const CUMBRERA = 0.34
## Lo que el techo se sale por el frente y los lados.
const SALIENTE = 0.1
## Qué tan transparente se pone cuando alguien queda detrás.
const VELO = 0.35

var area = Rect2()
var alto = 4.0
## [material, transparencia normal, color normal] de cada cara.
var caras = []
var translucida = false


func preparar(sitio: Rect2, altura):
	area = sitio
	alto = float(altura)
	var x0 = area.position.x + 0.03
	var x1 = area.end.x - 0.03
	var z0 = area.position.y + 0.03
	var z1 = area.end.y - 0.03
	var bajo = alto * ALERO
	var inclinado = (x1 - x0) * CUMBRERA
	# Frente y atrás: el dibujo completo (las esquinas son transparentes).
	for lado in [["caseta_atras", z0], ["caseta_frente", z1]]:
		var z = lado[1]
		_cara(lado[0], [Vector3(x0, alto, z), Vector3(x1, alto, z), Vector3(x1, 0.0, z),
			Vector3(x0, 0.0, z)], Vector2.ONE, Color.WHITE, true)
	# Costados: tus jaulas, repetidas a lo largo.
	var tramos = maxf(1.0, roundf((z1 - z0) / 1.5))
	for x in [x0, x1]:
		_cara("caseta_lado", [Vector3(x, bajo, z0), Vector3(x, bajo, z1), Vector3(x, 0.0, z1),
			Vector3(x, 0.0, z0)], Vector2(tramos, 1.0), Color(0.78, 0.78, 0.78), false)
	# Techo de lámina: una inclinación, un tramo plano y la otra inclinación.
	var baja = bajo - SALIENTE * (alto - bajo) / inclinado
	var cortes = [Vector2(x0 - SALIENTE, baja), Vector2(x0 + inclinado, alto),
		Vector2(x1 - inclinado, alto), Vector2(x1 + SALIENTE, baja)]
	var tonos = [Color(0.9, 0.9, 0.9), Color.WHITE, Color(0.72, 0.72, 0.72)]
	var adelante = z1 + SALIENTE
	var vueltas = maxf(1.0, roundf((adelante - z0) / 1.2))
	for i in 3:
		var a = cortes[i] + Vector2(0.0, 0.03)
		var b = cortes[i + 1] + Vector2(0.0, 0.03)
		_cara("caseta_techo", [Vector3(a.x, a.y, z0), Vector3(a.x, a.y, adelante),
			Vector3(b.x, b.y, adelante), Vector3(b.x, b.y, z0)], Vector2(vueltas, 1.0), tonos[i], false)


## esquinas: arriba izquierda, arriba derecha, abajo derecha, abajo izquierda.
func _cara(textura, esquinas: Array, repetir: Vector2, tinte: Color, recortada: bool):
	var puntas = [Vector2.ZERO, Vector2(repetir.x, 0.0), repetir, Vector2(0.0, repetir.y)]
	var armado = SurfaceTool.new()
	armado.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in [0, 1, 2, 0, 2, 3]:
		armado.set_uv(puntas[i])
		armado.add_vertex(esquinas[i])
	var mat = StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/sprites/%s.png" % textura)
	mat.albedo_color = tinte
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if recortada:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	var malla = MeshInstance3D.new()
	malla.mesh = armado.commit()
	malla.material_override = mat
	add_child(malla)
	caras.append([mat, mat.transparency, tinte])


## Si alguien queda detrás, la caseta se transparenta para que se vea.
func revisar_tapados(puntos: Array):
	var hay = false
	for p in puntos:
		if p.y < area.position.y and p.y > area.position.y - alto \
				and p.x > area.position.x - 0.7 and p.x < area.end.x + 0.7:
			hay = true
			break
	if hay == translucida:
		return
	translucida = hay
	for cara in caras:
		var mat = cara[0]
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if hay else cara[1]
		mat.albedo_color = Color(cara[2], VELO if hay else 1.0)
