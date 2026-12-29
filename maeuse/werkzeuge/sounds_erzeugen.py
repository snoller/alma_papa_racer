"""Erzeugt alle Klänge und die Musik für Mäuse-Alarm (nur mit Mathematik, keine fremden Aufnahmen).

Aufruf (im Ordner maeuse):   python3 werkzeuge/sounds_erzeugen.py
Jede Datei in sounds/ darf durch eine eigene .wav mit gleichem Namen ersetzt werden.
"""
import math, os, random, struct, wave

RATE = 22050
ORDNER = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sounds")


def leer(s):
    return [0.0] * int(s * RATE)


def mische(ziel, quelle, start, laut=1.0):
    i0 = int(start * RATE)
    if i0 + len(quelle) > len(ziel):
        ziel.extend([0.0] * (i0 + len(quelle) - len(ziel)))
    for i, w in enumerate(quelle):
        ziel[i0 + i] += w * laut
    return ziel


def gleiten(f0, f1, dauer, form="sinus", ab=5.0, wabbel=0.0, wabbel_f=12.0):
    """Ton, der von f0 nach f1 gleitet; wabbel = Götterspeisen-Vibrato"""
    aus, ph = [], 0.0
    n = int(dauer * RATE)
    for i in range(n):
        t = i / RATE
        f = f0 * (f1 / f0) ** (i / n) * (1 + wabbel * math.sin(2 * math.pi * wabbel_f * t))
        ph += f / RATE
        p = ph % 1.0
        w = {"sinus": math.sin(2 * math.pi * p), "dreieck": 4 * abs(p - 0.5) - 1, "eckig": 1.0 if p < 0.5 else -1.0,
             "puls": 1.0 if p < 0.25 else -1.0}[form]
        aus.append(w * min(1, t / 0.004) * math.exp(-ab * t) * min(1, (n - i) / (0.01 * RATE)))
    return aus


def rauschen(dauer, ab=20.0, weich=1.0):
    aus, l = [], 0.0
    for i in range(int(dauer * RATE)):
        l += weich * (random.uniform(-1, 1) - l)
        aus.append(l * math.exp(-ab * i / RATE))
    return aus


def speichern(name, w, laut=0.8):
    m = max(1e-9, max(abs(x) for x in w))
    with wave.open(os.path.join(ORDNER, name + ".wav"), "wb") as d:
        d.setnchannels(1); d.setsampwidth(2); d.setframerate(RATE)
        d.writeframes(b"".join(struct.pack("<h", int(x / m * laut * 32767)) for x in w))
    print("%-12s %.1f s" % (name, len(w) / RATE))


N = {n: 440 * 2 ** ((i - 9) / 12) for i, n in enumerate(["C", "Cis", "D", "Dis", "E", "F", "Fis", "G", "Gis", "A", "B", "H"])}


def hz(note):   # "C4", "Fis5"
    return N[note[:-1]] * 2 ** (int(note[-1]) - 4)


def melodie(noten, schlag, form, laut, ziel, ab=6.0):
    t = 0.0
    for note, l in noten:
        if note != "-":
            mische(ziel, gleiten(hz(note), hz(note), l * schlag * 0.92, form, ab / (l * schlag * 4)), t, laut)
        t += l * schlag


def lied(schlag, teile, akkorde, trommel_dicht):
    """teile: Melodie-Noten; akkorde: ein Akkord pro Takt (4 Schläge)"""
    dauer = len(akkorde) * 4 * schlag
    aus = leer(dauer)
    melodie(teile, schlag, "puls", 0.26, aus)
    for takt, ak in enumerate(akkorde):
        t0 = takt * 4 * schlag
        for s in range(4):   # hüpfender Bass und nachschlagende Akkorde
            mische(aus, gleiten(hz(ak[0 if s % 2 == 0 else 2]) / 4, hz(ak[0 if s % 2 == 0 else 2]) / 4, schlag * 0.8, "dreieck", 5), t0 + s * schlag, 0.55)
            for note in ak:
                mische(aus, gleiten(hz(note), hz(note), schlag * 0.3, "eckig", 16), t0 + (s + 0.5) * schlag, 0.06)
            mische(aus, gleiten(150, 45, 0.12, "sinus", 18), t0 + s * schlag, 0.8 if s % 2 == 0 else 0.25)
            if s % 2 == 1:
                mische(aus, rauschen(0.12, 28), t0 + s * schlag, 0.3)
            for k in range(trommel_dicht):
                mische(aus, rauschen(0.03, 120), t0 + (s + k / trommel_dicht) * schlag, 0.12)
    return aus[: int(dauer * RATE)]


C, G, F, Am, Dm, E = ["C4", "E4", "G4"], ["G3", "H3", "D4"], ["F3", "A3", "C4"], ["A3", "C4", "E4"], ["D4", "F4", "A4"], ["E3", "Gis3", "H3"]

