"""Arte de la v9: fondos, bloques y escalera de los mapas 2D.

Uso:  python3 -I herramientas/gen_v9.py <carpeta del proyecto>

Son dibujos provisionales. Puedes pintar encima de los PNG, pero volver a correr
este script los sobrescribe, MENOS los tres bloques "mio" (esos son tuyos y solo
se crean si no existen). Un fondo nuevo es cualquier PNG que pongas en
assets/plataforma/fondos.
"""
import math
import os
import random
import sys

from PIL import Image, ImageDraw

PROYECTO = sys.argv[1]
PLATAFORMA = os.path.join(PROYECTO, "assets", "plataforma")
FONDOS = os.path.join(PLATAFORMA, "fondos")
BLOQUES = os.path.join(PLATAFORMA, "bloques")
os.makedirs(FONDOS, exist_ok=True)
os.makedirs(BLOQUES, exist_ok=True)

ANCHO, ALTO = 240, 120  # se guardan al doble: 480 x 240, lo que cabe en pantalla
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def c(texto):
    return tuple(int(texto[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


# ------------------------------------------------------------ bloques (12 x 12)
def bloque(pintar, semilla):
    azar = random.Random(semilla)
    imagen = Image.new("RGBA", (12, 12), (0, 0, 0, 0))
    pintar(imagen, ImageDraw.Draw(imagen), azar)
    return imagen


def ladrillo(img, d, azar):
    d.rectangle((0, 0, 11, 11), c("a83f33"))
    for y in (0, 6):
        d.line((0, y, 11, y), c("d6bda8"))
        d.line((0, y + 1, 11, y + 1), c("c4584a"))
        d.line((0, y + 5, 11, y + 5), c("7c2b27"))
    d.line((0, 1, 0, 5), c("d6bda8"))
    d.line((6, 7, 6, 11), c("d6bda8"))
    for _ in range(6):
        img.putpixel((azar.randrange(1, 12), azar.choice([2, 3, 4, 8, 9, 10])), c("8f342c"))


def tierra(img, d, azar):
    d.rectangle((0, 0, 11, 11), c("74492f"))
    for color, veces in (("8c5b3a", 22), ("5a3723", 22), ("a87a52", 5)):
        for _ in range(veces):
            img.putpixel((azar.randrange(12), azar.randrange(12)), c(color))
    for x, y in ((2, 8), (8, 3)):
        d.line((x, y, x + 1, y), c("b9926a"))
        d.line((x, y + 1, x + 1, y + 1), c("4a2d1d"))


def pasto(img, d, azar):
    tierra(img, d, azar)
    d.rectangle((0, 0, 11, 3), c("3f9b3c"))
    d.line((0, 0, 11, 0), c("8fdc5a"))
    d.line((0, 1, 11, 1), c("5cbc46"))
    for x in range(12):
        largo = [4, 5, 4, 3, 4, 6, 4, 3, 5, 4, 3, 4][x]
        d.line((x, 3, x, largo), c("2f7a33"))
    for x in (1, 5, 8):
        img.putpixel((x, 1), c("8fdc5a"))


def madera(img, d, azar):
    d.rectangle((0, 0, 11, 11), c("a8743f"))
    for y in (0, 6):
        d.line((0, y, 11, y), c("c99557"))
        d.line((0, y + 5, 11, y + 5), c("5f3d22"))
        for _ in range(3):
            x = azar.randrange(1, 8)
            fila = y + azar.randrange(2, 5)
            d.line((x, fila, x + azar.randrange(1, 4), fila), c("8a5c31"))
    for x, y in ((1, 2), (10, 2), (1, 8), (10, 8)):
        img.putpixel((x, y), c("3c2616"))


def metal(img, d, azar):
    d.rectangle((0, 0, 11, 11), c("8d99a8"))
    d.line((0, 0, 11, 0), c("c9d4e0"))
    d.line((0, 0, 0, 11), c("c9d4e0"))
    d.line((0, 11, 11, 11), c("4b5563"))
    d.line((11, 0, 11, 11), c("4b5563"))
    for x, y in ((2, 2), (9, 2), (2, 9), (9, 9)):
        img.putpixel((x, y), c("e8eef5"))
        img.putpixel((x, y + 1 if y < 5 else y - 1), c("5b6675"))
    d.line((4, 7, 7, 4), c("a9b4c2"))


def heno(img, d, azar):
    d.rectangle((0, 0, 11, 11), c("d9a82f"))
    for color, veces in (("f4d35e", 16), ("a8781f", 12), ("fbe69a", 5)):
        for _ in range(veces):
            x, y = azar.randrange(12), azar.randrange(12)
            d.line((x, y, min(11, x + azar.randrange(1, 4)), y), c(color))
    d.line((3, 0, 3, 11), c("8a4b1c"))
    d.line((8, 0, 8, 11), c("8a4b1c"))
    d.line((0, 11, 11, 11), c("8a5f18"))


NUMEROS = {1: ["..#.", ".##.", "..#.", "..#.", ".###"],
           2: [".##.", "#..#", "..#.", ".#..", "####"],
           3: ["###.", "...#", ".##.", "...#", "###."]}


def mio(numero, claro, base, oscuro):
    def pintar(img, d, azar):
        d.rectangle((0, 0, 11, 11), c(base))
        d.line((0, 0, 11, 0), c(claro))
        d.line((0, 0, 0, 11), c(claro))
        d.line((0, 11, 11, 11), c(oscuro))
        d.line((11, 0, 11, 11), c(oscuro))
        for y, fila in enumerate(NUMEROS[numero]):
            for x, punto in enumerate(fila):
                if punto == "#":
                    img.putpixel((x + 4, y + 4), c(oscuro))
                    img.putpixel((x + 4, y + 3), c("ffffff"))
    return pintar


NUESTROS = {"ladrillo": ladrillo, "pasto": pasto, "tierra": tierra, "madera": madera,
            "metal": metal, "heno": heno}
for n, (nombre, pintar) in enumerate(NUESTROS.items()):
    bloque(pintar, 90 + n).save(os.path.join(BLOQUES, nombre + ".png"))

for numero, colores in ((1, ("ff9ad5", "c94f9a", "6e2257")),
                        (2, ("8ff0f0", "2fa8b5", "135560")),
                        (3, ("ffc27a", "d97a2b", "6e3a10"))):
    ruta = os.path.join(BLOQUES, "mio%d.png" % numero)
    if not os.path.exists(ruta):
        bloque(mio(numero, *colores), numero).save(ruta)


# ------------------------------------------------------------ escalera
def escalera(img, d, azar):
    for x in (1, 9):
        d.line((x, 0, x, 11), c("e0b066"))
        d.line((x + 1, 0, x + 1, 11), c("7a4e24"))
    for y in (1, 5, 9):
        d.line((3, y, 8, y), c("e0b066"))
        d.line((3, y + 1, 8, y + 1), c("7a4e24"))


bloque(escalera, 1).save(os.path.join(PLATAFORMA, "escalera.png"))


# ------------------------------------------------------------ fondos
def degradado(colores, tramos=14):
    """De arriba a abajo, en franjas punteadas."""
    img = Image.new("RGBA", (ANCHO, ALTO))
    puntos = [c(x) for x in colores]

    def color(paso):
        t = paso / (tramos - 1) * (len(puntos) - 1)
        i = min(int(t), len(puntos) - 2)
        f = t - i
        return tuple(round(a + (b - a) * f) for a, b in zip(puntos[i], puntos[i + 1]))

    for y in range(ALTO):
        for x in range(ANCHO):
            t = y / ALTO * (tramos - 1)
            paso = int(t)
            if t - paso > (BAYER[y % 4][x % 4] + 0.5) / 16:
                paso += 1
            img.putpixel((x, y), color(min(paso, tramos - 1)))
    return img


def loma(img, base, alto, vueltas, fase, color, orilla=None):
    """Una sierra que empata consigo misma por los lados."""
    for x in range(ANCHO):
        a = 2 * math.pi * x / ANCHO
        y = int(base - alto * (0.65 * math.sin(a * vueltas + fase)
                               + 0.35 * math.sin(a * (vueltas * 2 + 1) + fase * 2)))
        for fila in range(max(0, y), ALTO):
            img.putpixel((x, fila), c(color))
        if orilla and 0 <= y < ALTO:
            img.putpixel((x, y), c(orilla))


def caja(img, x, y, w, h, color):
    """Rectángulo que da la vuelta por los lados."""
    for fx in range(x, x + w):
        for fy in range(y, y + h):
            if 0 <= fy < ALTO:
                img.putpixel((fx % ANCHO, fy), c(color))


def disco(img, cx, cy, r, color):
    for x in range(cx - r, cx + r + 1):
        for y in range(cy - r, cy + r + 1):
            if (x - cx) ** 2 + (y - cy) ** 2 <= r * r + r // 2 and 0 <= y < ALTO:
                img.putpixel((x % ANCHO, y), c(color))


def nube(img, x, y, grande, color, sombra):
    for dx, dy, r in ((0, 0, grande), (grande, -grande // 2, grande), (grande * 2, 0, grande - 1)):
        disco(img, x + dx, y + dy + 1, r, sombra)
    for dx, dy, r in ((0, 0, grande), (grande, -grande // 2, grande), (grande * 2, 0, grande - 1)):
        disco(img, x + dx, y + dy, r, color)
    caja(img, x - grande, y + 2, grande * 4 - 1, grande - 1, color)


def cielo():
    img = degradado(["4f8fd8", "86bdea", "c4e2f2"])
    for x, y, r in ((18, 24, 7), (96, 40, 5), (150, 18, 6), (210, 52, 4)):
        nube(img, x, y, r, "eef7fc", "bcd8ee")
    loma(img, 94, 11, 2, 0.6, "8fb9c9")
    loma(img, 106, 8, 3, 2.1, "6f9fa8")
    return img


def atardecer():
    img = degradado(["2d1f52", "7a2f6e", "d9585a", "f6a55a", "fbd37a"], 20)
    disco(img, 168, 82, 20, "ffe9a8")
    for y in (80, 86, 91, 95):
        caja(img, 146, y, 46, 1, "f6a55a")
    for x, y, w in ((20, 30, 40), (80, 46, 28), (190, 22, 46), (110, 14, 20)):
        caja(img, x, y, w, 2, "c9567a")
        caja(img, x + 6, y + 2, w - 14, 1, "a8446f")
    loma(img, 96, 12, 2, 1.7, "6a2c55")
    loma(img, 108, 7, 4, 0.4, "3b1a3d")
    return img


def noche():
    img = degradado(["070a1e", "111a3c", "26325c"])
    azar = random.Random(9)
    for _ in range(110):
        x, y = azar.randrange(ANCHO), azar.randrange(86)
        img.putpixel((x, y), c(azar.choice(["ffffff", "9fb4e8", "6c7fb5", "6c7fb5"])))
    for x, y in ((36, 20), (130, 12), (206, 44)):
        for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
            img.putpixel((x + dx, y + dy), c("fff6c8"))
    # Luna: lo que queda de un disco al taparlo con otro.
    for x in range(168, 198):
        for y in range(14, 44):
            if (x - 182) ** 2 + (y - 28) ** 2 <= 150 and (x - 176) ** 2 + (y - 25) ** 2 > 105:
                img.putpixel((x, y), c("e8ecf5"))
    loma(img, 94, 12, 2, 4.0, "141c38")
    loma(img, 108, 8, 3, 1.0, "0b1126")
    return img


def granja():
    img = degradado(["6fb0e4", "a9d6ee", "e0f0e4"])
    for x, y, r in ((40, 22, 6), (170, 30, 5)):
        nube(img, x, y, r, "f4fbff", "c4ddee")
    loma(img, 82, 10, 2, 0.2, "93c07a", "a9d38c")
    # Granero a lo lejos.
    for fila in range(12):
        caja(img, 150 - fila - 4, 62 + fila, fila * 2 + 10, 1, "7d4a55")
    caja(img, 136, 74, 30, 22, "a65a58")
    caja(img, 146, 82, 10, 14, "6d3b42")
    caja(img, 148, 66, 6, 5, "f0dfc4")
    for x in (146, 151, 155):
        caja(img, x, 82, 1, 14, "d8b9a0")
    loma(img, 96, 8, 3, 2.4, "6ea659", "86bb69")
    for x in range(0, ANCHO, 12):
        caja(img, x, 102, 2, 12, "c9ad85")
    caja(img, 0, 105, ANCHO, 1, "b8976f")
    caja(img, 0, 110, ANCHO, 1, "b8976f")
    caja(img, 0, 114, ANCHO, 6, "5c8f4b")
    return img


def fabrica():
    img = degradado(["1d1a22", "3a3038", "6a4c40"])
    azar = random.Random(4)
    for x, y, r in ((46, 22, 8), (58, 12, 10), (160, 28, 7), (172, 16, 11)):
        disco(img, x, y, r, "4a3f47")
    for x, w, h in ((34, 9, 70), (150, 10, 62), (214, 7, 48)):
        caja(img, x, ALTO - h, w, h, "2a232b")
        caja(img, x - 1, ALTO - h, w + 2, 3, "3d333d")
        caja(img, x, ALTO - h + 8, w, 3, "7a3b34")
    x = 0
    while x < ANCHO:
        w = azar.randrange(22, 40)
        h = azar.randrange(24, 46)
        w = min(w, ANCHO - x)
        caja(img, x, ALTO - h, w, h, "211c24")
        caja(img, x, ALTO - h, w, 1, "3d333d")
        for vx in range(x + 3, x + w - 3, 6):
            for vy in range(ALTO - h + 5, ALTO - 4, 8):
                if azar.random() < 0.45:
                    caja(img, vx, vy, 3, 3, azar.choice(["c98f3f", "a86b30"]))
                else:
                    caja(img, vx, vy, 3, 3, "17131a")
        x += w
    return img


def laboratorio():
    img = Image.new("RGBA", (ANCHO, ALTO), c("10292f"))
    for x in range(0, ANCHO, 40):
        caja(img, x, 0, 1, ALTO, "0a1b20")
        caja(img, x + 1, 0, 1, ALTO, "18393f")
    for y in (30, 90):
        caja(img, 0, y, ANCHO, 1, "0a1b20")
        caja(img, 0, y + 1, ANCHO, 1, "18393f")
    caja(img, 0, 8, ANCHO, 5, "24474d")
    caja(img, 0, 8, ANCHO, 1, "35636a")
    for x in range(16, ANCHO, 60):
        caja(img, x, 6, 4, 9, "35636a")
    azar = random.Random(7)
    for x, y in ((6, 42), (86, 52), (166, 40)):
        caja(img, x, y, 30, 22, "1f4148")
        caja(img, x + 2, y + 2, 26, 18, "07161a")
        for fila in range(y + 5, y + 18, 3):
            caja(img, x + 4, fila, azar.randrange(8, 22), 1, "2f7d62")
    for x in (54, 134, 214):
        caja(img, x, 48, 14, 34, "1b3a41")
        caja(img, x + 2, 52, 10, 26, "17484a")
        caja(img, x + 3, 62, 8, 15, "1f6a5c")
        for _ in range(5):
            img.putpixel(((x + 3 + azar.randrange(8)) % ANCHO, 55 + azar.randrange(20)), c("4aa88a"))
    caja(img, 0, 104, ANCHO, 16, "0c2025")
    for x in range(0, ANCHO, 16):
        caja(img, x, 104, 8, 2, "5a5230")
    return img


for nombre, pintar in (("cielo", cielo), ("atardecer", atardecer), ("noche", noche),
                       ("granja", granja), ("fabrica", fabrica), ("laboratorio", laboratorio)):
    pintar().resize((ANCHO * 2, ALTO * 2), Image.NEAREST).save(os.path.join(FONDOS, nombre + ".png"))

print("Listo: fondos, bloques y escalera en", PLATAFORMA)
