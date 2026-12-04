# KRÜMELKRISE

Ein kleines 3D-Spiel, entwickelt mit **Godot 4** und **GDScript**.
Schauplatz ist ein riesiger Teppich, auf dem überall bunte Krümel liegen – und eine kleine Spielfigur, die mittendrin steht.

> **Status:** Version 0.3.0 – komplett durchspielbar: Hauptmenü, Wohnzimmer mit 5 Zonen, Ring, Antrags-Szene, Statistik.

---

## Was ist bisher drin?

- **Saug-Gefühl:** Krümel fliegen sichtbar zur Düse, der Sauger klingt angestrengter, je voller der Beutel ist; beim Ausleeren klappt der Deckel auf, es macht „Plopp“ und Münzen sprudeln heraus
- **Große Sauger fühlen sich groß an:** ab dem Laubsauger Luftwirbel, ab dem Triebwerk wackelt das Bild und Pflanzen/Vorhänge flattern, das Schwarze Loch zieht Krümel aus 5 m Umkreis an
- **Goldener Keks:** alle 3–6 Minuten rollt einer über den Teppich – 15 s Zeit zum Einsaugen, Belohnung: 30 s doppeltes Geld oder eine Geldspritze
- **Robbie steckt fest:** ab und zu bleibt ein Saugroboter am Sofa hängen und piept – mit E befreien gibt einen kleinen Bonus
- **Optionen:** Musik, Effekte, Mausempfindlichkeit, Maus invertieren, Sichtfeld, Krümel-Details, Vollbild, Sprache, Tastenbelegung; **Statistik** im Pausenmenü
- **Leben im Raum:** eine Katze kommt alle paar Minuten durch die Tür, setzt sich hin, putzt sich und miaut leise; die Schwiegermutter steht beim Besuch (Upgrade) wirklich in der Tür
- **Shop mit Kategorien:** links Kategorien mit Zähler („Jetzt kaufbar (8)“), rechts Karten mit Stufe, Wirkung und grünem Kaufen-Knopf; gesperrte Werkzeuge bis zum Schwarzen Loch als Vorschau
- **Zielanzeige oben rechts:** nächstes Werkzeug mit Fortschrittsbalken, nächste Zone mit Schwelle, wie sauber der Raum ist
- **Riesiges Wohnzimmer (28 × 22 m, Teppich 18 × 14 m),** Mülleimer weit weg in der Ecke
- **Gemütliches Wohnzimmer:** Decke mit Hängelampe, Fenster mit Vorhängen, Fernseher auf Lowboard, Beistelltisch mit Lampe, Pflanzen, Bilder, Wanduhr, Bücher im Regal
- **Erfolge & Funde** im Hauptmenü: Fundvitrine (Modell ansehen, Anzahl) und Liste aller 40 Erfolge
- **Hauptmenü** mit Weiterspielen, Neues Spiel, Optionen (Musik, Effekte, Maus, Vollbild, Sprache) und **Pausenmenü (Esc)**
- **5 Zonen** mit zusammen 2 Mio. Extra-Krümeln: unter dem Sofa (Wagenheber hebt es an), zwischen den Kissen, hinter der Heizung, oben auf dem Regal, unter dem Teppichrand. Öffnen sich erst ab einer Menge gesaugter Krümel; Krümel in Zone n zählen 2ⁿ-fach
- **Der Ring** liegt zufällig in Zone 3, 4 oder 5. Freigesaugt glitzert er mit Lichtstrahl, **E** hebt ihn auf
- **Antrags-Szene** in Ich-Perspektive: Dein Schatz kommt herein – jedes Mal eine andere Low-Poly-Figur (Mann/Frau, 6 Hauttöne, 6 Haarfarben, 7 Frisuren, Outfits), danach Statistik und Weiterspielen
- **Krümel-Details** in den Optionen (24 / 60 / 120 sichtbare Krümel pro Feld); es verschwinden immer die Krümel genau dort, wo man sammelt
- **Musik:** drei eigene Loops (Menü, Wohnzimmer, Antrag)
- **Wohnzimmer in Ich-Perspektive** mit riesigem Teppich, Sofa, Heizung, Bücherregal und Mülleimer
- **Krümel-Felder-System:** 3 Mio. Krümel auf dem Teppich, aufgeteilt in Felder (sichtbar ist eine repräsentative Menge)
- **Kern-Spielablauf:** per Hand sammeln → Hosentasche voll → zum Mülleimer → Geld
- **Shop (Tab)** mit allen 63 Upgrades aus `data/upgrades.json`, sortiert nach Preis
  - Umgesetzt: Werkzeuge (Hände bis Schwarzes Loch), Saugkraft, Beutel-Pfad, Helfer, Krümel-Karriere, Turbo, Espresso, Putz-Playlist, Schwiegermutter, Krümfluencer, Bröselbank
  - Suchwerkzeuge – nur Hinweise, nie der Ring selbst: Taschenlampe (Lichtkegel, Zielstelle blitzt in Ringnähe), Opas Lupe, Metalldetektor (piept, Anzeige rechts), Ringfilter, Hellseherin, Spürhund-Pfeil, Röntgenbrille (Leuchtkreis um die Ringgegend)
  - Noch „Kommt bald“: Leihhund Bello, Schnellverschluss
