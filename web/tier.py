"""Das Familien-Tier: lebt hier auf dem Server weiter, auch wenn gerade niemand spielt.

Gehört zu bestenliste_server.py und ist über /bestenliste/tier erreichbar:

  GET  /bestenliste/tier?code=1234   -> kurzer Zustand für die Startseite der Spielekiste
  GET  /bestenliste/tiere?code=1234  -> alle Familien-Tiere für die Tierwiese auf der Startseite
  POST /bestenliste/tier             -> {"code", "name", "tu": "...", ...}: etwas tun, Antwort ist immer der ganze Zustand
                                        (dazu "antwort": was dabei passiert ist)

Die Zeit vergeht erst, wenn jemand nachschaut: lebe() holt dann alles in kleinen Schritten nach.
Gespeichert wird in familientiere.json neben der Bestenliste.
"""

import json
import os
import random
import secrets
import time
from datetime import datetime, timedelta

try:
    from zoneinfo import ZoneInfo
    HIER = ZoneInfo("Europe/Berlin")
except Exception:   # ohne Zeitzonen-Daten gilt die Uhr des Servers
    HIER = None

# ================================================================
#  HIER DARFST DU AUSPROBIEREN!  (alles pro Stunde, Werte gehen von 0 bis 100)
# ================================================================
HUNGER = 4.8               # so viel satter Bauch geht pro Stunde weg, wenn es wach ist
LANGEWEILE = 2.5
SCHMUTZ = 2.4
MUEDE = 5.5
ERHOLUNG = 11.0            # so schnell wird es im Schlaf wieder munter
BETTZEIT = 20.5            # 20:30 Uhr
AUFSTEHEN = 7.0
GROLL_BIS_AUSZUG = 100.0   # so beleidigt muss es sein, bis es ins Zelt zieht
TAGE_IM_ZELT = 7.0         # wenn so lange NIEMAND kommt, stirbt es
STUFEN = [("baby", 0.0), ("kind", 0.6), ("teenie", 3.0), ("gross", 6.0)]   # ab wie vielen Tagen
URLAUB_TAGE = 21

# satt, laune, gesund, verdauung
ESSEN = {
    "apfel": (16, 3, 5, 14), "moehre": (13, 1, 6, 12), "brokkoli": (15, -1, 8, 16), "nudeln": (30, 5, 1, 24),
    "pizza": (34, 9, -3, 30), "fisch": (26, 3, 4, 22), "eis": (9, 13, -4, 10), "keks": (11, 9, -3, 10),
}

# Was man sich mit Familien-Talern kaufen kann (jeder Pflegepunkt ist ein Taler für alle): Platz -> {Sache: Preis}
LADEN = {
    "kopf": {"schleife": 20, "partyhut": 30, "wollmuetze": 40, "blumenkranz": 50, "piratenhut": 80, "zauberhut": 100, "krone": 200},
    "gesicht": {"brille": 25, "sonnenbrille": 50, "schnurrbart": 60, "herzbrille": 80, "augenklappe": 70},
    "hals": {"schal": 25, "fliege": 40, "perlenkette": 60, "medaille": 90, "superumhang": 150},
    "tapete": {"streifen": 0, "punkte": 20, "wolken": 40, "dschungel": 60, "weltraum": 100, "unterwasser": 100},
    "boden": {"holz": 0, "karo": 20, "wiese": 40, "wolke": 60, "regenbogen": 90},
}
# ================================================================

SCHRITT = 300              # Sekunden pro Lebensschritt
WERTE = ("satt", "laune", "sauber", "energie", "gesund")
SPIELE = {"fangen": 400, "huepfen": 400, "singen": 60}   # höchstes glaubhaftes Ergebnis
STILE = ("fuettern", "spielen", "putzen", "kuscheln")
MAX_TIERE = 500

tiere: dict = {}
_ordner = "."
_geladen = False
_gespeichert = 0.0
_neue: dict[str, list] = {}
_da: dict[str, dict] = {}          # Code -> {Name: zuletzt gesehen}
_tempo = float(os.environ.get("TIER_TEMPO", "1"))   # nur zum Ausprobieren: 3600 = eine Stunde pro Sekunde
_versatz = float(os.environ.get("TIER_VERSATZ", "0")) * 3600   # nur zum Ausprobieren: um so viele Stunden vorgehen
_start = time.time()


def jetzt() -> float:
    echt = time.time() + _versatz
    return echt if _tempo == 1 else _start + (echt - _start) * _tempo


def oertlich(t: float) -> datetime:
    return datetime.fromtimestamp(t, HIER)


def stunde(t: float) -> float:
    d = oertlich(t)
    return d.hour + d.minute / 60


def nacht(t: float) -> bool:
    return stunde(t) >= BETTZEIT or stunde(t) < AUFSTEHEN


def woche(t: float) -> str:
    j, w, _ = oertlich(t).isocalendar()
    return f"{j}-{w:02d}"


def klemme(x: float) -> float:
    return min(max(x, 0.0), 100.0)


def zahl(wert, von: float, bis: float) -> float:
    """Eine Zahl vom Spiel, sicher eingegrenzt (auch wenn jemand Unsinn schickt)"""
    x = float(wert)
    if x != x:   # "nan"
        raise ValueError("Zahl")
    return min(max(x, von), bis)


def name_ok(wert, laenge=12) -> str:
    return "".join(z for z in str(wert or "").strip() if z.isprintable())[:laenge].strip()


# ---------- Laden und Speichern ----------

def lade(ordner: str) -> None:
    global tiere, _ordner, _geladen
    if _geladen:
        return
    _ordner, _geladen = ordner, True
    pfad = os.path.join(ordner, "familientiere.json")
    try:
        with open(pfad, encoding="utf-8") as f:
            tiere = json.load(f)
    except FileNotFoundError:
        tiere = {}
    except ValueError:   # kaputte Datei nie überschreiben, sondern aufheben
        os.replace(pfad, pfad + ".kaputt")
        tiere = {}


