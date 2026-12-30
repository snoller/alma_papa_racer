"""Erzeugt alle Klänge und die Musik für Sternenflitzer (nur mit Mathematik, keine fremden Aufnahmen).

Aufruf (im Ordner flitzer):   python3 werkzeuge/sounds_erzeugen.py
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


def stueck(name, tempo, akkorde, melodien, bass, trommeln, laut=0.5, form="puls", echo=0.3):
    """Ein Musikstück im Stil alter Spielhallen: akkorde = ein Akkord pro Takt, melodien = Notenzeile pro Takt (16tel: "C5." = kurz, "-" = Pause, "_" = halten)"""
    s = 60 / tempo / 4                     # ein Sechzehntel
    n = len(akkorde)
    dauer = n * 16 * s
    aus = leer(dauer)
    for takt in range(n):
        t0, ak = takt * 16 * s, akkorde[takt]
        for i, b in enumerate(bass):       # treibender Bass
            if b != ".":
                f = hz(ak[int(b)]) / 4
                mische(aus, gleiten(f, f, s * 1.7, "dreieck", 6), t0 + i * s, 0.62)
        for i in range(16):                # schnelle gebrochene Akkorde im Hintergrund
            f = hz(ak[i % 3]) * (2 if i % 4 == 3 else 1)
            mische(aus, gleiten(f, f, s * 0.95, "puls", 14), t0 + i * s, 0.075)
        for i, z in enumerate(trommeln):
            if z == "x":
                mische(aus, gleiten(170, 42, 0.13, "sinus", 17), t0 + i * s, 0.95)
            if z == "o":
                mische(aus, mische(rauschen(0.15, 24, 0.9), gleiten(240, 150, 0.07, "dreieck", 20), 0, 0.7), t0 + i * s, 0.42)
            if z in "xo-":
                mische(aus, rauschen(0.03, 110), t0 + i * s, 0.13)
    for takt, zeile in enumerate(melodien):
        teile = zeile.split()
        pos = takt * 16 * s
        i = 0
        while i < len(teile):
            note, lang = teile[i], 1
            while i + lang < len(teile) and teile[i + lang] == "_":
                lang += 1
            if note != "-":
                d = lang * s * 2           # jedes Zeichen ist ein Achtel
                ton = gleiten(hz(note), hz(note), d * 0.95, form, 1.6 / d, 0.006 if lang > 1 else 0.0, 6)
                mische(aus, ton, pos + i * 2 * s, 0.24)
                if pos + i * 2 * s + 3 * s + len(ton) / RATE < dauer:
                    mische(aus, ton, pos + i * 2 * s + 3 * s, 0.24 * echo)
            i += lang
    speichern(name, aus[: int(dauer * RATE)], laut)


Am, C, G, F, Dm, E, Em, D, Hm, A = ["A3", "C4", "E4"], ["C4", "E4", "G4"], ["G3", "H3", "D4"], ["F3", "A3", "C4"], ["D4", "F4", "A4"], ["E3", "Gis3", "H3"], ["E3", "G3", "H3"], ["D4", "Fis4", "A4"], ["H3", "D4", "Fis4"], ["A3", "Cis4", "E4"]

if __name__ == "__main__":
    random.seed(11)
    os.makedirs(ORDNER, exist_ok=True)

    def folge(teile, form="sinus", ab=6.0, wabbel=0.0):
        aus = leer(0.05)
        for f0, f1, d, s in teile:
            mische(aus, gleiten(f0, f1, d, form, ab, wabbel, 9), s)
        return aus

    speichern("klick", gleiten(700, 900, 0.05, "dreieck", 25), 0.35)
    speichern("laser", mische(gleiten(1500, 500, 0.14, "dreieck", 14), gleiten(2200, 700, 0.1, "sinus", 18), 0, 0.5), 0.35)
    speichern("knall", mische(rauschen(0.28, 14, 0.35), gleiten(210, 55, 0.2, "sinus", 12), 0, 1.0), 0.42)
    speichern("knall_gross", mische(mische(rauschen(0.7, 6, 0.25), gleiten(160, 34, 0.5, "sinus", 6), 0, 1.4), rauschen(0.2, 20, 0.9), 0, 0.5), 0.6)
    speichern("absturz", mische(mische(gleiten(900, 90, 0.8, "eckig", 3, 0.05, 14), rauschen(0.9, 5, 0.3), 0.1, 1.3), gleiten(140, 30, 0.8, "sinus", 4), 0.1, 1.4), 0.6)
    speichern("kapsel", folge([(hz("E5"), hz("E5"), 0.07, 0), (hz("A5"), hz("A5"), 0.16, 0.07)], "dreieck", 8), 0.42)
    speichern("extra", folge([(hz(n), hz(n), 0.1 if i < 3 else 0.35, i * 0.065) for i, n in enumerate(["A4", "Cis5", "E5", "A5"])], "puls", 6), 0.42)
    speichern("nix", folge([(200, 170, 0.12, 0)], "eckig", 8), 0.3)
    speichern("schild", mische(gleiten(500, 1300, 0.12, "sinus", 9), gleiten(1300, 380, 0.25, "sinus", 7), 0.08), 0.45)
    speichern("ring", folge([(330, 480, 0.18, 0), (490, 350, 0.18, 0.05)], "dreieck", 7), 0.3)
    speichern("boss_schuss", folge([(420, 120, 0.2, 0)], "eckig", 9), 0.3)
    speichern("gesang", folge([(190, 420, 0.7, 0), (420, 250, 0.9, 0.62), (380, 760, 0.7, 0.2), (760, 480, 0.9, 0.85)], "sinus", 1.3, 0.03), 0.55)
    speichern("alarm", folge([(440, 720, 0.34, i * 0.42) for i in range(5)], "eckig", 1.2), 0.42)
    speichern("boss_weg", mische(mische(rauschen(2.2, 2.2, 0.22), gleiten(120, 24, 2.0, "sinus", 1.6), 0, 1.6), gleiten(1800, 120, 1.2, "dreieck", 2, 0.06, 11), 0, 0.5), 0.7)
    speichern("zaehlen", gleiten(hz("A4"), hz("A4"), 0.16, "puls", 10), 0.4)
    speichern("los", mische(gleiten(hz("A5"), hz("A5"), 0.5, "puls", 5), gleiten(hz("E5"), hz("E5"), 0.5, "puls", 5), 0, 0.6), 0.42)
    speichern("jubel", folge([(hz(n), hz(n), 0.45 if i == 5 else 0.12, i * 0.1) for i, n in enumerate(["C5", "E5", "G5", "C6", "G5", "C6"])], "puls", 4), 0.5)
    speichern("sieg", folge([(hz(n), hz(n), 0.6 if i == 6 else 0.15, i * 0.13) for i, n in enumerate(["G4", "C5", "E5", "G5", "E5", "G5", "C6"])], "puls", 3.5), 0.5)

    b1, b2 = "0.0.0.0.0.0.2.0.", "0..00.0.0..02.0."
    tr = "x-.-o-.-x-x-o-.-"
    # Level 1: Aufbruch, hell und vorwärts
    m = ["A4 C5 E5 A5 _ G5 E5 _", "F5 _ E5 C5 _ A4 C5 _", "G5 _ D5 G5 A5 H5 _ G5", "E5 _ _ _ - D5 E5 G5", "A5 _ _ G5 E5 C5 _ E5", "F5 E5 C5 A4 _ F5 A5 _", "H5 _ A5 G5 _ D5 G5 _", "A5 _ _ _ _ _ - -"]
    stueck("musik_1", 148, [Am, F, G, C, Am, F, G, Am], m, b1, tr, 0.46)
    # Level 2: wabbelig und unheimlich
    m = ["E5 _ Dis5 E5 _ H4 _ G4", "A4 _ _ C5 _ H4 A4 _", "D5 _ Cis5 D5 _ A4 _ F4", "E4 _ Gis4 _ H4 _ D5 _", "E5 _ G5 _ Fis5 _ E5 _", "C5 _ E5 _ A5 _ G5 _", "F5 _ E5 _ D5 _ C5 _", "H4 _ _ _ Gis4 _ _ _"]
    stueck("musik_2", 126, [Em, Am, Dm, E, Em, Am, Dm, E], m, b2, "x..-o..-x.-.o.--", 0.46, "dreieck", 0.45)
    # Level 3: Maschinen, schnell
    m = ["D5 - D5 F5 - E5 D5 C5", "D5 _ A4 _ D5 _ F5 _", "C5 - C5 E5 - D5 C5 H4", "C5 _ G4 _ C5 _ E5 _", "F5 - F5 A5 - G5 F5 E5", "D5 _ F5 _ A5 _ D6 _", "Cis6 _ A5 _ E5 _ G5 _", "A5 _ _ _ Cis5 _ E5 _"]
    stueck("musik_3", 160, [Dm, Dm, C, C, F, Dm, A, A], m, "0.0.0.0.0.0.0.2.", "x-x-o-x-x-x-o-xo", 0.46)
    # Boss
    m = ["E5 E5 - F5 E5 - Dis5 E5", "G5 _ F5 _ E5 _ _ _", "A5 A5 - H5 A5 - Gis5 A5", "C6 _ H5 _ A5 _ Gis5 _", "E5 E5 - F5 E5 - Dis5 E5", "H5 _ A5 _ G5 _ F5 _"]
    stueck("musik_boss", 172, [Em, Em, Am, F, Em, E], m, "00.00.0.00.00.2.", "x-xxo-x-x-xxo-oo", 0.48)
    # Menü: Sternenruhe
    m = ["C5 _ _ E5 _ _ G5 _", "A5 _ _ G5 _ _ E5 _", "F5 _ _ A5 _ _ C6 _", "H5 _ _ _ G5 _ _ _", "C6 _ _ H5 _ _ G5 _", "A5 _ _ E5 _ _ C5 _", "D5 _ _ F5 _ _ E5 _", "D5 _ _ _ H4 _ _ _"]
    stueck("musik_menu", 104, [C, Am, F, G, C, Am, Dm, G], m, "0...0...2...0...", "x...-...o...-...", 0.42, "dreieck", 0.5)
