"""Erzeugt alle Sounds und die Musik fuer das Totenreich-Spiel.

Aufruf (im Ordner totenreich):   python3 werkzeuge/sounds_erzeugen.py

Alles wird mit Mathematik "gebaut", es gibt keine fremden Aufnahmen.
Wer mag, kann jede Datei in sounds/ durch eine eigene .wav ersetzen
(gleicher Dateiname), z.B. selbst aufgenommen mit dem Handy.
"""

import math
import os
import random
import struct
import wave

RATE = 22050
ORDNER = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sounds")

# Hijaz-Tonleiter auf D: klingt "orientalisch"
D3, A3 = 146.83, 220.0
D4, Eb4, Fis4, G4, A4, Bb4, C5, D5 = 293.66, 311.13, 369.99, 392.0, 440.0, 466.16, 523.25, 587.33
Fis5, A5, D6 = 739.99, 880.0, 1174.66


def stille(sekunden):
    return [0.0] * int(sekunden * RATE)


def mische(ziel, quelle, start_sekunde, lautstaerke=1.0):
    start = int(start_sekunde * RATE)
    if start + len(quelle) > len(ziel):
        ziel.extend([0.0] * (start + len(quelle) - len(ziel)))
    for i, wert in enumerate(quelle):
        ziel[start + i] += wert * lautstaerke
    return ziel


def zupfen(frequenz, dauer, helligkeit=0.5):
    """Gezupfte Saite (Karplus-Strong), klingt ein bisschen wie eine Oud."""
    laenge = max(2, int(RATE / frequenz))
    puffer = [random.uniform(-1, 1) for _ in range(laenge)]
    aus = []
    for i in range(int(dauer * RATE)):
        a = puffer[i % laenge]
        b = puffer[(i + 1) % laenge]
        neu = (a * (1 - helligkeit) + b * helligkeit) * 0.996
        puffer[i % laenge] = neu
        aus.append(a)
    return aus


def ton(frequenz, dauer, form="sinus", angriff=0.01, abklingen=4.0, vibrato=0.0):
    aus = []
    phase = 0.0
    for i in range(int(dauer * RATE)):
        t = i / RATE
        f = frequenz * (1 + vibrato * math.sin(2 * math.pi * 5.5 * t))
        phase += 2 * math.pi * f / RATE
        if form == "sinus":
            w = math.sin(phase)
        elif form == "saege":
            w = ((phase / math.pi) % 2) - 1
        else:  # rechteck
            w = 1.0 if math.sin(phase) > 0 else -1.0
        huelle = min(1.0, t / angriff) * math.exp(-abklingen * t)
        aus.append(w * huelle)
    return aus


def tiefpass(werte, staerke=0.2):
    aus, letzter = [], 0.0
    for w in werte:
        letzter += staerke * (w - letzter)
        aus.append(letzter)
    return aus


def doum(dauer=0.35):
    """Tiefer Trommelschlag (Darbuka, Mitte)."""
    aus, phase = [], 0.0
    for i in range(int(dauer * RATE)):
        t = i / RATE
        f = 55 + 70 * math.exp(-t * 30)
        phase += 2 * math.pi * f / RATE
        aus.append(math.sin(phase) * math.exp(-t * 9))
    return aus


def tek(dauer=0.08):
    """Heller Trommelschlag (Darbuka, Rand)."""
    rauschen = [random.uniform(-1, 1) * math.exp(-i / RATE * 60) for i in range(int(dauer * RATE))]
    hoch = []
    letzter = 0.0
    for w in rauschen:  # Hochpass: nur das Klicken
        hoch.append(w - letzter)
        letzter = w
    return hoch


def normalisieren(werte, ziel=0.85):
    spitze = max(1e-9, max(abs(w) for w in werte))
    return [w / spitze * ziel for w in werte]


def speichern(name, werte, ziel=0.85):
    werte = normalisieren(werte, ziel)
    pfad = os.path.join(ORDNER, name + ".wav")
    with wave.open(pfad, "wb") as datei:
        datei.setnchannels(1)
        datei.setsampwidth(2)
        datei.setframerate(RATE)
        datei.writeframes(b"".join(struct.pack("<h", int(w * 32767)) for w in werte))
    print("gespeichert:", pfad, f"({len(werte) / RATE:.1f} s)")


