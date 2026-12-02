#!/usr/bin/env python3
"""Arte provisional de la versión 2 (arranque, smartwatch, plataformero, Louis Z.).
Uso (desde la carpeta del proyecto):  python3 herramientas/gen_arte_v2.py
Requiere Pillow. Solo crea los archivos de la v2; no toca los demás.
Ojo: si lo vuelves a correr, sobrescribe lo que hayas reemplazado de esta lista."""
import os
import random

from PIL import Image, ImageDraw

import fuente_datos

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SPR = os.path.join(RAIZ, "assets", "sprites")
UI = os.path.join(RAIZ, "assets", "ui")
ARR = os.path.join(RAIZ, "assets", "arranque")
PLA = os.path.join(RAIZ, "assets", "plataforma")
for carpeta in (UI, ARR, PLA):
    os.makedirs(carpeta, exist_ok=True)
random.seed(11)

NEGRO = (28, 18, 36, 255)
BLANCO = (246, 242, 232, 255)
W = (255, 255, 255, 255)  # arranque: un solo color (Godot lo tiñe)


def lienzo(w, h, fondo=(0, 0, 0, 0)):
    return Image.new("RGBA", (w, h), fondo)


def contorno(im, color=NEGRO):
    w, h = im.size
    src = im.load()
    out = im.copy()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 0:
                        dst[x, y] = color
                        break
    return out


def guarda(im, carpeta, nombre):
    im.save(os.path.join(carpeta, nombre + ".png"))


# ------------------------------------------------------------ Louis Z. y científico
def cientifico(pelo, corbata, estilo, cuadro=0):
    """18x28, mira a la derecha."""
    piel = (226, 178, 140, 255)
    bata = (232, 236, 244, 255)
    bata_sombra = (188, 196, 214, 255)
    pantalon = (46, 42, 62, 255)
    im = lienzo(18, 28)
    d = ImageDraw.Draw(im)
    d.rectangle([5, 3, 12, 11], fill=piel)
    if estilo == "louis":
        d.rectangle([5, 1, 12, 3], fill=pelo)
        d.rectangle([4, 2, 6, 7], fill=pelo)
        d.point((13, 2), fill=pelo)
    else:
        d.polygon([(4, 5), (3, 2), (6, 3), (7, 0), (9, 2), (11, 0), (12, 3), (14, 2), (12, 5)], fill=pelo)
        d.rectangle([4, 4, 6, 8], fill=pelo)
    d.rectangle([4, 12, 13, 21], fill=bata)
    d.rectangle([4, 12, 6, 21], fill=bata_sombra)
    d.rectangle([2, 12, 3, 18], fill=bata_sombra)
    d.rectangle([14, 13, 15, 18], fill=bata)
    d.rectangle([2, 19, 3, 19], fill=piel)
    d.rectangle([14, 19, 15, 19], fill=piel)
    d.polygon([(9, 12), (12, 12), (10, 17)], fill=(70, 62, 92, 255))
    d.line([(10, 12), (10, 16)], fill=corbata)
    if cuadro == 0:
        d.rectangle([5, 22, 7, 26], fill=pantalon)
        d.rectangle([10, 22, 12, 26], fill=pantalon)
    else:
        d.rectangle([4, 22, 6, 26], fill=pantalon)
        d.rectangle([11, 22, 13, 25], fill=pantalon)
    im = contorno(im)
    d = ImageDraw.Draw(im)
    lente = (120, 220, 230, 255)
    d.rectangle([7, 6, 8, 7], fill=lente)
    d.rectangle([10, 6, 11, 7], fill=lente)
    d.point((9, 6), fill=NEGRO)
    d.point((8, 7), fill=NEGRO)
    d.point((11, 7), fill=NEGRO)
    d.line([(8, 10), (11, 10)], fill=NEGRO)
    if estilo == "louis":
        d.point((11, 9), fill=NEGRO)
    return im


for f in (0, 1):
    guarda(cientifico((190, 190, 205, 255), (226, 48, 62, 255), "louis", f), SPR, f"louis_{f}")
    guarda(cientifico((120, 84, 60, 255), (60, 150, 220, 255), "cientifico", f), SPR, f"cientifico_{f}")


