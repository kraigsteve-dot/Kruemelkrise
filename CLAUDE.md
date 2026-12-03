# CLAUDE.md – Technische Regeln für KRÜMELKRISE

Diese Datei legt fest, wie Claude in diesem Repository arbeitet. Sie gilt für jede Änderung.

## 1. Technische Basis (nicht ändern ohne Rücksprache)

- **Engine:** Godot 4 (Projekt-Feature-Tag `4.6`, kompatibel mit neueren 4.x-Versionen)
- **Sprache:** ausschließlich GDScript – kein C#, keine GDExtensions
- **Renderer:** `gl_compatibility` (Compatibility). Keine Features, die nur in Forward+ oder Mobile funktionieren (z. B. SDFGI, VoxelGI, volumetrischer Nebel, SSR, SSAO).
- **Zielplattform:** Windows-PC
- **Startszene:** `res://ui/main_menu.tscn` (Hauptmenü), Wohnzimmer: `res://scenes/main.tscn`, Antrag: `res://scenes/proposal.tscn`

## 2. Ordnerstruktur

| Ordner | Inhalt |
|---|---|
| `scenes/` | Alle Spielszenen (`.tscn`), nach Thema in Unterordnern (`player/`, `objects/`, später z. B. `levels/`) |
| `scripts/` | Alle Skripte (`.gd`), Unterordner spiegeln `scenes/` bzw. `ui/` |
| `assets/materials/` | Materialien (`.tres`) |
| `assets/textures/` | Bilder und Texturen |
| `assets/models/` | 3D-Modelle (bevorzugt `.glb`) |
| `assets/audio/` | Sounds und Musik (bevorzugt `.ogg`) |
| `ui/` | UI-Szenen (HUD, Menüs) |
| `data/` | Spieldaten (z. B. `upgrades.json`) |
| `localization/` | Übersetzungstabelle `texts.csv` (Spalten `keys`, `de`, `en`) |
| `scripts/autoload/` | Globale Singletons: `Settings` (Optionen), `Game` (Spielzustand), `Sfx` (Sounds + Musik), `Achievements` (Erfolge) |

Neue Dateien kommen immer in den passenden Ordner. Keine Dateien im Projekt-Root außer Projekt- und Doku-Dateien.

## 3. Benennung

- Dateien und Ordner: `snake_case` (z. B. `follow_camera.gd`, `crumb_red.tres`)
- Knoten in Szenen: `PascalCase` (z. B. `Player`, `CarpetMesh`)
- Variablen und Funktionen: `snake_case`; private mit Unterstrich (`_gravity`)
- Konstanten: `UPPER_SNAKE_CASE`
- Signale: Vergangenheitsform (`crumb_collected`)
- Keine Umlaute in Datei- und Ordnernamen (Umlaute in angezeigtem Text sind okay)

## 4. GDScript-Stil

- Statische Typisierung verwenden (`var speed: float = 5.0`, `func foo() -> void:`)
- Einrückung mit Tabs (Godot-Standard)
- Einstellbare Werte als `@export`, Knotenreferenzen über `@onready`
- Kurze deutsche Kommentare (`##`) am Anfang jedes Skripts: Wozu ist es da?
- Eingaben nur über Input-Actions aus `project.godot` (`move_forward`, `move_back`, `move_left`, `move_right`), keine fest kodierten Tasten
- Eine Szene = eine Verantwortung; Wiederverwendbares als eigene Szene instanziieren

## 4a. Texte, Sprachen und Zahlen

- Das Spiel erscheint auf **Deutsch und Englisch**. Kein sichtbarer Text steht fest im Code oder in Szenen:
  Alle Texte laufen über Übersetzungsschlüssel (`tr("KEY")`) und eine Übersetzungstabelle (Spalten `de`, `en`).
- Große Zahlen werden nur über eine zentrale Formatierungsfunktion angezeigt, mit Kürzeln je Sprache:
  DE: Tsd., Mio., Mrd., Bio. – EN: K, M, B, T. Achtung: deutsche „Billion“ = englische „trillion“.
- Geldbeträge intern als `float` (große Werte bis weit über 10¹²).

## 4b. Architektur

- **`Game` (Autoload, `scripts/autoload/game_state.gd`)** hält Geld, Beutel, Upgrade-Stufen und alle daraus berechneten Werte.
  Andere Skripte lesen Werte von `Game` und reagieren auf seine Signale – sie berechnen keine Upgrade-Effekte selbst.
