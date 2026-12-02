extends "res://scripts/mundo/nivel.gd"
## Cap. 5: conexión.
## Fases: 1 leer la nota, 2 sacar gallos, 3 enseñarle la nota a Pepe, 4 hoja para Kiu.
## La nota, los gallos y la hoja con pluma van al inventario. La hoja se puede
## guardar desde antes, aunque todavía no toque usarla.

const DESCARTE = Rect2(2.0, 1.0, 3.2, 1.4)
const JAULA_KIU = Rect2(11.0, 1.0, 2.4, 1.4)
const MESA = Rect2(1.0, 6.4, 1.8, 1.0)
const SALIDA = Rect2(6.5, 10.2, 3.0, 1.7)
const TOTAL_GALLOS = 3
const SEGUNDOS_PEPE = 12.0

var fase = 1
var nota
var hoja
var kiu
var pepe = null
var gallos = []
## El gallo que traes en el inventario (uno por uno).
var cargando = null
var con_hoja = false
var sacados = 0
var tiempo = 0.0


func construir():
	Sonido.tocar("granja")
	cuarto("piso_tierra", 16, 12)
	_mueble("jaula", DESCARTE, 0.45, "Jaula de descarte")
	_mueble("jaula", JAULA_KIU, 0.45, "Jaula de Kiu")
	_mueble("madera", MESA, 0.5, "Hoja y pluma")
	zona(SALIDA.position.x, SALIDA.position.y, SALIDA.size.x, SALIDA.size.y, Color(0.3, 1.0, 0.5, 0.4))
	rotulo("Salida", 8.0, 1.6, 11.6)
	kiu = actor("kiu%d" % Game.skin, 12.2, 1.8)
	kiu.position.y = 0.45
	hoja = actor("hoja", 1.9, 6.9, 0.8)
	hoja.position.y = 0.5
	nota = actor("nota", 12.2, 3.1, 0.7)
	jugador = actor("camila", 8.0, 9.0)
	hud.inventario.activar()

	var guardada = int(Game.punto_control.get("fase", 1))
	if guardada < 3:
		fase = 1
		for i in TOTAL_GALLOS:
			var gallo = actor("gallo", 2.5 + i * 1.1, 1.8)
			gallo.position.y = 0.45
			gallos.append(gallo)
		_intro()
	else:
		nota.visible = false
		hud.inventario.poner("nota", "nota_0")
		if bool(Game.punto_control.get("hoja", false)):
			_guardar_hoja()
		sacados = TOTAL_GALLOS
		if guardada == 3:
			_llega_pepe()
		else:
			fase = 4
			pepe = actor("pepe", 13.0, 8.0)
			hud.objetivo("Lleva hoja y pluma a Kiu.")


func _mueble(textura, area: Rect2, alto, titulo):
	caja(textura, area.position.x, area.position.y, area.size.x, area.size.y, alto)
	var centro = area.get_center()
	rotulo(titulo, centro.x, 2.0, centro.y)


## Las caras y entradas de las escenas son provisionales: cámbialas a tu gusto.
func _intro():
	jugador.visible = false
	await escena([
		{"camara": kiu, "cara": kiu},
		{"dice": T.CAP5_INTRO[0]},
		{"camara": jugador, "entra": jugador, "desde": Vector2(8.0, 11.7), "hasta": Vector2(8.0, 9.0)},
		{"dice": T.CAP5_INTRO[1]},
	])
	hud.objetivo("Revisa abajo de la jaula de Kiu.")


func actualizar(delta):
	if fase == 3:
		tiempo -= delta
		hud.orden("¡Enséñale la nota a Pepe!", tiempo / SEGUNDOS_PEPE)
		if tiempo <= 0.0:
			loss(T.CAP5_ERROR)
			return
	hud.pista(_pista_actual())


func _pista_actual() -> String:
	if fase == 1 and cerca(jugador, nota.punto()):
		return "[Acción] Leer la nota"
	if fase == 2:
		if cargando == null and _junto_a(DESCARTE) and not gallos.is_empty():
			return "[Acción] Tomar un gallo"
		if cargando != null and SALIDA.has_point(jugador.punto()):
			return "[Acción] Sacar al gallo"
		if cargando != null and _junto_a(DESCARTE):
			return "Uno por uno"
	if fase == 3 and cerca(jugador, pepe.punto(), 1.3):
		return "[Acción] Mostrarle la nota"
	if not con_hoja and _junto_a(MESA):
		return "[Acción] Guardar hoja y pluma"
	if fase == 4 and con_hoja and _junto_a(JAULA_KIU):
		return "[Acción] Dárselas a Kiu"
	return ""


