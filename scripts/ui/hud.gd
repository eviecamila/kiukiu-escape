extends CanvasLayer
## Interfaz sobre el mundo: objetivo, contadores, órdenes, avisos, diálogo y pausa.

const UI = preload("res://scripts/ui/ui.gd")
const Dialogo = preload("res://scripts/ui/dialogo.gd")
const Tactil = preload("res://scripts/ui/tactil.gd")
const Inventario = preload("res://scripts/ui/inventario.gd")
const Guia = preload("res://scripts/ui/guia.gd")
const PREFIJO_ACCION = "[Acción] "

var raiz: Control
var extra: Control
var objetivo_lbl: Label
var contador_lbl: Label
var pista_lbl: Label
var pista_icono: TextureRect
var icono_tecla: Texture2D
var icono_boton: Texture2D
var fila_pista: HBoxContainer
var inventario
var aviso_lbl: Label
var orden_panel: PanelContainer
var orden_lbl: Label
var orden_barra: ProgressBar
var dialogo
var capa_modal: Control = null
var fade_rect: ColorRect = null
var fade_tween: Tween = null
var tactil_nodo: Control = null
var pausa_btn: Button = null
var editor_btn: Button = null
var inv_menu: Control = null
var inv_botones: Array = []
var tactil_arriba = false
var tiempo_aviso = 0.0
var en_derrota = false
## Lo que hace "Volver al punto de control" en la pausa. Vacío: el botón no sale.
var al_punto: Callable = Callable()


func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	raiz = Control.new()
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	Game.tactil_cambio.connect(_tactil_cambio)
	Game.layout_tactil_cambio.connect(_actualizar_boton_pausa)
	raiz.resized.connect(_actualizar_layout_hud)
	if Game.tactil:
		tactil_nodo = Tactil.new()
		raiz.add_child(tactil_nodo)

	objetivo_lbl = UI.parrafo("", UI.tam_texto(12), UI.ACENTO)
	raiz.add_child(objetivo_lbl)
	UI.anclar_porcentaje(objetivo_lbl, 0.015, 0.015, 0.62, 0.12)

	contador_lbl = UI.etiqueta("", UI.tam_texto(11))
	contador_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	raiz.add_child(contador_lbl)
	UI.anclar_porcentaje(contador_lbl, 0.58, 0.10, 0.985, 0.22)

	# En pantalla táctil no hay tecla de pausa: va un botón.
	if Game.tactil:
		_poner_boton_pausa()
	if Game.puede_ir_al_editor():
		_poner_boton_editor()

	orden_panel = PanelContainer.new()
	orden_panel.add_theme_stylebox_override("panel", UI.estilo(Color("7a1f35"), UI.ACENTO))
	orden_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(orden_panel)
	UI.anclar_porcentaje(orden_panel, 0.28, 0.20, 0.72, 0.32)
	var col = VBoxContainer.new()
	orden_panel.add_child(col)
	orden_lbl = UI.etiqueta("", UI.tam_texto(12))
	orden_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(orden_lbl)
	orden_barra = ProgressBar.new()
	orden_barra.show_percentage = false
	orden_barra.max_value = 1.0
	orden_barra.step = 0.01
	orden_barra.custom_minimum_size = Vector2(0, 6)
	col.add_child(orden_barra)
	orden_panel.visible = false

	icono_tecla = load("res://assets/ui/tecla_e.png")
	icono_boton = load("res://assets/ui/tecla_a.png")
	fila_pista = HBoxContainer.new()
	fila_pista.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_pista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(fila_pista)
	UI.anclar_porcentaje(fila_pista, 0.05, 0.89, 0.95, 0.985)
	var tam_icono = maxf(28.0, UI.tam_viewport(self).y * 0.085)
	pista_icono = UI.imagen("res://assets/ui/tecla_e.png", Vector2(tam_icono, tam_icono))
	pista_icono.visible = false
	fila_pista.add_child(pista_icono)
	pista_lbl = UI.etiqueta("", UI.tam_texto(12))
	pista_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fila_pista.add_child(pista_lbl)

	inventario = Inventario.new()
	raiz.add_child(inventario)
	_actualizar_layout_hud()

	aviso_lbl = UI.etiqueta("", UI.tam_texto(15), UI.ACENTO)
	aviso_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	raiz.add_child(aviso_lbl)
	UI.anclar_porcentaje(aviso_lbl, 0.04, 0.33, 0.96, 0.43)

	# Aquí se cuelgan pantallas 2D (el reloj); queda debajo del diálogo.
	extra = Control.new()
	extra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(extra)
	extra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	fade_rect = ColorRect.new()
	fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fade_rect)

	dialogo = Dialogo.new()
	raiz.add_child(dialogo)


