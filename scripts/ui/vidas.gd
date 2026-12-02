extends Control
## Corazones de las computadoras con vidas. Con más de 5 sale uno y el número.

const PIXEL = 2
const CORAZON = [".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."]
const LLENO = Color("ff4d6d")
const VACIO = Color("3a3358")

var quedan = 1
var total = 1


func _init():
	custom_minimum_size = Vector2(80, 18)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func poner(vidas: int, de: int):
	quedan = vidas
	total = de
	queue_redraw()


func _draw():
	var arriba = floorf((size.y - CORAZON.size() * PIXEL) / 2.0)
	if total <= 5:
		for i in total:
			_corazon(Vector2(i * 16, arriba), LLENO if i < quedan else VACIO)
		return
	_corazon(Vector2(0, arriba), LLENO if quedan > 0 else VACIO)
	var fuente = get_theme_default_font()
	var donde = Vector2(20, arriba + 11)
	draw_string(fuente, donde, "x %d" % quedan, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)


func _corazon(en: Vector2, tono: Color):
	for y in CORAZON.size():
		for x in CORAZON[y].length():
			if CORAZON[y][x] == "#":
				draw_rect(Rect2(en + Vector2(x, y) * PIXEL, Vector2(PIXEL, PIXEL)), tono)
