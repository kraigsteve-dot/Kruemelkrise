# Asset-Quellen

Fast alle Assets sind **selbst erstellt**. Dazu kommen kostenlose CC0-Pakete von Kenney (siehe unten). Keine kostenpflichtigen und keine KI-generierten Inhalte.

| Ordner | Inhalt | Herkunft | Lizenz |
|---|---|---|---|
| `assets/audio/` | Soundeffekte (Fegen, Staubsauger, Münzen, Türklingel, Plopp, Miau …) und Musik | Per Code synthetisiert mit `tools/assetgen/sounds.py` und `music.py` | Eigenes Werk |
| `assets/textures/` | Teppich, Holzboden, Tapete, Sofastoff (inkl. Normal Maps) | Per Code generiert mit `tools/assetgen/textures.py` | Eigenes Werk |
| `assets/materials/` | Materialien | In Godot definiert | Eigenes Werk |
| `scenes/items/` | Low-Poly-Modelle: 20 Fundsachen, 11 Werkzeuge/Sauger, Saugroboter Robbie | Aus Godot-Grundformen generiert mit `tools/assetgen/models_build.py` | Eigenes Werk |

Neu erzeugen (Python 3 mit numpy und Pillow, für Sounds zusätzlich ffmpeg):

```
python tools/assetgen/sounds.py
python tools/assetgen/textures.py
python tools/assetgen/models_build.py   # Modelle + Vorschaubilder (zusätzlich matplotlib)
```

## Fremde Assets

| Ordner | Inhalt | Quelle | Lizenz |
|---|---|---|---|
| `assets/models/kenney/` | Möbel: Sofa, Regal, Fernseher, Sessel, Lampen, Pflanzen, Schreibtisch, Kartons, Teddy … (Furniture Kit 2.0) | Kenney, https://kenney.nl/assets/furniture-kit | CC0 1.0 (Lizenztext liegt im Ordner) |
| `assets/models/kenney_food/` | Fundstücke Pfandflasche und Pfanddose (Food Kit) | Kenney, https://kenney.nl/assets/food-kit | CC0 1.0 |
| `assets/models/kenney_car/` | Fundstück Spielzeugauto (Toy Car Kit) | Kenney, https://kenney.nl/assets/toy-car-kit | CC0 1.0 |
| `assets/models/kenney_brick/` | Fundstück Lego-Stein (Brick Kit) | Kenney, https://kenney.nl/assets/brick-kit | CC0 1.0 |
| `assets/audio/kenney/` | UI-Sounds: Klick, Kaufen, Erfolg, Shop auf/zu (Interface Sounds) | Kenney, https://kenney.nl/assets/interface-sounds | CC0 1.0 (Lizenztext liegt im Ordner) |

Kenney-Credits sind nicht vorgeschrieben, stehen aber im Abspann bzw. auf der Store-Seite: „Möbel, einige Fundstücke und UI-Sounds: Kenney (www.kenney.nl)“.
