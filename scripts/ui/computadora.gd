extends Control
## Base de las computadoras (pantalla 2D). Cada tipo de puzzle hereda de aquí.
## Uso: pon "opciones" (ver mapas/compu.gd), add_child, preparar(dificultad, semilla)
## y abrir(). Avisa con "resuelto", "cerrado" o "perdido".
## Para un puzzle nuevo: redefine titulo(), construir(), generar(), reiniciar() y actualizar().
## Aquí se manejan los formatos de reto: tiempo, vidas y "no la cagues".

signal resuelto
signal cerrado
## Se perdió el reto y esta computadora castiga con perder el nivel.
signal perdido(motivo)

const UI = preload("res://scripts/ui/ui.gd")
const Guia = preload("res://scripts/ui/guia.gd")
const Compu = preload("res://scripts/mapas/compu.gd")
const RelojArena = preload("res://scripts/ui/reloj_arena.gd")
const Vidas = preload("res://scripts/ui/vidas.gd")
const VERDE = Color("6dff9a")
const ROJO = Color("ff4d6d")
const LADO = 84

var opciones = Compu.NUEVA.duplicate(true)
var terminado = false
var dificultad = 2
var rng = RandomNumberGenerator.new()
var estado_lbl: Label
var ultimo: Control = null
## Lo que limita el reto (0 = sin límite) y lo que te queda.
var limites = {}
var vidas = 0
var tiempo = 0.0
## true: la próxima vez que se abra empieza un intento nuevo.
var repetir = false
var corazones: Control = null
var arena: Control = null
var cuenta_lbl: Label


func _ready():
	limites = Compu.limites_de_juego(opciones, Game.es_chill(), Game.chill_con_tiempo)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var velo = ColorRect.new()
	velo.color = Color(0.0, 0.04, 0.02, 0.9)
	add_child(velo)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var llena = es_pantalla_completa()
	var marco = PanelContainer.new()
	marco.add_theme_stylebox_override("panel", UI.estilo(Color("06140d"), VERDE, 2 if llena else 3))
	if llena:
		add_child(marco)
		marco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		var centro = CenterContainer.new()
		add_child(centro)
		centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		centro.add_child(marco)
	var col = VBoxContainer.new()
	col.custom_minimum_size = Vector2(0, 0) if llena else Vector2(340, 0)
	if llena:
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	marco.add_child(col)
	_cabecera(col)
	construir(col)
	estado_lbl = linea(col, "", 11)
	var guia = Guia.new()
	col.add_child(guia)
	guia.poner(ayuda())
	visible = false


## Título, con los corazones a la izquierda y el reloj de arena a la derecha.
func _cabecera(col):
	var texto = opciones["titulo"].strip_edges()
	texto = titulo() if texto == "" else "> " + texto
	if limites["vidas"] == 0 and limites["segundos"] == 0:
		linea(col, texto, 14)
		return
	var fila = HBoxContainer.new()
	col.add_child(fila)
	var izquierda = HBoxContainer.new()
	izquierda.custom_minimum_size = Vector2(LADO, 0)
	fila.add_child(izquierda)
	if limites["vidas"] > 0:
		corazones = Vidas.new()
		corazones.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		izquierda.add_child(corazones)
	var centro = linea(fila, texto, 14)
	centro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centro.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var derecha = HBoxContainer.new()
	derecha.custom_minimum_size = Vector2(LADO, 0)
	derecha.alignment = BoxContainer.ALIGNMENT_END
	fila.add_child(derecha)
	if limites["segundos"] > 0:
		cuenta_lbl = UI.etiqueta("", 15, ROJO)
		cuenta_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		derecha.add_child(cuenta_lbl)
		arena = RelojArena.new()
		derecha.add_child(arena)


# ------------------------------------------------------------ para redefinir
func es_pantalla_completa() -> bool:
	return false


func titulo() -> String:
	return "> COMPUTADORA"