- **Deutsch und Englisch** (umschaltbar im Shop), Zahlen mit Mio./Mrd./Bio. bzw. M/B/T
- **Automatisches Speichern** alle 30 Sekunden und beim Beenden
- **40 Erfolge und 20 Bonusfunde** (Socke, Fernbedienung, Pfandflaschen, Ohrring …). Jeder Fund bringt Geld und erscheint als große Karte in der Bildmitte (drehendes Modell, Name, Spruch, Betrag)
- **Low-Poly-Modelle:** Werkzeug in der Hand (vom Handfeger bis zum Schwarzen Loch, wippt beim Laufen, vibriert beim Saugen), Fundsachen poppen beim Fund auf, gekaufte Saugroboter fahren sichtbar über den Teppich
- **Eigene Sounds und Texturen:** Klicken, Fegen, Staubsauger (klingt mit jedem Sauger anders), Münzen, Kauf-Jingle, Türklingel; Teppich, Holzdielen, Tapete, Sofastoff – alles per Code erzeugt (`tools/assetgen/`)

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
5. **Starten:** Im Editor oben rechts auf ▶ (**F5**) klicken. Das Hauptmenü startet automatisch.

Beim ersten Öffnen legt Godot den Ordner `.godot/` an (Import-Cache). Der Ordner ist absichtlich nicht im Repository.
Falls Godot meldet, das Projekt stamme aus einer anderen Version, einfach bestätigen.

## Fertige Builds herunterladen

Bei jedem Push baut GitHub automatisch eine Windows- und eine Web-Version:
GitHub → Reiter **Actions** → letzten grünen Lauf öffnen → unten unter **Artifacts** „Kruemelkrise-Windows“ herunterladen.

## Steuerung

| Taste | Aktion |
|---|---|
| W A S D / Pfeiltasten | laufen |
| Maus | umsehen |
| Linksklick | Krümel sammeln (mit Sauger: gedrückt halten) |
| E | Beutel am Mülleimer ausleeren |
| Tab | Shop öffnen/schließen |
| T | Turbo (ab Upgrade „Turbo-Knopf“) |
| Q | Espresso (ab Upgrade „Doppelter Espresso“) |
| Esc | Pausenmenü (Weiter, Optionen, Hauptmenü) |
| F8 | **Nur zum Testen:** Geld ×10 (nur im Editor/Debug-Build) |


## Dev-Modus (zum Testen)

Im Hauptmenü unten links **„Dev-Modus (Testen)“** startet ein frisches Wohnzimmer mit unendlich Geld. Der echte Spielstand wird dabei nie angefasst. Im Spiel öffnet **F1** das Dev-Panel:

- Unendlich Geld an/aus, alle Upgrades kaufen, alle Zonen öffnen, Upgrades zurücksetzen
- Werkzeug direkt durchschalten (◀ ▶), schnell laufen (×3)
- Ereignisse sofort auslösen: Goldener Keks, Robbie unters Sofa, Katze, Schwiegermutter, nächster Fund
- Ring aufdecken, zum Ring teleportieren, Antrags-Szene starten
- Trailer: freie Kamera (F3, WASD + Leertaste/Strg, Turbo-Taste schnell) und Anzeigen ausblenden (F4)
- Asset-Galerie: alle Modelle auf dem Drehteller, alle Sounds und Musikstücke

**Feedback für Tester:** F2 im Spiel öffnet ein Notizfeld. Die Notizen landen mit Spielzeit, Geld, Werkzeug und Position in `feedback.txt`; „Feedback-Ordner öffnen“ im Pausenmenü zeigt die Datei.

## Testen (Checkliste)

