extends Node
## Menú principal, skins, extras (DLC) y opciones.

const UI = preload("res://scripts/ui/ui.gd")
const Formato = preload("res://scripts/mapas/formato.gd")
const Guia = preload("res://scripts/ui/guia.gd")
const NOMBRES_SKIN = ["Blanco", "Café", "Negro", "Dorado"]
## A dónde regresa la B desde cada sección.
const REGRESA = {"skins": "principal", "extras": "principal", "creditos": "extras",
	"opciones": "principal", "pruebas": "opciones", "controles": "opciones",
	"teclado": "controles", "mando": "controles",
	"editor_menu": "principal", "prototipos": "principal"}

var col: VBoxContainer
var guia
var actual = ""
var aviso_controles = ""
## La acción cuya tecla o botón se está esperando ("" si no se espera ninguno).
var capturando = ""
## Un momento sin que la B regrese (para no salirse justo al elegir un botón).
var esperar = 0.0


func _ready():
	if Game.en_prueba:
		Game.terminar_prueba()
	Sonido.tocar("menu")
	var raiz = UI.pantalla(self)
	_armar_fondo(raiz)
	guia = Guia.new()
	guia.alignment = BoxContainer.ALIGNMENT_END
	raiz.add_child(guia)
	UI.anclar_porcentaje(guia, 0.48, 0.91, 0.985, 0.99)
	_mostrar("principal")


## Fondo ilustrado y menú pegado a la izquierda en proporciones porcentuales.
func _armar_fondo(raiz: Control):
	var fondo = UI.imagen("res://assets/ui/fondo_menu.png", Vector2.ZERO)
	fondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fondo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	raiz.add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var lado = Control.new()
	raiz.add_child(lado)
	var ancho_panel = 0.56 if Game.es_movil() else 0.45
	UI.anclar_porcentaje(lado, 0.015, 0.03, ancho_panel, 0.97)
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.estilo(Color(0.1, 0.08, 0.19, 0.9)))
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lado.add_child(panel)
	var rollo = ScrollContainer.new()
	rollo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rollo.follow_focus = true
	rollo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rollo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(rollo)
	col = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 5)
	rollo.add_child(col)


func _ir(seccion):
	_mostrar.call_deferred(seccion)


func _mostrar(seccion):
	# Si es la misma sección (al cambiar una opción), el foco se queda donde estaba.
	var recordar = -1
	if seccion == actual:
		recordar = _botones(col).find(get_viewport().gui_get_focus_owner())
	actual = seccion
	for hijo in col.get_children():
		col.remove_child(hijo)
		hijo.queue_free()
	match seccion:
		"principal":
			_principal()
		"skins":
			_skins()
		"extras":
			_extras()
		"opciones":
			_opciones()
		"controles":
			_controles()
		"teclado":
			_teclado()
		"mando":
			_mando()
		"creditos":
			_creditos()
		"pruebas":
			_pruebas()
		"editor_menu":
			_editor_menu()
		"prototipos":
			_prototipos()
	var ayuda = [["A", "Elegir"]]
	if REGRESA.has(seccion):
		ayuda.append(["B", "Volver"])
	guia.poner(ayuda)
	if recordar >= 0:
		_enfocar_numero.call_deferred(recordar)


func _botones(nodo: Node) -> Array:
	var lista = []
	for hijo in nodo.get_children():
		if hijo is Button:
			lista.append(hijo)
		else:
			lista.append_array(_botones(hijo))
	return lista


func _enfocar_numero(numero):
	var lista = _botones(col)
	if numero < lista.size():
		lista[numero].grab_focus()


func _process(delta):
	esperar = maxf(0.0, esperar - delta)
	if capturando != "" or esperar > 0.0:
		return
	if (Input.is_action_just_pressed("kk_b") or Input.is_action_just_pressed("ui_cancel")) \
			and REGRESA.has(actual):
		Sonido.efecto("boton")
		_ir(REGRESA[actual])


func _titulo(texto, tam = 26):
	var t = UI.etiqueta(texto, tam, UI.ACENTO)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(t)


func _nota(texto):
	var t = UI.parrafo(texto, 11)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(t)


