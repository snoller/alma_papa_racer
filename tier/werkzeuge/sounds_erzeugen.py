"""Erzeugt alle Klänge und die Musik für das Familien-Tier (nur mit Mathematik, keine fremden Aufnahmen).

Aufruf (im Ordner tier):   python3 werkzeuge/sounds_erzeugen.py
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
    def folge(teile, form="sinus", ab=6.0, wabbel=0.0):   # [(von, bis, dauer, start)]
        aus = leer(0.05)
        for f0, f1, d, s in teile:
            mische(aus, gleiten(f0, f1, d, form, ab, wabbel, 9), s)
        return aus

    speichern("klick", gleiten(700, 900, 0.05, "dreieck", 25), 0.35)
    speichern("plopp", gleiten(300, 1300, 0.09, "sinus", 14), 0.55)
    speichern("happs", mische(gleiten(420, 210, 0.09, "sinus", 18), rauschen(0.08, 35, 0.4), 0.05, 0.6), 0.5)
    speichern("froh", folge([(620, 980, 0.13, 0), (900, 1350, 0.17, 0.13)], "dreieck", 5, 0.02), 0.45)
    speichern("traurig", folge([(760, 520, 0.28, 0), (600, 360, 0.42, 0.27)], "dreieck", 3, 0.03), 0.42)
    speichern("frage", folge([(520, 560, 0.1, 0), (560, 900, 0.18, 0.1)], "dreieck", 5), 0.42)
    speichern("grummel", folge([(170, 130, 0.3, 0), (150, 100, 0.34, 0.26)], "eckig", 3, 0.08), 0.4)
    speichern("kicher", folge([(900 + i % 2 * 160, 1100 + i % 2 * 160, 0.07, i * 0.085) for i in range(6)], "dreieck", 9), 0.4)
    schnurr = leer(0.1)
    for i in range(16):
        mische(schnurr, mische(gleiten(78, 62, 0.055, "dreieck", 10), rauschen(0.05, 30, 0.15), 0, 0.5), i * 0.06)
    speichern("schnurr", schnurr, 0.5)
    speichern("blubber", folge([(250 + 90 * (i * 7 % 5), 700 + 120 * (i * 5 % 4), 0.07, i * 0.07) for i in range(8)], "sinus", 10), 0.45)
    speichern("wisch", rauschen(0.22, 12, 0.5), 0.35)
    speichern("pups", folge([(120, 70, 0.34, 0)], "eckig", 4, 0.16), 0.42)
    speichern("baeh", folge([(420, 230, 0.34, 0)], "eckig", 4, 0.1), 0.38)
    speichern("note", mische(gleiten(hz("C5"), hz("C5"), 0.55, "dreieck", 6), gleiten(hz("C6"), hz("C6"), 0.35, "sinus", 9), 0, 0.35), 0.5)
    speichern("stern", mische(gleiten(hz("E6"), hz("E6"), 0.08, "dreieck", 12), gleiten(hz("H6"), hz("H6"), 0.2, "dreieck", 14), 0.06), 0.4)
    speichern("licht", mische(rauschen(0.02, 90), gleiten(1200, 700, 0.03, "eckig", 40), 0.01), 0.4)
    speichern("gaehn", folge([(420, 640, 0.35, 0), (640, 240, 0.6, 0.33)], "dreieck", 1.6, 0.01), 0.4)
    speichern("knack", mische(rauschen(0.06, 60, 0.9), rauschen(0.05, 70, 0.9), 0.09), 0.5)
    speichern("autsch", folge([(700, 300, 0.2, 0)], "puls", 7), 0.4)
    speichern("huepf", gleiten(320, 760, 0.16, "dreieck", 9), 0.4)
    speichern("kauf", folge([(hz("G5"), hz("G5"), 0.09, 0), (hz("C6"), hz("C6"), 0.3, 0.09)], "puls", 7), 0.4)
    jubel = leer(0.1)
    for i, n in enumerate(["C5", "E5", "G5", "C6", "G5", "C6"]):
        mische(jubel, gleiten(hz(n), hz(n), 0.45 if i == 5 else 0.12, "puls", 4), i * 0.1)
    speichern("jubel", jubel, 0.5)

    def sanft(schlag, noten, akkorde, laut=0.5):   # ruhige Spieluhr im Dreivierteltakt
        aus = leer(len(akkorde) * 3 * schlag)
        melodie(noten, schlag, "dreieck", 0.5, aus, 7)
        for takt, ak in enumerate(akkorde):
            t0 = takt * 3 * schlag
            mische(aus, gleiten(hz(ak[0]) / 2, hz(ak[0]) / 2, schlag * 2.4, "sinus", 1.6), t0, 0.5)
            for k in (1, 2):
                for n in ak[1:]:
                    mische(aus, gleiten(hz(n), hz(n), schlag * 0.8, "sinus", 5), t0 + k * schlag, 0.17)
        return aus[: int(len(akkorde) * 3 * schlag * RATE)]

    a = [("E5", 1), ("G5", 1), ("C6", 1), ("H5", 2), ("G5", 1), ("A5", 1), ("G5", 1), ("E5", 1), ("G5", 3)]
    b = [("F5", 1), ("A5", 1), ("C6", 1), ("H5", 1), ("A5", 1), ("G5", 1), ("E5", 1), ("D5", 1), ("G5", 1), ("C5", 3)]
    speichern("musik_haus", sanft(60 / 132, a + b + a + b, [C, G, Am, C, F, G, C, C] * 2), 0.4)
    c = [("A4", 2), ("C5", 1), ("H4", 2), ("E4", 1), ("C5", 2), ("E5", 1), ("D5", 3), ("C5", 2), ("A4", 1), ("H4", 2), ("Gis4", 1), ("A4", 3), ("-", 3)]
    speichern("musik_garten", sanft(60 / 96, c, [Am, E, Am, Dm, Am, E, Am, Am]), 0.38)
    s = 60 / 144
    d = [("C5", .5), ("E5", .5), ("G5", .5), ("E5", .5), ("A5", 1), ("G5", 1), ("F5", .5), ("A5", .5), ("G5", .5), ("F5", .5), ("E5", 1), ("-", 1),
         ("D5", .5), ("F5", .5), ("A5", .5), ("F5", .5), ("H5", 1), ("A5", 1), ("G5", .5), ("H5", .5), ("D5", .5), ("G5", .5), ("C5", 1), ("-", 1)]
    speichern("musik_spiel", lied(s, d + d, [C, F, Dm, G] * 2, 2), 0.45)
