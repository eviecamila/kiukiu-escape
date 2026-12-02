extends Control
## Reloj de arena de las computadoras con tiempo. La arena pasa de verde a rojo
## conforme se acaba. Uso: poner(segundos_que_quedan, segundos_totales).

const PIXEL = 2
## Casillas de arena de cada renglón del vidrio de arriba (el de abajo va al revés).
const ANCHOS = [10, 10, 8, 8, 6, 4, 2]
const MADERA = Color("c9a86a")
const VIDRIO = Color(0.65, 0.86, 1.0, 0.55)
## Desde aquí se muestran los segundos con un decimal.
const CUENTA_FINAL = 5.0

var queda = 1.0
var total = 1.0
var vida = 0.0


func _init():
	custom_minimum_size = Vector2(12 * PIXEL, 18 * PIXEL)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func poner(segundos: float, de: float):
	queda = maxf(0.0, segundos)
	total = maxf(0.1, de)
	queue_redraw()


## De 1 (lleno) a 0 (vacío).
func fraccion() -> float:
	return clampf(queda / total, 0.0, 1.0)


## Verde cuando sobra tiempo, amarillo a la mitad y rojo al final.
func color() -> Color:
	var base = Color.from_hsv(0.36 * fraccion(), 0.82, 1.0)
	# En la cuenta final parpadea.
	if queda > 0.0 and queda <= CUENTA_FINAL and int(queda * 4.0) % 2 == 0:
		return base.lerp(Color.WHITE, 0.35)
	return base


## "4.9s" en los últimos segundos; antes, nada.
func cuenta() -> String:
	if queda > CUENTA_FINAL:
		return ""
	return "%.1fs" % (ceilf(queda * 10.0 - 0.001) / 10.0)


func _process(delta):
	if visible:
		vida += delta
		queue_redraw()


func _draw():
	var arena = color()
	var capacidad = 0
	for ancho in ANCHOS:
		capacidad += ancho
	var arriba = ceili(fraccion() * capacidad)
	var abajo = capacidad - arriba
	# Tapas.
	for y in [0, 16]:
		_cuadros(0, y, 12, 2, MADERA)
		_cuadros(0, y + 1, 12, 1, MADERA.darkened(0.35))
	for i in ANCHOS.size():
		_vidrio(2 + i, ANCHOS[i])
		_vidrio(15 - i, ANCHOS[i])
	# La arena de arriba se asienta junto al cuello; la de abajo, en el fondo.
	for i in range(ANCHOS.size() - 1, -1, -1):
		var llena = mini(arriba, ANCHOS[i])
		arriba -= llena
		_arena(2 + i, llena, arena)
	var cima = 16
	for i in ANCHOS.size():
		var llena = mini(abajo, ANCHOS[i])
		abajo -= llena
		_arena(15 - i, llena, arena)
		if llena > 0:
			cima = 15 - i
	# El chorrito que va cayendo.
	if queda > 0.0 and queda < total:
		for y in range(9, cima):
			if (y + int(vida * 14.0)) % 3 != 0:
				_cuadros(5 + (y + int(vida * 14.0)) % 2, y, 1, 1, arena)


func _vidrio(y: int, ancho: int):
	var desde = 6 - (ancho >> 1)
	_cuadros(desde - 1, y, 1, 1, VIDRIO)
	_cuadros(desde + ancho, y, 1, 1, VIDRIO)


## "cuantos" granos centrados en ese renglón.
func _arena(y: int, cuantos: int, tono: Color):
	if cuantos <= 0:
		return
	_cuadros(6 - ((cuantos + 1) >> 1), y, cuantos, 1, tono)


func _cuadros(x: int, y: int, ancho: int, alto: int, tono: Color):
	draw_rect(Rect2(x * PIXEL, y * PIXEL, ancho * PIXEL, alto * PIXEL), tono)