if __name__ == "__main__":
    random.seed(7)
    os.makedirs(ORDNER, exist_ok=True)
    speichern("quiek", gleiten(1500, 2600, 0.13, "sinus", 12, 0.05, 40), 0.35)
    speichern("pups", mische(gleiten(130, 70, 0.32, "eckig", 6, 0.2, 38), rauschen(0.3, 9, 0.1), 0, 0.8), 0.45)
    speichern("plopp", gleiten(300, 1300, 0.09, "sinus", 14), 0.6)
    speichern("klick", gleiten(700, 900, 0.05, "dreieck", 25), 0.4)
    speichern("hammer", mische(mische(rauschen(0.05, 70, 0.8), gleiten(420, 210, 0.09, "dreieck", 28), 0), gleiten(1800, 1700, 0.06, "sinus", 40), 0, 0.3), 0.6)
    speichern("schrubb", mische(rauschen(0.13, 12, 0.5), rauschen(0.11, 14, 0.3), 0.13, 0.8), 0.35)
    knabber = leer(0.1)
    for i in range(6):
        mische(knabber, rauschen(0.04, 80, 0.7), i * 0.075)
    speichern("knabber", knabber, 0.5)
    speichern("schnapp", mische(mische(rauschen(0.04, 80), gleiten(2200, 2100, 0.3, "sinus", 12), 0.01, 0.4), gleiten(300, 150, 0.1, "eckig", 25), 0, 0.5), 0.6)
    speichern("matsch", mische(mische(rauschen(0.03, 90), rauschen(0.35, 10, 0.12), 0.04, 1.3), gleiten(500, 60, 0.25, "sinus", 9, 0.2, 20), 0.03, 0.8), 0.8)
    speichern("blitz", mische(gleiten(hz("E6"), hz("E6"), 0.08, "dreieck", 12), gleiten(hz("H6"), hz("H6"), 0.25, "dreieck", 12), 0.07), 0.4)
    frei = leer(0.1)
    for i, n in enumerate(["C5", "E5", "G5", "C6"]):
        mische(frei, gleiten(hz(n), hz(n), 0.3, "dreieck", 7), i * 0.09)
    speichern("frei", frei, 0.5)
    speichern("deko", mische(gleiten(hz("G5"), hz("G5"), 0.15, "dreieck", 9), gleiten(hz("D6"), hz("D6"), 0.4, "dreieck", 7), 0.12), 0.45)
    kichern = leer(0.1)
    for i in range(5):
        mische(kichern, gleiten(760 - i * 45, 560 - i * 40, 0.09, "dreieck", 10), i * 0.12)
    speichern("kichern", kichern, 0.55)
    alarm = leer(0.1)
    for i in range(3):
        mische(alarm, gleiten(520, 880, 0.18, "puls", 1), i * 0.36)
        mische(alarm, gleiten(880, 520, 0.18, "puls", 1), i * 0.36 + 0.18)
    speichern("alarm", alarm, 0.45)
    speichern("gong", mische(gleiten(220, 218, 1.6, "sinus", 2.5), gleiten(554, 550, 1.2, "sinus", 4), 0, 0.5), 0.7)
    speichern("zaehlen", gleiten(hz("A4"), hz("A4"), 0.2, "puls", 10), 0.5)
    speichern("los", mische(gleiten(hz("A5"), hz("A5"), 0.6, "puls", 4), gleiten(hz("E5"), hz("E5"), 0.6, "puls", 4), 0, 0.6), 0.55)
    sieg = leer(0.1)
    for t, n, l in [(0, "G4", .13), (.15, "C5", .13), (.3, "E5", .13), (.45, "G5", .4), (.9, "E5", .16), (1.08, "G5", .9)]:
        mische(sieg, gleiten(hz(n), hz(n), l, "puls", 2.5), t, 0.6)
        mische(sieg, gleiten(hz(n) / 2, hz(n) / 2, l, "dreieck", 2), t, 0.6)
    speichern("sieg", sieg, 0.6)

    s = 60 / 126   # schleichende Mäuse-Musik
    a = [("A4", .5), ("-", .5), ("C5", .5), ("-", .5), ("E5", .5), ("Dis5", .5), ("E5", 1), ("D5", .5), ("-", .5), ("F5", .5), ("-", .5), ("A5", 1), ("-", 1),
         ("E5", .5), ("-", .5), ("Gis4", .5), ("-", .5), ("H4", .5), ("B4", .5), ("H4", 1), ("C5", .5), ("H4", .5), ("A4", .5), ("E4", .5), ("A4", 1), ("-", 1)]
    b = [("C5", .5), ("C5", .5), ("E5", .5), ("G5", .5), ("E5", 1), ("C5", 1), ("H4", .5), ("H4", .5), ("D5", .5), ("G5", .5), ("D5", 1), ("H4", 1),
         ("A4", .5), ("C5", .5), ("F5", .5), ("A5", .5), ("F5", 1), ("D5", 1), ("E5", .5), ("Dis5", .5), ("E5", .5), ("H4", .5), ("Gis4", 1), ("-", 1)]
    speichern("musik_spiel", lied(s, a + a + b + a, [Am, Dm, E, Am, Am, Dm, E, Am, C, G, F, E, Am, Dm, E, Am], 2), 0.6)
    s = 60 / 104
    m = [("C5", .5), ("E5", .5), ("G5", 1), ("E5", .5), ("C5", .5), ("G4", 1), ("A4", .5), ("C5", .5), ("F5", 1), ("E5", .5), ("D5", .5), ("C5", 1),
         ("H4", .5), ("D5", .5), ("G5", 1), ("F5", .5), ("D5", .5), ("H4", 1), ("C5", .5), ("D5", .5), ("E5", .5), ("G5", .5), ("C5", 1), ("-", 1)]
    speichern("musik_menu", lied(s, m + m, [C, F, G, C] * 2, 1), 0.55)
