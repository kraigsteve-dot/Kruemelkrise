"""Erzeugt den Handy-Ton für Nachrichten vom Partner (assets/audio/phone.ogg).

Aufruf: python3 tools/assetgen/phone_sound.py
Zwei kurze, weiche Töne (wie ein Messenger), leise gemischt.
"""
import numpy as np, wave, subprocess, os

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio")


def tone(f, d):
    t = np.arange(int(SR * d)) / SR
    env = np.minimum(1, t / 0.008) * np.exp(-t * 14)
    return (np.sin(2 * np.pi * f * t) + 0.3 * np.sin(2 * np.pi * 2 * f * t)) * env


x = np.concatenate([tone(1320, 0.12), np.zeros(int(SR * 0.04)), tone(1760, 0.22)])
x = x / np.max(np.abs(x)) * 0.7
p = "/tmp/phone.wav"
with wave.open(p, "w") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes((x * 32767).astype(np.int16).tobytes())
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", p, "-c:a", "libvorbis", "-q:a", "5", f"{OUT}/phone.ogg"], check=True)
print("ok")
