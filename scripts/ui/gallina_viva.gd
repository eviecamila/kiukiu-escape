extends Control
## La gallina del formulario: sus facciones y gestos cambian con los parámetros.
## Está dibujada con código, pixel por pixel, en una cuadrícula de 36 x 36.
##   sexo: cresta, barbilla, cola y pestañas.      rol: huevo, nido con pollito o más cuerpo.
##   personalidad: ojos, cejas, alas y gestos.     alimento: qué tan llenita está.
##   obediencia: de inquieta (baja) a tiesa y con la mirada fija (alta).

const LADO = 36
const CONTORNO = Color("1a1420")
## [cuerpo, sombra] por skin: Blanco, Café, Negro, Dorado.
const PIELES = [[Color("f4f1ea"), Color("cfc8bb")], [Color("b0703e"), Color("84502c")],
	[Color("5a5a6e"), Color("3e3e50")], [Color("f4c452"), Color("c8902a")]]

var valores = {}
var piel = 0
var parpadeo = false
var reloj = 0.0
var salto = 0.0
## Pixeles de la gallina (se mueven) y de lo que la rodea (quieto).
var pollo = {}
var extras = {}
var lienzo = {}
var corrimiento = Vector2.ZERO


func _init():
	custom_minimum_size = Vector2(180, 180)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func poner(nuevos: Dictionary, nueva_piel = 0):
	var cambio = not valores.is_empty()
	valores = nuevos.duplicate()
	piel = clampi(nueva_piel, 0, PIELES.size() - 1)
	if cambio:
		salto = 0.22  # brinquito al cambiar algo
	_armar()


func _process(delta):
	if valores.is_empty():
		return
	reloj += delta
	salto = maxf(0.0, salto - delta)
	var obediencia = int(valores["obediencia"])
	var personalidad = valores["personalidad"]
	var nuevo = Vector2.ZERO
	if obediencia <= 2:
		nuevo.y = -roundf(absf(sin(reloj * 6.0)) * 2.0)
	elif obediencia < 8:
		var ritmo = 1.1 if personalidad == "depresiva" else 2.4
		nuevo.y = roundf(sin(reloj * ritmo) * 0.55)
	if personalidad == "hostil" and fmod(reloj, 1.6) < 0.45:
		nuevo.x = 1.0 if int(reloj * 22.0) % 2 == 0 else -1.0
	if salto > 0.0:
		nuevo.y -= roundf(sin(salto / 0.22 * PI) * 2.0)
	var cierra = obediencia < 8 and fmod(reloj, 3.2) > 3.05
	if cierra != parpadeo:
		parpadeo = cierra
		_armar()
	corrimiento = nuevo
	queue_redraw()


# ------------------------------------------------------------ pinceles
func _punto(x, y, color: Color):
	if x >= 0 and x < LADO and y >= 0 and y < LADO:
		lienzo[Vector2i(x, y)] = color


## Óvalo relleno con contorno oscuro.
func _ovalo(cx: float, cy: float, rx: float, ry: float, color: Color):
	var dentro = {}
	for y in LADO:
		for x in LADO:
			if pow((x + 0.5 - cx) / rx, 2.0) + pow((y + 0.5 - cy) / ry, 2.0) <= 1.0:
				dentro[Vector2i(x, y)] = true
	for p in dentro:
		for paso in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q = p + paso
			if not dentro.has(q):
				_punto(q.x, q.y, CONTORNO)
	for p in dentro:
		_punto(p.x, p.y, color)


## Dibujo hecho con letras: cada letra es un color; las demás quedan vacías.
func _filas(x0: int, y0: int, lineas: Array, colores: Dictionary):
	for dy in lineas.size():
		var linea = lineas[dy]
		for dx in linea.length():
			if colores.has(linea[dx]):
				_punto(x0 + dx, y0 + dy, colores[linea[dx]])


