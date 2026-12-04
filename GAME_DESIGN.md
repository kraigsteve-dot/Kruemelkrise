# KRÜMELKRISE – Game Design (V1)

## Konzept

Ein Incremental-Spiel in einem einzigen, riesigen Wohnzimmer.
Irgendwo unter 5 Millionen Krümeln liegt der Verlobungsring – morgen ist der Antrag.
Man beginnt mit bloßen Händen und arbeitet sich über absurde Upgrades bis zum
„Schwarzen Loch in einer Thermoskanne“ hoch.

- **V1:** ein großer Raum, ein Ziel (Ring), ein Ende
- **V2 (später):** weitere Locations, frei wählbar – keine Kampagne (siehe unten)
- Englischer Titel (Arbeitstitel): **CRUMBLE CRISIS** – „Crumble“ allein ist auf Steam vergeben, „Crumb Crisis“ als Game-Jam-Spiel (Stand 02.12.2026)

## Upgrade-Liste

Die vollständige Liste (62 Upgrades, Kosten, Wirkung, Gags, englische Namen)
liegt im Sheet „KRÜMELKRISE – Upgrades V1“ und wird später als Datendatei ins Projekt übernommen.

Pfade: Werkzeug, Saugkraft, Beutel, Helfer, Krümelwert (Krümel-Karriere), Suche, Zone, Bonus, Boost.

## Spielregeln

- **Ring:** liegt zufällig in Zone 3, 4 oder 5 – nie in den ersten Minuten findbar.
- **Nichts ist vorher sichtbar:** Ring und Fundstücke sieht man nicht beim Herumlaufen. Suchwerkzeuge (F1–F7)
  geben nur Hinweise (Blitzen an der Zielstelle, Piepen, Pfeil, Leuchtkreis), sichtbar wird der Ring erst, wenn er freigesaugt ist.
- **Ring freilegen:** entweder gezielt ca. 1.500 Krümel genau an seiner Stelle saugen (ca. 1 Minute, belohnt die Suche)
  oder warten, bis Helfer sein Feld fast leer geräumt haben (Sicherheitsnetz, damit niemand festhängt).
- **Erster Fund garantiert** nach 120 Krümeln (10-Cent-Münze) – zeigt ohne Text, dass es Funde gibt.
- **Fundstücke bringen immer Geld** und erscheinen groß in der Bildmitte mit Modell, Name und Spruch.
- **Nach dem Fund:** Antrags-Szene + Statistik-Bildschirm, danach optional weiterspielen.
- **Start (0–5 min):** mühsam per Hand sammeln, Hosentasche mit 20 Krümeln Platz.
  Erstes Upgrade nach 30–60 s, Handsauger nach ca. 5 min.
- **Beutel:** Geld gibt es erst beim Ausleeren am Mülleimer.
- **Teuerster Sauger** ist von Anfang an ausgegraut mit Preis sichtbar.
- **Zonen öffnen sich durch Sauberkeit UND Geld:** ab 0,06 / 0,45 / 1,5 / 2,2 / 2,8 Mio. gesaugten Krümeln.
  Zonen: unter dem Sofa (600 Tsd.), zwischen den Kissen (300 Tsd.), hinter der Heizung (400 Tsd.),
  oben auf dem Regal (300 Tsd.), unter dem Teppichrand (400 Tsd.). Zusammen mit dem Teppich 5 Mio. Krümel.
  Krümel in Zone n sind 2ⁿ-mal so viel wert.
- **Shop:** feste Reihenfolge wie in `upgrades.json`, nichts springt; fertige Upgrades bleiben als „Fertig ✓“ stehen, Stufen-Upgrades zeigen „Jetzt → nächste Stufe“.
- **Saugkreis:** weißer Kreis auf dem Boden zeigt Stelle und Größe des Saugkopfs (rot = gesperrte Zone, orange = Beutel voll).
- **Saugspuren:** Wo der Saugkreis war, bleibt nur jeder 10. Krümel sichtbar (reine Optik, die Krümelzahl ändert sich nicht; wird nicht gespeichert).
- **Kaufvorschau:** Unten im Shop steht für die Karte unter der Maus, was sich ändert (z. B. „Saugrate 49,9/s → 69,8/s“).
- **HUD:** Geld mit Einnahmen pro Minute, Shop-Hinweis „[Tab] Shop: n kaufbar“, voller Beutel blinkt orange und ein Pfeil zeigt zum nächsten Mülleimer. Erfolge erscheinen klein unten rechts. Steuerungszeile nur in den ersten 5 Minuten (danach im Pausenmenü). Gesperrte Zonen nennen Zone und Schwelle.
- **Pausenmenü:** Weiter, Optionen, Funde, Erfolge, Statistik, Hauptmenü.
- **Sauger-Sounds:** jedes Gerät klingt anders (Handsauger sirrt, Omas Sauger röchelt, Zyklon wirbelt, Laubsauger knattert, Triebwerk dröhnt, Schwarzes Loch brummt). Erzeugt mit `tools/assetgen/vacuum_sounds.py`.
- **Saugrausch:** ohne Pause (max. 2,5 s Lücke) saugen gibt alle 10 s +10 % Krümelwert, höchstens 3 Stufen.
- **Handy-Nachrichten:** der Partner schreibt bei Meilensteinen (14 Nachrichten, jede einmal). Verrät nie etwas über den Ring.
- **Fund-Vitrine:** drei Wandbretter rechts neben dem Fernseher, gefundene Stücke stehen dort als Modell.
- **Tutorial:** drei Hinweise (sammeln, ausleeren, Shop), nur beim ersten Spiel.
- **Feedback (F2):** Notiz mit Spielzeit, Geld, Werkzeug und Position landet in `user://feedback.txt`.
- **Grafikstil:** schlichter Low-Poly-Look aus Grundformen, kräftige Farben, keine Texturen auf Objekten.
- **Tastenbelegung:** E = Ausleeren/Interagieren, T = Turbo, Q = Espresso, Tab = Shop.
- **Spieltempo-Regel:** Geld darf absurd eskalieren, der Krümel-Durchsatz (Krümel pro Sekunde) bleibt begrenzt.
  Sonst ist der Raum in Minuten leer (Ergebnis der Balancing-Simulation vom 01.12.2026).
