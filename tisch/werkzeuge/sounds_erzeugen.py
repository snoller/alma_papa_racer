"""Erzeugt alle Klänge und die Musik für Kein Handy bei Tisch (nur mit Mathematik, keine fremden Aufnahmen).

Aufruf (im Ordner tisch):   python3 werkzeuge/sounds_erzeugen.py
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
    speichern("plopp", gleiten(300, 1300, 0.09, "sinus", 14), 0.6)
    speichern("klick", gleiten(700, 900, 0.05, "dreieck", 25), 0.4)
    speichern("happs", mische(gleiten(420, 210, 0.09, "sinus", 18), rauschen(0.08, 35, 0.4), 0.05, 0.6), 0.5)
    hm = leer(0.1)
    mische(hm, gleiten(230, 215, 0.16, "eckig", 6, 0.02, 7), 0, 0.5)
    mische(hm, gleiten(250, 340, 0.26, "eckig", 4, 0.02, 7), 0.17, 0.6)
    speichern("hm", hm, 0.6)
    summ = leer(0.1)
    for t in [0, 0.28]:
        mische(summ, gleiten(150, 148, 0.2, "eckig", 1, 0.12, 48), t)
    speichern("summ", summ, 0.6)
    klingel = leer(0.1)
    for i, n in enumerate(["E6", "C6", "E6", "C6", "G5", "C6", "E6", "G6"]):
        mische(klingel, gleiten(hz(n), hz(n), 0.12, "puls", 8), i * 0.11)
    speichern("klingelton", klingel, 0.55)
    speichern("handy_an", gleiten(600, 1100, 0.1, "dreieck", 10), 0.35)
    speichern("handy_aus", gleiten(900, 450, 0.09, "dreieck", 12), 0.35)
    speichern("stern", mische(gleiten(hz("E6"), hz("E6"), 0.08, "dreieck", 12), gleiten(hz("H6"), hz("H6"), 0.2, "dreieck", 14), 0.06), 0.4)
    speichern("teller", mische(gleiten(1900, 1880, 0.5, "sinus", 9), gleiten(2600, 2580, 0.4, "sinus", 11), 0.04, 0.6), 0.45)
    speichern("erwischt", mische(mische(gleiten(300, 180, 0.5, "eckig", 4, 0.06, 9), gleiten(420, 240, 0.5, "eckig", 4), 0, 0.6), rauschen(0.1, 30), 0, 0.7), 0.65)
    speichern("petz", mische(gleiten(hz("C5"), hz("C5"), 0.1, "puls", 8), mische(gleiten(hz("E5"), hz("E5"), 0.1, "puls", 8), gleiten(hz("A5"), hz("A5"), 0.35, "puls", 6), 0.1), 0.1), 0.5)
    speichern("falsch", mische(gleiten(220, 210, 0.18, "eckig", 4), gleiten(165, 150, 0.35, "eckig", 4), 0.2), 0.5)
    speichern("strom", mische(rauschen(0.12, 25, 0.7), gleiten(700, 40, 0.9, "eckig", 2.5), 0.05, 0.6), 0.6)
    speichern("tuer", mische(gleiten(300, 420, 0.3, "eckig", 4, 0.1, 17), mische(rauschen(0.1, 30, 0.2), gleiten(110, 60, 0.15, "sinus", 15), 0), 0.34, 1.6), 0.5)
    speichern("abgelehnt", mische(gleiten(hz("E4"), hz("E4"), 0.25, "puls", 4), mische(gleiten(hz("Dis4"), hz("Dis4"), 0.25, "puls", 4), gleiten(hz("D4"), hz("G3"), 0.7, "puls", 2.5, 0.03, 6), 0.27), 0.27), 0.55)
    speichern("gong", mische(gleiten(660, 655, 1.4, "sinus", 3), gleiten(1660, 1650, 1.0, "sinus", 5), 0, 0.4), 0.6)
    speichern("zaehlen", gleiten(hz("A4"), hz("A4"), 0.2, "puls", 10), 0.5)
    speichern("los", mische(gleiten(hz("A5"), hz("A5"), 0.6, "puls", 4), gleiten(hz("E5"), hz("E5"), 0.6, "puls", 4), 0, 0.6), 0.55)
    jubel = leer(0.1)
    for i, n in enumerate(["C5", "E5", "G5", "C6", "G5", "C6"]):
        mische(jubel, gleiten(hz(n), hz(n), 0.45 if i == 5 else 0.12, "puls", 4), i * 0.1)
    speichern("jubel", jubel, 0.55)

    s = 60 / 116   # hüpfende Tischmusik
    a = [("E5", .5), ("-", .5), ("G5", .5), ("E5", .5), ("C5", 1), ("-", 1), ("D5", .5), ("-", .5), ("F5", .5), ("D5", .5), ("H4", 1), ("-", 1),
         ("C5", .5), ("D5", .5), ("E5", .5), ("F5", .5), ("G5", 1), ("A5", 1), ("G5", .5), ("F5", .5), ("D5", .5), ("H4", .5), ("C5", 1), ("-", 1)]
    b = [("A5", .5), ("-", .5), ("C6", .5), ("A5", .5), ("F5", 1), ("-", 1), ("G5", .5), ("-", .5), ("A5", .5), ("G5", .5), ("E5", 1), ("-", 1),
         ("F5", .5), ("E5", .5), ("D5", .5), ("C5", .5), ("D5", 1), ("E5", 1), ("D5", .5), ("E5", .5), ("F5", .5), ("Fis5", .5), ("G5", 1), ("-", 1)]
    speichern("musik_spiel", lied(s, a + a + b + a, [C, G, C, G, C, G, C, G, F, C, Dm, G, C, G, C, G], 2), 0.5)
    s = 60 / 100
    speichern("musik_menu", lied(s, a + a, [C, G, C, G] * 2, 1), 0.5)