1. Start: Kommt das Hauptmenü mit Musik? „Neues Spiel“ → Wohnzimmer mit pulsierendem „Klick!“?
2. Klick auf den Teppich: Zählt die Hosentasche hoch (max. 20)?
3. Zum Mülleimer (hinten rechts) laufen, **E** drücken: Gibt es Münzen?
4. **Tab:** Öffnet sich der Shop? Kannst du den Handfeger kaufen?
5. Mit **F8** Geld holen und Handsauger kaufen: Saugt er bei gedrückter Maustaste?
6. Sprache im Shop umschalten: Wechseln alle Texte?
7. Spiel beenden und neu starten: Ist der Spielstand noch da?
8. Sounds: Hörst du Klicken, Fegen, Staubsauger und Münzen? Ist etwas zu laut oder nervig?
9. Modelle: Siehst du das Werkzeug unten rechts? Poppt bei einem Fund das Fundstück auf? Fahren gekaufte Robbies herum?
10. Erfolge und Funde: Erscheint oben eine Meldung (z. B. „Erfolg: Der erste Krümel“)?
11. Fühlen sich die ersten 5 Minuten gut an? Was nervt, was macht Spaß?
12. **Esc:** Pausenmenü, Optionen (Lautstärke, Maus) wirken sofort?
13. Zonen schnell testen: **F8** mehrmals, im Shop Wagenheber & Co. kaufen (Sauberkeits-Schwelle beachten). Hebt sich das Sofa, fliegen die Kissen, klappt der Teppichrand hoch? Zeigt das HUD „Gesperrt – du brauchst …“ beim Zielen auf gesperrte Stellen?
14. Antrags-Szene ansehen: im Ordner `tests/` gibt es dafür nichts zum Klicken – am schnellsten, indem du die Zonen saugst, bis der Ring glitzert. Passt die Szene, gefällt die Figur?

Spielstand zurücksetzen: im Shop unten „Spielstand zurücksetzen“ (zweimal klicken).

## Ordnerstruktur

```
Kruemelkrise/
├── project.godot          Projektdatei (hiermit wird das Projekt geöffnet)
├── icon.svg               Projekt-Icon
├── README.md              Diese Datei
├── CLAUDE.md              Technische Regeln für die Zusammenarbeit
├── GAME_DESIGN.md         Konzept, Spielregeln, Entscheidungen, Fahrplan
├── data/upgrades.json     Alle Upgrades (Kosten, Effekte) – datengetrieben
├── localization/texts.csv Alle Texte auf Deutsch und Englisch
├── scenes/                Alle Spielszenen (.tscn)
│   ├── main.tscn          Wohnzimmer (Krümelfelder, Zonen, Mülleimer, Spieler)
│   ├── proposal.tscn      Antrags-Szene
│   ├── player/            Spielfigur (Ich-Perspektive)
│   ├── items/             Low-Poly-Modelle (Fundsachen, Werkzeuge, Robbie)
│   └── world/             Spielobjekte (z. B. Mülleimer)
├── scripts/               Alle GDScript-Dateien (.gd)
│   ├── autoload/          Globaler Spielzustand „Game“ (Geld, Upgrades, Speichern)
│   ├── core/              Hilfsklassen (Zahlenformat)
│   ├── player/
│   ├── world/             Krümelfeld, Mülleimer
│   └── ui/                HUD, Shop
├── assets/                Materialien und Grafiken
│   ├── materials/         Materialien (.tres)
│   ├── textures/          Texturen / Bilder
│   ├── models/            3D-Modelle
│   └── audio/             Sounds und Musik
└── ui/                    Benutzeroberfläche
    ├── hud.tscn
    └── shop.tscn
```

## Lizenz der Inhalte

Alle Inhalte in diesem Repository wurden für dieses Projekt erstellt. Neue Assets dürfen nur hinzugefügt werden, wenn sie kostenlos und frei nutzbar sind (z. B. CC0); die Quelle wird in `assets/CREDITS.md` vermerkt.

## itch.io (automatischer Upload)

Jeder Merge nach `main` kann automatisch auf itch.io landen. Einmalig einrichten:

1. Auf https://itch.io kostenlos registrieren und unter **Dashboard → Create new project** ein Projekt anlegen
   (Titel *Crumble Crisis*, Art: *Downloadable* bzw. für die Browser-Version *HTML*, Sichtbarkeit zuerst **Draft/Restricted**).
   Der Link sieht dann so aus: `https://DEINNAME.itch.io/crumble-crisis` → das Ziel heißt `DEINNAME/crumble-crisis`.
2. Unter **Settings → API keys** einen Schlüssel erzeugen.
3. Im GitHub-Repo unter **Settings → Secrets and variables → Actions**:
   - **Secrets → New repository secret:** Name `BUTLER_API_KEY`, Wert = der Schlüssel
   - **Variables → New repository variable:** Name `ITCH_GAME`, Wert = `DEINNAME/crumble-crisis`
4. Fertig. Ab dem nächsten Merge lädt der Job „Auf itch.io hochladen“ die Windows- und Web-Version hoch
   (Kanäle `windows` und `html5`). Ohne Schlüssel wird der Schritt einfach übersprungen.