func _process(delta):
	if tiempo_aviso > 0.0:
		tiempo_aviso -= delta
		if tiempo_aviso <= 0.0:
			aviso_lbl.text = ""
	_actualizar_menu_inventario()
	if Input.is_action_just_pressed("kk_pausa") and not en_derrota:
		alternar_pausa()
	elif get_tree().paused and not en_derrota and Input.is_action_just_pressed("kk_b"):
		# Al final del cuadro, para que esa B no la reciba nadie más.
		alternar_pausa.call_deferred()
	var estorba = dialogo.abierto or capa_modal != null or _pantalla_encima()
	inventario.visible = inventario.activo and not estorba
	fila_pista.visible = not estorba
	# Con inventario, el letrero de acción sube en porcentaje para no taparlo.
	fila_pista.anchor_top = 0.78 if inventario.activo else 0.89
	fila_pista.anchor_bottom = 0.88 if inventario.activo else 0.985
	fila_pista.offset_top = 0.0
	fila_pista.offset_bottom = 0.0


## ¿Hay una pantalla 2D (reloj o computadora) tapando el mundo?
func _pantalla_encima() -> bool:
	for hijo in extra.get_children():
		if hijo.visible:
			return true
	return false


func objetivo(texto):
	objetivo_lbl.text = texto


func contadores(texto):
	contador_lbl.text = texto


## Si el texto empieza con "[Acción] ", se cambia por el ícono del botón.
## Si cambiaste la tecla A, el dibujo de la E ya no sirve: ahí se escribe tu tecla.
func pista(texto):
	var con_accion = texto.begins_with(PREFIJO_ACCION)
	var teclado = not (Game.tactil or Game.con_mando)
	var sin_icono = con_accion and teclado and not Game.teclas_de("kk_accion").has(KEY_E)
	pista_icono.visible = con_accion and not sin_icono
	pista_icono.texture = icono_tecla if teclado else icono_boton
	var cuerpo = texto.trim_prefix(PREFIJO_ACCION)
	if sin_icono:
		cuerpo = "[%s] %s" % [Game.nombres_de("kk_accion", 1), cuerpo]
	pista_lbl.text = cuerpo


func aviso(texto, segundos = 2.2):
	aviso_lbl.text = texto
	tiempo_aviso = segundos


func orden(texto, fraccion):
	orden_panel.visible = true
	orden_lbl.text = texto
	orden_barra.value = fraccion


func quitar_orden():
	orden_panel.visible = false


func _poner_boton_editor():
	if editor_btn != null and is_instance_valid(editor_btn):
		editor_btn.queue_free()
	editor_btn = UI.boton("✎ Editor", _ir_editor_directo, 12)
	editor_btn.focus_mode = Control.FOCUS_NONE
	editor_btn.modulate.a = 0.88
	raiz.add_child(editor_btn)
	UI.anclar_porcentaje(editor_btn, 0.015, 0.095, 0.16, 0.175)


func _ir_editor_directo():
	get_tree().paused = false
	Game.ir_al_editor()


func _poner_boton_pausa():
	if pausa_btn != null and is_instance_valid(pausa_btn):
		pausa_btn.queue_free()
	pausa_btn = UI.boton("II", alternar_pausa, 13)
	pausa_btn.focus_mode = Control.FOCUS_NONE
	raiz.add_child(pausa_btn)
	_actualizar_boton_pausa()


func _actualizar_layout_hud():
	if inventario != null and is_instance_valid(inventario):
		var inv_tam = inventario.custom_minimum_size
		UI.anclar(inventario, [0.5, 0.985, 0.5, 0.985], [-inv_tam.x / 2.0, -inv_tam.y, inv_tam.x / 2.0, 0.0])
	_actualizar_boton_pausa()


