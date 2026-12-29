"""Erzeugt alle Klänge und die Musik für Alma & Papa Racer (nur mit Mathematik, keine fremden Aufnahmen).

Aufruf (im Ordner racer):   python3 werkzeuge/sounds_erzeugen.py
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
    # Dauertöne: Länge = ganze Zahl von Schwingungen, damit die Schleife nicht knackt
    n = int(RATE * 1.0)
    motor = []
    for i in range(n):
        t = i / RATE
        w = 0.0
        for k, a in [(1, 0.5), (2, 1.0), (3, 0.45), (4, 0.6), (6, 0.35), (8, 0.22), (12, 0.1)]:
            w += a * math.sin(2 * math.pi * 45 * k * t + k)
        w *= 0.75 + 0.25 * math.sin(2 * math.pi * 22 * t)
        motor.append(math.tanh(w * 1.1))
    speichern("motor", motor, 0.6)
    reifen, l = [], 0.0
    for i in range(n):
        l += 0.5 * (random.uniform(-1, 1) - l)
        reifen.append(l * 0.5 + 0.5 * math.sin(2 * math.pi * 760 * i / RATE + 2.0 * math.sin(2 * math.pi * 37 * i / RATE)))
    speichern("reifen", reifen, 0.4)
    speichern("klick", gleiten(700, 900, 0.05, "dreieck", 25), 0.4)
    speichern("turbo", mische(rauschen(0.9, 3.0, 0.35), gleiten(180, 1100, 0.7, "eckig", 3.5), 0, 0.3), 0.65)
    speichern("rumms", mische(mische(rauschen(0.3, 14, 0.25), gleiten(160, 45, 0.3, "sinus", 9), 0, 1.2), gleiten(900, 860, 0.2, "sinus", 14), 0, 0.2), 0.75)
    speichern("rempler", mische(gleiten(240, 120, 0.12, "dreieck", 18), rauschen(0.07, 45, 0.6), 0, 0.7), 0.5)
    speichern("quietsch", mische(gleiten(1250, 700, 0.7, "dreieck", 2.2, 0.05, 34), rauschen(0.6, 4, 0.5), 0, 0.35), 0.5)
    speichern("platsch", mische(mische(rauschen(0.5, 8, 0.25), gleiten(300, 90, 0.25, "sinus", 9), 0, 0.5), gleiten(400, 900, 0.1, "sinus", 14), 0.3, 0.25))
    speichern("wurf", gleiten(400, 1300, 0.3, "sinus", 5), 0.45)
    speichern("schutz", mische(gleiten(hz("C5"), hz("G5"), 0.35, "dreieck", 4), gleiten(hz("E5"), hz("C6"), 0.4, "dreieck", 4), 0.06), 0.5)
    alarm = leer(0.1)
    for i in range(3):
        mische(alarm, gleiten(980, 980, 0.1, "puls", 4), i * 0.17)
    speichern("alarm", alarm, 0.45)
    kiste = leer(0.1)
    for i, n2 in enumerate(["C5", "E5", "G5", "C6", "E6"]):
        mische(kiste, gleiten(hz(n2), hz(n2), 0.12, "puls", 12), i * 0.055)
    speichern("kiste", kiste, 0.5)
    speichern("runde", mische(gleiten(hz("G5"), hz("G5"), 0.14, "puls", 7), gleiten(hz("C6"), hz("C6"), 0.4, "puls", 5), 0.13), 0.5)
    letzte = leer(0.1)
    for i, n2 in enumerate(["G5", "G5", "G5", "C6"]):
        mische(letzte, gleiten(hz(n2), hz(n2), 0.5 if i == 3 else 0.1, "puls", 5), i * 0.13)
    speichern("letzte", letzte, 0.55)
    speichern("zaehlen", gleiten(hz("A4"), hz("A4"), 0.3, "puls", 7), 0.5)
    speichern("los", mische(gleiten(hz("A5"), hz("A5"), 0.8, "puls", 3), gleiten(hz("E5"), hz("E5"), 0.8, "puls", 3), 0, 0.6), 0.55)
    ziel = leer(0.1)
    for i, n2 in enumerate(["G4", "C5", "E5", "G5"]):
        mische(ziel, gleiten(hz(n2), hz(n2), 0.5 if i == 3 else 0.13, "puls", 4), i * 0.11)
    speichern("ziel", ziel, 0.55)
    sieg = leer(0.1)
    for t, n2, l in [(0, "C5", .15), (.17, "E5", .15), (.34, "G5", .15), (.51, "C6", .45), (.98, "A5", .2), (1.2, "C6", .2), (1.42, "E6", .9)]:
        mische(sieg, gleiten(hz(n2), hz(n2), l, "puls", 2.5), t, 0.6)
        mische(sieg, gleiten(hz(n2) / 2, hz(n2) / 2, l, "dreieck", 2), t, 0.6)
    speichern("sieg", sieg, 0.6)

    s = 60 / 160   # flotte Rennmusik
    Em, D, B = ["E4", "G4", "H4"], ["D4", "Fis4", "A4"], ["H3", "Dis4", "Fis4"]
    a = [("E5", .5), ("E5", .5), ("-", .5), ("E5", .5), ("G5", .5), ("Fis5", .5), ("E5", .5), ("D5", .5), ("E5", 1), ("H4", 1), ("-", 1), ("D5", .5), ("Dis5", .5),
         ("E5", .5), ("E5", .5), ("-", .5), ("E5", .5), ("G5", .5), ("A5", .5), ("H5", 1), ("A5", .5), ("G5", .5), ("Fis5", .5), ("D5", .5), ("E5", 2)]
    b = [("G5", 1), ("G5", .5), ("A5", .5), ("H5", 1), ("G5", 1), ("Fis5", 1), ("Fis5", .5), ("G5", .5), ("A5", 1), ("Fis5", 1),
         ("E5", .5), ("G5", .5), ("H5", .5), ("G5", .5), ("C6", 1), ("H5", 1), ("A5", .5), ("G5", .5), ("Fis5", .5), ("Dis5", .5), ("E5", 2)]
    speichern("musik_rennen", lied(s, a + a + b + a, [Em, C, Em, D, Em, C, Em, D, G, D, C, B, Em, C, Em, D], 2), 0.6)
    s = 60 / 118
    speichern("musik_menu", lied(s, b + b, [G, D, C, B] * 2, 1), 0.55)
