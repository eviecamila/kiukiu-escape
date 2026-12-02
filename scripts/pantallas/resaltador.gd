extends SyntaxHighlighter
## Colores del editor de guiones (las reglas están en mapas/guion.gd).

const Guion = preload("res://scripts/mapas/guion.gd")
const NORMAL = Color("f4f1ff")
const OPCION = Color("ffd23f")
const FLECHA = Color("ff9f43")
const CONDICION = Color("6ec8ff")
const MARCA = Color("7ee08a")
const ETIQUETA = Color("ff8ad1")
const COMENTARIO = Color("8a82a8")
const CARA = Color("c3a6ff")


func _get_line_syntax_highlighting(numero: int) -> Dictionary:
	return colores(get_text_edit().get_line(numero))


## {columna: {"color": color desde ahí}}, con las columnas en orden.
static func colores(renglon: String) -> Dictionary:
	var corte = Guion.inicio_comentario(renglon)
	var parte = renglon
	if corte >= 0:
		parte = renglon.left(corte)
	var cuerpo = parte.strip_edges()
	var salida = {0: {"color": NORMAL}}
	if cuerpo.begins_with("->"):
		salida[0] = {"color": FLECHA}
	elif cuerpo.begins_with("=="):
		salida[0] = {"color": ETIQUETA}
	elif cuerpo.begins_with("+ "):
		salida[0] = {"color": MARCA}
	elif cuerpo.begins_with("? ") or Guion.es_opcion(cuerpo):
		var flecha = parte.rfind("->")
		if cuerpo.begins_with("? "):
			salida[0] = {"color": CONDICION}
		else:
			salida[0] = {"color": OPCION}
			var signo = parte.find(" ? ")
			if signo >= 0 and (flecha < 0 or signo < flecha):
				salida[signo + 1] = {"color": CONDICION}
		if flecha >= 0:
			salida[flecha] = {"color": FLECHA}
	elif cuerpo.begins_with("["):
		var fin = parte.find("]")
		if fin > 0:
			salida[0] = {"color": CARA}
			salida[fin + 1] = {"color": NORMAL}
	if corte >= 0:
		salida[corte] = {"color": COMENTARIO}
	return salida