func _actualizar_boton_pausa():
	if pausa_btn == null or not is_instance_valid(pausa_btn):
		return
	var cfg = Game.obtener_layout_control("kk_pausa")
	var pos = cfg.get("pos", [0.94, 0.08])
	var escala = float(cfg.get("escala", 1.0))
	var opacidad = float(cfg.get("opacidad", 0.85))
	var vp = raiz.size if raiz.size.x > 10.0 else UI.tam_viewport(self)
	var base_lado = maxf(30.0, minf(vp.x, vp.y) * 0.095) * escala
	var ancho_b = base_lado * 1.1
	var alto_b = base_lado
	pausa_btn.custom_minimum_size = Vector2(ancho_b, alto_b)
	pausa_btn.modulate.a = clampf(opacidad, 0.2, 1.0)
	var cx = clampf(float(pos[0]), 0.04, 0.96)
	var cy = clampf(float(pos[1]), 0.05, 0.95)
	UI.anclar(pausa_btn, [cx, cy, cx, cy], [-ancho_b / 2.0, -alto_b / 2.0, ancho_b / 2.0, alto_b / 2.0])


## En Auto, los controles táctiles aparecen al primer toque y se esconden con el teclado o el mando.
func _tactil_cambio():
	if Game.tactil and tactil_nodo == null:
		tactil_nodo = Tactil.new()
		raiz.add_child(tactil_nodo)
		raiz.move_child(tactil_nodo, extra.get_index() if tactil_arriba else 0)
		_poner_boton_pausa()
	elif not Game.tactil and tactil_nodo != null:
		tactil_nodo.queue_free()
		tactil_nodo = null
		if pausa_btn != null:
			pausa_btn.queue_free()
			pausa_btn = null


## El plataformero de la computadora necesita ver los controles táctiles encima.
func tactil_encima(si):
	tactil_arriba = si
	if tactil_nodo != null:
		raiz.move_child(tactil_nodo, extra.get_index() if si else 0)


## La pantalla se oscurece, pasa algo y vuelve (para cambiar de piso). Con await.
func parpadeo(en_medio: Callable):
	var velo = ColorRect.new()
	velo.color = Color(0.03, 0.02, 0.08, 0.0)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(velo)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var paso = create_tween()
	paso.tween_property(velo, "color:a", 1.0, 0.22)
	paso.tween_callback(en_medio)
	paso.tween_interval(0.1)
	paso.tween_property(velo, "color:a", 0.0, 0.25)
	paso.tween_callback(velo.queue_free)
	await paso.finished


func ocupado() -> bool:
	return dialogo.abierto or capa_modal != null


## botones = [[texto, Callable], ...]. Un tercer dato (false) apaga el botón. Dos botones
## lado a lado van como una fila: [[[texto, Callable], [texto, Callable]], ...].
## foco: cuál botón (contándolos todos) queda seleccionado.
func modal(titulo, detalle, botones, ayuda = [["A", "Elegir"]], foco = 0, tam_detalle = 13):
	_quitar_modal()
	capa_modal = Control.new()
	raiz.add_child(capa_modal)
	capa_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var velo = ColorRect.new()
	velo.color = Color(0.03, 0.02, 0.08, 0.85)
	capa_modal.add_child(velo)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var ancho_modal = roundi(UI.tam_viewport(self).x * (0.68 if Game.es_movil() else 0.54))
	var col = UI.columna(capa_modal, ancho_modal, 8)
	var t = UI.etiqueta(titulo, 22, UI.ACENTO)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(t)
	var d = UI.parrafo(detalle, tam_detalle)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(d)
	var todos = []
	for par in botones:
		if par[0] is Array:
			var fila = HBoxContainer.new()
			fila.add_theme_constant_override("separation", 6)
			col.add_child(fila)
			for sub in par:
				todos.append(_boton_modal(sub, fila))
		else:
			todos.append(_boton_modal(par, col))
	var guia = Guia.new()
	col.add_child(guia)
	guia.poner(ayuda)
	_enfocar_modal.call_deferred(todos, foco)


func _boton_modal(par, padre) -> Button:
	var b = UI.boton(par[0], par[1], 13)
	b.pressed.connect(Sonido.efecto.bind("boton"))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if par.size() > 2 and not par[2]:
		b.disabled = true
		b.focus_mode = Control.FOCUS_NONE
	padre.add_child(b)
	return b


