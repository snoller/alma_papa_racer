"""Die Pinnwand auf der Startseite der Spielekiste: Zettel, Entwürfe zum Abstimmen und kleine Stupser.

Läuft im Bestenlisten-Dienst mit (bestenliste_server.py), Adresse: /bestenliste/pinnwand
  POST {"tu": "hole", "name", "schluessel"}                      -> {"zettel": [...]}, neueste zuerst
  POST {"tu": "zettel", "name", "schluessel", "text", "farbe", "spiel"}
  POST {"tu": "entwurf", "name", "schluessel", "titel", "teile"} -> {"id"}: danach das Bild in Stücken schicken (nginx lässt nur 4 KB auf einmal durch)
  POST {"tu": "teil", "id", "schluessel", "nr", "daten"}         -> beim letzten Stück hängt der Entwurf an der Wand
  POST {"tu": "herzen", "id", "name", "herzen": 1 bis 3}         -> abstimmen (für eigene Entwürfe geht das nicht)
  POST {"tu": "stupsen", "kennung", "name", "schluessel"}        -> erinnert eine Familie an ihr Tier
  POST {"tu": "weg", "id", "schluessel"}                         -> eigenen Zettel abnehmen
  GET  /bestenliste/pinnwand/bild?id=...                         -> das Titelbild (JPEG)

Der "schluessel" ist ein Zufallswort, das sich jedes Gerät selbst ausdenkt. Gespeichert wird nur sein Fingerabdruck.
Alles liegt in ~/godot/pinnwand.json und ~/godot/pinnwand/. Papa kann dort jeden Zettel löschen:
  python3 web/pinnwand.py          zeigt alle Zettel mit Nummer
  python3 web/pinnwand.py weg ID   nimmt einen ab
"""

import base64
import binascii
import hashlib
import json
import os
import secrets
import sys
import time

import tier

TAGE = {"zettel": 14, "entwurf": 30, "stups": 3}   # so lange bleibt etwas hängen
HOECHSTENS = 80
TEXT = 160
FARBEN = 6
SPIELE = {"", "tier", "atelier", "flitzer", "glibber", "racer", "maeuse", "tisch", "totenreich"}
BILD_MAX = 90_000          # Bytes
STUECK_MAX = 3000          # Zeichen (base64) pro Stück
PRO_ADRESSE = 25           # so viele neue Zettel pro Stunde und Internetanschluss
STUPS_PAUSE = 6 * 3600     # dieselbe Familie nicht dauernd stupsen

_ordner = "."
_geladen = False
_wand: list = []
_halb: dict[str, dict] = {}        # Entwürfe, deren Bild gerade noch ankommt
_neue: dict[str, list] = {}


def lade(ordner: str) -> None:
    global _wand, _ordner, _geladen
    if _geladen:
        return
    _ordner, _geladen = ordner, True
    os.makedirs(os.path.join(ordner, "pinnwand"), exist_ok=True)
    pfad = os.path.join(ordner, "pinnwand.json")
    try:
        with open(pfad, encoding="utf-8") as f:
            _wand = json.load(f)
    except FileNotFoundError:
        _wand = []
    except ValueError:   # kaputte Datei nie überschreiben, sondern aufheben
        os.replace(pfad, pfad + ".kaputt")
        _wand = []


def _speichere() -> None:
    pfad = os.path.join(_ordner, "pinnwand.json")
    with open(pfad + ".neu", "w", encoding="utf-8") as f:
        json.dump(_wand, f, ensure_ascii=False, indent=1)
    os.replace(pfad + ".neu", pfad)


def _bild(kennung: str) -> str:
    return os.path.join(_ordner, "pinnwand", kennung + ".jpg")


def _abnehmen(z: dict) -> None:
    _wand.remove(z)
    if z["art"] == "entwurf" and os.path.exists(_bild(z["id"])):
        os.remove(_bild(z["id"]))


def _aufraeumen() -> None:
    jetzt = time.time()
    alt = [z for z in _wand if jetzt - z["zeit"] > TAGE[z["art"]] * 86400]
    for z in alt + [z for z in _wand if z not in alt][HOECHSTENS:]:
        _abnehmen(z)
    if alt:
        _speichere()
    for k in [k for k, h in _halb.items() if jetzt - h["zeit"] > 300]:
        del _halb[k]


def _text(wert, laenge: int) -> str:
    """Nur sichtbare Zeichen, höchstens zwei Leerzeichen am Stück, keine Zeilenflut"""
    s = "".join(z if z.isprintable() else " " for z in str(wert or ""))
    return " ".join(s.split())[:laenge].strip()


def _abdruck(schluessel) -> str:
    s = str(schluessel or "")
    if not 12 <= len(s) <= 64:
        raise ValueError("Schlüssel")
    return hashlib.sha256(s.encode("utf-8")).hexdigest()[:32]


def _bremse(adresse: str) -> None:
    jetzt = time.time()
    neu = [t for t in _neue.get(adresse, []) if jetzt - t < 3600]
    if len(neu) >= PRO_ADRESSE:
        raise ValueError("Gerade hängen schon so viele neue Zettel. Warte ein bisschen.")
    _neue[adresse] = neu + [jetzt]


def _haenge(z: dict) -> None:
    _wand.insert(0, z)
    _aufraeumen()
    _speichere()


def _finde(kennung) -> dict:
    z = next((z for z in _wand if z["id"] == str(kennung)), None)
    if z is None:
        raise ValueError("Dieser Zettel hängt nicht mehr.")
    return z


