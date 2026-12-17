"""Erzeugt das Spiel-Icon (icon.png): ein goldenes Ankh vor einer Sonne auf lila Grund.

Aufruf (im Ordner totenreich):   python3 werkzeuge/icon_erzeugen.py

Godot macht daraus beim Bauen das Favicon im Browser und das Symbol für den
iPhone-Homescreen. Ohne Zusatzpakete: jedes Pixel wird ausgerechnet
(mit 4x4 Unterpixeln, damit die Kanten weich werden).
"""

import math
import os
import struct
import zlib

GROESSE = 512
FEIN = 4   # Unterpixel pro Richtung (Kantenglättung)
ZIEL = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "icon.png")

GOLD = (1.0, 0.82, 0.25)
GOLD_HELL = (1.0, 0.93, 0.6)
UMRISS = (0.28, 0.12, 0.02)
LILA_OBEN = (0.36, 0.15, 0.56)
LILA_UNTEN = (0.13, 0.05, 0.24)
RAHMEN = (1.0, 0.78, 0.2)


# ---------- Formen (Koordinaten von 0 bis 1) ----------

def abgerundetes_quadrat(x, y, rand=0.0, radius=0.2):
    lo, hi = rand, 1.0 - rand
    if not (lo <= x <= hi and lo <= y <= hi):
        return False
    r = radius - rand
    cx = min(max(x, lo + r), hi - r)
    cy = min(max(y, lo + r), hi - r)
    return (x - cx) ** 2 + (y - cy) ** 2 <= r * r


def ellipse(x, y, mx, my, rx, ry):
    return ((x - mx) / rx) ** 2 + ((y - my) / ry) ** 2 <= 1.0


def ankh(x, y, dicker=0.0):
    """Das Ankh: Schlaufe oben, Querbalken, nach unten breiter werdender Stamm."""
    e = dicker
    schlaufe = ellipse(x, y, 0.5, 0.29, 0.145 + e, 0.185 + e) and not ellipse(x, y, 0.5, 0.29, 0.07 - e, 0.11 - e)
    balken = 0.23 - e <= x <= 0.77 + e and 0.46 - e <= y <= 0.555 + e
    if 0.45 - e <= y <= 0.885 + e:
        t = (y - 0.45) / 0.435
        halb = 0.05 + 0.035 * max(0.0, min(1.0, t)) + e
        stamm = abs(x - 0.5) <= halb
    else:
        stamm = False
    return schlaufe or balken or stamm


def pixel(x, y):
    """Farbe (r, g, b, a) an einer Stelle."""
    if not abgerundetes_quadrat(x, y):
        return (0.0, 0.0, 0.0, 0.0)
    if not abgerundetes_quadrat(x, y, rand=0.028, radius=0.2):
        return (*RAHMEN, 1.0)
    # Hintergrund: Farbverlauf von oben nach unten
    farbe = [LILA_OBEN[i] + (LILA_UNTEN[i] - LILA_OBEN[i]) * y for i in range(3)]
    # Sonne hinter der Schlaufe, mit weichem Leuchten
    abstand = math.hypot(x - 0.5, y - 0.33)
    leuchten = max(0.0, 1.0 - abstand / 0.42) ** 2 * 0.55
    farbe = [farbe[i] + (1.0 - farbe[i]) * leuchten * (1.0, 0.65, 0.25)[i] for i in range(3)]
    if abstand < 0.25:   # die Sonnenscheibe: innen hell, außen kräftig orange
        t = abstand / 0.25
        innen, aussen = (1.0, 0.78, 0.35), (0.96, 0.45, 0.14)
        farbe = [innen[i] + (aussen[i] - innen[i]) * t for i in range(3)]
    # Ankh mit dunklem Umriss und hellem Glanz links
    if ankh(x, y, dicker=0.028):
        farbe = list(UMRISS)
    if ankh(x, y):
        farbe = list(GOLD_HELL if (x < 0.5 and ankh(x + 0.03, y) and not ankh(x - 0.03, y)) else GOLD)
    return (*farbe, 1.0)


def berechne():
    zeilen = []
    for py in range(GROESSE):
        zeile = bytearray([0])   # PNG-Filter "keiner"
        for px in range(GROESSE):
            summe = [0.0, 0.0, 0.0, 0.0]
            for sy in range(FEIN):
                for sx in range(FEIN):
                    x = (px + (sx + 0.5) / FEIN) / GROESSE
                    y = (py + (sy + 0.5) / FEIN) / GROESSE
                    r, g, b, a = pixel(x, y)
                    summe[0] += r * a
                    summe[1] += g * a
                    summe[2] += b * a
                    summe[3] += a
            n = FEIN * FEIN
            alpha = summe[3] / n
            if alpha > 0:
                farbe = [summe[i] / summe[3] for i in range(3)]
            else:
                farbe = [0.0, 0.0, 0.0]
            zeile += bytes([int(min(1.0, c) * 255 + 0.5) for c in farbe] + [int(alpha * 255 + 0.5)])
        zeilen.append(bytes(zeile))
    return b"".join(zeilen)


def speichere_png(pfad, daten):
    def block(art, inhalt):
        return struct.pack(">I", len(inhalt)) + art + inhalt + struct.pack(">I", zlib.crc32(art + inhalt) & 0xFFFFFFFF)
    kopf = struct.pack(">IIBBBBB", GROESSE, GROESSE, 8, 6, 0, 0, 0)   # 8 Bit, RGBA
    with open(pfad, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + block(b"IHDR", kopf) + block(b"IDAT", zlib.compress(daten, 9)) + block(b"IEND", b""))


if __name__ == "__main__":
    speichere_png(ZIEL, berechne())
    print("gespeichert:", os.path.abspath(ZIEL))
