"""Erzeugt alle Klänge und die Musik für Glibber-Galopp (nur mit Mathematik, keine fremden Aufnahmen).

Aufruf (im Ordner glibber):   python3 werkzeuge/sounds_erzeugen.py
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
    speichern("sprung", gleiten(260, 620, 0.2, "sinus", 9, 0.06, 22), 0.55)
    speichern("doppel", gleiten(420, 980, 0.2, "sinus", 9, 0.08, 26), 0.55)
    speichern("landung", mische(gleiten(190, 80, 0.13, "sinus", 20), rauschen(0.05, 60, 0.2), 0, 0.5), 0.4)
    speichern("platsch", mische(mische(rauschen(0.5, 8, 0.25), gleiten(300, 90, 0.25, "sinus", 9), 0, 0.5), gleiten(400, 900, 0.1, "sinus", 14), 0.3, 0.25))
    speichern("plopp", gleiten(300, 1300, 0.09, "sinus", 14), 0.6)
    speichern("toaster", mische(rauschen(0.03, 90), gleiten(180, 900, 0.45, "dreieck", 5, 0.12, 24), 0.02))
    speichern("autsch", mische(gleiten(520, 160, 0.3, "eckig", 9, 0.1, 30), rauschen(0.08, 40), 0, 0.6), 0.55)
    speichern("platt", mische(gleiten(700, 70, 0.28, "dreieck", 7, 0.1, 18), rauschen(0.2, 18, 0.15), 0.05, 0.9))
    speichern("stern", mische(gleiten(hz("E6"), hz("E6"), 0.08, "dreieck", 12), gleiten(hz("H6"), hz("H6"), 0.2, "dreieck", 14), 0.06), 0.4)
    kiste = leer(0.1)
    for i, n in enumerate(["C5", "E5", "G5", "C6", "E6"]):
        mische(kiste, gleiten(hz(n), hz(n), 0.12, "puls", 12), i * 0.055)
    speichern("kiste", kiste, 0.5)
    speichern("turbo", mische(rauschen(0.8, 3.5, 0.3), gleiten(200, 1100, 0.6, "eckig", 4), 0, 0.3), 0.6)
    speichern("riese", gleiten(90, 260, 0.7, "eckig", 2.5, 0.08, 9), 0.6)
    speichern("sahne", mische(rauschen(0.35, 9, 0.12), gleiten(500, 140, 0.3, "sinus", 9, 0.15, 16), 0.02, 0.7))
    speichern("gummi", gleiten(160, 420, 0.35, "dreieck", 6, 0.2, 11), 0.6)
    speichern("knusper", mische(rauschen(0.04, 70), rauschen(0.05, 60), 0.07), 0.4)
    speichern("klick", gleiten(700, 900, 0.05, "dreieck", 25), 0.4)
    speichern("zaehlen", gleiten(hz("A4"), hz("A4"), 0.2, "puls", 10), 0.5)
    speichern("los", mische(gleiten(hz("A5"), hz("A5"), 0.6, "puls", 4), gleiten(hz("E5"), hz("E5"), 0.6, "puls", 4), 0, 0.6), 0.55)
    loeffel = mische(gleiten(900, 860, 0.9, "sinus", 5), gleiten(2310, 2250, 0.6, "sinus", 8), 0, 0.5)
    speichern("loeffel", mische(loeffel, gleiten(120, 50, 0.4, "sinus", 7), 0, 0.9), 0.7)
    alarm = leer(0.1)
    for i in range(3):   # Sirene: gleich stößt der Löffel zu
        mische(alarm, gleiten(520, 880, 0.2, "puls", 1), i * 0.4)
        mische(alarm, gleiten(880, 520, 0.2, "puls", 1), i * 0.4 + 0.2)
    speichern("alarm", alarm, 0.5)
    speichern("wusch", mische(rauschen(0.7, 5, 0.35), gleiten(120, 500, 0.35, "dreieck", 5), 0, 0.7), 0.8)
    speichern("herz", mische(gleiten(170, 90, 0.13, "dreieck", 14), gleiten(150, 80, 0.13, "dreieck", 16), 0.15, 0.7), 0.8)
    speichern("knapp", mische(gleiten(hz("A5"), hz("A5"), 0.09, "puls", 10), gleiten(hz("E6"), hz("E6"), 0.25, "puls", 9), 0.08), 0.45)
    speichern("entwischt", mische(mische(gleiten(900, 860, 0.5, "sinus", 7), gleiten(200, 1200, 0.45, "dreieck", 3, 0.1, 20), 0.1), rauschen(0.2, 14, 0.3), 0, 0.6), 0.7)
    speichern("pfiff", gleiten(1900, 520, 1.0, "sinus", 0.6), 0.4)
    speichern("klatsch", mische(mische(rauschen(0.25, 22, 0.8), gleiten(220, 60, 0.3, "sinus", 10), 0, 1.0), gleiten(1400, 1350, 0.25, "sinus", 14), 0, 0.25), 0.85)
    speichern("klau", mische(gleiten(500, 1500, 0.12, "dreieck", 6), gleiten(hz("H6"), hz("H6"), 0.2, "dreieck", 12), 0.1), 0.5)
    ziel = leer(0.1)
    for i, n in enumerate(["G4", "C5", "E5", "G5"]):
        mische(ziel, gleiten(hz(n), hz(n), 0.5 if i == 3 else 0.13, "puls", 4), i * 0.11)
    speichern("ziel", ziel, 0.55)
    sieg = leer(0.1)
    for t, n, l in [(0, "C5", .15), (.17, "C5", .15), (.34, "C5", .15), (.51, "F5", .45), (.98, "E5", .2), (1.2, "F5", .2), (1.42, "G5", .9)]:
        mische(sieg, gleiten(hz(n), hz(n), l, "puls", 2.5), t, 0.6)
        mische(sieg, gleiten(hz(n) / 2, hz(n) / 2, l, "dreieck", 2), t, 0.6)
    speichern("sieg", sieg, 0.6)

    s = 60 / 152   # flotte Rennmusik
    a = [("G4", .5), ("C5", .5), ("E5", .5), ("C5", .5), ("G5", 1), ("E5", 1), ("F5", .5), ("E5", .5), ("D5", .5), ("H4", .5), ("D5", 1), ("G4", 1),
         ("A4", .5), ("C5", .5), ("E5", .5), ("C5", .5), ("A5", 1), ("G5", .5), ("E5", .5), ("F5", .5), ("G5", .5), ("F5", .5), ("D5", .5), ("G5", 2)]
    b = [("A5", .5), ("G5", .5), ("F5", .5), ("E5", .5), ("F5", 1), ("C5", 1), ("G5", .5), ("F5", .5), ("E5", .5), ("D5", .5), ("E5", 1), ("C5", 1),
         ("D5", .5), ("D5", .5), ("F5", .5), ("A5", .5), ("G5", 1), ("H4", 1), ("C5", .5), ("E5", .5), ("G5", .5), ("E5", .5), ("C5", 1), ("-", 1)]
    speichern("musik_rennen", lied(s, a + b + a + b, [C, G, Am, G, F, C, G, C] * 2, 2), 0.7)
    s = 60 / 112   # gemütliche Musik fürs Menü
    m = [("E5", 1), ("G5", .5), ("E5", .5), ("C5", 1), ("-", 1), ("F5", 1), ("A5", .5), ("F5", .5), ("D5", 1), ("-", 1),
         ("E5", .5), ("F5", .5), ("G5", 1), ("C6", 1), ("G5", 1), ("H4", .5), ("D5", .5), ("G5", .5), ("F5", .5), ("E5", 1), ("-", 1)]
    speichern("musik_menu", lied(s, m + m, [C, Dm, C, G] * 2, 1), 0.6)