func al_actuar():
	if fase == 1 and cerca(jugador, nota.punto()):
		_leer_nota()
	elif fase == 2 and cargando == null and _junto_a(DESCARTE) and not gallos.is_empty():
		cargando = gallos.pop_back()
		cargando.visible = false
		hud.inventario.poner("gallo", "gallo_0")
		hud.aviso("Gallo al inventario")
		Sonido.efecto("recoger")
	elif fase == 2 and cargando != null and SALIDA.has_point(jugador.punto()):
		_sacar_gallo()
	elif fase == 3 and cerca(jugador, pepe.punto(), 1.3):
		_dar_nota()
	elif not con_hoja and _junto_a(MESA):
		_guardar_hoja()
		hud.aviso("Hoja y pluma al inventario")
		Sonido.efecto("recoger")
	elif fase == 4 and con_hoja and _junto_a(JAULA_KIU):
		_escribir()


func _guardar_hoja():
	con_hoja = true
	hoja.visible = false
	hud.inventario.poner("hoja", "hoja_0")


func _leer_nota():
	fase = 2
	nota.visible = false
	hud.inventario.poner("nota", "nota_0")
	Sonido.efecto("mensaje")
	await hablar([["Nota", T.NOTA_KIU]])
	_objetivo_gallos()


func _objetivo_gallos():
	hud.objetivo("Saca a los gallos por la salida, uno por uno (%d/%d)." % [sacados, TOTAL_GALLOS])


func _sacar_gallo():
	# Sale por la puerta: se quita del inventario.
	cargando = null
	hud.inventario.quitar("gallo")
	sacados += 1
	Sonido.efecto("ok")
	_objetivo_gallos()
	if sacados >= TOTAL_GALLOS:
		checkpoint({"fase": 3, "hoja": con_hoja})
		_llega_pepe()


func _llega_pepe():
	fase = 3
	tiempo = SEGUNDOS_PEPE
	pepe = actor("pepe", 13.0, 8.0)
	Sonido.efecto("alerta")
	await escena([
		{"camara": pepe, "entra": pepe, "desde": Vector2(15.4, 11.2), "hasta": Vector2(13.0, 8.0)},
		{"cara": pepe, "como": "sorpresa"},
		{"dice": T.CAP5_PEPE[0]},
		{"cara": pepe, "como": "enojado"},
		{"cara": jugador, "como": "nervioso"},
		{"dice": T.CAP5_PEPE[1]},
	])
	hud.objetivo("¡Rápido! Llévale la nota a Pepe.")


func _dar_nota():
	fase = 4
	hud.quitar_orden()
	hud.pista("")
	await escena([
		{"dice": ["Nota", T.NOTA_KIU]},
		{"cara": pepe, "como": "feliz"},
		{"dice": ["Narración", T.CAP5_RISA]},
	])
	checkpoint({"fase": 4, "hoja": con_hoja})
	hud.objetivo("Lleva hoja y pluma a Kiu.")


func _escribir():
	terminado = true
	hud.pista("")
	hud.objetivo("")
	bloqueado = true
	hud.inventario.quitar("hoja")
	var respuesta = await hud.dialogo.preguntar("Narración", T.CAP5_PREGUNTA, T.CAP5_OPCIONES)
	if respuesta == 0:
		Game.obedeciste += 1
	else:
		Game.desacataste += 1
	await escena([
		{"camara": kiu, "cara": kiu, "como": "triste"},
		{"dice": T.CAP5_CIERRE[0]},
		{"camara": pepe, "camina": pepe, "hasta": Vector2(10.4, 3.5)},
		{"cara": pepe, "como": "sorpresa"},
		{"dice": T.CAP5_CIERRE[1]},
		{"cara": pepe},
		{"dice": T.CAP5_CIERRE[2]},
	])
	ganar()


func _junto_a(area: Rect2) -> bool:
	return area.grow(1.0).has_point(jugador.punto())
