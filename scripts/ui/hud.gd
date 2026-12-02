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
var tactil_nodo: Control = null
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

	if Game.tactil:
		tactil_nodo = Tactil.new()
		raiz.add_child(tactil_nodo)

	objetivo_lbl = UI.parrafo("", 12, UI.ACENTO)
	raiz.add_child(objetivo_lbl)
	UI.anclar(objetivo_lbl, [0.0, 0.0, 0.62, 0.0], [8, 6, 0, 40])

	contador_lbl = UI.etiqueta("", 11)
	contador_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	raiz.add_child(contador_lbl)
	UI.anclar(contador_lbl, [0.6, 0.0, 1.0, 0.0], [0, 34, -8, 70])

	# En pantalla táctil no hay tecla de pausa: va un botón.
	if Game.tactil:
		var pausa_btn = UI.boton("II", alternar_pausa, 12)
		pausa_btn.focus_mode = Control.FOCUS_NONE
		raiz.add_child(pausa_btn)
		UI.anclar(pausa_btn, [1.0, 0.0, 1.0, 0.0], [-36, 4, -6, 30])

	orden_panel = PanelContainer.new()
	orden_panel.add_theme_stylebox_override("panel", UI.estilo(Color("7a1f35"), UI.ACENTO))
	orden_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(orden_panel)
	UI.anclar(orden_panel, [0.3, 0.0, 0.7, 0.0], [0, 74, 0, 114])
	var col = VBoxContainer.new()
	orden_panel.add_child(col)
	orden_lbl = UI.etiqueta("", 12)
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
	UI.anclar(fila_pista, [0.0, 1.0, 1.0, 1.0], [0, -36, 0, -4])
	pista_icono = UI.imagen("res://assets/ui/tecla_e.png", Vector2(32, 32))
	pista_icono.visible = false
	fila_pista.add_child(pista_icono)
	pista_lbl = UI.etiqueta("", 12)
	pista_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fila_pista.add_child(pista_lbl)

	inventario = Inventario.new()
	raiz.add_child(inventario)
	UI.anclar(inventario, [0.5, 1.0, 0.5, 1.0], [-97, -34, 98, -4])

	aviso_lbl = UI.etiqueta("", 15, UI.ACENTO)
	aviso_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	raiz.add_child(aviso_lbl)
	UI.anclar(aviso_lbl, [0.0, 0.34, 1.0, 0.34], [0, 0, 0, 30])

	# Aquí se cuelgan pantallas 2D (el reloj); queda debajo del diálogo.
	extra = Control.new()
	extra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(extra)
	extra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	dialogo = Dialogo.new()
	raiz.add_child(dialogo)


func _process(delta):
	if tiempo_aviso > 0.0:
		tiempo_aviso -= delta
		if tiempo_aviso <= 0.0:
			aviso_lbl.text = ""
	if Input.is_action_just_pressed("kk_pausa") and not en_derrota:
		alternar_pausa()
	elif get_tree().paused and not en_derrota and Input.is_action_just_pressed("kk_b"):
		# Al final del cuadro, para que esa B no la reciba nadie más.
		alternar_pausa.call_deferred()
	var estorba = dialogo.abierto or capa_modal != null or _pantalla_encima()
	inventario.visible = inventario.activo and not estorba
	fila_pista.visible = not estorba
	# Con inventario, el letrero de acción sube para no taparlo.
	fila_pista.offset_top = -70.0 if inventario.activo else -36.0
	fila_pista.offset_bottom = -36.0 if inventario.activo else -4.0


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


## El plataformero de la computadora necesita ver los controles táctiles encima.
func tactil_encima(si):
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
	var col = UI.columna(capa_modal, 320, 8)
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
	modal("¿Volver al checkpoint?", "Pierdes lo que hiciste desde el último checkpoint.",
		[["Sí, volver", _volver_al_punto], ["No, seguir aquí", _pausa]], [["A", "Elegir"]], 1)


func _volver_al_punto():
	get_tree().paused = false
	al_punto.call()


func _texto_salir() -> String:
	return "Volver al editor" if Game.destino_salir() == "editor" else "Menú principal"


func _al_menu():
	get_tree().paused = false
	Game.ir_a.emit(Game.destino_salir())
