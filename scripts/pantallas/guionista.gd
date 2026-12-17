extends Control
## Ventana del editor de mapas para escribir diálogos: colores, botones para meter
## preguntas y condiciones, revisión por renglón y "Probar plática".
## Las reglas de la sintaxis están en mapas/guion.gd y mapas/LEEME.md.

const UI = preload("res://scripts/ui/ui.gd")
const Dialogo = preload("res://scripts/ui/dialogo.gd")
const Guion = preload("res://scripts/mapas/guion.gd")
const Resaltador = preload("res://scripts/pantallas/resaltador.gd")

const LETRA = 15
const RENGLON_ACTUAL = Color(1.0, 0.82, 0.25, 0.18)
const REGLAS = """Cada renglón es un cuadro de diálogo.

> sí
      opción de la pregunta de arriba
Lo que pasa al elegirla va debajo, con Tab.
Otra pregunta ahí adentro lleva otro Tab.

-> repite
      vuelve a preguntar (el renglón justo arriba es la nueva pregunta)
> no -> repite
      igual, escrito junto a la opción
== menu
      un lugar con nombre
-> menu
      brinca a ese lugar
-> fin
      termina la plática
-> cortar
      termina sin contar: no hay premio y se puede volver a hablar

+ marca
      se acuerda de algo
+ no marca
      lo olvida
? marca
      solo si pasó (lo de adentro con Tab)
? si no
      si no pasó
> opción ? marca
      opción que solo sale si pasó

También se puede revisar lo que sabe el juego, con sus palabras en MAYÚSCULAS: LLAVES, HUEVOS, GALLINAS, OBEDIENCIA, DESOBEDIENCIA, PISO y VECES (de la segunda plática en adelante). Se comparan con == != < > <= >=, se juntan con && (y) y || (o), se niegan con ! y se agrupan con paréntesis:
? LLAVES >= 1 && !pagado
? GALLINAS == 3 || taco
La forma de antes (? llave y no pagado) todavía funciona.

# nota para ti (no sale en el juego)
Un renglón que empieza con \\ se dice tal cual."""

var codigo: CodeEdit
var quien = ""
var original = ""
var al_terminar: Callable
var al_guardar: Callable
var guion = {}
var hilo = {}
var marcas = {}
## Lo que "traes" al probar: {"llave": SpinBox, ...}.
var cantidades = {}
var seguro = false

var prueba: VBoxContainer
var reglas: ScrollContainer
var habla_lbl: Label
var dicho_lbl: Label
var botones: VBoxContainer
var marcas_lbl: Label
var revision: Label
var nota: Label
var boton_convertir: Button
var boton_descartar: Button


## habla: quién dice el texto ("" = la intro, con "Nombre: texto").
## listo(texto) cierra la ventana (null: sin cambios). guardar(texto) -> bool.
func preparar(titulo: String, texto: String, habla: String, listo: Callable, guardar: Callable):
	quien = habla
	original = texto
	al_terminar = listo
	al_guardar = guardar
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var velo = ColorRect.new()
	velo.color = Color(0.04, 0.03, 0.08, 0.98)
	add_child(velo)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var todo = VBoxContainer.new()
	add_child(todo)
	UI.anclar(todo, [0.0, 0.0, 1.0, 1.0], [16, 10, -16, -10])
	todo.add_child(UI.etiqueta(titulo, LETRA + 4, UI.ACENTO))
	_armar_barra(todo)
	var cuerpo = HBoxContainer.new()
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_theme_constant_override("separation", 12)
	todo.add_child(cuerpo)
	codigo = CodeEdit.new()
	codigo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	codigo.gutters_draw_line_numbers = true
	codigo.indent_use_spaces = false
	codigo.indent_size = 4
	codigo.draw_tabs = true
	codigo.highlight_current_line = true
	codigo.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	codigo.add_theme_font_size_override("font_size", LETRA + 1)
	codigo.syntax_highlighter = Resaltador.new()
	codigo.text = texto
	codigo.text_changed.connect(_al_escribir)
	codigo.gui_input.connect(_tecla)
	cuerpo.add_child(codigo)
	_armar_lado(cuerpo)
	var abajo = HBoxContainer.new()
	abajo.add_theme_constant_override("separation", 12)
	todo.add_child(abajo)
	abajo.add_child(_boton("Listo (Esc)", terminar))
	nota = UI.etiqueta("Ctrl+S guarda el mapa. Tab mete un renglón dentro de una opción; Shift+Tab lo saca.",
		LETRA - 1, UI.ACENTO)
	nota.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	abajo.add_child(nota)
	boton_descartar = _boton("Descartar cambios", _descartar)
	abajo.add_child(boton_descartar)
	_al_escribir()
	codigo.grab_focus.call_deferred()


