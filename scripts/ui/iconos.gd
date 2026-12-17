extends RefCounted
## Íconos chiquitos de 12 x 12 dibujados con texto (no hay archivos de imagen que importar).
## "#" = color de la línea, "+" = color de relleno, "." = nada.

const MEDIDA = 12

const DIBUJOS = {
	"arriba": [
		"............",
		".....##.....",
		"....####....",
		"...######...",
		"..########..",
		".....##.....",
		".....##.....",
		".....##.....",
		".....##.....",
		".....##.....",
		"............",
		"............"],
	"abajo": [
		"............",
		"............",
		".....##.....",
		".....##.....",
		".....##.....",
		".....##.....",
		".....##.....",
		"..########..",
		"...######...",
		"....####....",
		".....##.....",
		"............"],
	"pluma": [
		"........###.",
		".......#++##",
		"......#++#+#",
		".....#++#++#",
		"....#++#++#.",
		"...#++#++#..",
		"..#++#++#...",
		".#++#++#....",
		".#+#++#.....",
		".##+#.......",
		".###........",
		"............"],
	"papelera": [
		"....####....",
		"############",
		"............",
		"..########..",
		"..#+#++#+#..",
		"..#+#++#+#..",
		"..#+#++#+#..",
		"..#+#++#+#..",
		"..#+#++#+#..",
		"..########..",
		"............",
		"............"],
	"raton": [
		"#...........",
		"##..........",
		"#+#.........",
		"#++#........",
		"#+++#.......",
		"#++++#......",
		"#+++++#.....",
		"#++#####....",
		"#+#.#+#.....",
		"##..#+#.....",
		"....##......",
		"............"],
	"portapapeles": [
		"....####....",
		"..##.##.##..",
		"..#++++++#..",
		"..#+####+#..",
		"..#++++++#..",
		"..#+####+#..",
		"..#++++++#..",
		"..#+###++#..",
		"..#++++++#..",
		"..########..",
		"............",
		"............"],
	"seleccion": [
		"##.##.##.##.",
		"#..........#",
		"............",
		"#..........#",
		"............",
		"#..........#",
		"............",
		"#..........#",
		"............",
		"#..........#",
		"##.##.##.##.",
		"............"],
	"borrador": [
		"............",
		".##......##.",
		".###....###.",
		"..###..###..",
		"...######...",
		"....####....",
		"....####....",
		"...######...",
		"..###..###..",
		".###....###.",
		".##......##.",
		"............"],
}


## Un ícono como textura. Se ve a 12 x 12 y se estira (sin suavizar) al tamaño del botón.
static func textura(nombre: String, linea = Color("f4f1ff"), relleno = Color("ffd23f")) -> ImageTexture:
	var filas = DIBUJOS.get(nombre, DIBUJOS["raton"])
	var imagen = Image.create(MEDIDA, MEDIDA, false, Image.FORMAT_RGBA8)
	imagen.fill(Color(0, 0, 0, 0))
	for y in MEDIDA:
		for x in MEDIDA:
			var c = filas[y][x]
			if c == "#":
				imagen.set_pixel(x, y, linea)
			elif c == "+":
				imagen.set_pixel(x, y, relleno)
	return ImageTexture.create_from_image(imagen)


## Un botón que es solo ícono, con un letrero que sale al pasar el mouse.
static func boton(UI, nombre: String, ayuda: String, accion: Callable, medida = 24) -> Button:
	var b = UI.boton("", accion, 12)
	b.icon = textura(nombre)
	b.expand_icon = true
	b.tooltip_text = ayuda
	b.custom_minimum_size = Vector2(medida + 10, medida + 6)
	b.add_theme_constant_override("icon_max_width", medida)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return b
