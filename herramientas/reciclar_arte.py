"""Copia y adapta el arte, el audio y la fuente del prototipo anterior.

Uso:  python3 -I reciclar_arte.py <carpeta del prototipo viejo> <carpeta de este proyecto>

Ojo: si editas a mano los PNG que salen de aquí, volver a correrlo los sobrescribe.
"""
import os
import shutil
import sys

from PIL import Image

VIEJO = sys.argv[1]
NUEVO = sys.argv[2]


def abrir(*ruta):
    return Image.open(os.path.join(VIEJO, "assets", *ruta)).convert("RGBA")


def guardar(imagen, *ruta):
    destino = os.path.join(NUEVO, "assets", *ruta)
    os.makedirs(os.path.dirname(destino), exist_ok=True)
    imagen.save(destino)


def copiar(origen, destino):
    destino = os.path.join(NUEVO, "assets", destino)
    os.makedirs(os.path.dirname(destino), exist_ok=True)
    shutil.copyfile(os.path.join(VIEJO, "assets", origen), destino)


def recolorear(imagen, cambios):
    """Cambia colores exactos (por RGB) y conserva la transparencia."""
    salida = imagen.copy()
    pixeles = salida.load()
    for y in range(salida.height):
        for x in range(salida.width):
            r, g, b, a = pixeles[x, y]
            if a and (r, g, b) in cambios:
                pixeles[x, y] = cambios[(r, g, b)] + (a,)
    return salida


# ------------------------------------------------------------ Kiu
# kiu0 = tu Kiu blanco tal cual. Los otros tres son el mismo dibujo recoloreado.
BLANCO, CLARO, SOMBRA, LINEA = (255, 255, 255), (248, 248, 248), (240, 240, 240), (146, 146, 146)
PATAS = [(255, 191, 0), (255, 207, 64), (215, 161, 0), (196, 147, 0)]
SKINS = {
    1: {BLANCO: (205, 126, 66), CLARO: (197, 120, 62), SOMBRA: (188, 117, 64), LINEA: (122, 70, 40)},
    2: {BLANCO: (84, 78, 98), CLARO: (76, 70, 90), SOMBRA: (66, 60, 80), LINEA: (150, 144, 166)},
    3: {BLANCO: (255, 214, 74), CLARO: (248, 204, 62), SOMBRA: (232, 186, 50), LINEA: (176, 126, 24)},
}
for patas, nuevo in zip(PATAS, [(240, 132, 20), (255, 156, 40), (204, 108, 14), (184, 96, 12)]):
    SKINS[3][patas] = nuevo
# Paso de gallina: 0, 1, 2 y de regreso por 1.
CUADROS_KIU = ["kiu_0.png", "kiu_1.png", "kiu_2.png", "kiu_1.png"]
for skin in range(4):
    for i, archivo in enumerate(CUADROS_KIU):
        cuadro = abrir("kiu", archivo)
        if skin:
            cuadro = recolorear(cuadro, SKINS[skin])
        guardar(cuadro, "sprites", "kiu%d_%d.png" % (skin, i))