func _boton(texto, accion: Callable) -> Button:
	var b = UI.boton(texto, accion, LETRA)
	b.focus_mode = Control.FOCUS_NONE
	return b


func _armar_barra(padre):
	var barra = HBoxContainer.new()
	padre.add_child(barra)
	barra.add_child(UI.etiqueta("Meter:", LETRA))
	for par in [["Pregunta", "pregunta"], ["Opción", "opcion"], ["Repetir", "repite"],
			["Etiqueta", "etiqueta"], ["Ir a", "ir"], ["Terminar", "fin"], ["Cortar", "cortar"],
			["Marca", "marca"], ["Condición", "condicion"]]:
		barra.add_child(_boton(par[0], insertar.bind(par[1])))
	boton_convertir = _boton("Convertir llaves a la forma nueva", _convertir)
	barra.add_child(boton_convertir)


func _armar_lado(padre):
	var lado = VBoxContainer.new()
	lado.custom_minimum_size = Vector2(430, 0)
	padre.add_child(lado)
	var pestanas = HBoxContainer.new()
	lado.add_child(pestanas)
	pestanas.add_child(_boton("Probar plática", _ver.bind(false)))
	pestanas.add_child(_boton("Reglas", _ver.bind(true)))

	prueba = VBoxContainer.new()
	prueba.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lado.add_child(prueba)
	var traes = GridContainer.new()
	traes.columns = 4
	prueba.add_child(traes)
	for par in [["llave", "Llaves", 0], ["huevo", "Huevos", 0], ["gallinas", "Gallinas", 0],
			["veces", "Vez", 1], ["obediencia", "Acatadas", 0], ["desobediencia", "Desacatadas", 0],
			["piso", "Piso", 1], ["gallinas_total", "Gallinas en total", 0]]:
		traes.add_child(UI.etiqueta(par[1], LETRA - 2))
		var numero = SpinBox.new()
		numero.min_value = par[2]
		numero.max_value = 20
		numero.value = par[2]
		traes.add_child(numero)
		cantidades[par[0]] = numero
	var caja = PanelContainer.new()
	caja.add_theme_stylebox_override("panel", UI.estilo(Color(0.07, 0.05, 0.13), UI.BORDE))
	caja.size_flags_vertical = Control.SIZE_EXPAND_FILL
	prueba.add_child(caja)
	var rollo = ScrollContainer.new()
	rollo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	caja.add_child(rollo)
	var dentro = VBoxContainer.new()
	dentro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rollo.add_child(dentro)
	habla_lbl = UI.etiqueta("", LETRA - 1, UI.ACENTO)
	dentro.add_child(habla_lbl)
	dicho_lbl = UI.parrafo("", LETRA)
	dentro.add_child(dicho_lbl)
	botones = VBoxContainer.new()
	dentro.add_child(botones)
	marcas_lbl = UI.parrafo("", LETRA - 2)
	prueba.add_child(marcas_lbl)
	var otra = HBoxContainer.new()
	prueba.add_child(otra)
	otra.add_child(_boton("Empezar de nuevo", reiniciar))
	otra.add_child(_boton("Hablar otra vez", otra_vez))

	reglas = ScrollContainer.new()
	reglas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	reglas.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	reglas.visible = false
	lado.add_child(reglas)
	reglas.add_child(UI.parrafo(REGLAS, LETRA - 1))

	lado.add_child(HSeparator.new())
	var quejas = ScrollContainer.new()
	quejas.custom_minimum_size = Vector2(0, 150)
	quejas.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lado.add_child(quejas)
	revision = UI.parrafo("", LETRA - 2)
	quejas.add_child(revision)


func _ver(las_reglas):
	reglas.visible = las_reglas
	prueba.visible = not las_reglas


