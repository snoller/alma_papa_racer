# Alma & Papa Spiele

Spiele, die Alma und Papa zusammen mit Godot 4 bauen.

- **totenreich/**: Die Reise ins ägyptische Totenreich. Koop für zwei, Split Screen.
  Level 0: ein Tag im Dorf am Nil (gute und böse Taten), dann das Totengericht (Herz gegen Feder).
- **racer/**: Rennspiel von oben, Alma gegen Papa, Split Screen.

## Starten

Godot 4 öffnen, **Importieren**, die Datei `project.godot` im gewünschten Ordner auswählen, dann **F5**.

## Steuerung (Totenreich)

| | Laufen | Sprechen / Weiter | Entscheiden | Schubsen |
|---|---|---|---|---|
| Alma | W A S D | E | A / D / S | Q |
| Papa | Pfeiltasten | Enter | ← / → / ↓ | Shift rechts |

Achtung: Thot sieht auch das Schubsen!

**M** schaltet die Musik an und aus.

## Sounds

Alle Sounds und die Musik liegen in `totenreich/sounds/`. Sie werden von
`totenreich/werkzeuge/sounds_erzeugen.py` mit Mathematik erzeugt (keine fremden Aufnahmen).
Jede Datei kann durch eine eigene `.wav` mit gleichem Namen ersetzt werden,
z.B. selbst mit dem Handy aufgenommen.
