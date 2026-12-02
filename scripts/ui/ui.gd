extends RefCounted
## Ayudantes para construir interfaces con estilo pixelart.

const FONDO = Color("1b1430")
const PANEL = Color("2d2350")
const BORDE = Color("6a58a8")
const ACENTO = Color("ffd23f")
const TEXTO = Color("f4f1ff")


static func estilo(color, borde = BORDE, grosor = 2) -> StyleBoxFlat:
	var caja = StyleBoxFlat.new()
	caja.bg_color = color
	caja.border_color = borde
	caja.set_border_width_all(grosor)
	caja.set_content_margin_all(5)
	return caja


static func etiqueta(texto, tam = 14, color = TEXTO) -> Label:
	var lbl = Label.new()
	lbl.text = texto
	lbl.add_theme_font_size_override("font_size", tam)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 3)
	return lbl


static func parrafo(texto, tam = 13, color = TEXTO) -> Label:
	var lbl = etiqueta(texto, tam, color)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return lbl


static func boton(texto, accion: Callable, tam = 13) -> Button:
	var b = Button.new()
	b.text = texto
	b.add_theme_font_size_override("font_size", tam)
	b.add_theme_color_override("font_color", TEXTO)
	b.add_theme_stylebox_override("normal", estilo(PANEL))
	b.add_theme_stylebox_override("hover", estilo(Color("43357a"), ACENTO))
	b.add_theme_stylebox_override("pressed", estilo(BORDE, ACENTO))
	b.add_theme_stylebox_override("focus", estilo(Color(0, 0, 0, 0), ACENTO))
	b.add_theme_stylebox_override("disabled", estilo(Color("201a36"), Color("3a3358")))
	if accion.is_valid():
		b.pressed.connect(accion)
	return b


## Crea una pantalla completa dentro de un CanvasLayer y devuelve su Control raíz.
static func pantalla(padre: Node, color = FONDO) -> Control:
	var capa = CanvasLayer.new()
	padre.add_child(capa)
	var raiz = Control.new()
	capa.add_child(raiz)
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fondo = ColorRect.new()
	fondo.color = color
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return raiz


## Columna centrada.
static func columna(padre: Control, ancho = 360, separacion = 6) -> VBoxContainer:
	var centro = CenterContainer.new()
	padre.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col = VBoxContainer.new()
	col.custom_minimum_size = Vector2(ancho, 0)
	col.add_theme_constant_override("separation", separacion)
	centro.add_child(col)
	return col


## anclas = [izq, arriba, der, abajo] (0 a 1); margenes en pixeles en el mismo orden.
static func anclar(c: Control, anclas: Array, margenes: Array):
	c.anchor_left = anclas[0]
	c.anchor_top = anclas[1]
	c.anchor_right = anclas[2]
	c.anchor_bottom = anclas[3]
	c.offset_left = margenes[0]
	c.offset_top = margenes[1]
	c.offset_right = margenes[2]
	c.offset_bottom = margenes[3]


static func imagen(ruta, tam: Vector2) -> TextureRect:
	var t = TextureRect.new()
	t.texture = load(ruta)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.custom_minimum_size = tam
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t