- **Balancing-Stand (Simulation 03.12.2026, nach Feedback „Mitte zu zäh, Rutsche zu stark“):**
  Bot klickt 4×/s, sammelt 75 % der Zeit, kauft immer das günstigste Upgrade, läuft 26 m zum Mülleimer und zurück.
  Jeder Sauger ab Omas Bodenstaubsauger saugt ×1,4 schneller als der vorige (vorher ×1,25), Turbo-Lunge +4 % je Stufe (max. 20), XXL-Düse +3 % Radius und Saugrate je Stufe.
  Müllrutsche und automatisches Leeren behalten 30 % – am Mülleimer gibt es alles.
  Laufen +10 % je Stufe (Hausschuhe, Tempo-Upgrade). Wurfarm: Mülleimer-Reichweite +50 % je Stufe.
  Leihhund Bello frisst 50 Krümel/s neben dir: kein Geld, zählt aber für die Zonen-Schwellen.
  Handsauger ca. 5 min, Nass-Trocken-Sauger ca. 26 min, Wagenheber ca. 23 min, Kissen ca. 51 min,
  Ring nach ca. 1:15 h (Zone 3), 1:25 h (Zone 4), 1:35 h (Zone 5),
  Schwarzes Loch ca. 1:50 h, Raum komplett leer ca. 1:55 h.
- **Raum:** 28 × 22 m, Teppich 18 × 14 m, Mülleimer in der Ecke gut 4 m vom Teppich entfernt
  (vom Mülleimer aus erreicht man den Teppich nicht – erst nach "Mülleimer rückt näher").
- **Werkzeuge:** Hände 1, Handfeger 2, Kehrschaufel 3 Krümel pro Klick (max. ca. 5,5 Klicks/s);
  Akku-Handsauger 30 Krümel/s – Saugen ist immer klar besser als Klicken.
- **Wichtig:** Krümel sind endlich (5 Mio.), also ist auch das Geld endlich. Späte Preise müssen zur
  erreichbaren Geldmenge passen – nach Änderungen an Preisen/Werten immer die Simulation laufen lassen.
- **Zielspielzeit:** 3–5 Stunden bis zum Ring.

## Erfolge und Bonusfunde

- **40 Erfolge** in `data/achievements.json` (Krümel-Meilensteine, Werkzeuge, Funde, Boosts, Spielzeit, Ring).
  Freischalten über Zähler in `Game.get_stat()`, Meldung oben im HUD, gespeichert im Spielstand.
- **20 Bonusfunde** in `data/finds.json`: Münzen, Pfand, Müll (Socke, Lego, Plektrum, Fernbedienung …) und Raritäten.
  - Chance: 1 Fund pro ca. 4.000 von Hand/Sauger gesammelten Krümeln (Helfer finden nichts).
  - Wert = Krümel-Gegenwert × aktueller Krümelwert, wächst also mit dem Spiel mit.
  - Alle Funde zahlen (+25 % je Stufe Pfand-Profi), Schatzsucher-Hut verdoppelt die Fundchance.
- **Goldkrümel (Glückssocke):** 1 % pro Stufe, bringen das 25-Fache.

## Antrags-Szene (Phase 4)

Ablauf, wenn der Ring gefunden wird (Texte `PROPOSAL_*` in `texts.csv`):

