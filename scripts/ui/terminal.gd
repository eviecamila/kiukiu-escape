extends "res://scripts/ui/computadora.gd"
## Cambio de estados: una cuadrícula donde cada toque pasa la casilla y sus vecinas
## (arriba, abajo, izquierda y derecha) al siguiente estado. Se gana dejando todas
## en el estado meta. De fábrica es el de 9 módulos: OBEDECE y libre.

## Colores de los estados que no son la meta (la meta siempre es verde).
const FONDOS = [Color("7a1f35"), Color("1f3d7a"), Color("5a2a7a"), Color("7a4a14"),
	Color("14606a")]
const FONDO_META = Color("12402a")

var botones = []
var casillas = []
var inicio = []
## Toques que hay (0 = sin límite) y los que llevas.
var limite = 0
var movimientos = 0
var mov_lbl: Label
## Aviso si el estado inicial escrito no se pudo usar.
var nota = ""


func titulo() -> String:
	return "> TERMINAL DE MÓDULOS" if _es_de_fabrica() else "> TERMINAL DE ESTADOS"


func ayuda() -> Array:
	var pares = [["A", "Cambiar"]]
	if puede_reiniciar():
		pares.append(["X", "Reiniciar"])
	pares.append(["B", "Salir"])
	return pares


## Con toques contados no se reinicia: sería regresar los movimientos.
func puede_reiniciar() -> bool:
	return opciones["reto"] in ["libre", "tiempo"]


func _es_de_fabrica() -> bool:
	return opciones["estados"] == Compu.NUEVA["estados"] and opciones["meta"] == 0


func construir(col):
	var meta = opciones["estados"][opciones["meta"]]
	var texto = linea(col, "Deja todo en \"%s\".\nCada casilla cambia la suya y sus vecinas." % meta, 11)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var ancho = clampi(floori(520.0 / opciones["columnas"]) - 4, 44, 76)
	var alto = clampi(floori(200.0 / opciones["renglones"]) - 4, 24, 42)
	var tabla = GridContainer.new()
	tabla.columns = opciones["columnas"]
	tabla.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(tabla)
	var letra = _tamano_de_letra(ancho)
	for i in Compu.casillas(opciones):
		var b = UI.boton("", _tocar.bind(i), letra)
		b.custom_minimum_size = Vector2(ancho, alto)
		b.clip_text = true
		tabla.add_child(b)
		botones.append(b)
	mov_lbl = linea(col, "", 11)
	mov_lbl.visible = false


## Más chica mientras más largo sea el nombre de algún estado.
func _tamano_de_letra(ancho) -> int:
	var largo = 1
	for nombre in opciones["estados"]:
		largo = maxi(largo, nombre.length())
	return clampi(floori((ancho - 8) / (largo * 0.6)), 7, 12)


## dificultad = cuántas casillas hay que tocar como mínimo en un inicio al azar.
func generar():
	nota = ""
	var usar_escrito = not opciones["al_azar"] and not opciones["inicial"].is_empty()
	if usar_escrito:
		inicio = Compu.tablero(opciones)
		var s = _resolver(inicio)
		if not s["hay"] or s["toques"] == 0:
			usar_escrito = false
			nota = "El estado inicial no servía: salió uno al azar."
	if not usar_escrito:
		inicio = Compu.al_azar(opciones, dificultad, rng)
	limite = limites["movimientos"]
	if limites["justo"]:
		limite = _resolver(inicio)["toques"]
	elif limite > 0:
		# Nunca menos de los que de verdad se necesitan.
		limite = maxi(limite, _resolver(inicio)["toques"])


func _resolver(tablero: Array) -> Dictionary:
	return Compu.resolver(tablero, opciones["columnas"], opciones["renglones"],
		opciones["estados"].size(), opciones["meta"])


func reiniciar():
	if terminado:
		return
	casillas = inicio.duplicate()
	movimientos = 0
	estado_lbl.text = nota
	_pintar()


func al_abrir():
	var medio = floori(opciones["renglones"] / 2.0) * opciones["columnas"]
	ultimo = botones[medio + floori(opciones["columnas"] / 2.0)]


func actualizar(_delta):
	if puede_reiniciar() and Input.is_action_just_pressed("kk_extra"):
		Sonido.efecto("boton")
		reiniciar()


func _pintar():
	var meta = opciones["meta"]
	for i in botones.size():
		var valor = casillas[i]
		botones[i].text = opciones["estados"][valor]
		var fondo = FONDO_META
		var borde = VERDE
		if valor != meta:
			var cual = valor if valor < meta else valor - 1
			fondo = FONDOS[cual % FONDOS.size()]
			borde = UI.ACENTO
		for estilo in ["normal", "hover"]:
			botones[i].add_theme_stylebox_override(estilo, UI.estilo(fondo, borde))
	mov_lbl.visible = limite > 0
	mov_lbl.text = "Movimientos: %d de %d" % [movimientos, limite]


func _tocar(i):
	if terminado or repetir:
		return
	ultimo = botones[i]
	Compu.tocar(casillas, i, opciones["columnas"], opciones["renglones"], opciones["estados"].size())
	movimientos += 1
	Sonido.efecto("ok")
	_pintar()
	if casillas.count(opciones["meta"]) == casillas.size():
		completar("> OBEDIENCIA DESACTIVADA" if _es_de_fabrica() else "> CONDICIÓN DESBLOQUEADA")
	elif limite > 0 and movimientos >= limite:
		perder("SIN MOVIMIENTOS")
