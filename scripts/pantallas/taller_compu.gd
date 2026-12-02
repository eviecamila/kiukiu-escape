extends Control
## Ventana del editor de mapas para armar una computadora: tipo, formato de reto y
## lo propio de cada tipo (mapa 2D, preguntas o estados).
## Trabaja sobre una copia: "Listo" la pasa al mapa y "Descartar" la tira.

const UI = preload("res://scripts/ui/ui.gd")
const Compu = preload("res://scripts/mapas/compu.gd")
const Formato = preload("res://scripts/mapas/formato.gd")

const LETRA = 15
const ANCHO_IZQ = 360
const ANCHO_DER = 700
const ALTO = 500
const VERDE = Color("6dff9a")
const ROJO = Color("ff4d6d")
## Colores de los estados en la cuadrícula (la meta siempre es verde).
const COLORES = [Color("7a1f35"), Color("1f3d7a"), Color("5a2a7a"), Color("7a4a14"),
	Color("14606a")]
const COLOR_META = Color("12402a")

## La copia que se está editando.
var o = {}
var original = {}
var al_terminar: Callable
var al_probar: Callable
var al_disenar: Callable
var azar = RandomNumberGenerator.new()

var izquierda: VBoxContainer
var derecha: VBoxContainer
var rollo_izq: ScrollContainer
var rollo_der: ScrollContainer
var revision: Label
## Lo que se actualiza sin volver a armar la ventana (cambio de estados).
var cuadros = []
var arreglo: LineEdit = null
var lista_meta: OptionButton = null
var solucion_lbl: Label = null


## listo(opciones) cierra la ventana (null: sin cambios). probar(opciones) la juega.
## disenar(opciones, copiar) abre su mapa 2D en el editor.
func preparar(titulo: String, opciones: Dictionary, listo: Callable, probar: Callable,
		disenar: Callable):
	o = Compu.normalizar(opciones.duplicate(true))
	original = o.duplicate(true)
	al_terminar = listo
	al_probar = probar
	al_disenar = disenar
	azar.randomize()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var velo = ColorRect.new()
	velo.color = Color(0.02, 0.01, 0.05, 0.94)
	add_child(velo)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col = UI.columna(self, ANCHO_IZQ + ANCHO_DER + 20, 8)
	col.add_child(UI.etiqueta(titulo, LETRA + 3, UI.ACENTO))
	var cuerpo = HBoxContainer.new()
	cuerpo.add_theme_constant_override("separation", 20)
	col.add_child(cuerpo)
	rollo_izq = _rollo(cuerpo, ANCHO_IZQ)
	izquierda = rollo_izq.get_child(0)
	rollo_der = _rollo(cuerpo, ANCHO_DER)
	derecha = rollo_der.get_child(0)
	revision = UI.parrafo("", LETRA - 1)
	col.add_child(revision)
	var botones = HBoxContainer.new()
	col.add_child(botones)
	botones.add_child(_boton("Listo (Esc)", terminar))
	botones.add_child(_boton("Probar esta computadora", _probar))
	botones.add_child(_boton("Descartar cambios", _descartar))
	_armar()


func _rollo(padre, ancho) -> ScrollContainer:
	var rollo = ScrollContainer.new()
	rollo.custom_minimum_size = Vector2(ancho, ALTO)
	rollo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	padre.add_child(rollo)
	var col = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rollo.add_child(col)
	return rollo


## La computadora como quedó.
func resultado() -> Dictionary:
	return o.duplicate(true)


func terminar():
	al_terminar.call(null if o == original else resultado())


func _descartar():
	al_terminar.call(null)


func _probar():
	var fallas = _fallas()["errores"]
	if not fallas.is_empty():
		revision.text = "No se puede probar todavía. " + fallas[0]
		revision.add_theme_color_override("font_color", ROJO)
		return
	al_probar.call(resultado())


# ------------------------------------------------------------ piezas de la ventana
func _boton(texto, accion: Callable) -> Button:
	var b = UI.boton(texto, accion, LETRA)
	b.focus_mode = Control.FOCUS_NONE
	return b


func _encabezado(padre, texto):
	padre.add_child(UI.etiqueta(texto, LETRA + 1, UI.ACENTO))


func _nota(padre, texto):
	padre.add_child(UI.parrafo(texto, LETRA - 2))