## Selecciona el botón pedido; si está apagado, el siguiente que sirva.
func _enfocar_modal(todos, foco):
	for i in todos.size():
		var b = todos[(foco + i) % todos.size()]
		if is_instance_valid(b) and not b.disabled:
			b.grab_focus()
			return


func _quitar_modal():
	if capa_modal != null:
		raiz.remove_child(capa_modal)
		capa_modal.queue_free()
		capa_modal = null


func derrota(motivo, texto_boton, reintentar: Callable):
	en_derrota = true
	if Game.es_chill():
		# «Ando chill»: no hay pantalla de "Perdiste". Un aviso y se vuelve a intentar solo.
		aviso("%s Sin estrés, otra vez." % motivo, 1.4)
		await get_tree().create_timer(1.4).timeout
		en_derrota = false
		reintentar.call()
		return
	modal("Perdiste", motivo, [[texto_boton, reintentar], [_texto_salir(), _al_menu]])


func alternar_pausa():
	if en_derrota:
		return
	if get_tree().paused:
		get_tree().paused = false
		_quitar_modal()
		if dialogo.abierto:
			dialogo.enfocar()
	else:
		get_tree().paused = true
		_pausa()


## La pausa. foco: "continuar", "punto", "rapido", "musica" o "efectos".
func _pausa(foco = "continuar", mensaje = ""):
	var botones = [["Continuar", alternar_pausa]]
	var lugar = {"continuar": 0}
	if al_punto.is_valid():
		lugar["punto"] = botones.size()
		botones.append(["Volver al punto de control", _pedir_punto])
	if Game.rapido_en_pantalla():
		lugar["rapido"] = botones.size()
		botones.append([Game.texto_rapido(), _guardar_rapido, Game.rapido_disponible()])
	lugar["musica"] = botones.size()
	lugar["efectos"] = botones.size() + 1
	botones.append([
		["Música: %d%%" % roundi(Game.volumen_musica * 100.0), _cambiar_volumen.bind("musica")],
		["Efectos: %d%%" % roundi(Game.volumen_sfx * 100.0), _cambiar_volumen.bind("efectos")]])
	# En los mapas propios el mouse se ve siempre (hay que poder apretar los botones).
	var propio = Game.es_mapa_propio()
	if propio:
		lugar["raton"] = botones.size()
		botones.append(["Ocultar mouse: %s" % ("sí" if Game.ocultar_raton else "no"), _alternar_raton])
		botones.append(["Salir...", _pedir_salida])
	else:
		botones.append([_texto_salir(), _al_menu])
	var detalle = Game.ayuda_controles()
	if mensaje != "":
		detalle = mensaje + "\n" + detalle
	modal("Pausa", detalle, botones, [["A", "Elegir"], ["B", "Continuar"]], lugar.get(foco, 0), 11)


func _cambiar_volumen(cual):
	if cual == "musica":
		Game.volumen_musica = Game.siguiente_volumen(Game.volumen_musica)
		Sonido.aplicar_volumen()
	else:
		Game.volumen_sfx = Game.siguiente_volumen(Game.volumen_sfx)
	Game.guardar_ajustes()
	_pausa(cual)


func _guardar_rapido():
	if Game.guardar_rapido():
		_pausa("rapido", "Guardado rápido hecho: es tu último checkpoint.")
	else:
		_pausa("rapido", "Todavía no se puede guardar.")


func _pedir_punto():
	if Game.puede_ir_al_editor():
		modal("¿Qué quieres hacer?", "Volver al checkpoint pierde lo que hiciste desde el último.",
			[["Volver al checkpoint", _volver_al_punto], ["Ir al editor", _al_editor],
				["Seguir aquí", _pausa]], [["A", "Elegir"]], 0)
		return
	modal("¿Volver al checkpoint?", "Pierdes lo que hiciste desde el último checkpoint.",
		[["Sí, volver", _volver_al_punto], ["No, seguir aquí", _pausa]], [["A", "Elegir"]], 1)


func _volver_al_punto():
	get_tree().paused = false
	al_punto.call()


## Ocultar o mostrar el mouse en los mapas propios (se guarda con los ajustes).
func _alternar_raton():
	Game.ocultar_raton = not Game.ocultar_raton
	Game.aplicar_raton()
	Game.guardar_ajustes()
	_pausa("raton")