func _boton(texto, accion: Callable):
	var b = UI.boton(texto, accion, 13)
	b.pressed.connect(Sonido.efecto.bind("boton"))
	col.add_child(b)
	return b


func _imagen_kiu():
	col.add_child(UI.imagen("res://assets/sprites/kiu%d_0.png" % Game.skin, Vector2(0, 54)))


func _principal():
	col.add_child(UI.imagen("res://assets/ui/logo.png", Vector2(0, 40)))
	_nota("Título provisional · Prototipo · v%s" % Game.VERSION)
	var primero = _boton("Escape", _mapa_mexico)
	_boton("Editor", _ir.bind("editor_menu"))
	_boton("Prototipos", _ir.bind("prototipos"))
	_boton("Skins", _ir.bind("skins"))
	_boton("Extras", _ir.bind("extras"))
	_boton("Opciones", _ir.bind("opciones"))
	if not OS.has_feature("web") and not OS.has_feature("mobile"):
		_boton("Salir", _salir)
	primero.grab_focus.call_deferred()


func _editor_menu():
	_titulo("Editor")
	var primero = _boton("Editor de Chapters", _editor_chapters)
	if Formato.editor_visible() or not Formato.listar().is_empty():
		_boton("Mapas", _mapas)
	_boton("Volver", _ir.bind("principal"))
	primero.grab_focus.call_deferred()


func _prototipos():
	_titulo("Prototipos")
	var primero = null
	if Game.progreso > 0:
		var texto = "Continuar campaña"
		if Game.any_completado and Game.progreso == Game.CAMPANA.find("sinaloa"):
			texto = "Continuar: ¿patear a Ziegler?"
		elif Game.rapido_vigente():
			texto = "Continuar (guardado rápido)"
		primero = _boton(texto, Game.continuar_campana)
	var nueva = _boton("Campaña: nueva partida", Game.nueva_campana)
	if primero == null:
		primero = nueva
	if Game.roguelite_abierto():
		_boton("Roguelite: la ruta a Sonora (récord: %d)" % Game.mejor_puntaje, Game.nueva_carrera)
	else:
		var cerrado = _boton("Roguelite: se abre al llegar a Sinaloa", Callable())
		cerrado.disabled = true
		cerrado.focus_mode = Control.FOCUS_NONE
	_boton("Volver", _ir.bind("principal"))
	primero.grab_focus.call_deferred()


func _mapa_mexico():
	Game.ir_a.emit("mapa_mexico")


func _editor_chapters():
	Game.ir_a.emit("editor_chapters")


func _mapas():
	Game.ir_a.emit("mapas")


func _skins():
	_titulo("Skins de Kiu")
	_imagen_kiu()
	var primero = null
	for i in NOMBRES_SKIN.size():
		var marca = "  (puesta)" if i == Game.skin else ""
		var b = _boton(NOMBRES_SKIN[i] + marca, _elegir_skin.bind(i))
		if primero == null:
			primero = b
	_boton("Volver", _ir.bind("principal"))
	primero.grab_focus.call_deferred()


func _elegir_skin(indice):
	Game.skin = indice
	Game.guardar()
	Sonido.efecto("cacareo")
	_ir("skins")


func _extras():
	_titulo("Extras")
	_nota("DLC de soundtrack: próximamente\nDLC de más aventuras y niveles: próximamente\nSkins para personajes: próximamente más")
	_nota("Demo: si te gusta, compra el juego completo (pago único: $X)")
	_boton("Créditos", _ir.bind("creditos"))
	_boton("Volver", _ir.bind("principal")).grab_focus.call_deferred()


## Las licencias CC BY obligan a dar crédito: no quites esta pantalla.
func _creditos():
	_titulo("Créditos", 18)
	_nota("Música original: eviecamila\n(boss1, coyeye, menu, overworld y sigilo)")
	_nota("Música provisional: escape, granja y piano")
	_nota("Fuente: Pixelify Sans, licencia SIL OFL 1.1")
	_nota("Cacareos: «20110503_clucking.01.wav» de dobroide\nfreesound.org/s/120583 · CC BY 4.0")
	_nota("Madera: «Hammer Wood Repeated .wav» de YevashenPillay\nfreesound.org/s/655915 · CC BY 4.0")
	_nota("Derrota: «8-Bit Fast Pulses Squarewave Highest» de timgormly\nfreesound.org/s/181848 · CC0")
	_nota("CC BY 4.0: creativecommons.org/licenses/by/4.0")
	_boton("Volver", _ir.bind("extras")).grab_focus.call_deferred()