def speichere() -> None:
    global _gespeichert
    pfad = os.path.join(_ordner, "familientiere.json")
    with open(pfad + ".neu", "w", encoding="utf-8") as f:
        json.dump(tiere, f, ensure_ascii=False)
    os.replace(pfad + ".neu", pfad)
    _gespeichert = time.time()


# ---------- Geburt ----------

def neues_ei(tiername: str, farbe: int, t: float) -> dict:
    essen = list(ESSEN)
    random.shuffle(essen)
    return {"name": tiername, "farbe": farbe, "gelegt": t, "zuletzt": t, "geschluepft": 0, "ort": "ei", "waerme": 0.0,
            "stufe": "ei", "form": "", "satt": 70.0, "laune": 70.0, "sauber": 100.0, "energie": 90.0, "gesund": 100.0,
            "haufen": [], "haufen_nr": 0, "verdauung": 20.0, "licht": True, "schlaeft": False, "krank": False, "groll": 0.0,
            "liebling": essen[0], "muster": "", "hasst": next(e for e in essen[1:] if e not in ("eis", "pizza")), "entdeckt": [],
            "stil": {s: 0.0 for s in STILE}, "wohl": 60.0, "auszuege": 0, "reue": 0.0, "reue_wer": {}, "weg_seit": 0, "tot_seit": 0,
            "urlaub_bis": 0, "liebe": {}}


def anlegen(tiername: str, farbe: int, wer: str, t: float) -> str:
    aufraeumen(t)
    if len(tiere) >= MAX_TIERE:
        raise ValueError("Gerade gibt es zu viele Tiere.")
    code = next(c for c in iter(lambda: f"{random.randint(1000, 9999)}", None) if c not in tiere)
    tiere[code] = {"tier": neues_ei(tiername, farbe, t), "pflege": {}, "familie": "", "taler": 0, "besitz": [], "an": {}, "bilder": {}, "sprueche": [], "lied": [],
                   "tagebuch": [], "ereignisse": [], "nr": 0, "rekorde": {}, "ahnen": [], "besuch": t}
    notiere(tiere[code], t, wer, "ei", f"{wer} hat ein Ei gefunden")
    return code


def aufraeumen(t: float) -> None:
    """Vergessene Eier (2 Wochen) und längst verstorbene Tiere ohne Besuch (ein halbes Jahr) kommen weg."""
    for code in list(tiere):
        f = tiere[code]
        lange = (t - f["besuch"]) / 86400
        if (f["tier"]["ort"] == "ei" and not f["ahnen"] and lange > 14) or (f["tier"]["ort"] == "himmel" and lange > 180):
            del tiere[code]


def notiere(f: dict, t: float, wer: str, art: str, text: str, **mehr) -> None:
    """Ins Tagebuch. Dasselbe mehrmals hintereinander wird zu einem Eintrag ("3 mal")."""
    buch = f["tagebuch"]
    if buch and buch[0]["art"] == art and buch[0]["wer"] == wer and t - buch[0]["zeit"] < 3600 and buch[0]["text"] == text:
        buch[0]["mal"] = buch[0].get("mal", 1) + 1
        buch[0]["zeit"] = int(t)
        return
    buch.insert(0, {"zeit": int(t), "wer": wer, "art": art, "text": text, **mehr})
    del buch[60:]


def ereignis(f: dict, t: float, wer: str, art: str, **mehr) -> None:
    """Damit die anderen, die gerade auch da sind, sehen, was passiert"""
    f["nr"] += 1
    f["ereignisse"].append({"nr": f["nr"], "zeit": int(t), "wer": wer, "art": art, **mehr})
    del f["ereignisse"][:-15]


# ---------- Das Leben ----------

def alter_tage(k: dict, t: float) -> float:
    ende = k["tot_seit"] or t
    return max(ende - k["geschluepft"], 0) / 86400 if k["geschluepft"] else 0.0


def erwachsene_form(k: dict) -> str:
    """Wie es gepflegt wurde, bestimmt, was aus ihm wird"""
    if k["auszuege"] >= 2 or k["wohl"] < 24:
        return "zottel"
    summe = sum(k["stil"].values()) or 1.0
    bester = max(STILE, key=lambda s: k["stil"][s])
    if k["stil"][bester] / summe < 0.36 and k["wohl"] > 55:
        return "stern"
    return {"fuettern": "moppel", "spielen": "flitzer", "putzen": "glanz", "kuscheln": "knuddel"}[bester]


def wachse(f: dict, t: float) -> None:
    k = f["tier"]
    alter = alter_tage(k, t)
    neu = [s for s, ab in STUFEN if alter >= ab][-1]
    if neu != k["stufe"] and k["ort"] == "da" and not k["schlaeft"]:
        k["stufe"] = neu
        if neu == "gross":
            k["form"] = erwachsene_form(k)
        notiere(f, t, "", "gewachsen", {"kind": f"{k['name']} ist jetzt ein Kind", "teenie": f"{k['name']} ist jetzt ein Teenager",
                                        "gross": f"{k['name']} ist erwachsen"}.get(neu, ""))
        ereignis(f, t, "", "gewachsen", stufe=neu, form=k["form"])