def retrato():
    """48x48, busto de Louis Z. para sus diálogos."""
    im = lienzo(48, 48)
    d = ImageDraw.Draw(im)
    piel = (226, 178, 140, 255)
    sombra = (192, 140, 112, 255)
    pelo = (190, 190, 205, 255)
    d.polygon([(4, 47), (8, 36), (18, 32), (30, 32), (40, 36), (44, 47)], fill=(232, 236, 244, 255))
    d.polygon([(18, 32), (24, 47), (30, 32)], fill=(46, 42, 62, 255))
    d.polygon([(23, 34), (25, 34), (26, 44), (24, 47), (22, 44)], fill=(226, 48, 62, 255))
    d.rectangle([20, 27, 28, 33], fill=sombra)
    d.ellipse([13, 6, 35, 31], fill=piel)
    d.polygon([(12, 18), (12, 8), (18, 3), (32, 3), (37, 8), (35, 15), (31, 9), (19, 10), (15, 14), (15, 20)], fill=pelo)
    d.line([(20, 6), (31, 6)], fill=(140, 140, 160, 255))
    im = contorno(im)
    d = ImageDraw.Draw(im)
    for x in (17, 26):
        d.rectangle([x, 15, x + 6, 19], fill=(120, 220, 230, 255), outline=NEGRO)
        d.point((x + 1, 16), fill=W)
        d.rectangle([x + 3, 17, x + 4, 18], fill=NEGRO)
    d.line([(23, 16), (26, 16)], fill=NEGRO)
    d.line([(17, 12), (22, 13)], fill=NEGRO)
    d.line([(27, 13), (32, 11)], fill=NEGRO)
    d.line([(24, 20), (23, 23), (25, 23)], fill=sombra)
    d.line([(20, 26), (26, 26)], fill=NEGRO)
    d.line([(27, 25), (29, 24)], fill=NEGRO)
    return im


guarda(retrato(), UI, "retrato_louis")


# ------------------------------------------------------------ smartwatch
def marco_reloj():
    """152x134 (se muestra al doble). La pantalla va en x=11, y=17, 130x100."""
    im = lienzo(152, 134)
    d = ImageDraw.Draw(im)
    correa = (120, 62, 150, 255)
    correa_luz = (164, 96, 196, 255)
    caja = (108, 112, 138, 255)
    luz = (176, 182, 206, 255)
    oscuro = (62, 62, 86, 255)
    for y0, y1 in ((0, 9), (124, 133)):
        d.rectangle([36, y0, 115, y1], fill=correa)
        d.rectangle([40, y0, 42, y1], fill=correa_luz)
        for x in range(50, 108, 12):
            d.rectangle([x, y0 + 3, x + 3, y0 + 5], fill=NEGRO)
    # corona y botón
    d.rectangle([147, 38, 151, 58], fill=luz)
    for y in range(40, 58, 4):
        d.line([(147, y), (151, y)], fill=oscuro)
    d.rectangle([147, 74, 150, 86], fill=(226, 48, 62, 255))
    # caja con esquinas escalonadas
    d.rectangle([7, 9, 142, 124], fill=NEGRO)
    d.rectangle([3, 13, 146, 120], fill=NEGRO)
    d.rectangle([8, 10, 141, 123], fill=caja)
    d.rectangle([4, 14, 145, 119], fill=caja)
    d.line([(8, 10), (141, 10)], fill=luz)
    d.line([(4, 14), (4, 119)], fill=luz)
    d.line([(8, 123), (141, 123)], fill=oscuro)
    d.line([(145, 14), (145, 119)], fill=oscuro)
    # bisel y pantalla
    d.rectangle([9, 15, 142, 118], fill=NEGRO)
    d.rectangle([11, 17, 140, 116], fill=(14, 40, 48, 255))
    for x, y in ((6, 16), (6, 117), (143, 16), (143, 117)):
        d.point((x, y), fill=W)
    return im


guarda(marco_reloj(), UI, "reloj_marco")


def icono(nombre):
    """20x20, se muestra al doble."""
    im = lienzo(20, 20)
    d = ImageDraw.Draw(im)
    if nombre == "chat":
        d.rectangle([2, 3, 17, 13], fill=BLANCO)
        d.polygon([(5, 14), (5, 18), (10, 14)], fill=BLANCO)
        im = contorno(im)
        d = ImageDraw.Draw(im)
        for x in (5, 9, 13):
            d.rectangle([x, 7, x + 1, 8], fill=(90, 74, 138, 255))
    elif nombre == "mapa":
        d.ellipse([4, 1, 15, 12], fill=(226, 48, 62, 255))
        d.polygon([(5, 9), (14, 9), (10, 17), (9, 17)], fill=(226, 48, 62, 255))
        d.line([(3, 18), (16, 18)], fill=(120, 220, 140, 255))
        im = contorno(im)
        d = ImageDraw.Draw(im)
        d.rectangle([8, 5, 11, 8], fill=BLANCO)
    elif nombre == "hora":
        d.ellipse([2, 2, 17, 17], fill=BLANCO)
        im = contorno(im)
        d = ImageDraw.Draw(im)
        d.line([(9, 5), (9, 10)], fill=NEGRO)
        d.line([(9, 10), (13, 12)], fill=NEGRO)
        for p in ((9, 3), (15, 9), (9, 15), (3, 9)):
            d.point(p, fill=(226, 48, 62, 255))
    else:
        gris = (200, 206, 224, 255)
        d.ellipse([4, 4, 15, 15], fill=gris)
        for r in ([8, 1, 11, 4], [8, 15, 11, 18], [1, 8, 4, 11], [15, 8, 18, 11],
                  [3, 3, 5, 5], [14, 3, 16, 5], [3, 14, 5, 16], [14, 14, 16, 16]):
            d.rectangle(r, fill=gris)
        im = contorno(im)
        ImageDraw.Draw(im).ellipse([7, 7, 12, 12], fill=NEGRO)
    return im


