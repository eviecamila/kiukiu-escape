#!/usr/bin/env python3
"""Sintetiza la música chiptune y los efectos PROVISIONALES (composiciones originales).
Uso (desde la carpeta del proyecto):  python3 herramientas/gen_musica.py
Requiere numpy y ffmpeg. Para usar tu música, reemplaza el .ogg con el mismo nombre."""
import os
import subprocess
import tempfile
import wave
import numpy as np

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MUS = os.path.join(RAIZ, "assets", "music")
SFX = os.path.join(RAIZ, "assets", "sfx")
os.makedirs(MUS, exist_ok=True)
os.makedirs(SFX, exist_ok=True)
SR = 32000
rng = np.random.default_rng(12)
NOTAS = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}


def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def envolvente(n, ataque=0.005, caida=0.04, sosten=0.7):
    e = np.full(n, sosten)
    a = min(n, int(SR * ataque))
    e[:a] = np.linspace(0, 1, a)
    c = min(n - a, int(SR * caida))
    e[a:a + c] = np.linspace(1, sosten, c)
    s = min(n, int(SR * 0.02))
    e[n - s:] *= np.linspace(1, 0, s)
    return e


def pulso(f, dur, ancho=0.5, vib=0.0):
    n = int(SR * dur)
    t = np.arange(n) / SR
    fase = f * t + vib * np.sin(2 * np.pi * 6 * t)
    return np.where(fase % 1.0 < ancho, 1.0, -1.0) * envolvente(n)


def triangulo(f, dur):
    n = int(SR * dur)
    t = np.arange(n) / SR
    o = 2 * np.abs(2 * ((f * t) % 1.0) - 1) - 1
    return np.round(o * 7) / 7 * envolvente(n, sosten=0.9)


def piano(f, dur):
    n = int(SR * dur)
    t = np.arange(n) / SR
    o = sum(np.sin(2 * np.pi * f * k * t) / k ** 1.6 for k in range(1, 6))
    return o * np.exp(-3.2 * t) * envolvente(n, sosten=1.0)


def bombo(dur=0.12):
    n = int(SR * dur)
    t = np.arange(n) / SR
    return np.sin(2 * np.pi * (120 * t - 330 * t * t)) * np.exp(-28 * t)


def ruido(dur, decae):
    n = int(SR * dur)
    return rng.uniform(-1, 1, n) * np.exp(-decae * np.arange(n) / SR)


def pon(mezcla, inicio, onda, vol):
    i = int(inicio * SR)
    j = min(len(mezcla), i + len(onda))
    if j > i:
        mezcla[i:j] += onda[:j - i] * vol