# ------------------------------------------------------------ la gallina
func _armar():
	pollo = {}
	extras = {}
	lienzo = pollo
	var cuerpo = PIELES[piel][0]
	var sombra = PIELES[piel][1]
	var alimento = float(valores["alimento"])
	var obediencia = int(valores["obediencia"])
	var personalidad = valores["personalidad"]
	var macho = valores["sexo"] == "macho"
	var carne = valores["rol"] == "carne"
	var rx = 7.0 + alimento * 0.45 + (1.5 if carne else 0.0)
	var ry = 6.0 + alimento * 0.18 + (0.5 if carne else 0.0)
	var cx = 18.0
	var cy = 32.0 - ry
	var caida = 2 if personalidad == "depresiva" else 0
	var hy = cy - ry - 1.5 + caida
	var k = CONTORNO

	# Cola (atrás, a la izquierda).
	var cola = {"k": k, "v": Color("2f9a7a"), "z": Color("3f55b8"), "c": cuerpo, "s": sombra}
	var tx = int(cx - rx) - 3
	var ty = int(cy - ry) - 3 + caida
	if macho:
		_filas(tx - 1, ty - 2, ["..kkkk...", ".kvvvvk..", "kvvkkvvk.", "kvkzzkvvk", "kkzzzzkvk",
			"kzzkkzzkk", "kzk.kzzzk", ".k...kzzk", "......kk."], cola)
	else:
		_filas(tx - 1, ty, [".kk......", "kcck.kk..", "kccckcck.", ".kcsccsck", ".kccsccsk",
			"..kccscck", "...kkccck", ".....kkk."], cola)
	# Patas.
	for px in [int(cx) - 4, int(cx) + 2]:
		_filas(px, 31, ["kyk.", "kyk.", "kyyk", "kkkk"], {"k": k, "y": Color("f0a030")})
	# Cuerpo, con la panza sombreada.
	_ovalo(cx, cy, rx, ry, cuerpo)
	for p in pollo.keys():
		if pollo[p] == cuerpo and p.y > cy:
			var fuera = pow((p.x + 0.5 - cx) / rx, 2.0) + pow((p.y + 0.5 - cy - ry * 0.35) / (ry * 0.75), 2.0)
			if fuera > 1.0:
				pollo[p] = sombra
	# Alas.
	if personalidad == "protectora":
		_ovalo(cx - rx - 0.5, cy + 0.5, 4.8, 2.6, sombra)
		_ovalo(cx + rx + 0.5, cy + 0.5, 4.8, 2.6, sombra)
	elif personalidad == "defensora":
		_ovalo(cx - rx + 0.5, cy - 4.0, 2.6, 4.6, sombra)
		_ovalo(cx + rx - 0.5, cy - 4.0, 2.6, 4.6, sombra)
	else:
		var bajada = 1.5 if personalidad == "depresiva" else 0.0
		_ovalo(cx - rx + 1.5, cy + bajada, 2.4, 4.2, sombra)
		_ovalo(cx + rx - 1.5, cy + bajada, 2.4, 4.2, sombra)
	# Cabeza.
	_ovalo(cx, hy, 7.0, 6.6, cuerpo)
	var ox = int(cx)
	var oy = roundi(hy)
	var rojo = {"k": k, "r": Color("e23b3b"), "o": Color("a82630")}
	# Cresta.
	if macho:
		_filas(ox - 5, oy - 11, ["....kk....", ".kk.krk.kk", "krrkkrrkrk", "krrrrrrrrk",
			".krrrrrrk.", "..koooook."], rojo)
	else:
		_filas(ox - 3, oy - 9, [".kk.kk.", "krrkrrk", "krrrrrk", ".koook."], rojo)
	_ojos(personalidad, obediencia, macho, ox, oy, sombra)
	_pico(personalidad, macho, ox, oy, rojo)
	if personalidad == "amorosa":
		var rubor = {"p": Color("f48ca8")}
		_filas(ox - 6, oy + 1, ["pp"], rubor)
		_filas(ox + 4, oy + 1, ["pp"], rubor)

	lienzo = extras
	if personalidad == "amorosa":
		_filas(29, 3, [".kk.kk.", "khhkhhk", "khhhhhk", ".khhhk.", "..khk..", "...k..."],
			{"k": k, "h": Color("e83c78")})
	if valores["rol"] == "ponedora":
		_ovalo(31.5, 32.0, 2.4, 3.0, Color("fff2d0"))
		_punto(30, 30, Color.WHITE)
	elif valores["rol"] == "reproductora":
		_ovalo(31.0, 29.0, 2.6, 2.6, Color("ffe066"))
		_punto(30, 28, k)
		_punto(32, 28, k)
		_punto(31, 29, Color("f08020"))
		_filas(26, 30, ["kkkkkkkkkk", "knmnmnmnmk", ".kmnmnmnk.", "..kkkkkk.."],
			{"k": k, "n": Color("a8782e"), "m": Color("7c5420")})
	queue_redraw()


