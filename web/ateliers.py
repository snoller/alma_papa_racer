"""Ateliers auf mehreren Geräten: Wer einen Code hat, kann sein Atelier überall öffnen.

Läuft im Bestenlisten-Dienst mit (bestenliste_server.py), Adresse: /bestenliste/atelier
  POST {"tu": "neu"}                                                 -> {"code", "fassung": 0}
  POST {"tu": "hole", "code", "kennt": Fassung}                      -> {"fassung", "daten"} ("daten" fehlt, wenn es nichts Neues gibt)
  POST {"tu": "teil", "code", "basis", "paket", "nr", "von", "daten"} -> sichern in Stücken (nginx lässt nur 4 KB auf einmal durch).
        Beim letzten Stück: {"fassung": neu} oder {"veraltet": true, "fassung"}, wenn inzwischen ein anderes Gerät gesichert hat.
        Dann holt das Spiel die neue Fassung, führt beide zusammen und schickt sie noch einmal.

Der Server schaut nicht hinein: Was drin ist, weiß nur das Spiel (atelier/austausch.gd).
Gespeichert wird in ~/godot/ateliers/<Code>.json
"""

import json
import os
import random
import re
import time

import tier

STUECK_MAX = 3000          # Zeichen pro Stück
TEILE_MAX = 80             # also höchstens rund 240 KB gepackt
HOECHSTENS = 500
TAGE = 400                 # so lange darf ein Atelier unbesucht bleiben
VERSUCHE = 10              # falsche Codes in zehn Minuten und Internetanschluss
NEUE = 12                  # neue Codes pro Stunde und Internetanschluss

_ordner = "."
_falsch: dict[str, list] = {}
_neue: dict[str, list] = {}
_halb: dict[tuple, dict] = {}


def lade(ordner: str) -> None:
    global _ordner
    _ordner = os.path.join(ordner, "ateliers")
    os.makedirs(_ordner, exist_ok=True)


def _pfad(code: str) -> str:
    return os.path.join(_ordner, code + ".json")


def _lies(code: str) -> dict:
    with open(_pfad(code), encoding="utf-8") as f:
        return json.load(f)


def _schreibe(code: str, a: dict) -> None:
    with open(_pfad(code) + ".neu", "w", encoding="utf-8") as f:
        json.dump(a, f)
    os.replace(_pfad(code) + ".neu", _pfad(code))


def _frisch(liste: dict, adresse: str, sekunden: int) -> list:
    jetzt = time.time()
    liste[adresse] = [t for t in liste.get(adresse, []) if jetzt - t < sekunden]
    return liste[adresse]


def _pruefe(code: str, adresse: str) -> dict:
    """Gibt es den Code? Wer zu oft daneben liegt, muss warten."""
    falsch = _frisch(_falsch, adresse, 600)
    if len(falsch) >= VERSUCHE:
        raise ValueError("Zu viele Versuche. Warte ein paar Minuten.")
    if not re.fullmatch(r"[0-9]{4}", code) or not os.path.exists(_pfad(code)):
        falsch.append(time.time())
        raise ValueError("Diesen Code gibt es nicht.")
    return _lies(code)


def _neuer_code() -> str:
    da = {n[:4] for n in os.listdir(_ordner) if n.endswith(".json")}
    if len(da) >= HOECHSTENS:   # lange unbesuchte Ateliers machen Platz
        for code in list(da):
            if time.time() - os.path.getmtime(_pfad(code)) > TAGE * 86400:
                os.remove(_pfad(code))
                da.discard(code)
        if len(da) >= HOECHSTENS:
            raise ValueError("Gerade gibt es zu viele Ateliers.")
    while True:
        code = f"{random.SystemRandom().randint(1000, 9999)}"
        if code not in da and code not in tier.tiere:   # nicht mit einem Familien-Tier verwechseln
            return code


def bearbeite(d: dict, adresse: str) -> dict:
    """Wirft ValueError mit einem Satz für den Bildschirm, wenn etwas nicht geht"""
    tu, code = str(d.get("tu", "")), str(d.get("code", ""))
    if tu == "neu":
        neu = _frisch(_neue, adresse, 3600)
        if len(neu) >= NEUE:
            raise ValueError("Das waren gerade viele neue Codes. Versuch es später noch einmal.")
        neu.append(time.time())
        code = _neuer_code()
        _schreibe(code, {"fassung": 0, "daten": ""})
        return {"code": code, "fassung": 0}
    a = _pruefe(code, adresse)
    if tu == "hole":
        os.utime(_pfad(code))   # besucht
        if int(d.get("kennt", -1)) == a["fassung"]:
            return {"fassung": a["fassung"]}
        return {"fassung": a["fassung"], "daten": a["daten"]}
    if tu != "teil":
        raise ValueError("unbekannt")
    nr, von, daten, basis = int(d.get("nr", -1)), int(d.get("von", 0)), str(d.get("daten", "")), int(d.get("basis", -1))
    if not 1 <= von <= TEILE_MAX or not 0 <= nr < von or not re.fullmatch(r"[A-Za-z0-9+/=]{1,%d}" % STUECK_MAX, daten):
        raise ValueError("ungültig")
    if basis != a["fassung"]:
        return {"veraltet": True, "fassung": a["fassung"]}
    for k in [k for k, h in _halb.items() if time.time() - h["zeit"] > 300]:
        del _halb[k]
    paket = (code, str(d.get("paket", ""))[:24])
    h = _halb.setdefault(paket, {"teile": [None] * von, "zeit": time.time()})
    if len(h["teile"]) != von or len(_halb) > 60:
        _halb.pop(paket, None)
        raise ValueError("ungültig")
    h["teile"][nr] = daten
    if None in h["teile"]:
        return {"da": nr}
    del _halb[paket]
    _schreibe(code, {"fassung": basis + 1, "daten": "".join(h["teile"])})
    return {"fassung": basis + 1}
