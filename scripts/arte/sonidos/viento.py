"""Hace el soplido del ventilador del Salón Gigante: ruido suave que se repite sin que se note la unión.

Uso: python scripts/arte/sonidos/viento.py <salida.wav>
"""
import sys
import wave

import numpy as np

RATE, SECONDS = 44100, 6
n = RATE * SECONDS
freq = np.fft.rfftfreq(n, 1 / RATE)


def soplido(centro, ancho, semilla):
    """Ruido alrededor de un tono. Se arma con ondas que caben exactas en el archivo: por eso no hay unión."""
    fase = np.random.default_rng(semilla).uniform(0, 2 * np.pi, freq.size)
    fuerza = np.exp(-0.5 * (np.log2(np.maximum(freq, 1) / centro) / ancho) ** 2)
    onda = np.fft.irfft(fuerza * np.exp(1j * fase), n)
    return onda / np.abs(onda).max()


t = np.arange(n) / RATE
vuelta = 2 * np.pi * t / SECONDS  # las rachas también dan vueltas completas
racha = 0.75 + 0.18 * np.sin(2 * vuelta + 0.6) + 0.07 * np.sin(5 * vuelta)
sound = soplido(240, 0.8, 1) * 0.8 + soplido(760, 0.6, 2) * 0.45 * racha + soplido(2600, 0.8, 3) * 0.1 * racha
sound *= racha * (1 + 0.1 * np.sin(2 * np.pi * 14 * t))  # aspas: 14 golpes suaves por segundo
sound *= 0.7 / np.abs(sound).max()
with wave.open(sys.argv[1], "wb") as file:
    file.setnchannels(1)
    file.setsampwidth(2)
    file.setframerate(RATE)
    file.writeframes((sound * 32767).astype("<i2").tobytes())