func _opciones():
	_titulo("Opciones")
	var b = _boton("Música: %d%%" % roundi(Game.volumen_musica * 100.0), _musica)
	_boton("Efectos: %d%%" % roundi(Game.volumen_sfx * 100.0), _efectos)
	_boton("Texto: %s" % Game.nombre_velocidad_texto(), _texto)
	_boton("Dificultad: %s" % Game.nombre_dificultad(), _dificultad)
	if Game.es_chill():
		_boton("Límites de tiempo: %s" % ("Sí" if Game.chill_con_tiempo else "No"), _chill_tiempo)
	# Ventana y pantalla completa solo existen en compu (no en el celular ni en la web).
	if Game.puede_ventana():
		_boton("Pantalla completa: %s (F11)" % ("Sí" if Game.pantalla_completa else "No"), _completa)
		_boton("Tamaño de ventana: %s" % Game.texto_ventana(), _ventana)
	_boton("Controles", _ir.bind("controles"))
	# Solo aparece al correr desde el editor, nunca en el juego exportado.
	if OS.is_debug_build():
		_boton("Pruebas (solo en el editor)", _ir.bind("pruebas"))
	_boton("Volver", _ir.bind("principal"))
	b.grab_focus.call_deferred()


func _controles():
	_titulo("Controles")
	var b = _boton("Controles táctiles: %s" % Game.texto_tactil(), _tactil)
	_boton("Personalizar controles táctiles", _personalizar_tactiles)
	_boton("Teclado", _ir.bind("teclado"))
	_boton("Mando", _ir.bind("mando"))
	_boton("Volver", _ir.bind("opciones"))
	if aviso_controles != "":
		var av = UI.parrafo(aviso_controles, 11, UI.ACENTO)
		av.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(av)
	elif Game.es_movil() and not Game.tiene_input_fisico():
		_nota("En móvil, desactivar controles táctiles está protegido salvo si conectas un mando o teclado/mouse físico.")
	_nota("Auto: los controles táctiles salen al tocar la pantalla y se esconden si usas teclado o mando.")
	_nota("En una compu, con los táctiles prendidos el mouse hace de dedo.")
	_nota(Game.ayuda_controles())
	b.grab_focus.call_deferred()


## Una cuadrícula de botones de 2 columnas: nombre de la acción y su tecla o botón.
func _cuadricula(acciones: Array, textos: Array) -> GridContainer:
	var tabla = GridContainer.new()
	tabla.columns = 2
	tabla.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabla.add_theme_constant_override("h_separation", 6)
	tabla.add_theme_constant_override("v_separation", 4)
	col.add_child(tabla)
	for i in acciones.size():
		var b = UI.boton("%s\n%s" % [Game.CONTROLES[acciones[i]][0], textos[i]],
			_capturar.bind(acciones[i]), 11)
		b.pressed.connect(Sonido.efecto.bind("boton"))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabla.add_child(b)
	return tabla


func _teclado():
	_titulo("Teclado", 18)
	var acciones = Game.CONTROLES.keys()
	var textos = []
	for accion in acciones:
		textos.append("Pulsa una tecla" if accion == capturando else Game.nombres_de(accion, 2))
	_cuadricula(acciones, textos)
	_nota("Pulsa la tecla nueva (Esc cancela). F11 es pantalla completa." if capturando != ""
		else "Elige una acción y pulsa su tecla nueva.")
	_boton("Restablecer teclas", _restablecer_teclas)
	_boton("Volver", _ir.bind("controles"))
	_enfocar_numero.call_deferred(0)


