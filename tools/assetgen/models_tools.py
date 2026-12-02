"""Low-Poly-Modelle der Werkzeuge (Ansicht in der Hand) und von Saugroboter Robbie.

Konvention: Ursprung = Griff/Hand, vorne = -Z, oben = +Y.
Gruppen mit spin_axis drehen sich im Spiel beim Saugen (z. B. Bürsten, Turbinen).
"""
import math
from modelkit import Model, box, cyl, sphere, capsule, torus, prism

WOOD = (0.62, 0.42, 0.24)
BRISTLE = (0.20, 0.16, 0.12)
GREY = (0.55, 0.57, 0.60)
DARK = (0.18, 0.18, 0.20)
BLACK = (0.08, 0.08, 0.09)
STEEL = (0.75, 0.77, 0.80)
METAL = dict(metal=0.7, rough=0.3)


def wand(length, radius, color, pitch, start=(0, 0, 0), **kw):
    """Rohr, das vom Startpunkt aus mit Neigung `pitch` (Grad, negativ = nach unten) nach vorne läuft.
    Gibt das Teil und den Endpunkt zurück."""
    a = math.radians(pitch)
    dy, dz = math.sin(a) * length, -math.cos(a) * length
    mid = (start[0], start[1] + dy / 2, start[2] + dz / 2)
    end = (start[0], start[1] + dy, start[2] + dz)
    # Zylinder liegt entlang Y; um X kippen, damit er entlang der Wand-Richtung zeigt.
    return cyl(radius, radius, length, color, seg=10, pos=mid, rot=(pitch - 90, 0, 0), **kw), end


