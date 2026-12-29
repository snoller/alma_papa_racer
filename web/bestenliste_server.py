#!/usr/bin/env python3
"""Gemeinsame Bestenlisten: "Halle der Ewigen" (Totenreich) und "Haus des Tages" (Mäuse-Alarm).

Ein kleiner Webdienst ohne Zusatzpakete. Läuft nur auf 127.0.0.1, nginx leitet
https://totenreich.no-net.de/bestenliste hierher weiter (mit Passwortschutz).

  GET  /bestenliste   -> die besten 20 als JSON-Liste
  POST /bestenliste   -> neuen Eintrag speichern: {"name", "punkte", "zeit", "art"}
                         Antwort: {"platz": n, "liste": [...]}

  GET  /bestenliste/maeuse?tag=2026-12-29  -> alle Familien dieses Tages, beste zuerst: {"tag", "liste": [...]}
  POST /bestenliste/maeuse                 -> {"tag", "name", "leute", "schnell", "dauerhaft", "nett", "schoen", "kurve"}
                                              Pro Familie und Tag zählt der beste Versuch.
                                              Antwort: {"platz": n, "verbessert": ja/nein, "liste": [...]}

  GET  /bestenliste/spiel?spiel=glibber    -> {"spiel", "liste": [{"name", "punkte", "datum"}, ...]}
  POST /bestenliste/spiel                  -> {"spiel", "name", "punkte"}. Pro Name zählt das beste Ergebnis.
                                              Antwort: {"platz": n, "verbessert": ja/nein, "liste": [...]}
                                              Beim Racer sind die "punkte" Hundertstelsekunden, da ist weniger besser.

Gespeichert wird in ~/godot/bestenliste.json (die besten 200), maeuse-tage.json (die letzten 30 Tage)
und spiele-bestenlisten.json daneben.
Zum lokalen Ausprobieren:  python3 web/bestenliste_server.py --port 9081 --datei /tmp/liste.json
"""

import argparse
import json
import os
import threading
import time
from datetime import date, datetime, timedelta, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlsplit

MAX_PUNKTE = 5000          # mehr geht im Spiel nicht (Binsengefilde + alle Taten + voller Zeitbonus)
MAX_EINTRAEGE = 200
ANZEIGE = 20
ARTEN = {"alleine", "zu zweit", "online"}
PRO_ADRESSE = 30           # höchstens so viele Einträge (die ganze Familie teilt sich eine Adresse) ...
ZEITRAUM = 600             # ... pro 10 Minuten und Adresse

MAEUSE_WERTE = ("schnell", "dauerhaft", "nett", "schoen")   # je 0 bis 100 Punkte
MAEUSE_TAGE = 30
MAEUSE_FAMILIEN = 50       # pro Tag

# Spiele mit einfacher Bestenliste: kleinstes und größtes mögliches Ergebnis, ist weniger besser?
SPIELE = {
    "glibber": {"von": 0, "bis": 2000, "weniger": False},
    "tisch": {"von": 0, "bis": 6000, "weniger": False},
    "racer-1": {"von": 800, "bis": 60000, "weniger": True},   # je Strecke eine Liste, schnellste Runde
    "racer-2": {"von": 1000, "bis": 60000, "weniger": True},
    "racer-3": {"von": 1000, "bis": 60000, "weniger": True},
}

sperre = threading.Lock()
letzte_eintraege: dict[str, list[float]] = {}
datei = os.path.expanduser("~/godot/bestenliste.json")


def laden() -> list:
    try:
        with open(datei, encoding="utf-8") as f:
            daten = json.load(f)
        return daten if isinstance(daten, list) else []
    except (OSError, ValueError):
        return []


def speichern(liste: list) -> None:
    vorlaeufig = datei + ".neu"
    with open(vorlaeufig, "w", encoding="utf-8") as f:
        json.dump(liste, f, ensure_ascii=False, indent=1)
    os.replace(vorlaeufig, datei)   # erst ganz schreiben, dann austauschen: nie eine halbe Datei


def sauberer_name(wert) -> str:
    if not isinstance(wert, str):
        return ""
    name = "".join(z for z in wert.strip() if z.isprintable())
    return name[:14]


# ---------- Einfache Bestenlisten (Glibber-Galopp, Kein Handy bei Tisch, Racer) ----------

def spiele_datei() -> str:
    return os.path.join(os.path.dirname(datei), "spiele-bestenlisten.json")


def spiele_laden() -> dict:
    try:
        with open(spiele_datei(), encoding="utf-8") as f:
            daten = json.load(f)
        return daten if isinstance(daten, dict) else {}
    except (OSError, ValueError):
        return {}