for nombre in ("chat", "mapa", "hora", "ajustes"):
    guarda(icono(nombre), UI, "icono_" + nombre)


def mapa_reloj():
    """110x80 (al doble = 220x160, mismas coordenadas que DESTINOS)."""
    original = Image.open(os.path.join(SPR, "mapa.png")).convert("RGBA")
    chico = original.resize((110, 80), Image.NEAREST)
    mar = original.getpixel((0, 0))
    px = chico.load()
    tierra = []
    for y in range(80):
        for x in range(110):
            if px[x, y] == mar:
                px[x, y] = (20, 62, 78, 255) if (x + y * 2) % 8 else (28, 80, 96, 255)
            else:
                tierra.append((x, y))
    for x, y in tierra:
        r, g, b, a = px[x, y]
        if r > 200 and g > 150:
            px[x, y] = (255, 210, 63, 255)
        elif g > 130:
            px[x, y] = (106, 190, 110, 255) if (x + y) % 2 else (92, 170, 98, 255)
        else:
            px[x, y] = (30, 92, 62, 255)
    return chico


guarda(mapa_reloj(), UI, "reloj_mapa")


# ------------------------------------------------------------ arranque (160x80, un color)
def sprite(nombre):
    im = Image.open(os.path.join(SPR, nombre + ".png")).convert("RGBA")
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            brillo = (r * 3 + g * 6 + b) // 10
            claro = brillo > 150 or (brillo > 70 and (x + y) % 2 == 0)
            px[x, y] = W if claro else (0, 0, 0, 255)
    return im


def silueta(nombre):
    """Para personas: partes claras en blanco, oscuras en negro y borde blanco."""
    base = Image.open(os.path.join(SPR, nombre + ".png")).convert("RGBA")
    px = base.load()
    for y in range(base.height):
        for x in range(base.width):
            r, g, b, a = px[x, y]
            if a > 0:
                px[x, y] = W if (r * 3 + g * 6 + b) // 10 > 105 else (0, 0, 0, 255)
    grande = lienzo(base.width + 2, base.height + 2)
    grande.paste(base, (1, 1), base)
    return contorno(grande, W)


def pega(im, que, x, y, escala=1):
    s = que.resize((que.width * escala, que.height * escala), Image.NEAREST)
    im.paste(s, (x, y), s)


def escena():
    im = lienzo(160, 80)
    return im, ImageDraw.Draw(im)


def letrero(d, texto, y, escala=1, x=None):
    if x is None:
        x = (160 - (len(texto) * 6 - 1) * escala) // 2
    fuente_datos.dibuja(d, texto, x, y, W, escala)


# 1: la fábrica de Ziegler
im, d = escena()
d.line([(0, 70), (159, 70)], fill=W)
d.rectangle([30, 40, 128, 70], outline=W)
for x in range(30, 128, 24):
    d.polygon([(x, 40), (x + 20, 30), (x + 20, 40)], outline=W)
for x in (40, 108):
    d.rectangle([x, 14, x + 8, 34], outline=W)
    for i, r in enumerate((3, 4, 6)):
        d.ellipse([x + 4 + i * 6 - r, 11 - i * 4 - r, x + 4 + i * 6 + r, 11 - i * 4 + r], outline=W)
for x in range(38, 120, 14):
    d.rectangle([x, 48, x + 7, 56], outline=W)
d.rectangle([72, 59, 86, 70], fill=W)
d.ellipse([140, 8, 152, 20], outline=W)
for x in range(4, 26, 7):
    d.ellipse([x, 63, x + 5, 70], outline=W)
guarda(im, ARR, "fabrica")

# 2: genética y obediencia
im, d = escena()
import math
anterior = None
for y in range(4, 77):
    a = int(30 + 14 * math.sin(y / 8.0))
    b = int(30 - 14 * math.sin(y / 8.0))
    d.point((a, y), fill=W)
    d.point((a + 1, y), fill=W)
    d.point((b, y), fill=W)
    if y % 5 == 0:
        d.line([(min(a, b), y), (max(a, b), y)], fill=W)
