"""Arte y sonido de la v7: las caras de la caseta (salen de tu caseta_0.png),
los iconos de las escaleras y el sonido de subir.

Uso:  python3 -I herramientas/gen_v7.py <carpeta del proyecto>

Ojo: si editas a mano los PNG que salen de aquí, volver a correrlo los sobrescribe.
"""
import math
import os
import random
import struct
import sys
import wave

from PIL import Image

PROYECTO = sys.argv[1]
SPRITES = os.path.join(PROYECTO, "assets", "sprites")


def abrir(nombre):
    return Image.open(os.path.join(SPRITES, nombre)).convert("RGBA")


def guardar(imagen, nombre):
    imagen.save(os.path.join(SPRITES, nombre))


caseta = abrir("caseta_0.png")
AMARILLO = caseta.getpixel((6, 20))
LINEA = caseta.getpixel((0, 20))
NADA = (0, 0, 0, 0)

# ------------------------------------------------------------ frente y atrás (32x28)
# La mitad izquierda de tu fachada, en espejo, para que quede simétrica.
mitad = caseta.crop((0, 4, 16, 32))
atras = Image.new("RGBA", (32, 28), NADA)
atras.paste(mitad, (0, 0))
atras.paste(mitad.transpose(Image.FLIP_LEFT_RIGHT), (16, 0))
for y in range(15, 27):
    for x in range(8, 24):
        atras.putpixel((x, y), AMARILLO)
guardar(atras, "caseta_atras.png")

# La puerta: tu arco, más grande para que Kiu quepa.
frente = atras.copy()
SOMBRAS = [(50, 46, 15, 255), (41, 38, 19, 255), (22, 20, 8, 255), (6, 5, 2, 255)]
IZQ, DER, ARRIBA, ABAJO = 9, 22, 13, 26


def en_arco(x, y, margen):
    """¿El pixel está dentro del arco, metido 'margen' pixeles?"""
    i, d, a = IZQ + margen, DER - margen, ARRIBA + margen
    if x < i or x > d or y < a or y > ABAJO:
        return False
    for fila, recorte in ((0, 3), (1, 1), (2, 0)):
        if y == a + fila and (x < i + recorte or x > d - recorte):
            return False
    return True


for y in range(28):
    for x in range(32):
        if en_arco(x, y, 0):
            frente.putpixel((x, y), LINEA)
        for nivel, color in enumerate(SOMBRAS):
            if en_arco(x, y, 1 + nivel):
                frente.putpixel((x, y), color)
# Ventanitas con barrotes a los lados, con los colores de tus jaulas.
REJA, ROSA = (79, 79, 79, 255), (220, 192, 192, 255)
for x0 in (2, 25):
    for y in range(16, 22):
        for x in range(x0, x0 + 5):
            orilla = x in (x0, x0 + 4) or y in (16, 21)
            color = LINEA if orilla else (REJA if (x - x0) % 2 == 0 else ROSA)
            frente.putpixel((x, y), color)
guardar(frente, "caseta_frente.png")

# ------------------------------------------------------------ costado y techo
# Un tramo de tus jaulas y un tramo de tu lámina, tal cual.
lado = caseta.crop((32, 16, 48, 32))
fondo = Image.new("RGBA", lado.size, (41, 38, 19, 255))  # sin huecos: se ve maciza
fondo.alpha_composite(lado)
guardar(fondo, "caseta_lado.png")
guardar(caseta.crop((32, 5, 48, 15)), "caseta_techo.png")

# ------------------------------------------------------------ iconos de escaleras (16x16)
madera = abrir("madera.png")
CLARA = (188, 138, 88, 255)
OSCURA = (60, 38, 22, 255)


def flecha(imagen, arriba):
    blanco = (255, 244, 170, 255)
    filas = [(0, 0), (-1, 1), (-2, 2), (0, 0), (0, 0)]
    for i, (a, b) in enumerate(filas):
        y = 1 + i if arriba else 6 - i
        for x in range(12 + a, 13 + b):
            if 0 <= x < 16:
                imagen.putpixel((x, y), blanco)


sube = Image.new("RGBA", (16, 16), NADA)
for i in range(5):
    y0 = 13 - i * 3
    x0 = i * 3
    for y in range(y0, 16):
        for x in range(x0, min(16, x0 + 3)):
            sube.putpixel((x, y), CLARA if y == y0 else madera.getpixel((x, y)))
flecha_sube = sube.copy()
guardar(sube, "escalera_sube.png")

baja = Image.new("RGBA", (16, 16), OSCURA)
for i in range(5):
    y0 = 2 + i * 3
    brillo = 1.0 - i * 0.18
    for y in range(y0, min(15, y0 + 2)):
        for x in range(2, 14):
            r, g, b, _ = CLARA
            baja.putpixel((x, y), (int(r * brillo), int(g * brillo), int(b * brillo), 255))
for y in range(16):
    for x in (0, 1, 14, 15):
        baja.putpixel((x, y), CLARA)
flecha(baja, False)
guardar(baja, "escalera_baja.png")

# ------------------------------------------------------------ sonido: cuatro pasos de madera
FRECUENCIA = 22050
azar = random.Random(7)
muestras = []
for paso, tono in enumerate((150, 175, 200, 235)):
    largo = int(FRECUENCIA * 0.085)
    for n in range(largo):
        t = n / FRECUENCIA
        caida = math.exp(-t * 55)
        golpe = math.sin(2 * math.pi * tono * t) * 0.6 + azar.uniform(-1, 1) * 0.35 * math.exp(-t * 120)
        muestras.append(golpe * caida * 0.55)
with wave.open(os.path.join(PROYECTO, "assets", "sfx", "escalera.wav"), "wb") as salida:
    salida.setnchannels(1)
    salida.setsampwidth(2)
    salida.setframerate(FRECUENCIA)
    salida.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, m)) * 32000)) for m in muestras))

print("listo")