def ein_schritt(f: dict, t: float, h: float) -> None:
    """Ein kleines Stück Leben: h Stunden bis zum Zeitpunkt t"""
    k = f["tier"]
    if k["ort"] == "ei":
        k["waerme"] = max(k["waerme"] - 2.0 * h, 0.0)
        return
    if k["ort"] == "himmel":
        return
    if k["urlaub_bis"] > t:   # Oma passt auf: nichts wird schlechter
        for w in WERTE:
            k[w] = max(k[w], 70.0)
        k["groll"], k["krank"], k["haufen"] = 0.0, False, []
        k["schlaeft"] = nacht(t)
        return
    if k["ort"] == "garten":
        k["schlaeft"] = nacht(t)
        k["gesund"] -= 100.0 / (TAGE_IM_ZELT * 24) * h
        k["satt"], k["laune"] = max(k["satt"] - 2 * h, 5.0), max(k["laune"] - 2 * h, 5.0)
        k["reue"] = max(k["reue"] - 0.8 * h, 0.0)
        if k["gesund"] <= 0:
            stirb(f, t)
        return

    # Schlafen: nachts, oder tagsüber vor Erschöpfung
    frisch = t - k["geschluepft"] < 2 * 3600 and k["licht"] and k["energie"] > 6   # gerade geschlüpft: viel zu aufgeregt, auch nachts
    if frisch:
        k["schlaeft"] = False
    elif nacht(t):
        k["nickerchen"] = False
        k["schlaeft"] = True if k["energie"] < 97 or k["schlaeft"] else k["schlaeft"]
    elif k["schlaeft"] and k.get("nickerchen"):   # Mittagsschlaf: bis es ausgeruht ist oder jemand Licht macht
        if k["energie"] >= 92 or k["licht"]:
            k["schlaeft"], k["licht"], k["nickerchen"] = False, True, False
    elif k["schlaeft"] and (k["energie"] >= 60 if stunde(t) > 9 else k["energie"] >= 45 or stunde(t) > 8.5):
        k["schlaeft"], k["licht"] = False, True
    elif k["energie"] < 6:
        k["schlaeft"] = True

    haufen = len(k["haufen"])
    if k["schlaeft"]:
        k["energie"] += ERHOLUNG * (0.45 if k["licht"] else 1.0) * (2.5 if k.get("nickerchen") and not nacht(t) else 1.0) * h
        k["satt"] -= HUNGER * 0.3 * h
        k["laune"] -= (1.5 if k["licht"] and nacht(t) else 0.0) * h
        k["sauber"] -= SCHMUTZ * 0.2 * h
    else:
        klein = 1.35 if k["stufe"] == "baby" else 1.0
        k["energie"] -= MUEDE * h
        k["satt"] -= HUNGER * klein * h
        k["laune"] -= (LANGEWEILE * klein + haufen * 0.5 + (2.0 if k["krank"] else 0.0)) * h
        k["sauber"] -= (SCHMUTZ + haufen * 1.2) * h
        k["verdauung"] += 3.0 * h
        if k["verdauung"] >= 60 and haufen < 6:
            k["verdauung"] -= 60
            k["haufen_nr"] += 1
            k["haufen"].append({"nr": k["haufen_nr"], "x": round(random.uniform(-1, 1), 2), "zeit": int(t)})

    # Gesundheit
    schlecht = (3.5 if k["satt"] < 12 else 0) + (2.5 if k["sauber"] < 15 else 0) + (1.5 if haufen >= 4 else 0) + (1.0 if k["krank"] else 0)
    if schlecht:
        k["gesund"] -= schlecht * h
    elif k["satt"] > 35 and k["sauber"] > 35:
        k["gesund"] += 2.0 * h
    if k["gesund"] < 35 and not k["krank"]:
        k["krank"] = True
        notiere(f, t, "", "krank", f"{k['name']} ist krank geworden")
    k["gesund"] = max(k["gesund"], 8.0)   # zu Hause stirbt es nie

    for w in WERTE:
        k[w] = klemme(k[w])
    k["wohl"] += (min(k["satt"], k["laune"], k["sauber"]) - k["wohl"]) * min(h / 48.0, 1.0)

    # Beleidigt sein sammelt sich an, wenn es lange schlecht läuft
    aerger = (1.7 if k["satt"] < 12 else 0) + (1.4 if k["laune"] < 12 else 0) + (0.8 if k["sauber"] < 12 else 0) + (0.8 if k["krank"] else 0)
    k["groll"] = klemme(k["groll"] + (aerger * (0.4 if k["schlaeft"] else 1.0) if aerger else -5.0) * h)
    if k["groll"] >= GROLL_BIS_AUSZUG and not k["schlaeft"]:
        zieh_aus(f, t)
    else:
        wachse(f, t)


def zieh_aus(f: dict, t: float) -> None:
    k = f["tier"]
    grund = "hunger" if k["satt"] < 12 else ("langweilig" if k["laune"] < 12 else "schmutzig")
    k.update(ort="garten", weg_seit=t, reue=0.0, reue_wer={}, grund=grund, haufen=[], licht=True, krank=False, gesund=max(k["gesund"], 85.0), groll=0.0)
    k["auszuege"] += 1
    notiere(f, t, "", "auszug", f"{k['name']} ist beleidigt ins Zelt gezogen")
    ereignis(f, t, "", "auszug")


def stirb(f: dict, t: float) -> None:
    k = f["tier"]
    k.update(ort="himmel", tot_seit=t, gesund=0.0, schlaeft=False)
    f["ahnen"].insert(0, {"name": k["name"], "farbe": k["farbe"], "stufe": k["stufe"], "form": k["form"], "muster": k["muster"],
                         "tage": round(alter_tage(k, t), 1), "tot": int(t)})
    del f["ahnen"][20:]
    notiere(f, t, "", "himmel", f"{k['name']} ist gestorben")
    ereignis(f, t, "", "himmel")


def lebe(f: dict, t: float) -> None:
    k = f["tier"]
    t = max(t, k["zuletzt"])
    if t - k["zuletzt"] > 60 * 86400:
        k["zuletzt"] = t - 60 * 86400
    while k["zuletzt"] < t:
        bis = min(k["zuletzt"] + SCHRITT, t)
        ein_schritt(f, bis, (bis - k["zuletzt"]) / 3600)
        k["zuletzt"] = bis