## Botones que se explican abajo de la pantalla.
func ayuda() -> Array:
	return [["A", "Elegir"], ["B", "Salir"]]


func construir(_col):
	pass


func generar():
	pass


## Deja el puzzle como al principio.
func reiniciar():
	pass


func al_abrir():
	pass


func actualizar(_delta):
	pass


# ------------------------------------------------------------ común
func linea(col, texto, tam) -> Label:
	var lbl = UI.etiqueta(texto, tam, VERDE)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(lbl)
	return lbl


## nivel: entre más alto, más difícil.
func preparar(nivel, semilla = 0):
	dificultad = nivel
	if semilla != 0:
		rng.seed = semilla
	else:
		rng.randomize()
	terminado = false
	generar()
	nuevo_intento()


## Vidas y tiempo completos, y el puzzle como al principio.
func nuevo_intento():
	terminado = false
	repetir = false
	vidas = limites["vidas"]
	tiempo = float(limites["segundos"])
	estado_lbl.add_theme_color_override("font_color", VERDE)
	estado_lbl.text = ""
	_marcadores()
	reiniciar()


func _marcadores():
	if corazones != null:
		corazones.poner(vidas, limites["vidas"])
	if arena != null:
		arena.poner(tiempo, limites["segundos"])
		cuenta_lbl.text = arena.cuenta()
		cuenta_lbl.add_theme_color_override("font_color", arena.color())


func abrir():
	if repetir:
		nuevo_intento()
	visible = true
	al_abrir()
	if ultimo != null:
		ultimo.grab_focus()


func completar(mensaje):
	if terminado:
		return
	terminado = true
	var propio = opciones["mensaje"].strip_edges()
	estado_lbl.add_theme_color_override("font_color", VERDE)
	estado_lbl.text = mensaje if propio == "" else "> " + propio
	Sonido.efecto("checkpoint")
	var espera = create_tween()
	espera.tween_interval(1.2)
	await espera.finished
	resuelto.emit()


## Quita una vida. Regresa true si con eso se perdió (motivo es lo que se avisa).
func quitar_vida(motivo: String) -> bool:
	if limites["vidas"] == 0:
		return false
	vidas = maxi(0, vidas - 1)
	_marcadores()
	if vidas > 0:
		return false
	perder(motivo)
	return true


## Se acabó el reto: se avisa, se cierra y la próxima vez empieza de cero
## (o se pierde el nivel, según la computadora).
func perder(motivo: String):
	if terminado:
		return
	terminado = true
	var texto = "> " + motivo
	if opciones["reto"] == "perfecto":
		texto = "> LA CAGASTE: " + motivo
	estado_lbl.add_theme_color_override("font_color", ROJO)
	estado_lbl.text = texto
	Sonido.efecto("perder")
	var espera = create_tween()
	espera.tween_interval(1.8)
	await espera.finished
	repetir = true
	terminado = false
	if opciones["al_perder"] == "nivel":
		perdido.emit(motivo.left(1) + motivo.substr(1).to_lower() + ".")
	else:
		cerrado.emit()


## Salir a medias de un reto lo empieza de cero la próxima vez. Si la computadora
## castiga con perder el nivel, se queda como estaba (para que salir no la burle).
func salir():
	if terminado:
		return
	if opciones["reto"] != "libre" and opciones["al_perder"] == "reintentar":
		repetir = true
	cerrado.emit()


func _process(delta):
	if not visible or get_tree().paused:
		return
	# Recupera el foco al volver de la pausa.
	if ultimo != null and ultimo.is_visible_in_tree() and get_viewport().gui_get_focus_owner() == null:
		ultimo.grab_focus()
	if terminado or repetir:
		return
	if Input.is_action_just_pressed("kk_b"):
		salir()
		return
	if limites["segundos"] > 0:
		tiempo = maxf(0.0, tiempo - delta)
		_marcadores()
		if tiempo <= 0.0:
			perder("SE ACABÓ EL TIEMPO")
			return
	actualizar(delta)
