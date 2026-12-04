"""Erzeugt eigene, nahtlos loopende Sauger-Sounds pro Werkzeug-Stufe.

Aufruf: python3 tools/assetgen/vacuum_sounds.py
Ausgabe: assets/audio/vac_*.ogg (2 s Loops, mono, leise gemischt).
Alle Frequenzen sind Vielfache von 0,5 Hz und das Rauschen ist periodisch (per FFT),
damit der Loop ohne Knacken wiederholt.
"""
import numpy as np, wave, subprocess, os

SR = 44100
DUR = 2.0
N = int(SR * DUR)
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio")
rng = np.random.default_rng(11)
tt = np.arange(N) / SR


def per_noise(lo, hi, tilt=0.0):
    """Periodisches Bandrauschen zwischen lo und hi Hz."""
    freqs = np.fft.rfftfreq(N, 1 / SR)
    spec = np.zeros(len(freqs), dtype=complex)
    band = (freqs >= lo) & (freqs <= hi)
    mag = np.where(band, 1.0, 0.0) / np.maximum(freqs, 1.0) ** tilt
    spec = mag * np.exp(1j * rng.uniform(0, 2 * np.pi, len(freqs)))
    x = np.fft.irfft(spec, N)
    return x / (np.std(x) + 1e-9)


def snap(f):
    return round(f * DUR) / DUR


def sine(f, phase_mod=None):
    ph = 2 * np.pi * snap(f) * tt
    if phase_mod is not None:
        ph = ph + phase_mod
    return np.sin(ph)


def lfo(f, depth=1.0):
    return depth * np.sin(2 * np.pi * snap(f) * tt)


def motor(base, harmonics=6, roll=1.0):
    return sum((1.0 / k ** roll) * sine(base * k) for k in range(1, harmonics + 1))


def save(name, x, peak=0.8):
    x = x - np.mean(x)
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    p = f"/tmp/{name}.wav"
    with wave.open(p, "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", p, "-c:a", "libvorbis", "-q:a", "5",
                    f"{OUT}/{name}.ogg"], check=True)


# Akku-Handsauger: hell, sirrend, klein
x = 0.35 * motor(220, 5) + 0.3 * sine(2600, lfo(4, 0.4)) + 0.45 * per_noise(1500, 7000)
save("vac_handheld", x)

# Omas Bodenstaubsauger (auch Nass-Trocken): röchelt – unregelmäßiges Pumpen, rasselnder Motor
wheeze = 0.6 + 0.4 * np.clip(lfo(1.5) + 0.5 * lfo(3.5) + 0.3 * lfo(6), -1, 1)
rattle = per_noise(80, 400) * (0.5 + 0.5 * (lfo(23.5) > 0.6))
x = wheeze * (0.5 * motor(90, 7, 0.8) + 0.5 * per_noise(300, 3000)) + 0.35 * rattle
save("vac_upright", x)

# Wirbelwind / Baustellen-Bernd: Zyklon – wirbelndes Rauschen mit kreisender Tonhöhe
swirl = lfo(2.0, 0.8)
x = 0.4 * motor(110, 5) + 0.5 * sine(700, 6.0 * np.sin(2 * np.pi * 2.0 * tt)) * 0.4 \
    + (0.7 + 0.3 * swirl) * per_noise(400, 4500)
save("vac_cyclone", x)

# Laubsauger / Kehrmaschine: Zweitakter – knatternde Zündungen plus Heulen
pulses = np.zeros(N)
period = int(SR / 37.5)  # 37,5 Zündungen/s, passt 75-mal in 2 s
for i in range(0, N, period):
    n = min(period, N - i)
    pulses[i:i + n] += np.exp(-np.linspace(0, 9, n))
putt = np.convolve(pulses, np.ones(8) / 8, mode="same") * per_noise(60, 1200)
x = 0.9 * putt + 0.25 * sine(1500, lfo(0.5, 2)) + 0.45 * per_noise(800, 6000)
save("vac_leafblower", x)

# Triebwerk: dröhnendes Tiefrauschen plus Turbinen-Pfeifen
x = 0.9 * per_noise(30, 600, 0.5) + 0.35 * sine(3200, lfo(1.0, 0.6)) + 0.25 * sine(4800) + 0.4 * per_noise(600, 8000)
save("vac_jet", x)

# Schwarzes Loch: tiefes Brummen, schwebende Töne, leises Ziehen
drone = sine(42) + 0.7 * sine(42.5) + 0.5 * sine(63.5) + 0.35 * sine(85)
pull = sine(220, 30 * np.sin(2 * np.pi * 0.5 * tt)) * (0.25 + 0.15 * lfo(0.5))
x = 0.9 * drone + pull + 0.3 * per_noise(40, 900, 1.0) * (0.6 + 0.4 * lfo(1.0))
save("vac_blackhole", x)

print("ok")
