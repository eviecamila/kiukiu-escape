"""Genera los sonidos de texto (voces), los sonidos de botón y los dibujitos nuevos.

Uso (desde la carpeta del proyecto):   python3 herramientas/gen_v5.py
Pisa los archivos que genera: si ya cambiaste alguno a mano, respáldalo antes.
Necesita numpy y Pillow.
"""
import os
import sys
import wave

import numpy as np
from PIL import Image

RAIZ = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
FRECUENCIA = 32000


# ------------------------------------------------------------ sonidos
def tono(f0, f1, dur, forma="cuadrada", ciclo=0.5, volumen=0.4, suave=0.0):
    n = int(FRECUENCIA * dur)
    t = np.arange(n) / FRECUENCIA
    f = f0 * (f1 / f0) ** (t / dur)
    fase = (np.cumsum(f) / FRECUENCIA) % 1.0
    if forma == "cuadrada":
        s = np.where(fase < ciclo, 1.0, -1.0)
    elif forma == "triangulo":
        s = 4.0 * np.abs(fase - 0.5) - 1.0
    elif forma == "sierra":
        s = 2.0 * fase - 1.0
    elif forma == "ruido":
        azar = np.random.default_rng(7).uniform(-1.0, 1.0, n)
        # El ruido cambia de valor al ritmo de la frecuencia (suena a papel).
        indices = np.floor(np.cumsum(f) / FRECUENCIA).astype(int)
        s = azar[indices % n]
    else:
        s = np.sin(2.0 * np.pi * fase)
    if suave > 0.0:
        filtrado = np.zeros_like(s)
        acumulado = 0.0
        for i, v in enumerate(s):
            acumulado += (v - acumulado) * (1.0 - suave)
            filtrado[i] = acumulado
        s = filtrado
    subida = max(1, int(FRECUENCIA * 0.002))
    bajada = max(1, int(n * 0.55))
    envolvente = np.ones(n)
    envolvente[:subida] = np.linspace(0.0, 1.0, subida)
    envolvente[-bajada:] *= np.linspace(1.0, 0.0, bajada)
    return s * envolvente * volumen


