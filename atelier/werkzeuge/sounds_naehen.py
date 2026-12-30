"""Klänge für das Nähspiel und den Aufstieg. Aufruf (im Ordner atelier):   python3 werkzeuge/sounds_naehen.py"""
import math, random
from sounds_erzeugen import RATE, gleiten, hz, leer, mische, rauschen, speichern


def harfe(f, dauer=1.0):
    aus = gleiten(f, f, dauer, "sinus", 4.5)
    for k, laut, ab in ((2.0, 0.30, 8), (3.0, 0.10, 14), (4.0, 0.05, 22)):
        mische(aus, gleiten(f * k, f * k, dauer * 0.7, "sinus", ab), 0, laut)
    return [w * min(1, i / (0.007 * RATE)) for i, w in enumerate(aus)]


def schleife(name, schlaege, dumpf, summen, laut):   # läuft nahtlos im Kreis
    n = int(0.6 * RATE)
    aus = [0.0] * n
    for i in range(schlaege):
        for ton, st in ((gleiten(190, 95, 0.03, "sinus", 55), 1.0), (rauschen(0.018, 120, dumpf), 0.55)):
            i0 = int((i + 0.07 * (i % 2)) * n / schlaege)
            for k, w in enumerate(ton):
                aus[(i0 + k) % n] += w * st * (1.0 if i % 2 == 0 else 0.7)
    for i in range(n):   # leises Brummen vom Motor, ganze Schwingungen
        aus[i] += summen * (math.sin(2 * math.pi * 66 * i / n) + 0.4 * math.sin(2 * math.pi * 132 * i / n))
    speichern(name, aus, laut)


random.seed(11)
schleife("naeht_alt", 8, 0.35, 0.05, 0.34)
schleife("naeht_neu", 10, 0.16, 0.16, 0.26)
speichern("pling", mische(harfe(hz("E6"), 0.6), harfe(hz("A6"), 0.6), 0.06, 0.6), 0.24)
speichern("knack", mische(mische(rauschen(0.05, 70, 0.9), gleiten(900, 260, 0.07, "dreieck", 35), 0, 0.8), gleiten(150, 80, 0.16, "sinus", 18), 0.02, 0.9), 0.36)
speichern("faden", gleiten(330, 247, 0.18, "sinus", 12), 0.16)
gl = leer(0.1)
for i, n in enumerate(["C5", "D5", "E5", "G5", "A5", "C6", "E6"]):
    mische(gl, harfe(hz(n), 1.1), i * 0.055, 0.5 + 0.06 * i)
speichern("glissando", gl, 0.30)
tal = leer(0.1)
for i in range(7):
    f = random.choice([2300, 2700, 3100, 3500])
    t0 = i * 0.07 + random.uniform(0, 0.03)
    mische(tal, gleiten(f, f, 0.18, "sinus", 24), t0, 0.5)
    mische(tal, gleiten(f * 1.47, f * 1.47, 0.12, "sinus", 34), t0, 0.3)
speichern("taler", tal, 0.22)
um = leer(0.1)
for i, ak in enumerate([["C4", "E4", "G4"], ["F4", "A4", "C5"], ["G4", "H4", "D5"], ["C5", "E5", "G5", "C6"]]):
    for k, n in enumerate(ak):
        mische(um, harfe(hz(n), 1.8 if i == 3 else 0.9), i * 0.30 + k * 0.03, 0.6)
speichern("umzug", um, 0.36)
