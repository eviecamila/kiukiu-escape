extends RefCounted
## Casetas de los niveles de la historia: dónde están y qué hay adentro.
## El interior se diseña en el editor (botón "Casetas de la historia") y queda en
## mapas/historia/<id>.json. Sin archivo, es un cuarto vacío con su salida.

const Formato = preload("res://scripts/mapas/formato.gd")

## "pantalla": en qué nivel está (ver main.gd). "lugar": dónde queda su puerta.
const CASETAS = [
	{"id": "camino_1", "pantalla": "reloj", "nombre": "Camino - caseta izquierda",
		"lugar": Vector2(5.0, 0.0)},
	{"id": "camino_2", "pantalla": "reloj", "nombre": "Camino - caseta derecha",
		"lugar": Vector2(16.5, 0.0)},
]


static func de_pantalla(pantalla) -> Array:
	var lista = []
	for caseta in CASETAS:
		if caseta["pantalla"] == pantalla:
			lista.append(caseta)
	return lista


static func nombre_de(id) -> String:
	for caseta in CASETAS:
		if caseta["id"] == id:
			return caseta["nombre"]
	return id


static func _ruta(carpeta, id) -> String:
	return "%s/historia/%s.json" % [carpeta, id]


## Donde guarda el editor.
static func ruta_de_guardado(id) -> String:
	return _ruta(Formato.carpeta_de_guardado(), id)


## El archivo de esa caseta ("" si todavía no la diseñas).
static func ruta_actual(id) -> String:
	for carpeta in [Formato.CARPETA_USUARIO, Formato.CARPETA_PROYECTO]:
		var ruta = _ruta(carpeta, id)
		if FileAccess.file_exists(ruta):
			return ruta
	return ""


static func interior(id) -> Dictionary:
	var ruta = ruta_actual(id)
	if ruta != "":
		var guardado = Formato.leer(ruta)
		if not guardado.is_empty():
			return guardado
	var vacio = Formato.interior_nuevo("sala")
	vacio["nombre"] = nombre_de(id)
	return vacio