func _selector(padre, rotulo, pares, actual, accion: Callable) -> OptionButton:
	if rotulo != "":
		padre.add_child(UI.etiqueta(rotulo, LETRA - 1))
	var lista = OptionButton.new()
	lista.add_theme_font_size_override("font_size", LETRA - 1)
	lista.focus_mode = Control.FOCUS_NONE
	lista.clip_text = true
	var puesto = -1
	for i in pares.size():
		lista.add_item(pares[i][1])
		if pares[i][0] == actual:
			puesto = i
	lista.select(puesto)
	lista.item_selected.connect(_elegido.bind(pares, accion))
	padre.add_child(lista)
	return lista


func _elegido(indice, pares, accion: Callable):
	accion.call(pares[indice][0])


func _campo(padre, valor, accion: Callable, pista = "") -> LineEdit:
	var campo = LineEdit.new()
	campo.add_theme_font_size_override("font_size", LETRA - 1)
	campo.text = valor
	campo.placeholder_text = pista
	campo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	campo.text_changed.connect(accion)
	padre.add_child(campo)
	return campo


func _numero(padre, rotulo, limite: Array, actual, accion: Callable):
	padre.add_child(UI.etiqueta(rotulo, LETRA - 1))
	var campo = SpinBox.new()
	campo.min_value = limite[0]
	campo.max_value = limite[1]
	campo.value = actual
	campo.value_changed.connect(accion)
	padre.add_child(campo)


func _casilla(padre, texto, puesta: bool, accion: Callable) -> CheckBox:
	var casilla = CheckBox.new()
	casilla.text = texto
	casilla.add_theme_font_size_override("font_size", LETRA - 1)
	casilla.focus_mode = Control.FOCUS_NONE
	casilla.button_pressed = puesta
	casilla.toggled.connect(accion)
	padre.add_child(casilla)
	return casilla


## Vuelve a armar las dos columnas sin perder por dónde ibas.
func _armar():
	var donde = Vector2i(rollo_izq.scroll_vertical, rollo_der.scroll_vertical)
	for columna in [izquierda, derecha]:
		for hijo in columna.get_children():
			hijo.visible = false
			hijo.queue_free()
	cuadros = []
	arreglo = null
	lista_meta = null
	solucion_lbl = null
	_general(izquierda)
	match o["tipo"]:
		"plataforma":
			_plataforma(derecha)
		"cuestionario":
			_cuestionario(derecha)
		"estados":
			_estados(derecha)
	_revisar()
	_regresar_rollo.call_deferred(donde)


func _regresar_rollo(donde: Vector2i):
	await get_tree().process_frame
	rollo_izq.scroll_vertical = donde.x
	rollo_der.scroll_vertical = donde.y


## Cambia un valor y vuelve a armar la ventana (aparecen o se van campos).
func _poner(valor, campo: String):
	if o[campo] == valor:
		return
	o[campo] = valor
	if campo == "tipo":
		if Compu.texto_de(Compu.retos_de(valor), o["reto"]) == o["reto"]:
			o["reto"] = "libre"
	_armar()


## Números y textos: se guardan sin mover nada.
func _contar(valor, campo: String):
	o[campo] = int(valor)
	_revisar()


func _escribir(valor, campo: String):
	o[campo] = valor
	_revisar()


func _fallas() -> Dictionary:
	var fallas = Compu.revisar(o)
	if o["tipo"] == "plataforma" and not o["dentro"].is_empty():
		var suya = Formato.revisar(o["dentro"], true)
		fallas["errores"].append_array(suya["errores"])
		fallas["avisos"].append_array(suya["avisos"])
	return fallas


func _revisar():
	var fallas = _fallas()
	var lineas = PackedStringArray()
	for texto in fallas["errores"]:
		lineas.append("FALTA: " + texto)
	for texto in fallas["avisos"].slice(0, 4):
		lineas.append("Ojo: " + texto)
	if fallas["avisos"].size() > 4:
		lineas.append("(y %d avisos más)" % (fallas["avisos"].size() - 4))
	if lineas.is_empty():
		lineas.append("Sin problemas detectados.")
	revision.text = "\n".join(lineas)
	revision.add_theme_color_override("font_color", ROJO if not fallas["errores"].is_empty() else UI.TEXTO)
	if solucion_lbl != null:
		_decir_solucion()