# ------------------------------------------------------------ escribir
func _al_escribir():
	guion = Guion.leer(codigo.text, quien)
	var lineas = PackedStringArray()
	for falla in guion["errores"]:
		lineas.append("MAL: " + falla)
	for aviso in guion["avisos"]:
		lineas.append("Ojo: " + aviso)
	if lineas.is_empty():
		lineas.append("Sin problemas. Preguntas: %d" % guion["preguntas"])
	if guion["viejo"]:
		lineas.append("Este texto usa las llaves de antes. Funciona igual; si quieres, conviértelo.")
	revision.text = "\n".join(lineas)
	boton_convertir.visible = guion["viejo"]
	seguro = false
	boton_descartar.text = "Descartar cambios"
	marcas = {}
	cantidades["veces"].value = 1
	_platicar(false)


func _tecla(evento):
	if not (evento is InputEventKey) or not evento.pressed:
		return
	var mando = evento.is_command_or_control_pressed()
	if evento.keycode == KEY_ESCAPE:
		codigo.accept_event()
		terminar()
	elif evento.keycode == KEY_S and mando:
		codigo.accept_event()
		guardar_ya()
	elif (evento.keycode == KEY_ENTER or evento.keycode == KEY_KP_ENTER) and not mando \
			and not evento.shift_pressed and not evento.alt_pressed:
		codigo.accept_event()
		_renglon_nuevo()


## Enter conserva la sangría, y después de una opción o un "?" mete un Tab más.
func _renglon_nuevo():
	if codigo.has_selection():
		codigo.delete_selection()
	var antes = codigo.get_line(codigo.get_caret_line()).left(codigo.get_caret_column())
	var sangria = Guion.sangria_de(antes)
	if Guion.abre_bloque(antes):
		sangria += "\t"
	codigo.insert_text_at_caret("\n" + sangria)
	codigo.adjust_viewport_to_caret()


## Qué renglones mete cada botón y qué palabra queda marcada para escribir encima.
static func bloque(que: String, s: String) -> Dictionary:
	match que:
		"pregunta":
			return {"renglones": [s + "¿Pregunta?", s + "> sí", s + "\t", s + "> no", s + "\t"],
				"marcar": "¿Pregunta?"}
		"opcion":
			return {"renglones": [s + "> opción", s + "\t"], "marcar": "opción"}
		"repite":
			return {"renglones": [s + "-> repite"], "marcar": ""}
		"etiqueta":
			return {"renglones": [s + "== nombre"], "marcar": "nombre"}
		"ir":
			return {"renglones": [s + "-> nombre"], "marcar": "nombre"}
		"fin":
			return {"renglones": [s + "-> fin"], "marcar": ""}
		"cortar":
			return {"renglones": [s + "-> cortar"], "marcar": ""}
		"marca":
			return {"renglones": [s + "+ marca"], "marcar": "marca"}
	return {"renglones": [s + "? marca", s + "\t", s + "? si no", s + "\t"], "marcar": "marca"}


## Debajo de qué renglón va lo nuevo y con qué sangría, según dónde está el cursor.
static func lugar_para(que: String, renglones: PackedStringArray, fila: int) -> Dictionary:
	var actual = renglones[fila]
	var cuerpo = actual.strip_edges()
	var sangria = Guion.sangria_de(actual)
	if que == "opcion":
		var es_otra = Guion.es_opcion(cuerpo)
		var pregunta = cuerpo.ends_with("?") and not cuerpo.begins_with("? ")
		if es_otra or pregunta:
			# En una pregunta o en otra opción: abajo de lo que ya cuelga de ahí.
			return {"fila": final_de(renglones, fila, not es_otra), "sangria": sangria}
		# Adentro de una opción: junto a las demás de esa pregunta.
		for i in range(fila, -1, -1):
			var suya = Guion.sangria_de(renglones[i])
			if Guion.es_opcion(renglones[i].strip_edges()) and suya.length() <= sangria.length():
				return {"fila": fila, "sangria": suya}
	elif Guion.abre_bloque(actual):
		# Las flechas van hasta el final de lo que está adentro.
		if ["repite", "ir", "fin", "cortar"].has(que):
			fila = final_de(renglones, fila, false)
		sangria += "\t"
	return {"fila": fila, "sangria": sangria}


## El último renglón que cuelga de este (con_opciones: sus opciones también cuentan).
static func final_de(renglones: PackedStringArray, fila: int, con_opciones: bool) -> int:
	var base = Guion.sangria_de(renglones[fila]).length()
	var ultimo = fila
	for i in range(fila + 1, renglones.size()):
		var largo = Guion.sangria_de(renglones[i]).length()
		var cuerpo = renglones[i].strip_edges()
		if largo > base or (con_opciones and largo == base and Guion.es_opcion(cuerpo)):
			ultimo = i
		elif cuerpo != "":
			break
	return ultimo


