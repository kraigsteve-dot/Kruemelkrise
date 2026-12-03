"""Erzeugt die Musik-Loops für KRÜMELKRISE (komplett synthetisch, keine fremden Samples).

  music_menu.ogg      ruhig, warm, langsam (Menü)
  music_game.ogg      locker, leicht hüpfend (Wohnzimmer)
  music_proposal.ogg  romantisch-kitschig (Antrags-Szene)
  sparkle.ogg         Glitzern, wenn der Ring freiliegt
  beep.ogg            Metalldetektor
  plopp.ogg           Ausleeren am Mülleimer
  meow.ogg            Katze

Aufruf: python3 tools/assetgen/music.py
Alle Loops sind nahtlos: Ausklänge am Ende werden an den Anfang zurückgefaltet.
"""
import os
import subprocess
import wave

import numpy as np
from scipy.signal import butter, sosfilt

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio")
rng = np.random.default_rng(1234)


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def lp(x, cut):
    return sosfilt(butter(2, cut, "low", fs=SR, output="sos"), x)


def hp(x, cut):
    return sosfilt(butter(2, cut, "high", fs=SR, output="sos"), x)


class Track:
    def __init__(self, bpm, bars, beats_per_bar=4):
        self.beat = 60.0 / bpm
        self.length = int(round(bars * beats_per_bar * self.beat * SR))
        self.l = np.zeros(self.length + SR * 4)
        self.r = np.zeros(self.length + SR * 4)

    def add(self, start_beat, sig, pan=0.0, gain=1.0):
        s = int(round(start_beat * self.beat * SR))
        gl = gain * np.sqrt(0.5 * (1 - pan))
        gr = gain * np.sqrt(0.5 * (1 + pan))
        self.l[s:s + len(sig)] += sig * gl
        self.r[s:s + len(sig)] += sig * gr

    def render(self, name, level=0.8):
        out = []
        for ch in (self.l, self.r):
            x = ch[: self.length].copy()
            tail = ch[self.length:]
            x[: len(tail)] += tail[: self.length]   # Ausklang an den Anfang falten -> nahtlos
            out.append(x)
        st = np.stack(out, axis=1)
        st = st / (np.max(np.abs(st)) + 1e-9) * level
        write(name, st)


def write(name, st):
    if st.ndim == 1:
        st = np.stack([st, st], axis=1)
    p = f"/tmp/{name}.wav"
    with wave.open(p, "w") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((st * 32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", p, "-c:a", "libvorbis", "-q:a", "4",
                    os.path.join(OUT, f"{name}.ogg")], check=True)


def tt(d):
    return np.arange(int(d * SR)) / SR


# ---------------------------------------------------------------- Instrumente

def epiano(note, dur, vel=1.0):
    """Weiches E-Piano: Sinus + Obertöne, leichte Verstimmung, Glocken-Anschlag."""
    f = midi(note)
    t = tt(dur + 1.2)
    env = np.exp(-t * 1.6) * (1 - np.exp(-t * 300))
    rel = np.clip((dur + 1.2 - t) / 1.2, 0, 1)
    x = (np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * f * 1.003 * t)
         + 0.18 * np.sin(2 * np.pi * 2 * f * t) * np.exp(-t * 3)
         + 0.08 * np.sin(2 * np.pi * 7 * f * t) * np.exp(-t * 18))
    return x * env * rel * vel


def pad(note, dur, vel=1.0):
    f = midi(note)
    t = tt(dur + 0.8)
    att = np.clip(t / 0.6, 0, 1)
    rel = np.clip((dur + 0.8 - t) / 0.8, 0, 1)
    x = sum(np.sin(2 * np.pi * f * d * t + p) for d, p in ((1.0, 0), (1.004, 1.3), (0.996, 2.1)))
    x += 0.3 * np.sin(2 * np.pi * 2 * f * t)
    return lp(x, 2200) * att * rel * vel / 3


def bass(note, dur, vel=1.0):
    f = midi(note)
    t = tt(dur + 0.15)
    env = (1 - np.exp(-t * 200)) * np.exp(-t * 2.2) * np.clip((dur + 0.15 - t) / 0.15, 0, 1)
    x = np.sin(2 * np.pi * f * t) + 0.25 * np.sin(2 * np.pi * 2 * f * t)
    return x * env * vel


