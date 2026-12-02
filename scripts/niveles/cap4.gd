extends "res://scripts/mundo/nivel.gd"
## Cap. 4: la inspección. Esconde a los 2 gallos y después a Kiu donde corresponde.
## Fases: 1 juntar gallos, 2 dejar los gallos, 3 esconder a Kiu.
## Lo que juntas va al inventario; aparece otra vez cuando lo dejas en un sitio.

const SITIOS = {
	"descarte": {"titulo": "Jaula de descarte", "textura": "jaula", "area": Rect2(1.0, 1.0, 3.0, 1.4)},
	"heno": {"titulo": "Pacas de heno", "textura": "heno", "area": Rect2(6.0, 1.0, 2.4, 1.4)},
	"huacal": {"titulo": "Huacal vacío", "textura": "madera", "area": Rect2(10.0, 1.0, 1.8, 1.4)},
	"gallinas": {"titulo": "Jaula repleta de gallinas", "textura": "jaula", "area": Rect2(13.5, 1.0, 3.4, 1.6)},
}
## Por donde entra y sale Pepe, y dónde se para.
const PUERTA = Vector2(17.4, 11.0)
const LUGAR_PEPE = Vector2(11.2, 9.0)

var fase = 1
var sueltos = []
## Gallos que traes en el inventario.
var guardados = []
var kiu = null
var pepe
var eleccion = -1
var escondite = ""


func construir():
	Sonido.tocar("granja")
	cuarto("piso_tierra", 18, 12)
	for id in SITIOS:
		var sitio = SITIOS[id]
		var area = sitio["area"]
		caja(sitio["textura"], area.position.x, area.position.y, area.size.x, area.size.y, 0.45)
		var centro = area.get_center()
		rotulo(sitio["titulo"], centro.x, 2.0, centro.y)
	for i in 4:
		var gallina = actor("gallina", 13.9 + i * 0.8, 1.5)
		gallina.position.y = 0.45
	jugador = actor("camila", 9.0, 9.5)
	pepe = actor("pepe", PUERTA.x, PUERTA.y)
	pepe.visible = false
	hud.inventario.activar()

	if int(Game.punto_control.get("fase", 1)) >= 3:
		eleccion = int(Game.punto_control.get("eleccion", 1))
		escondite = str(Game.punto_control.get("escondite", "heno"))
		_acomodar([actor("gallo", 0.0, 0.0), actor("gallo", 0.0, 0.0)], escondite)
		fase = 3
		_aparecer_kiu()
		_objetivo_kiu()
	else:
		sueltos = [actor("gallo", 4.0, 8.0), actor("gallo", 12.5, 6.0)]
		_intro()


## Las caras y entradas de las escenas son provisionales: cámbialas a tu gusto.
func _intro():
	await escena([
		{"camara": pepe, "entra": pepe, "desde": PUERTA, "hasta": LUGAR_PEPE},
		{"dice": T.CAP4_INTRO[0]},
		{"cara": pepe},
		{"dice": T.CAP4_INTRO[1]},
		{"camara": null, "sale": pepe, "hasta": PUERTA},
	])
	hud.objetivo("Junta los primeros 2 gallos.")


func actualizar(_delta):
	var texto = ""
	if fase == 1:
		if _gallo_cercano() != null:
			texto = "[Acción] Tomar gallo"
	elif fase == 2:
		var id = _sitio_cercano()
		if id != "":
			texto = "[Acción] Dejar gallos: " + SITIOS[id]["titulo"]
	elif fase == 3:
		if not hud.inventario.tiene("kiu"):
			if kiu.visible and cerca(jugador, kiu.punto()):
				texto = "[Acción] Tomar a Kiu"
		else:
			var id = _sitio_cercano()
			if id != "":
				texto = "[Acción] Esconder a Kiu: " + SITIOS[id]["titulo"]
	hud.pista(texto)


func al_actuar():
	if fase == 1:
		var gallo = _gallo_cercano()
		if gallo != null:
			sueltos.erase(gallo)
			guardados.append(gallo)
			gallo.visible = false
			hud.inventario.poner("gallo", "gallo_0")
			hud.aviso("Gallo al inventario")
			Sonido.efecto("recoger")
			if guardados.size() == 2:
				_decidir()
	elif fase == 2:
		var id = _sitio_cercano()
		if id == "":
			return
		if eleccion == 0 and id != "descarte":
			hud.aviso("Decidiste obedecer: van al descarte.")
		elif eleccion == 1 and id == "descarte":
			hud.aviso("Ahí no los estarías escondiendo.")
		else:
			_dejar_gallos(id)
	elif fase == 3:
		if not hud.inventario.tiene("kiu"):
			if kiu.visible and cerca(jugador, kiu.punto()):
				kiu.visible = false
				hud.inventario.poner("kiu", "kiu%d_0" % Game.skin)
				hud.aviso("Kiu al inventario")
				Sonido.efecto("cacareo")
		else:
			var id = _sitio_cercano()
			if id == "gallinas":
				_final()
			elif id != "":
				loss(T.CAP4_ERROR)


func _decidir():
	bloqueado = true
	hud.pista("")
	eleccion = await hud.dialogo.preguntar("Camila", T.CAP4_DECIDE, T.CAP4_OPCIONES)
	bloqueado = false
	fase = 2
	if eleccion == 0:
		Game.obedeciste += 1
		hud.objetivo("Obedecer: lleva los gallos a la jaula de descarte.")
	else:
		Game.desacataste += 1
		hud.objetivo("Desacatar: esconde los 2 gallos.")


func _dejar_gallos(id):
	escondite = id
	_acomodar(guardados, id)
	guardados = []
	hud.inventario.fijar("gallo", "gallo_0", 0)
	fase = 3
	Sonido.efecto("recoger")
	_aparecer_kiu()
	checkpoint({"fase": 3, "eleccion": eleccion, "escondite": escondite})
	_objetivo_kiu()


func _objetivo_kiu():
	hud.objetivo("Ahora Kiu: escóndelo donde pase desapercibido.")


func _aparecer_kiu():
	kiu = actor("kiu%d" % Game.skin, 5.0, 7.0)


func _final():
	terminado = true
	hud.inventario.fijar("kiu", "kiu%d_0" % Game.skin, 0)
	_acomodar([kiu], "gallinas")
	hud.pista("")
	hud.objetivo("")
	Sonido.efecto("ok")
	await escena([
		{"camara": pepe, "entra": pepe, "desde": PUERTA,
			"hasta": jugador.punto() + Vector2(1.8, 0.6)},
		{"cara": jugador, "como": "nervioso"},
		{"dice": T.CAP4_CIERRE[0]},
		{"cara": pepe, "como": "enojado"},
		{"cara": jugador, "como": "triste"},
		{"dice": T.CAP4_CIERRE[1]},
	])
	ganar()


func _acomodar(aves, id):
	var centro = SITIOS[id]["area"].get_center()
	for i in aves.size():
		aves[i].colocar(centro + Vector2(-0.6 + 1.2 * i, 0.4))
		aves[i].position.y = 0.45
		aves[i].visible = true


func _gallo_cercano():
	for gallo in sueltos:
		if cerca(jugador, gallo.punto()):
			return gallo
	return null


func _sitio_cercano() -> String:
	var p = jugador.punto()
	for id in SITIOS:
		if SITIOS[id]["area"].grow(1.0).has_point(p):
			return id
	return ""