## En un mapa propio, salir pregunta a dónde: depende de dónde se abrió.
func _pedir_salida():
	var botones = []
	if Game.mapa_origen == "editor":
		botones.append(["Volver al editor", _al_editor])
	else:
		botones.append(["Lista de mapas", _a_pantalla.bind("mapas")])
		if Game.puede_ir_al_editor():
			botones.append(["Abrir en el editor", _al_editor])
	botones.append(["Menú principal", _a_pantalla.bind("menu")])
	botones.append(["Seguir aquí", _pausa])
	modal("¿A dónde vas?", "Lo que no hayas pasado se pierde.", botones,
		[["A", "Elegir"]], 0)


func _al_editor():
	get_tree().paused = false
	Game.ir_al_editor()


func _a_pantalla(id):
	get_tree().paused = false
	Game.ir_a.emit(id)


func _texto_salir() -> String:
	return "Volver al editor" if Game.destino_salir() == "editor" else "Menú principal"


func _al_menu():
	get_tree().paused = false
	Game.ir_a.emit(Game.destino_salir())


func _actualizar_menu_inventario():
	if en_derrota or get_tree().paused or dialogo.abierto or capa_modal != null:
		if inv_menu != null:
			_cerrar_menu_inventario()
		return
	var holdeando = Input.is_action_pressed("kk_inv")
	if holdeando and inv_menu == null and inventario != null and inventario.visible:
		_abrir_menu_inventario()
	elif not holdeando and inv_menu != null:
		_cerrar_menu_inventario()
	elif inv_menu != null:
		if Input.is_action_just_pressed("kk_izq"):
			_elegir_casilla_inv((inventario.seleccionada - 1 + inventario.CASILLAS) % inventario.CASILLAS)
		elif Input.is_action_just_pressed("kk_der"):
			_elegir_casilla_inv((inventario.seleccionada + 1) % inventario.CASILLAS)


func _abrir_menu_inventario():
	inv_menu = Control.new()
	inv_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(inv_menu)
	var velo = ColorRect.new()
	velo.color = Color(0.04, 0.03, 0.10, 0.74)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inv_menu.add_child(velo)
	var col = UI.columna(inv_menu, 420, 8)
	var tit = UI.etiqueta("Elegir del inventario (suelta Espacio para cerrar)", 14, UI.ACENTO)
	tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(tit)
	var fila = HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 6)
	col.add_child(fila)
	inv_botones = []
	for i in inventario.CASILLAS:
		var nombre = "Vacío"
		if i < inventario.cosas.size():
			var c = inventario.cosas[i]
			nombre = "%s (%d)" % [str(c["id"]).capitalize(), int(c["cantidad"])]
		var b = UI.boton("%d: %s" % [i + 1, nombre], _elegir_casilla_inv.bind(i), 11)
		b.focus_mode = Control.FOCUS_NONE
		fila.add_child(b)
		inv_botones.append(b)
	_resaltar_botones_inv()


func _elegir_casilla_inv(idx: int):
	if inventario != null:
		inventario.seleccionada = clampi(idx, 0, inventario.CASILLAS - 1)
		inventario.queue_redraw()
	_resaltar_botones_inv()


func _resaltar_botones_inv():
	for i in inv_botones.size():
		var b: Button = inv_botones[i]
		if is_instance_valid(b):
			b.modulate = UI.ACENTO if i == inventario.seleccionada else Color.WHITE


func _cerrar_menu_inventario():
	if inv_menu != null and is_instance_valid(inv_menu):
		inv_menu.queue_free()
	inv_menu = null
	inv_botones = []


## Oscurece la pantalla dejando visible la caja de diálogo por encima.
func fade_out(segundos: float = 0.5):
	if fade_rect == null:
		return
	if fade_tween != null:
		fade_tween.kill()
	if segundos <= 0.01:
		fade_rect.color.a = 1.0
		return
	fade_tween = create_tween()
	fade_tween.tween_property(fade_rect, "color:a", 1.0, segundos)
	await fade_tween.finished


## Regresa la pantalla de negro a su estado normal.
func fade_in(segundos: float = 0.5):
	if fade_rect == null:
		return
	if fade_tween != null:
		fade_tween.kill()
	if segundos <= 0.01:
		fade_rect.color.a = 0.0
		return
	fade_tween = create_tween()
	fade_tween.tween_property(fade_rect, "color:a", 0.0, segundos)
	await fade_tween.finished