def pluck(note, dur=0.5, vel=1.0):
    f = midi(note)
    t = tt(dur + 0.6)
    x = np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * 2 * f * t) + 0.15 * np.sin(2 * np.pi * 3 * f * t)
    return x * np.exp(-t * 5.5) * (1 - np.exp(-t * 500)) * vel


def bell(note, vel=1.0):
    f = midi(note)
    t = tt(2.0)
    x = np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 3) \
        + 0.25 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 6)
    return x * np.exp(-t * 2.2) * vel


def shaker(vel=1.0):
    n = int(0.09 * SR)
    x = hp(rng.normal(0, 1, n), 6000)
    return x * np.exp(-np.linspace(0, 7, n)) * vel


def kick(vel=1.0):
    t = tt(0.3)
    f = 50 + 90 * np.exp(-t * 30)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 12) * vel


def snap(vel=1.0):
    n = int(0.15 * SR)
    x = hp(lp(rng.normal(0, 1, n), 5000), 1200)
    return x * np.exp(-np.linspace(0, 10, n)) * vel


# ---------------------------------------------------------------- Stücke

def chord_notes(root, kind):
    shapes = {"maj7": (0, 4, 7, 11), "m7": (0, 3, 7, 10), "7": (0, 4, 7, 10),
              "add9": (0, 4, 7, 14), "maj": (0, 4, 7), "sus": (0, 5, 7, 10), "m9": (0, 3, 7, 14)}
    return [root + i for i in shapes[kind]]


def make_menu():
    # 76 BPM, 8 Takte, ganz entspannt: Fmaj7 – Em7 – Dm7 – Cadd9 (x2, zweites Mal mit Melodie)
    tr = Track(76, 8)
    prog = [(53, "maj7"), (52, "m7"), (50, "m7"), (48, "add9")] * 2
    for bar, (root, kind) in enumerate(prog):
        b = bar * 4
        for i, n in enumerate(chord_notes(root + 12, kind)):
            tr.add(b + i * 0.06, epiano(n, 3.6, 0.32), pan=-0.3 + 0.2 * i)
        tr.add(b, pad(root + 12, 3.9, 0.35), pan=0.2)
        tr.add(b, bass(root - 12, 1.8, 0.55))
        tr.add(b + 2.5, bass(root - 12 + 7, 1.2, 0.35))
        for k in range(8):
            tr.add(b + k * 0.5, shaker(0.05 if k % 2 else 0.08), pan=0.5)
    melody = [(16, 72, 1.5), (17.5, 74, 0.5), (18, 76, 2), (20, 74, 1), (21, 72, 1), (22, 71, 2),
              (24, 69, 1.5), (25.5, 71, 0.5), (26, 72, 2), (28, 67, 1), (29, 69, 1), (30, 72, 2)]
    for b, n, d in melody:
        tr.add(b, pluck(n, d, 0.22), pan=0.25)
    tr.render("music_menu", 0.7)


def make_game():
    # 104 BPM, 16 Takte, locker hüpfend: C – Am – F – G, dann Dm – G – Em – A7 ...
    tr = Track(104, 16)
    prog = [(48, "add9"), (45, "m7"), (41, "maj7"), (43, "sus"),
            (48, "add9"), (45, "m7"), (41, "maj7"), (43, "7"),
            (50, "m7"), (43, "7"), (52, "m7"), (45, "7"),
            (50, "m9"), (43, "sus"), (48, "maj7"), (43, "7")]
    for bar, (root, kind) in enumerate(prog):
        b = bar * 4
        notes = chord_notes(root + 12, kind)
        for off in (0.5, 1.5, 2.5, 3.5):   # Offbeat-Stabs
            for i, n in enumerate(notes):
                tr.add(b + off, epiano(n, 0.35, 0.17), pan=-0.25 + 0.15 * i)
        tr.add(b, bass(root, 0.9, 0.55))
        tr.add(b + 1.5, bass(root + 7, 0.4, 0.35))
        tr.add(b + 2, bass(root, 0.9, 0.5))
        tr.add(b + 3.5, bass(root + 12, 0.4, 0.3))
        tr.add(b, kick(0.45))
        tr.add(b + 2, kick(0.4))
        tr.add(b + 1, snap(0.16), pan=0.1)
        tr.add(b + 3, snap(0.16), pan=0.1)
        for k in range(8):
            tr.add(b + k * 0.5, shaker(0.06 if k % 2 else 0.035), pan=0.45)
    # Glockenspiel-Motiv in den Takten 9–16 (pentatonisch, "Krümel-Klimpern")
    motif = [0, 2, 4, 7, 9, 7, 4, 2]
    for bar in range(8, 16):
        for k in range(4):
            if (bar + k) % 3 == 0:
                continue
            n = 72 + motif[(bar * 4 + k) % len(motif)]
            tr.add(bar * 4 + k + 0.5 * (k % 2), bell(n, 0.12), pan=0.35)
    tr.render("music_game", 0.72)


