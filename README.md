# KRÜMELKRISE

Ein kleines 3D-Spiel, entwickelt mit **Godot 4** und **GDScript**.
Schauplatz ist ein riesiger Teppich, auf dem überall bunte Krümel liegen – und eine kleine Spielfigur, die mittendrin steht.

> **Status:** Technische Grundstruktur (Version 0.1.0). Es gibt eine begehbare Testszene, aber noch keine Spielmechaniken.

---

## Was ist bisher drin?

- Eine 3D-Hauptszene mit großem Teppich auf Holzboden
- Sonnenlicht mit Schatten und einfachem Himmel
- Eine Spielfigur (Kapsel mit Augen), steuerbar mit **WASD** oder **Pfeiltasten**
- Eine Kamera, die der Spielfigur von schräg oben folgt
- 14 bunte Krümel, die sich langsam drehen und leicht wippen
- Ein einfaches HUD mit Titel, Krümelanzahl und Steuerungshinweis

Alle Grafiken bestehen aus Godot-Grundformen und selbst definierten Materialien – **keine externen oder kostenpflichtigen Assets**.

## Technik

| Thema | Festlegung |
|---|---|
| Engine | Godot 4 (getestet für 4.6 und neuer) |
| Sprache | GDScript |
| Renderer | Compatibility (OpenGL 3.3) – läuft auch auf älteren PCs |
| Zielplattform | Windows-PC |
| Auflösung | 1280 × 720, skalierbar |

## Projekt öffnen (Windows)

1. **Godot herunterladen:** Auf <https://godotengine.org/download/windows/> die aktuelle **Godot 4 – Standard-Version** laden (nicht die .NET-Version, wir nutzen kein C#).
2. **Entpacken:** Die ZIP-Datei z. B. nach `C:\Godot\` entpacken. Godot muss nicht installiert werden – die `.exe` startet direkt.
3. **Projekt holen:** Das Repository klonen (z. B. mit GitHub Desktop) oder auf GitHub über **Code → Download ZIP** herunterladen und entpacken.
4. **Importieren:** Godot starten → **Importieren** → zur Datei `project.godot` im Projektordner navigieren → **Importieren & Bearbeiten**.
5. **Starten:** Im Editor oben rechts auf ▶ (**F5**) klicken. Die Hauptszene startet automatisch.

Beim ersten Öffnen legt Godot den Ordner `.godot/` an (Import-Cache). Der Ordner ist absichtlich nicht im Repository.
Falls Godot meldet, das Projekt stamme aus einer anderen Version, einfach bestätigen.

## Steuerung

| Taste | Aktion |
|---|---|
| W / ↑ | vorwärts |
| S / ↓ | rückwärts |
| A / ← | links |
| D / → | rechts |

## Ordnerstruktur

```
Kruemelkrise/
├── project.godot          Projektdatei (hiermit wird das Projekt geöffnet)
├── icon.svg               Projekt-Icon
├── README.md              Diese Datei
├── CLAUDE.md              Technische Regeln für die Zusammenarbeit
├── scenes/                Alle Spielszenen (.tscn)
│   ├── main.tscn          Hauptszene (Teppich, Licht, Kamera, Spieler, Krümel)
│   ├── player/            Spielfigur
│   └── objects/           Spielobjekte (z. B. Krümel)
├── scripts/               Alle GDScript-Dateien (.gd)
│   ├── player/
│   ├── camera/
│   ├── objects/
│   └── ui/
├── assets/                Materialien und Grafiken
│   ├── materials/         Materialien (.tres)
│   ├── textures/          Texturen / Bilder
│   ├── models/            3D-Modelle
│   └── audio/             Sounds und Musik
└── ui/                    Benutzeroberfläche (HUD, Menüs)
    └── hud.tscn
```

## Lizenz der Inhalte

Alle Inhalte in diesem Repository wurden für dieses Projekt erstellt. Neue Assets dürfen nur hinzugefügt werden, wenn sie kostenlos und frei nutzbar sind (z. B. CC0); die Quelle wird in `assets/CREDITS.md` vermerkt.