# ------------------------------------------------------------ gallinas y gallos
CAJA = (7, 13, 24, 30)  # recorte común dentro de cada celda de 30x30
GALLO = {
    (205, 126, 66): (112, 110, 130), (188, 117, 64): (98, 96, 116), (166, 100, 60): (80, 78, 98),
    (220, 28, 28): (146, 30, 42), (198, 33, 33): (122, 24, 36), (205, 57, 57): (136, 40, 50),
}
caminar = abrir("kiu", "walk.png")
quieta = abrir("kiu", "idle.png")
for nombre, cambios in [("gallina", {}), ("gallo", GALLO)]:
    for i in range(2):
        celda = caminar.crop((0, i * 30, 30, i * 30 + 30)).crop(CAJA)
        guardar(recolorear(celda, cambios), "sprites", "%s_%d.png" % (nombre, i))
    for i in range(4):
        x, y = (i % 2) * 30, (i // 2) * 30
        celda = quieta.crop((x, y, x + 30, y + 30)).crop(CAJA)
        guardar(recolorear(celda, cambios), "sprites", "%s_quieto_%d.png" % (nombre, i))

# ------------------------------------------------------------ gallina caída
# die.png: cuadros 0 a 14 = la voltereta; el 14 (cresta rosa, ojos de X) queda fijo.
voltereta = abrir("kiu", "die.png")
celdas = []
for i in range(15):
    x, y = (i % 5) * 30, (i // 5) * 30
    celdas.append(voltereta.crop((x, y, x + 30, y + 30)))
cajas = [c.getbbox() for c in celdas]
union = (min(c[0] for c in cajas), min(c[1] for c in cajas), max(c[2] for c in cajas), 30)
for i, celda in enumerate(celdas):
    guardar(celda.crop(union), "sprites", "ave_cayendo_%d.png" % i)
guardar(celdas[14].crop(union), "sprites", "ave_caida_0.png")

# ------------------------------------------------------------ objetos y escenario
guardar(abrir("kiu", "egg.png"), "sprites", "revivir_0.png")
tiles = abrir("kiu", "Tileset.png")
tiles2 = abrir("kiu", "tileset2.png")
tierra = tiles.crop((32, 0, 48, 16))
ladrillo = tiles.crop((80, 0, 96, 16))
# La tierra va con menos contraste para que los personajes no se pierdan encima.
CONTRASTE_PISO = 0.5
colores = [tierra.getpixel((x, y))[:3] for y in range(16) for x in range(16)]
media = [sum(c[i] for c in colores) / len(colores) for i in range(3)]
suave = Image.new("RGBA", (16, 16))
for y in range(16):
    for x in range(16):
        pixel = tierra.getpixel((x, y))
        mezcla = [round(media[i] + (pixel[i] - media[i]) * CONTRASTE_PISO) for i in range(3)]
        suave.putpixel((x, y), tuple(mezcla) + (255,))
guardar(suave, "sprites", "piso_tierra.png")
guardar(ladrillo, "sprites", "pared.png")

# Pasto: tus dos verdes, con matitas colocadas siempre igual.
VERDE, VERDE_OSCURO = (99, 145, 38, 255), (74, 107, 29, 255)
pasto = Image.new("RGBA", (16, 16), VERDE)
for x, y in [(2, 3), (9, 1), (13, 7), (5, 10), (11, 13), (1, 14)]:
    for dx, dy in [(0, 0), (1, 1), (2, 0)]:
        pasto.putpixel(((x + dx) % 16, (y + dy) % 16), VERDE_OSCURO)
guardar(pasto, "sprites", "piso_pasto.png")

# Jaula: un tramo de tu jaula (barrotes y comedero) con el hueco relleno.
jaula = Image.new("RGBA", (16, 16), (38, 34, 46, 255))
jaula.alpha_composite(tiles2.crop((16, 64, 32, 80)))
guardar(jaula, "sprites", "jaula.png")

guardar(tiles2.crop((0, 32, 64, 64)), "sprites", "caseta_0.png")

# Plataformero: tu ladrillo repetido 3x3 (48x48) para poder cortar tramos de 12x12.
bloque = Image.new("RGBA", (48, 48))
for i in range(3):
    for j in range(3):
        bloque.paste(ladrillo, (i * 16, j * 16))
guardar(bloque, "plataforma", "bloque.png")

# ------------------------------------------------------------ interfaz
boton = abrir("kiu", "buttons", "btn_j_a.png")
guardar(boton, "ui", "boton_accion.png")
guardar(boton, "ui", "tecla_a.png")

# Botón hundido: la tapa baja 2 pixeles sobre la misma base.
TAPA = {3: (4, 11), 4: (3, 12), 5: (2, 13), 6: (2, 13), 7: (2, 13),
        8: (2, 13), 9: (2, 13), 10: (3, 12), 11: (4, 11)}
GRIS, NEGRO = (87, 87, 87, 255), (0, 0, 0, 255)
hundido = Image.new("RGBA", (16, 16))
for y in range(8, 16):
    for x in range(16):
        pixel = boton.getpixel((x, y))
        if y in TAPA and TAPA[y][0] <= x <= TAPA[y][1]:
            pixel = GRIS
        hundido.putpixel((x, y), pixel)
for x in (1, 14):
    hundido.putpixel((x, 8), NEGRO)
for y, (desde, hasta) in TAPA.items():
    for x in range(desde, hasta + 1):
        hundido.putpixel((x, y + 2), boton.getpixel((x, y)))
guardar(hundido, "ui", "boton_accion_hundido.png")

# Tecla E: tu botón gris con otra letra (tu juego de botones no traía E).
tecla = abrir("kiu", "buttons", "btn_c.png")
fondo = tecla.getpixel((4, 4))
for y in range(5, 10):
    for x in range(5, 11):
        tecla.putpixel((x, y), fondo)
for y, columnas in [(5, range(6, 10)), (6, [6]), (7, range(6, 9)), (8, [6]), (9, range(6, 10))]:
    for x in columnas:
        tecla.putpixel((x, y), NEGRO)
guardar(tecla, "ui", "tecla_e.png")

logo = abrir("kiu", "logo.png")
guardar(logo.crop(logo.getbbox()), "ui", "logo.png")
copiar("kiu/menu.png", "ui/fondo_menu.png")

# ------------------------------------------------------------ audio y fuente
copiar("audio/soundtrack/overworld.mp3", "music/overworld.mp3")
copiar("audio/soundtrack/boss1.mp3", "music/boss1.mp3")
for carpeta, archivos, destino in [("cluck", ["1.ogg", "2.ogg"], "cluck"),
                                   ("death", ["1.ogg"], "death"),
                                   ("wooden sign", ["1.ogg", "2.ogg"], "madera")]:
    for archivo in archivos + ["license.md"]:
        copiar("audio/%s/%s" % (carpeta, archivo), "sfx/%s/%s" % (destino, archivo))
FUENTE = "fonts/pixelifysans/"
for archivo in ["PixelifySans-VariableFont_wght.ttf", "PixelifySans-VariableFont_wght.ttf.import", "OFL.txt"]:
    copiar(FUENTE + archivo, FUENTE + archivo)

print("Listo.")
