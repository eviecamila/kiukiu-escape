extends "res://scripts/mundo/nivel.gd"
## Cap. 6, puzzle de Camila (sigilo): junta a Kiu, una gallina inmóvil y una gallina
## común, y llévalas de forma oculta a la oficina de Pepe.
## La nota y el ave van al inventario. Los empleados miran hacia donde caminan.

const Vigia = preload("res://scripts/mundo/vigia.gd")
const OFICINA = Rect2(0.4, 10.8, 3.2, 2.8)
const LUGARES = [Vector2(3.0, 1.5), Vector2(20.0, 1.8), Vector2(20.0, 12.0)]
const RECORRIDOS = [[Vector2(4.0, 7.9), Vector2(13.0, 7.9)],
	[Vector2(12.8, 1.2), Vector2(12.8, 12.4)], [Vector2(19.6, 3.6), Vector2(19.6, 9.8)]]
## Qué tan lejos ven los empleados, y cuántas aves caben a la vez en el inventario.
const VISION = 3.2
const AVES_A_LA_VEZ = 1

var empleados = []
var aves = []
var nota
var pepe
## Aves que traes en el inventario.
var cargadas = []
var entregadas = []
var nota_leida = false
var lugar = 0


func construir():
	Sonido.tocar("sigilo")
	cuarto("piso_concreto", 22, 14)
	caja("heno", 5.0, 4.0, 3.0, 1.2, 1.4)
	caja("jaula", 10.0, 2.0, 1.4, 4.0, 1.0)
	caja("heno", 14.0, 7.0, 3.5, 1.2, 1.4)
	caja("jaula", 6.0, 9.0, 4.0, 1.4, 1.0)
	caja("madera", 17.0, 4.0, 1.4, 1.4, 1.2)
	zona(OFICINA.position.x, OFICINA.position.y, OFICINA.size.x, OFICINA.size.y, Color(0.4, 0.6, 1.0, 0.4))
	rotulo("Oficina de Pepe", 2.4, 2.0, 13.4)
	jugador = actor("camila", 2.0, 12.2)
	pepe = actor("pepe", 5.6, 13.2)
	pepe.visible = false
	hud.inventario.activar()

	nota_leida = bool(Game.punto_control.get("nota", false))
	entregadas = Game.punto_control.get("entregadas", []).duplicate()
	lugar = int(Game.punto_control.get("lugar", randi() % LUGARES.size()))

	# La nota está donde está Kiu (el de cresta larga y roja).
	var posicion_kiu = randi() % 3
	var separacion = [Vector2(-1.1, 0.5), Vector2(0.0, 0.9), Vector2(1.1, 0.5)]
	for i in LUGARES.size():
		for j in separacion.size():
			var p = LUGARES[i] + separacion[j]
			if i == lugar and j == posicion_kiu:
				if not entregadas.has("kiu"):
					_ave("kiu%d" % Game.skin, "kiu", p)
			else:
				_ave("gallo", "gallo", p)
	for p in [Vector2(8.0, 7.0), Vector2(11.9, 11.6), Vector2(16.0, 2.5)]:
		_ave("gallina", "comun", p)
	for p in [Vector2(12.2, 4.0), Vector2(4.0, 6.6)]:
		_ave("ave_caida", "caida", p)
	nota = actor("nota", LUGARES[lugar].x, LUGARES[lugar].y - 0.6, 0.7)
	nota.datos = {"tipo": "nota"}
	if nota_leida:
		nota.visible = false
		hud.inventario.poner("nota", "nota_0")
	for i in entregadas.size():
		_dejar_en_oficina(actor(_dibujo(entregadas[i]), 0.0, 0.0), i)

	for i in RECORRIDOS.size():
		_empleado(i)

	_objetivo()
	if Game.punto_control.has("lugar"):
		return
	_intro()


func _intro():
	await hablar(T.CAP6_INTRO)


func _dibujo(tipo) -> String:
	return {"kiu": "kiu%d" % Game.skin, "comun": "gallina", "caida": "ave_caida"}[tipo]


func _ave(base, tipo, p: Vector2):
	var ave = actor(base, p.x, p.y)
	ave.datos = {"tipo": tipo}
	aves.append(ave)


func _empleado(numero):
	var recorrido = RECORRIDOS[numero]
	var empleado = actor("empleado", recorrido[0].x, recorrido[0].y)
	var dicho = T.GUARDIAS_CAP6[numero % T.GUARDIAS_CAP6.size()]
	var vigia = Vigia.new()
	add_child(vigia)
	vigia.preparar(self, empleado, {"recorrido": recorrido, "radio": VISION, "persigue": false})
	empleado.datos = {"tipo": "empleado", "vigia": vigia, "nombre": dicho["nombre"],
		"lineas": dicho["lineas"], "id": "empleado%d" % numero}
	empleados.append(empleado)