# ------------------------------------------------------------ lo de todas
func _general(col):
	_selector(col, "Tipo de computadora", Compu.TIPOS, o["tipo"], _poner.bind("tipo"))
	var grupos = []
	for grupo in Formato.GRUPOS:
		grupos.append([grupo, "Grupo " + grupo])
	_selector(col, "Grupo (qué puertas abre)", grupos, o["grupo"], _poner.bind("grupo"))
	col.add_child(UI.etiqueta("Título en pantalla (vacío: el de siempre)", LETRA - 1))
	_campo(col, o["titulo"], _escribir.bind("titulo"))
	col.add_child(UI.etiqueta("Mensaje al resolver (vacío: el de siempre)", LETRA - 1))
	_campo(col, o["mensaje"], _escribir.bind("mensaje"))
	col.add_child(HSeparator.new())
	_selector(col, "Formato de dificultad", Compu.retos_de(o["tipo"]), o["reto"], _poner.bind("reto"))
	_nota(col, _explicar_reto())
	var estados = o["tipo"] == "estados"
	if o["reto"] == "vidas" or (o["reto"] == "limitado" and not estados):
		_numero(col, "Vidas", Compu.VIDAS, o["vidas"], _contar.bind("vidas"))
	if o["reto"] in ["tiempo", "perfecto", "limitado"]:
		_numero(col, "Tiempo (segundos)", Compu.SEGUNDOS, o["segundos"], _contar.bind("segundos"))
	if o["reto"] == "limitado" and estados:
		_numero(col, "Movimientos", Compu.MOVIMIENTOS, o["movimientos"], _contar.bind("movimientos"))
	if o["reto"] != "libre":
		_selector(col, "Si pierdes", Compu.AL_PERDER, o["al_perder"], _poner.bind("al_perder"))


func _explicar_reto() -> String:
	var cuesta = "Cada respuesta mala cuesta una vida."
	if o["tipo"] == "plataforma":
		cuesta = "Cada caída o reinicio cuesta una vida."
	match o["reto"]:
		"vidas":
			return cuesta
		"tiempo":
			return "Reloj de arena que pasa de verde a rojo; los últimos 5 segundos salen contados."
		"perfecto":
			if o["tipo"] == "estados":
				return "Tiempo contado y solo los toques justos de la mejor solución."
			return "Tiempo contado y una sola vida."
		"limitado":
			if o["tipo"] == "estados":
				return "Tú eliges el tiempo y cuántos toques se permiten."
			return "Tú eliges el tiempo y las vidas. " + cuesta
	return "Sin reloj ni vidas."


# ------------------------------------------------------------ mapa 2D
func _plataforma(col):
	_encabezado(col, "Mapa 2D")
	var propio = o["dentro"]
	if propio.is_empty():
		var planos = [["", "Al azar (los del juego)"]]
		var listado = false
		for entrada in Formato.listar():
			if entrada["mapa"]["modo"] == "plataforma":
				planos.append([entrada["ruta"], entrada["mapa"]["nombre"]])
				listado = listado or entrada["ruta"] == o["mapa"]
		if o["mapa"] != "" and not listado:
			planos.append([o["mapa"], "(ya no está) " + o["mapa"].get_file()])
		_selector(col, "Mapa guardado", planos, o["mapa"], _poner.bind("mapa"))
		if o["mapa"] == "":
			_numero(col, "Dificultad del mapa al azar", [1, 3], mini(o["nivel"], 3), _contar.bind("nivel"))
		col.add_child(_boton("Diseñar su propio mapa 2D aquí", _disenar.bind(false)))
		if listado:
			col.add_child(_boton("Copiar el mapa elegido y editarlo aquí", _disenar.bind(true)))
	else:
		_nota(col, "Tiene su propio mapa de %d x %d casillas." % [Formato.columnas(propio),
			Formato.renglones(propio)])
		col.add_child(_boton("Editar su mapa 2D", _disenar.bind(false)))
		col.add_child(_boton("Quitar su mapa", _poner.bind({}, "dentro")))
	var quienes = [["", "El del mapa (o el científico)"]]
	for quien in Formato.JUGADORES:
		if quien != "":
			quienes.append([quien, Formato.NOMBRES_JUGADOR[quien]])
	_selector(col, "Personaje que controlas", quienes, o["personaje"], _poner.bind("personaje"))
	var fondos = [["", "El del mapa"]]
	for fondo in Formato.fondos():
		fondos.append([fondo, Formato.nombre_fondo(fondo)])
	_selector(col, "Fondo", fondos, o["fondo"], _poner.bind("fondo"))
	if o["fondo"] != "" and ResourceLoader.exists(Formato.ruta_fondo(o["fondo"])):
		var muestra = UI.imagen(Formato.ruta_fondo(o["fondo"]), Vector2(360, 180))
		muestra.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		col.add_child(muestra)
	_nota(col, "Los bloques y las escaleras se pintan dentro del mapa. Tus fondos: pon un PNG en assets/plataforma/fondos.")