## Mete lo del botón donde le toca (en el renglón del cursor, si está vacío).
func insertar(que: String):
	var donde = lugar_para(que, codigo.text.split("\n"), codigo.get_caret_line())
	var fila = donde["fila"]
	var actual = codigo.get_line(fila)
	var nuevo = bloque(que, donde["sangria"])
	var texto = "\n".join(PackedStringArray(nuevo["renglones"]))
	var primera = fila
	codigo.deselect()
	codigo.set_caret_line(fila)
	if actual.strip_edges() == "":
		codigo.set_line(fila, "")
		codigo.set_caret_column(0)
	else:
		codigo.set_caret_column(actual.length())
		texto = "\n" + texto
		primera = fila + 1
	codigo.insert_text_at_caret(texto)
	var marcar = nuevo["marcar"]
	if marcar != "":
		var desde = nuevo["renglones"][0].find(marcar)
		codigo.select(primera, desde, primera, desde + marcar.length())
	codigo.grab_focus()
	_al_escribir()


func _convertir():
	var nuevo = Guion.convertir(codigo.text, quien)
	# Un solo Ctrl+Z regresa las llaves.
	codigo.begin_complex_operation()
	codigo.select_all()
	codigo.delete_selection()
	codigo.insert_text_at_caret(nuevo)
	codigo.end_complex_operation()
	codigo.grab_focus()
	_al_escribir()


# ------------------------------------------------------------ probar
func reiniciar():
	marcas = {}
	cantidades["veces"].value = 1
	_platicar(true)


func otra_vez():
	cantidades["veces"].value += 1
	_platicar(true)


func _platicar(resaltar):
	hilo = Guion.empezar(guion, marcas, _contar)
	_seguir(resaltar)


func _contar(que: String) -> int:
	if cantidades.has(que):
		return int(cantidades[que].value)
	return 0


func _elegir(cual):
	Guion.elegir(hilo, cual)
	_seguir(true)


func _seguir(resaltar):
	var cosa = Guion.avanzar(hilo)
	for hijo in botones.get_children():
		hijo.visible = false
		hijo.queue_free()
	if cosa["tipo"] == "fin":
		habla_lbl.text = ""
		if cosa["atorado"]:
			dicho_lbl.text = "(Se cortó sola: por aquí no había salida. No cuenta como platicada.)"
		elif cosa["cortar"]:
			dicho_lbl.text = "(Cortada: no cuenta como platicada.)"
		else:
			dicho_lbl.text = "(Fin de la plática.)"
	else:
		var partes = Dialogo.separar_cara(cosa["texto"])
		habla_lbl.text = cosa["quien"]
		if partes[0] != "":
			habla_lbl.text += "  [%s]" % partes[0]
		dicho_lbl.text = partes[1]
		if cosa["tipo"] == "di":
			botones.add_child(_boton("Siguiente", _seguir.bind(true)))
		else:
			for i in cosa["opciones"].size():
				botones.add_child(_boton(cosa["opciones"][i], _elegir.bind(i)))
	if marcas.is_empty():
		marcas_lbl.text = "Marcas y variables: ninguna"
	else:
		marcas_lbl.text = "Marcas y variables: " + Guion.describir(marcas)
	# Se pinta el renglón que se está diciendo (solo cuando picas en la prueba).
	for i in codigo.get_line_count():
		codigo.set_line_background_color(i, Color(0, 0, 0, 0))
	var n = cosa.get("n", 0)
	if resaltar and n > 0 and n <= codigo.get_line_count():
		codigo.set_line_background_color(n - 1, RENGLON_ACTUAL)


# ------------------------------------------------------------ salir
func terminar():
	al_terminar.call(codigo.text)


func guardar_ya():
	if al_guardar.call(codigo.text):
		original = codigo.text
		nota.text = "Mapa guardado."
	else:
		nota.text = "No se pudo guardar el mapa."


func _descartar():
	# Con cambios, se pide un segundo clic.
	if codigo.text == original or seguro:
		al_terminar.call(null)
		return
	seguro = true
	boton_descartar.text = "Pica otra vez para descartar"