# ---------- Was man tun kann ----------

def punkte(f: dict, wer: str, wie_viele: float, stil: str, t: float) -> int:
    """Pflegepunkte für die Bestenliste (höchstens 120 pro Tag, damit Dauertippen nichts bringt)"""
    k = f["tier"]
    if stil in k["stil"]:
        k["stil"][stil] += wie_viele * (0.55 if stil == "fuettern" else 1.0)   # essen muss es sowieso
    if wie_viele > 0:
        k["liebe"][wer] = min(k["liebe"].get(wer, 0.0) * 0.98 + wie_viele, 500.0)
    p = f["pflege"].setdefault(wer, {"woche": "", "punkte": 0, "tag": "", "heute": 0, "immer": 0})
    if p["woche"] != woche(t):
        p["woche"], p["punkte"] = woche(t), 0
    tag = oertlich(t).date().isoformat()
    if p["tag"] != tag:
        p["tag"], p["heute"] = tag, 0
    dazu = max(min(int(round(wie_viele)), 120 - p["heute"]), 0)
    p["heute"] += dazu
    p["punkte"] += dazu
    p["immer"] += dazu
    f["taler"] += dazu
    return dazu


def tu_waermen(f, wer, d, t):
    k = f["tier"]
    if k["ort"] != "ei":
        return {"art": "nix"}
    k["waerme"] += zahl(d.get("wieviel", 1), 0, 12) * 1.4
    if k["waerme"] < 100:
        ereignis(f, t, wer, "waermen")
        return {"art": "warm"}
    k.update(ort="da", stufe="baby", geschluepft=t, zuletzt=t, schlaeft=False, satt=45.0, laune=70.0, energie=80.0, licht=True)
    notiere(f, t, wer, "schluepfen", f"{k['name']} ist geschlüpft")
    ereignis(f, t, wer, "schluepfen")
    return {"art": "schluepfen", "punkte": punkte(f, wer, 10, "", t)}


def tu_fuettern(f, wer, d, t):
    k, was = f["tier"], str(d.get("was"))
    if was not in ESSEN:
        raise ValueError("Essen")
    if k["schlaeft"]:
        return {"art": "schlaeft"}
    if k["satt"] > 93:
        return {"art": "platzt"}
    satt, laune, gesund, verdauung = ESSEN[was]
    vorher, wie = k["satt"], "lecker"
    if was == k["liebling"]:
        laune, wie = laune + 12, "liebling"
    elif was == k["hasst"]:
        satt, laune, wie = satt * 0.4, -6, "baeh"
    if wie != "lecker" and was not in k["entdeckt"]:
        k["entdeckt"].append(was)
    k["satt"], k["laune"], k["gesund"] = klemme(k["satt"] + satt), klemme(k["laune"] + laune), klemme(k["gesund"] + gesund)
    k["verdauung"] += verdauung
    notiere(f, t, wer, "fuettern", f"{wer} hat {k['name']} gefüttert")
    ereignis(f, t, wer, "fuettern", was=was, wie=wie)
    return {"art": wie, "was": was, "punkte": punkte(f, wer, max(k["satt"] - vorher, 0) / 4, "fuettern", t)}


def tu_kuscheln(f, wer, d, t):
    k = f["tier"]
    if k["schlaeft"]:
        return {"art": "schlaeft"}
    plus = 8.0 if k["laune"] < 50 else (5.0 if k["laune"] < 80 else 2.0)
    vorher = k["laune"]
    k["laune"] = klemme(k["laune"] + plus)
    k["groll"] = klemme(k["groll"] - 6)
    notiere(f, t, wer, "kuscheln", f"{wer} hat mit {k['name']} gekuschelt")
    ereignis(f, t, wer, "kuscheln")
    return {"art": "schnurr", "punkte": punkte(f, wer, (k["laune"] - vorher) / 2.5, "kuscheln", t)}


def tu_putzen(f, wer, d, t):
    k, nr = f["tier"], int(d.get("nr", 0))
    da = [h for h in k["haufen"] if h["nr"] == nr]
    if not da:
        return {"art": "nix"}
    k["haufen"].remove(da[0])
    k["sauber"] = klemme(k["sauber"] + 4)
    notiere(f, t, wer, "putzen", f"{wer} hat ein Häufchen weggemacht")
    ereignis(f, t, wer, "putzen", haufen=nr)
    return {"art": "sauber", "punkte": punkte(f, wer, 4, "putzen", t)}


def tu_waschen(f, wer, d, t):
    k = f["tier"]
    if k["schlaeft"]:
        return {"art": "schlaeft"}
    vorher, k["sauber"] = k["sauber"], 100.0
    if k["liebling"] in ("eis", "keks"):   # manche sind wasserscheu
        k["laune"] = klemme(k["laune"] - 2)
    notiere(f, t, wer, "waschen", f"{wer} hat {k['name']} gebadet")
    ereignis(f, t, wer, "waschen")
    return {"art": "blitzblank", "punkte": punkte(f, wer, (100 - vorher) / 7, "putzen", t)}