func _disenar(copiar: bool):
	al_disenar.call(resultado(), copiar)


# ------------------------------------------------------------ cuestionario
func _cuestionario(col):
	_encabezado(col, "Cuestionario")
	_selector(col, "Preguntas", Compu.BANCOS, o["banco"], _poner.bind("banco"))
	if o["banco"] != "":
		_numero(col, "Correctas para pasar (0 = las de siempre)", [0, Compu.PREGUNTAS_MAXIMAS],
			o["pasar"], _contar.bind("pasar"))
		return
	_numero(col, "Correctas para pasar (0 = todas)", [0, Compu.PREGUNTAS_MAXIMAS], o["pasar"],
		_contar.bind("pasar"))
	_selector(col, "Orden", Compu.ORDENES, o["orden"], _poner.bind("orden"))
	_casilla(col, "Revolver el orden de las opciones", o["revolver"], _poner.bind("revolver"))
	for n in o["preguntas"].size():
		_pregunta(col, n)
	if o["preguntas"].size() < Compu.PREGUNTAS_MAXIMAS:
		col.add_child(_boton("+ Agregar pregunta", _agregar_pregunta))
	if o["preguntas"].is_empty():
		_nota(col, "Todavía no hay preguntas. Sin ninguna, salen las de seguridad del juego.")


func _pregunta(col, n: int):
	var dato = o["preguntas"][n]
	col.add_child(HSeparator.new())
	var cabeza = HBoxContainer.new()
	col.add_child(cabeza)
	var rotulo = UI.etiqueta("Pregunta %d" % (n + 1), LETRA, UI.ACENTO)
	rotulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabeza.add_child(rotulo)
	if n > 0:
		cabeza.add_child(_boton("Subir", _subir_pregunta.bind(n)))
	cabeza.add_child(_boton("Quitar pregunta", _quitar_pregunta.bind(n)))
	_campo(col, dato["p"], _escribir_pregunta.bind(n), "Escribe la pregunta")
	_nota(col, "Marca la o las respuestas correctas:")
	for i in dato["ops"].size():
		var fila = HBoxContainer.new()
		col.add_child(fila)
		_casilla(fila, "", dato["bien"].has(i), _marcar_correcta.bind(n, i))
		_campo(fila, dato["ops"][i], _escribir_opcion.bind(n, i), "Opción %d" % (i + 1))
		if dato["ops"].size() > 1:
			fila.add_child(_boton("x", _quitar_opcion.bind(n, i)))
	if dato["ops"].size() < Compu.OPCIONES_MAXIMAS:
		col.add_child(_boton("+ Opción", _agregar_opcion.bind(n)))


func _agregar_pregunta():
	o["preguntas"].append(Compu.pregunta_nueva())
	_armar()
	_ir_abajo.call_deferred()


func _ir_abajo():
	await get_tree().process_frame
	await get_tree().process_frame
	rollo_der.scroll_vertical = int(rollo_der.get_v_scroll_bar().max_value)


func _quitar_pregunta(n: int):
	o["preguntas"].remove_at(n)
	_armar()


func _subir_pregunta(n: int):
	var dato = o["preguntas"][n]
	o["preguntas"][n] = o["preguntas"][n - 1]
	o["preguntas"][n - 1] = dato
	_armar()


func _escribir_pregunta(texto: String, n: int):
	o["preguntas"][n]["p"] = texto
	_revisar()


func _escribir_opcion(texto: String, n: int, i: int):
	o["preguntas"][n]["ops"][i] = texto
	_revisar()


func _agregar_opcion(n: int):
	o["preguntas"][n]["ops"].append("")
	_armar()


## Al quitar una opción, las correctas de más abajo se recorren.
func _quitar_opcion(n: int, i: int):
	var dato = o["preguntas"][n]
	dato["ops"].remove_at(i)
	var bien = []
	for j in dato["bien"]:
		if j != i:
			bien.append(j - 1 if j > i else j)
	if bien.is_empty():
		bien.append(0)
	dato["bien"] = bien
	_armar()


