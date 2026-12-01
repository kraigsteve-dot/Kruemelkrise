"""Low-Poly-Modelle der Bonusfunde (Wohnzimmer). Maßstab: Meter, etwa Originalgröße."""
from modelkit import Model, box, cyl, sphere, capsule, torus, prism

GOLD = (0.95, 0.75, 0.25)
COPPER = (0.80, 0.50, 0.25)
SILVER = (0.80, 0.82, 0.85)
BRASS = (0.85, 0.68, 0.30)
PAPER = (0.96, 0.94, 0.88)
BLACK = (0.10, 0.10, 0.12)
DARK = (0.22, 0.22, 0.25)
RED = (0.90, 0.20, 0.20)
WHITE = (0.97, 0.97, 0.95)

M = dict(metal=0.7, rough=0.35)


def finds():
    return [
        Model("coin_small", [
            cyl(0.0099, 0.0099, 0.0019, COPPER, seg=16, **M),
            cyl(0.0075, 0.0075, 0.0021, (0.88, 0.62, 0.32), seg=16, **M),
        ], note="10-Cent-Münze"),
        Model("coin_big", [
            cyl(0.0129, 0.0129, 0.0022, SILVER, seg=18, **M),
            cyl(0.0093, 0.0093, 0.0024, GOLD, seg=18, **M),
        ], note="2-Euro-Münze"),
        Model("schilling", [
            cyl(0.0135, 0.0135, 0.0018, SILVER, seg=18, **M),
            torus(0.0118, 0.0137, (0.7, 0.72, 0.75), rings=18, ring_seg=4, pos=(0, 0.0009, 0), **M),
            box((0.010, 0.0006, 0.003), (0.65, 0.67, 0.7), pos=(0, 0.0012, 0), **M),
        ], note="Alter Schilling"),
        Model("bottle", [
            cyl(0.035, 0.035, 0.16, (0.20, 0.55, 0.30), seg=12, pos=(0, 0.08, 0), rough=0.2),
            cyl(0.014, 0.035, 0.05, (0.20, 0.55, 0.30), seg=12, pos=(0, 0.185, 0), rough=0.2),
            cyl(0.013, 0.013, 0.05, (0.20, 0.55, 0.30), seg=12, pos=(0, 0.235, 0), rough=0.2),
            cyl(0.015, 0.015, 0.012, GOLD, seg=12, pos=(0, 0.265, 0), **M),
            cyl(0.0355, 0.0355, 0.06, PAPER, seg=12, pos=(0, 0.09, 0)),
        ], note="Pfandflasche"),
        Model("can", [
            cyl(0.033, 0.033, 0.11, (0.85, 0.15, 0.20), seg=14, pos=(0, 0.06, 0), metal=0.5, rough=0.3),
            cyl(0.029, 0.033, 0.01, SILVER, seg=14, pos=(0, 0.12, 0), **M),
            cyl(0.033, 0.029, 0.01, SILVER, seg=14, pos=(0, 0.0, 0), **M),
            cyl(0.0335, 0.0335, 0.03, WHITE, seg=14, pos=(0, 0.07, 0), metal=0.5, rough=0.3),
            box((0.012, 0.002, 0.02), SILVER, pos=(0, 0.126, 0.005), **M),
        ], note="Pfanddose"),
        Model("sock", [
            cyl(0.04, 0.042, 0.20, (0.95, 0.85, 0.30), seg=10, pos=(0, 0.15, 0)),
            cyl(0.0415, 0.0415, 0.03, RED, seg=10, pos=(0, 0.22, 0)),
            cyl(0.0425, 0.0425, 0.03, RED, seg=10, pos=(0, 0.14, 0)),
            capsule(0.042, 0.20, (0.95, 0.85, 0.30), seg=10, pos=(0, 0.045, 0.07), rot=(90, 0, 0)),
            sphere(0.044, RED, pos=(0, 0.045, 0.155)),
        ], note="Einzelne Socke"),
        Model("lego", [box((0.032, 0.019, 0.032), RED, rough=0.35)] + [
            cyl(0.0048, 0.0048, 0.004, RED, seg=10, pos=(x, 0.0115, z), rough=0.35)
            for x in (-0.008, 0.008) for z in (-0.008, 0.008)
        ], note="Lego-Stein"),
        Model("hair_tie", [
            torus(0.014, 0.022, (0.95, 0.40, 0.65), rings=16, ring_seg=8),
            box((0.006, 0.006, 0.008), GOLD, pos=(0.018, 0, 0), **M),
        ], note="Haargummi"),
        Model("popcorn", [
            sphere(0.011, WHITE, pos=(0, 0.01, 0)),
            sphere(0.009, (1.0, 0.95, 0.75), pos=(0.010, 0.012, 0.004)),
            sphere(0.008, WHITE, pos=(-0.008, 0.014, 0.006)),
            sphere(0.008, (1.0, 0.92, 0.6), pos=(0.002, 0.02, -0.007)),
            sphere(0.006, (0.95, 0.8, 0.45), pos=(-0.004, 0.005, -0.006)),
        ], note="Popcorn"),
        Model("button", [
            cyl(0.012, 0.012, 0.003, (0.30, 0.45, 0.85), seg=14),
            torus(0.010, 0.0125, (0.25, 0.38, 0.75), rings=14, ring_seg=4, pos=(0, 0.0012, 0)),
        ] + [cyl(0.0015, 0.0015, 0.0035, BLACK, seg=6, pos=(x, 0.0002, z)) for x in (-0.003, 0.003) for z in (-0.003, 0.003)],
            note="Knopf"),
        Model("battery", [
            cyl(0.0072, 0.0072, 0.044, BLACK, seg=12, rot=(0, 0, 90), metal=0.3),
            cyl(0.0073, 0.0073, 0.012, COPPER, seg=12, pos=(0.016, 0, 0), rot=(0, 0, 90), **M),
            cyl(0.0028, 0.0028, 0.003, SILVER, seg=8, pos=(0.0235, 0, 0), rot=(0, 0, 90), **M),
        ], note="AA-Batterie"),
        Model("guitar_pick", [
            prism((0.03, 0.033, 0.0012), (1.0, 0.55, 0.15), rot=(-90, 0, 0), rough=0.3),
            sphere(0.0105, (1.0, 0.55, 0.15), pos=(0, 0, -0.004), scale=(1.4, 0.06, 1.0), rough=0.3),
        ], note="Gitarren-Plektrum"),
        Model("toy_car", [
            box((0.032, 0.012, 0.075), RED, pos=(0, 0.012, 0), rough=0.4),
            box((0.028, 0.012, 0.035), (0.75, 0.85, 0.95), pos=(0, 0.024, -0.005), rough=0.2),
            box((0.0285, 0.003, 0.036), RED, pos=(0, 0.0315, -0.005), rough=0.4),
        ] + [cyl(0.008, 0.008, 0.006, BLACK, seg=10, pos=(x, 0.008, z), rot=(0, 0, 90)) for x in (-0.017, 0.017) for z in (-0.024, 0.024)],
            note="Spielzeugauto"),
        Model("key", [
            torus(0.006, 0.012, BRASS, rings=14, ring_seg=6, **M),
            box((0.004, 0.0025, 0.035), BRASS, pos=(0, 0, 0.028), **M),
            box((0.005, 0.0025, 0.004), BRASS, pos=(0.004, 0, 0.038), **M),
            box((0.004, 0.0025, 0.004), BRASS, pos=(0.0035, 0, 0.030), **M),
        ], note="Rätselhafter Schlüssel"),
        Model("concert_ticket", [
            box((0.14, 0.0015, 0.06), PAPER),
            box((0.14, 0.0004, 0.014), (0.55, 0.25, 0.75), pos=(0, 0.00095, -0.02)),
            box((0.002, 0.0004, 0.06), (0.6, 0.6, 0.6), pos=(0.035, 0.00095, 0)),
            box((0.05, 0.0004, 0.004), DARK, pos=(-0.02, 0.00095, 0.005)),
            box((0.035, 0.0004, 0.004), DARK, pos=(-0.028, 0.00095, 0.015)),
        ], note="Altes Konzertticket"),
        Model("pizza_crust", [
            capsule(0.012, 0.09, (0.85, 0.60, 0.30), seg=8, rot=(0, 0, 90), scale=(1, 1, 0.75)),
            capsule(0.011, 0.05, (0.85, 0.60, 0.30), seg=8, pos=(0.045, 0, 0.015), rot=(0, -40, 90), scale=(1, 1, 0.75)),
            box((0.07, 0.004, 0.02), (0.92, 0.75, 0.40), pos=(0.0, -0.004, -0.014)),
            box((0.01, 0.0045, 0.01), RED, pos=(0.005, -0.002, -0.016)),
        ], note="Pizzarand"),
        Model("remote", [
            box((0.05, 0.02, 0.18), BLACK, rough=0.5),
            cyl(0.007, 0.007, 0.004, RED, seg=10, pos=(0.012, 0.011, -0.065)),
        ] + [box((0.009, 0.004, 0.009), (0.55, 0.55, 0.6), pos=(x, 0.011, z)) for x in (-0.012, 0, 0.012) for z in (-0.03, -0.015, 0.0, 0.015)]
          + [box((0.03, 0.004, 0.012), (0.3, 0.6, 0.95), pos=(0, 0.011, 0.045))],
            note="Fernbedienung"),
        Model("ex_number", [
            box((0.075, 0.0015, 0.075), (1.0, 0.92, 0.35)),
            box((0.05, 0.0004, 0.004), DARK, pos=(0, 0.00095, -0.018)),
            box((0.04, 0.0004, 0.004), DARK, pos=(-0.005, 0.00095, -0.006)),
            prism((0.012, 0.012, 0.002), RED, pos=(0.018, 0.001, 0.018), rot=(90, 0, 180)),
        ], note="Zettel mit Nummer der Ex"),
        Model("voucher", [
            box((0.15, 0.0015, 0.07), (0.30, 0.75, 0.55)),
            box((0.15, 0.0004, 0.018), GOLD, pos=(0, 0.00095, 0.021), **M),
            box((0.04, 0.0004, 0.025), WHITE, pos=(-0.04, 0.00095, -0.012)),
            box((0.06, 0.0004, 0.004), DARK, pos=(0.03, 0.00095, -0.016)),
            box((0.045, 0.0004, 0.004), DARK, pos=(0.022, 0.00095, -0.006)),
        ], note="Gutschein"),
        Model("earring", [
            torus(0.006, 0.0075, GOLD, rings=16, ring_seg=6, rot=(90, 0, 0), pos=(0, 0.012, 0), **M),
            cyl(0.0008, 0.0008, 0.006, GOLD, seg=6, pos=(0, 0.002, 0), **M),
            sphere(0.0045, (0.35, 0.85, 1.0), seg=8, rings=4, pos=(0, -0.004, 0), metal=0.2, rough=0.05,
                   emission=(0.35, 0.85, 1.0, 0.4)),
        ], note="Ohrring"),
    ]