def tu_licht(f, wer, d, t):
    k = f["tier"]
    k["licht"] = bool(d.get("an"))
    dazu, wie = 0, "licht"
    if not nacht(t):   # tagsüber: Mittagsschlaf, wenn es müde genug ist
        if k["licht"] and k["schlaeft"]:
            k["schlaeft"], k["nickerchen"], wie = False, False, "wach"
        elif not k["licht"] and not k["schlaeft"]:
            if k["energie"] >= 75:
                k["licht"] = True
                return {"art": "nicht_muede"}
            k["schlaeft"], k["nickerchen"], wie = True, True, "nickerchen"
            tag = oertlich(t).date().isoformat()
            if k.get("nickerchen_tag") != tag:
                k["nickerchen_tag"] = tag
                dazu = punkte(f, wer, 3, "kuscheln", t)
            notiere(f, t, wer, "licht", f"{wer} hat {k['name']} zum Mittagsschlaf hingelegt")
    if not k["licht"] and nacht(t) and k.get("licht_tag") != (tag := oertlich(t - 7 * 3600).date().isoformat()):
        k["licht_tag"] = tag   # Gute-Nacht-Punkte gibt es einmal pro Nacht
        k["schlaeft"] = True
        dazu = punkte(f, wer, 5, "kuscheln", t)
        notiere(f, t, wer, "licht", f"{wer} hat Gute Nacht gesagt")
    ereignis(f, t, wer, "licht", an=k["licht"])
    return {"art": wie, "punkte": dazu}


def tu_wecken(f, wer, d, t):
    k = f["tier"]
    if not k["schlaeft"]:
        return {"art": "nix"}
    k["laune"] = klemme(k["laune"] - 6)
    if nacht(t) or k["energie"] < 30:   # dreht sich grummelnd um und schläft weiter
        ereignis(f, t, wer, "grummel")
        return {"art": "grummel"}
    k["schlaeft"], k["licht"], k["nickerchen"] = False, True, False
    ereignis(f, t, wer, "wecken")
    return {"art": "wach"}


def tu_medizin(f, wer, d, t):
    k = f["tier"]
    if not k["krank"]:
        return {"art": "gesund"}
    k["gesund"] = klemme(k["gesund"] + 22)
    fertig = k["gesund"] >= 60
    if fertig:
        k["krank"] = False
        k["laune"] = klemme(k["laune"] + 10)
        notiere(f, t, wer, "medizin", f"{wer} hat {k['name']} gesund gepflegt")
    ereignis(f, t, wer, "medizin", geheilt=fertig)
    return {"art": "geheilt" if fertig else "medizin", "punkte": punkte(f, wer, 7, "kuscheln", t)}


def tu_gespielt(f, wer, d, t):
    k, spiel, erreicht = f["tier"], str(d.get("spiel")), int(d.get("punkte", 0))
    if spiel not in SPIELE or not 0 <= erreicht <= SPIELE[spiel]:
        raise ValueError("Spiel")
    if k["schlaeft"] or k["energie"] < 8:
        return {"art": "muede"}
    gut = min(erreicht / {"fangen": 60, "huepfen": 40, "singen": 8}[spiel], 1.0)
    vorher = k["laune"]
    k["laune"] = klemme(k["laune"] + 10 + 14 * gut)
    k["energie"] = klemme(k["energie"] - 6)
    k["satt"] = klemme(k["satt"] - 3)
    k["groll"] = klemme(k["groll"] - 10)
    alt = f["rekorde"].get(spiel)
    rekord = erreicht > (alt["punkte"] if alt else 0)
    if rekord:
        f["rekorde"][spiel] = {"name": wer, "punkte": erreicht}
        if alt:
            notiere(f, t, wer, "rekord", f"{wer} hat einen neuen Rekord: {erreicht}")
    notiere(f, t, wer, "spielen", f"{wer} hat mit {k['name']} gespielt")
    ereignis(f, t, wer, "spielen", spiel=spiel)
    return {"art": "gespielt", "rekord": rekord, "vorher": alt, "punkte": punkte(f, wer, 3 + (k["laune"] - vorher) / 3, "spielen", t)}


def tu_entschuldigen(f, wer, d, t):
    """Im Garten: Blume, Lied, etwas zu essen oder ein Brief. Jede Art zählt pro Person alle drei Stunden voll."""
    k, wie = f["tier"], str(d.get("wie"))
    if k["ort"] != "garten":
        return {"art": "nix"}
    wert, art = {"blume": 20, "lied": 26, "essen": 20, "brief": 18}.get(wie, 0), "naja"
    if not wert:
        raise ValueError("wie")
    if wie == "essen":
        was = str(d.get("was"))
        if was not in ESSEN:
            raise ValueError("Essen")
        wert = {k["liebling"]: 34, k["hasst"]: 4}.get(was, 20)
        k["satt"] = klemme(k["satt"] + ESSEN[was][0])
    if wie == "lied":
        wert = 8 + 22 * zahl(d.get("gut", 0), 0, 1)
    if wie == "brief":
        brief = name_ok(d.get("text"), 120)
        klein = brief.casefold()
        wert = 6 + min(len(brief) / 5, 12) + (14 if any(w in klein for w in ("entschuldig", "leid", "sorry", "verzeih", "vermiss", "lieb")) else 0) \
            + (6 if k["name"].casefold() in klein else 0)
        notiere(f, t, wer, "brief", f"{wer}: „{brief}“")
    schluessel = f"{wer}/{wie}"
    if t - k["reue_wer"].get(schluessel, 0) < 3 * 3600:
        wert *= 0.2
        art = "schon"
    elif wert >= 18:
        art = "geruehrt"
    k["reue_wer"][schluessel] = t
    k["reue"] = min(k["reue"] + wert, 100.0)
    k["gesund"] = klemme(k["gesund"] + wert * 0.8)
    ereignis(f, t, wer, "entschuldigen", wie=wie)
    dazu = punkte(f, wer, 5 if art != "schon" else 0, "kuscheln", t)
    if k["reue"] < 100:
        return {"art": art, "punkte": dazu}
    k.update(ort="da", weg_seit=0, groll=0.0, reue=0.0, reue_wer={}, krank=False, schlaeft=False, licht=True)
    for w, mindestens in (("satt", 45), ("laune", 80), ("sauber", 55), ("energie", 50), ("gesund", 70)):
        k[w] = max(k[w], float(mindestens))
    notiere(f, t, wer, "zurueck", f"{k['name']} ist wieder nach Hause gekommen")
    ereignis(f, t, wer, "zurueck")
    return {"art": "zurueck", "punkte": dazu + punkte(f, wer, 10, "kuscheln", t)}


