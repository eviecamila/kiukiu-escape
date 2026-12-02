extends Control
## Texto pixelart dibujado punto por punto (mayúsculas, con acentos).

const Fuente = preload("res://scripts/ui/fuente_pixel.gd")
const MINUSCULAS = {"á": "Á", "é": "É", "í": "Í", "ó": "Ó", "ú": "Ú", "ü": "Ü", "ñ": "Ñ"}

var texto = ""
var escala = 2
var tinta = Color.WHITE
var centrado = true
var sombra = true


func _init():
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func poner(nuevo):
	var listo = nuevo.to_upper()
	for letra in MINUSCULAS:
		listo = listo.replace(letra, MINUSCULAS[letra])
	texto = listo
	custom_minimum_size = Vector2(ancho(), 9 * escala + 1)
	queue_redraw()


func ancho() -> float:
	return maxf(0.0, float((texto.length() * 6 - 1) * escala))


func _draw():
	var x = 0.0
	if centrado:
		x = floorf((size.x - ancho()) / 2.0)
	var y = floorf((size.y - 9 * escala) / 2.0)
	if sombra:
		_escribir(Vector2(x + 1, y + 1), Color(0, 0, 0, 0.8))
	_escribir(Vector2(x, y), tinta)


func _escribir(origen: Vector2, color: Color):
	var x = origen.x
	for i in texto.length():
		var filas = Fuente.GLIFOS.get(texto[i], Fuente.GLIFOS["?"])
		for fy in filas.size():
			var fila = filas[fy]
			for fx in fila.length():
				if fila[fx] == "#":
					draw_rect(Rect2(x + fx * escala, origen.y + fy * escala, escala, escala), color)
		x += 6 * escala
