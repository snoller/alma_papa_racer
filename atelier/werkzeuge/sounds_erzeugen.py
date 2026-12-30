"""Erzeugt alle Klänge und die Musik für Atelier Zwirn (nur mit Mathematik, keine fremden Aufnahmen).

Aufruf (im Ordner atelier):   python3 werkzeuge/sounds_erzeugen.py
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

    speichern("klick", mische(gleiten(1500, 1100, 0.03, "dreieck", 60), rauschen(0.02, 120), 0, 0.3), 0.22)
    def harfe(f, dauer=1.0):   # zart gezupfte Saite: hohe Obertöne verklingen zuerst
        aus = gleiten(f, f, dauer, "sinus", 4.5)
        for k, laut, ab in ((2.0, 0.30, 8), (3.0, 0.10, 14), (4.0, 0.05, 22)):
            mische(aus, gleiten(f * k, f * k, dauer * 0.7, "sinus", ab), 0, laut)
        return [w * min(1, i / (0.007 * RATE)) for i, w in enumerate(aus)]   # weicher Anschlag

    # Ein Kleidungsstück wechseln: drei Harfentöne hinauf (Grundton, Quinte, Oktave). Das Spiel spielt sie je nach Karte höher oder tiefer
    speichern("stoff", mische(mische(harfe(hz("C5")), harfe(hz("G5")), 0.065, 0.62), harfe(hz("C6")), 0.135, 0.42), 0.26)
    speichern("papier", mische(mische(rauschen(0.22, 14, 0.7), rauschen(0.18, 18, 0.9), 0.17, 0.8), rauschen(0.3, 10, 0.4), 0.3, 0.7), 0.38)
    speichern("siegel", mische(mische(rauschen(0.05, 60, 0.9), gleiten(240, 120, 0.06, "dreieck", 30), 0, 0.9), rauschen(0.35, 9, 0.6), 0.12, 0.7), 0.45)
    speichern("stich", mische(gleiten(2100, 1700, 0.025, "dreieck", 80), gleiten(300, 220, 0.05, "dreieck", 40), 0.02, 0.7), 0.28)
    speichern("nein", folge([(330, 325, 0.16, 0), (262, 256, 0.26, 0.15)], "dreieck", 6), 0.32)
    masch = leer(0.1)
    for i in range(62):
        mische(masch, mische(rauschen(0.022, 90, 0.5), gleiten(170, 90, 0.03, "dreieck", 50), 0, 1.1), i * 0.0425, 0.75 + 0.25 * (i % 2))
    speichern("naehmaschine", masch, 0.42)
    app = leer(3.2)
    for i in range(420):
        t0 = random.random() ** 0.8 * 2.7
        mische(app, rauschen(0.03, 85, random.uniform(0.35, 0.9)), t0, random.uniform(0.15, 0.6) * (1.0 - t0 / 3.4))
    speichern("applaus", app, 0.42)
    speichern("kamera", mische(mische(rauschen(0.03, 90, 0.9), gleiten(900, 500, 0.03, "eckig", 60), 0, 0.4), rauschen(0.05, 60, 0.7), 0.09, 0.8), 0.42)

    def klavier(note, dauer, laut=1.0):   # weicher Klavierton aus ein paar Obertönen
        f = hz(note)
        aus = gleiten(f, f, dauer, "sinus", 3.2 / dauer)
        mische(aus, gleiten(f * 2.001, f * 2.001, dauer * 0.7, "sinus", 6 / dauer), 0, 0.38)
        mische(aus, gleiten(f * 3.003, f * 3.003, dauer * 0.4, "sinus", 9 / dauer), 0, 0.16)
        return [w * laut for w in aus]

    def salon(name, tempo, takte, laut):   # langsamer Jazz-Walzer: takte = (Bass, Akkordtöne, Melodie als [(Note, Schläge)])
        s = 60 / tempo
        aus = leer(len(takte) * 3 * s + 0.01)
        ende = len(aus)
        for i, (bass, ak, mel) in enumerate(takte):
            t0 = i * 3 * s
            mische(aus, klavier(bass, s * 2.6), t0, 0.62)
            for schlag, l in ((1, 0.22), (2, 0.17)):
                for n in ak:
                    mische(aus, klavier(n, s * 1.1), t0 + schlag * s + random.uniform(0, 0.012), l)
            t = 0
            for n, l in mel:
                if n != "-":
                    mische(aus, klavier(n, max(l * s * 1.5, 0.4)), t0 + t * s, 0.52)
                t += l
        speichern(name, aus[:ende], laut)

    salon("musik_atelier", 92, [
        ("C3", ["E4", "G4", "H4"], [("G5", 1.5), ("E5", .5), ("H4", 1)]), ("A2", ["C4", "E4", "G4"], [("C5", 2), ("D5", 1)]), ("D3", ["F4", "A4", "C5"], [("F5", 1.5), ("E5", .5), ("D5", 1)]), ("G2", ["F4", "H4", "D5"], [("H4", 2), ("-", 1)]),
        ("E3", ["G4", "H4", "D5"], [("G5", 1), ("A5", 1), ("H5", 1)]), ("A2", ["Cis4", "G4", "B4"], [("A5", 2), ("G5", 1)]), ("D3", ["F4", "A4", "C5"], [("F5", 1), ("G5", .5), ("F5", .5), ("D5", 1)]), ("G2", ["F4", "A4", "H4"], [("E5", 1.5), ("D5", 1.5)]),
        ("F3", ["A4", "C5", "E5"], [("C6", 1.5), ("A5", .5), ("E5", 1)]), ("F2", ["Gis4", "C5", "D5"], [("D5", 2), ("C5", 1)]), ("E3", ["G4", "H4", "D5"], [("H4", 1), ("D5", 1), ("G5", 1)]), ("A2", ["C4", "G4", "Cis5"], [("E5", 3)]),
        ("D3", ["F4", "A4", "C5"], [("A5", 1.5), ("F5", .5), ("D5", 1)]), ("G2", ["F4", "H4", "E5"], [("H4", 1), ("C5", 1), ("D5", 1)]), ("C3", ["E4", "G4", "H4"], [("C5", 3)]), ("G2", ["F4", "H4", "D5"], [("-", 2), ("D5", 1)])], 0.34)

    s = 60 / 118   # Laufsteg: tiefer Bass, Fingerschnipsen, kühle Akkorde
    schau = leer(16 * 4 * s)
    for t in range(16):
        wurzel, ak = [("A2", ["C4", "E4", "G4"]), ("A2", ["C4", "E4", "G4"]), ("F2", ["A3", "C4", "E4"]), ("G2", ["H3", "D4", "F4"])][t % 4]
        for k, l in ((0, .5), (1.5, .5), (2.5, .4), (3.25, .3)):
            mische(schau, gleiten(hz(wurzel), hz(wurzel), l * s * 1.4, "dreieck", 5), (t * 4 + k) * s, 0.75)
        for k in range(4):
            mische(schau, gleiten(150, 42, 0.14, "sinus", 16), (t * 4 + k) * s, 0.85)
            mische(schau, rauschen(0.03, 120), (t * 4 + k + 0.5) * s, 0.15)
        for k in (1, 3):
            mische(schau, mische(rauschen(0.05, 70, 0.8), gleiten(1700, 1500, 0.03, "dreieck", 60), 0, 0.5), (t * 4 + k) * s, 0.42)
        for k in (0.5, 2.0, 3.5):
            for n in ak:
                mische(schau, klavier(n, s * 0.7), (t * 4 + k) * s, 0.15)
        if t >= 4:
            for n, k in [[("E5", 0), ("G5", 1.5), ("A5", 2.5)], [("G5", 0), ("E5", 2)], [("C5", 0), ("E5", 1.5), ("A5", 2.5)], [("H5", 0), ("A5", 1), ("G5", 2)]][t % 4]:
                mische(schau, klavier(n, s * 1.6), (t * 4 + k) * s, 0.36)
    speichern("musik_schau", schau[: int(16 * 4 * s * RATE)], 0.42)