def guardar(ruta, muestras):
    destino = os.path.join(RAIZ, ruta)
    os.makedirs(os.path.dirname(destino), exist_ok=True)
    datos = (np.clip(muestras, -1.0, 1.0) * 32767).astype("<i2")
    with wave.open(destino, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(FRECUENCIA)
        w.writeframes(datos.tobytes())


def sonidos():
    voces = {
        # Narración: parecido a tu blip (onda cuadrada que baja).
        "narracion": tono(980, 640, 0.036, "cuadrada", 0.5, 0.26, 0.45),
        "camila": tono(700, 790, 0.042, "triangulo", volumen=0.50),
        "pepe": tono(235, 208, 0.044, "cuadrada", 0.25, 0.30, 0.35),
        "kiu": tono(1050, 1750, 0.038, "seno", volumen=0.42),
        "louis_z": np.tanh(tono(150, 105, 0.055, "sierra", volumen=1.0) * 2.2) * 0.30,
        "nota": tono(5200, 3000, 0.024, "ruido", volumen=0.28, suave=0.25),
        "empleado": tono(390, 355, 0.036, "cuadrada", 0.5, 0.24, 0.40),
        "karen": tono(520, 610, 0.040, "triangulo", volumen=0.45),
        "jefe": tono(190, 168, 0.050, "sierra", volumen=0.32, suave=0.30),
        "cientifico": tono(560, 530, 0.032, "cuadrada", 0.125, 0.26, 0.30),
        "otro": tono(480, 455, 0.036, "cuadrada", 0.35, 0.24, 0.40),
    }
    for nombre, muestras in voces.items():
        guardar("assets/sfx/voces/%s.wav" % nombre, muestras)
    silencio = np.zeros(int(FRECUENCIA * 0.004))
    guardar("assets/sfx/boton.wav", np.concatenate([
        tono(620, 640, 0.028, "cuadrada", 0.5, 0.26, 0.3), silencio,
        tono(930, 960, 0.040, "cuadrada", 0.5, 0.24, 0.3)]))
    guardar("assets/sfx/listo.wav", np.concatenate([
        tono(1318, 1318, 0.045, "triangulo", volumen=0.34),
        tono(1760, 1760, 0.080, "triangulo", volumen=0.30)]))


# ------------------------------------------------------------ dibujos
NEGRO = (0, 0, 0, 255)
BLANCO = (255, 255, 255, 255)

BOTON = [
    "................", "................", "................", "....aaaaaaaa....",
    "...abbbbbbbba...", "..abbbbbbbbbba..", "..abbbbbbbbbba..", ".aabbbbbbbbbbaa.",
    "acabbbbbbbbbbaca", "acabbbbbbbbbbaca", "accabbbbbbbbacca", "acccaaaaaaaaccca",
    ".acccccccccccca.", "..acccccccccca..", "...acccccccca...", "....aaaaaaaa....",
]
LETRAS = {
    "b": ["aaaaa.", "a....a", "aaaaa.", "a....a", "aaaaa."],
    "x": ["a....a", ".a..a.", "..aa..", ".a..a.", "a....a"],
}
COLOR_BOTON = {"b": (214, 52, 52, 255), "x": (66, 122, 224, 255)}


def pintar(filas, colores):
    imagen = Image.new("RGBA", (len(filas[0]), len(filas)), (0, 0, 0, 0))
    for y, fila in enumerate(filas):
        for x, c in enumerate(fila):
            if c in colores:
                imagen.putpixel((x, y), colores[c])
    return imagen


def botones():
    for letra, forma in LETRAS.items():
        filas = [list(f) for f in BOTON]
        for dy, fila in enumerate(forma):
            for dx, c in enumerate(fila):
                if c == "a":
                    filas[5 + dy][5 + dx] = "a"
        colores = {"a": NEGRO, "b": COLOR_BOTON[letra], "c": (87, 87, 87, 255)}
        pintar(["".join(f) for f in filas], colores).save(
            os.path.join(RAIZ, "assets/ui/tecla_%s.png" % letra))


GLOBO = [
    ".kkkkkkkkk.", "kfffffffffk", "kfffffffffk", "kfffffffffk", "kfffffffffk", "kfffffffffk",
    "kfffffffffk", "kfffffffffk", "kfffffffffk", ".kkkkfkkkk.", ".....k.....",
]
SIMBOLOS = {
    # nombre: (color del globo, color del símbolo, 7 x 7)
    "feliz": (BLANCO, (30, 150, 80, 255),
              ["...##..", "...#.#.", "...#..#", "...#...", ".###...", "####...", ".##...."]),
    "triste": (BLANCO, (70, 110, 200, 255),
               [".......", ".......", ".......", "#..#..#", ".......", ".......", "......."]),
    "enojado": (BLANCO, (214, 40, 50, 255),
                [".#...#.", "##...##", "..#.#..", ".......", "..#.#..", "##...##", ".#...#."]),
    "sorpresa": (BLANCO, (214, 40, 50, 255),
                 ["..###..", "..###..", "..###..", "...#...", ".......", "..###..", "..###.."]),
    "duda": (BLANCO, (60, 80, 200, 255),
             [".####..", "#....#.", ".....#.", "...##..", "...#...", ".......", "...#..."]),
    "amor": (BLANCO, (232, 60, 120, 255),
             [".......", ".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."]),
    "nervioso": (BLANCO, (70, 170, 230, 255),
                 ["...#...", "...#...", "..###..", ".##.##.", ".####.#", ".#####.", "..###.."]),
    "alerta": ((226, 48, 62, 255), BLANCO,
               ["..###..", "..###..", "..###..", "..###..", ".......", "..###..", "..###.."]),
    "sospecha": ((255, 210, 63, 255), NEGRO,
                 ["..###..", ".##.##.", "....##.", "...##..", "...##..", ".......", "...##.."]),
}


def globos():
    carpeta = os.path.join(RAIZ, "assets/ui/emotes")
    os.makedirs(carpeta, exist_ok=True)
    for nombre, (fondo, tinta, simbolo) in SIMBOLOS.items():
        imagen = pintar(GLOBO, {"k": NEGRO, "f": fondo})
        for y, fila in enumerate(simbolo):
            for x, c in enumerate(fila):
                if c == "#":
                    imagen.putpixel((x + 2, y + 1), tinta)
        imagen.save(os.path.join(carpeta, "%s.png" % nombre))


if __name__ == "__main__":
    sonidos()
    botones()
    globos()
    print("Listo.")
