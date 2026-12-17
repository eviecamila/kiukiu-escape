extends Control
## Caja de diálogo. Se usa con: await dialogo.decir(...) / preguntar(...)
## El texto sale letra por letra. B lo muestra completo; A continúa.
## Si se piden varias líneas seguidas, la caja se queda abierta (es la misma).
## Un texto puede empezar con una cara: "[enojado] No hay excepciones."

signal avanzado
signal elegido(indice)
## Se avisa en cada línea, para que quien habla haga su gesto en el mapa.
signal linea(quien, cara)

const UI = preload("res://scripts/ui/ui.gd")
const Barrido = preload("res://scripts/ui/barrido.gd")
const Guia = preload("res://scripts/ui/guia.gd")
const CARAS = ["normal", "feliz", "triste", "enojado", "sorpresa", "duda", "amor", "nervioso"]
## Retratos opcionales: <personaje>_<cara>.png o <personaje>.png (48x48 queda bien).
const RETRATOS = "res://assets/retratos"

var abierto = false
## Cuenta las líneas que se han abierto (para saber si ya pidieron otra).
var turno = 0
var modo = ""
var lista = []
var panel: PanelContainer
var retrato: TextureRect
var quien_lbl: Label
var texto_lbl: Label
var opciones: VBoxContainer
var guia
var barrido


func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.estilo(Color(0.07, 0.05, 0.13, 0.9), UI.BORDE))
	add_child(panel)
	UI.anclar(panel, [0.08, 0.97, 0.92, 0.97], [0, 0, 0, 0])
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var fila = HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	panel.add_child(fila)
	var lado_retrato = maxf(44.0, UI.tam_viewport(self).y * 0.13)
	retrato = UI.imagen("res://assets/ui/tecla_a.png", Vector2(lado_retrato, lado_retrato))
	retrato.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	retrato.visible = false
	fila.add_child(retrato)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(col)
	quien_lbl = UI.etiqueta("", 12, UI.ACENTO)
	col.add_child(quien_lbl)
	texto_lbl = UI.parrafo("", 13)
	col.add_child(texto_lbl)
	opciones = VBoxContainer.new()
	opciones.add_theme_constant_override("separation", 3)
	col.add_child(opciones)
	guia = Guia.new()
	guia.alignment = BoxContainer.ALIGNMENT_END
	guia.custom_minimum_size = Vector2(0, 17)
	col.add_child(guia)
	barrido = Barrido.new()
	add_child(barrido)
	barrido.completo.connect(_al_completar)
	panel.visible = false


## "[enojado] Hola" -> ["enojado", "Hola"]. Otros corchetes se quedan como están.
static func separar_cara(texto: String) -> Array:
	if texto.begins_with("["):
		var fin = texto.find("]")
		if fin > 1:
			var posible = texto.substr(1, fin - 1).to_lower()
			if CARAS.has(posible):
				return [posible, texto.substr(fin + 1).strip_edges()]
	return ["", texto]


func decir(quien, texto, voz = ""):
	modo = "decir"
	_abrir(quien, texto, voz)
	await avanzado


func preguntar(quien, texto, nuevas, voz = ""):
	modo = "preguntar"
	lista = nuevas
	_abrir(quien, texto, voz)
	var respuesta = await elegido
	return respuesta


func _abrir(quien, texto, voz):
	turno += 1
	_limpiar()
	abierto = true
	panel.visible = true
	panel.offset_top = panel.offset_bottom
	var partes = separar_cara(texto)
	quien_lbl.text = quien
	# La narración no lleva nombre: así ocupa menos.
	quien_lbl.visible = quien != "Narración"
	_poner_retrato(quien, partes[0])
	guia.poner([["B", "Mostrar todo"]])
	barrido.empezar(texto_lbl, partes[1], quien, voz)
	linea.emit(quien, partes[0])


func _poner_retrato(quien, cara):
	var clave = Sonido.clave_voz(quien)
	var nombres = ["%s_%s" % [clave, cara if cara != "" else "normal"], clave]
	retrato.visible = false
	for nombre in nombres:
		var ruta = "%s/%s.png" % [RETRATOS, nombre]
		if ResourceLoader.exists(ruta):
			retrato.texture = load(ruta)
			retrato.visible = true
			return


func _al_completar():
	if modo == "decir":
		guia.poner([["A", "Continuar"]])
		return
	if modo != "preguntar":
		return
	var primero = null
	for i in lista.size():
		var b = UI.boton(lista[i], _elegir.bind(i), 12)
		opciones.add_child(b)
		if primero == null:
			primero = b
	guia.poner([["A", "Elegir"]])
	primero.grab_focus.call_deferred()


func _process(_delta):
	if not abierto or get_tree().paused:
		return
	if modo == "decir" and not barrido.corriendo and Input.is_action_just_pressed("kk_accion"):
		_avanzar()


func _avanzar():
	Sonido.efecto("boton")
	modo = ""
	var actual = turno
	avanzado.emit()
	# Si nadie pidió otra línea al recibir el aviso, se cierra.
	if turno == actual:
		_cerrar()


func _elegir(indice):
	Sonido.efecto("boton")
	modo = ""
	_limpiar()
	var actual = turno
	elegido.emit(indice)
	if turno == actual:
		_cerrar()


func _cerrar():
	abierto = false
	panel.visible = false
	barrido.parar()
	_limpiar()


func _limpiar():
	for hijo in opciones.get_children():
		hijo.visible = false
		hijo.queue_free()


## Devuelve el foco a la primera opción (por ejemplo, al salir de la pausa).
func enfocar():
	for hijo in opciones.get_children():
		if hijo.visible:
			hijo.grab_focus()
			return
