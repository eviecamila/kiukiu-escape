extends "res://scripts/ui/computadora.gd"
## Cuestionario de opción múltiple (de 1 a 4 opciones por pregunta). Las preguntas
## pueden ser las escritas en el editor o las del juego (opciones["banco"]).
## Se gana juntando las correctas pedidas; una fallada vuelve a salir al final.

const Banco = preload("res://scripts/preguntas_banco.gd")

## "" = las del editor; "preguntas", "sql" o "mate" = las del juego.
var fuente = ""
var necesarias = 2
var aciertos = 0
## Preguntas que faltan: [{"p", "ops", "bien"}]. La de ahorita está en "actual".
var cola = []
var actual = {}
## En qué lugar quedó cada opción: orden[botón] = opción.
var orden = []
var pregunta_lbl: Label
var avance_lbl: Label
var botones = []


func titulo() -> String:
	match opciones["banco"]:
		"mate":
			return "> PROBLEMAS DE MATEMÁTICAS"
		"sql":
			return "> CONSOLA SQL"
		"preguntas":
			return "> PREGUNTAS DE SEGURIDAD"
	return "> CUESTIONARIO"


func construir(col):
	avance_lbl = linea(col, "", 11)
	pregunta_lbl = linea(col, "", 12)
	pregunta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pregunta_lbl.custom_minimum_size = Vector2(420, 44)
	pregunta_lbl.add_theme_color_override("font_color", UI.TEXTO)
	for i in Compu.OPCIONES_MAXIMAS:
		var b = UI.boton("", _responder.bind(i), 11)
		b.custom_minimum_size = Vector2(420, 26)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(b)
		botones.append(b)


## Las preguntas del editor que sí se pueden contestar (sin lo que esté vacío).
func _propias() -> Array:
	var lista = []
	for dato in opciones["preguntas"]:
		var ops = []
		var bien = []
		for i in dato["ops"].size():
			if dato["ops"][i].strip_edges() == "":
				continue
			if dato["bien"].has(i):
				bien.append(ops.size())
			ops.append(dato["ops"][i])
		if dato["p"].strip_edges() != "" and not bien.is_empty():
			lista.append({"p": dato["p"], "ops": ops, "bien": bien})
	return lista


func generar():
	fuente = opciones["banco"]
	if fuente == "" and _propias().is_empty():
		fuente = "preguntas"


func reiniciar():
	if terminado:
		return
	aciertos = 0
	cola = []
	if fuente == "":
		cola = _propias()
		if opciones["orden"] == "azar":
			_revolver(cola)
		necesarias = cola.size()
		if opciones["pasar"] > 0:
			necesarias = mini(opciones["pasar"], cola.size())
	else:
		necesarias = clampi(dificultad, 2, 3)
		if opciones["pasar"] > 0:
			necesarias = opciones["pasar"]
		if fuente != "mate":
			var banco = Banco.SQL if fuente == "sql" else Banco.PREGUNTAS
			for dato in banco:
				# La correcta es siempre la primera del banco (aquí se revuelven).
				cola.append({"p": dato["p"], "ops": dato["ops"], "bien": [0]})
			_revolver(cola)
			necesarias = mini(necesarias, cola.size())
	_siguiente()


func al_abrir():
	ultimo = botones[0]


func _revolver(cosas: Array) -> Array:
	for i in cosas.size():
		var j = rng.randi_range(i, cosas.size() - 1)
		var guardada = cosas[i]
		cosas[i] = cosas[j]
		cosas[j] = guardada
	return cosas


func _siguiente():
	if fuente == "mate":
		actual = _problema()
	else:
		actual = cola.pop_front()
	orden = range(actual["ops"].size())
	if fuente != "" or opciones["revolver"]:
		_revolver(orden)
	pregunta_lbl.text = actual["p"]
	for i in botones.size():
		botones[i].visible = i < orden.size()
		if i < orden.size():
			botones[i].text = actual["ops"][orden[i]]
	avance_lbl.text = "Correctas: %d de %d" % [aciertos, necesarias]
	# Si el botón elegido ya no está, el foco regresa al primero.
	if ultimo != null and not ultimo.visible:
		ultimo = botones[0]
		if is_visible_in_tree():
			ultimo.grab_focus()


func _problema() -> Dictionary:
	var p = ""
	var bien = 0
	var otras = []
	match rng.randi_range(0, 3):
		0:
			var a = rng.randi_range(2, 12)
			var b = rng.randi_range(2, 9)
			var c = rng.randi_range(2, 9)
			p = "¿Cuánto es %d + %d × %d?" % [a, b, c]
			bien = a + b * c
			otras = [(a + b) * c, a + b + c]
		1:
			var x = rng.randi_range(2, 9)
			var m = rng.randi_range(2, 6)
			var n = rng.randi_range(1, 12)
			p = "Si %dx + %d = %d, ¿cuánto vale x?" % [m, n, m * x + n]
			bien = x
			otras = [x + 2, m * x]
		2:
			var jaulas = rng.randi_range(3, 12)
			var aves = rng.randi_range(4, 20)
			p = "Hay %d jaulas con %d gallinas cada una.\n¿Cuántas gallinas son?" % [jaulas, aves]
			bien = jaulas * aves
			otras = [jaulas + aves, jaulas * aves - aves]
		3:
			var por = [10, 20, 25, 50][rng.randi_range(0, 3)]
			var total = 20 * rng.randi_range(2, 10)
			p = "¿Cuánto es el %d%% de %d huevos?" % [por, total]
			bien = int(total * por / 100.0)
			otras = [total - bien, bien * 2]
	var ops = [str(bien)]
	for valor in otras:
		if ops.size() < 3 and not ops.has(str(valor)):
			ops.append(str(valor))
	var extra = 1
	while ops.size() < 3:
		if not ops.has(str(bien + extra)):
			ops.append(str(bien + extra))
		extra += 1
	return {"p": p, "ops": ops, "bien": [0]}


func _responder(i):
	if terminado or repetir or i >= orden.size():
		return
	ultimo = botones[i]
	if actual["bien"].has(orden[i]):
		aciertos += 1
		Sonido.efecto("ok")
		if aciertos >= necesarias:
			avance_lbl.text = "Correctas: %d de %d" % [aciertos, necesarias]
			completar("> ACCESO CONCEDIDO")
			return
		_siguiente()
		estado_lbl.text = "¡Correcto!"
	else:
		Sonido.efecto("alerta")
		if quitar_vida("RESPUESTA INCORRECTA" if limites["vidas"] == 1 else "SIN VIDAS"):
			return
		# La fallada se va al final de la fila.
		if fuente != "mate":
			cola.append(actual)
		_siguiente()
		estado_lbl.text = "Incorrecto."