def tu_urlaub(f, wer, d, t):
    k, tage = f["tier"], int(d.get("tage", 0))
    if k["ort"] != "da" or not 0 <= tage <= URLAUB_TAGE:
        return {"art": "nix"}
    k["urlaub_bis"] = t + tage * 86400 if tage else 0
    notiere(f, t, wer, "urlaub", f"{k['name']} ist für {tage} Tage bei Oma" if tage else f"{wer} hat {k['name']} bei Oma abgeholt")
    ereignis(f, t, wer, "urlaub" if tage else "abgeholt")
    return {"art": "urlaub" if tage else "abgeholt"}


def tu_neues_ei(f, wer, d, t):
    if f["tier"]["ort"] != "himmel":
        return {"art": "nix"}
    tiername = name_ok(d.get("tiername"))
    if not tiername:
        raise ValueError("Name")
    f["tier"] = neues_ei(tiername, int(d.get("farbe", 0)) % 10, t)
    notiere(f, t, wer, "ei", f"{wer} hat ein neues Ei gefunden")
    ereignis(f, t, wer, "ei")
    return {"art": "ei"}


# ---------- Euer Tier, euer Zuhause: malen, einrichten, beibringen ----------

def pixel(wert) -> str:
    """Ein gemaltes Bild: 16 x 16 Zeichen, "." ist leer, "a" bis "p" sind die Farben"""
    bild = str(wert or "")
    if bild and (len(bild) != 256 or any(z not in ".abcdefghijklmnop" for z in bild)):
        raise ValueError("Bild")
    return "" if set(bild) <= {"."} else bild


def tu_muster(f, wer, d, t):
    f["tier"]["muster"] = pixel(d.get("bild"))
    notiere(f, t, wer, "malen", f"{wer} hat {f['tier']['name']} neu angemalt")
    ereignis(f, t, wer, "muster")
    return {"art": "schick"}


def tu_bild(f, wer, d, t):
    platz, bild = int(d.get("platz", 0)), pixel(d.get("bild"))
    if not 0 <= platz <= 2:
        raise ValueError("Platz")
    if bild:
        f["bilder"][str(platz)] = {"von": wer, "bild": bild}
        notiere(f, t, wer, "malen", f"{wer} hat ein Bild aufgehängt")
    else:
        f["bilder"].pop(str(platz), None)
    ereignis(f, t, wer, "zimmer")
    return {"art": "schick"}


def tu_spruch(f, wer, d, t):
    if "weg" in d:
        f["sprueche"] = [s for s in f["sprueche"] if s["text"] != str(d["weg"])]
        return {"art": "vergessen"}
    text = name_ok(d.get("text"), 46)
    if not text or len(f["sprueche"]) >= 12:
        return {"art": "voll" if text else "nix"}
    if all(s["text"] != text for s in f["sprueche"]):
        f["sprueche"].append({"von": wer, "text": text})
        notiere(f, t, wer, "spruch", f"{wer} hat {f['tier']['name']} etwas beigebracht")
    ereignis(f, t, wer, "spruch", text=text)
    return {"art": "gelernt"}


def tu_lied(f, wer, d, t):
    noten = d.get("noten")
    if not isinstance(noten, list) or len(noten) > 12:
        raise ValueError("Lied")
    f["lied"] = [min(max(int(n), -1), 7) for n in noten]   # -1 ist eine Pause
    notiere(f, t, wer, "lied", f"{wer} hat ein Familienlied komponiert")
    ereignis(f, t, wer, "lied")
    return {"art": "gelernt"}


def tu_familie(f, wer, d, t):
    if "familie" in d:
        f["familie"] = name_ok(d["familie"], 16)
    neu, alt = name_ok(d.get("tiername")), f["tier"]["name"]
    if neu and neu != alt and f["tier"]["ort"] != "himmel":   # umbenennen
        f["tier"]["name"] = neu
        notiere(f, t, wer, "name", f"{alt} heißt jetzt {neu}")
        ereignis(f, t, wer, "name", text=neu)
    return {"art": "ok"}


def tu_anziehen(f, wer, d, t):
    """Etwas kaufen (wenn es noch keiner hat) und gleich anziehen oder aufbauen. was = "" zieht aus."""
    platz, was = str(d.get("platz")), str(d.get("was", ""))
    if platz not in LADEN or (was and was not in LADEN[platz]):
        raise ValueError("Laden")
    neu = False
    if was and LADEN[platz][was] and was not in f["besitz"]:
        if f["taler"] < LADEN[platz][was]:
            return {"art": "zu_teuer"}
        f["taler"] -= LADEN[platz][was]
        f["besitz"].append(was)
        neu = True
        notiere(f, t, wer, "kaufen", f"{wer} hat etwas Neues gekauft")
    f["an"][platz] = was
    ereignis(f, t, wer, "anziehen", neu=neu)
    return {"art": "gekauft" if neu else "schick"}


TATEN = {"muster": tu_muster, "bild": tu_bild, "spruch": tu_spruch, "lied": tu_lied, "familie": tu_familie, "anziehen": tu_anziehen,
         "waermen": tu_waermen, "fuettern": tu_fuettern, "kuscheln": tu_kuscheln, "putzen": tu_putzen, "waschen": tu_waschen,
         "licht": tu_licht, "wecken": tu_wecken, "medizin": tu_medizin, "gespielt": tu_gespielt, "entschuldigen": tu_entschuldigen,
         "urlaub": tu_urlaub, "neues_ei": tu_neues_ei}