func _mando():
	_titulo("Mando", 18)
	var acciones = Game.BOTONES_CAMBIABLES
	var textos = []
	for accion in acciones:
		textos.append("Pulsa un botón" if accion == capturando else Game.nombres_boton_de(accion))
	_cuadricula(acciones, textos)
	_nota("Pulsa el botón nuevo (Esc o Start cancela)." if capturando != ""
		else "El movimiento es la cruceta y el stick izquierdo.")
	if Input.get_connected_joypads().is_empty():
		_nota("No veo ningún mando conectado.")
	_boton("Restablecer mando", _restablecer_botones)
	_boton("Volver", _ir.bind("controles"))
	_enfocar_numero.call_deferred(0)


func _capturar(accion):
	capturando = accion
	_ir(actual)


func _terminar_captura():
	capturando = ""
	esperar = 0.35
	_ir(actual)


## Mientras se espera una tecla o un botón, ese evento se queda aquí.
func _input(event):
	if capturando == "":
		return
	if actual == "teclado" and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_F11:
			return
		get_viewport().set_input_as_handled()
		if event.physical_keycode != KEY_ESCAPE:
			Game.poner_tecla(capturando, event.physical_keycode)
			Sonido.efecto("ok")
		_terminar_captura()
	elif actual == "mando" and event is InputEventKey and event.pressed and not event.echo \
			and event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_terminar_captura()
	elif actual == "mando" and event is InputEventJoypadButton and event.pressed:
		get_viewport().set_input_as_handled()
		# La cruceta es el movimiento y no se cambia. Start cancela.
		var indice = int(event.button_index)
		if indice == JOY_BUTTON_START:
			_terminar_captura()
		elif indice < JOY_BUTTON_DPAD_UP or indice > JOY_BUTTON_DPAD_RIGHT:
			Game.poner_boton(capturando, indice)
			Sonido.efecto("ok")
			_terminar_captura()


func _restablecer_teclas():
	Game.restablecer_teclas()
	_ir("teclado")


func _restablecer_botones():
	Game.restablecer_botones()
	_ir("mando")


func _pruebas():
	_titulo("Pruebas", 18)
	_nota("Saltar directo a una parte. No toca tu partida guardada.")
	var tabla = GridContainer.new()
	tabla.columns = 2
	tabla.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(tabla)
	var primero = null
	for par in [["Arranque", "arranque"], ["Formulario", "formulario"], ["Smartwatch", "reloj"],
			["Viaje", "viaje"], ["Decisión en Sinaloa", "sinaloa"], ["Jefe final", "jefe"],
			["Computadoras", "laboratorio"]]:
		var b = UI.boton(par[0], Game.probar.bind(par[1]), 13)
		b.pressed.connect(Sonido.efecto.bind("boton"))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabla.add_child(b)
		if primero == null:
			primero = b
	_boton("Roguelite abierto para probar: %s" % ("Sí" if Game.abrir_todo else "No"), _abrir_todo)
	_boton("Volver", _ir.bind("opciones"))
	primero.grab_focus.call_deferred()


func _abrir_todo():
	Game.abrir_todo = not Game.abrir_todo
	_ir("pruebas")


func _musica():
	Game.volumen_musica = Game.siguiente_volumen(Game.volumen_musica)
	Sonido.aplicar_volumen()
	Game.guardar_ajustes()
	_ir("opciones")


func _efectos():
	Game.volumen_sfx = Game.siguiente_volumen(Game.volumen_sfx)
	Game.guardar_ajustes()
	_ir("opciones")


func _texto():
	Game.siguiente_velocidad_texto()
	_ir("opciones")


func _dificultad():
	Game.siguiente_dificultad()
	_ir("opciones")


func _chill_tiempo():
	Game.chill_con_tiempo = not Game.chill_con_tiempo
	Game.guardar_ajustes()
	_ir("opciones")


func _completa():
	Game.alternar_pantalla_completa()
	_ir("opciones")


func _ventana():
	Game.siguiente_tamano()
	_ir("opciones")


func _tactil():
	aviso_controles = Game.siguiente_tactil()
	_ir("controles")


func _personalizar_tactiles():
	Game.ir_a.emit("editor_controles")


func _salir():
	get_tree().quit()
