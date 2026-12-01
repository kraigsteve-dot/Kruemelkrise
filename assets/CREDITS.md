# Asset-Quellen

Alle Assets in diesem Projekt sind **selbst erstellt** – keine fremden oder kostenpflichtigen Inhalte.

| Ordner | Inhalt | Herkunft | Lizenz |
|---|---|---|---|
| `assets/audio/` | Soundeffekte (Klick, Fegen, Staubsauger, Münzen, Kauf, Türklingel …) | Per Code synthetisiert mit `tools/assetgen/sounds.py` | Eigenes Werk |
| `assets/textures/` | Teppich, Holzboden, Tapete, Sofastoff (inkl. Normal Maps) | Per Code generiert mit `tools/assetgen/textures.py` | Eigenes Werk |
| `assets/materials/` | Materialien | In Godot definiert | Eigenes Werk |
| `scenes/items/` | Low-Poly-Modelle: 20 Fundsachen, 11 Werkzeuge/Sauger, Saugroboter Robbie | Aus Godot-Grundformen generiert mit `tools/assetgen/models_build.py` | Eigenes Werk |

Neu erzeugen (Python 3 mit numpy und Pillow, für Sounds zusätzlich ffmpeg):

```
python tools/assetgen/sounds.py
python tools/assetgen/textures.py
python tools/assetgen/models_build.py   # Modelle + Vorschaubilder (zusätzlich matplotlib)
```

Fremde Assets (nur kostenlos, bevorzugt CC0) werden hier mit Quelle und Lizenz ergänzt.
