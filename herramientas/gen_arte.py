#!/usr/bin/env python3
"""Genera todo el pixel art provisional de Kiu Kiu Escape.
Uso (desde la carpeta del proyecto):  python3 herramientas/gen_arte.py
Requiere Pillow. Cambia colores o formas y vuelve a correrlo."""
import os
import random
from PIL import Image, ImageDraw

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SPR = os.path.join(RAIZ, "assets", "sprites")
CIN = os.path.join(RAIZ, "assets", "cinematicas")
os.makedirs(SPR, exist_ok=True)
os.makedirs(CIN, exist_ok=True)
random.seed(7)

NEGRO = (28, 18, 36, 255)
BLANCO = (246, 242, 232, 255)
SOMBRA = (205, 196, 190, 255)
ROJO = (226, 48, 62, 255)
ROSA = (255, 150, 180, 255)
NARANJA = (245, 148, 40, 255)
AMARILLO = (255, 214, 70, 255)


def lienzo(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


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


def guarda(im, nombre, carpeta=SPR):
    im.save(os.path.join(carpeta, nombre + ".png"))


# ---------------------------------------------------------------- aves
def ave(cuerpo, ala, cresta, color_cresta, cuadro=0):
    """cresta: 'larga', 'corta' o 'mini'. El ave mira a la derecha."""
    im = lienzo(18, 18)
    d = ImageDraw.Draw(im)
    d.polygon([(1, 6), (5, 9), (4, 13), (2, 11)], fill=cuerpo)
    d.ellipse([3, 8, 13, 14], fill=cuerpo)
    d.ellipse([8, 5, 14, 11], fill=cuerpo)
    d.ellipse([5, 9, 9, 12], fill=ala)
    if cresta == "larga":
        d.polygon([(8, 6), (7, 1), (9, 3), (10, 1), (11, 3), (13, 1), (13, 5)], fill=color_cresta)
    elif cresta == "corta":
        d.rectangle([10, 3, 12, 4], fill=color_cresta)
        d.point((9, 4), fill=color_cresta)
    else:
        d.rectangle([10, 4, 11, 4], fill=color_cresta)
    d.polygon([(14, 7), (16, 8), (14, 9)], fill=NARANJA)
    d.point((13, 10), fill=color_cresta)
    patas = [(7, 15), (11, 15)] if cuadro == 0 else [(6, 15), (12, 14)]
    for px, py in patas:
        d.line([(px, 14), (px, py)], fill=NARANJA)
        d.point((px + 1, py), fill=NARANJA)
    im = contorno(im)
    ImageDraw.Draw(im).point((12, 7), fill=NEGRO)
    return im


SKINS = [
    (BLANCO, SOMBRA),
    ((196, 128, 72, 255), (150, 92, 52, 255)),
    ((74, 70, 92, 255), (52, 48, 70, 255)),
    ((255, 210, 90, 255), (224, 164, 48, 255)),
]
for i, (c, a) in enumerate(SKINS):
    for f in (0, 1):
        guarda(ave(c, a, "larga", ROJO, f), f"kiu{i}_{f}")
for f in (0, 1):
    guarda(ave(BLANCO, SOMBRA, "corta", ROSA, f), f"gallina_{f}")
    guarda(ave((226, 218, 204, 255), (186, 170, 150, 255), "corta", ROJO, f), f"gallo_{f}")


def ave_caida():
    base = ave(BLANCO, SOMBRA, "corta", ROSA, 0).rotate(90, expand=True)
    im = lienzo(18, 22)
    im.paste(base, (0, 4), base)
    d = ImageDraw.Draw(im)
    d.ellipse([4, 0, 13, 3], outline=AMARILLO)
    return im


guarda(ave_caida(), "ave_caida_0")


# ---------------------------------------------------------------- personas
def persona(pelo, camisa, pantalon, piel, estilo, cuadro=0):
    im = lienzo(18, 28)
    d = ImageDraw.Draw(im)
    if estilo == "coleta":
        d.rectangle([3, 6, 5, 15], fill=pelo)
    d.rectangle([5, 3, 12, 11], fill=piel)
    d.rectangle([5, 2, 12, 4], fill=pelo)
    d.rectangle([5, 4, 6, 8], fill=pelo)
    if estilo == "gorra":
        d.rectangle([5, 1, 12, 3], fill=(60, 110, 190, 255))
        d.rectangle([12, 3, 15, 3], fill=(60, 110, 190, 255))
        d.rectangle([8, 9, 12, 9], fill=pelo)
    if estilo == "chongo":
        d.ellipse([3, 1, 7, 5], fill=pelo)
    if estilo == "calvo":
        d.rectangle([6, 2, 12, 4], fill=piel)
    d.rectangle([4, 12, 13, 20], fill=camisa)
    d.rectangle([2, 12, 3, 18], fill=camisa)
    d.rectangle([14, 12, 15, 18], fill=camisa)
    d.rectangle([2, 19, 3, 20], fill=piel)
    d.rectangle([14, 19, 15, 20], fill=piel)
    if estilo == "traje":
        d.polygon([(7, 12), (10, 12), (9, 17), (8, 17)], fill=BLANCO)
        d.line([(9, 13), (9, 17)], fill=ROJO)
    if cuadro == 0:
        d.rectangle([5, 21, 7, 26], fill=pantalon)
        d.rectangle([10, 21, 12, 26], fill=pantalon)
    else:
        d.rectangle([4, 21, 6, 26], fill=pantalon)
        d.rectangle([11, 21, 13, 25], fill=pantalon)
    im = contorno(im)
    d = ImageDraw.Draw(im)
    d.point((8, 6), fill=NEGRO)
    d.point((11, 6), fill=NEGRO)
    return im


PIEL = (224, 172, 128, 255)
GENTE = {
    "camila": ((72, 40, 60, 255), (170, 100, 220, 255), (50, 70, 130, 255), PIEL, "coleta"),
    "pepe": ((60, 40, 30, 255), (190, 130, 60, 255), (80, 70, 60, 255), (200, 140, 100, 255), "gorra"),
    "jefe": ((40, 36, 44, 255), (48, 52, 70, 255), (38, 40, 54, 255), PIEL, "traje"),
    "karen": ((190, 120, 50, 255), (90, 160, 150, 255), (70, 60, 80, 255), PIEL, "chongo"),
    "empleado": ((46, 30, 24, 255), (70, 140, 90, 255), (60, 66, 90, 255), (186, 128, 92, 255), "gorra"),
}
for nombre, datos in GENTE.items():
    for f in (0, 1):
        guarda(persona(*datos, cuadro=f), f"{nombre}_{f}")


# ---------------------------------------------------------------- objetos
def objeto(nombre, w, h, dibuja):
    im = lienzo(w, h)
    dibuja(ImageDraw.Draw(im))
    guarda(contorno(im), nombre + "_0")


objeto("revivir", 14, 16, lambda d: (d.ellipse([2, 2, 11, 13], fill=AMARILLO),
                                     d.ellipse([4, 4, 6, 7], fill=BLANCO)))
objeto("nota", 14, 14, lambda d: (d.rectangle([2, 2, 11, 11], fill=BLANCO),
                                  d.line([(4, 4), (9, 4)], fill=NEGRO),
                                  d.line([(4, 6), (8, 7)], fill=NEGRO),
                                  d.line([(3, 9), (9, 9)], fill=NEGRO)))
objeto("hoja", 14, 14, lambda d: (d.rectangle([2, 2, 9, 11], fill=BLANCO),
                                  d.line([(12, 2), (7, 10)], fill=(70, 120, 220, 255), width=2)))
objeto("picotazo", 14, 14, lambda d: (d.polygon([(2, 12), (5, 6), (8, 9)], fill=NARANJA),
                                      d.line([(7, 7), (11, 3)], fill=(150, 160, 180, 255), width=3)))
objeto("reloj", 14, 16, lambda d: (d.rectangle([5, 1, 8, 14], fill=(90, 70, 140, 255)),
                                   d.rectangle([2, 4, 11, 11], fill=(40, 40, 52, 255)),
                                   d.rectangle([4, 6, 9, 9], fill=(90, 230, 200, 255))))
objeto("cono", 12, 14, lambda d: (d.polygon([(5, 1), (9, 11), (1, 11)], fill=NARANJA),
                                  d.line([(3, 7), (7, 7)], fill=BLANCO),
                                  d.rectangle([1, 11, 10, 12], fill=NARANJA)))


# ---------------------------------------------------------------- texturas
def ruido(nombre, base, variacion, extra=None, tam=16):
    im = Image.new("RGBA", (tam, tam), base + (255,))
    p = im.load()
    for y in range(tam):
        for x in range(tam):
            k = random.choice([-variacion, 0, 0, 0, variacion])
            p[x, y] = tuple(max(0, min(255, c + k)) for c in base) + (255,)
    if extra:
        extra(ImageDraw.Draw(im))
    guarda(im, nombre)


ruido("piso_tierra", (150, 108, 74), 12)
ruido("piso_concreto", (130, 128, 142), 8, lambda d: d.rectangle([0, 0, 15, 15], outline=(112, 110, 124, 255)))
ruido("piso_pasto", (92, 150, 76), 14)
ruido("camino", (70, 66, 78), 8)
ruido("pared", (176, 82, 70), 6, lambda d: [d.line([(0, y), (15, y)], fill=(120, 56, 52, 255)) for y in (0, 5, 10, 15)]
      + [d.line([(x, y), (x, y + 4)], fill=(120, 56, 52, 255)) for x, y in ((4, 0), (11, 5), (4, 10))])
ruido("jaula", (58, 50, 66), 4, lambda d: [d.line([(x, 0), (x, 15)], fill=(190, 192, 206, 255)) for x in (1, 5, 9, 13)]
      + [d.line([(0, y), (15, y)], fill=(140, 142, 158, 255)) for y in (0, 15)])
ruido("heno", (220, 178, 70), 26, lambda d: [d.line([(x, 3), (x + 5, 9)], fill=(246, 214, 110, 255)) for x in (1, 6, 10)])
ruido("madera", (146, 94, 54), 8, lambda d: (d.rectangle([0, 0, 15, 15], outline=(88, 54, 34, 255)),
                                            d.line([(0, 0), (15, 15)], fill=(88, 54, 34, 255))))
ruido("metal", (96, 150, 200), 5, lambda d: d.rectangle([0, 0, 15, 15], outline=(60, 100, 150, 255)))
ruido("vidrio", (150, 220, 235), 8, lambda d: d.line([(3, 12), (12, 3)], fill=(230, 250, 255, 255)))
ruido("llanta", (34, 30, 40), 6)


# ---------------------------------------------------------------- mapa de QWays (220x160)
def mapa():
    im = Image.new("RGBA", (220, 160), (46, 96, 150, 255))
    d = ImageDraw.Draw(im)
    tierra = [(40, 12), (75, 18), (95, 28), (112, 52), (130, 62), (138, 80), (134, 98), (145, 112), (160, 120),
              (178, 116), (182, 102), (206, 96), (216, 104), (204, 128), (194, 142), (180, 146), (166, 140),
              (150, 146), (128, 144), (104, 130), (84, 116), (76, 96), (66, 80), (54, 62), (44, 42), (34, 24)]
    baja = [(12, 10), (24, 10), (32, 30), (42, 50), (52, 68), (56, 82), (50, 80), (40, 64), (28, 46), (20, 28)]
    for forma in (tierra, baja):
        d.polygon(forma, fill=(120, 176, 90, 255), outline=(38, 80, 52, 255))
    ruta = [(208, 108), (182, 124), (164, 132), (142, 114), (122, 108), (96, 102), (80, 90), (66, 72), (52, 50)]
    for a, b in zip(ruta, ruta[1:]):
        d.line([a, b], fill=(255, 214, 70, 255), width=1)
    guarda(im, "mapa")


mapa()

# ---------------------------------------------------------------- icono
ic = lienzo(18, 18)
fondo = Image.new("RGBA", (18, 18), (45, 35, 80, 255))
fondo.alpha_composite(ave(BLANCO, SOMBRA, "larga", ROJO, 0))
fondo.resize((144, 144), Image.NEAREST).save(os.path.join(RAIZ, "icon.png"))


# ---------------------------------------------------------------- cinematicas 320x180
def spr(nombre):
    return Image.open(os.path.join(SPR, nombre + ".png")).convert("RGBA")


def pega(im, nombre, x, y, escala=3, voltear=False):
    s = spr(nombre)
    if voltear:
        s = s.transpose(Image.FLIP_LEFT_RIGHT)
    s = s.resize((s.width * escala, s.height * escala), Image.NEAREST)
    im.alpha_composite(s, (x, y))


def escena(cielo, suelo, horizonte=100):
    im = Image.new("RGBA", (320, 180), cielo + (255,))
    ImageDraw.Draw(im).rectangle([0, horizonte, 320, 180], fill=suelo + (255,))
    return im


# incubadora
im = escena((54, 44, 88), (96, 92, 110))
d = ImageDraw.Draw(im)
d.rectangle([60, 40, 260, 120], fill=(180, 186, 204, 255), outline=NEGRO)
for fila in range(2):
    for col in range(7):
        x, y = 72 + col * 26, 52 + fila * 32
        d.rectangle([x, y, x + 20, y + 24], fill=(70, 60, 90, 255))
        d.ellipse([x + 4, y + 6, x + 15, y + 21], fill=(250, 236, 200, 255))
pega(im, "kiu0_0", 134, 86, 3)
guarda(im, "incubadora", CIN)

# trailer
im = escena((126, 196, 232), (110, 150, 82))
d = ImageDraw.Draw(im)
d.rectangle([0, 118, 320, 158], fill=(70, 66, 78, 255))
for x in range(6, 320, 40):
    d.rectangle([x, 137, x + 20, 139], fill=AMARILLO)
d.rectangle([52, 66, 210, 128], fill=(226, 226, 236, 255), outline=NEGRO)
d.rectangle([214, 84, 262, 128], fill=(200, 60, 66, 255), outline=NEGRO)
d.rectangle([236, 90, 256, 106], fill=(160, 224, 240, 255), outline=NEGRO)
for x in (66, 92, 180, 222, 246):
    d.ellipse([x, 118, x + 20, 138], fill=NEGRO)
    d.ellipse([x + 6, 124, x + 14, 132], fill=(150, 150, 160, 255))
for x in (62, 100, 138):
    pega(im, "gallina_0", x, 70, 2)
guarda(im, "trailer", CIN)

# yate
im = escena((252, 170, 130), (40, 110, 170))
d = ImageDraw.Draw(im)
d.ellipse([240, 24, 280, 64], fill=AMARILLO)
d.polygon([(70, 110), (260, 110), (230, 140), (100, 140)], fill=BLANCO, outline=NEGRO)
d.rectangle([120, 84, 210, 110], fill=(226, 226, 236, 255), outline=NEGRO)
for x in (130, 156, 182):
    d.ellipse([x, 90, x + 14, 104], fill=(120, 200, 230, 255), outline=NEGRO)
for y in range(148, 180, 10):
    for x in range((y % 20), 320, 36):
        d.line([(x, y), (x + 14, y)], fill=(150, 210, 240, 255))
guarda(im, "yate", CIN)

# asignando jaulas
im = escena((60, 48, 80), (130, 128, 142))
d = ImageDraw.Draw(im)
for col in range(5):
    x = 14 + col * 62
    d.rectangle([x, 40, x + 46, 90], fill=(58, 50, 66, 255), outline=(190, 192, 206, 255))
    for bx in range(x + 8, x + 46, 8):
        d.line([(bx, 40), (bx, 90)], fill=(190, 192, 206, 255))
pega(im, "karen_0", 70, 74)
pega(im, "empleado_0", 214, 74, voltear=True)
pega(im, "kiu0_0", 130, 116)
for x in (24, 172, 262):
    pega(im, "gallina_0", x, 122, 2)
guarda(im, "jaulas", CIN)

# camila y pepe
im = escena((190, 150, 110), (110, 86, 70), 120)
d = ImageDraw.Draw(im)
d.rectangle([24, 22, 96, 70], fill=(150, 220, 240, 255), outline=NEGRO)
pega(im, "camila_0", 74, 46, 4)
pega(im, "pepe_0", 176, 46, 4, voltear=True)
d.rectangle([48, 140, 272, 156], fill=(146, 94, 54, 255), outline=NEGRO)
guarda(im, "camila_pepe", CIN)

# proyeccion del manual
im = escena((30, 24, 48), (54, 46, 70), 124)
d = ImageDraw.Draw(im)
d.polygon([(160, 176), (74, 20), (246, 20)], fill=(70, 66, 100, 255))
d.rectangle([74, 18, 246, 98], fill=(240, 240, 228, 255), outline=NEGRO)
d.rectangle([86, 26, 234, 36], fill=ROJO)
for y in range(46, 90, 10):
    d.rectangle([90, y, 96, y + 4], fill=NEGRO)
    d.rectangle([104, y, 104 + random.randint(70, 124), y + 3], fill=(110, 110, 120, 255))
pega(im, "pepe_0", 252, 74)
pega(im, "camila_0", 40, 92)
for x in (104, 186):
    pega(im, "empleado_0", x, 108)
guarda(im, "manual", CIN)

# hospital
im = escena((140, 190, 220), (120, 120, 130), 130)
d = ImageDraw.Draw(im)
d.rectangle([160, 34, 292, 130], fill=BLANCO, outline=NEGRO)
d.rectangle([218, 46, 234, 78], fill=ROJO)
d.rectangle([210, 54, 242, 70], fill=ROJO)
d.rectangle([212, 96, 240, 130], fill=(120, 200, 230, 255), outline=NEGRO)
pega(im, "camila_0", 70, 68)
guarda(im, "hospital", CIN)

print("Arte generado en assets/ ")
