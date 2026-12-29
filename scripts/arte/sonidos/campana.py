"""Hace la campanada de la iglesia del Pueblo de la Niebla sumando los tonos de una campana grande.

Uso: python scripts/arte/sonidos/campana.py <salida.wav>
"""
import sys
import wave

import numpy as np

RATE, SECONDS, BASE = 44100, 4.5, 196.0
# (tono respecto al base, fuerza, segundos que tarda en apagarse)
PARTIALS = [(0.5, 0.5, 2.6), (1.0, 0.9, 1.7), (1.19, 0.65, 1.3), (1.5, 0.4, 1.0), (2.0, 0.8, 0.9),
            (2.52, 0.3, 0.6), (3.01, 0.3, 0.45), (4.17, 0.22, 0.28), (5.43, 0.14, 0.18), (6.8, 0.1, 0.1)]
t = np.arange(int(RATE * SECONDS)) / RATE
sound = np.zeros_like(t)
for ratio, level, decay in PARTIALS:
    for detune in (-0.0009, 0.0009):  # dos voces casi iguales: el vaivén de una campana real
        sound += level / 2 * np.sin(2 * np.pi * BASE * ratio * (1 + detune) * t) * np.exp(-t / decay)
noise = np.random.default_rng(3).normal(size=t.size)
sound += 0.12 * noise * np.exp(-t / 0.012)  # golpe del badajo
sound *= np.minimum(1, t / 0.002) * np.minimum(1, (SECONDS - t) / 0.4)
sound *= 0.8 / np.abs(sound).max()
with wave.open(sys.argv[1], "wb") as file:
    file.setnchannels(1)
    file.setsampwidth(2)
    file.setframerate(RATE)
    file.writeframes((sound * 32767).astype("<i2").tobytes())