# ---------------- Soundeffekte ----------------

def sound_gut():
    aus = stille(1.0)
    for k, f in enumerate([D5, Fis5, A5, D6]):
        mische(aus, zupfen(f, 0.8, 0.45), k * 0.08, 0.8)
    return aus


def sound_boese():
    aus = stille(0.9)
    mische(aus, tiefpass(ton(A3, 0.35, "saege", 0.02, 3, 0.03), 0.15), 0.0)
    mische(aus, tiefpass(ton(Fis4 / 2, 0.55, "saege", 0.02, 3, 0.04), 0.15), 0.3)
    return aus


def sound_sprechen():
    aus = stille(0.2)
    mische(aus, ton(880, 0.07, "sinus", 0.005, 40), 0.0, 0.6)
    mische(aus, ton(1175, 0.08, "sinus", 0.005, 40), 0.07, 0.6)
    return aus


def sound_schlafen():
    aus = stille(2.2)
    for k, f in enumerate([D5, A4, Fis4, D4]):
        mische(aus, ton(f, 0.9, "sinus", 0.05, 3), k * 0.35, 0.6)
    return aus


def sound_gong():
    aus = []
    teile = [(110, 1.0), (176, 0.6), (231, 0.45), (297, 0.3), (418, 0.2)]
    for i in range(int(3.5 * RATE)):
        t = i / RATE
        w = sum(a * math.sin(2 * math.pi * f * t + a) * math.exp(-t * (1.2 + f / 300)) for f, a in teile)
        aus.append(w * min(1.0, t / 0.005))
    return aus


def sound_mampf():
    aus = stille(0.9)
    for k in range(3):
        biss = tiefpass([random.uniform(-1, 1) * math.exp(-i / RATE * 25) for i in range(int(0.15 * RATE))], 0.25)
        mische(aus, biss, k * 0.22, 1.0)
        mische(aus, doum(0.15), k * 0.22, 0.6)
    return aus


def sound_fanfare():
    aus = stille(2.0)
    for k, f in enumerate([D4, Fis4, A4]):
        mische(aus, tiefpass(ton(f, 0.25, "saege", 0.02, 2, 0.01), 0.3), k * 0.14, 0.5)
    for f in [D5, Fis5, A5]:
        mische(aus, tiefpass(ton(f, 1.4, "saege", 0.03, 1.5, 0.012), 0.3), 0.45, 0.35)
    return aus


# ---------------- Musik ----------------

ACHTEL = 0.3  # Sekunden (100 Schläge pro Minute)


def musik_dorf():
    # Melodie: (Ton, Länge in Achteln)
    teil_a = [(D4, 2), (Eb4, 1), (Fis4, 1), (G4, 2), (A4, 2), (Bb4, 1), (A4, 1), (G4, 1), (Fis4, 1), (G4, 2), (A4, 2)]
    teil_b = [(D5, 2), (C5, 1), (Bb4, 1), (A4, 2), (G4, 2), (Fis4, 1), (G4, 1), (Fis4, 1), (Eb4, 1), (D4, 4)]
    melodie = teil_a + teil_b + teil_a + teil_b
    achtel_gesamt = sum(l for _, l in melodie)
    dauer = achtel_gesamt * ACHTEL
    aus = stille(dauer + 1.0)

    zeit = 0.0
    for f, laenge in melodie:
        mische(aus, zupfen(f, laenge * ACHTEL + 0.4, 0.5), zeit, 0.55)
        zeit += laenge * ACHTEL

    # Trommel: Maqsum-Rhythmus  D T . T D . T .
    muster = ["D", "T", "", "T", "D", "", "T", ""]
    for k in range(achtel_gesamt):
        schlag = muster[k % 8]
        if schlag == "D":
            mische(aus, doum(), k * ACHTEL, 0.7)
        elif schlag == "T":
            mische(aus, tek(), k * ACHTEL, 0.35)

    # Leiser Brummton (Bordun) auf D
    brumm = [0.12 * (math.sin(2 * math.pi * D3 / 2 * i / RATE) + 0.5 * math.sin(2 * math.pi * A3 / 2 * i / RATE))
             for i in range(int(dauer * RATE))]
    mische(aus, brumm, 0.0)
    return aus[: int(dauer * RATE)]  # exakt passend schneiden, damit die Schleife sauber ist


