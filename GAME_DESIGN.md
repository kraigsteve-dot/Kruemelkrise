# KRÜMELKRISE – Game Design (V1)

## Konzept

Ein Incremental-Spiel in einem einzigen, riesigen Wohnzimmer.
Irgendwo unter 5 Millionen Krümeln liegt der Verlobungsring – morgen ist der Antrag.
Man beginnt mit bloßen Händen und arbeitet sich über absurde Upgrades bis zum
„Schwarzen Loch in einer Thermoskanne“ hoch.

- **V1:** ein großer Raum, ein Ziel (Ring), ein Ende
- **V2 (später):** Kampagne mit mehreren Leveln/Orten und Gegenspielern (Kind, Hund)
- Englischer Titel: **CRUMB CRISIS**

## Upgrade-Liste

Die vollständige Liste (62 Upgrades, Kosten, Wirkung, Gags, englische Namen)
liegt im Sheet „KRÜMELKRISE – Upgrades V1“ und wird später als Datendatei ins Projekt übernommen.

Pfade: Werkzeug, Saugkraft, Beutel, Helfer, Krümelwert (Krümel-Karriere), Suche, Zone, Bonus, Boost.

## Spielregeln

- **Ring:** liegt zufällig in Zone 3, 4 oder 5 – nie in den ersten Minuten findbar.
- **Nach dem Fund:** Antrags-Szene + Statistik-Bildschirm, danach optional weiterspielen.
- **Start (0–5 min):** mühsam per Hand sammeln, Hosentasche mit 20 Krümeln Platz.
  Erstes Upgrade nach 30–60 s, Handsauger nach ca. 5 min.
- **Beutel:** Geld gibt es erst beim Ausleeren am Mülleimer.
- **Teuerster Sauger** ist von Anfang an ausgegraut mit Preis sichtbar.
- **Zonen öffnen sich durch Sauberkeit UND Geld:** ab 0,4 / 1 / 1,8 / 2,5 / 3,1 Mio. gesaugten Krümeln.
  Krümel in Zone n sind 2ⁿ-mal so viel wert.
- **Tastenbelegung:** E = Ausleeren/Interagieren, T = Turbo, Q = Espresso, Tab = Shop.
- **Spieltempo-Regel:** Geld darf absurd eskalieren, der Krümel-Durchsatz (Krümel pro Sekunde) bleibt begrenzt.
  Sonst ist der Raum in Minuten leer (Ergebnis der Balancing-Simulation vom 01.12.2026).
- **Balancing-Stand:** Simulation ergibt Handsauger nach ca. 4,5 min, Nass-Trocken-Sauger nach ca. 1 h,
  Ring nach ca. 2,9 h (Zone 3), 3,4 h (Zone 4), 4,3 h (Zone 5).
- **Zielspielzeit:** 3–5 Stunden bis zum Ring.

## Erfolge und Bonusfunde

- **40 Erfolge** in `data/achievements.json` (Krümel-Meilensteine, Werkzeuge, Funde, Boosts, Spielzeit, Ring).
  Freischalten über Zähler in `Game.get_stat()`, Meldung oben im HUD, gespeichert im Spielstand.
- **20 Bonusfunde** in `data/finds.json`: Münzen, Pfand, Müll (Socke, Lego, Plektrum, Fernbedienung …) und Raritäten.
  - Chance: 1 Fund pro ca. 4.000 von Hand/Sauger gesammelten Krümeln (Helfer finden nichts).
  - Wert = Krümel-Gegenwert × aktueller Krümelwert, wächst also mit dem Spiel mit.
  - Münzen/Pfand zahlen immer (+25 % je Stufe Pfand-Profi), Müll nur mit Flohmarktstand.
- **Goldkrümel (Glückssocke):** 1 % pro Stufe, bringen das 25-Fache.

## Antrags-Szene (Phase 4)

Ablauf, wenn der Ring gefunden wird (Texte `PROPOSAL_*` in `texts.csv`):

1. Spiel stoppt, Kamera zoomt langsam auf eine glitzernde Stelle im Teppich: *„Da! Zwischen den Krümeln glitzert etwas …“*
2. Großer Schriftzug **„DER RING!“**, Musik-Stinger.
3. Kurze Textfolge auf schwarzem Hintergrund, je 2–3 Sekunden, per Klick weiter:
   - *Du pustest die letzten Krümel weg. Er ist unversehrt.*
   - *Draußen klingelt es. Sie ist zu früh.* (Türklingel-Sound)
   - *Du gehst auf ein Knie. Mitten auf dem saubersten Teppich der Stadt.*
   - *„Willst du …“*
   - *„… ist das da ein Schwarzes Loch in einer Thermoskanne?“* (nur wenn gekauft, sonst überspringen)
   - *Sie sagt Ja.*
   - **Krise bewältigt.**
4. **Statistik-Bildschirm:** Spielzeit, gesammelte Krümel, verdiente Münzen, Ausleerungen, Bonusfunde, gekaufte Upgrades, Erfolge x/40.
5. Button **„Weiterspielen“**: zurück ins Wohnzimmer, alle restlichen Krümel und Upgrades bleiben (für das Schwarze Loch).

## Grundsatzentscheidungen (01.12.2026)

| # | Thema | Entscheidung |
|---|---|---|
| 1 | Perspektive | **Ich-Perspektive** (First Person) |
| 2 | Krümel-Technik | **Felder-System:** Der Teppich ist in Felder aufgeteilt, jedes Feld speichert seine Krümelanzahl als Zahl. Sichtbar ist nur eine repräsentative Menge (MultiMesh). |
| 3 | Offline-Fortschritt | **Nein.** Es wird nur verdient, solange das Spiel läuft. |
| 4 | Prestige / Neustart-System | **Nein** in V1 – das Spiel hat ein Ende. |
| 5 | Erfolge (Achievements) | **Ja** |
| 6 | Tutorial | **Kein Text-Tutorial.** Am Anfang leuchtet ein Krümel mit Hinweis „Klick“; der mühsame Start ist das Tutorial. |

## Fahrplan

- **Phase 0 – Planung:** Konzept ✅, Upgrades ✅, Entscheidungen ✅, Balancing-Simulation ✅
- **Phase 1 – Fundament:** Übersetzung DE/EN, Zahlenanzeige, Speicherstand, Upgrade-Daten, Felder-System, Ich-Perspektive ✅ (Version 0.2.0, ungetestet)
- **Phase 2 – Kern:** Hände → Hosentasche → Mülleimer → Geld, erste Werkzeuge ✅ gebaut (Version 0.2.0) – Meilenstein offen: Machen die ersten 5 Minuten Spaß?
- **Phase 3 – Alle Upgrades:** Shop ✅, Helfer ✅, Boosts ✅ – offen: Bello, Schnellverschluss, Bonusfunde, sichtbare Helfer
- **Phase 4 – Ringsuche & Ende:** Zonen, Suchwerkzeuge, Ring, Antrags-Szene, Statistik
- **Phase 5 – Feinschliff:** Sounds ✅, Effekte, Erfolge ✅ (System + 40 Erfolge), Bonusfunde ✅
- **Phase 6 – Testen & Balancing**
- **Danach:** englische Version, ggf. Steam-Seite, V2
