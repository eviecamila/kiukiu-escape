extends Control
## Inventario estilo barra rápida: lo que traes contigo, abajo al centro.
## Los dibujos salen de assets/sprites (por ejemplo "llave_0").

const CASILLAS = 6
const LADO = 30.0
const HUECO = 3.0

var activo = false
var seleccionada: int = 0
## [{"id", "dibujo", "cantidad"}]
var cosas = []
var texturas = {}


func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(CASILLAS * LADO + (CASILLAS - 1) * HUECO, LADO)
	visible = false


## Muestra la barra aunque todavía esté vacía.
func activar():
	activo = true


func _lugar(id) -> int:
	for i in cosas.size():
		if cosas[i]["id"] == id:
			return i
	return -1


func cuantos(id) -> int:
	var i = _lugar(id)
	return cosas[i]["cantidad"] if i >= 0 else 0


func tiene(id) -> bool:
	return cuantos(id) > 0


## Suma cosas (si ya había de esas, se juntan).
func poner(id, dibujo, cantidad = 1):
	fijar(id, dibujo, cuantos(id) + cantidad)


func quitar(id, cantidad = 1):
	var i = _lugar(id)
	if i >= 0:
		fijar(id, cosas[i]["dibujo"], cosas[i]["cantidad"] - cantidad)


## Deja exactamente esa cantidad (0 la quita).
func fijar(id, dibujo, cantidad):
	var i = _lugar(id)
	if cantidad <= 0:
		if i >= 0:
			cosas.remove_at(i)
	elif i >= 0:
		cosas[i]["cantidad"] = cantidad
		cosas[i]["dibujo"] = dibujo
		activo = true
	else:
		cosas.append({"id": id, "dibujo": dibujo, "cantidad": cantidad})
		activo = true
	queue_redraw()


func _textura(dibujo) -> Texture2D:
	if not texturas.has(dibujo):
		var ruta = "res://assets/sprites/%s.png" % dibujo
		texturas[dibujo] = load(ruta) if ResourceLoader.exists(ruta) else null
	return texturas[dibujo]


func _draw():
	for i in CASILLAS:
		var caja = Rect2(i * (LADO + HUECO), 0.0, LADO, LADO)
		draw_rect(caja, Color(0.07, 0.05, 0.13, 0.75))
		var borde_c = Color("ffd23f") if i == seleccionada else (Color("6a58a8") if i < cosas.size() else Color(0.42, 0.35, 0.66, 0.45))
		draw_rect(caja.grow(-1.0), borde_c, false, 2.5 if i == seleccionada else 2.0)
		if i >= cosas.size():
			continue
		var textura = _textura(cosas[i]["dibujo"])
		if textura != null:
			var medida = textura.get_size()
			var escala = minf((LADO - 4.0) / medida.x, (LADO - 4.0) / medida.y)
			if escala >= 1.0:
				escala = floorf(escala)
			var dibujada = medida * escala
			draw_texture_rect(textura, Rect2((caja.get_center() - dibujada / 2.0).floor(), dibujada), false)
		if cosas[i]["cantidad"] > 1:
			var donde = caja.position + Vector2(2.0, LADO - 3.0)
			var numero = str(cosas[i]["cantidad"])
			var letra = get_theme_default_font()
			draw_string_outline(letra, donde, numero, HORIZONTAL_ALIGNMENT_RIGHT, LADO - 4.0, 11, 3, Color.BLACK)
			draw_string(letra, donde, numero, HORIZONTAL_ALIGNMENT_RIGHT, LADO - 4.0, 11, Color.WHITE)