NUR_ZU_HAUSE = {"fuettern", "kuscheln", "putzen", "waschen", "licht", "wecken", "medizin", "gespielt"}


# ---------- Antworten ----------

def satz(k: dict, t: float) -> str:
    """Wie es ihm geht, in einem Satz (für die Startseite der Spielekiste)"""
    n = k["name"]
    if k["ort"] == "ei":
        return f"{n} ist noch ein Ei. Wärm es auf!"
    if k["ort"] == "himmel":
        return f"{n} ist jetzt ein Stern"
    if k["urlaub_bis"] > t:
        return f"{n} macht Urlaub bei Oma"
    if k["ort"] == "garten":
        return f"{n} geht es im Zelt gar nicht gut!" if k["gesund"] < 40 else f"{n} ist beleidigt ausgezogen!"
    if k["krank"]:
        return f"{n} ist krank und braucht Medizin"
    if k["schlaeft"]:
        return f"{n} schläft"
    if k["satt"] < 30:
        return f"{n} hat Hunger!"
    if k["haufen"]:
        return f"{n} hat einen Haufen gemacht" if len(k["haufen"]) == 1 else f"Bei {n} liegen {len(k['haufen'])} Haufen!"
    if k["sauber"] < 30:
        return f"{n} muffelt. Ab in die Wanne!"
    if k["laune"] < 35:
        return f"{n} ist langweilig"
    return f"{n} geht es prima" if k["laune"] > 60 else f"{n} freut sich auf euch"


def braucht_hilfe(k: dict, t: float) -> bool:
    return k["ort"] == "garten" or (k["ort"] == "da" and k["urlaub_bis"] <= t and not k["schlaeft"]
                                    and (k["krank"] or min(k["satt"], k["sauber"]) < 30 or k["laune"] < 35 or bool(k["haufen"])))


def zustand(code: str, t: float) -> dict:
    f, k = tiere[code], tiere[code]["tier"]
    z = {s: k[s] for s in ("name", "farbe", "ort", "stufe", "form", "licht", "schlaeft", "krank", "haufen", "auszuege", "entdeckt", "muster")}
    z.update({w: round(k[w], 1) for w in WERTE + ("groll", "reue", "waerme")})
    z["alter"] = round(alter_tage(k, t), 3)
    z["grund"] = k.get("grund", "")
    z["liebling"] = k["liebling"] if k["liebling"] in k["entdeckt"] else ""
    z["hasst"] = k["hasst"] if k["hasst"] in k["entdeckt"] else ""
    z["urlaub"] = max(k["urlaub_bis"] - t, 0) / 86400
    z["weg_tage"] = (t - k["weg_seit"]) / 86400 if k["ort"] == "garten" else 0
    z["freund"] = max(k["liebe"], key=k["liebe"].get) if k["liebe"] else ""
    z["satz"] = satz(k, t)
    diese = woche(t)
    pflege = sorted(({"name": n, "punkte": p["punkte"] if p["woche"] == diese else 0, "immer": p["immer"]} for n, p in f["pflege"].items()),
                    key=lambda p: (p["punkte"], p["immer"]), reverse=True)
    da = [n for n, wann in _da.get(code, {}).items() if time.time() - wann < 12]
    return {"code": code, "tier": z, "stunde": round(stunde(t), 2), "nacht": nacht(t), "da": da, "pflege": pflege[:12],
            "tagebuch": [dict(e, vor=int(t - e["zeit"])) for e in f["tagebuch"][:30]],
            "familie": f["familie"], "taler": f["taler"], "besitz": f["besitz"], "an": f["an"], "bilder": f["bilder"],
            "sprueche": f["sprueche"], "lied": f["lied"], "ereignisse": f["ereignisse"], "rekorde": f["rekorde"], "ahnen": f["ahnen"]}


def aelteste(t: float) -> list:
    """Die ältesten Tiere aller Familien (lebende und Sterne)"""
    alle = []
    for f in tiere.values():
        k = f["tier"]
        if k["ort"] not in ("ei", "himmel"):
            alle.append({"name": k["name"], "tage": round(alter_tage(k, t), 1), "farbe": k["farbe"], "stufe": k["stufe"], "form": k["form"], "muster": k["muster"], "lebt": True})
        alle += [dict(a, lebt=False) for a in f["ahnen"]]
    return sorted(alle, key=lambda a: a["tage"], reverse=True)[:10]


def kurz(code: str) -> dict:
    """Für die Karte auf der Startseite"""
    if code not in tiere:
        return {"fehler": "unbekannt"}
    t = jetzt()
    lebe(tiere[code], t)
    k = tiere[code]["tier"]
    return {"name": k["name"], "satz": satz(k, t), "hilfe": braucht_hilfe(k, t)}


# ---------- Der Ausweis: Wer den Code einmal eingegeben hat, kommt auf diesem Gerät immer wieder zu seinem Tier ----------
# Er liegt als Cookie im Browser (vom Server gesetzt, hält ein Jahr) und enthält die Codes der eigenen Tiere: "8425-1234"

AUSWEIS = "familientiere"
_versuche: dict[str, list] = {}


def ausweis_lesen(cookies: str) -> list:
    for teil in (cookies or "").split(";"):
        name, _, wert = teil.strip().partition("=")
        if name == AUSWEIS:
            return [c for c in wert.split("-") if c in tiere][:8]
    return []


def ausweis_mit(meine: list, code: str) -> str:
    """Der neue Cookie-Eintrag. Das zuletzt besuchte Tier steht vorne"""
    codes = "-".join(([code] + [c for c in meine if c != code])[:8])
    return f"{AUSWEIS}={codes}; Path=/; Max-Age=31536000; HttpOnly; Secure; SameSite=Lax"