func _ojos(personalidad, obediencia, macho, ox, oy, sombra):
	var k = CONTORNO
	var iz = ox - 4
	var de = ox + 2
	var ey = oy - 2
	var tintas = {"k": k, "w": Color.WHITE, "n": k, "r": Color("e8202c")}
	var mirada_fija = obediencia >= 8
	if mirada_fija:
		var pupila = "r" if personalidad == "hostil" else "n"
		for x in [iz - 1, de]:
			_filas(x, ey - 1, [".kk.", "kwwk", "kw" + pupila + "k", ".kk."], tintas)
	elif parpadeo:
		for x in [iz, de]:
			_filas(x, ey + 1, ["kk"], tintas)
	elif personalidad == "amorosa":
		for x in [iz - 1, de]:
			_filas(x, ey, [".kk.", "k..k"], tintas)
	elif personalidad == "depresiva":
		# Párpados a medias.
		for x in [iz, de]:
			_filas(x, ey, ["kk", "nn"], {"k": sombra, "n": k})
			_filas(x, ey - 1, ["kk"], tintas)
	elif personalidad == "hostil":
		for x in [iz, de]:
			_filas(x, ey, ["rr", "rn"], tintas)
	else:
		for x in [iz, de]:
			_filas(x, ey, ["wn", "nn"], tintas)
	# Cejas (en la piel negra van claras para que se vean).
	var ceja = {"k": Color("e4e0f4") if piel == 2 else k}
	if personalidad == "hostil" or personalidad == "defensora":
		_filas(iz - 2, ey - 4, ["kk..", "..kk"], ceja)
		_filas(de, ey - 4, ["..kk", "kk.."], ceja)
	elif personalidad == "protectora":
		_filas(iz - 1, ey - 3, ["kkk"], ceja)
		_filas(de, ey - 3, ["kkk"], ceja)
	elif personalidad == "depresiva":
		_filas(iz - 2, ey - 4, ["..kk", "kk.."], ceja)
		_filas(de, ey - 4, ["kk..", "..kk"], ceja)
	# Pestañas.
	if not macho and not mirada_fija and not (personalidad in ["amorosa", "depresiva", "hostil"]):
		_punto(iz - 1, ey - 1, k)
		_punto(de + 2, ey - 1, k)


func _pico(personalidad, macho, ox, oy, rojo):
	var pico = {"k": CONTORNO, "y": Color("f6a020"), "o": Color("c8741a"), "b": Color("5a1620")}
	var abierto = personalidad == "hostil"
	if abierto:
		_filas(ox - 3, oy + 1, [".kkkk.", "kyyyyk", ".kbbk.", ".kook.", "..kk.."], pico)
	else:
		_filas(ox - 3, oy + 1, [".kkkk.", "kyyyyk", ".kook.", "..kk.."], pico)
	# Barbilla.
	var largo = 3 if macho else 2
	var base = oy + (6 if abierto else 5)
	for i in largo:
		_filas(ox - 2, base + i, ["krrk"], rojo)
	_filas(ox - 1, base + largo, ["kk"], rojo)


func _draw():
	var s = floorf(minf(size.x / LADO, size.y / LADO))
	var origen = ((size - Vector2(LADO, LADO) * s) / 2.0).floor()
	for p in pollo:
		draw_rect(Rect2(origen + (Vector2(p) + corrimiento) * s, Vector2(s, s)), pollo[p])
	for p in extras:
		draw_rect(Rect2(origen + Vector2(p) * s, Vector2(s, s)), extras[p])