def spiel_eintragen(eingang: dict) -> dict:
    """Trägt ein Ergebnis ein. Wirft ValueError, wenn etwas nicht stimmt."""
    spiel, name, punkte = str(eingang.get("spiel")), sauberer_name(eingang.get("name")), int(eingang.get("punkte"))
    regel = SPIELE.get(spiel)
    if regel is None or not name or not regel["von"] <= punkte <= regel["bis"]:
        raise ValueError("ungültig")
    alle = spiele_laden()
    liste = alle.get(spiel, [])
    alt = next((e for e in liste if e["name"].casefold() == name.casefold()), None)
    besser = alt is None or (punkte < alt["punkte"] if regel["weniger"] else punkte > alt["punkte"])
    meiner = alt
    if besser:
        if alt is not None:
            liste.remove(alt)
        meiner = {"name": name, "punkte": punkte, "datum": date.today().strftime("%d.%m.%Y")}
        liste.append(meiner)
        liste.sort(key=lambda e: e["punkte"], reverse=not regel["weniger"])
        alle[spiel] = liste[:MAX_EINTRAEGE]
        with open(spiele_datei() + ".neu", "w", encoding="utf-8") as f:
            json.dump(alle, f, ensure_ascii=False, indent=1)
        os.replace(spiele_datei() + ".neu", spiele_datei())
    liste = alle.get(spiel, [])
    return {"platz": liste.index(meiner) + 1 if meiner in liste else 0, "verbessert": besser, "liste": liste[:ANZEIGE]}


# ---------- Haus des Tages (Mäuse-Alarm) ----------

def maeuse_datei() -> str:
    return os.path.join(os.path.dirname(datei), "maeuse-tage.json")


def maeuse_laden() -> dict:
    try:
        with open(maeuse_datei(), encoding="utf-8") as f:
            daten = json.load(f)
        return daten if isinstance(daten, dict) else {}
    except (OSError, ValueError):
        return {}


def maeuse_speichern(tage: dict) -> None:
    with open(maeuse_datei() + ".neu", "w", encoding="utf-8") as f:
        json.dump(tage, f, ensure_ascii=False)
    os.replace(maeuse_datei() + ".neu", maeuse_datei())


def gueltiger_tag(tag) -> bool:
    """Nur heute (mit einem Tag Spielraum für Zeitzonen und Partien um Mitternacht)."""
    try:
        abstand = datetime.strptime(str(tag), "%Y-%m-%d").date() - datetime.now(timezone.utc).date()
    except ValueError:
        return False
    return abs(abstand) <= timedelta(days=1)


def maeuse_eintrag(eingang: dict) -> dict:
    """Prüft einen neuen Eintrag. Wirft ValueError, wenn etwas nicht stimmt."""
    eintrag = {"name": sauberer_name(eingang.get("name")), "leute": int(eingang.get("leute", 1))}
    for wert in MAEUSE_WERTE:
        eintrag[wert] = int(eingang.get(wert))
        if not 0 <= eintrag[wert] <= 100:
            raise ValueError(wert)
    eintrag["punkte"] = sum(eintrag[wert] for wert in MAEUSE_WERTE)
    kurve = eingang.get("kurve", [])
    if not isinstance(kurve, list) or len(kurve) > 60:
        raise ValueError("kurve")
    eintrag["kurve"] = [min(max(int(k), 0), 100) for k in kurve]
    if not eintrag["name"] or not 1 <= eintrag["leute"] <= 10 or not gueltiger_tag(eingang.get("tag")):
        raise ValueError("ungültig")
    return eintrag


def maeuse_eintragen(tag: str, eintrag: dict) -> dict:
    tage = maeuse_laden()
    liste = tage.get(tag, [])
    alt = next((e for e in liste if e["name"].casefold() == eintrag["name"].casefold()), None)
    verbessert = alt is None or eintrag["punkte"] > alt["punkte"]
    if verbessert:
        if alt is not None:
            liste.remove(alt)
        liste.append(eintrag)
        liste.sort(key=lambda e: e["punkte"], reverse=True)
        tage[tag] = liste[:MAEUSE_FAMILIEN]
        maeuse_speichern(dict(sorted(tage.items())[-MAEUSE_TAGE:]))
    meiner = eintrag if verbessert else alt
    liste = tage.get(tag, [])
    return {"platz": liste.index(meiner) + 1 if meiner in liste else 0, "verbessert": verbessert, "liste": liste[:ANZEIGE]}