- **Erfolge und Bonusfunde** sind ebenfalls datengetrieben (`data/achievements.json`, `data/finds.json`). Erfolge prüfen Zähler über `Game.get_stat()`.
- **Neue Upgrade-Effekte:** Effekt-Typ in `data/upgrades.json` eintragen, in `Game._recompute()` auswerten, `"implemented": true` setzen.
- **Krümel** existieren nur als Zahlen im `CrumbField` (Felder-System). Sichtbar ist eine repräsentative Menge per MultiMesh.
- **Spielstand:** `user://kruemelkrise_save.json`, Autosave alle 30 s und beim Beenden.
- **Kollisionsebenen:** 1 = Welt, 2 = Spieler.
- **Zonen:** eigene `CrumbField`-Knoten unter `Zones` in `main.tscn` (`zone`, `vertical_tolerance`, `extra_reach`). Sammeln läuft immer über `Game.collect_at()`, das alle Felder abfragt.
- **Audio-Busse:** `Music` und `SFX` (`default_bus_layout.tres`), Lautstärken aus `Settings`.
- **Vorschaubilder:** `xvfb-run godot --rendering-driver opengl3 res://tests/screenshots.tscn` rendert Menü, Zonen und Antrags-Szene nach `user://shots/`.
- **Werkzeug in der Hand prüfen:** `xvfb-run godot --rendering-driver opengl3 res://tests/tool_shots.tscn` rendert jedes Werkzeug aus der Ich-Perspektive nach `user://tools/` (Lage einstellen in `TOOL_OFFSETS`, `scripts/player/tool_holder.gd`).
- **Dev-Modus:** Knopf im Hauptmenü, im Spiel F1 (`scripts/ui/dev_panel.gd`). Speichert nie (`Game.dev_mode`), Texte dort bewusst nur Deutsch. Asset-Galerie: `scenes/dev/asset_gallery.tscn`.
- **Balancing-Simulation:** `godot --headless res://tests/balance_sim.tscn -- <Ring-Zone 3|4|5> [Seed] [full]` spielt mit dem echten Code im Zeitraffer durch.
- **Export (später):** `*.json` und `*.csv` müssen im Export enthalten sein (Export-Filter prüfen).

## 4c. Game Design

- Spielregeln und Grundsatzentscheidungen stehen in `GAME_DESIGN.md` und sind verbindlich.
- Upgrades sind **datengetrieben**: eine Datendatei, kein eigener Code pro Upgrade.

## 5. Assets

- **Keine kostenpflichtigen Assets.** Nur selbst erstellte Inhalte oder freie Lizenzen (bevorzugt CC0).
- Jede fremde Quelle wird in `assets/CREDITS.md` mit Link und Lizenz eingetragen.
- Bis es eigene Modelle gibt: Godot-Grundformen (Box, Kugel, Kapsel, Ebene) + Materialien.

## 6. Repository und Git

- Der Ordner `.godot/` und Exporte werden nie eingecheckt (siehe `.gitignore`).
- Zeilenenden LF (siehe `.gitattributes`).
- Arbeit immer auf einem eigenen Branch (`feature/...`, `fix/...`), Übernahme per Pull Request in `main`.
- Claude merged Pull Requests selbst, sobald der Check grün ist (Freigabe von Lars, 03.12.2026). Danach bekommt Lars den Link zum `main`-Build.
- Kleine, thematisch saubere Commits mit klarer Nachricht.

## 6a. Automatische Prüfung (GitHub Actions)

- `.github/workflows/godot.yml` läuft bei jedem Push: Import, Rauchtest `tests/smoke_test.tscn`, danach Export Windows + Web.
- Ein Push gilt erst als fertig, wenn der Check grün ist. Fehler aus dem Log beheben, bevor Lars testet.
- Neue Systeme bekommen einen Eintrag im Rauchtest.
- Godot-Version für CI steht in `GODOT_VERSION` im Workflow.

## 7. Arbeitsweise

- Nur das umsetzen, was im aktuellen Schritt verlangt ist. Keine Spielmechaniken vorwegnehmen.
- Szenen- und Ressourcendateien (`.tscn`, `.tres`) müssen gültig und von Godot ladbar sein; alle `res://`-Pfade müssen existieren.
- Nach jeder Änderung prüfen: Projektstruktur vollständig, Pfade korrekt, README aktuell.
- Erklärungen an Lars auf Deutsch, verständlich und ohne unnötigen Fachjargon.