def zeige(wer: str, abdruck: str) -> dict:
    """Alles, was gerade hängt. Schlüssel werden nie verraten"""
    _aufraeumen()
    jetzt, liste = time.time(), []
    for z in _wand:
        h = z.get("herzen", {})
        liste.append({"id": z["id"], "art": z["art"], "wer": z["wer"], "text": z["text"], "farbe": z["farbe"], "spiel": z["spiel"], "vor": int(jetzt - z["zeit"]),
                      "herzen": sum(h.values()), "leute": len(h), "meine": h.get(wer.casefold(), 0), "meins": z["von"] == abdruck})
    return {"zettel": liste}


def bearbeite(d: dict, adresse: str) -> dict:
    """Wirft ValueError mit einem Satz für den Bildschirm, wenn etwas nicht geht"""
    tu, wer = str(d.get("tu", "")), tier.name_ok(d.get("name"))
    if tu == "teil":
        return _teil(d)
    abdruck = _abdruck(d.get("schluessel"))
    if tu == "hole":
        return zeige(wer, abdruck)
    if tu == "weg":
        z = _finde(d.get("id"))
        if z["von"] != abdruck:
            raise ValueError("Das ist nicht dein Zettel.")
        _abnehmen(z)
        _speichere()
        return zeige(wer, abdruck)
    if not wer:
        raise ValueError("Schreib erst deinen Namen.")
    neu = {"id": secrets.token_hex(6), "art": tu, "wer": wer, "text": "", "farbe": int(tier.zahl(d.get("farbe", 0), 0, FARBEN - 1)), "spiel": "", "zeit": int(time.time()), "von": abdruck}
    if tu == "zettel":
        neu["text"] = _text(d.get("text"), TEXT)
        neu["spiel"] = str(d.get("spiel", "")) if str(d.get("spiel", "")) in SPIELE else ""
        if not neu["text"]:
            raise ValueError("Der Zettel ist noch leer.")
        _bremse(adresse)
        _haenge(neu)
    elif tu == "entwurf":
        teile = int(d.get("teile", 0))
        if not 1 <= teile <= BILD_MAX * 4 // 3 // STUECK_MAX + 1 or len(_halb) > 20:
            raise ValueError("Das Bild ist zu groß.")
        _bremse(adresse)
        neu.update(art="entwurf", text=_text(d.get("titel"), 30) or "Ohne Titel", spiel="atelier", herzen={})
        _halb[neu["id"]] = {"zettel": neu, "teile": [None] * teile, "zeit": time.time()}
        return {"id": neu["id"]}
    elif tu == "herzen":
        z, h = _finde(d.get("id")), int(tier.zahl(d.get("herzen"), 1, 3))
        if z["art"] != "entwurf":
            raise ValueError("Abstimmen kann man nur bei Entwürfen.")
        if z["von"] == abdruck and z["wer"].casefold() == wer.casefold():
            raise ValueError("Für den eigenen Entwurf stimmen die anderen ab.")
        if len(z["herzen"]) < 200 or wer.casefold() in z["herzen"]:
            z["herzen"][wer.casefold()] = h
        _speichere()
    elif tu == "stupsen":
        text = tier.stupse(str(d.get("kennung", "")), wer, STUPS_PAUSE)   # wirft ValueError, wenn es nichts zu stupsen gibt
        _bremse(adresse)
        neu.update(art="stups", text=text, spiel="tier")
        _haenge(neu)
    else:
        raise ValueError("unbekannt")
    return zeige(wer, abdruck)


def _teil(d: dict) -> dict:
    h = _halb.get(str(d.get("id")))
    nr, daten = int(d.get("nr", -1)), str(d.get("daten", ""))
    if h is None or h["zettel"]["von"] != _abdruck(d.get("schluessel")) or not 0 <= nr < len(h["teile"]) or len(daten) > STUECK_MAX:
        raise ValueError("Das Bild kam nicht an.")
    h["teile"][nr] = daten
    if None in h["teile"]:
        return {"da": nr}
    del _halb[h["zettel"]["id"]]
    try:
        bild = base64.b64decode("".join(h["teile"]), validate=True)
    except (binascii.Error, ValueError):
        raise ValueError("Das Bild kam nicht an.") from None
    if len(bild) > BILD_MAX or not bild.startswith(b"\xff\xd8\xff") or not bild.rstrip(b"\0").endswith(b"\xff\xd9"):
        raise ValueError("Das ist kein Bild.")
    with open(_bild(h["zettel"]["id"]), "wb") as f:
        f.write(bild)
    _haenge(h["zettel"])
    return {"fertig": True, "id": h["zettel"]["id"]}


def bild(kennung: str):
    """Das Titelbild als Bytes oder None"""
    if not any(z["id"] == kennung and z["art"] == "entwurf" for z in _wand):
        return None
    try:
        with open(_bild(kennung), "rb") as f:
            return f.read()
    except OSError:
        return None


if __name__ == "__main__":   # für Papa: anschauen und abnehmen
    lade(os.path.expanduser("~/godot"))
    if len(sys.argv) == 3 and sys.argv[1] == "weg":
        _abnehmen(_finde(sys.argv[2]))
        _speichere()
        print("Abgenommen. Damit die Startseite es merkt: systemctl --user restart totenreich-bestenliste")
    else:
        for z in _wand:
            print(z["id"], z["art"], "von", z["wer"] + ":", z["text"])