## Siempre queda al menos una correcta.
func _marcar_correcta(puesta: bool, n: int, i: int):
	var bien = o["preguntas"][n]["bien"]
	if puesta and not bien.has(i):
		bien.append(i)
		bien.sort()
	elif not puesta:
		bien.erase(i)
		if bien.is_empty():
			bien.append(i)
			_armar()
			return
	_revisar()


# ------------------------------------------------------------ cambio de estados
func _estados(col):
	_encabezado(col, "Cambio de estados")
	var medidas = HBoxContainer.new()
	col.add_child(medidas)
	var ancho = VBoxContainer.new()
	medidas.add_child(ancho)
	_numero(ancho, "Ancho (columnas)", Compu.COLUMNAS, o["columnas"], _cambiar_columnas)
	var alto = VBoxContainer.new()
	medidas.add_child(alto)
	_numero(alto, "Alto (renglones)", Compu.RENGLONES, o["renglones"], _cambiar_renglones)

	col.add_child(UI.etiqueta("Estados (en el orden en que van cambiando con cada toque)", LETRA - 1))
	for i in o["estados"].size():
		var fila = HBoxContainer.new()
		col.add_child(fila)
		fila.add_child(UI.etiqueta("%d:" % i, LETRA - 1))
		var campo = _campo(fila, o["estados"][i], _renombrar.bind(i), "Nombre del estado")
		campo.max_length = Compu.LARGO_ESTADO
		if o["estados"].size() > Compu.CUANTOS_ESTADOS[0]:
			fila.add_child(_boton("Quitar", _quitar_estado.bind(i)))
	if o["estados"].size() < Compu.CUANTOS_ESTADOS[1]:
		col.add_child(_boton("+ Agregar estado", _agregar_estado))
	lista_meta = _selector(col, "Se gana cuando todo está en", _pares_de_estados(), o["meta"],
		_poner.bind("meta"))

	col.add_child(HSeparator.new())
	_selector(col, "Estado inicial", [[true, "Al azar (siempre con solución)"], [false, "El que yo ponga"]],
		o["al_azar"], _cambiar_inicio)
	if o["al_azar"]:
		_numero(col, "Casillas que se revuelven (más = más difícil)", [1, Compu.casillas(o)],
			mini(o["nivel"], Compu.casillas(o)), _contar.bind("nivel"))
		return
	_nota(col, "Haz clic en una casilla para pasarla a su siguiente estado.")
	var tabla = GridContainer.new()
	tabla.columns = o["columnas"]
	col.add_child(tabla)
	var lado = clampi(floori((ANCHO_DER - 40.0) / o["columnas"]) - 4, 56, 96)
	for i in Compu.casillas(o):
		var b = _boton("", _girar.bind(i))
		b.custom_minimum_size = Vector2(lado, 40)
		b.clip_text = true
		b.add_theme_font_size_override("font_size", LETRA - 3)
		tabla.add_child(b)
		cuadros.append(b)
	var acciones = HBoxContainer.new()
	col.add_child(acciones)
	acciones.add_child(_boton("Todo en la meta", _llenar_meta))
	acciones.add_child(_boton("Revolver (con solución)", _revolver))
	col.add_child(UI.etiqueta("Como lista (de izquierda a derecha y de arriba a abajo; Enter para aplicar)", LETRA - 2))
	arreglo = _campo(col, "", _nada, "[0,0,0,1,1,1,1,1,1]")
	arreglo.text_submitted.connect(_leer_arreglo)
	solucion_lbl = UI.parrafo("", LETRA - 1, VERDE)
	col.add_child(solucion_lbl)
	_pintar_cuadros()
	_decir_solucion()


func _nada(_texto):
	pass


func _pares_de_estados() -> Array:
	var pares = []
	for i in o["estados"].size():
		pares.append([i, "%d: %s" % [i, o["estados"][i]]])
	return pares


func _cambiar_columnas(valor):
	_cambiar_medidas(int(valor), o["renglones"])


func _cambiar_renglones(valor):
	_cambiar_medidas(o["columnas"], int(valor))


func _cambiar_medidas(columnas: int, renglones: int):
	if columnas == o["columnas"] and renglones == o["renglones"]:
		return
	Compu.cambiar_medidas(o, columnas, renglones)
	# Se espera un momento para no borrar la flechita mientras se está picando.
	_armar.call_deferred()


