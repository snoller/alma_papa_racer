# Alma & Papa Spiele

Spiele, die Alma und Papa zusammen mit Godot 4 bauen.

- **totenreich/**: Die Reise ins ägyptische Totenreich. Koop für zwei, Split Screen.
  Level 0: ein Tag im Dorf am Nil (gute und böse Taten).
  Level 1: das Haus der Schönheit (Mumifizierung). Als Ba-Seelen bringt ihr die Dinge in der richtigen Reihenfolge zu den Tischen.
  Level 2: die Duat (Unterwelt): Torwächter, Krokodilsee und die Riesenschlange Apophis.
  Zum Schluss das Totengericht (Herz gegen Feder).
  Die Texte werden vorgelesen (Sprachausgabe; im Spielmenü abschaltbar).
  Zum Ausprobieren direkt in ein Level: `godot --path totenreich -- --level mumie` (oder `duat`).
- **glibber/**: Glibber-Galopp. Jump-and-Run-Wettrennen fürs Handy, 1–10 Spieler, jeder am eigenen Gerät.
- **maeuse/**: Mäuse-Alarm. Familien machen ihr Haus um die Wette mäusefrei, 1–10 Spieler, jeder am eigenen Gerät.
- **tisch/**: Kein Handy bei Tisch! Partyspiel für 1–10 Leute, jeder am eigenen Gerät.
- **flitzer/**: Sternenflitzer. Seitwärts-Shooter wie früher am Automaten, 1–4 Leute zusammen.
- **tier/**: Familien-Tier. Ein Tamagotchi für die ganze Familie, das auf dem Server weiterlebt.
- **atelier/**: Atelier Zwirn. Mode entwerfen in der Dachkammer: Schnitt, Stoff, Verzierungen, Laufsteg und Titelbild.
- **racer/**: Alma & Papa Racer. 3D-Autorennen mit vier Pokalen und zwölf Welten, alleine, zu zweit an einem Computer oder online mit 1–10 Leuten.

## Starten

Godot 4 öffnen, **Importieren**, die Datei `project.godot` im gewünschten Ordner auswählen, dann **F5**.

## Spielarten

- **Alleine spielen:** eine Figur im Vollbild; alle Tasten und jeder Controller steuern sie.
  In der Duat rastet jede Hebel-Platte ein paar Sekunden ein, damit man das Tor allein öffnen kann.
  Auf der Namenskarte lässt sich **Sethi** einschalten, der freche Lehrling des Seth: ein Computer-Gegner,
  der im Dorf gegen dich um Punkte spielt (Einstellungen oben in `totenreich/sethi_ki.gd`).
  Sein Herz wird im Gericht mitgewogen; Zeitbonus bekommt er keinen.
- **Zu zweit an einem Rechner:** Split Screen.
- **Online spielen:** zu zweit über den Server, mit Raum-Code.

## Punkte und Bestenliste

Am Ende zählt Thot die Punkte. Die „Halle der Ewigen“ auf dem Startbildschirm zeigt die gemeinsame
Bestenliste vom Server (`web/bestenliste_server.py`, einrichten mit `sudo bash web/setup-bestenliste.sh`).
Ist der Server nicht erreichbar, zeigt sie die besten 10 dieses Geräts. Einstellbar oben in `totenreich/gericht_ablauf.gd`:

| | Punkte |
|---|---|
| Gute Tat | +100 |
| Böse Tat (auch Schubsen) | −50 |
| Falsche Antwort (Kanopen, Torwächter) | −25 |
| Von Krokodil oder Apophis erwischt | −20 |
| Ins Binsengefilde gekommen | +500 |
| Zeitbonus (nur im Binsengefilde) | (15 Minuten − Spielzeit) × 2 |

## Steuerung (Totenreich)

| | Laufen | Sprechen / Weiter | Entscheiden | Schubsen |
|---|---|---|---|---|
| Alma | W A S D | E | A / D / S | Q |
| Papa | Pfeiltasten | Enter | ← / → / ↓ | Shift rechts |

**Xbox-Controller:** Controller 1 = Alma, Controller 2 = Papa (einstellbar in `totenreich/spiel.gd`).

| Controller | |
|---|---|
| Linker Stick / Steuerkreuz | Laufen |
| A | Sprechen / Weiter / Start |
| Steuerkreuz links / rechts / runter | Entscheiden |
| X | Schubsen |
| Start | Los geht's |
| View (zwei Kästchen) | Musik an/aus |

Achtung: Thot sieht auch das Schubsen!

**iPhone / iPad (Touch):** Daumen links aufsetzen = laufen, A = sprechen/weiter, X = schubsen,
oben rechts Pause und Chat. Bei Begegnungen erscheinen die Antworten zum Antippen.

**Für alle:** Esc (oder Menü-Knopf am Controller) öffnet das Spielmenü: Musik und Töne an/aus,
zurück zum Hauptmenü, Spiel beenden. **Online:** T (oder Y am Controller) öffnet den Chat,
1–6 schickt eine Schnellnachricht.

**M** schaltet die Musik an und aus.

## Sounds

Alle Sounds und die Musik liegen in `totenreich/sounds/`. Sie werden von
`totenreich/werkzeuge/sounds_erzeugen.py` mit Mathematik erzeugt (keine fremden Aufnahmen).
Jede Datei kann durch eine eigene `.wav` mit gleichem Namen ersetzt werden,
z.B. selbst mit dem Handy aufgenommen.

## Weitere Spiele im Repo

Jedes Spiel ist ein eigener Ordner mit eigenem `project.godot` (z.B. `racer/`, `totenreich/`).
Hat der Ordner eine `export_presets.cfg` mit einem Preset „Web“, baut der Server die Browser-Version
automatisch, aber nur wenn sich in diesem Ordner etwas geändert hat:

- Startseite mit allen Spielen: https://totenreich.no-net.de/ (`web/uebersicht/index.html`, neues Spiel = Block kopieren)
- `totenreich/` → https://totenreich.no-net.de/spiele/totenreich/
- jedes andere Spiel → https://totenreich.no-net.de/spiele/<ordner>/ (gleicher Passwortschutz)

Ein neues Spiel bekommt einen Web-Export, indem man `racer/export_presets.cfg` kopiert und
`export_path` auf `../build/spiele/<ordner>/index.html` setzt. Lokal: `./web_export.sh <ordner> testen`.

## Anmeldung

Die Seite hat ein gemeinsames Passwort und eine eigene Anmeldeseite (`web/uebersicht/anmelden.html`).
Der Dienst `web/anmeldung_server.py` prüft es und setzt ein Cookie für 180 Tage; nginx fragt ihn bei jedem Aufruf.
Einrichten: `sudo bash web/setup-anmeldung.sh`. Neues Passwort (meldet alle Geräte ab):
`htpasswd ~/godot/totenreich.htpasswd totenreich`

## Alma & Papa Racer

3D-Autorennen. Spielen: https://totenreich.no-net.de/spiele/racer/ (Handy quer halten)

- **Vier Pokale** mit je drei Strecken, von leicht bis knifflig: Sonnen-Pokal (Wiesenring, Zuckertal, Sonnenbucht), Abenteuer-Pokal
  (Dschungelpfad, Pharaonenwüste, Winternacht), Grusel-Pokal (Riesenküche, Geisterwald, Vulkaninsel), Sternen-Pokal (Korallenriff,
  Neonstadt, Regenbogenbahn). Die ersten zwei sind offen, die anderen gehen mit einem Platz auf dem Treppchen auf. Oder eine einzelne Strecke.
- **Zwölf Fahrzeuge**, alle gleich schnell: Flitzer, Monstertruck, Badewanne, Quietscheente, Einhorn, Drache, Hai, Turbo-Schnecke, Hotdog, Törtchen, Ufo, Rennklo.
  Ein neues ist eine Zeile und eine Funktion in `wagen.gd` (hinten anhängen, die Nummer wird gespeichert).
- **Vier Klassen:** Gemütlich, Flott (hier zählen die Bestzeiten), Rasant und die Spiegel-Klasse (nach dem Sieg im Sternen-Pokal).
- **Schanzen** (lange fliegen gibt Turbo), **Abzweige** (zwei Wege, der eine kürzer und kniffliger), Hügel, Matsch, Eis und in jeder Welt eigene Gefahren.
- **Weiter:** Wer im Ziel ist, muss nicht auf die Computer warten, ihre Zeiten werden hochgerechnet.
- Der Racer merkt sich auf dem Gerät beste Plätze, Bestzeiten, gefahrene Strecken und gewonnene Pokale.
- **Handy:** links lenken, Gas gibt das Auto von alleine, roter Knopf bremst, lila Knopf = Überraschung.
- **Computer:** W, A, S, D und E oder Pfeiltasten und Enter. **Zu zweit an einem Computer** mit geteiltem Bild, auch mit Controllern.
- **Online:** bis zu zehn Leute mit Raum-Code. Bremsen und lenken = Drift, ein langer Drift schenkt einen Turbo.
- Die schnellste Runde kommt in die Bestzeiten der Strecke.

Zum Basteln: `strecke.gd` (Strecken als Punkte, Pokale, Klassen), `fahrer.gd` (Tempo, Lenkung, Drift), `bot.gd` (Computer-Fahrer), `welt.gd`
(Boden, Straße, Licht), `welten.gd` (was in jeder Welt herumsteht), `auto.gd` (Farben, Räder, Bewegung), `wagen.gd` (verrückte Fahrzeuge), `rennen.gd` (Tasten, Überraschungen, Kamera). `bau.gd` ist der 3D-Baukasten.
Server: Port 9086, `wss://…/netz/port9086`. Für weitere Online-Spiele sind 9087 bis 9099 in nginx schon freigeschaltet.

## Glibber-Galopp

Götterspeisen flitzen durch eine Riesenküche, hinter ihnen her ist ein gigantischer Löffel.
Spielen: https://totenreich.no-net.de/spiele/glibber/ (Handy quer halten)

- **Neuer Raum** → „Freunde einladen“ (Link) oder den 4-stelligen Code sagen. **Alleine üben** geht gegen 0–9 Computer.
- Links/rechts mit dem linken Daumen, springen (auch doppelt) rechts, lila Knopf = Überraschung.
  Am Computer: Pfeile oder WASD, Leertaste, E.
- Anderen auf den Kopf hüpfen macht sie platt und klaut 3 Sterne. Punkte gibt es für den Platz und für Sterne.
- Der Löffel jagt immer den Hintersten und stößt alle 9 Sekunden zu. Einmal pro Runde darf man ihm entwischen.
  Wer vorne liegt, muss auf die Klatsche von oben achten (roter Schatten).
- Wer ohne Fehler läuft, bekommt Schwung (blauer Balken) und wird schneller. „Knapp!“ gibt 2 Sterne extra.
- Ab Runde 2 hat jede Runde ein Motto: Mondschein, Butter, Licht aus oder Turbo.

Zum Basteln (oben in jeder Datei „HIER DARFST DU AUSPROBIEREN!“): `koerper.gd` (Laufen, Springen),
`strecke.gd` (Küche, Löffel), `turnier.gd` (Punkte, Runden), `rennen.gd` (Überraschungen), `maler.gd` (Farben).
Klänge: `python3 werkzeuge/sounds_erzeugen.py` oder eigene .wav in `sounds/` legen.

Technik: Jedes Handy berechnet die eigene Figur selbst und meldet nur, wo sie ist (`netz.gd`). Der Server
(Port 9082, `wss://…/netz/glibber`) leitet das Turnier. Einrichten: `sudo bash web/setup-spielserver.sh glibber`.

## Mäuse-Alarm

Jede Familie hat ein Haus voller Mäuse. Alle aus einer Familie räumen im selben Haus auf, gleichzeitig.
Spielen: https://totenreich.no-net.de/spiele/maeuse/ (Handy quer halten, alles geht durch Antippen)

- **Löcher**: Lappen geht schnell, wird aber durchgeknabbert. Ein Brett dauert länger und hält.
- **Lebendfalle**: Die Maus muss bis auf die Wiese getragen werden (nett) oder über den Zaun zum Nachbarn (frech,
  dann läuft sie ins Haus einer anderen Familie). **Totfalle**: wirkt besser, macht aber Matsch.
- **Köttel** an ekligen Orten wegputzen gibt Taler, damit darf man saubere Zimmer schmücken.
- Zur Halbzeit kommt die Mäuse-Verwandtschaft durch ein neues Loch.
- Vier Wertungen: schnell, dauerhaft („Eine Woche später …“), nett und schön.
- **Haus des Tages**: Alle Familien bekommen am selben Tag dasselbe Haus und spielen, wann sie wollen. Die besten
  Familien laufen als Geister mit, danach kommt man in die Rangliste (pro Familie zählt der beste Versuch).

Zum Basteln: `haus.gd` (alle Regeln und Köttel-Orte), `ki.gd` (Computer-Familien), `partie.gd` (Familiennamen, Zeit),
`maler.gd` (Farben, Möbel), `ansicht.gd` (Tipps). Server: Port 9084, `wss://…/netz/maeuse`.
Rangliste: `rangliste.gd` und `web/bestenliste_server.py` (`/bestenliste/maeuse`).
Die Spiel-Erklärung („So geht's“, kommt beim ersten Öffnen von selbst) steht in jedem Handy-Spiel und im Totenreich in `anleitung_seiten.gd`.
`netz.gd` kennt keine Spielregeln und lässt sich für neue Spiele kopieren.

## Kein Handy bei Tisch!

Drei Gänge, eine Regel. Spielen: https://totenreich.no-net.de/spiele/tisch/ (Handy quer halten, am lustigsten alle in einem Raum)

- **Happs!** tippen isst den Teller leer (sichere Punkte). Ein ganzer Gang ohne heimliches Handy gibt den „Brav!“-Bonus.
- **Handy halten** gibt immer mehr Punkte, aber das Gesicht leuchtet immer blauer. Sicher sind die Punkte erst beim Weglegen.
- **Erwischen**: jemanden antippen, der heimlich spickt. Falscher Verdacht kostet Punkte. Oma guckt auch herum, sagt aber vorher „Hm?“.
- **Ausnahme!**: Ausrede schreiben, der Familienrat stimmt ab. Genehmigt = Pluspunkte, 12 Sekunden offizielle Handyzeit
  und ein Platz auf der Regeltafel. Sitzt noch ein anderer Mensch am Tisch, entscheiden nur die Menschen. „Für alle“ bringt weniger Punkte, aber leichter ein Ja.
- Stromausfall: Im Dunkeln sieht man jedes Handy leuchten.

Zum Basteln: `partie.gd` (alle Regeln und Punkte), `ki.gd` (Computer-Gäste und ihre Ausreden), `ansicht.gd` (Ideen für Ausnahmen),
`maler.gd` (Figuren, `LOOKS` = Frisuren und Kleidung), `kino.gd` (zeichnet Figuren auf Vorrat, damit es auf dem Handy flüssig bleibt).
Server: Port 9085, `wss://…/netz/tisch`.

## Sternenflitzer (flitzer/)

Shooter im Stil der alten Automaten-Klassiker: Der Weltraumwal hat Bauchweh, drei Bosse müssen weg. Spielen: https://totenreich.no-net.de/spiele/flitzer/
(Handy quer halten, Finger ziehen; am Computer Pfeiltasten und Leertaste, auch mit Controller)

- Kapseln schieben das Licht in der Leiste weiter, „NEHMEN“ löst das leuchtende Extra ein (oder automatisch, im Menü umschaltbar).
- `level.gd`: welche Gegner wann kommen und wie sie fliegen. Alles hängt nur von der Level-Uhr ab, darum sehen online alle dasselbe.
- `ansicht.gd`: das eigene Schiff, Schüsse und Kugeln, rechnet jedes Gerät selbst. `partie.gd`: Treffer, Punkte, Leben (online auf dem Server).
- `schiffe.gd`: zwölf Schiffe mit eigenem Piloten, eigener Spur und eigenem Schuss, alle gleich stark. Ein neues ist eine Zeile und eine Funktion (hinten anhängen, die Nummer wird gespeichert).
  Ausgesucht wird im Hangar (`hangar.gd`), da parkt jedes auf seinem Planeten.
- `bilder.gd`: malt beim Start alle Figuren einmal auf ein großes Bild, das spart viel Rechenkraft.
- Nach Level 3 geht es schwerer von vorne los. Server: Port 9087, `wss://…/netz/port9087` (richtet sich selbst ein).

## Pinnwand (auf der Startseite)

Zettel aufhängen, für Titelbilder aus dem Atelier abstimmen (ein bis drei Herzen, nur Nettes) und Familien anstupsen, deren Tier etwas braucht.

- `web/pinnwand.py` läuft im Bestenlisten-Dienst mit (`/bestenliste/pinnwand`), gemalt wird in `web/uebersicht/index.html`, das Atelier schickt Bilder mit `atelier/pinnwand.gd`.
- Zettel hängen zwei Wochen, Entwürfe 30 Tage, Stupser drei Tage. Eigene Zettel kann man am selben Gerät wieder abnehmen.
- Etwas soll weg? Auf dem Server: `python3 web/pinnwand.py` zeigt alles, `python3 web/pinnwand.py weg ID` nimmt einen Zettel ab, danach `systemctl --user restart totenreich-bestenliste`.

## Atelier Zwirn (atelier/)

Von der Dachkammer nach ganz oben. Spielen: https://totenreich.no-net.de/spiele/atelier/ (hoch oder quer)

- Jeder kann ein eigenes Atelier gründen, mit Namen, Farbe, eigenen Talern, Aufträgen und Lookbook (`ateliers.gd`, gespeichert in `spiel.gd`). Auf einem Gerät passen acht.
  Mit einem vierstelligen Code öffnet man sein Atelier auch auf anderen Geräten (`austausch.gd`, Dienst: `web/ateliers.py`, gespeichert in `~/godot/ateliers/`). Spielen zwei Geräte gleichzeitig, wird beides zusammengeführt.
  In den Briefen stehen dafür `{haus}` (Name vom Atelier) und `{wer}` (wer dort entwirft).
- Der Aufstieg: Dachkammer, Laden an der Ecke, Salon am Park, Modehaus. In jeder Werkstatt warten drei Aufträge (`auftraege.gd`: Briefe, Wünsche, Lohn, Preise).
  Vom Lohn kauft Romy bessere Maschinen und Lampen (`maschinen.gd`). `hintergrund.gd` zeigt die Werkstätten, `aufstieg.gd` malt die Seiten dazu.
- Die Räume sind echte 3D-Szenen mit nachgerechnetem Licht (Path Tracing). Gebaut werden sie in `werkzeuge/raum/` (C++): `raeume.cpp` stellt die Räume zusammen, `dinge.h` baut Möbel und Stoffe,
  `licht.h` rechnet das Licht. `raeume.sh` rechnet alle Bilder neu nach `raeume/` (nur auf dem Mac, dauert). Im Spiel sind es fertige Bilder.
- Genäht wird selbst (`naht.gd`): halten = nähen, ziehen = lenken, vor Stecknadeln loslassen. Seide rutscht, Jeans ist störrisch. Punkte kommen in die Bestenliste.

- Erster Auftrag: ein anonymer Brief mit vier Wünschen. Beim Stoff liegen ganz oben fünf Stoffreste aus der Dachkammer, darunter alle Stoffe, Farben und Muster.
  Das Spiel prüft nur, ob die Wünsche erfüllt sind. Ob etwas schön ist, entscheidet ihr.
- `entwurf.gd`: alle Schnitte, Stoffe, Farben und Reste. Ein neuer Schnitt ist eine neue Zeile mit ein paar Zahlen.
- Das Model hat 18 Frisuren, gefärbte Spitzen, 8 Gesichter, 6 Kopfformen, Augen- und Lidfarben (`HAARE`, `GESICHTER`, `KOPFFORMEN` in `entwurf.gd`, gemalt in `stoffe/haut.gdshader`).
  Neue Frisuren hinten anhängen, die Nummer steht in den gespeicherten Entwürfen. Unter „Schnitt“ kann man bei jedem Oberteil eine oder beide Schultern freimachen.
- `stoffe/figur.gdshaderinc`: die Formeln für Figur und Kleidung, `stoffe/stoff.gdshaderinc`: wie Samt, Seide, Tüll und Co. aussehen, `muster.gd`: die Muster.
- `modell.gd`: zieht das Model an, jeder Schnitt verwandelt sich fließend in den nächsten. `verzierung.gd`: Sticken, Knöpfe, Perlen, Taschen.
- `titelbild.gd`: Hintergründe und Schlagzeilen vom Magazin. `atelier.gd`: alle Seiten des Spiels.
- Ohne Code liegen Entwürfe und Lookbook nur auf dem eigenen Gerät. Einen Spielserver braucht das Atelier nicht. Schrift: EB Garamond (freie Lizenz, siehe `atelier/schrift/LIZENZ.txt`).

## Familien-Tier (tier/)

Ein Tier für die ganze Familie, jeder pflegt es vom eigenen Handy aus (hoch oder quer). Spielen: https://totenreich.no-net.de/spiele/tier/

- Es lebt nach echter Uhrzeit auf dem Server weiter (`web/tier.py`, läuft im Bestenlisten-Dienst mit, Adresse `/bestenliste/tier`).
  Gespeichert wird in `~/godot/familientiere.json`. Alle Lebens-Regeln stehen oben in `web/tier.py` zum Ausprobieren.
- Ei warm reiben, dann Baby, Kind (halber Tag), Teenager (3 Tage), erwachsen (6 Tage). Welche der sechs Formen es wird, hängt von der Pflege ab.
- Rund zwei bis drei Tage ohne Pflege: Es zieht beleidigt ins Zelt. Entschuldigen (Blume, Lied, Essen, Brief) holt es zurück.
  Kommt dann noch eine Woche lang niemand, stirbt es. „Urlaub: Oma passt auf“ hält alles an.
- Selbst gestalten: Fell bemalen, Bilder aufhängen, Sätze beibringen, Familienlied komponieren. Für Pflegepunkte gibt es Taler für Hüte, Tapeten und mehr
  (Preise in `web/tier.py` und `tier/blaetter.gd`, müssen gleich sein).
- Auf der Startseite stehen alle Familien-Tiere auf der Tierwiese (`/bestenliste/tiere`, gemalt in `web/uebersicht/index.html`). Drüberfahren oder antippen zeigt, wie es ihnen geht.
- Zum Ausprobieren: `TIER_TEMPO=3600 python3 web/bestenliste_server.py --port 9081 --datei /tmp/tier/liste.json` (eine Stunde pro Sekunde),
  dann das Spiel mit `-- --tier http://127.0.0.1:9081/bestenliste/tier` starten.

## Eigener Name und Bestenlisten

Beim ersten Mal fragt jedes Handy-Spiel „Wie heißt du?“. Der Name gilt danach in allen Spielen (gemeinsamer Speicher des
Browsers, `spielekiste_name`) und lässt sich auf der Startseite ändern. Alle vier
Handy-Spiele haben eine Bestenliste (Dienst `web/bestenliste_server.py`, `/bestenliste/spiel`). Pro Name zählt das beste
Ergebnis, einmal „Für immer“ und einmal „Diese Woche“ (ab Montag geht es von vorne los). Diese Dateien sind in allen Spielen gleich:

- `bestenliste.gd`: fragt den Dienst und meldet Ergebnisse (oben stehen Spielname und ob weniger besser ist, wie bei Zeiten)
- `bestenseite.gd`: die Seite im Menü und das goldene Rekord-Band auf der Startseite
- `rekordtafel.gd`: die Tafel am Ende („Nur noch 9 Punkte bis Platz 12“)

Was zählt: Glibber-Galopp die Punkte auf drei Runden umgerechnet (nur mit Gegnern), beim Racer die schnellste Runde pro Strecke,
beim Mäuse-Alarm die Punkte vom eigenen Haus (bis 4 Minuten Spielzeit), bei „Kein Handy bei Tisch“ die Punkte vom Essen.
Die „Alma & Papa Spielekiste“ (`web/uebersicht/index.html`) holt sich alles auf einmal von `/bestenliste/alles`.

## Browser-Version

```
./web_export.sh            # baut nach build/web/
./web_export.sh testen     # baut und startet http://localhost:8060
./web_export.sh hochladen  # baut und lädt per rsync hoch (Ziel steht in .deploy.env)
```

Die nginx-Konfiguration liegt in `web/nginx-totenreich.conf`.
Godot braucht dafür einmalig die Export-Vorlagen (Editor → Export-Vorlagen verwalten).

Online unter https://totenreich.no-net.de (mit Passwort). Der Server schaut alle 3 Minuten
auf GitHub nach und baut bei jedem neuen Stand auf `main` automatisch neu
(`web/server-aktualisieren.sh`, Log auf dem Server: `~/godot/totenreich-deploy.log`).

## Online spielen

Im Spiel: „Online spielen“ → Raum erstellen, den Code dem Mitspieler sagen, der tritt mit dem Code bei.
Im Browser läuft der Server unter `wss://<Seite>/netz` (siehe `web/setup-spielserver.sh`).
Zum Ausprobieren auf einem Mac: `./online_testen.sh` startet einen Server und zwei Spiel-Fenster.
Mehr dazu in `docs/netzwerk-plan.md`.

### Bilder im Totenreich (`totenreich/bilder/`)

- Pixel-Grafiken (Sphinx, Pyramiden, Palmen, Vasen, Obelisk): Pixel-Paket „Pixel Ancient Egypt“
- Götter im Totengericht (Ammit, Anubis, Thot, Osiris) und Figuren aus dem Wandfries (Isis, Nephthys):
  heruntergeladene Zeichnungen. **Herkunft und Lizenz bitte noch eintragen** (Zeichner, Quelle, Lizenz).