def tools():
    models = []

    # W1 Handfeger
    models.append(Model("W1", [
        box((0.03, 0.022, 0.20), WOOD, pos=(0, 0, -0.08)),
        box((0.24, 0.04, 0.06), WOOD, pos=(0, -0.005, -0.21)),
        box((0.23, 0.05, 0.055), BRISTLE, pos=(0, -0.05, -0.21)),
        cyl(0.012, 0.012, 0.035, (0.9, 0.3, 0.2), seg=8, pos=(0, 0, 0.03), rot=(90, 0, 0)),
    ], note="W1 Handfeger"))

    # W2 Kehrschaufel (mit Feger)
    pan = (0.2, 0.75, 0.35)
    models.append(Model("W2", [
        box((0.03, 0.022, 0.13), pan, pos=(0, 0.01, -0.04)),
        box((0.26, 0.008, 0.20), pan, pos=(0, -0.03, -0.22)),
        box((0.26, 0.07, 0.008), pan, pos=(0, 0.0, -0.12)),
        box((0.008, 0.06, 0.20), pan, pos=(-0.13, -0.005, -0.22)),
        box((0.008, 0.06, 0.20), pan, pos=(0.13, -0.005, -0.22)),
        box((0.20, 0.03, 0.04), WOOD, pos=(-0.05, 0.03, -0.27), rot=(0, 25, 0)),
        box((0.19, 0.035, 0.035), BRISTLE, pos=(-0.05, 0.0, -0.27), rot=(0, 25, 0)),
    ], note="W2 Kehrschaufel"))

    # W3 Akku-Handsauger
    green = (0.35, 0.80, 0.35)
    models.append(Model("W3", [
        cyl(0.045, 0.045, 0.20, GREY, pos=(0, 0.04, -0.10), rot=(90, 0, 0)),
        cyl(0.046, 0.046, 0.07, (0.55, 0.85, 0.95), pos=(0, 0.04, -0.17), rot=(90, 0, 0), rough=0.1),
        cyl(0.018, 0.04, 0.14, DARK, pos=(0, 0.035, -0.27), rot=(90, 0, 0)),
        box((0.035, 0.11, 0.04), DARK, pos=(0, -0.02, 0.0)),
        box((0.05, 0.05, 0.09), green, pos=(0, 0.04, 0.03)),
        box((0.012, 0.025, 0.015), (0.9, 0.3, 0.2), pos=(0, 0.005, -0.03)),
    ], note="W3 Akku-Handsauger"))

    # W4 Omas Bodenstaubsauger (Griff + langes Rohr + Bodendüse)
    retro = (0.90, 0.55, 0.25)
    w4, end = wand(0.95, 0.018, STEEL, -58, start=(0, -0.02, -0.06), **METAL)
    models.append(Model("W4", [
        box((0.035, 0.12, 0.04), retro, pos=(0, 0.0, 0.0), rot=(20, 0, 0)),
        cyl(0.024, 0.024, 0.08, retro, pos=(0, -0.01, -0.04), rot=(32, 0, 0)),
        w4,
        box((0.30, 0.045, 0.09), retro, pos=(end[0], end[1] - 0.02, end[2] - 0.02)),
        box((0.31, 0.015, 0.02), BLACK, pos=(end[0], end[1] - 0.045, end[2] - 0.06)),
    ], note="W4 Omas Bodenstaubsauger"))

    # W4b Nass-Trocken-Sauger (dicker Schlauch + breite Düse)
    yellow = (0.98, 0.80, 0.15)
    parts = [box((0.04, 0.10, 0.05), yellow, pos=(0, 0, 0), rot=(15, 0, 0))]
    pos = (0, -0.02, -0.05)
    for i, pitch in enumerate([-30, -45, -55, -62, -66]):
        seg, pos = wand(0.18, 0.03, BLACK if i % 2 == 0 else DARK, pitch, start=pos)
        parts.append(seg)
    parts += [box((0.34, 0.05, 0.10), yellow, pos=(pos[0], pos[1] - 0.02, pos[2] - 0.03)),
              box((0.35, 0.012, 0.02), BLACK, pos=(pos[0], pos[1] - 0.05, pos[2] - 0.07))]
    models.append(Model("W4b", parts, note="W4b Nass-Trocken-Sauger"))

    # W5 Wirbelsturm 3000 (moderner Stabsauger mit Zyklon)
    purple = (0.55, 0.30, 0.85)
    w5, end = wand(0.95, 0.016, STEEL, -60, start=(0, -0.05, -0.12), **METAL)
    models.append(Model("W5", [
        box((0.03, 0.10, 0.035), DARK, pos=(0, 0.0, 0.0), rot=(20, 0, 0)),
        cyl(0.045, 0.045, 0.14, (0.75, 0.70, 0.95), pos=(0, -0.01, -0.08), rot=(0, 0, 0), rough=0.1),
        torus(0.044, 0.05, purple, pos=(0, 0.04, -0.08)),
        torus(0.044, 0.05, purple, pos=(0, -0.06, -0.08)),
        cyl(0.03, 0.03, 0.06, purple, pos=(0, 0.09, -0.08)),
        w5,
        box((0.26, 0.04, 0.08), DARK, pos=(end[0], end[1] - 0.02, end[2] - 0.02)),
        box((0.20, 0.008, 0.01), (0.4, 1.0, 0.6), pos=(end[0], end[1] - 0.01, end[2] - 0.065),
            emission=(0.4, 1.0, 0.6, 1.5)),
    ], note="W5 Wirbelsturm 3000"))

    # W6 Baustellen-Bernd (Industriesauger, gelb-schwarz)
    hz = (0.98, 0.78, 0.10)
    w6, end = wand(1.0, 0.03, DARK, -55, start=(0, -0.03, -0.06))
    parts = [box((0.05, 0.12, 0.06), hz, pos=(0, 0, 0), rot=(20, 0, 0)), w6,
             box((0.42, 0.06, 0.12), hz, pos=(end[0], end[1] - 0.02, end[2] - 0.03))]
    for i in range(6):
        parts.append(box((0.07, 0.062, 0.03), BLACK, pos=(-0.175 + i * 0.07, end[1] - 0.02, end[2] + 0.025), rot=(0, 0, 30)))
    models.append(Model("W6", parts, note="W6 Baustellen-Bernd"))

    # W7 Laubsauger (orangener Motorblock + dickes Rohr)
    orange = (0.98, 0.45, 0.10)
    w7, end = wand(0.75, 0.05, orange, -40, start=(0, -0.02, -0.12))
    models.append(Model("W7", [
        box((0.12, 0.16, 0.22), orange, pos=(0.05, 0.03, 0.0)),
        cyl(0.07, 0.07, 0.05, DARK, pos=(0.11, 0.03, 0.0), rot=(0, 0, 90)),
        box((0.03, 0.10, 0.04), BLACK, pos=(-0.02, 0.10, 0.0)),
        w7,
        torus(0.045, 0.06, BLACK, pos=end, rot=(-130, 0, 0)),
    ], note="W7 Laubsauger"))

    # W8 Straßenkehrmaschine (Lenkrad + Haube + rotierende Tellerbürsten)
    o8 = (0.98, 0.55, 0.12)
    models.append(Model("W8", [
        torus(0.13, 0.16, BLACK, rot=(60, 0, 0), pos=(0, 0, 0)),
        box((0.02, 0.02, 0.15), BLACK, pos=(0, -0.05, -0.06), rot=(-30, 0, 0)),
        box((1.1, 0.35, 0.6), o8, pos=(0, -0.45, -0.75)),
        box((1.0, 0.05, 0.4), (0.7, 0.85, 0.95), pos=(0, -0.24, -0.62), rot=(-15, 0, 0), rough=0.1),
        cyl(0.06, 0.06, 0.04, (1.0, 0.95, 0.6), pos=(-0.42, -0.42, -1.06), rot=(90, 0, 0), emission=(1.0, 0.95, 0.6, 2.0)),
        cyl(0.06, 0.06, 0.04, (1.0, 0.95, 0.6), pos=(0.42, -0.42, -1.06), rot=(90, 0, 0), emission=(1.0, 0.95, 0.6, 2.0)),
        cyl(0.28, 0.28, 0.06, (0.25, 0.25, 0.28), group="BrushLeft"),
        box((0.5, 0.065, 0.06), BRISTLE, group="BrushLeft"),
        box((0.06, 0.065, 0.5), BRISTLE, group="BrushLeft"),
        cyl(0.28, 0.28, 0.06, (0.25, 0.25, 0.28), group="BrushRight"),
        box((0.5, 0.065, 0.06), BRISTLE, group="BrushRight"),
        box((0.06, 0.065, 0.5), BRISTLE, group="BrushRight"),
    ], groups={"BrushLeft": ((-0.45, -0.68, -1.05), (0, 0, 0), (0, 1, 0)),
               "BrushRight": ((0.45, -0.68, -1.05), (0, 0, 0), (0, -1, 0))},
        note="W8 Straßenkehrmaschine"))

    # W9 Flugzeugtriebwerk, rückwärts montiert
    nacelle = (0.85, 0.87, 0.90)
    parts = [
        box((0.04, 0.12, 0.05), DARK, pos=(0, 0, 0)),
        box((0.05, 0.20, 0.05), DARK, pos=(0, 0.05, -0.08)),
        cyl(0.34, 0.30, 0.70, nacelle, seg=16, pos=(0, 0.35, -0.50), rot=(90, 0, 0), **METAL),
        torus(0.30, 0.36, STEEL, rings=24, ring_seg=6, pos=(0, 0.35, -0.86), rot=(90, 0, 0), **METAL),
        cyl(0.29, 0.29, 0.02, BLACK, seg=16, pos=(0, 0.35, -0.70), rot=(90, 0, 0)),
        cyl(0.0, 0.09, 0.16, STEEL, seg=12, pos=(0, 0, 0), rot=(-90, 0, 0), group="Fan", **METAL),
    ]
    for i in range(10):
        a = 360.0 * i / 10
        r = math.radians(a)
        parts.append(box((0.04, 0.24, 0.012), (0.55, 0.57, 0.62),
                         pos=(math.sin(r) * 0.15, math.cos(r) * 0.15, 0.02), rot=(0, 25, -a), group="Fan", **METAL))
    models.append(Model("W9", parts, groups={"Fan": ((0, 0.35, -0.80), (0, 0, 0), (0, 0, 1))},
                        note="W9 Flugzeugtriebwerk"))

    # W10 Schwarzes Loch in einer Thermoskanne
    thermos = (0.20, 0.42, 0.38)
    models.append(Model("W10", [
        cyl(0.045, 0.045, 0.28, thermos, seg=14, pos=(0, 0.0, 0), rot=(70, 0, 0), metal=0.4, rough=0.3),
        cyl(0.047, 0.047, 0.05, STEEL, seg=14, pos=(0, -0.045, 0.125), rot=(70, 0, 0), **METAL),
        cyl(0.04, 0.047, 0.03, STEEL, seg=14, pos=(0, 0.05, -0.14), rot=(70, 0, 0), **METAL),
        sphere(0.06, (0.0, 0.0, 0.0), seg=14, rings=8, pos=(0, 0.06, -0.24), rough=1.0, group=None),
        torus(0.07, 0.11, (1.0, 0.55, 0.15), rings=24, ring_seg=6, group="Disk", emission=(1.0, 0.55, 0.15, 3.0)),
        torus(0.11, 0.13, (0.60, 0.25, 0.95), rings=24, ring_seg=4, group="Disk", emission=(0.6, 0.25, 0.95, 2.0)),
    ], groups={"Disk": ((0, 0.06, -0.24), (25, 0, 0), (0, 1, 0))}, note="W10 Schwarzes Loch"))

    return models


def robbie():
    body = (0.25, 0.26, 0.30)
    return Model("robbie", [
        cyl(0.17, 0.17, 0.07, body, seg=20, pos=(0, 0.045, 0)),
        torus(0.165, 0.18, BLACK, rings=24, ring_seg=6, pos=(0, 0.03, 0)),
        cyl(0.12, 0.12, 0.012, (0.35, 0.36, 0.40), seg=20, pos=(0, 0.085, 0)),
        cyl(0.035, 0.035, 0.025, BLACK, seg=12, pos=(0, 0.1, 0.05)),
        sphere(0.012, (0.3, 1.0, 0.5), seg=8, rings=4, pos=(0, 0.095, -0.08), emission=(0.3, 1.0, 0.5, 2.0)),
        cyl(0.04, 0.04, 0.01, BRISTLE, seg=8, pos=(-0.11, 0.005, -0.10), group="SideBrush"),
    ], groups={"SideBrush": ((0, 0, 0), (0, 0, 0), (0, 1, 0))}, note="Saugroboter Robbie")