1. Spiel stoppt, Kamera zoomt langsam auf eine glitzernde Stelle im Teppich: *„Da! Zwischen den Krümeln glitzert etwas …“*
2. Großer Schriftzug **„DER RING!“**, Musik-Stinger.
3. Kurze Textfolge auf schwarzem Hintergrund, je 2–3 Sekunden, per Klick weiter:
   - *Du pustest die letzten Krümel weg. Er ist unversehrt.*
   - *Es klingelt. Dein Schatz ist zu früh.* (Türklingel-Sound, Figur kommt herein)
   - *Du gehst auf ein Knie. Mitten auf dem saubersten Teppich der Stadt.*
   - *„Willst du …“*
   - *„… ist das da ein Schwarzes Loch in einer Thermoskanne?“* (nur wenn gekauft, sonst überspringen)
   - *Die Antwort: Ja!*
   - **Krise bewältigt.**
   - **Die Figur, die den Antrag bekommt,** ist jedes Mal zufällig: Mann oder Frau, helle bis dunkle Haut,
     helle bis dunkle Haare, verschiedene Frisuren und Outfits. Texte bleiben geschlechtsneutral („dein Schatz“).
4. **Statistik-Bildschirm:** Spielzeit, gesammelte Krümel, verdiente Münzen, Ausleerungen, Bonusfunde, gekaufte Upgrades, Erfolge x/40.
5. Button **„Weiterspielen“**: zurück ins Wohnzimmer, alle restlichen Krümel und Upgrades bleiben (für das Schwarze Loch).

## V2: Weitere Locations

Das Wohnzimmer bleibt die Basis. Weitere Locations sind frei wählbar und **zu 99 % gleich**:
gleiche Upgrades, gleicher Ablauf, ähnliche Spieldauer. Jede Location ändert nur:

- **Optik und Zonen-Geografie** (das eigentliche Besondere jedes Ortes)
- **Krümelsorte**, **Zielobjekt** und **Fundliste**
- höchstens **ein kleines Extra**, nur wo es sich wirklich anbietet

Entschieden (01.12.2026): **keine Kampagne, keine Spezialisierungen.** Wiederspielwert über Locations,
Zufallsposition des Ziels, Funde/Erfolge sammeln und Bestzeiten.

| Location | Statt Krümel | Ziel | Zonen (Beispiele) | Funde (Beispiele) | Extra |
|---|---|---|---|---|---|
| 🍿 **Kinosaal** | Popcorn, Nachos, Gummibärchen | Autoschlüssel | unter den Sitzen, zwischen den Polstern, hintere Reihen/Loge, vor/hinter der Leinwand, Projektorraum | 3D-Brille, Kinoticket, Handy, Strohhalm | keins |
| ⭐ **Roter Teppich** (Premiere) | Glitzer, Konfetti, Häppchen | Diamant-Ohrring eines Stars | Absperrungen, Fotowand, Treppe, Pressebereich | Autogrammkarte, Presseausweis, falsche Wimper, Champagnerkorken | Paparazzi-Blitzlicht |
| 🏨 **Grand Hotel** (Lobby) | Croissant-Krümel, Zuckertütchen | Schlüsselkarte der Präsidentensuite | unter dem Empfang, Sessel, Gepäckecke, Aufzug | Hotelseife, Trinkgeld, Minibar-Fläschchen, „Bitte nicht stören“-Schild | Kofferwagen verteilt neue Krümel |
| 🧸 **Kinderzimmer** | Kekskrümel, Glitzer, Knete | Milchzahn (Zahnfee kommt heute Nacht) | unter dem Bett, Spielzeugkiste, Bällebad, Kuscheltier-Berg | Murmel, Sammelkarte, Dinofigur, Pflaster | Lego verstopft den Sauger |
| ✈️ **Flugzeugkabine** | Erdnüsse, Brezeln, Salzstangen | Bordkarte für den Anschlussflug | unter den Sitzen, Gepäckfächer, Bordküche, Cockpit-Tür | Kopfhörer, Spucktüte (unbenutzt), Flugmeilen-Karte | Turbulenzen verschieben Krümel |
| 🧞 **Fliegender Teppich** (Märchen aus 1001 Nacht) | Datteln, Pistazienschalen, Sesam, Goldstaub | Wunderlampe | Fransen, Eck-Quasten, Muster in der Mitte | Basar-Münzen, Flöte, Gewürzsäckchen, Wunschzettel | keins – Ausblick über die Märchenstadt; Abschluss-Ort |

**Wichtig beim fliegenden Teppich:** nur das frei nutzbare Märchen, **nichts aus der Disney-Version**
(keine Figuren, Namen, Designs oder Farben, die daran erinnern).

Reserve: Schloss-Ballsaal nach dem Ball (Ziel: gläserner Schuh), Disco (Ziel: Garderobenmarke).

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
- **Phase 3 – Alle Upgrades:** Shop ✅, Helfer ✅, Boosts ✅ – offen: Bello, Schnellverschluss; sichtbar bisher nur Robbies
- **Phase 4 – Ringsuche & Ende:** Zonen, Suchwerkzeuge, Ring, Antrags-Szene, Statistik
- **Phase 5 – Feinschliff:** Sounds ✅, Effekte, Erfolge ✅ (System + 40 Erfolge), Bonusfunde ✅
- **Phase 6 – Testen & Balancing**
- **Danach:** englische Version, ggf. Steam-Seite, V2