## Mientras escribes el nombre solo se actualizan los rótulos.
func _renombrar(texto: String, i: int):
	o["estados"][i] = texto
	if lista_meta != null:
		lista_meta.set_item_text(i, "%d: %s" % [i, texto])
	_pintar_cuadros()
	_revisar()


func _agregar_estado():
	var base = "estado %d" % (o["estados"].size() + 1)
	o["estados"].append(base)
	_armar()


## Las casillas que estaban en el estado quitado pasan a la meta.
func _quitar_estado(i: int):
	var meta = o["meta"]
	var quedan = o["estados"].size() - 1
	var nueva_meta = 0 if meta == i else (meta - 1 if meta > i else meta)
	if not o["inicial"].is_empty():
		var lista = []
		for valor in Compu.tablero(o):
			if valor == i:
				lista.append(nueva_meta)
			else:
				lista.append(clampi(valor - 1 if valor > i else valor, 0, quedan - 1))
		o["inicial"] = lista
	o["estados"].remove_at(i)
	o["meta"] = nueva_meta
	_armar()


func _cambiar_inicio(al_azar):
	if o["al_azar"] == al_azar:
		return
	o["al_azar"] = al_azar
	if not al_azar and o["inicial"].is_empty():
		o["inicial"] = Compu.al_azar(o, maxi(1, mini(o["nivel"], Compu.casillas(o))), azar)
	_armar()


func _girar(i: int):
	var lista = Compu.tablero(o)
	lista[i] = (lista[i] + 1) % o["estados"].size()
	_poner_tablero(lista)


func _llenar_meta():
	var lista = []
	lista.resize(Compu.casillas(o))
	lista.fill(o["meta"])
	_poner_tablero(lista)


func _revolver():
	var toques = azar.randi_range(2, maxi(2, ceili(Compu.casillas(o) * 0.6)))
	_poner_tablero(Compu.al_azar(o, toques, azar))


func _leer_arreglo(texto: String):
	var limpio = texto.replace("[", " ").replace("]", " ").replace(",", " ")
	var lista = []
	for parte in limpio.split(" ", false):
		if not parte.is_valid_int() or int(parte) < 0 or int(parte) >= o["estados"].size():
			solucion_lbl.text = "«%s» no es un estado: usa números del 0 al %d." % [parte,
				o["estados"].size() - 1]
			solucion_lbl.add_theme_color_override("font_color", ROJO)
			return
		lista.append(int(parte))
	if lista.size() != Compu.casillas(o):
		solucion_lbl.text = "Son %d casillas y escribiste %d." % [Compu.casillas(o), lista.size()]
		solucion_lbl.add_theme_color_override("font_color", ROJO)
		return
	arreglo.release_focus()
	_poner_tablero(lista)


func _poner_tablero(lista: Array):
	o["inicial"] = lista
	_pintar_cuadros()
	_revisar()


func _pintar_cuadros():
	if cuadros.is_empty():
		return
	var lista = Compu.tablero(o)
	for i in cuadros.size():
		var valor = lista[i]
		var color = COLOR_META
		if valor != o["meta"]:
			color = COLORES[(valor if valor < o["meta"] else valor - 1) % COLORES.size()]
		cuadros[i].text = o["estados"][valor]
		cuadros[i].add_theme_stylebox_override("normal", UI.estilo(color, UI.BORDE))
		cuadros[i].add_theme_stylebox_override("hover", UI.estilo(color.lightened(0.15), UI.ACENTO))
	if arreglo != null:
		var partes = PackedStringArray()
		for valor in lista:
			partes.append(str(valor))
		arreglo.text = "[%s]" % ",".join(partes)


func _decir_solucion():
	var s = Compu.resolver(Compu.tablero(o), o["columnas"], o["renglones"], o["estados"].size(),
		o["meta"])
	var color = VERDE
	if not s["hay"]:
		solucion_lbl.text = "Así no tiene solución."
		color = ROJO
	elif s["toques"] == 0:
		solucion_lbl.text = "Así ya está resuelto."
		color = ROJO
	else:
		solucion_lbl.text = "Se resuelve en %d toque%s." % [s["toques"], "" if s["toques"] == 1 else "s"]
	solucion_lbl.add_theme_color_override("font_color", color)
