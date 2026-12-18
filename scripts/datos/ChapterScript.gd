extends RefCounted
## Guardado, lectura y parser del lenguaje de chapters para Kiu Kiu's Escape.
## Ejemplo:
##   code lvl_0
##   load_map("map_2,5D")
##   title("Isla Cozumel")
##   subtitle("Aguas claras")
##   gallinas(3)
##   transport("barco")
##   lado_b(true)

const Formato = preload("res://scripts/mapas/formato.gd")
const CARPETA = "user://chapters"


static func _asegurar_carpeta() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CARPETA))


static func ruta_de(id_chapter: String) -> String:
	return "%s/%s.json" % [CARPETA, id_chapter.strip_edges().to_lower()]


static func guardar(id_chapter: String, codigo: String) -> bool:
	_asegurar_carpeta()
	var parsed := parsear(codigo)
	var data := {
		"id": id_chapter,
		"codigo": codigo,
		"datos": parsed["datos"],
	}
	var f := FileAccess.open(ruta_de(id_chapter), FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	return true


static func cargar(id_chapter: String) -> Dictionary:
	var ruta := ruta_de(id_chapter)
	if not FileAccess.file_exists(ruta):
		return {}
	var txt := FileAccess.get_file_as_string(ruta)
	var obj = JSON.parse_string(txt)
	if not (obj is Dictionary):
		return {}
	var codigo := str(obj.get("codigo", ""))
	var parsed := parsear(codigo)
	return {
		"id": id_chapter,
		"codigo": codigo,
		"datos": parsed["datos"],
		"errores": parsed["errores"],
	}


static func existe(id_chapter: String) -> bool:
	return FileAccess.file_exists(ruta_de(id_chapter))


## Busca un mapa guardado por nombre o por archivo (sin distinguir mayúsculas).
static func buscar_mapa(nombre_o_archivo: String) -> Dictionary:
	var buscado := nombre_o_archivo.strip_edges().to_lower()
	if buscado == "":
		return {}
	var lista := Formato.listar()
	for entrada in lista:
		var m: Dictionary = entrada["mapa"]
		var nom := str(m.get("nombre", "")).strip_edges().to_lower()
		var ruta := str(entrada.get("ruta", "")).get_file().get_basename().to_lower()
		if nom == buscado or ruta == buscado:
			return entrada
	return {}


## Parsea líneas de un script de chapter. Regresa {"datos": Dictionary, "errores": Array[String]}.
static func parsear(codigo: String) -> Dictionary:
	var datos := {
		"code": "",
		"load_map": "",
		"title": "",
		"subtitle": "",
		"gallinas": -1,
		"transport": "",
		"lado_b": false,
		"tiene_lado_b": false,
		"unlock_if": "",
	}
	var errores: Array[String] = []
	var rx_func := RegEx.new()
	rx_func.compile("^([a-zA-Z_][a-zA-Z0-9_]*)\\s*\\((.*)\\)$")

	var lineas := codigo.split("\n")
	for i in lineas.size():
		var limpia := lineas[i].strip_edges()
		if limpia == "" or limpia.begins_with("#") or limpia.begins_with("//"):
			continue
		if limpia.begins_with("code "):
			datos["code"] = limpia.substr(5).strip_edges()
			continue
		var m := rx_func.search(limpia)
		if m == null:
			errores.append("Línea %d: comando no reconocido -> %s" % [i + 1, limpia])
			continue
		var fn := m.get_string(1).to_lower()
		var arg := m.get_string(2).strip_edges()
		# Quita comillas externas si vienen.
		if (arg.begins_with('"') and arg.ends_with('"')) or (arg.begins_with("'") and arg.ends_with("'")):
			arg = arg.substr(1, arg.length() - 2)
		match fn:
			"load_map":
				datos["load_map"] = arg
			"title":
				datos["title"] = arg
			"subtitle":
				datos["subtitle"] = arg
			"gallinas":
				if arg.is_valid_int():
					datos["gallinas"] = int(arg)
				else:
					errores.append("Línea %d: gallinas() pide un número entero." % (i + 1))
			"transport":
				var t := arg.to_lower()
				if ["barco", "troca", "avion", "tren", "ninguno"].has(t):
					datos["transport"] = t
				else:
					errores.append("Línea %d: transporte inválido (%s). Usa: barco, troca, avion, tren, ninguno." % [i + 1, arg])
			"lado_b":
				datos["lado_b"] = arg.to_lower() in ["true", "1", "si", "sí"]
				datos["tiene_lado_b"] = true
			"unlock_if":
				datos["unlock_if"] = arg
			_:
				errores.append("Línea %d: función desconocida '%s()'." % [i + 1, fn])

	return {"datos": datos, "errores": errores}