def make_proposal():
    # 66 BPM, 8 Takte, kitschig-romantisch: D – Bm – G – A, Streicher-Pad + Spieluhr
    tr = Track(66, 8)
    prog = [(50, "maj"), (47, "m7"), (43, "maj7"), (45, "sus"),
            (50, "add9"), (47, "m7"), (43, "maj7"), (45, "7")]
    for bar, (root, kind) in enumerate(prog):
        b = bar * 4
        for i, n in enumerate(chord_notes(root + 12, kind)):
            tr.add(b, pad(n, 3.9, 0.45), pan=-0.4 + 0.25 * i)
        for k, n in enumerate(chord_notes(root + 24, kind)[:3] * 2):   # Arpeggio
            tr.add(b + k * 0.66, epiano(n, 0.6, 0.18), pan=0.3)
        tr.add(b, bass(root - 12, 3.6, 0.45))
    tune = [(0, 78, 2), (2, 81, 1), (3, 79, 1), (4, 78, 3), (8, 74, 2), (10, 76, 1), (11, 78, 1), (12, 76, 3),
            (16, 78, 2), (18, 83, 1), (19, 81, 1), (20, 79, 3), (24, 81, 1.5), (25.5, 79, 0.5), (26, 78, 1),
            (27, 76, 1), (28, 74, 3)]
    for b, n, d in tune:
        tr.add(b, bell(n, 0.18), pan=0.1)
    tr.render("music_proposal", 0.7)


def make_sparkle():
    t_total = 1.4
    x = np.zeros(int(t_total * SR) + SR)
    for k, n in enumerate([88, 91, 95, 100, 96, 103]):
        s = int(k * 0.07 * SR)
        b = bell(n, 0.6 - 0.05 * k)
        x[s:s + len(b)] += b
    x = x[: int(t_total * SR)]
    x *= np.clip((t_total - tt(t_total)) / 0.4, 0, 1)
    x = x / np.max(np.abs(x)) * 0.8
    write("sparkle", x)


def make_beep():
    t = tt(0.07)
    x = np.sign(np.sin(2 * np.pi * 1760 * t)) * 0.3 + np.sin(2 * np.pi * 1760 * t)
    x = lp(x, 5000) * np.clip(t / 0.003, 0, 1) * np.clip((0.07 - t) / 0.01, 0, 1)
    write("beep", x / np.max(np.abs(x)) * 0.7)


def make_plopp():
    # Weiches "Plopp" beim Ausleeren: Sinus mit schneller Tonhöhen-Abwärtskurve + etwas Rascheln
    t = tt(0.35)
    f = 420 * np.exp(-t * 18) + 90
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 14)
    rustle = lp(hp(rng.normal(0, 1, len(t)), 1500), 6000) * np.exp(-t * 9) * 0.25
    x = body + rustle
    write("plopp", x / np.max(np.abs(x)) * 0.6)


def make_meow():
    # Synthetisches, leises Miau: Sägezahn mit Tonhöhenbogen durch zwei Formantfilter
    d = 0.75
    t = tt(d)
    pitch = 520 + 260 * np.sin(np.pi * np.clip(t / d, 0, 1)) ** 1.5 - 120 * (t / d)
    phase = np.cumsum(pitch) / SR
    saw = 2 * (phase % 1.0) - 1
    from scipy.signal import butter as bt
    def bp(x, lo, hi):
        return sosfilt(bt(2, [lo, hi], "band", fs=SR, output="sos"), x)
    open_amt = np.sin(np.pi * np.clip(t / d, 0, 1))
    x = bp(saw, 600, 1400) * (0.4 + 0.6 * open_amt) + bp(saw, 2200, 3600) * open_amt * 0.5
    env = np.clip(t / 0.04, 0, 1) * np.clip((d - t) / 0.18, 0, 1)
    x = x * env
    write("meow", x / np.max(np.abs(x)) * 0.5)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    make_menu()
    make_game()
    make_proposal()
    make_sparkle()
    make_beep()
    make_plopp()
    make_meow()
    print("Musik erzeugt.")