def escribe_wav(ruta, datos):
    datos = np.clip(datos, -1, 1)
    with wave.open(ruta, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((datos * 32000).astype(np.int16).tobytes())


def acorde(nombre):
    menor = nombre.endswith("m")
    raiz = NOTAS[nombre[:-1] if menor else nombre]
    return [raiz, raiz + (3 if menor else 4), raiz + 7]


def pista(nombre, bpm, acordes, ritmo, arpegio, bateria=True, instrumento="pulso", vueltas=2):
    """acordes: un acorde por compás. ritmo: lista de (paso 0-15, grado, duración en pasos)."""
    paso = 60 / bpm / 4
    compas = paso * 16
    total = len(acordes) * vueltas
    mezcla = np.zeros(int(SR * compas * total))
    for c in range(total):
        notas = acorde(acordes[c % len(acordes)])
        t0 = c * compas
        for k in range(0, 16, 2):
            bajo = 36 + notas[0] + (12 if k % 4 == 2 else 0)
            if instrumento == "pulso" or k % 8 == 0:
                pon(mezcla, t0 + k * paso, triangulo(hz(bajo), paso * 1.8), 0.28)
        for k in range(0, 16, arpegio):
            n = 60 + notas[(k // arpegio) % 3] + (12 if (k // arpegio) % 6 >= 3 else 0)
            if instrumento == "pulso":
                pon(mezcla, t0 + k * paso, pulso(hz(n), paso * arpegio * 0.85, 0.125), 0.09)
            else:
                pon(mezcla, t0 + k * paso, piano(hz(n), paso * arpegio * 2), 0.10)
        escala = [notas[0], notas[1], notas[2], notas[0] + 12, notas[1] + 12, notas[2] + 12]
        variante = ritmo[(c // 2) % len(ritmo)]
        for inicio, grado, largo in variante:
            n = 72 + escala[grado]
            if instrumento == "pulso":
                pon(mezcla, t0 + inicio * paso, pulso(hz(n), largo * paso * 0.9, 0.25, 0.08), 0.15)
            else:
                pon(mezcla, t0 + inicio * paso, piano(hz(n), largo * paso * 1.6), 0.22)
        if bateria:
            for k in range(0, 16, 2):
                pon(mezcla, t0 + k * paso, ruido(0.04, 120), 0.07)
            for k in (0, 6, 8):
                pon(mezcla, t0 + k * paso, bombo(), 0.35)
            for k in (4, 12):
                pon(mezcla, t0 + k * paso, ruido(0.12, 30), 0.16)
    pico = np.max(np.abs(mezcla))
    mezcla = mezcla / pico * 0.85
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, "p.wav")
        escribe_wav(wav, mezcla)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "4",
                        os.path.join(MUS, nombre + ".ogg")], check=True)


A = [(0, 3, 3), (3, 2, 3), (6, 4, 2), (8, 3, 4), (12, 1, 2), (14, 2, 2)]
B = [(0, 5, 2), (2, 4, 2), (4, 3, 4), (10, 2, 2), (12, 3, 4)]
C = [(0, 0, 6), (8, 2, 6)]
D = [(0, 3, 2), (2, 3, 2), (4, 4, 2), (6, 5, 4), (12, 4, 2), (14, 3, 2)]

pista("menu", 138, ["C", "G", "Am", "F", "C", "G", "F", "G"], [A, B], 1)
pista("piano", 84, ["F", "Am", "A#", "C"], [C, A], 2, bateria=False, instrumento="piano", vueltas=2)
pista("granja", 108, ["G", "Em", "C", "D"], [A, C], 2, vueltas=4)
pista("sigilo", 92, ["Am", "Am", "F", "E"], [C, C], 4, vueltas=4)
pista("escape", 164, ["Em", "C", "G", "D", "Em", "C", "D", "D"], [D, B], 1)


# ---------------------------------------------------------------- efectos
def barrido(f0, f1, dur, ancho=0.5):
    n = int(SR * dur)
    f = np.linspace(f0, f1, n)
    fase = np.cumsum(f) / SR
    return np.where(fase % 1.0 < ancho, 1.0, -1.0) * envolvente(n)


def une(*trozos):
    return np.concatenate(trozos)


def mudo(d):
    return np.zeros(int(SR * d))


EFECTOS = {
    "cacareo": une(barrido(520, 880, 0.07, 0.3), mudo(0.02), barrido(900, 480, 0.12, 0.3)),
    "recoger": une(pulso(hz(76), 0.06, 0.25), pulso(hz(83), 0.1, 0.25)),
    "ok": une(pulso(hz(72), 0.06), pulso(hz(79), 0.08)),
    "alerta": une(pulso(hz(81), 0.1), mudo(0.04), pulso(hz(81), 0.16)),
    "revivir": une(*[pulso(hz(n), 0.07, 0.125) for n in (60, 64, 67, 72, 76, 79, 84)]),
    "perder": une(*[pulso(hz(n), 0.14, 0.25) for n in (67, 63, 60, 55)]),
    "checkpoint": une(pulso(hz(67), 0.08, 0.25), pulso(hz(74), 0.08, 0.25), pulso(hz(79), 0.18, 0.25)),
    "mensaje": une(pulso(hz(88), 0.05, 0.125), mudo(0.03), pulso(hz(91), 0.09, 0.125)),
}
for nombre, onda in EFECTOS.items():
    escribe_wav(os.path.join(SFX, nombre + ".wav"), onda * 0.35)

print("Música y efectos generados en assets/")