def pruefe_code(code: str, adresse: str) -> dict:
    """Code von der Startseite. Höchstens zehn Versuche in zehn Minuten, damit niemand Codes durchprobiert."""
    neu = [z for z in _versuche.get(adresse, []) if time.time() - z < 600]
    if len(neu) >= 10:
        return {"fehler": "Zu viele Versuche. Warte ein paar Minuten."}
    if code not in tiere:
        _versuche[adresse] = neu + [time.time()]
        return {"fehler": "Der Code stimmt nicht."}
    return {"code": code, "name": tiere[code]["tier"]["name"]}


def meine_tiere(meine: list) -> list:
    t, liste = jetzt(), []
    for code in meine:
        lebe(tiere[code], t)
        k = tiere[code]["tier"]
        liste.append({"code": code, "name": k["name"], "farbe": k["farbe"], "stufe": k["stufe"], "form": k["form"], "muster": k["muster"], "an": tiere[code]["an"], "ort": k["ort"]})
    return liste


def wiese(meine: list) -> dict:
    """Alle Familien-Tiere für die Tierwiese auf der Startseite. Codes werden nur für die eigenen Tiere verraten."""
    t, alle = jetzt(), []
    for code, f in tiere.items():
        lebe(f, t)
        k, meins = f["tier"], code in meine
        vergessen = k["ort"] == "ei" and k["waerme"] <= 0 and len(f["tagebuch"]) <= 1   # nur kurz ausprobiert
        if k["ort"] == "himmel" or (vergessen and not meins) or t - f["besuch"] > 60 * 86400:
            continue
        zuletzt = next((e for e in f["tagebuch"] if e["wer"]), None)
        alle.append({"name": k["name"], "familie": f["familie"], "farbe": k["farbe"], "stufe": k["stufe"], "form": k["form"], "muster": k["muster"], "an": f["an"],
                     "ort": "oma" if k["urlaub_bis"] > t else k["ort"], "schlaeft": k["schlaeft"], "krank": k["krank"], "satz": satz(k, t), "hilfe": braucht_hilfe(k, t),
                     "werte": {w: round(k[w]) for w in WERTE}, "waerme": round(k["waerme"]), "alter": round(alter_tage(k, t), 2), "meins": meins, "code": code if meins else "", "kennung": f.setdefault("kennung", secrets.token_hex(5)),
                     "zuletzt": {"wer": zuletzt["wer"], "vor": int(t - zuletzt["zeit"])} if zuletzt else None, "_besuch": f["besuch"]})
    alle.sort(key=lambda a: (not a["meins"], -a["_besuch"]))
    for a in alle:
        del a["_besuch"]
    return {"tiere": alle[:24], "nacht": nacht(t)}


def stupse(kennung: str, wer: str, pause: float) -> str:
    """Jemand von der Startseite erinnert eine Familie an ihr Tier. Gibt den Satz für die Pinnwand zurück"""
    f = next((f for f in tiere.values() if kennung and f.get("kennung") == kennung), None)
    if f is None:
        raise ValueError("Dieses Tier gibt es nicht mehr.")
    t = jetzt()
    lebe(f, t)
    k = f["tier"]
    if k["ort"] != "ei" and not braucht_hilfe(k, t):
        raise ValueError(f"{k['name']} geht es gut, da muss niemand stupsen.")
    if t - f.get("gestupst", 0) < pause:
        raise ValueError(f"Die Familie von {k['name']} wurde gerade erst angestupst.")
    f["gestupst"] = t
    familie = f"Familie {f['familie']}" if f["familie"] else f"Familie von {k['name']}"
    text = f"Hallo {familie}! " + (f"Euer Ei {k['name']} friert. Bitte warm reiben!" if k["ort"] == "ei" else satz(k, t).rstrip(".!") + ". Schaut mal vorbei!")
    notiere(f, t, "", "gruss", f"{wer} hat euch von der Startseite angestupst")
    speichere()
    return text


def bearbeite(d: dict, adresse: str) -> tuple:
    """Eine Anfrage. Gibt (Antwort, Eintrag für die Bestenliste oder None) zurück. Wirft ValueError, wenn etwas nicht stimmt."""
    t, tu, wer, code = jetzt(), str(d.get("tu", "schau")), name_ok(d.get("name")), str(d.get("code", ""))
    if not wer:
        raise ValueError("Name")
    if tu == "neu":
        neu = [z for z in _neue.get(adresse, []) if time.time() - z < 600]
        tiername = name_ok(d.get("tiername"))
        if len(neu) >= 8 or not tiername:
            raise ValueError("Das waren gerade zu viele Eier." if tiername else "Name")
        _neue[adresse] = neu + [time.time()]
        code = anlegen(tiername, int(d.get("farbe", 0)) % 10, wer, t)
        speichere()
    if code not in tiere:
        return {"fehler": "Diesen Code gibt es nicht."}, None
    f = tiere[code]
    vorher = f["tier"]["ort"]
    lebe(f, t)
    f["besuch"] = t
    _da.setdefault(code, {})[wer] = time.time()
    antwort = {"art": ""}
    if tu in TATEN:
        if tu in NUR_ZU_HAUSE and (f["tier"]["ort"] != "da" or f["tier"]["urlaub_bis"] > t):
            antwort = {"art": "weg"}
        else:
            antwort = TATEN[tu](f, wer, d, t)
        speichere()
    elif vorher != f["tier"]["ort"] or time.time() - _gespeichert > 300:
        speichere()
    z = zustand(code, t)
    z["antwort"] = antwort
    if tu == "liste":
        z["aelteste"] = aelteste(t)
    p = f["pflege"].get(wer)
    return z, ({"spiel": "tier", "name": wer, "punkte": p["punkte"]} if antwort.get("punkte") and p else None)
