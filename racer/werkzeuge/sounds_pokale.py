"""Musik für die Pokale und die Klänge für Sprung und Sturz. Aufruf (im Ordner racer):   python3 werkzeuge/sounds_pokale.py [name]"""
import random, sys
from sounds_erzeugen import gleiten, hz, leer, lied, mische, rauschen, speichern

nur = sys.argv[1:]
random.seed(3)


def will(name):
    return not nur or name in nur


if will("sprung"):
    speichern("sprung", mische(gleiten(260, 900, 0.32, "sinus", 4), rauschen(0.45, 6, 0.3), 0.02, 0.5), 0.5)
if will("sturz"):
    speichern("sturz", mische(gleiten(1100, 160, 1.0, "sinus", 1.2, 0.02, 9), rauschen(0.8, 3, 0.2), 0.1, 0.25), 0.45)

Am, F, G, C, Dm, E = ["A3", "C4", "E4"], ["F3", "A3", "C4"], ["G3", "H3", "D4"], ["C4", "E4", "G4"], ["D4", "F4", "A4"], ["E3", "Gis3", "H3"]
Em, B = ["E4", "G4", "H4"], ["H3", "Dis4", "Fis4"]
if will("musik_abenteuer"):   # treibend, mit Trommeln
    a = [("A4", .5), ("C5", .5), ("E5", 1), ("D5", .5), ("C5", .5), ("D5", .5), ("E5", .5), ("A4", .5), ("C5", .5), ("D5", 1), ("C5", .5), ("A4", .5), ("G4", 1),
         ("A4", .5), ("C5", .5), ("E5", 1), ("G5", .5), ("E5", .5), ("D5", .5), ("C5", .5), ("D5", .5), ("E5", .5), ("D5", .5), ("C5", .5), ("A4", 2)]
    b = [("F5", 1), ("E5", .5), ("D5", .5), ("E5", 1), ("C5", 1), ("D5", 1), ("C5", .5), ("A4", .5), ("H4", 2), ("F5", 1), ("E5", .5), ("F5", .5), ("G5", 1), ("E5", 1), ("Gis4", .5), ("H4", .5), ("E5", 1), ("-", 2)]
    speichern("musik_abenteuer", lied(60 / 150, a + a + b + a, [Am, F, G, Am, Am, F, G, Am, F, C, Dm, E, Am, F, G, Am], 3), 0.58)
if will("musik_grusel"):   # schleichend und schräg
    a = [("E4", .5), ("G4", .5), ("B4", .5), ("H4", 1), ("-", .5), ("E4", .5), ("G4", .5), ("B4", .5), ("H4", .5), ("D5", .5), ("Dis5", .5), ("E5", 1), ("-", 1),
         ("Dis5", .5), ("D5", .5), ("H4", .5), ("B4", .5), ("A4", 1), ("-", 1), ("G4", .5), ("Fis4", .5), ("F4", .5), ("Fis4", .5), ("E4", 2)]
    b = [("C5", 1), ("H4", .5), ("C5", .5), ("Dis5", 1), ("C5", 1), ("H4", 1), ("B4", .5), ("H4", .5), ("Fis4", 2), ("C5", .5), ("Dis5", .5), ("Fis5", 1), ("E5", 1), ("Dis5", 1), ("H4", .5), ("Dis5", .5), ("Fis5", 1), ("-", 2)]
    speichern("musik_grusel", lied(60 / 138, a + a + b + a, [Em, Em, C, B, Em, Em, C, B, C, B, C, B, Em, Em, C, B], 2), 0.55)
if will("musik_sterne"):   # weit und strahlend
    a = [("C5", 1), ("G5", 1), ("E5", .5), ("D5", .5), ("C5", 1), ("D5", 1), ("A5", 1), ("G5", 2), ("E5", 1), ("C6", 1), ("H5", .5), ("A5", .5), ("G5", 1), ("A5", .5), ("G5", .5), ("F5", .5), ("D5", .5), ("C5", 2)]
    b = [("A5", 1), ("C6", 1), ("H5", .5), ("A5", .5), ("G5", 1), ("F5", 1), ("A5", 1), ("G5", 2), ("E5", .5), ("G5", .5), ("C6", 1), ("H5", 1), ("G5", 1), ("A5", .5), ("H5", .5), ("C6", 1), ("D6", 2)]
    speichern("musik_sterne", lied(60 / 156, a + a + b + a, [C, G, F, C, C, G, F, C, F, C, Am, G, C, G, F, C], 2), 0.55)