def musik_gericht():
    dauer = 16.0
    aus = []
    for i in range(int(dauer * RATE)):
        t = i / RATE
        zittern = 0.7 + 0.3 * math.sin(2 * math.pi * 0.25 * t)
        w = 0.35 * math.sin(2 * math.pi * D3 / 2 * t) + 0.25 * math.sin(2 * math.pi * A3 / 2 * t)
        aus.append(w * zittern)
    for k in range(8):  # langsamer, tiefer Herzschlag
        mische(aus, doum(0.5), k * 2.0, 0.9)
        mische(aus, doum(0.4), k * 2.0 + 0.35, 0.5)
    for zeit, f in [(1.0, A4), (5.0, Bb4), (9.0, Fis4), (13.0, Eb4)]:  # einzelne, geheimnisvolle Töne
        mische(aus, zupfen(f, 2.5, 0.3), zeit, 0.45)
    return aus[: int(dauer * RATE)]


def sound_schubs():
    """Wusch + Plumps + 'Uff!'"""
    aus = stille(0.7)
    wusch = [random.uniform(-1, 1) * math.sin(math.pi * i / (0.18 * RATE)) for i in range(int(0.18 * RATE))]
    mische(aus, tiefpass(wusch, 0.15), 0.0, 0.6)
    mische(aus, doum(0.25), 0.12, 1.0)
    uff, phase = [], 0.0
    for i in range(int(0.25 * RATE)):
        t = i / RATE
        phase += 2 * math.pi * (420 - 600 * t) / RATE
        uff.append(math.sin(phase) * math.sin(math.pi * t / 0.25))
    mische(aus, tiefpass(uff, 0.3), 0.15, 0.5)
    return aus


def sound_tor():
    """Schwere Steintore rumpeln auf, dann ein aufsteigender, schimmernder Akkord."""
    dauer = 7.0
    aus = stille(dauer)
    rumpeln = tiefpass([random.uniform(-1, 1) for _ in range(int(2.8 * RATE))], 0.02)
    rumpeln = [w * min(1.0, i / (0.3 * RATE)) * min(1.0, (len(rumpeln) - i) / (0.8 * RATE)) for i, w in enumerate(rumpeln)]
    mische(aus, rumpeln, 0.6, 1.4)
    for k in range(4):
        mische(aus, doum(0.6), 0.7 + k * 0.6, 0.5)
    for k, f in enumerate([D4, Fis4, A4, D5, Fis5, A5, D6]):   # Akkord baut sich von unten auf
        ton_ = ton(f, dauer - 2.2 - k * 0.25, "sinus", 0.6, 0.45, 0.004)
        mische(aus, ton_, 2.0 + k * 0.25, 0.22)
    for k in range(14):   # Glitzern
        mische(aus, zupfen(random.choice([D6, Fis5 * 2, A5 * 2]), 0.6, 0.6), 2.6 + k * 0.28, 0.12)
    return aus


if __name__ == "__main__":
    random.seed(42)  # gleiche Zahl = jedes Mal die gleichen Sounds
    os.makedirs(ORDNER, exist_ok=True)
    speichern("gut", sound_gut())
    speichern("boese", sound_boese())
    speichern("sprechen", sound_sprechen(), 0.6)
    speichern("schlafen", sound_schlafen(), 0.6)
    speichern("gong", sound_gong())
    speichern("mampf", sound_mampf())
    speichern("fanfare", sound_fanfare())
    speichern("musik_dorf", musik_dorf(), 0.7)
    speichern("musik_gericht", musik_gericht(), 0.7)
    speichern("schubs", sound_schubs())
    speichern("tor", sound_tor(), 0.8)