func _objetivo():
	var faltan = PackedStringArray()
	if not entregadas.has("kiu"):
		faltan.append("Kiu (cresta larga y roja)" if nota_leida else "Kiu (busca la nota)")
	if not entregadas.has("caida"):
		faltan.append("gallina inmóvil (cresta rosa)")
	if not entregadas.has("comun"):
		faltan.append("gallina común")
	hud.objetivo("A la oficina sin que te vean: " + ", ".join(faltan))


func actualizar(delta):
	var p = jugador.punto()
	var a_escondidas = not cargadas.is_empty() and not OFICINA.has_point(p)
	for e in empleados:
		if e.datos["vigia"].actualizar(delta, p, a_escondidas) == "visto":
			loss(T.CAP6_VISTA)
			return
	if not cargadas.is_empty() and OFICINA.has_point(p):
		_entregar()
		return
	var cosa = _cercano()
	if cosa == null:
		hud.pista("")
		return
	match cosa.datos["tipo"]:
		"nota":
			hud.pista("[Acción] Leer la nota")
		"empleado":
			hud.pista("[Acción] Hablar con %s" % cosa.datos["nombre"])
		_:
			hud.pista("[Acción] Tomar ave" if cargadas.size() < AVES_A_LA_VEZ else "Una a la vez")


func al_actuar():
	var cosa = _cercano()
	if cosa == null:
		return
	var tipo = cosa.datos["tipo"]
	if tipo == "nota":
		_leer_nota()
	elif tipo == "empleado":
		_platicar(cosa)
	elif cargadas.size() >= AVES_A_LA_VEZ:
		hud.aviso("Una a la vez: primero deja esa en la oficina")
	elif tipo == "gallo":
		hud.aviso("No es Kiu")
	elif entregadas.has(tipo):
		hud.aviso("Ya hay una así en la oficina")
	else:
		cargadas.append(cosa)
		aves.erase(cosa)
		cosa.visible = false
		hud.inventario.poner(tipo, _dibujo(tipo) + "_0")
		hud.aviso("Al inventario")
		Sonido.efecto("recoger")


func _leer_nota():
	nota.visible = false
	hud.inventario.poner("nota", "nota_0")
	Sonido.efecto("mensaje")
	var primera = not nota_leida
	nota_leida = true
	await hablar([["Nota", T.NOTA_KIU]])
	if primera:
		_guardar_punto()
		_objetivo()


## Cada línea es un cuadro aparte, en la misma caja de diálogo.
## "lineas" (en textos.gd) puede ser una lista o un guion con preguntas.
func _platicar(empleado):
	empleado.datos["vigia"].voltear(jugador.punto())
	reparto[Sonido.clave_voz(empleado.datos["nombre"])] = empleado
	var dichas = empleado.datos["lineas"]
	var texto = dichas if dichas is String else "\n".join(PackedStringArray(dichas))
	hud.pista("")
	await platicar(Guion.leer(texto, empleado.datos["nombre"]), "empleado", empleado.datos["id"])


func _entregar():
	var ave = cargadas.pop_back()
	var tipo = ave.datos["tipo"]
	hud.inventario.quitar(tipo)
	entregadas.append(tipo)
	ave.visible = true
	_dejar_en_oficina(ave, entregadas.size() - 1)
	Sonido.efecto("ok")
	_objetivo()
	if entregadas.size() >= 3:
		_final()
	else:
		_guardar_punto()


func _dejar_en_oficina(ave, numero):
	ave.colocar(OFICINA.position + Vector2(0.6 + 0.9 * numero, 0.6))


func _guardar_punto():
	checkpoint({"nota": nota_leida, "lugar": lugar, "entregadas": entregadas})


func _final():
	terminado = true
	hud.pista("")
	hud.objetivo("")
	for e in empleados:
		e.datos["vigia"].visible = false
		e.marcar("")
	await escena([
		{"camara": pepe, "entra": pepe, "desde": Vector2(5.6, 13.2), "hasta": Vector2(2.8, 12.6)},
		{"cara": pepe},
		{"dice": T.CAP6_OFICINA[0]},
	])
	ganar()


## Lo más cercano: la nota, un ave o un empleado que tenga algo que decir.
func _cercano():
	var mejor = null
	var distancia = 1.1
	var candidatos = aves.duplicate()
	if nota.visible:
		candidatos.append(nota)
	for cosa in candidatos:
		var d = jugador.punto().distance_to(cosa.punto())
		if d < distancia:
			distancia = d
			mejor = cosa
	if mejor == null and cargadas.is_empty():
		distancia = 1.4
		for e in empleados:
			var d = jugador.punto().distance_to(e.punto())
			if d < distancia and not e.datos["lineas"].is_empty():
				distancia = d
				mejor = e
	return mejor