class Anfrage(BaseHTTPRequestHandler):
    def _antworte(self, code: int, daten) -> None:
        inhalt = json.dumps(daten, ensure_ascii=False).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(inhalt)))
        self.end_headers()
        self.wfile.write(inhalt)

    def _richtiger_pfad(self) -> bool:
        return self.path.split("?")[0].rstrip("/") == "/bestenliste"

    def _fuer_spiel(self) -> bool:
        return self.path.split("?")[0].rstrip("/") == "/bestenliste/spiel"

    def _fuer_maeuse(self) -> bool:
        return self.path.split("?")[0].rstrip("/") == "/bestenliste/maeuse"

    def _zu_viele(self) -> bool:
        """Bremse pro Adresse. Nur mit gehaltener Sperre aufrufen."""
        adresse = self.headers.get("X-Real-IP") or self.client_address[0]
        jetzt = time.time()
        frueher = [t for t in letzte_eintraege.get(adresse, []) if jetzt - t < ZEITRAUM]
        if len(frueher) >= PRO_ADRESSE:
            return True
        letzte_eintraege[adresse] = frueher + [jetzt]
        return False

    def do_GET(self) -> None:
        if self._fuer_maeuse():
            tag = parse_qs(urlsplit(self.path).query).get("tag", [""])[0]
            with sperre:
                return self._antworte(200, {"tag": tag, "liste": maeuse_laden().get(tag, [])[:ANZEIGE]})
        if self._fuer_spiel():
            spiel = parse_qs(urlsplit(self.path).query).get("spiel", [""])[0]
            if spiel not in SPIELE:
                return self._antworte(404, {"fehler": "unbekannt"})
            with sperre:
                return self._antworte(200, {"spiel": spiel, "liste": spiele_laden().get(spiel, [])[:ANZEIGE]})
        if not self._richtiger_pfad():
            return self._antworte(404, {"fehler": "unbekannt"})
        with sperre:
            self._antworte(200, laden()[:ANZEIGE])

    def _spiel_post(self) -> None:
        laenge = int(self.headers.get("Content-Length", "0") or 0)
        if laenge <= 0 or laenge > 500:
            return self._antworte(400, {"fehler": "zu groß"})
        rohdaten = self.rfile.read(laenge)
        with sperre:
            if self._zu_viele():
                return self._antworte(429, {"fehler": "zu viele"})
            try:
                antwort = spiel_eintragen(json.loads(rohdaten.decode("utf-8")))
            except (ValueError, TypeError, AttributeError):
                return self._antworte(400, {"fehler": "ungültig"})
        self._antworte(200, antwort)

    def _maeuse_post(self) -> None:
        laenge = int(self.headers.get("Content-Length", "0") or 0)
        if laenge <= 0 or laenge > 2000:
            return self._antworte(400, {"fehler": "zu groß"})
        try:
            eingang = json.loads(self.rfile.read(laenge).decode("utf-8"))
            eintrag = maeuse_eintrag(eingang)
        except (ValueError, TypeError, AttributeError):
            return self._antworte(400, {"fehler": "ungültig"})
        with sperre:
            if self._zu_viele():
                return self._antworte(429, {"fehler": "zu viele"})
            self._antworte(200, maeuse_eintragen(str(eingang["tag"]), eintrag))

    def do_POST(self) -> None:
        if self._fuer_maeuse():
            return self._maeuse_post()
        if self._fuer_spiel():
            return self._spiel_post()
        if not self._richtiger_pfad():
            return self._antworte(404, {"fehler": "unbekannt"})
        laenge = int(self.headers.get("Content-Length", "0") or 0)
        if laenge <= 0 or laenge > 2000:
            return self._antworte(400, {"fehler": "zu groß"})
        try:
            eingang = json.loads(self.rfile.read(laenge).decode("utf-8"))
            name = sauberer_name(eingang.get("name"))
            punkte = int(eingang.get("punkte"))
            zeit = float(eingang.get("zeit", -1))
            art = str(eingang.get("art", ""))
        except (ValueError, TypeError, AttributeError):
            return self._antworte(400, {"fehler": "kaputt"})
        if not name or not 0 <= punkte <= MAX_PUNKTE or not -1 <= zeit <= 36000 or art not in ARTEN:
            return self._antworte(400, {"fehler": "ungültig"})

        with sperre:
            if self._zu_viele():
                return self._antworte(429, {"fehler": "zu viele"})

            eintrag = {"name": name, "punkte": punkte, "zeit": round(zeit, 1), "art": art,
                       "datum": date.today().strftime("%d.%m.%Y")}
            liste = laden()
            liste.append(eintrag)
            liste.sort(key=lambda e: e["punkte"], reverse=True)
            liste = liste[:MAX_EINTRAEGE]
            speichern(liste)
            platz = liste.index(eintrag) + 1 if eintrag in liste else 0
            self._antworte(200, {"platz": platz, "liste": liste[:ANZEIGE]})

    def log_request(self, code="-", size="-") -> None:
        # Kurzes Protokoll ohne IP-Adressen, z.B. "GET /bestenliste 200" (steht im journalctl)
        print(f"{self.command} {self.path.split('?')[0]} {code}", flush=True)

    def log_message(self, *args) -> None:
        pass   # sonst nichts protokollieren


def main() -> None:
    global datei
    teile = argparse.ArgumentParser(description=__doc__)
    teile.add_argument("--port", type=int, default=9081)
    teile.add_argument("--datei", default=datei)
    argumente = teile.parse_args()
    datei = os.path.expanduser(argumente.datei)
    os.makedirs(os.path.dirname(datei), exist_ok=True)
    server = ThreadingHTTPServer(("127.0.0.1", argumente.port), Anfrage)
    print(f"Bestenliste läuft auf 127.0.0.1:{argumente.port}, Datei: {datei}", flush=True)
    server.serve_forever()


if __name__ == "__main__":
    main()