d.ellipse([66, 20, 94, 60], outline=W)
d.line([(66, 40), (72, 36), (78, 44), (84, 36), (90, 43), (94, 40)], fill=W)
for fila in range(3):
    pega(im, sprite("gallina_0"), 104, 8 + fila * 24)
    pega(im, sprite("gallina_0"), 130, 8 + fila * 24)
guarda(im, ARR, "genetica")

# 3: Daisy Chicks en la isla
im, d = escena()
for y in range(56, 80, 5):
    for x in range((y % 10), 160, 14):
        d.line([(x, y), (x + 5, y)], fill=W)
d.chord([18, 46, 142, 92], 180, 360, fill=(0, 0, 0, 255), outline=W)
d.rectangle([58, 30, 102, 52], fill=(0, 0, 0, 255), outline=W)
d.polygon([(54, 30), (80, 20), (106, 30)], outline=W)
d.rectangle([75, 40, 85, 52], fill=W)
for cx, cy in ((36, 34), (126, 37)):
    d.line([(cx, cy), (cx - 3, 52)], fill=W, width=2)
    for dx, dy in ((-12, 2), (-8, -6), (8, -6), (12, 2), (0, -9)):
        d.line([(cx, cy), (cx + dx, cy + dy)], fill=W)
letrero(d, "DAISY CHICKS", 4, 2)
guarda(im, ARR, "daisy")

# 4: Camila entra a trabajar
im, d = escena()
d.line([(0, 74), (159, 74)], fill=W)
d.rectangle([92, 10, 146, 74], outline=W)
d.rectangle([100, 22, 138, 74], outline=W)
d.line([(119, 22), (119, 74)], fill=W)
d.point((115, 50), fill=W)
d.point((123, 50), fill=W)
letrero(d, "ENTRADA", 11, 1, 99)
pega(im, silueta("camila_0"), 44, 16, 2)
for x in range(8, 40, 10):
    d.line([(x, 74), (x + 4, 70)], fill=W)
guarda(im, ARR, "camila")

# 5: la obediencia es la clave
im, d = escena()
letrero(d, "OBEDECE", 2, 3)
d.line([(0, 78), (159, 78)], fill=W)
for fila, y in enumerate((36, 58)):
    for x in range(8 + fila * 8, 148, 20):
        pega(im, sprite("gallina_0"), x, y)
guarda(im, ARR, "obedece")


# ------------------------------------------------------------ plataformero (12x12, al doble)
def bloque():
    im = lienzo(12, 12, (58, 92, 112, 255))
    d = ImageDraw.Draw(im)
    d.line([(0, 0), (11, 0)], fill=(109, 255, 154, 255))
    d.line([(0, 1), (11, 1)], fill=(40, 150, 100, 255))
    d.rectangle([0, 2, 11, 11], outline=(30, 52, 70, 255))
    d.point((3, 5), fill=(110, 150, 170, 255))
    d.point((8, 8), fill=(30, 52, 70, 255))
    return im


def pinchos():
    im = lienzo(12, 12)
    d = ImageDraw.Draw(im)
    for x in (0, 4, 8):
        d.polygon([(x, 11), (x + 1, 5), (x + 2, 5), (x + 3, 11)], fill=(236, 90, 110, 255))
        d.point((x + 1, 5), fill=BLANCO)
    return im


def meta():
    im = lienzo(12, 12)
    d = ImageDraw.Draw(im)
    d.rectangle([1, 0, 10, 8], fill=(214, 204, 170, 255), outline=NEGRO)
    d.rectangle([3, 2, 8, 6], fill=(10, 40, 24, 255))
    d.line([(4, 3), (7, 3)], fill=(109, 255, 154, 255))
    d.line([(4, 5), (6, 5)], fill=(109, 255, 154, 255))
    d.rectangle([4, 9, 7, 9], fill=NEGRO)
    d.rectangle([2, 10, 9, 11], fill=(120, 110, 140, 255))
    return im


guarda(bloque(), PLA, "bloque")
guarda(pinchos(), PLA, "pinchos")
guarda(meta(), PLA, "meta")

# ------------------------------------------------------------ fuente para Godot
destino = os.path.join(RAIZ, "scripts", "ui", "fuente_pixel.gd")
with open(destino, "w", encoding="utf-8") as salida:
    salida.write("extends RefCounted\n")
    salida.write("## Generado por herramientas/gen_arte_v2.py desde fuente_datos.py. Letras de 5x9.\n\n")
    salida.write("const GLIFOS = {\n")
    for letra, filas in fuente_datos.glifos().items():
        clave = '"\\""' if letra == '"' else '"%s"' % letra
        salida.write("\t%s: [%s],\n" % (clave, ", ".join('"%s"' % f for f in filas)))
    salida.write("}\n")
print("listo")
